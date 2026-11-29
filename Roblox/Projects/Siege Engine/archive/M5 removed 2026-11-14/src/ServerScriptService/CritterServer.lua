--!strict
-- CritterServer: critters, carrying, the pen and income.
-- Changed after the M3 playtest (like Throw Food For Animals):
--   * a castle breaks -> roll a critter from that band (ball luck boosts rarer ones)
--   * the critter goes into your hands (everyone sees you carrying it)
--   * walk into your pen and press PLACE: it's placed where you stand
--   * you can't fire again until it's placed (or sold from My Critters)
--   * the pen: slots, Expand Pen, income every second, offline earnings
--   * My Critters actions: Pick Up, Place, Sell, Equip Best
--
-- Each player's critters are listed in a "Critters" folder on their Player
-- (one Configuration per critter, with attributes), so every phone can draw
-- every pen and the owner's My Critters panel.
--   Species, Mutation ("" = none), Income, State ("Pen", "Held", "Stored"),
--   PlaceAt (where it was placed, so it starts wandering from there)
-- The player's "Carrying" attribute is the species they hold ("" = nothing).
--
-- Messages on the Game remote:
--   to owner:    "Caught" {...}, "Placed" {...}, "Offline" {amount, seconds}, "Notice" text
--   to everyone: "Announce" {player, name, rarity, mutation}
--   from phone:  "PlaceHeld", "PickUp" id, "Place" id, "Sell" id, "EquipBest", "ExpandPen"

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CritterServer = {}

local Config: any
local GameMath: any
local Data: any
local Plots: any
local Pose: any
local CritterModels: any
local remote: RemoteEvent
local map: Instance
local rng = Random.new()
local lastAction: { [Player]: number } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- The replicated Critters folder
----------------------------------------------------------------------
local function folderOf(player: Player): Folder
	local f = player:FindFirstChild("Critters")
	if f and f:IsA("Folder") then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "Critters"
	nf.Parent = player
	return nf
end

local function writeEntry(player: Player, rec: any, placeAt: Vector3?)
	local f = folderOf(player)
	local e = f:FindFirstChild(tostring(rec.i))
	if not e then
		e = Instance.new("Configuration")
		e.Name = tostring(rec.i)
		e:SetAttribute("Species", rec.s)
		e:SetAttribute("Mutation", rec.m or "")
		e:SetAttribute("Income", GameMath.income(Config, rec.s, rec.m))
	end
	if placeAt then
		e:SetAttribute("PlaceAt", placeAt)
	elseif rec.st ~= "Pen" then
		e:SetAttribute("PlaceAt", nil)
	end
	e:SetAttribute("State", rec.st)
	e.Parent = f
end

local function removeEntry(player: Player, id: number)
	local e = folderOf(player):FindFirstChild(tostring(id))
	if e then
		e:Destroy()
	end
end

----------------------------------------------------------------------
-- Pen helpers
----------------------------------------------------------------------
local function count(profile: any, state: string): number
	local n = 0
	for _, r in profile.Critters do
		if r.st == state then
			n += 1
		end
	end
	return n
end

local function findRecord(profile: any, id: any): (any, number?)
	if typeof(id) ~= "number" then
		return nil, nil
	end
	for i, r in profile.Critters do
		if r.i == id then
			return r, i
		end
	end
	return nil, nil
end

local function heldRecord(profile: any): any
	for _, r in profile.Critters do
		if r.st == "Held" then
			return r
		end
	end
	return nil
end

local function plotPen(player: Player): Instance?
	local plot = Plots.Get(player)
	return plot and plot:FindFirstChild("Pen")
end

-- Update the pen's signs and the player's slot attributes
local function refreshPen(player: Player)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local inPen = count(profile, "Pen")
	player:SetAttribute("PenSlots", profile.PenSlots)
	player:SetAttribute("PenCount", inPen)
	player:SetAttribute("PenExpands", profile.PenExpands)

	local pen = plotPen(player)
	if not pen then
		return
	end
	local full = pen:FindFirstChild("PenFullSign", true)
	if full and full:IsA("BillboardGui") then
		-- carrying a critter home to a full pen
		full.Enabled = heldRecord(profile) ~= nil and inPen >= profile.PenSlots
	end
	local sign = pen:FindFirstChild("ExpandSign")
	if sign then
		local maxed = profile.PenSlots >= Config.Pen.MaxSlots
		local price = GameMath.expandPrice(Config, profile.PenExpands)
		for _, gui in sign:GetDescendants() do
			if gui:IsA("TextLabel") and gui.Name == "Price" then
				gui.Text = if maxed then "MAXED" else "$" .. tostring(price)
			end
		end
		local prompt = sign:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Enabled = not maxed
			prompt.ObjectText = if maxed then "Pen maxed" else "+" .. Config.Pen.ExpandSlots .. " slots"
		end
	end
end

local function resetSigns(pen: Instance)
	local full = pen:FindFirstChild("PenFullSign", true)
	if full and full:IsA("BillboardGui") then
		full.Enabled = false
	end
	local sign = pen:FindFirstChild("ExpandSign")
	if sign then
		for _, gui in sign:GetDescendants() do
			if gui:IsA("TextLabel") and gui.Name == "Price" then
				gui.Text = ""
			end
		end
	end
end

----------------------------------------------------------------------
-- Carrying: the critter model in the character's arms (seen by everyone)
----------------------------------------------------------------------
local CARRY_NAME = "CarriedCritter"

local function dropCarry(player: Player)
	local char = player.Character
	local old = char and char:FindFirstChild(CARRY_NAME)
	if old then
		old:Destroy()
	end
	Pose.Set(player, "Carry", false)
end

-- Make the character hold what the save says they're holding (or nothing)
local function syncCarry(player: Player)
	local profile = Data.Get(player)
	local rec = profile and heldRecord(profile)
	dropCarry(player)
	player:SetAttribute("Carrying", if rec then rec.s else "")
	if not rec then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local def = GameMath.critter(Config, rec.s)
	if not (char and root and root:IsA("BasePart") and def) then
		return
	end
	local m = CritterModels.build(def, GameMath.mutation(Config, rec.m))
	m.Name = CARRY_NAME
	local R = Config.CritterRelease
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local k = math.min(R.CarryScale, R.CarryMaxSize / scale)
	pcall(function()
		(m :: any):ScaleTo(k)
	end)
	local held = scale * k
	local base = m.PrimaryPart :: BasePart
	base.Anchored = false
	base.Massless = true
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.Massless = true
		end
	end
	-- in front of the chest, at the hands, facing the same way as the player
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = base
	weld.C0 = CFrame.new(0, 0.2 - held * 0.6, -(1.6 + held * 1.4))
	m:PivotTo(root.CFrame * weld.C0) -- start in place so it doesn't flash at the world centre
	weld.Parent = base
	m.Parent = char
	Pose.Set(player, "Carry", true)
end

----------------------------------------------------------------------
-- A castle broke: a critter comes out
----------------------------------------------------------------------
-- castle: the CastleServer castle that broke. luck: from GameMath.shotLuck.
function CritterServer.Release(player: Player, castle: any, luck: number)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local def, mutation, oneIn = GameMath.rollCritter(Config, castle.band, luck, function()
		return rng:NextNumber()
	end)
	local mutationId = if mutation then mutation.Id else nil
	local isNew = not profile.Discovered[def.Id]
	profile.Discovered[def.Id] = true
	profile.FirstCatchDone = true
	profile.Caught = (profile.Caught or #profile.Critters) + 1 -- M5: Most Critters board

	local income = GameMath.income(Config, def.Id, mutationId)
	local autoSold = false
	local rec = nil
	if #profile.Critters >= Config.Pen.MaxOwned or heldRecord(profile) then
		-- no room to own another (or already carrying one): sold straight away
		autoSold = true
		Data.AddMoney(player, GameMath.sellPrice(Config, def.Id, mutationId))
	else
		rec = { i = profile.NextId, s = def.Id, m = mutationId, st = "Held" }
		profile.NextId += 1
		table.insert(profile.Critters, rec)
		writeEntry(player, rec)
		syncCarry(player)
		refreshPen(player)
	end

	remote:FireClient(player, "Caught", {
		id = if rec then rec.i else 0,
		species = def.Id,
		mutation = mutationId or "",
		income = income,
		isNew = isNew,
		oneIn = oneIn,
		luck = luck,
		band = castle.band,
		from = castle.spot,
		releasedAt = now(),
		autoSold = autoSold,
		sellPrice = GameMath.sellPrice(Config, def.Id, mutationId),
	})

	-- server-wide message for very rare catches
	local announceAt = GameMath.rarityIndex(Config, Config.CritterRelease.AnnounceFrom)
	if GameMath.rarityIndex(Config, def.Rarity) >= announceAt then
		remote:FireAllClients("Announce", {
			player = player.DisplayName,
			name = def.Name,
			rarity = def.Rarity,
			mutation = mutationId or "",
		})
	end
end

----------------------------------------------------------------------
-- PLACE: put the carried critter down where you stand in your pen
----------------------------------------------------------------------
-- Where the character stands inside their own pen (nil = not inside)
local function spotInPen(player: Player): Vector3?
	local pen = plotPen(player)
	local area = pen and pen:FindFirstChild("PenArea")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (area and area:IsA("BasePart") and root and root:IsA("BasePart")) then
		return nil
	end
	local rel = area.CFrame:PointToObjectSpace(root.Position)
	local half = area.Size / 2
	local slack = Config.Pen.PlaceSlack
	if math.abs(rel.X) > half.X + slack or math.abs(rel.Z) > half.Z + slack or math.abs(rel.Y) > half.Y + 6 then
		return nil
	end
	-- keep it a little inside the fence, on the pen floor
	local margin = 3
	local x = math.clamp(rel.X, -half.X + margin, half.X - margin)
	local z = math.clamp(rel.Z, -half.Z + margin, half.Z - margin)
	return area.CFrame:PointToWorldSpace(Vector3.new(x, -half.Y, z))
end

-- After M4: you tap a spot on your pen floor to put the critter there.
-- Returns that spot (kept a little inside the fence), or nil if the tap was outside the pen.
local function tappedSpotInPen(player: Player, point: any): Vector3?
	if typeof(point) ~= "Vector3" or point ~= point then
		return nil
	end
	local pen = plotPen(player)
	local area = pen and pen:FindFirstChild("PenArea")
	if not (area and area:IsA("BasePart")) then
		return nil
	end
	local rel = area.CFrame:PointToObjectSpace(point)
	local half = area.Size / 2
	if math.abs(rel.X) > half.X or math.abs(rel.Z) > half.Z or math.abs(rel.Y) > half.Y + 6 then
		return nil
	end
	local margin = 3
	local x = math.clamp(rel.X, -half.X + margin, half.X - margin)
	local z = math.clamp(rel.Z, -half.Z + margin, half.Z - margin)
	return area.CFrame:PointToWorldSpace(Vector3.new(x, -half.Y, z))
end

-- tapped: where the player tapped on the ground (used only if it's inside their pen;
-- otherwise the critter goes down where they stand)
local function placeHeld(player: Player, profile: any, tapped: any)
	local rec = heldRecord(profile)
	if not rec then
		return
	end
	-- you must be standing in your own pen to place (taps from outside do nothing)
	local spot = spotInPen(player)
	if not spot then
		remote:FireClient(player, "Notice", "Walk into your pen to place it!")
		return
	end
	spot = tappedSpotInPen(player, tapped) or spot
	if count(profile, "Pen") >= profile.PenSlots then
		remote:FireClient(player, "Notice", "Pen full! Expand it, or pick one up in Animals.")
		return
	end
	rec.st = "Pen"
	writeEntry(player, rec, spot)
	syncCarry(player)
	refreshPen(player)
	remote:FireClient(player, "Placed", {
		id = rec.i,
		species = rec.s,
		income = GameMath.income(Config, rec.s, rec.m),
		at = spot,
	})
end

----------------------------------------------------------------------
-- My Critters actions
----------------------------------------------------------------------
local function onAction(player: Player, action: string, arg: any)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local t = os.clock()
	if t - (lastAction[player] or 0) < Config.UI.ActionCooldown then
		return
	end
	lastAction[player] = t

	if action == "PlaceHeld" then
		placeHeld(player, profile, arg)
		return
	elseif action == "PickUp" then
		local r = findRecord(profile, arg)
		if r and r.st == "Pen" then
			r.st = "Stored"
			writeEntry(player, r)
		end
	elseif action == "Place" then
		local r = findRecord(profile, arg)
		if r and r.st == "Stored" then
			if count(profile, "Pen") < profile.PenSlots then
				r.st = "Pen"
				writeEntry(player, r)
			else
				remote:FireClient(player, "Notice", "Pen full! Expand it or pick one up.")
			end
		end
	elseif action == "Sell" then
		local r, index = findRecord(profile, arg)
		if r and index then
			local wasHeld = r.st == "Held"
			table.remove(profile.Critters, index)
			removeEntry(player, r.i)
			Data.AddMoney(player, GameMath.sellPrice(Config, r.s, r.m))
			if wasHeld then
				syncCarry(player)
			end
		end
	elseif action == "EquipBest" then
		-- The best critters go in the pen and the rest are picked up, so a full
		-- pen swaps its worst critters for better ones. The critter in your hands
		-- counts too: it goes in the pen if it's one of the best, otherwise it's
		-- picked up. Either way your hands are free to fire again.
		local sorted = {}
		local wasHeld = false
		for _, r in profile.Critters do
			table.insert(sorted, r)
			if r.st == "Held" then
				wasHeld = true
			end
		end
		table.sort(sorted, function(a, b)
			local ia, ib = GameMath.income(Config, a.s, a.m), GameMath.income(Config, b.s, b.m)
			if ia ~= ib then
				return ia > ib
			end
			return a.i < b.i
		end)
		for i, r in sorted do
			local want = if i <= profile.PenSlots then "Pen" else "Stored"
			if r.st ~= want then
				r.st = want
				writeEntry(player, r)
			end
		end
		if wasHeld then
			syncCarry(player)
		end
	elseif action == "ExpandPen" then
		CritterServer.Expand(player)
		return
	else
		return
	end
	refreshPen(player)
end

function CritterServer.Expand(player: Player)
	local profile = Data.Get(player)
	if not profile or profile.PenSlots >= Config.Pen.MaxSlots then
		return
	end
	local price = GameMath.expandPrice(Config, profile.PenExpands)
	if not Data.Spend(player, price) then
		remote:FireClient(player, "Notice", "Not enough money! Expand Pen costs $" .. tostring(price))
		return
	end
	profile.PenExpands += 1
	profile.PenSlots = math.min(Config.Pen.MaxSlots, profile.PenSlots + Config.Pen.ExpandSlots)
	refreshPen(player)
	remote:FireClient(player, "Notice", "Pen expanded! " .. profile.PenSlots .. " slots")
end

----------------------------------------------------------------------
-- Income
----------------------------------------------------------------------
local function incomeOf(profile: any): number
	local total = 0
	for _, r in profile.Critters do
		if r.st == "Pen" then
			total += GameMath.income(Config, r.s, r.m)
		end
	end
	return total
end

local function onReady(player: Player, profile: any, _isNew: boolean, away: number)
	-- old saves: critters "waiting at the gate" are now picked up; only one can be in your hands
	local holding = false
	for _, r in profile.Critters do
		if r.st == "Waiting" then
			r.st = "Stored"
		elseif r.st == "Held" then
			if holding then
				r.st = "Stored"
			end
			holding = true
		end
	end
	-- fill the replicated folder
	local f = folderOf(player)
	f:ClearAllChildren()
	for _, r in profile.Critters do
		writeEntry(player, r)
	end
	refreshPen(player)
	syncCarry(player)

	-- offline earnings
	if away >= Config.Income.OfflineMinSeconds then
		local seconds = math.min(away, Config.Income.OfflineCapHours * 3600)
		local amount = math.floor(incomeOf(profile) * seconds)
		if amount > 0 then
			Data.AddMoney(player, amount)
			remote:FireClient(player, "Offline", { amount = amount, seconds = seconds, capped = away > seconds })
		end
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local function watchPlayer(p: Player)
	-- the plot can be claimed after the data loads, so refresh signs on claim too
	p:GetAttributeChangedSignal("PlotId"):Connect(function()
		refreshPen(p)
	end)
	-- a new body (respawn) gets the critter back in its arms
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 10)
		Pose.Refresh(p)
		if Data.Get(p) then
			syncCarry(p)
		end
	end)
end

function CritterServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any, plots: any, mapModel: Instance, pose: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	Plots = plots
	Pose = pose
	remote = gameRemote
	map = mapModel
	CritterModels = require(game:GetService("ReplicatedStorage"):WaitForChild("CritterModels")) :: any

	Data.OnReady(onReady)

	Players.PlayerAdded:Connect(watchPlayer)
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end

	Players.PlayerRemoving:Connect(function(p)
		local pen = plotPen(p)
		if pen then
			resetSigns(pen)
		end
		lastAction[p] = nil
		Pose.Forget(p)
	end)

	-- Expand Pen prompts (one per plot; only the owner can use theirs)
	for _, plot in map:WaitForChild("Plots"):GetChildren() do
		local pen = plot:FindFirstChild("Pen")
		local sign = pen and pen:FindFirstChild("ExpandSign")
		local board = sign and sign:FindFirstChild("Board")
		if board then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "ExpandPrompt"
			prompt.ActionText = "Expand Pen"
			prompt.ObjectText = "+" .. Config.Pen.ExpandSlots .. " slots"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = board
			prompt.Triggered:Connect(function(player)
				if plot:GetAttribute("OwnerUserId") == player.UserId then
					local t = os.clock()
					if t - (lastAction[player] or 0) >= Config.UI.ActionCooldown then
						lastAction[player] = t
						CritterServer.Expand(player)
					end
				end
			end)
		end
	end

	-- Sell stall prompt: opens My Critters on the phone (the selling happens there)
	local stall = map:WaitForChild("Launch"):FindFirstChild("SellStall")
	local counter = stall and stall:FindFirstChild("CounterTop")
	if counter then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SellPrompt"
		prompt.ActionText = "Sell Critters"
		prompt.ObjectText = "Sell stall"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = counter
	end

	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if typeof(action) ~= "string" then
			return
		end
		if action == "PlaceHeld" or action == "PickUp" or action == "Place" or action == "Sell" or action == "EquipBest" or action == "ExpandPen" then
			onAction(player, action, arg)
		end
	end)

	-- pay income
	task.spawn(function()
		local tick = Config.Income.TickSeconds
		while true do
			task.wait(tick)
			for _, player in Players:GetPlayers() do
				local profile = Data.Get(player)
				if profile then
					-- M5: +10% per friend in the server (worked out by ProgressServer)
					local boost = (player:GetAttribute("FriendBoost") :: number?) or 0
					local perSecond = incomeOf(profile) * (1 + boost)
					player:SetAttribute("Income", perSecond)
					if perSecond > 0 then
						Data.AddMoney(player, perSecond * tick)
					end
				end
			end
		end
	end)
end

return CritterServer
