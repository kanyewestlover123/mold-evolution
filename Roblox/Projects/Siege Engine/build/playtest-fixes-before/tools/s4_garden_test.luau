-- S4 garden checks outside Studio (Lune): runs the real CritterServer with a
-- stand-in plot and checks the planter boxes, planting, a full garden, My Plants
-- actions (Pick Up, Place, Sell, Equip Best), buying boxes, loading old saves
-- and offline earnings.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s4_garden_test.luau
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
	return { Money = 0, Critters = {}, NextId = 1, PenSlots = slots or 6 --[[ these tests use a 6-box garden; S22 starts at 8 ]], PenExpands = 0, Discovered = {}, FirstCatchDone = false }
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
local function rec(profile, id)
	for _, r in profile.Critters do
		if r.i == id then
			return r
		end
	end
	return nil
end
local function slotsUnique(profile): boolean
	local used = {}
	for _, r in profile.Critters do
		if r.st == "Pen" then
			if not r.sl or used[r.sl] then
				return false
			end
			used[r.sl] = true
		elseif r.sl ~= nil then
			return false
		end
	end
	return true
end
local function near(a: Vector3?, b: Vector3): boolean
	return a ~= nil and (a - b).Magnitude < 0.01
end

----------------------------------------------------------------------
print("Planting into boxes:")
local a = newPlayer("A")
local pa = newProfile()
join(a, pa)
growOne(a)
check(a:GetAttribute("Carrying") ~= "", "the plant is in the hands")
standAt(a, nil, nil)
act(a, "PlaceHeld", boxWorld(4))
check(rec(pa, 1).st == "Held", "can't plant from outside the garden")
check(string.find(last("Notice") or "", "garden") ~= nil, "notice says to walk into the garden")
local sx, sz = GM.gardenSlotOffset(Config, 2)
standAt(a, sx, sz)
act(a, "PlaceHeld", boxWorld(4) + Vector3.new(0.6, 0, 0.4))
check(rec(pa, 1).st == "Pen" and rec(pa, 1).sl == 4, "tapping near box 4 plants it in box 4")
check(entry(a, 1):GetAttribute("Slot") == 4, "the Slot attribute says 4")
check(near(entry(a, 1):GetAttribute("PlaceAt"), boxWorld(4)), "PlaceAt is box 4's floor in the world (rotated plot)")
check(last("Placed") and last("Placed").slot == 4 and near(last("Placed").at, boxWorld(4)), "Placed message gives the box and its spot")
check(a:GetAttribute("Carrying") == "", "hands are free again")

growOne(a)
act(a, "PlaceHeld", nil)
check(rec(pa, 2).sl == 2, "no tap: the free box nearest where you stand")
growOne(a)
act(a, "PlaceHeld", boxWorld(4))
check(rec(pa, 3).st == "Pen" and rec(pa, 3).sl ~= 4 and slotsUnique(pa), "tapping a used box picks the nearest free one")

-- fill the rest of the garden
for _ = 1, 3 do
	growOne(a)
	act(a, "PlaceHeld", nil)
end
check(a:GetAttribute("PenCount") == 6 and slotsUnique(pa), "6 plants in 6 different boxes")
growOne(a)
act(a, "PlaceHeld", nil)
check(rec(pa, 7).st == "Held", "a full garden refuses the 7th")
check(string.find(last("Notice") or "", "full") ~= nil, "notice says the garden is full")

print("My Plants actions:")
act(a, "PickUp", 1)
check(rec(pa, 1).st == "Stored" and rec(pa, 1).sl == nil and entry(a, 1):GetAttribute("Slot") == nil, "Pick Up frees box 4")
check(entry(a, 1):GetAttribute("PlaceAt") == nil, "a picked-up plant has no spot")
act(a, "PlaceHeld", boxWorld(1))
check(rec(pa, 7).st == "Pen" and rec(pa, 7).sl == 4, "the freed box takes the next plant")
act(a, "Place", 1)
check(rec(pa, 1).st == "Stored", "My Plants Place refuses when the garden is full")
local soldId = nil
for _, r in pa.Critters do
	if r.st == "Pen" and r.sl == 2 then
		soldId = r.i
	end
end
local before = pa.Money
act(a, "Sell", soldId)
check(rec(pa, soldId) == nil and pa.Money > before, "Sell removes it and pays")
act(a, "Place", 1)
check(rec(pa, 1).st == "Pen" and rec(pa, 1).sl == 2, "My Plants Place uses the lowest free box (2)")

-- Equip Best: give one stored plant a huge income so it must go in
local top = { i = 50, s = Config.Critters[#Config.Critters].Id, m = nil, st = "Stored" }
table.insert(pa.Critters, top)
local keepSlots = {}
for _, r in pa.Critters do
	if r.st == "Pen" then
		keepSlots[r.i] = r.sl
	end
end
a.Character = Instance.new("Model") -- S9: the leftover goes into the hands (carried model needs Studio)
act(a, "EquipBest")
local inPen, moved = 0, 0
for _, r in pa.Critters do
	if r.st == "Pen" then
		inPen += 1
		if keepSlots[r.i] and keepSlots[r.i] ~= r.sl then
			moved += 1
		end
	end
end
check(rec(pa, 50).st == "Pen", "Equip Best puts the best plant in")
check(inPen == 6 and slotsUnique(pa), "Equip Best fills exactly 6 boxes, no box used twice")
check(moved == 0, "plants that stay keep their boxes")
local heldN = 0
for _, r in pa.Critters do
	if r.st == "Held" then
		heldN += 1
	end
end
check(heldN == 1, "S9: full garden: the best plant that didn't fit is in the hands")

print("Buying more boxes:")
pa.Money = 0 -- S7: a lucky Gold/Rainbow sale earlier could otherwise pay for it
act(a, "ExpandPen")
check(pa.PenSlots == 6 and string.find(last("Notice") or "", "money") ~= nil, "not enough money: nothing bought")
local price = GM.expandPrice(Config, 0)
pa.Money = price + 1e6 -- S22: the first expansion costs $5M
act(a, "ExpandPen")
check(pa.PenSlots == 6 + P.ExpandSlots and pa.Money == 1e6, "buying adds boxes and charges the price")
act(a, "EquipBest")
local n = 0
for _, r in pa.Critters do
	if r.st == "Pen" then
		n += 1
	end
end
check(n == math.min(#pa.Critters, pa.PenSlots) and slotsUnique(pa), "the new boxes get used")

print("Loading saves:")
local b = newPlayer("B")
local old = newProfile(10) -- a save from before S4: 10 slots, plants with no box
for i = 1, 11 do
	table.insert(old.Critters, { i = i, s = Config.Critters[1].Id, st = "Pen" })
end
old.Critters[1].sl = 7 -- one already has a box
old.Critters[2].sl = 7 -- ...and one claims the same box
old.Critters[3].sl = 99 -- ...and one a box that doesn't exist
old.NextId = 12
join(b, old)
local penN, storedN = 0, 0
for _, r in old.Critters do
	if r.st == "Pen" then
		penN += 1
	elseif r.st == "Stored" then
		storedN += 1
	end
end
check(old.PenSlots == 10, "an older save keeps its 10 boxes")
check(penN == 10 and storedN == 1 and #old.Critters == 11, "10 planted, the extra one picked up, nothing lost")
check(old.Critters[1].sl == 7 and slotsUnique(old), "a valid box is kept; doubled/missing boxes are fixed")
check(near(entry(b, 1):GetAttribute("PlaceAt"), boxWorld(7)), "loaded plants get their box spots")

-- the plot is claimed after the data loads: spots appear when it is
local c = newPlayer("C")
plotOf[c] = nil
local pc = newProfile()
table.insert(pc.Critters, { i = 1, s = Config.Critters[1].Id, st = "Pen" })
pc.NextId = 2
join(c, pc)
check(pc.Critters[1].sl == 1 and entry(c, 1):GetAttribute("PlaceAt") == nil, "no plot yet: box 1 but no spot")
-- (Filling the spot in when the plot is claimed later runs on PlotId's change
-- signal, which Lune doesn't have: checked in Studio, not here.)

print("Offline earnings:")
local d = newPlayer("D")
local pd = newProfile()
table.insert(pd.Critters, { i = 1, s = Config.Critters[1].Id, st = "Pen", sl = 1 })
table.insert(pd.Critters, { i = 2, s = Config.Critters[1].Id, st = "Stored" })
pd.NextId = 3
join(d, pd, 5 * 3600)
local perSec = GM.income(Config, Config.Critters[1].Id, nil)
local off = last("Offline")
check(off and off.amount == math.floor(perSec * Config.Income.OfflineCapHours * 3600), "pays garden income for the 4-hour cap, not 5 hours")
check(off and off.capped == true and pd.Money == off.amount, "says it was capped and adds the money")
local e = newPlayer("E")
local pe = newProfile()
table.insert(pe.Critters, { i = 1, s = Config.Critters[1].Id, st = "Pen", sl = 1 })
pe.NextId = 2
local count = #sent
join(e, pe, 30)
local got = false
for i = count + 1, #sent do
	if sent[i].kind == "Offline" then
		got = true
	end
end
check(not got and pe.Money == 0, "away under a minute: no offline card")

print()
if failures == 0 then
	print("S4 garden: all checks passed")
else
	print("S4 garden: " .. failures .. " FAILED")
	error("s4 garden test failed")
end
