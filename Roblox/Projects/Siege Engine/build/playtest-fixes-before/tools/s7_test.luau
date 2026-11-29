-- S7 checks outside Studio (Lune): mutations (Big/Gold/Rainbow chances and
-- multipliers), luck labels, the weather event timer (WeatherServer) and plants
-- grown during weather getting the weather mutation through the real CritterServer.
-- The stand-in Roblox pieces are copied from tools/s4_garden_test.luau.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s7_test.luau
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

local function near(a: number, b: number, tol: number): boolean
	return math.abs(a - b) <= tol
end
local function mut(id: string)
	return GM.mutation(Config, id)
end

----------------------------------------------------------------------
print("Mutations (the brief's table):")
check(mut("Giant").Multiplier == 2 and GM.mutationName(Config, "Giant") == "Big", "Big x2")
check(mut("Golden").Multiplier == 10 and GM.mutationName(Config, "Golden") == "Gold", "Gold x10")
check(mut("Rainbow").Multiplier == 25, "Rainbow x25")
check(mut("Wet").Multiplier == 2 and mut("Wet").Weather == "Rain", "Wet x2, Rain only")
check(mut("Shocked").Multiplier == 15 and mut("Shocked").Weather == "Thunderstorm", "Shocked x15, Thunderstorm only")
check(mut("Starry").Multiplier == 30 and mut("Starry").Weather == "MeteorShower", "Starry x30, Meteor Shower only")
check(GM.mutationName(Config, nil) == "" and GM.mutationName(Config, "") == "", "no mutation shows no name")

local counts, n = {}, 400000
math.randomseed(7)
for _ = 1, n do
	local m = GM.rollMutation(Config, math.random)
	local id = if m then m.Id else "none"
	counts[id] = (counts[id] or 0) + 1
	if m and m.Weather then
		counts.weatherLeak = (counts.weatherLeak or 0) + 1
	end
end
local function rate(id: string): number
	return (counts[id] or 0) / n
end
-- 2026-11-18 economy (Selim: mutations show a lot more): were 1 in 10 / 100 / 1,000
check(near(rate("Giant"), 0.22, 0.006), string.format("Big about 1 in 5 (%.4f)", rate("Giant")))
check(near(rate("Golden"), 0.05, 0.003), string.format("Gold about 1 in 20 (%.4f)", rate("Golden")))
check(near(rate("Rainbow"), 0.01, 0.0012), string.format("Rainbow about 1 in 100 (%.5f)", rate("Rainbow")))
check((counts.weatherLeak or 0) == 0, "weather mutations never roll outside weather")
check(GM.rollWeatherMutation(Config, nil, function() return 0 end) == nil, "no weather event: no weather mutation")
check(GM.rollWeatherMutation(Config, "Thunderstorm", function() return 0 end) == mut("Shocked"), "Thunderstorm gives Shocked")
check(GM.rollWeatherMutation(Config, "Thunderstorm", function() return 0.99 end) == nil, "...only some of the time")

print("Income stacks:")
check(GM.income(Config, "Piproot", "Giant", "Shocked") == 30, "Big + Shocked Piproot earns 1 x 2 x 15 = 30/s")
check(GM.income(Config, "Piproot", "Rainbow", nil) == 25, "Rainbow Piproot 25/s")
check(GM.income(Config, "Piproot", nil, "Starry") == 30, "Starry Piproot 30/s")
check(GM.sellPrice(Config, "Piproot", "Giant", "Shocked") == math.floor(30 * Config.Pen.SellSeconds), "sell price uses both")
check(GM.income(Config, "Piproot", nil) == 1, "plain plant unchanged")

print("Luck labels:")
local function label(o)
	local _, t = GM.luckTier(Config, o)
	return t
end
check(label(5) == "", "1 in 5: no label")
check(label(10) == "LUCKY!", "1 in 10: LUCKY!")
check(label(45) == "SUPER LUCKY!", "1 in 45: SUPER LUCKY!")
check(label(120) == "MEGA LUCKY!", "1 in 120: MEGA LUCKY!")
check(label(220) == "INSANE LUCK!", "1 in 220: INSANE LUCK! (like the TFFA card)")
-- 2026-11-18 economy (Selim: mutations show a lot more): Gold is 1 in 20
check(GM.resultOneIn(Config, 5, mut("Golden"), nil, nil) == 100, "a 1 in 5 Gold plant shows 1 in 100")
check(GM.resultOneIn(Config, 5, nil, mut("Shocked"), "Thunderstorm") == 20, "a 1 in 5 Shocked plant (25%) shows 1 in 20")
check(GM.resultOneIn(Config, 5, nil, nil, "Thunderstorm") == 5, "weather on but no mutation: plant odds only")

----------------------------------------------------------------------
print("Weather timer:")
local wsAttrs = {}
function Workspace:SetAttribute(k, v)
	wsAttrs[k] = v
end
local studio = false
services.RunService = { IsStudio = function() return studio end }
-- Roblox's Random:NextNumber(min, max) (the shared stand-in ignores min and max)
env.Random = { new = function() return { NextNumber = function(_, a, b) local r = math.random() return if a then a + (b - a) * r else r end } end }
local function loadWeather()
	return loadWith("src/ServerScriptService/WeatherServer.lua", env)
end
local W = Config.Weather
local WS = loadWeather()
local startClock = clock
WS.Start(Config, GM, remote)
check(wsAttrs.Weather == "" and WS.Current() == nil, "starts with a clear sky")
local nextAt = wsAttrs.WeatherNext
check(nextAt >= startClock + W.GapMin - 0.01 and nextAt <= startClock + W.GapMax + 0.01, string.format("first event in 20 to 30 min (%.0f s)", nextAt - startClock))
advance(nextAt - clock + 0.01)
local ev = WS.Current()
local started = last("WeatherStart")
check(ev ~= nil and wsAttrs.Weather == ev, "an event starts on time: " .. tostring(ev))
check(started and started.id == ev and started.banner and #started.banner > 0 and started.mutation ~= nil, "everyone gets WeatherStart with the banner text")
check(started and near(started.ends - clock, W.Seconds, 0.05), "it lasts 3 minutes")
check(wsAttrs.WeatherNext == 0, "no next time while one is on")
check(WS.Begin("Rain") == false, "a second event can't start on top")
advance(W.Seconds)
check(WS.Current() == nil and wsAttrs.Weather == "" and last("WeatherEnd") and last("WeatherEnd").id == ev, "it ends, everyone gets WeatherEnd")
check(WS.EventAt(clock) == ev, "a seed stopping just after still counts (grace)")
check(WS.EventAt(clock + W.GraceSeconds + 1) == nil, "...but not after the grace time")
local gapLeft = wsAttrs.WeatherNext - clock
check(gapLeft >= W.GapMin - 0.1 and gapLeft <= W.GapMax + 0.1, string.format("next event 20 to 30 min later (%.0f s)", gapLeft))
check(WS.Begin("MeteorShower", 30) == true and WS.Current() == "MeteorShower", "Begin starts a chosen event (for S9's Weather Summon)")
advance(30.1)
check(WS.Current() == nil, "a chosen event ends after its time")

-- the mix of events over many
local seen = {}
for _ = 1, 300 do
	advance(wsAttrs.WeatherNext - clock + 0.01)
	local e = WS.Current()
	if e then
		seen[e] = (seen[e] or 0) + 1
		advance(W.Seconds + 0.01)
	end
end
check((seen.Rain or 0) > (seen.Thunderstorm or 0) and (seen.Thunderstorm or 0) > (seen.MeteorShower or 0) and (seen.MeteorShower or 0) > 0,
	string.format("all three happen, Rain most and Meteor Shower least (%d / %d / %d)", seen.Rain or 0, seen.Thunderstorm or 0, seen.MeteorShower or 0))

studio = true
local WS2 = loadWeather()
local s2 = clock
WS2.Start(Config, GM, remote)
check(near(wsAttrs.WeatherNext - s2, W.FirstSeconds, 0.01), "in Studio the first event comes after 20 s")

----------------------------------------------------------------------
print("Plants grown during weather:")
local p = newPlayer("Rainy")
local prof = newProfile()
join(p, prof)
local weatherNow: string? = nil
CS.SetWeather(function()
	return weatherNow
end)
local function grow(): any
	CS.Release(p, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = {} }, 1)
	local c = last("Caught")
	advance(T.walkEnd + 0.1)
	act(p, "Sell", c.id) -- keep hands free for the next one
	return c
end
weatherNow = nil
local bad = 0
for _ = 1, 200 do
	local c = grow()
	if c.weather ~= "" or c.event ~= "" then
		bad += 1
	end
	local _, txt = GM.luckTier(Config, c.oneIn)
	if c.luckText ~= txt then
		bad += 1
	end
end
check(bad == 0, "clear sky: no weather mutations, and the luck label matches the odds")
weatherNow = "Thunderstorm"
local shocked, wrong, incomeOk = 0, 0, true
for _ = 1, 400 do
	local c = grow()
	if c.weather == "Shocked" then
		shocked += 1
		if c.income ~= GM.income(Config, c.species, if c.mutation ~= "" then c.mutation else nil, "Shocked") then
			incomeOk = false
		end
		if c.event ~= "Thunderstorm" or c.weatherName ~= "Shocked" then
			incomeOk = false
		end
	elseif c.weather ~= "" then
		wrong += 1
	end
end
local share = shocked / 400
check(wrong == 0, "a Thunderstorm only gives Shocked")
check(near(share, Config.Weather.Events[2].Chance, 0.07), string.format("about 1 in 4 plants come out Shocked (%.2f)", share))
check(incomeOk, "Shocked plants earn the right income and say which event")

-- the weather mutation is saved and shown on the garden entry
local keptRec, kept = nil, nil
for _ = 1, 50 do
	CS.Release(p, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = {} }, 1)
	kept = last("Caught")
	advance(GM.growthTimes(Config, kept.drama).walkEnd + 0.1) -- S10: luckier reveals last longer
	if kept.weather ~= "" then
		break
	end
	act(p, "Sell", kept.id)
end
for _, x in prof.Critters do
	if x.i == kept.id then
		keptRec = x
	end
end
local e = entry(p, kept.id)
check(keptRec ~= nil and keptRec.w == "Shocked", "the save keeps the weather mutation (field w)")
check(e ~= nil and e:GetAttribute("Weather") == "Shocked" and e:GetAttribute("Income") == kept.income and e:GetAttribute("SellPrice") == kept.sellPrice,
	"the plant's entry shows Weather, Income and SellPrice")

-- an old save without `w` loads and earns as before
local p2 = newPlayer("OldSave")
local old = newProfile()
old.Critters = { { i = 1, s = "Piproot", m = "Golden", st = "Stored" } }
old.NextId = 2
join(p2, old)
local e2 = entry(p2, 1)
check(e2 ~= nil and e2:GetAttribute("Weather") == "" and e2:GetAttribute("Income") == 10, "old Gold plant (no weather field) earns 10/s, no weather")

print(if failures == 0 then "\nAll S7 checks passed." else string.format("\n%d S7 check(s) FAILED.", failures))
if failures > 0 then
	error("S7 checks failed")
end
