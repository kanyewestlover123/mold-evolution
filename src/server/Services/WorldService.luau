--!strict
-- WorldService: builds every world's hub and its 20 arenas at server start.
-- The walkable layout is built here; set pieces are resolved by manifest ID.
--
-- Worlds (GameConfig.worlds, Core/Worlds): each world copies World 1's layout at
-- its own origin. World 1's hub is at the origin, World 2's at (4000, 0, 0); each
-- world's zones run along -Z from its hub. Only World 1's hub has the
-- SpawnLocation; players reach World 2 through the World Portal in Zone 20's far
-- wall or the Teleport Station's world switch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Format = require(Shared.Format)
local SignText = require(Shared.SignText)
local StudStyle = require(Shared.StudStyle)
local Molds = require(Shared.Core.Molds)
local Worlds = require(Shared.Core.Worlds)
local Aura = require(Shared.Core.Aura)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local HubPalette = require(Shared.Config.HubPalette)

local WorldService = {}

local W = GameConfig.world

local world: Folder
-- Mold IDs are unique across worlds, so stands are keyed by mold ID.
WorldService.moldStands = {} :: { [string]: Model }
-- Every hub has its own eggs, training pads and stations (D6): one entry per hub.
WorldService.eggStands = {} :: { { index: number, world: number, stand: Model } }
WorldService.trainingPads = {} :: { { key: string, world: number, pad: BasePart, display: Model } }
WorldService.cashPads = {} :: { [number]: BasePart }
WorldService.stations = {
	fuse = {} :: { Model },
	rebirth = {} :: { Model },
	teleport = {} :: { Model },
}

WorldService.gates = {} :: { [number]: BasePart }
-- Each hub's SpawnLocation; ZoneService points Player.RespawnLocation at the
-- spawn of the world the player is in, so a respawn lands in that world (D7).
WorldService.spawns = {} :: { [number]: SpawnLocation }
local exitCallbacks: { (Player) -> () } = {}
local portalCallbacks: { (Player, number) -> () } = {}

local function place(id: string, pos: Vector3, parent: Instance, yaw: number?): Model
	local m = Assets.get(id)
	local size = m:GetExtentsSize()
	m:PivotTo(CFrame.new(pos + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw or 0, 0))
	-- Live station copy already identifies these placeholder models.
	for _, child in m:GetDescendants() do
		if child:IsA("BillboardGui") and child.Name == "PlaceholderLabel" then
			child.Enabled = false
		end
	end
	m.Parent = parent
	return m
end

local function invisiblePart(
	name: string,
	size: Vector3,
	cf: CFrame,
	collide: boolean,
	parent: Instance
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = collide
	p.CanTouch = not collide
	p.CanQuery = false
	p.Transparency = 1
	p.Parent = parent
	return p
end

--- Add a ProximityPrompt to a model. `uiHint` (a ui_* manifest ID) makes the
--- client open that screen when the prompt is used.
function WorldService.prompt(
	model: Model,
	action: string,
	object: string,
	uiHint: string?
): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0
	p.MaxActivationDistance = GameConfig.interactDistance
	p.RequiresLineOfSight = false
	if uiHint then
		p:SetAttribute("OpenUi", uiHint)
	end
	p.Parent = model.PrimaryPart or model
	return p
end

-- World signs are floating text with no plate (Lord, 4 December): the name line
-- is white and detail lines are recoloured per player on the client, green when
-- available and red when not (Shared/SignText). Signs are sized in STUDS (UDim2
-- scale on a BillboardGui), so they shrink with distance like the stands do and
-- never overlap their neighbours. `width` should stay below the spacing between
-- stands in that row.
local SIGN_LINE_STUDS = 2
local SIGN_NEAR_LIMIT_STUDS = 24

local function sign(
	model: Model,
	lines: string,
	height: number?,
	width: number?,
	maxDistance: number?,
	lineStuds: number?,
	attributes: { [string]: string | number | boolean }?
)
	local part = model.PrimaryPart
	if not part then
		return
	end
	local gui = SignText.build(lines, width or 9, lineStuds or SIGN_LINE_STUDS)
	local signHeight = gui.Size.Y.Scale
	-- Bottom edge 1.2 studs above the top of the model.
	local bounds, extent = model:GetBoundingBox()
	gui.StudsOffsetWorldSpace = Vector3.new(
		bounds.Position.X - part.Position.X,
		(height or bounds.Position.Y + extent.Y / 2 - part.Position.Y) + 1.2 + signHeight / 2,
		bounds.Position.Z - part.Position.Z
	)
	gui.MaxDistance = maxDistance or 115
	-- Up close, stop growing: standing at a stand must not fill the screen.
	gui.DistanceLowerLimit = SIGN_NEAR_LIMIT_STUDS
	-- The client reads these to colour the detail lines per player (SignController).
	for key, value in attributes or {} do
		gui:SetAttribute(key, value)
	end
	gui.Parent = part
	-- Clients bob tagged signs gently (StudMotion.bob); the server never moves them.
	CollectionService:AddTag(gui, "StudSign")
end

-- Touch triggers (exit pads, world portals) fire once per player per second.
-- One table for every trigger, cleared by a single PlayerRemoving handler.
local touchCooldowns: { [Player]: { [BasePart]: number } } = {}
Players.PlayerRemoving:Connect(function(p)
	touchCooldowns[p] = nil
end)

local function onTouch(trigger: BasePart, cb: (Player) -> ())
	trigger.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local mine = touchCooldowns[player]
		if not mine then
			mine = {}
			touchCooldowns[player] = mine
		end
		local now = os.clock()
		local last = mine[trigger]
		if last and now - last < 1 then
			return
		end
		mine[trigger] = now
		cb(player)
	end)
end

-- Same number style as the HUD and the live sign updates (SignController).
local short = Format.short

-- The hub has one main route. Side decks house the activities; the corridor
-- ends at a single expedition entrance.
-- Hub colours come from Config/HubPalette (the vault's colour theory note).
-- GROUND is the arenas' own soil, used where no zone art is installed.
-- P and PATH are switched to each world's palette while that world is built.
local P = HubPalette
local GROUND = Color3.fromHex("8D6859")
local PATH = P.path
local TRAINING_COLORS = {
	"97C366",
	"90CF87",
	"57C4A1",
	"70CBD6",
	"5AAEF7",
	"C1A2FF",
	"EA8AFF",
	"FF8DC0",
	"FFAB58",
	"BFA8FF",
}

local function surface(
	name: string,
	pos: Vector3,
	size: Vector3,
	color: Color3,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = pos
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Parent = parent
	return part
end

local function trainingDisplay(id: string, pad: BasePart, rank: number, accent: Color3): Model
	local parent = assert(pad.Parent, "Training pad must be parented before dressing")
	local pos = pad.Position + Vector3.yAxis * (pad.Size.Y / 2)
	local fraction = (rank - 1) / #TRAINING_COLORS
	local width = pad.Size.X * (0.52 + 0.39 * fraction)
	local height = 0.16 + 0.81 * fraction
	local base = P.shade(accent, 1)
	surface(
		"TrainingPlinth",
		pos + Vector3.yAxis * height / 2,
		Vector3.new(width, height, width),
		base,
		parent
	)
	surface(
		"TrainingTrim",
		pos + Vector3.yAxis * height,
		Vector3.new(width + 0.2, 0.12, width + 0.2),
		accent,
		parent
	)

	-- Rank is readable from the walkway in either direction, independent of color.
	for _, side in { -1, 1 } do
		for i = 1, rank do
			local x = (i - (rank + 1) / 2) * 0.64
			local mark = surface(
				"TrainingRankStud",
				pos + Vector3.new(x, 0.04, side * (width / 2 + 0.32)),
				Vector3.new(0.42, 0.16, 0.32),
				P.tint(accent, 0.36),
				parent
			)
			if rank >= 7 then
				mark.Material = Enum.Material.Neon
			end
		end
		if rank >= 5 then
			for _, x in { -1, 1 } do
				local corner = pos + Vector3.new(x * width * 0.46, height, side * width * 0.46)
				surface("TrainingPylon", corner, Vector3.new(0.55, height * 2, 0.55), base, parent)
				local lamp = surface(
					"TrainingPylonCap",
					corner + Vector3.yAxis * height,
					Vector3.new(0.72, 0.19, 0.72),
					accent,
					parent
				)
				if rank >= 7 then
					lamp.Material = Enum.Material.Neon
				end
			end
		end
	end

	local model = place(id, pos, parent)
	local extent = model:GetExtentsSize()
	local span = math.max(extent.X, extent.Z)
	if span > 0 and extent.Y > 0 then
		local scale = math.min(width * 0.83 / span, (3.1 + 4.6 * fraction) / extent.Y)
		model:ScaleTo(model:GetScale() * scale)
	end
	local bounds, size = model:GetBoundingBox()
	local bottomCenter = bounds.Position - Vector3.yAxis * size.Y / 2
	model:PivotTo(model:GetPivot() + pos + Vector3.yAxis * (height + 0.06) - bottomCenter)
	return model
end

local function marker(
	name: string,
	pos: Vector3,
	lines: string,
	width: number,
	parent: Instance
): Model
	local model = Instance.new("Model")
	model.Name = name
	local anchor = invisiblePart("SignAnchor", Vector3.one, CFrame.new(pos), false, model)
	anchor.CanTouch = false
	model.PrimaryPart = anchor
	sign(model, lines, 0, width)
	model.Parent = parent
	return model
end

local function origin(worldIndex: number): Vector3
	local def = Worlds.get(worldIndex) or Worlds.list[1]
	return Vector3.new(def.originX, 0, def.originZ)
end

--- Where players arrive in a world's hub, facing the gate. World 1 by default.
function WorldService.hubSpawn(worldIndex: number?): CFrame
	return CFrame.new(origin(worldIndex or 1) + Vector3.new(0, W.groundY + 4, 22))
		* CFrame.Angles(0, math.pi, 0)
end

function WorldService.arenaCenter(zoneIndex: number): Vector3
	local w = Worlds.ofZone(zoneIndex) or 1
	local inWorld = zoneIndex - (Worlds.list[w] or Worlds.list[1]).firstZone + 1
	return origin(w) + Vector3.new(0, W.groundY, W.zoneOriginZ - (inWorld - 1) * W.zoneSpacing)
end

function WorldService.arenaEntrance(zoneIndex: number): CFrame
	local c = WorldService.arenaCenter(zoneIndex)
	local half = W.arenaSize / 2
	return CFrame.new(c + Vector3.new(0, 4, half - W.entranceInset))
end

function WorldService.onExit(cb: (Player) -> ())
	table.insert(exitCallbacks, cb)
end

--- Called when a player walks into the World Portal in `zone`'s far wall.
--- ZoneService checks the unlock and moves the player.
function WorldService.onWorldPortal(cb: (Player, number) -> ())
	table.insert(portalCallbacks, cb)
end

local function cliff(
	name: string,
	pos: Vector3,
	width: number,
	depth: number,
	parent: Instance,
	soil: Color3?,
	cap: Color3?
)
	local wall = surface(
		name,
		pos + Vector3.new(0, W.wallHeight / 2, 0),
		Vector3.new(width, W.wallHeight, depth),
		soil or P.cliff,
		parent
	)
	wall.CanCollide = true
	surface(
		"GrassCap",
		pos + Vector3.new(0, W.wallHeight, 0),
		Vector3.new(width + 0.2, 2, depth + 0.2),
		cap or P.cliffCap,
		parent
	)
end

local function gate(parent: Instance, pos: Vector3, zone: number)
	local definition = Balance.zones[zone]
	local portal = Instance.new("Folder")
	portal.Name = "Gate" .. zone
	portal.Parent = parent
	local edge = W.gateWidth / 2
	local gateHeight = W.wallHeight
	local accent = P.gateTrim
	for _, side in { -1, 1 } do
		local foot = pos + Vector3.new(side * (edge + 1.5), 0, 0)
		cliff(
			"GateShoulder",
			foot + Vector3.new(side * 2, 0, 0),
			W.arenaSize / 2 - edge + 1,
			5,
			portal
		)
		surface(
			"GateStuds",
			foot + Vector3.new(0, gateHeight / 2, 2.55),
			Vector3.new(1, gateHeight - 3, 0.15),
			accent,
			portal
		)
	end
	surface(
		"Threshold",
		pos + Vector3.new(0, 0.035, 0),
		Vector3.new(W.gateWidth, 0.07, 0.65),
		Color3.fromHex("F9E9B9"),
		portal
	)
	local barrier = invisiblePart(
		"StageBoundary",
		Vector3.new(W.gateWidth, gateHeight, 0.5),
		CFrame.new(pos + Vector3.new(0, gateHeight / 2, 0)),
		false,
		portal
	)
	barrier.CanTouch = false
	barrier.CastShadow = false
	barrier.Color = Color3.fromHex("A9D4F1")
	barrier:SetAttribute("GateZone", zone)
	barrier:SetAttribute("RecommendedStrength", short(Aura.recommendedStrength(zone)))
	barrier:SetAttribute("RecommendedMoldTier", Aura.recommendedTier(zone))
	barrier:SetAttribute("ZoneName", definition.name)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "StageSign"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 18
	gui.LightInfluence = 0
	gui.MaxDistance = 105
	gui.Parent = barrier

	-- Stud sign (UI remake 2026-12-02): dark studded board, rainbow header, Press Start 2P.
	local board = Instance.new("Frame")
	board.Name = "Board"
	board.Size = UDim2.fromScale(0.84, 0.29)
	board.Position = UDim2.fromScale(0.08, 0.565)
	StudStyle.panel(board, 8)
	board.Parent = gui
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.fromScale(1, 0.5)
	StudStyle.plate(header, "Rainbow", { radius = 8, stroke = 3 })
	header.Parent = board

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(0.78, 0.1)
	title.Position = UDim2.fromScale(0.11, 0.59)
	title.Text = `ZONE {zone} - {string.upper(definition.name)}`
	StudStyle.scaledText(title, 60, 3)
	title.ZIndex = 2
	title.Parent = gui

	local status = title:Clone()
	status.Name = "Status"
	status.Position = UDim2.fromScale(0.13, 0.73)
	status.Size = UDim2.fromScale(0.74, 0.08)
	status.Parent = gui
	CollectionService:AddTag(barrier, "ExpeditionGate")
	WorldService.gates[zone] = barrier
end

local function grassFloor(hub: Instance)
	local tile = 10
	local cols = math.ceil(W.hubSize / tile)
	local rows = math.ceil(W.hubDepth / tile)
	local width, depth = W.hubSize / cols, W.hubDepth / rows
	for x = 1, cols do
		for z = 1, rows do
			local pos = Vector3.new(
				(x - 0.5) * width - W.hubSize / 2,
				W.groundY - 0.5,
				(z - 0.5) * depth - W.hubDepth / 2
			)
			local part = surface(
				"Grass",
				pos,
				Vector3.new(width, 1, depth),
				if (x + z) % 2 == 0 then P.grass else P.grassLight,
				hub
			)
			part.CanCollide = true
			local tint = part.Color:Lerp(Color3.new(1, 1, 1), 0.12)
			for _, dx in { -0.25, 0.25 } do
				for _, dz in { -0.25, 0.25 } do
					surface(
						"GrassStud",
						pos + Vector3.new(width * dx, 0.54, depth * dz),
						Vector3.new(1.65, 0.08, 1.65),
						tint,
						hub
					)
				end
			end
		end
	end
end

local function crossing(pos: Vector3, depth: number, parent: Instance)
	local ground = surface(
		"ZoneWalk",
		pos - Vector3.new(0, 0.5, 0),
		Vector3.new(W.arenaSize, 1, depth + 1),
		PATH,
		parent
	)
	ground.CanCollide = true
	ground.CanQuery = true
	for _, side in { -1, 1 } do
		cliff("TrailEdge", pos + Vector3.new(side * W.arenaSize / 2, 0, 0), 3, depth + 1, parent)
	end
end

-- Every hub is built at World 1's coordinates inside a Model, then moved to its
-- world's origin in one step, so the layout numbers below stay World 1's (the
-- blueprint) for every world.
local function buildHub(worldIndex: number)
	local def = Worlds.list[worldIndex]
	local hub = Instance.new("Model")
	hub.Name = if worldIndex == 1 then "Hub" else `Hub{worldIndex}`
	hub:SetAttribute("World", worldIndex)

	grassFloor(hub)

	local y = W.groundY
	-- Built at World 1's coordinates like the rest of the hub, then moved with it.
	-- Every player's RespawnLocation names one of these (ZoneService). If Roblox
	-- still spawns someone in the wrong hub, ZoneService moves them to their world.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = WorldService.hubSpawn(1) - Vector3.new(0, 4, 0)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = hub
	WorldService.spawns[worldIndex] = spawn

	local hx, hz = W.hubSize / 2, W.hubDepth / 2
	for _, side in { -1, 1 } do
		cliff("HubCliff", Vector3.new(side * hx, y, 0), 4, W.hubDepth, hub)
		cliff(
			"TrailShoulder",
			Vector3.new(side * (hx + W.arenaSize / 2) / 2, y, -hz),
			hx - W.arenaSize / 2,
			4,
			hub
		)
	end
	cliff("HubCliff", Vector3.new(0, y, hz), W.hubSize, 4, hub)
	surface("MainWalk", Vector3.new(0, y + 0.07, -16), Vector3.new(17, 0.14, 90), PATH, hub)
	for z = -48, 18, 11 do
		for _, side in { -1, 1 } do
			local chevron = surface(
				"RouteChevron",
				Vector3.new(side * 1.25, y + 0.16, z),
				Vector3.new(0.55, 0.05, 3.6),
				P.chevron,
				hub
			)
			chevron.CFrame *= CFrame.Angles(0, side * math.rad(-48), 0)
		end
	end
	local depth = -hz - (W.zoneOriginZ + W.arenaSize / 2)
	crossing(Vector3.new(0, y, -hz - depth / 2), depth, hub)
	gate(hub, Vector3.new(0, y, -hz - depth / 2), def.firstZone)

	-- Layout (Selim, 3 December): from spawn facing the gate, the mold shop is on
	-- the left deck, training on the right deck, the hatch garden behind spawn,
	-- Fuse + Teleport in the back-left corner and Rebirth + the VIP altar in the
	-- back-right corner beside the first training pads.
	local shop = Instance.new("Folder")
	shop.Name = "MoldShop"
	shop.Parent = hub
	surface("MoldDeck", Vector3.new(-49, y + 0.1, -19), Vector3.new(44, 0.12, 78), P.shopDeck, shop)
	marker("Molds", Vector3.new(-49, y + 9, 22), "MOLD SHOP", 23, shop)
	-- 2 rows of 5 (Lord, 4 December). Seen from the main walk, each row reads left
	-- to right, cheapest nearest spawn. Molds 1-5 stand in the front row, 6-10 on
	-- a raised back row so they show over the front one. Only the active molds are
	-- built (Core/Molds); parked molds keep their art for later.
	local L = GameConfig.hub.moldShop
	for i, m in Molds.forWorld(worldIndex) do
		local row = math.floor((i - 1) / L.perRow)
		local column = (i - 1) % L.perRow
		local x = L.frontX - row * L.rowSpacing
		local z = L.firstZ - column * L.columnSpacing
		local lift = row * L.backRowLift
		if lift > 0 then
			surface(
				"MoldRiser",
				Vector3.new(x, y + lift / 2, z),
				Vector3.new(L.rowSpacing - 1, lift, L.columnSpacing - 1),
				P.shopRiser,
				shop
			).CanCollide =
				true
		end
		local stand = place(m.id, Vector3.new(x, y + lift, z), shop, L.yaw)
		surface(
			"MoldPlinth",
			Vector3.new(x, y + lift + 0.22, z),
			Vector3.new(8, 0.35, 7),
			P.shopPlinth,
			shop
		)
		sign(
			stand,
			`{m.name}\nx{short(m.multiplier)}\n{if m.price == 0 then "FREE" else short(m.price)}`,
			nil,
			9,
			70,
			1.5,
			{ SignKind = "mold", MoldId = m.id }
		)
		stand:SetAttribute("MoldId", m.id)
		WorldService.moldStands[m.id] = stand
	end

	local training = Instance.new("Folder")
	training.Name = "Training"
	training.Parent = hub
	surface(
		"TrainingDeck",
		Vector3.new(49, y + 0.1, -19),
		Vector3.new(44, 0.12, 78),
		P.trainDeck,
		training
	)
	marker("TrainingSign", Vector3.new(48, y + 9, 21), "TRAIN HERE", 15, training)
	local padSize = GameConfig.training.padSize
	local function trainingPad(
		key: string,
		id: string,
		pos: Vector3,
		lines: string,
		tint: Color3,
		rank: number,
		rebirthsNeeded: number,
		vipOnly: boolean
	)
		-- White rim under each pad so the tier colour pops off the aqua deck.
		surface(
			"TrainingPadRim",
			pos + Vector3.new(0, 0.18, 0),
			Vector3.new(padSize + 1, 0.12, padSize + 1),
			P.trainBorder,
			training
		)
		local pad = surface(
			"TrainingPad" .. key,
			pos + Vector3.new(0, 0.22, 0),
			Vector3.new(padSize, 0.16, padSize),
			P.vivid(tint),
			training
		)
		local display = trainingDisplay(id, pad, rank, tint)
		display:SetAttribute("Accent", tint) -- colours the absorb orbs (AbsorbController)
		table.insert(
			WorldService.trainingPads,
			{ key = key, world = worldIndex, pad = pad, display = display }
		)
		sign(display, lines, nil, 13, 60, 1.6, {
			SignKind = "training",
			RebirthsNeeded = rebirthsNeeded,
			VipOnly = vipOnly,
		})
	end
	for i, tier in Balance.training do
		local x = if i <= 5 then 37 else 60
		local z = 13 - ((i - 1) % 5) * 16
		local requirement = if tier.rebirthsNeeded == 0
			then ""
			else `\n{tier.rebirthsNeeded} rebirths`
		trainingPad(
			tostring(i),
			tier.id,
			Vector3.new(x, y, z),
			`{i} - {tier.name}\nx{short(tier.perRep)}{requirement}`,
			Color3.fromHex(TRAINING_COLORS[i]),
			i,
			tier.rebirthsNeeded,
			false
		)
	end
	local vip = Balance.vipTraining
	trainingPad(
		"vip",
		vip.id,
		Vector3.new(60, y, 44),
		`{vip.name}\nx{short(vip.perRep)}\nVIP only`,
		P.vipGold,
		#TRAINING_COLORS + 1,
		0,
		true
	)

	local gardenCenter = Vector3.new(0, y + 0.18, 43)
	surface("HatchDeck", gardenCenter, Vector3.new(54, 0.3, 29), P.hatchDeck, hub)
	for _, side in { -1, 1 } do
		surface(
			"GardenEdging",
			gardenCenter + Vector3.new(0, 0.22, side * 14.25),
			Vector3.new(54, 0.35, 0.8),
			P.hatchEdging,
			hub
		)
	end
	for i = 1, 12 do
		local x = gardenCenter.X - 24 + (i - 1) * 4.35
		local z = gardenCenter.Z + (if i % 2 == 0 then -12.6 else 12.6)
		local flower = Vector3.new(x, y + 0.35, z)
		surface(
			"GardenStem",
			flower + Vector3.new(0, 0.55, 0),
			Vector3.new(0.26, 1.1, 0.26),
			P.flowerStem,
			hub
		)
		local cap = P.flowerCaps[(i - 1) % #P.flowerCaps + 1]
		surface(
			"GardenCap",
			flower + Vector3.new(0, 1.16, 0),
			Vector3.new(1.2, 0.38, 1.2),
			cap,
			hub
		)
	end
	-- High enough to read above the egg signs (their tops are ~12.5 studs up) from the plaza.
	marker("HatchSign", Vector3.new(0, y + 16, 56), "HATCH SPORES", 22, hub)
	for i, e in Balance.eggs do
		local stand = place(e.id, Vector3.new(18 - (i - 1) * 18, y + 0.3, 45), hub)
		sign(
			stand,
			`Egg {i}\n{short(e.price)} coins`,
			nil,
			12,
			90,
			1.8,
			{ SignKind = "egg", EggIndex = i }
		)
		table.insert(WorldService.eggStands, { index = i, world = worldIndex, stand = stand })
	end

	local prefix = def.hubPrefix
	local fuse = place(prefix .. "fuse_station", Vector3.new(-40, y, 44), hub)
	local rebirth = place(prefix .. "rebirth_station", Vector3.new(40, y, 44), hub)
	sign(fuse, "Fuse spores", nil, 13)
	sign(rebirth, "Rebirth", nil, 14)
	-- Teleport Station in the back-left corner where the VIP station stood (Lord,
	-- 4 December: VIP is bought in the store only, so the hub has no VIP stand).
	local T = GameConfig.hub.teleport
	local teleport = place(prefix .. "teleport_station", Vector3.new(T.x, y, T.z), hub, T.yaw)
	sign(teleport, "Teleport", nil, 14)
	table.insert(WorldService.stations.fuse, fuse)
	table.insert(WorldService.stations.rebirth, rebirth)
	table.insert(WorldService.stations.teleport, teleport)

	hub:PivotTo(hub:GetPivot() + origin(worldIndex))
	hub.Parent = world
end

-- The World Portal (D1) stands in the middle of a world's last arena's far wall,
-- facing the arena. Walking into it takes the player to the next world's hub
-- once that world is open; each client shows it open or closed (WorldPortalController).
local function worldPortal(folder: Instance, center: Vector3, zone: number, nextWorld: number)
	local G = GameConfig.worldPortal
	local half = W.arenaSize / 2
	local base = center + Vector3.new(0, 0, -half + G.wallInset)
	local arch = place(G.id, base, folder, math.pi)
	arch:SetAttribute("WorldPortalZone", zone)
	local size = Vector3.new(G.triggerSize.x, G.triggerSize.y, G.triggerSize.z)
	local trigger = invisiblePart(
		"WorldPortalTrigger",
		size,
		CFrame.new(base + Vector3.new(0, size.Y / 2, size.Z / 2 + 0.5)),
		false,
		folder
	)
	trigger:SetAttribute("WorldPortalZone", zone)
	trigger:SetAttribute("TargetWorld", nextWorld)
	trigger:SetAttribute("TargetName", Worlds.list[nextWorld].name)
	CollectionService:AddTag(trigger, "WorldPortal")
	local label = marker(
		"WorldPortalSign",
		base + Vector3.new(0, size.Y + 2, 2),
		`TO {string.upper(Worlds.list[nextWorld].name)}\nCLEAR ZONE {zone} TO OPEN`,
		22,
		folder
	)
	local board = SignText.find(label)
	if board then
		board:SetAttribute("SignKind", "worldportal")
		board:SetAttribute("WorldPortalZone", zone)
	end
	onTouch(trigger, function(player)
		for _, cb in portalCallbacks do
			cb(player, zone)
		end
	end)
end

local function buildArena(i: number)
	local z = Balance.zones[i]
	local folder = Instance.new("Folder")
	folder.Name = string.format("Zone%02d", i)
	folder.Parent = world

	local c = WorldService.arenaCenter(i)
	local floor = Assets.get(z.id)
	-- Keep the themed floor art and its glow and glass (lava cracks, puddles, ice).
	-- The arena art is a bigger diorama than one zone's slot, so pieces that would
	-- reach into the next zone (rims, volcanoes, back walls) are dropped. Pieces
	-- under the floor (a lava sea, water) stay: neighbours' floors cover the overlap.
	local pivot = floor:GetPivot()
	local reachZ = W.zoneSpacing / 2 + 4
	local reachX = W.arenaSize * 1.2
	for _, child in floor:GetChildren() do
		if child:IsA("BasePart") then
			if child.Name == "Body" and Assets.isReal(z.id) then
				child.CanCollide = false
				child.CanQuery = false
			elseif child ~= floor.PrimaryPart then
				local keep = false
				if Assets.isReal(z.id) and child.Name ~= "Floor" then
					local rel = pivot:ToObjectSpace(child.CFrame)
					local r = rel.Rotation
					local s = child.Size
					local extent = Vector3.new(
						math.abs(r.XVector.X) * s.X
							+ math.abs(r.YVector.X) * s.Y
							+ math.abs(r.ZVector.X) * s.Z,
						math.abs(r.XVector.Y) * s.X
							+ math.abs(r.YVector.Y) * s.Y
							+ math.abs(r.ZVector.Y) * s.Z,
						math.abs(r.XVector.Z) * s.X
							+ math.abs(r.YVector.Z) * s.Y
							+ math.abs(r.ZVector.Z) * s.Z
					) / 2
					local underFloor = rel.Position.Y + extent.Y <= 0
					-- Within this zone's slot, reaching into the walled arena, and not
					-- floating above the cliff tops (those read as ghosts in the sky).
					local fits = math.abs(rel.Position.Z) + extent.Z <= reachZ
						and math.abs(rel.Position.X) + extent.X <= reachX
						and math.abs(rel.Position.X) - extent.X < W.arenaSize / 2
						and rel.Position.Y - extent.Y < W.wallHeight
					keep = underFloor or fits
					if underFloor and not fits then
						-- Neighbouring seas overlap: stagger them so they never z-fight.
						child.CFrame -= Vector3.yAxis * (0.03 * i)
					end
				end
				if keep then
					child.CanCollide = false
					child.CanQuery = false
					child.CanTouch = false
					child.CastShadow = false
				else
					child:Destroy()
				end
			end
		end
	end
	if Assets.isReal(z.id) then
		if floor.PrimaryPart then
			floor.PrimaryPart.CanCollide = false
			floor.PrimaryPart.CanQuery = false
		end
		floor:PivotTo(CFrame.new(c - Vector3.new(0, 0.63, 0)))
		floor.Parent = folder
	end
	local walkable = surface(
		"ArenaFloor",
		c - Vector3.new(0, 0.5, 0),
		Vector3.new(W.arenaSize, 1, W.arenaSize),
		GROUND,
		folder
	)
	walkable.CanQuery = true
	walkable.CanCollide = true
	walkable.Transparency = if Assets.isReal(z.id) then 1 else 0
	walkable.TopSurface = Enum.SurfaceType.Studs

	local half = W.arenaSize / 2
	local hue = (0.12 + i * 0.071) % 1
	local soil = GROUND:Lerp(Color3.fromHSV(hue, 0.46, 0.45), 0.5)
	local cap = Color3.fromHSV(hue, 0.43, 0.73)
	for _, side in { -1, 1 } do
		cliff("ArenaCliff", c + Vector3.new(side * half, 0, 0), 3, W.arenaSize, folder, soil, cap)
	end
	local worldIndex = Worlds.ofZone(i) or 1
	local lastOfWorld = Worlds.isLastZone(i)
	if lastOfWorld then
		cliff("EndCliff", c - Vector3.new(0, 0, half), W.arenaSize, 3, folder, soil, cap)
		if Worlds.get(worldIndex + 1) then
			worldPortal(folder, c, i, worldIndex + 1)
		end
	end

	surface("EntryApron", c + Vector3.new(0, 0.1, 39), Vector3.new(43, 0.13, 9), PATH, folder)
	surface("FinishApron", c + Vector3.new(0, 0.1, -38), Vector3.new(68, 0.13, 12), PATH, folder)

	local exitPos = c + Vector3.new(34, 0, -40)
	local exit = surface(
		"BackToHub",
		exitPos + Vector3.new(0, 0.2, 0),
		Vector3.new(12, 0.35, 8),
		Color3.fromHex("F2D545"),
		folder
	)
	exit.CanTouch = true
	marker("ExitSign", exitPos, "EXIT RUN", 10, folder)
	onTouch(exit, function(player)
		for _, cb in exitCallbacks do
			cb(player)
		end
	end)

	local cashPos = c + Vector3.new(-34, 0, -40)
	local cash = surface(
		"CashOut",
		cashPos + Vector3.new(0, 0.22, 0),
		Vector3.new(14, 0.38, 9),
		Color3.fromHex("D98AF5"),
		folder
	)
	WorldService.cashPads[i] = cash
	local cashSign = marker(
		"CashOutSign",
		cashPos + Vector3.new(0, 1.5, 0),
		"CASH OUT\nCLEAR THE ZONE",
		17,
		folder
	)
	local cashBoard = SignText.find(cashSign)
	if cashBoard then
		cashBoard:SetAttribute("SignKind", "cashout")
	end
	if not lastOfWorld then
		local midpoint = c.Z - W.zoneSpacing / 2
		crossing(Vector3.new(c.X, c.Y, midpoint), W.zoneSpacing - W.arenaSize, folder)
		gate(folder, Vector3.new(c.X, c.Y, midpoint), i + 1)
	end
end

function WorldService.start()
	local made = Assets.ensurePlaceholders()
	print(`[WorldService] {made} placeholders created in ReplicatedStorage/Assets`)

	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	for w, def in Worlds.list do
		P = HubPalette.forWorld(w)
		PATH = P.path
		buildHub(w)
		for i = def.firstZone, math.min(def.lastZone, #Balance.zones) do
			buildArena(i)
		end
	end
	P = HubPalette
	PATH = P.path
end

-- Jumps between worlds cover thousands of studs. With streaming on, load the
-- destination first so the player never lands before the floor exists.
local FAR_TELEPORT = 1000

function WorldService.teleport(player: Player, cf: CFrame)
	local character = player.Character
	if not character then
		return
	end
	local from = character:GetPivot().Position
	if workspace.StreamingEnabled and (from - cf.Position).Magnitude > FAR_TELEPORT then
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(cf.Position)
			end)
			if player.Character == character then
				character:PivotTo(cf)
			end
		end)
		return
	end
	character:PivotTo(cf)
end

return WorldService
