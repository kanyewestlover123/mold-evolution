--!strict
-- WorldService: builds the hub and the 20 arenas at server start.
-- The walkable layout is built here; set pieces are resolved by manifest ID.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local StudStyle = require(Shared.StudStyle)
local Aura = require(Shared.Core.Aura)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)

local WorldService = {}

local W = GameConfig.world

local world: Folder
WorldService.moldStands = {} :: { [string]: Model }
WorldService.eggStands = {} :: { [number]: Model }
WorldService.trainingPads = {} :: { [string]: BasePart }
WorldService.cashPads = {} :: { [number]: BasePart }
WorldService.stations = {} :: { [string]: Model } -- fuse, rebirth, vip, teleport

WorldService.gates = {} :: { [number]: BasePart }
local exitCallbacks: { (Player) -> () } = {}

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

-- Signs are sized in STUDS (UDim2 scale on a BillboardGui), so they shrink
-- with distance like the stands do and never overlap their neighbours.
-- `width` should stay below the spacing between stands in that row.
local SIGN_LINE_STUDS = 2
local SIGN_NEAR_LIMIT_STUDS = 24
-- Pixel-sized signs (`lineHeight` given): one line is this tall, with text this
-- big. Their text is NOT TextScaled: a TextScaled label that is first laid out
-- while its sign is beyond MaxDistance (size 0) keeps empty text bounds when it
-- comes into range, so the sign shows as an empty box.
local SIGN_LINE_PX = 28
local SIGN_TEXT_PX = 22
local SIGN_PAD_PX = 24
local SIGN_FONT = Enum.Font.FredokaOne

-- Widest line of `lines` in pixels at the sign's text size.
local function textWidth(lines: string): number
	local ok, size = pcall(function()
		return TextService:GetTextSize(lines, SIGN_TEXT_PX, SIGN_FONT, Vector2.new(4000, 4000))
	end)
	if ok then
		return size.X
	end
	local longest = 0
	for _, line in lines:split("\n") do
		longest = math.max(longest, #line)
	end
	return longest * SIGN_TEXT_PX * 0.55
end

-- Plate colour per sign, matching the world signs page of the UI remake.
local SIGN_VARIANTS: { [string]: string } = {
	["MOLD SHOP"] = "Rainbow",
	["TRAIN HERE"] = "Lime",
	["HATCH SPORES"] = "Magenta",
	["EXIT RUN"] = "Red",
	["FUSE SPORES"] = "Purple",
	["REBIRTH"] = "Blue",
	["VIP"] = "Rainbow",
}

local function signVariant(lines: string, accent: Color3?): string
	local first = string.upper(string.match(lines, "^[^\n]*") or lines)
	if SIGN_VARIANTS[first] then
		return SIGN_VARIANTS[first]
	elseif string.sub(first, 1, 3) == "EGG" then
		return "Gold"
	elseif accent then
		return StudStyle.variantForColor(accent)
	end
	return "Dark"
end

local function sign(
	model: Model,
	lines: string,
	height: number?,
	width: number?,
	accent: Color3?,
	maxDistance: number?,
	lineHeight: number?
)
	local part = model.PrimaryPart
	if not part then
		return
	end
	local _, newlines = lines:gsub("\n", "")
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoSign"
	local signHeight = (newlines + 1) * (lineHeight or SIGN_LINE_STUDS)
	gui.Size = if lineHeight
		then UDim2.fromOffset(
			math.max((width or 9) * 11, textWidth(lines) + SIGN_PAD_PX),
			(newlines + 1) * SIGN_LINE_PX
		)
		else UDim2.fromScale(width or 9, signHeight)
	-- Bottom edge 2.2 studs above the top, clear of the placeholder ID label.
	local bounds, extent = model:GetBoundingBox()
	gui.StudsOffsetWorldSpace = Vector3.new(
		bounds.Position.X - part.Position.X,
		(height or bounds.Position.Y + extent.Y / 2 - part.Position.Y) + 1.2 + signHeight / 2,
		bounds.Position.Z - part.Position.Z
	)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 115
	-- Up close, stop growing: standing at a stand must not fill the screen.
	gui.DistanceLowerLimit = SIGN_NEAR_LIMIT_STUDS
	-- Stud plate sign (UI remake 2026-12-02): plate variant by sign, Press Start 2P text.
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.Size = UDim2.fromScale(1, 1)
	StudStyle.plate(plate, signVariant(lines, accent), { radius = 10, stroke = 3 })
	plate.Parent = gui
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(6, 2)
	t.Size = UDim2.new(1, -12, 1, -9)
	StudStyle.scaledText(t, SIGN_TEXT_PX * 2, 3)
	if lineHeight then
		t.TextScaled = false
		t.TextSize = math.floor(SIGN_TEXT_PX * 0.62)
	end
	t.Text = string.upper(lines)
	t.Parent = plate
	gui.Parent = part
	-- Clients bob tagged signs gently (StudMotion.bob); the server never moves them.
	CollectionService:AddTag(gui, "StudSign")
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

local function short(n: number): string
	local units = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while math.abs(n) >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	return (if i == 1 then string.format("%d", n) else string.format("%.1f", n)) .. units[i]
end
WorldService.short = short

-- The hub has one main route. Side decks house the activities; the corridor
-- ends at a single expedition entrance.
local GROUND = Color3.fromHex("8D6859")
local GRASS = Color3.fromHex("84C538")
local GRASS_LIGHT = Color3.fromHex("91CC47")
local WALL = Color3.fromHex("593F40")
local PATH = Color3.fromHex("D7B690")
local TRAIN = Color3.fromHex("557453")
local GOLD = Color3.fromHex("E0A83C")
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
	local base = accent:Lerp(WALL, 0.7)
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
				accent:Lerp(Color3.fromHex("FFF3CB"), 0.36),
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
	color: Color3,
	parent: Instance
): Model
	local model = Instance.new("Model")
	model.Name = name
	local anchor = invisiblePart("SignAnchor", Vector3.one, CFrame.new(pos), false, model)
	anchor.CanTouch = false
	model.PrimaryPart = anchor
	sign(model, lines, 0, width, color)
	model.Parent = parent
	return model
end

function WorldService.hubSpawn(): CFrame
	return CFrame.new(0, W.groundY + 4, 22) * CFrame.Angles(0, math.pi, 0)
end

function WorldService.arenaCenter(zoneIndex: number): Vector3
	return Vector3.new(0, W.groundY, W.zoneOriginZ - (zoneIndex - 1) * W.zoneSpacing)
end

function WorldService.arenaEntrance(zoneIndex: number): CFrame
	local c = WorldService.arenaCenter(zoneIndex)
	local half = W.arenaSize / 2
	return CFrame.new(c + Vector3.new(0, 4, half - W.entranceInset))
end

function WorldService.onExit(cb: (Player) -> ())
	table.insert(exitCallbacks, cb)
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
		soil or GROUND,
		parent
	)
	wall.CanCollide = true
	surface(
		"GrassCap",
		pos + Vector3.new(0, W.wallHeight, 0),
		Vector3.new(width + 0.2, 2, depth + 0.2),
		cap or GRASS,
		parent
	)
end

local function gate(parent: Instance, z: number, zone: number)
	local definition = Balance.zones[zone]
	local pos = Vector3.new(0, W.groundY, z)
	local portal = Instance.new("Folder")
	portal.Name = "Gate" .. zone
	portal.Parent = parent
	local edge = W.gateWidth / 2
	local gateHeight = W.wallHeight
	local accent = Color3.fromHex("537B90")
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
				if (x + z) % 2 == 0 then GRASS else GRASS_LIGHT,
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

local TELEPORT_X, TELEPORT_Z = 17, -46

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = world

	grassFloor(hub)

	local y = W.groundY
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = WorldService.hubSpawn() - Vector3.new(0, 4, 0)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = hub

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
				GOLD,
				hub
			)
			chevron.CFrame *= CFrame.Angles(0, side * math.rad(-48), 0)
		end
	end
	local depth = -hz - (WorldService.arenaCenter(1).Z + W.arenaSize / 2)
	crossing(Vector3.new(0, y, -hz - depth / 2), depth, hub)
	gate(hub, -hz - depth / 2, 1)

	-- Layout (Selim, 3 December): from spawn facing the gate, the mold shop is on
	-- the left deck, training on the right deck, the hatch garden behind spawn,
	-- Fuse + VIP in the back-left corner and Rebirth + the VIP altar in the
	-- back-right corner beside the first training pads. The Teleport Station
	-- stands beside the walk, just before the Zone 1 gate.
	local shop = Instance.new("Folder")
	shop.Name = "MoldShop"
	shop.Parent = hub
	surface("MoldDeck", Vector3.new(-49, y + 0.1, -19), Vector3.new(44, 0.12, 78), PATH, shop)
	marker("Molds", Vector3.new(-49, y + 9, 22), "MOLD SHOP", 23, WALL, shop)
	-- 5 rows of 4, cheapest nearest spawn; each row reads outward from the main walk.
	for i, m in Balance.molds do
		local row = math.floor((i - 1) / 4)
		local column = (i - 1) % 4
		local x = -34 - column * 9.6
		local z = 12 - row * 15
		local stand = place(m.id, Vector3.new(x, y, z), shop)
		surface("MoldPlinth", Vector3.new(x, y + 0.22, z), Vector3.new(8, 0.35, 7), WALL, shop)
		sign(
			stand,
			`{m.name}\nx{short(m.multiplier)} - {if m.price == 0 then "FREE" else short(m.price)}`,
			nil,
			8.6,
			TRAIN,
			32,
			2.2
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
		TRAIN,
		training
	)
	marker("TrainingSign", Vector3.new(48, y + 9, 21), "TRAIN HERE", 15, TRAIN, training)
	local padSize = GameConfig.training.padSize
	local function trainingPad(
		key: string,
		id: string,
		pos: Vector3,
		lines: string,
		tint: Color3,
		rank: number
	)
		local pad = surface(
			"TrainingPad" .. key,
			pos + Vector3.new(0, 0.22, 0),
			Vector3.new(padSize, 0.16, padSize),
			tint:Lerp(TRAIN, 0.53),
			training
		)
		WorldService.trainingPads[key] = pad
		local display = trainingDisplay(id, pad, rank, tint)
		sign(display, lines, nil, 15, tint:Lerp(WALL, 0.67), 36, 2.2)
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
			i
		)
	end
	local vip = Balance.vipTraining
	trainingPad(
		"vip",
		vip.id,
		Vector3.new(60, y, 44),
		`{vip.name}\nx{short(vip.perRep)} - VIP only`,
		GOLD,
		#TRAINING_COLORS + 1
	)

	local gardenCenter = Vector3.new(0, y + 0.18, 43)
	surface("HatchDeck", gardenCenter, Vector3.new(54, 0.3, 29), GROUND, hub)
	for _, side in { -1, 1 } do
		surface(
			"GardenEdging",
			gardenCenter + Vector3.new(0, 0.22, side * 14.25),
			Vector3.new(54, 0.35, 0.8),
			WALL,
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
			TRAIN,
			hub
		)
		local cap = if i % 3 == 0 then Color3.fromHex("F2B66D") else Color3.fromHex("D66F87")
		surface(
			"GardenCap",
			flower + Vector3.new(0, 1.16, 0),
			Vector3.new(1.2, 0.38, 1.2),
			cap,
			hub
		)
	end
	marker("HatchSign", Vector3.new(0, y + 11, 56), "HATCH SPORES", 22, WALL, hub)
	for i, e in Balance.eggs do
		local stand = place(e.id, Vector3.new(18 - (i - 1) * 18, y + 0.3, 45), hub)
		sign(stand, `Egg {i}\n{short(e.price)} coins`, nil, 12)
		WorldService.eggStands[i] = stand
	end

	WorldService.stations.fuse = place("hub_fuse_station", Vector3.new(-40, y, 44), hub)
	WorldService.stations.vip = place("hub_vip_area", Vector3.new(-61, y, 44), hub)
	WorldService.stations.rebirth = place("hub_rebirth_station", Vector3.new(40, y, 44), hub)
	sign(WorldService.stations.fuse, "Fuse spores", nil, 13, WALL)
	sign(WorldService.stations.rebirth, "REBIRTH", nil, 14, WALL)
	sign(WorldService.stations.vip, "VIP", nil, 8, WALL)
	-- Teleport Station beside the walk to the Zone 1 gate: the way out to the zones.
	WorldService.stations.teleport =
		place("hub_teleport_station", Vector3.new(TELEPORT_X, y, TELEPORT_Z), hub, math.rad(90))
	sign(WorldService.stations.teleport, "TELEPORT", nil, 14, WALL)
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
	if i == #Balance.zones then
		cliff("EndCliff", c - Vector3.new(0, 0, half), W.arenaSize, 3, folder, soil, cap)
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
	marker("ExitSign", exitPos, "EXIT RUN", 10, WALL, folder)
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
	marker(
		"CashOutSign",
		cashPos + Vector3.new(0, 1.5, 0),
		"CASH OUT\nCLEAR THE ZONE",
		17,
		Color3.fromHex("703E7E"),
		folder
	)
	if i < #Balance.zones then
		local midpoint = c.Z - W.zoneSpacing / 2
		crossing(Vector3.new(0, c.Y, midpoint), W.zoneSpacing - W.arenaSize, folder)
		gate(folder, midpoint, i + 1)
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
