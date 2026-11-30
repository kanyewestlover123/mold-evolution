--!strict
-- WorldService: builds the hub and the 20 arenas at server start.
-- The walkable layout is built here; set pieces are resolved by manifest ID.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Format = require(Shared.Format)

local HubStudData = require(script.Parent.HubStudData)

local WorldService = {}

local W = GameConfig.world

local world: Folder
WorldService.moldStands = {} :: { [string]: Model }
WorldService.eggStands = {} :: { [number]: Model }
WorldService.trainingPads = {} :: { [string]: BasePart }
WorldService.cashPads = {} :: { [number]: BasePart }
WorldService.stations = {} :: { [string]: Model } -- fuse, rebirth, vip

local portalCallbacks: { (Player, number, BasePart, boolean) -> () } = {}
local exitCallbacks: { (Player) -> () } = {}

-- Stand a model on `pos` (bottom centre), turned by `yaw`. Placed by its
-- bounding box, never by its pivot: Assets.get sets a PrimaryPart, and a
-- Model's pivot follows its PrimaryPart, which is rarely the middle.
local function place(
	id: string,
	pos: Vector3,
	parent: Instance,
	yaw: number?,
	scale: number?
): Model
	local m = Assets.get(id)
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:PivotTo(CFrame.Angles(0, yaw or 0, 0))
	local box, size = m:GetBoundingBox()
	local bottom = box.Position - Vector3.new(0, size.Y / 2, 0)
	m:PivotTo(m:GetPivot() + (pos - bottom))
	-- Live station copy already identifies these placeholder models.
	for _, child in m:GetDescendants() do
		if child:IsA("BillboardGui") and child.Name == "PlaceholderLabel" then
			child.Enabled = false
		end
	end
	m.Parent = parent
	return m
end

-- Blender coordinates use the activity's ground position as the origin.
local function studProp(id: string, pos: Vector3, parent: Instance, yaw: number?): Model
	local model = Instance.new("Model")
	model.Name = id
	local origin = CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0)
	for _, block in (HubStudData :: any)[id] do
		local name, x, y, z, width, height, depth, hex, studs = table.unpack(block)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(width, height, depth)
		part.CFrame = origin * CFrame.new(x, y, z)
		part.Color = Color3.fromHex(hex)
		part.Material = Enum.Material.Plastic
		part.TopSurface = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = model
	end
	local anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.CFrame = origin + Vector3.new(0, if id:match("^egg_") then 2.3 else 1.6, 0)
	anchor.Size = Vector3.one
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Parent = model
	model.PrimaryPart = anchor
	model.Parent = parent
	return model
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

-- Signs are sized in STUDS (UDim2 scale on a BillboardGui), so they shrink
-- with distance like the stands do and never overlap their neighbours.
-- `width` should stay below the spacing between stands in that row.
local SIGN_LINE_STUDS = 2
local SIGN_NEAR_LIMIT_STUDS = 24

local function sign(
	model: Model,
	lines: string,
	height: number?,
	width: number?,
	accent: Color3?,
	maxDistance: number?,
	lineStuds: number?
)
	local part = model.PrimaryPart
	if not part then
		return
	end
	local _, newlines = lines:gsub("\n", "")
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoSign"
	local signHeight = (newlines + 1) * (lineStuds or SIGN_LINE_STUDS)
	local inHub = model:FindFirstAncestor("Hub") ~= nil
	gui.Size = if inHub
		then UDim2.fromOffset(
			math.clamp((width or 9) * 11, 78, 200),
			math.clamp((newlines + 1) * 17, 23, 62)
		)
		else UDim2.fromScale(width or 9, signHeight)
	-- Bottom edge 2.2 studs above the top, clear of the placeholder ID label.
	gui.StudsOffset = Vector3.new(0, (height or part.Size.Y / 2) + 2.2 + signHeight / 2, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 115
	-- Up close, stop growing: standing at a stand must not fill the screen.
	gui.DistanceLowerLimit = SIGN_NEAR_LIMIT_STUDS
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = if accent then 0 else 1
	t.BackgroundColor3 = accent or Color3.fromHex("3C4249")
	t.BorderSizePixel = 0
	t.TextColor3 = Color3.fromHex("F4F7F2")
	t.TextStrokeTransparency = 0
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	if accent then
		local rounding = Instance.new("UICorner")
		rounding.CornerRadius = UDim.new(0.2, 0)
		rounding.Parent = t
		local border = Instance.new("UIStroke")
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Color = Color3.fromHex("14181B")
		border.Thickness = 2
		border.Parent = t
		if not inHub then
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = 90
			gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(162, 162, 162))
			gradient.Parent = t
		end
	end
	t.Text = lines
	t.Parent = gui
	gui.Parent = part
end

local function onTouch(trigger: BasePart, cb: (Player) -> ())
	local cooldown: { [Player]: number } = {}
	trigger.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local now = os.clock()
		if cooldown[player] and now - cooldown[player] < 1 then
			return
		end
		cooldown[player] = now
		cb(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		cooldown[p] = nil
	end)
end

-- The hub has one main route. Side decks house the activities; the corridor
-- ends at a single expedition entrance.
local GROUND = Color3.fromHex("8D6859")
local WALL = Color3.fromHex("593F40")
local PATH = Color3.fromHex("A38D66")
local PATH_EDGE = Color3.fromHex("6E6048")
local TRAIN = Color3.fromHex("557453")
local PORTAL = Color3.fromHex("377B78")
local GOLD = Color3.fromHex("E0A83C")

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

local function marker(
	name: string,
	pos: Vector3,
	lines: string,
	width: number,
	color: Color3,
	parent: Instance
): Model
	local model = Instance.new("Model")
	model.Name = name
	local anchor = invisiblePart("SignAnchor", Vector3.one, CFrame.new(pos), false, model)
	anchor.CanTouch = false
	model.PrimaryPart = anchor
	model.Parent = parent
	sign(model, lines, 0, width, color)
	return model
end

function WorldService.hubSpawn(): CFrame
	return CFrame.new(0, W.groundY + 4, GameConfig.hub.spawnZ)
end

function WorldService.arenaCenter(zoneIndex: number): Vector3
	return Vector3.new(0, W.groundY, W.zoneOriginZ - (zoneIndex - 1) * W.zoneSpacing)
end

function WorldService.arenaEntrance(zoneIndex: number): CFrame
	local c = WorldService.arenaCenter(zoneIndex)
	local half = W.arenaSize / 2
	return CFrame.new(c + Vector3.new(0, 4, half - W.entranceInset))
end

function WorldService.onPortal(cb: (Player, number, BasePart, boolean) -> ())
	table.insert(portalCallbacks, cb)
end

function WorldService.onExit(cb: (Player) -> ())
	table.insert(exitCallbacks, cb)
end

-- The writing on a zone screen, seen from the side players walk up from (+Z).
-- The client recolours the screen and rewrites the Status line per player
-- (locked until every enemy in the zone before it is infected).
local function screenText(screen: Part, zone: number)
	local z = Balance.zones[zone]
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScreenGui"
	gui.Face = Enum.NormalId.Back -- +Z, toward the player walking up
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Parent = screen
	local function line(name: string, text: string, y: number, height: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.05, y)
		t.Size = UDim2.fromScale(0.9, height)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = color
		t.TextStrokeTransparency = 0
		t.Text = text
		t.Parent = gui
		return t
	end
	line("Zone", `Zone {zone}`, 0.06, 0.2, Color3.fromHex("FFD12E"))
	line("Name", z.name, 0.27, 0.16, Color3.fromHex("F4F7F2"))
	line(
		"Recommended",
		`Recommended strength: {Format.short(z.recommendedIS)}`,
		0.47,
		0.11,
		Color3.fromHex("F4F7F2")
	)
	line("Status", "Walk in to enter", 0.72, 0.12, Color3.fromHex("6BD12F"))
end

-- A zone gate: a doorway with a see-through screen across it, like a stage
-- door. The screen is solid; walking into it opens the gate popup (once the
-- zone before it is cleared), and going in teleports the player through.
local function gate(parent: Instance, pos: Vector3, zone: number, fromArena: boolean)
	local z = Balance.zones[zone]
	local portal = if fromArena
		then place(z.portalId, pos, parent)
		else studProp("hub_bread_box_entry", pos, parent)
	if fromArena and not Assets.isReal(z.portalId) and portal.PrimaryPart then
		portal.PrimaryPart.Transparency = 1
	end
	local G = GameConfig.gate
	if fromArena then
		local halfOpening = G.width / 2
		for _, x in { -1, 1 } do
			surface(
				"GatePillar",
				pos + Vector3.new(x * (halfOpening + 1), (G.height + 1) / 2, 0),
				Vector3.new(2, G.height + 1, 3),
				PORTAL,
				portal
			)
		end
		surface(
			"GateLintel",
			pos + Vector3.new(0, G.height + 1, 0),
			Vector3.new(G.width + 4, 2, 3),
			PATH,
			portal
		)
	end
	surface(
		"GateThreshold",
		pos + Vector3.new(0, 0.19, 1.5),
		Vector3.new(G.width, 0.25, 6),
		PORTAL,
		portal
	)
	-- A dim passage behind the screen, so it reads as a doorway.
	local back = surface(
		"Doorway",
		pos + Vector3.new(0, G.height / 2, -1.2),
		Vector3.new(G.width, G.height, 0.4),
		Color3.fromHex("1B2230"),
		portal
	)
	back.Material = Enum.Material.SmoothPlastic
	local screen = surface(
		"ZoneScreen",
		pos + Vector3.new(0, G.height / 2, 0),
		Vector3.new(G.width, G.height, 0.4),
		Color3.fromHex("2FB2FF"),
		portal
	)
	screen.Material = Enum.Material.Glass
	screen.Transparency = 0.35
	screen.CanCollide = true
	screen:SetAttribute("Zone", zone)
	screen:SetAttribute("FromArena", fromArena)
	CollectionService:AddTag(screen, "ZoneScreen")
	screenText(screen, zone)
	local trigger = invisiblePart(
		"Trigger",
		Vector3.new(G.width, 7, 6),
		CFrame.new(pos + Vector3.new(0, 3, 0)),
		false,
		portal
	)
	onTouch(trigger, function(player)
		for _, cb in portalCallbacks do
			cb(player, zone, trigger, fromArena)
		end
	end)
end

local TIER_COLORS = {
	Color3.fromHex("91A765"),
	Color3.fromHex("72A19A"),
	Color3.fromHex("AE8587"),
	Color3.fromHex("C9A258"),
}

local function disc(
	name: string,
	pos: Vector3,
	radius: number,
	height: number,
	color: Color3,
	parent: Instance
): Part
	local part = surface(name, pos, Vector3.new(height, radius * 2, radius * 2), color, parent)
	part.Shape = Enum.PartType.Cylinder
	part.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	return part
end

-- A price plate on the front edge of a ladder step, tilted back toward
-- spawn. Named InfoSign so InventoryController can show OWNED / EQUIPPED /
-- affordable per player, the same as a floating sign.
local function pricePlate(stand: Model, edge: Vector3, mold: any)
	local plate = Instance.new("Part")
	plate.Name = "PricePlate"
	plate.Size = Vector3.new(7.6, 2.4, 0.2)
	plate.CFrame = CFrame.new(edge + Vector3.new(0, 1.0, -0.55)) * CFrame.Angles(math.rad(28), 0, 0)
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanTouch = false
	plate.CanQuery = false
	plate.Material = Enum.Material.SmoothPlastic
	plate.Color = Color3.fromHex("14181B")
	plate.Parent = stand
	local gui = Instance.new("SurfaceGui")
	gui.Name = "InfoSign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Parent = plate
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -8, 1, -8)
	t.Position = UDim2.fromOffset(4, 4)
	t.BackgroundColor3 = TRAIN
	t.BorderSizePixel = 0
	t.TextColor3 = Color3.fromHex("F4F7F2")
	t.TextStrokeTransparency = 0
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Text = `{mold.name}\n×{Format.short(mold.multiplier)}  ·  {if mold.price == 0
		then "FREE"
		else Format.short(mold.price)}`
	t.Parent = gui
	local rounding = Instance.new("UICorner")
	rounding.CornerRadius = UDim.new(0.18, 0)
	rounding.Parent = t
end

-- Mold ladder: steps rising away from spawn, cheapest mold on the lowest step.
-- Each step is walkable (rise under the auto-step height) and lit along its
-- front edge in its tier colour, so the climb reads from across the hub.
local function buildMoldLadder(hub: Instance, y: number)
	local L = GameConfig.hub.ladder
	local shop = Instance.new("Folder")
	shop.Name = "MoldShop"
	shop.Parent = hub
	local steps = math.ceil(#Balance.molds / L.perStep)
	local width = (L.perStep - 1) * L.spacing + 10
	for k = 1, steps do
		local tint = TIER_COLORS[(k - 1) % #TIER_COLORS + 1]
		local top = y + k * L.stepRise
		local z0 = L.frontZ + (k - 1) * L.stepDepth
		local step = surface(
			`LadderStep{k}`,
			Vector3.new(0, y + k * L.stepRise / 2, z0 + L.stepDepth / 2),
			Vector3.new(width, k * L.stepRise, L.stepDepth),
			WALL:Lerp(Color3.fromHex("2E2433"), 0.35),
			shop
		)
		step.CanCollide = true
		step.Material = Enum.Material.Plastic
		-- Tread: a lighter top so each level reads as its own shelf.
		local tread = surface(
			`LadderTread{k}`,
			Vector3.new(0, top + 0.04, z0 + L.stepDepth / 2),
			Vector3.new(width - 0.4, 0.08, L.stepDepth - 0.4),
			PATH:Lerp(tint, 0.12),
			shop
		)
		tread.TopSurface = Enum.SurfaceType.Studs
		-- A colored edge makes each shelf visible from the plaza.
		surface(
			`LadderEdge{k}`,
			Vector3.new(0, top - 0.25, z0 - 0.06),
			Vector3.new(width, 0.3, 0.12),
			tint,
			shop
		)
		marker(
			`LadderTier{k}`,
			Vector3.new(width / 2 + 2.2, top + 1.2, z0 + L.stepDepth / 2),
			`TIER {k}`,
			6,
			tint:Lerp(Color3.new(0, 0, 0), 0.45),
			shop
		)
	end
	for i, m in Balance.molds do
		local k = math.ceil(i / L.perStep)
		local col = (i - 1) % L.perStep
		-- Seen from spawn (looking +Z), +X is on the left: cheapest on the left.
		local x = (L.perStep - 1) * L.spacing / 2 - col * L.spacing
		local top = y + k * L.stepRise
		local z = L.frontZ + (k - 1) * L.stepDepth + L.stepDepth / 2
		local tint = TIER_COLORS[(k - 1) % #TIER_COLORS + 1]
		local pedestal = surface(
			`Pedestal_{m.id}`,
			Vector3.new(x, top + 0.2, z),
			Vector3.new(7.4, 0.4, 6.2),
			tint:Lerp(WALL, 0.25),
			shop
		)
		pedestal.TopSurface = Enum.SurfaceType.Studs
		local stand = place(m.id, Vector3.new(x, top + 0.4, z), shop, math.pi)
		local bounds = stand:GetExtentsSize()
		local scale =
			math.min(7.35 / math.max(bounds.X, bounds.Z, 0.1), 7.8 / math.max(bounds.Y, 0.1))
		stand:ScaleTo(stand:GetScale() * scale)
		local box, dimensions = stand:GetBoundingBox()
		stand:PivotTo(
			stand:GetPivot()
				+ (
					Vector3.new(x, top + 0.4, z)
					- box.Position
					+ Vector3.new(0, dimensions.Y / 2, 0)
				)
		)
		pricePlate(stand, Vector3.new(x, top, L.frontZ + (k - 1) * L.stepDepth), m)
		stand:SetAttribute("MoldId", m.id)
		stand:SetAttribute("MoldIndex", i)
		WorldService.moldStands[m.id] = stand
	end
	-- Selim's storefront as the backdrop behind the top step.
	local back = L.frontZ + steps * L.stepDepth + 2
	local facade = studProp("hub_mold_shop", Vector3.new(0, y + 5, back), shop, math.pi)
	sign(facade, "MOLD SHOP", 10.1, 16, nil, 65)
end

-- Training: a round spot to stand on beside the path, the object behind it
-- facing the path. Gains come from standing on the spot (TrainingService).
local function buildTraining(hub: Instance, y: number)
	local T = GameConfig.hub.training
	local r = GameConfig.training.padRadius
	local training = Instance.new("Folder")
	training.Name = "Training"
	training.Parent = hub
	local function station(
		key: string,
		id: string,
		padPos: Vector3,
		facing: Vector3,
		lines: string,
		tint: Color3
	)
		local rim = surface(
			`TrainingRim{key}`,
			padPos + Vector3.new(0, 0.12, 0),
			Vector3.new(r * 2 + 0.9, 0.24, r * 2 + 0.9),
			tint,
			training
		)
		rim.Material = Enum.Material.Plastic
		rim.TopSurface = Enum.SurfaceType.Studs
		local pad =
			disc(`TrainingPad{key}`, padPos + Vector3.new(0, 0.2, 0), r, 0.4, TRAIN, training)
		pad.Material = Enum.Material.Plastic
		pad:SetAttribute("PadKey", key)
		rim:SetAttribute("PadKey", key)
		WorldService.trainingPads[key] = pad
		local objectPos = padPos - facing * (r + T.objectBack - 2)
		local yaw = math.atan2(-facing.X, -facing.Z)
		local object = studProp(id, objectPos, training, yaw)
		object:SetAttribute("PadKey", key)
		local center, bounds = object:GetBoundingBox()
		sign(
			object,
			lines,
			center.Position.Y + bounds.Y / 2 - object:GetPivot().Position.Y - 1.35,
			8,
			nil,
			29,
			1.12
		)
	end
	for i, tier in Balance.training do
		local row = if i <= 5 then 1 else -1
		local x = T.firstX - ((i - 1) % 5) * T.pitch
		local gain = tier.perRep
			* Balance.params.baseGainPerRep
			* GameConfig.training.passiveRepsPerSecond
		local requirement = if tier.rebirthsNeeded == 0
			then ""
			else `\nNeeds {tier.rebirthsNeeded} rebirths`
		station(
			tostring(i),
			tier.id,
			Vector3.new(x, y, row * T.rowZ),
			Vector3.new(0, 0, -row), -- face the path at z = 0
			`{tier.name}\n+{Format.short(gain)} strength/sec{requirement}`,
			if i == 1 then Color3.fromHex("ADB66B") else Color3.fromHex("728A66")
		)
	end
	local vip = Balance.vipTraining
	station(
		"vip",
		vip.id,
		Vector3.new(T.vipX, y, 0),
		Vector3.new(1, 0, 0),
		`{vip.name}\nVIP only`,
		GOLD
	)
end

local function buildHatchGarden(hub: Instance, y: number)
	local E = GameConfig.hub.eggs
	local garden = Instance.new("Folder")
	garden.Name = "HatchGarden"
	garden.Parent = hub
	-- The garden's front (its glowing stepping stones) faces the plaza (-X).
	studProp("hub_egg_area", Vector3.new(E.eggX, y, 0), garden, -math.pi / 2)
	marker("HatchSign", Vector3.new(E.eggX + 9, y + 7.5, 0), "HATCH SPORES", 13, WALL, garden)
	local n = #Balance.eggs
	for i, e in Balance.eggs do
		local z = (i - (n + 1) / 2) * E.spacing
		local stand = studProp(e.id, Vector3.new(E.eggX, y + 1.8, z), garden, math.pi / 2)
		sign(stand, `Egg {i}\n{Format.short(e.price)} coins`, 1.25, 8, nil, 35, 1.4)
		WorldService.eggStands[i] = stand
	end
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = world
	local H = GameConfig.hub

	local y = W.groundY
	studProp("hub_ground", Vector3.new(0, y - 0.175, 0), hub)
	invisiblePart(
		"HubFloor",
		Vector3.new(W.hubSize, 1, W.hubSize),
		CFrame.new(0, y - 0.5, 0),
		true,
		hub
	)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = WorldService.hubSpawn() - Vector3.new(0, 4, 0)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = hub

	local half = W.hubSize / 2
	for i, cf in
		{
			CFrame.new(0, 10, -half),
			CFrame.new(0, 10, half),
			CFrame.new(-half, 10, 0) * CFrame.Angles(0, math.pi / 2, 0),
			CFrame.new(half, 10, 0) * CFrame.Angles(0, math.pi / 2, 0),
		}
	do
		invisiblePart(`HubWall{i}`, Vector3.new(W.hubSize, 20, 2), cf, true, hub)
	end
	-- Nothing to do behind the zone gate: a wall right behind its doorway,
	-- wall to wall and taller than any jump, closes that strip off.
	invisiblePart(
		"HubGateBackWall",
		Vector3.new(W.hubSize, 40, 2),
		CFrame.new(0, 20, H.gateZ - 2.6),
		true,
		hub
	)

	-- Paths: one main walk from the ladder to the gate, one cross path
	-- through the plaza (training west, hatch garden east). Each path has a
	-- darker border under it, like the reference's outlined walkways. Every
	-- surface sits at its own height (0.03 apart or more) so none flicker.
	local function path(name: string, center: Vector3, size: Vector2, base: number)
		surface(
			name .. "Border",
			center + Vector3.new(0, base, 0),
			Vector3.new(size.X + 1.6, 0.06, size.Y + 1.6),
			PATH_EDGE,
			hub
		)
		local fill = surface(
			name,
			center + Vector3.new(0, base + 0.04, 0),
			Vector3.new(size.X, 0.06, size.Y),
			PATH,
			hub
		)
		fill.Material = Enum.Material.Plastic
		fill.TopSurface = Enum.SurfaceType.Studs
	end
	local walkStart = H.ladder.frontZ
	local walkEnd = H.gateZ
	path(
		"MainWalk",
		Vector3.new(0, y, (walkStart + walkEnd) / 2),
		Vector2.new(H.walkWidth, walkStart - walkEnd),
		0.08
	)
	local westEnd = H.training.vipX - 4
	local eastEnd = H.eggs.gardenX - 16
	path(
		"CrossPath",
		Vector3.new((westEnd + eastEnd) / 2, y, 0),
		Vector2.new(eastEnd - westEnd, H.crossWidth),
		0.16
	)
	for _, court in { { "Plaza", 0, 20 }, { "SpawnCourt", H.spawnZ, 15 } } do
		local name, z, width = court[1] :: string, court[2] :: number, court[3] :: number
		path(name, Vector3.new(0, y, z), Vector2.new(width, width), 0.25)
	end

	gate(hub, Vector3.new(0, y, H.gateZ), 1, false)

	buildMoldLadder(hub, y)
	buildTraining(hub, y)
	buildHatchGarden(hub, y)

	local S = H.stations
	WorldService.stations.fuse =
		studProp("hub_fuse_station", Vector3.new(S.fuse.x, y, S.fuse.z), hub, math.pi)
	WorldService.stations.rebirth =
		studProp("hub_rebirth_station", Vector3.new(S.rebirth.x, y, S.rebirth.z), hub, math.pi)
	WorldService.stations.vip =
		studProp("hub_vip_area", Vector3.new(S.vip.x, y, S.vip.z), hub, math.pi)
	sign(WorldService.stations.fuse, "Fuse spores", 2.8, 11, nil, 44)
	sign(WorldService.stations.rebirth, "Rebirth\nLevel 100", 2.8, 11, nil, 44)
	sign(WorldService.stations.vip, "VIP", 2.8, 7, nil, 44)
end

local function buildArena(i: number)
	local z = Balance.zones[i]
	local folder = Instance.new("Folder")
	folder.Name = string.format("Zone%02d", i)
	folder.Parent = world

	local c = WorldService.arenaCenter(i)
	local floor = Assets.get(z.id)
	floor:PivotTo(CFrame.new(c - Vector3.new(0, 0.5, 0)))
	if not Assets.isReal(z.id) and floor.PrimaryPart then
		floor.PrimaryPart.Color = GROUND
	end
	floor.Parent = folder

	local half = W.arenaSize / 2
	for k, cf in
		{
			CFrame.new(c + Vector3.new(0, 10, -half)),
			CFrame.new(c + Vector3.new(0, 10, half)),
			CFrame.new(c + Vector3.new(-half, 10, 0)) * CFrame.Angles(0, math.pi / 2, 0),
			CFrame.new(c + Vector3.new(half, 10, 0)) * CFrame.Angles(0, math.pi / 2, 0),
		}
	do
		invisiblePart(`Wall{k}`, Vector3.new(W.arenaSize, 20, 2), cf, true, folder)
		if not Assets.isReal(z.id) then
			local trim = surface(
				"ArenaRim",
				cf.Position - Vector3.new(0, 7, 0),
				Vector3.new(W.arenaSize, 6, 2),
				WALL,
				folder
			)
			trim.CFrame = cf - Vector3.new(0, 7, 0)
		end
	end

	surface("EntryApron", c + Vector3.new(0, 0.1, 39), Vector3.new(43, 0.13, 9), PATH, folder)
	surface("FinishApron", c + Vector3.new(0, 0.1, -38), Vector3.new(68, 0.13, 12), PATH, folder)

	local exitPos = c + Vector3.new(34, 0, 38)
	local exit = surface(
		"BackToHub",
		exitPos + Vector3.new(0, 0.2, 0),
		Vector3.new(9, 0.35, 8),
		WALL,
		folder
	)
	exit.CanTouch = true
	marker("ExitSign", exitPos, "EXIT RUN", 10, WALL, folder)
	onTouch(exit, function(player)
		for _, cb in exitCallbacks do
			cb(player)
		end
	end)

	local cashPos = c + Vector3.new(if i < #Balance.zones then -23 else 0, 0, -38)
	local cash = surface(
		"CashOut",
		cashPos + Vector3.new(0, 0.22, 0),
		Vector3.new(16, 0.38, 9),
		GOLD,
		folder
	)
	WorldService.cashPads[i] = cash
	marker(
		"CashOutSign",
		cashPos + Vector3.new(0, 1.5, 0),
		"CASH OUT\nClear the zone first",
		17,
		Color3.fromHex("8D5C20"),
		folder
	)
	if i < #Balance.zones then
		-- The next zone's screen fills a doorway in the far wall.
		gate(folder, c + Vector3.new(0, 0, -half + GameConfig.gate.wallInset), i + 1, true)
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

	-- The hatch menu and animation use the same Blender egg as the world stand.
	local eggAssets = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("egg")
	for _, egg in Balance.eggs do
		local previous = eggAssets:FindFirstChild(egg.id)
		if previous then
			previous:Destroy()
		end
		studProp(egg.id, Vector3.zero, eggAssets)
	end

	buildHub()
	for i = 1, #Balance.zones do
		buildArena(i)
	end
end

function WorldService.teleport(player: Player, cf: CFrame)
	local character = player.Character
	if character then
		character:PivotTo(cf)
	end
end

return WorldService
