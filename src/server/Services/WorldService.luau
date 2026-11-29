--!strict
-- WorldService: builds the hub and the 20 arenas at server start.
--
-- Every visible thing comes from Assets.get(<manifest id>), so the friend's
-- art drops in with no code change. What this file adds on its own is
-- mechanics only: invisible walls, invisible touch triggers, spawn points and
-- ProximityPrompts. The layout numbers are in GameConfig.world.
--
-- Built under Workspace/World at runtime. Rojo does not manage Workspace, so
-- nothing here is removed by a Rojo sync.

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
WorldService.trainingStands = {} :: { [string]: Model } -- key "1".."10", "vip"
WorldService.stations = {} :: { [string]: Model } -- fuse, rebirth, vip

local portalCallbacks: { (Player, number, BasePart, boolean) -> () } = {}
local exitCallbacks: { (Player) -> () } = {}

local function place(id: string, pos: Vector3, parent: Instance): Model
	local m = Assets.get(id)
	local size = m:GetExtentsSize()
	m:PivotTo(CFrame.new(pos + Vector3.new(0, size.Y / 2, 0)))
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
local SIGN_NEAR_LIMIT_STUDS = 30

local function sign(model: Model, lines: string, height: number?, width: number?, accent: Color3?)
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
	gui.MaxDistance = 150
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

-- Layout -----------------------------------------------------------------

function WorldService.hubSpawn(): CFrame
	return CFrame.new(0, 4, 20)
end

function WorldService.arenaCenter(zoneIndex: number): Vector3
	return Vector3.new(W.zoneOriginX + (zoneIndex - 1) * W.zoneSpacing, W.groundY, 0)
end

function WorldService.arenaEntrance(zoneIndex: number): CFrame
	local c = WorldService.arenaCenter(zoneIndex)
	local half = W.arenaSize / 2
	return CFrame.lookAt(c + Vector3.new(0, 4, half - W.entranceInset), c + Vector3.new(0, 4, 0))
end

function WorldService.onPortal(cb: (Player, number, BasePart, boolean) -> ())
	table.insert(portalCallbacks, cb)
end

function WorldService.onExit(cb: (Player) -> ())
	table.insert(exitCallbacks, cb)
end

local function firePortal(player: Player, zone: number, trigger: BasePart, inArena: boolean)
	for _, cb in portalCallbacks do
		task.spawn(cb, player, zone, trigger, inArena)
	end
end

local function fireExit(player: Player)
	for _, cb in exitCallbacks do
		task.spawn(cb, player)
	end
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = world

	local ground = Assets.get("hub_ground")
	ground:PivotTo(CFrame.new(0, W.groundY - 0.5, 0))
	ground.Parent = hub

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, W.groundY + 0.05, 20)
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

	-- Mold shop: 20 stands in order, price and multiplier visible
	place("hub_mold_shop", Vector3.new(0, 0, -half + 6), hub)
	local shop = Instance.new("Folder")
	shop.Name = "MoldShop"
	shop.Parent = hub
	local n = #Balance.molds
	for i, m in Balance.molds do
		local x = -(n - 1) * 5 + (i - 1) * 10
		local stand = place(m.id, Vector3.new(x, W.groundY + 1, -half + 22), shop)
		sign(
			stand,
			`{m.name}\n×{short(m.multiplier)}  ·  {if m.price == 0 then "FREE" else short(m.price)}`,
			nil,
			nil,
			Color3.fromHex("3E9A12")
		)
		stand:SetAttribute("MoldId", m.id)
		WorldService.moldStands[m.id] = stand
	end

	-- Training objects
	local training = Instance.new("Folder")
	training.Name = "Training"
	training.Parent = hub
	for i, t in Balance.training do
		local x = -90 + (i - 1) * 20
		local stand = place(t.id, Vector3.new(x, W.groundY, -30), training)
		sign(stand, `{t.name}\nx{t.perRep} per rep\n{t.rebirthsNeeded} rebirths`, nil, 16)
		WorldService.trainingStands[tostring(i)] = stand
	end
	local vip = Balance.vipTraining
	local altar = place(vip.id, Vector3.new(90, W.groundY, 70), training)
	sign(altar, `{vip.name}\nx{vip.perRep} per rep\nVIP only`, nil, 16)
	WorldService.trainingStands.vip = altar

	-- Eggs
	place("hub_egg_area", Vector3.new(-70, W.groundY, 52), hub)
	for i, e in Balance.eggs do
		local stand = place(e.id, Vector3.new(-90 + (i - 1) * 20, W.groundY, 70), hub)
		sign(stand, `Egg {i}\n{short(e.price)} coins`, nil, 12)
		WorldService.eggStands[i] = stand
	end

	-- Stations
	WorldService.stations.fuse = place("hub_fuse_station", Vector3.new(-20, W.groundY, 70), hub)
	WorldService.stations.rebirth =
		place("hub_rebirth_station", Vector3.new(20, W.groundY, 70), hub)
	WorldService.stations.vip = place("hub_vip_area", Vector3.new(65, W.groundY, 70), hub)
	sign(WorldService.stations.fuse, "Fuse spores\n5 = 1 Gold, 5 Gold = 1 Rainbow", nil, 18)
	sign(WorldService.stations.rebirth, "Rebirth\nNeeds Level 100", nil, 14)
	sign(WorldService.stations.vip, "VIP", nil, 6)

	-- Zone portals: one per zone, Recommended IS shown, unlock checked on touch
	local portals = Instance.new("Folder")
	portals.Name = "Portals"
	portals.Parent = hub
	for i, z in Balance.zones do
		local x = -(n - 1) * 5 + (i - 1) * 10
		local portal = place(z.portalId, Vector3.new(x, W.groundY, half - 14), portals)
		sign(
			portal,
			`{i} · {z.name}\nRECOMMENDED IS {short(z.recommendedIS)}`,
			8,
			nil,
			Color3.fromHex("AF770A")
		)
		local trigger = invisiblePart(
			"Trigger",
			portal:GetExtentsSize() + Vector3.new(0, 0, 2),
			portal:GetPivot(),
			false,
			portal
		)
		onTouch(trigger, function(player)
			firePortal(player, i, trigger, false)
		end)
	end
end

local function buildArena(i: number)
	local z = Balance.zones[i]
	local folder = Instance.new("Folder")
	folder.Name = string.format("Zone%02d", i)
	folder.Parent = world

	local c = WorldService.arenaCenter(i)
	local floor = Assets.get(z.id)
	floor:PivotTo(CFrame.new(c - Vector3.new(0, 0.5, 0)))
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
	end

	-- Back to hub pad (a mechanic, not art: plain grey pad)
	local pad = Instance.new("Part")
	pad.Name = "BackToHub"
	pad.Size = Vector3.new(8, 0.4, 8)
	pad.CFrame = CFrame.new(c + Vector3.new(half - 8, 0.2, half - 8))
	pad.Anchored = true
	pad.CanCollide = false
	pad.Color = Color3.fromRGB(90, 90, 90)
	local padModel = Instance.new("Model")
	padModel.Name = "BackToHubSign"
	pad.Parent = padModel
	padModel.PrimaryPart = pad
	padModel.Parent = folder
	sign(padModel, "Back to hub", 1, 8)
	onTouch(pad, function(player)
		fireExit(player)
	end)

	-- Portal into the next zone at the far wall
	if i < #Balance.zones then
		local nextZone = Balance.zones[i + 1]
		local portal = place(nextZone.portalId, c + Vector3.new(0, 0, -half + 3), folder)
		sign(
			portal,
			`NEXT · {nextZone.name}\nRECOMMENDED IS {short(nextZone.recommendedIS)}`,
			8,
			16,
			Color3.fromHex("AF770A")
		)
		local trigger =
			invisiblePart("Trigger", portal:GetExtentsSize(), portal:GetPivot(), false, portal)
		onTouch(trigger, function(player)
			firePortal(player, i + 1, trigger, true)
		end)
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
