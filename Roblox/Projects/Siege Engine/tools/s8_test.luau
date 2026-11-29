-- S8 checks outside Studio (Lune): the Index, server messages for Divine or
-- rarer plants, quests (the real QuestServer) and the three leaderboards
-- (the real LeaderboardServer, filling stand-in boards shaped like MapBuilder's).
-- The stand-in Roblox pieces are copied from tools/s4_garden_test.luau.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s8_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok   " else "  FAIL ") .. msg)
	if not ok then
		failures += 1
	end
end

local baseEnv = { Instance = Instance, CFrame = CFrame, Vector3 = Vector3, Color3 = Color3, Enum = roblox.Enum }
local function loadWith(path: string, env: any): any
	return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = _G }) })()
end
local Config = loadWith("src/ReplicatedStorage/Config.lua", table.clone(baseEnv))
local GM = loadWith("src/ReplicatedStorage/GameMath.lua", table.clone(baseEnv))
local T = GM.growthTimes(Config, 4) -- S10: the longest (luckiest) reveal, so every wait covers delivery

----------------------------------------------------------------------
print("Planter box layout:")
local P, G = Config.Pen, Config.Garden
check(P.StartSlots == 8, "a new garden starts with 8 plants (S22; S4 was 6)")
check(GM.gardenCapacity(Config) >= P.MaxSlots, "the layout has room for MaxSlots boxes")
local half = (Config.Map.PenSize - 2) / 2
local seen, inside, unique = {}, true, true
for slot = 1, GM.gardenCapacity(Config) do
	local x, z = GM.gardenSlotOffset(Config, slot)
	local key = string.format("%.2f,%.2f", x, z)
	if seen[key] then
		unique = false
	end
	seen[key] = true
	if math.abs(x) > half - 2 or math.abs(z) > half - 2 then
		inside = false
	end
end
check(unique, "every box has its own spot")
check(inside, "every box is at least 2 studs inside the fence")
local frontMax = -math.huge
for slot = 1, G.Columns do
	local _, z = GM.gardenSlotOffset(Config, slot)
	frontMax = math.max(frontMax, z)
end
local _, z7 = GM.gardenSlotOffset(Config, G.Columns + 1)
check(frontMax < z7, "boxes 1-6 are the front row (gate side)")
local nearMiddle = math.huge
for slot = 1, G.Columns do
	local x = GM.gardenSlotOffset(Config, slot)
	nearMiddle = math.min(nearMiddle, math.abs(x))
end
check(nearMiddle >= (G.ColumnSpacing + G.AisleWidth) / 2 - 0.01, "a path stays open down the middle, in line with the gate")
check(GM.gardenSlots(Config, 999) == P.MaxSlots, "bought boxes never go past MaxSlots")
check(GM.freeGardenSlot(Config, { [1] = true, [2] = true }, 6) == 3, "lowest free box")
local x5, z5 = GM.gardenSlotOffset(Config, 5)
check(GM.freeGardenSlot(Config, {}, 6, x5 + 0.5, z5 - 0.5) == 5, "nearest free box to a spot")
check(GM.freeGardenSlot(Config, { [5] = true }, 6, x5, z5) ~= 5, "a taken box is skipped")
local all = {}
for i = 1, 6 do
	all[i] = true
end
check(GM.freeGardenSlot(Config, all, 6) == nil, "no free box in a full garden")

----------------------------------------------------------------------
-- Stand-ins (same style as hand_delivery_test.luau)
----------------------------------------------------------------------
local clock = 1000
local timers = {}
local function advance(seconds: number)
	clock += seconds
	local due = {}
	for i = #timers, 1, -1 do
		if timers[i].at <= clock then
			table.insert(due, 1, table.remove(timers, i))
		end
	end
	for _, t in due do
		t.fn()
	end
end
local actionClock = 0
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		return { Disconnect = function() end }
	end
	return s
end
local sent = {}
local remote = { OnServerEvent = signal() }
function remote:FireClient(player, kind, data)
	table.insert(sent, { player = player, kind = kind, data = data })
end
function remote:FireAllClients(kind, data)
	table.insert(sent, { kind = kind, data = data })
end
local function last(kind: string): any
	for i = #sent, 1, -1 do
		if sent[i].kind == kind then
			return sent[i].data
		end
	end
	return nil
end
local function act(player, action, arg)
	actionClock += 10
	for _, fn in remote.OnServerEvent.fns do
		fn(player, action, arg)
	end
end

local profiles, readyFns = {}, {}
local Data = {}
function Data.Get(p)
	return profiles[p]
end
function Data.AddMoney(p, n)
	local pr = profiles[p]
	pr.Money = math.max(0, pr.Money + n)
end
function Data.Spend(p, n)
	local pr = profiles[p]
	if pr.Money < n then
		return false
	end
	pr.Money -= n
	return true
end
function Data.OnReady(fn)
	table.insert(readyFns, fn)
end
local function join(p, profile, away: number?)
	profiles[p] = profile
	for _, fn in readyFns do
		fn(p, profile, false, away or 0)
	end
end
local function newProfile(slots: number?)
	return { Money = 0, Critters = {}, NextId = 1, PenSlots = slots or P.StartSlots, PenExpands = 0, Discovered = {}, FirstCatchDone = false }
end

-- one plot, turned sideways so the box maths must follow the plot's rotation
local plot = Instance.new("Model")
plot.Name = "Plot1"
local pen = Instance.new("Model")
pen.Name = "Pen"
pen.Parent = plot
local area = Instance.new("Part")
area.Name = "PenArea"
area.Size = Vector3.new(Config.Map.PenSize - 2, 6, Config.Map.PenSize - 2)
area.CFrame = CFrame.new(200, 3, -80) * CFrame.Angles(0, math.rad(90), 0)
area.Parent = pen
local plotOf = {}
local Plots = { Get = function(p) return plotOf[p] end }

local Pose = { Set = function() end, Refresh = function() end, Forget = function() end }
local CritterModelsMarker = {}
local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
function Players:GetPlayers()
	return {}
end
local Workspace = {}
function Workspace:GetServerTimeNow()
	return clock
end
local ReplicatedStorage = {}
function ReplicatedStorage:WaitForChild()
	return CritterModelsMarker
end
local services = { Players = Players, Workspace = Workspace, ReplicatedStorage = ReplicatedStorage }
local env = table.clone(baseEnv)
env.game = { GetService = function(_, name) return services[name] end }
env.task = {
	delay = function(s, fn)
		table.insert(timers, { at = clock + s, fn = fn })
	end,
	spawn = function() end,
}
env.os = { clock = function() return actionClock end }
env.Random = { new = function() return { NextNumber = function() return math.random() end } end }
env.require = function(x)
	if x == CritterModelsMarker then
		return {}
	end
	return require(x)
end
local emptyMap = {}
function emptyMap:WaitForChild(name)
	if name == "Plots" then
		return { GetChildren = function() return {} end }
	end
	return { FindFirstChild = function() return nil end }
end

local CS = loadWith("src/ServerScriptService/CritterServer.lua", env)
CS.Start(Config, GM, remote, Data, Plots, emptyMap, Pose)

local function newPlayer(name: string)
	local p = Instance.new("Player")
	p.Name = name
	p.DisplayName = name
	p.UserId = #name * 7
	plotOf[p] = plot
	return p
end
-- stand the player at garden-floor spot (x, z); nil = far outside the garden
local standing = {}
local function standAt(p, x: number?, z: number?)
	standing[p] = { x, z }
	local char = Instance.new("Model")
	char.Name = p.Name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = char
	local at = if x and z then area.CFrame:PointToWorldSpace(Vector3.new(x, 0, z)) else Vector3.new(0, 0, 0)
	root.CFrame = CFrame.new(at)
	root.Position = at -- Lune doesn't fill Position in from CFrame
	p.Character = char
end
local function boxWorld(slot: number): Vector3
	local x, z = GM.gardenSlotOffset(Config, slot)
	return area.CFrame:PointToWorldSpace(Vector3.new(x, -area.Size.Y / 2, z))
end
local function entry(p, id)
	return p:FindFirstChild("Critters"):FindFirstChild(tostring(id))
end
-- grow one plant and wait until it is in the hands
-- (no body while it's handed over: the carried model needs Studio's model builder)
local function growOne(p)
	p.Character = Instance.new("Model") -- a body with no root part
	CS.Release(p, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = {} }, 1)
	advance(T.walkEnd + 0.1)
	local at = standing[p]
	if at then
		standAt(p, at[1], at[2])
	end
end


----------------------------------------------------------------------
-- S8 checks
----------------------------------------------------------------------
local function findIn(list, fn)
	for _, v in list do
		if fn(v) then
			return v
		end
	end
	return nil
end
local function countKind(kind: string): number
	local n = 0
	for _, s in sent do
		if s.kind == kind then
			n += 1
		end
	end
	return n
end

print("Index:")
local list = GM.indexList(Config)
local playableZones = #Config.Bands
check(#list == #Config.Critters and playableZones == 20, "Index lists the " .. #Config.Critters .. " plants of all 20 zones (got " .. #list .. ")")
check(findIn(list, function(c) return c.Band == 7 end) ~= nil, "Sky Garden plants are in the Index now that it's open (S17)")
Config.Index.CountLockedZones = true
check(#GM.indexList(Config) == #Config.Critters, "CountLockedZones = true shows every plant")
Config.Index.CountLockedZones = false
local disc = { [list[1].Id] = true, [list[9].Id] = true, [list[20].Id] = true, Phoenix = true, Cloudcot = true }
local f, t = GM.indexCount(Config, disc)
check(f == 4 and t == #list, "found counts only Index plants (old animals don't count; S17: Sky Garden's Cloudcot does): " .. f .. "/" .. t)
check(GM.indexCount(Config, nil) == 0, "no discoveries = 0 found")

print("Server messages:")
local duchess = GM.critter(Config, "DawnDuchess")
check(GM.announceText(Config, "Selim", duchess, nil, nil) == "Selim grew a Dawn Duchess!", "message text: " .. GM.announceText(Config, "Selim", duchess, nil, nil))
check(GM.announceText(Config, "Selim", duchess, "Golden", "Shocked") == "Selim grew a Dawn Duchess! (Gold + Shocked)", "mutations go after it: " .. GM.announceText(Config, "Selim", duchess, "Golden", "Shocked"))
local epic = findIn(Config.Critters, function(c) return c.Rarity == "Epic" end)
check(string.find(GM.announceText(Config, "A", { Name = "Elderbloom Sage", Rarity = "Divine" }), "grew an Elderbloom", 1, true) ~= nil, "'an' before a vowel")
check(string.find(string.upper(GM.announceText(Config, "A", epic)), string.upper(epic.Rarity), 1, true) == nil, "S10: the message never says the rarity")
check(Config.CritterRelease.AnnounceFrom == "Divine", "messages start at Divine (the brief)")

print("Quest list:")
local Q = Config.Quests
local validKinds = { Throw = 1, Grow = 1, GrowRarity = 1, Plant = 1, Sell = 1, Zone = 1, Seed = 1, Trainer = 1, Power = 1, Find = 1, Boxes = 1, Income = 1, Distance = 1, Discover = 1, CompleteZone = 1, Zones = 1, Perfect = 1 } -- S23: four new kinds
local validTargets = { [""] = 1, ThrowSpot = 1, Garden = 1, Trainer = 1, SeedStands = 1, SellStall = 1 }
local allOk, why = true, ""
for step = 1, #Q.List + #Q.Repeat * 3 do
	local q = GM.questAt(Config, step)
	local text = GM.questText(Config, q)
	local bad = nil
	if not validKinds[q.Kind] then bad = "kind " .. tostring(q.Kind) end
	if not validTargets[q.Target] then bad = "target " .. tostring(q.Target) end
	if string.find(text, "[{}]") or text == "" then bad = "text '" .. text .. "'" end
	if q.Kind == "Zone" and not Config.Bands[q.Goal] then bad = "zone " .. q.Goal end
	if q.Kind == "Seed" and not Config.Seeds[q.Goal] then bad = "seed " .. q.Goal end
	if q.Kind == "Trainer" and not Config.CrankStations[q.Goal] then bad = "trainer " .. q.Goal end
	if q.Kind == "Find" and q.Goal > #list then bad = "find more than exist" end
	if q.Kind == "Boxes" and q.Goal > Config.Pen.MaxSlots then bad = "boxes" end
	if q.Kind == "GrowRarity" and GM.rarityName(Config, q.Rarity) ~= q.Rarity then bad = "rarity" end
	if q.Kind == "GrowRarity" and not findIn(Config.Rarities, function(r) return r.Id == q.Rarity end) then bad = "rarity " .. tostring(q.Rarity) end
	if q.Goal < 1 then bad = "goal" end
	if bad then
		allOk, why = false, "step " .. step .. ": " .. bad
		break
	end
end
check(allOk, "every quest (list + 3 rounds of repeats) has a real kind, target, goal and filled-in text " .. why)
check(GM.questText(Config, GM.questAt(Config, 1)) == "Throw your first seed!", "quest 1: Throw your first seed!")
local zoneStep = findIn({ 1, 2, 3, 4, 5, 6, 7, 8 }, function(s) return GM.questAt(Config, s).Kind == "Zone" end)
check(GM.questText(Config, GM.questAt(Config, zoneStep)) == "Throw a seed into Berry Forest", "the brief's example: Throw a seed into Berry Forest")
local incomeStep = findIn({ 10, 11, 12, 13, 14, 15, 16 }, function(s) return GM.questAt(Config, s).Kind == "Income" end)
check(GM.questText(Config, GM.questAt(Config, incomeStep)) == "Earn $100/s from your garden", "income quest text")
local r1 = GM.questAt(Config, #Q.List + 1)
local r2 = GM.questAt(Config, #Q.List + 1 + #Q.Repeat)
check(r1.Repeat and r1.Reward == nil and r1.Kind == Q.Repeat[1].Kind, "after the list, the repeat quests start")
check(r2.Kind == r1.Kind and r2.Goal == r1.Goal + (Q.Repeat[1].GoalStep or 0), "each time round, goals grow by GoalStep")
check(GM.questReward(Config, r1, 0) == Q.MinReward, "repeat reward is at least MinReward")
check(GM.questReward(Config, r1, 100) == 100 * Q.RewardSeconds, "repeat reward = RewardSeconds of income")
check(GM.questReward(Config, GM.questAt(Config, 1), 999) == Q.List[1].Reward, "list quests pay their fixed Reward")
local epicQ = { Kind = "GrowRarity", Rarity = "Epic", Goal = 1 }
check(GM.questStep(Config, epicQ, "Grow", { rarity = "Legendary" }) == 1, "a Legendary counts for 'Epic or rarer'")
check(GM.questStep(Config, epicQ, "Grow", { rarity = "Rare" }) == 0, "a Rare doesn't")
check(GM.questStep(Config, { Kind = "Grow", Goal = 5 }, "Plant") == 0, "planting doesn't count as growing")

print("Plants grown, Index and messages through the real CritterServer:")
local pi = newPlayer("Indexer")
local prof = newProfile(6)
join(pi, prof)
check(prof.Grown == 0, "a new save starts with 0 plants grown")
check(pi:GetAttribute("IndexFound") == 0 and pi:GetAttribute("IndexTotal") == #list, "the Player shows Found 0/" .. #list)
local oldRoll = GM.rollCritter
GM.rollCritter = function() return duchess, nil, 8000 end
local before = countKind("Announce")
growOne(pi)
local caught = last("Caught")
check(prof.Grown == 1, "growing a plant counts on the Most Plants number")
check(pi:FindFirstChild("Index") and pi:FindFirstChild("Index"):GetAttribute("DawnDuchess") == true, "the Index folder marks Dawn Duchess found")
check(caught.indexFound == 1 and caught.indexTotal == #list and caught.isNew == true, "Caught says Found 1/" .. #list)
check(pi:GetAttribute("IndexFound") == 1, "the Player's IndexFound goes up")
local ann = last("Announce")
check(countKind("Announce") == before + 1 and ann and ann.text == "Indexer grew a Dawn Duchess!" and ann.species == "DawnDuchess", "a Divine plant tells the whole server: " .. tostring(ann and ann.text))
local mythic = findIn(Config.Critters, function(c) return c.Rarity == "Mythical" end)
GM.rollCritter = function() return mythic, nil, 1000 end
before = countKind("Announce")
for _ = 1, 3 do
	act(pi, "Sell", (last("Caught") :: any).id)
	growOne(pi)
end
check(countKind("Announce") == before, "a Mythical no longer posts a server message (Divine or above only)")
check(prof.Grown == 4, "selling doesn't lower plants grown")
GM.rollCritter = oldRoll
local legacy = newPlayer("Veteran")
local lp = newProfile(6)
lp.Discovered = { [list[1].Id] = true, [list[2].Id] = true }
lp.Critters = { { i = 1, s = list[1].Id, st = "Stored" }, { i = 2, s = list[2].Id, st = "Stored" } }
lp.NextId = 3
join(legacy, lp)
check(lp.Grown == 2, "an old save starts Most Plants at the plants it owns")
check(legacy:GetAttribute("IndexFound") == 2 and legacy:FindFirstChild("Index"):GetAttribute(list[2].Id) == true, "an old save's Index is filled in on join")

----------------------------------------------------------------------
print("Quests through the real QuestServer:")
local qsent = {}
local qremote = {}
function qremote:FireClient(player, kind, data)
	table.insert(qsent, { player = player, kind = kind, data = data })
end
local qplayers = {}
local QPlayers = {}
function QPlayers:GetPlayers()
	return qplayers
end
local qenv = table.clone(baseEnv)
qenv.game = { GetService = function(_, name) return if name == "Players" then QPlayers else nil end }
qenv.task = { spawn = function() end, wait = function() end, delay = function() end }
local Progress = loadWith("src/ServerScriptService/Progress.lua", table.clone(baseEnv))
local QS = loadWith("src/ServerScriptService/QuestServer.lua", qenv)
local qprofiles, qready = {}, {}
local QData = {
	Get = function(p) return qprofiles[p] end,
	AddMoney = function(p, n) qprofiles[p].Money += n end,
	OnReady = function(fn) table.insert(qready, fn) end,
}
QS.Start(Config, GM, qremote, QData, Progress)
local function qjoin(p, profile, isNew)
	qprofiles[p] = profile
	table.insert(qplayers, p)
	for _, fn in qready do
		fn(p, profile, isNew, 0)
	end
end
local function fullProfile()
	return { Money = 0, Shots = 0, BandsCleared = {}, Critters = {}, PenSlots = 6, PenExpands = 0, Discovered = {}, Balls = { ["1"] = true }, Ball = 1, Station = 1, CrankLevel = 1, CrankXp = 0, BestThrow = 0 }
end
local function lastQuestDone()
	for i = #qsent, 1, -1 do
		if qsent[i].kind == "QuestDone" then
			return qsent[i].data
		end
	end
	return nil
end

local np = Instance.new("Player")
np.Name = "Newbie"
local npp = fullProfile()
qjoin(np, npp, true)
check(npp.Quest == 1 and np:GetAttribute("QuestText") == "Throw your first seed!", "a new player starts on quest 1")
check(np:GetAttribute("QuestGoal") == 1 and np:GetAttribute("QuestProgress") == 0, "progress 0/1")
check(np:GetAttribute("QuestTarget") == "ThrowSpot" and np:GetAttribute("ShowGuide") == true, "arrows point to the throw spot for new players")
check(np:GetAttribute("QuestReward") == Q.List[1].Reward, "the reward is on the Player")
Progress.Note(np, "Grow", { rarity = "Common" })
check(npp.Quest == 1, "growing doesn't finish a throw quest")
Progress.Note(np, "Throw", { band = 1 })
local done = lastQuestDone()
check(done and done.step == 1 and done.reward == Q.List[1].Reward and npp.Money == Q.List[1].Reward, "throwing finishes quest 1 and pays its reward")
check(done and done.nextText == "Plant it in your garden", "QuestDone says what's next")
check(npp.Quest == 2 and np:GetAttribute("QuestTarget") == "Garden", "quest 2 points at the garden")
Progress.Note(np, "Plant")
check(npp.Quest == 3 and np:GetAttribute("QuestProgress") == 20 and np:GetAttribute("QuestGoal") == 30, "Throw Power quest shows 20/30")
npp.CrankLevel = 3
Progress.Note(np, "Trained")
check(npp.Quest == 4, "reaching 30 Throw Power finishes it")
for i = 1, 4 do
	Progress.Note(np, "Grow", { rarity = "Common" })
end
check(npp.Quest == 4 and np:GetAttribute("QuestProgress") == 4, "Grow 5 plants: 4/5")
check(npp.QuestCount == 4, "the count is saved in the profile")
Progress.Note(np, "Grow", { rarity = "Common" })
check(npp.Quest == 5, "5/5 finishes it")
check(np:GetAttribute("QuestTarget") == "SeedStands" and np:GetAttribute("QuestTargetIndex") == 2, "Buy the Sprouty Seed points at stand 2")
npp.Balls["2"] = true
npp.BandsCleared["2"] = true
npp.Station = 2
local doneBefore = #qsent
QS._check(np)
check(npp.Quest == 8 and #qsent == doneBefore + 3, "things already done finish one after another (up to 3 per check)")
local money = npp.Money
local expected = 0
for s = 1, 7 do
	expected += Q.List[s].Reward
end
check(money == expected, "every finished quest paid exactly once ($" .. money .. ")")
npp.Quest = #Q.List + 1
npp.QuestCount = 0
np:SetAttribute("Income", 50)
QS._check(np)
check(np:GetAttribute("QuestReward") == math.max(Q.MinReward, 50 * Q.RewardSeconds), "repeat quest reward follows income")
for _ = 1, Q.Repeat[1].Goal do
	Progress.Note(np, "Grow", { rarity = "Common" })
end
check(npp.Quest == #Q.List + 2, "repeat quests finish and move on")
check(np:GetAttribute("ShowGuide") == false, "no arrows for experienced players")

local vp = Instance.new("Player")
vp.Name = "Vet"
local vpp = fullProfile()
vpp.Shots = 50
vpp.BandsCleared = { ["1"] = true, ["2"] = true, ["3"] = true }
vpp.Balls = { ["1"] = true, ["2"] = true, ["3"] = true }
vpp.Station = 2
vpp.CrankLevel = 10
for i = 1, 10 do
	vpp.Discovered[list[i].Id] = true
end
qjoin(vp, vpp, false)
-- S22: the garden quest moved later, so the vet now stops at the first count quest it hasn't done (Grow an Epic)
local boxStep = findIn({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }, function(s) return GM.questAt(Config, s).Kind == "GrowRarity" end)
check(vpp.Quest == boxStep and vpp.Money == 0, "an old save skips what it already did, with no rewards (now on: " .. tostring(vp:GetAttribute("QuestText")) .. ")")
local fp = Instance.new("Player")
fp.Name = "Fresh"
local fpp = fullProfile()
qjoin(fp, fpp, false)
check(fpp.Quest == 1, "an old save that never threw starts at quest 1")

----------------------------------------------------------------------
print("Leaderboards:")
local LB = loadWith("src/ServerScriptService/LeaderboardServer.lua", (function()
	local e = table.clone(baseEnv)
	local lbPlayers = {}
	local users = {}
	function lbPlayers:GetPlayers() return users end
	function lbPlayers:GetPlayerByUserId(id)
		for _, u in users do
			if u.UserId == id then return u end
		end
		return nil
	end
	function lbPlayers:GetNameFromUserIdAsync(id) return "user" .. id end
	local map = Instance.new("Model")
	map.Name = "Map"
	local boards = Instance.new("Model")
	boards.Name = "Leaderboards"
	boards.Parent = map
	for _, def in Config.Leaderboards do
		local m = Instance.new("Model")
		m.Name = "Leaderboard_" .. def.Id
		local screen = Instance.new("Part")
		screen.Name = "Screen"
		screen.Parent = m
		local gui = Instance.new("SurfaceGui")
		gui.Name = "BoardGui"
		gui.Parent = screen
		local header = Instance.new("Frame")
		header.Name = "Header"
		header.Parent = gui
		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Parent = header
		local rows = Instance.new("Frame")
		rows.Name = "Rows"
		rows.Parent = gui
		for r = 1, Config.LeaderboardRows do
			local row = Instance.new("Frame")
			row.Name = "Row" .. r
			row.Parent = rows
			for _, n in { "Rank", "Name", "Value" } do
				local l = Instance.new("TextLabel")
				l.Name = n
				l.Parent = row
			end
		end
		m.Parent = boards
	end
	local ws = { FindFirstChild = function(_, n) return if n == "Map" then map else nil end }
	local dss = { GetOrderedDataStore = function() error("no API access in this test") end }
	e.game = { GetService = function(_, name)
		if name == "Players" then return lbPlayers end
		if name == "Workspace" then return ws end
		if name == "DataStoreService" then return dss end
		if name == "RunService" then return { IsStudio = function() return true end } end
		return nil
	end }
	e.task = { spawn = function() end, wait = function() end }
	e.warn = function() end
	_G.__lbUsers = users
	_G.__lbMap = map
	return e
end)())
local Format = loadWith("src/ReplicatedStorage/Format.lua", table.clone(baseEnv))
local lbProfiles = {}
LB.Start(Config, Format, { Get = function(p) return lbProfiles[p] end })
local function lbUser(name: string, id: number, best: number, grown: number, money: number)
	local fake = { UserId = id, DisplayName = name, Name = name }
	lbProfiles[fake] = { BestThrow = best, Grown = grown, Money = money }
	table.insert(_G.__lbUsers, fake)
end
lbUser("Ann", 11, 1234.6, 40, 1500)
lbUser("Bob", 22, 2500, 12, 2000000)
lbUser("Cal", 33, 0, 0, 0)
LB.Refresh()
local function board(id: string)
	return _G.__lbMap.Leaderboards:FindFirstChild("Leaderboard_" .. id)
end
local throwB = board(Config.Leaderboards[1].Id)
check(Config.Leaderboards[1].Stat == "BestThrow" and Config.Leaderboards[2].Stat == "Grown" and Config.Leaderboards[3].Stat == "Money", "the boards are Longest Throw, Most Plants, Richest (the brief)")
check(throwB.Screen.BoardGui.Header.Title.Text == "LONGEST THROW", "board title comes from Config")
check(throwB.Screen.BoardGui.Rows.Row1:FindFirstChild("Name").Text == "Bob" and throwB.Screen.BoardGui.Rows.Row1.Value.Text == "2,500 studs", "Longest Throw #1: Bob 2,500 studs")
check(throwB.Screen.BoardGui.Rows.Row2.Value.Text == "1,234 studs", "#2: Ann 1,234 studs (whole studs)")
check(throwB.Screen.BoardGui.Rows.Row3:FindFirstChild("Name").Text == "---" and throwB:GetAttribute("Rows") == 2, "players with 0 aren't listed")
local plantsB = board(Config.Leaderboards[2].Id)
check(plantsB:GetAttribute("Row1Name") == "Ann" and plantsB:GetAttribute("Row1Value") == 40, "Most Plants #1: Ann 40 (also as attributes)")
local moneyB = board(Config.Leaderboards[3].Id)
check(moneyB.Screen.BoardGui.Rows.Row1.Value.Text == "$2M" and moneyB.Screen.BoardGui.Rows.Row2.Value.Text == "$1.5K", "Richest shows money: $2M, $1.5K")
local merged = LB.Merge(
	{ { userId = 1, name = "Far", value = 900 }, { userId = 11, name = "Ann", value = 5000 } },
	{ { userId = 11, name = "Ann", value = 1500 }, { userId = 22, name = "Bob", value = 300 } },
	2
)
check(#merged == 2 and merged[1].userId == 11 and merged[1].value == 1500 and merged[2].userId == 1, "players here show their newest number; other servers fill the rest; rows are capped")

if failures > 0 then
	error(failures .. " S8 check(s) FAILED")
end
print("All S8 checks passed.")
