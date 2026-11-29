--!strict
-- WorldService: builds the hub and the 20 arenas at server start.
-- The walkable layout is built here; set pieces are resolved by manifest ID.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)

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

local function sign(
	model: Model,
	lines: string,
	height: number?,
	width: number?,
	accent: Color3?,
	maxDistance: number?
)
	local part = model.PrimaryPart
	if not part then
		return
	end
	local _, newlines = lines:gsub("\n", "")
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoSign"
	local signHeight = (newlines + 1) * SIGN_LINE_STUDS
	gui.Size = UDim2.fromScale(width or 9, signHeight)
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
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(162, 162, 162))
		gradient.Parent = t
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
local WALL = Color3.fromHex("593F40")
local PATH = Color3.fromHex("D7B690")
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
	sign(model, lines, 0, width, color)
	model.Parent = parent
	return model
end

function WorldService.hubSpawn(): CFrame
	return CFrame.new(0, W.groundY + 4, 29)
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

local function gate(parent: Instance, pos: Vector3, zone: number, fromArena: boolean)
	local z = Balance.zones[zone]
	local portal = place(z.portalId, pos, parent)
	if not Assets.isReal(z.portalId) and portal.PrimaryPart then
		portal.PrimaryPart.Transparency = 1
	end
	for _, x in { -7, 7 } do
		surface("GatePillar", pos + Vector3.new(x, 5.5, 0), Vector3.new(2, 11, 3), PORTAL, portal)
	end
	surface("GateLintel", pos + Vector3.new(0, 11, 0), Vector3.new(16, 2, 3), PATH, portal)
	surface(
		"GateThreshold",
		pos + Vector3.new(0, 0.19, 0),
		Vector3.new(14, 0.25, 7),
		PORTAL,
		portal
	)
	marker(
		"GateSign",
		pos + Vector3.new(0, 10, 0),
		`ZONE {zone} · {string.upper(z.name)}\nRECOMMENDED {short(z.recommendedIS)} IS`,
		23,
		PORTAL,
		portal
	)
	local trigger = invisiblePart(
		"Trigger",
		Vector3.new(12, 7, 6),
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

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = world

	local ground = Assets.get("hub_ground")
	ground:PivotTo(CFrame.new(0, W.groundY - 0.5, 0))
	if not Assets.isReal("hub_ground") and ground.PrimaryPart then
		ground.PrimaryPart.Color = GROUND
	end
	ground.Parent = hub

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

	surface("MainWalk", Vector3.new(0, y + 0.11, 0), Vector3.new(20, 0.08, 144), PATH, hub)
	surface("StationCrossing", Vector3.new(0, y + 0.13, 24), Vector3.new(160, 0.08, 13), PATH, hub)
	surface("UpgradeCrossing", Vector3.new(0, y + 0.13, -27), Vector3.new(160, 0.08, 12), PATH, hub)
	surface(
		"SpawnCourt",
		Vector3.new(0, y + 0.16, 29),
		Vector3.new(30, 0.08, 24),
		Color3.fromHex("EDD6AA"),
		hub
	)
	for z = -54, -16, 19 do
		local point = Vector3.new(0, y + 0.17, z)
		for _, side in { -1, 1 } do
			local stripe = surface(
				"RouteChevron",
				point + Vector3.new(side * 2, 0, 0),
				Vector3.new(1, 0.05, 5),
				PORTAL,
				hub
			)
			stripe.CFrame *= CFrame.Angles(0, side * math.rad(53), 0)
		end
	end
	gate(hub, Vector3.new(0, y, -68), 1, false)

	local shop = Instance.new("Folder")
	shop.Name = "MoldShop"
	shop.Parent = hub
	place("hub_mold_shop", Vector3.new(0, y, 91), shop, math.pi)
	surface("MoldDeck", Vector3.new(0, y + 0.11, 69), Vector3.new(205, 0.1, 24), PATH, shop)
	marker("Molds", Vector3.new(0, y + 4, 60), "MOLD SHOP", 23, WALL, shop)
	for i, m in Balance.molds do
		local x = -(#Balance.molds - 1) * 5 + (i - 1) * 10
		local stand = place(m.id, Vector3.new(x, y, 72), shop)
		sign(
			stand,
			`{m.name}\n×{short(m.multiplier)}  ·  {if m.price == 0 then "FREE" else short(m.price)}`,
			nil,
			9,
			TRAIN
		)
		stand:SetAttribute("MoldId", m.id)
		WorldService.moldStands[m.id] = stand
	end

	local training = Instance.new("Folder")
	training.Name = "Training"
	training.Parent = hub
	surface(
		"TrainingDeck",
		Vector3.new(-55, y + 0.1, 12),
		Vector3.new(74, 0.12, 36),
		TRAIN,
		training
	)
	marker("TrainingSign", Vector3.new(-38, y + 7, 18), "TRAIN HERE", 15, TRAIN, training)
	local padSize = GameConfig.training.padSize
	local function trainingPad(key: string, id: string, pos: Vector3, lines: string, color: Color3)
		local pad = surface(
			"TrainingPad" .. key,
			pos + Vector3.new(0, 0.22, 0),
			Vector3.new(padSize, 0.16, padSize),
			color,
			training
		)
		WorldService.trainingPads[key] = pad
		sign(place(id, pos + Vector3.new(0, 0.22, 0), training), lines, nil, 9, nil, 36)
	end
	for i, tier in Balance.training do
		local x = -25 - ((i - 1) % 5) * 15
		local z = if i <= 5 then 23 else 2
		local gain = tier.perRep
			* Balance.params.baseGainPerRep
			* GameConfig.training.passiveRepsPerSecond
		local requirement = if tier.rebirthsNeeded == 0
			then ""
			else `\n{tier.rebirthsNeeded} rebirths`
		trainingPad(
			tostring(i),
			tier.id,
			Vector3.new(x, y, z),
			`{tier.name}\n+{short(gain)}/sec{requirement}`,
			if i == 1 then Color3.fromHex("97C366") else Color3.fromHex("617F62")
		)
	end
	local vip = Balance.vipTraining
	trainingPad("vip", vip.id, Vector3.new(80, y, -40), `{vip.name}\nVIP only`, GOLD)

	surface(
		"HatchDeck",
		Vector3.new(55, y + 0.1, 23),
		Vector3.new(71, 0.12, 30),
		Color3.fromHex("A37858"),
		hub
	)
	place("hub_egg_area", Vector3.new(55, y, 21), hub)
	marker("HatchSign", Vector3.new(55, y + 7, 34), "HATCH SPORES", 22, WALL, hub)
	for i, e in Balance.eggs do
		local stand = place(e.id, Vector3.new(36 + (i - 1) * 19, y, 24), hub)
		sign(stand, `Egg {i}\n{short(e.price)} coins`, nil, 12)
		WorldService.eggStands[i] = stand
	end

	WorldService.stations.fuse = place("hub_fuse_station", Vector3.new(28, y, -39), hub)
	WorldService.stations.rebirth = place("hub_rebirth_station", Vector3.new(54, y, -39), hub)
	WorldService.stations.vip = place("hub_vip_area", Vector3.new(80, y, -63), hub)
	sign(WorldService.stations.fuse, "Fuse spores", nil, 13, WALL)
	sign(WorldService.stations.rebirth, "Rebirth\nLevel 100", nil, 14, WALL)
	sign(WorldService.stations.vip, "VIP", nil, 8, WALL)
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
		"CASH OUT\nCLEAR THE ZONE",
		17,
		Color3.fromHex("8D5C20"),
		folder
	)
	if i < #Balance.zones then
		gate(folder, c + Vector3.new(14, 0, -38), i + 1, true)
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
