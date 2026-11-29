-- S2 hand delivery checks outside Studio (Lune): runs the real CritterServer
-- with stand-in services and checks that a landed seed's plant is saved as Held,
-- goes into the player's hands when the reveal ends / is skipped / they respawn,
-- survives leaving and rejoining, is never duplicated, and that a full
-- inventory is handled explicitly.
-- Usage (from "Projects/Siege Engine"):  lune run tools/hand_delivery_test.luau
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
-- This test is about WHEN the plant reaches your hands, so every reveal is pinned to the
-- plain level (0). Before, a random rarer roll made a longer reveal and the test failed
-- now and then (the "intermittent" failure noted since S14).
Config.Growth.DramaRarity = nil
Config.Growth.DramaFromLuck = { [0] = 0, 0, 0, 0, 0, 0, 0, 0, 0 }
-- 2026-11-18: every mutation now asks for a bigger reveal (time for the HUGE pump-up), so pin those too
for _, m in Config.Mutations do
	m.RevealLevel = nil
end
local T = GM.growthTimes(Config)

----------------------------------------------------------------------
-- Stand-ins: clock, timers, remote, players, saves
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
local function messages(kind: string): { any }
	local out = {}
	for _, m in sent do
		if m.kind == kind then
			table.insert(out, m.data)
		end
	end
	return out
end
local function act(player, action, arg)
	actionClock += 10
	for _, fn in remote.OnServerEvent.fns do
		fn(player, action, arg)
	end
end

local profiles = {}
local money = {}
local readyFns = {}
local Data = {}
function Data.Get(p)
	return profiles[p]
end
function Data.AddMoney(p, n)
	money[p] = (money[p] or 0) + n
end
function Data.OnReady(fn)
	table.insert(readyFns, fn)
end
local function newProfile()
	return { Critters = {}, NextId = 1, PenSlots = 3, PenExpands = 0, Discovered = {}, FirstCatchDone = false }
end
local function join(p, profile)
	profiles[p] = profile
	for _, fn in readyFns do
		fn(p, profile, false, 0)
	end
end

local Pose = { Set = function() end, Refresh = function() end, Forget = function() end }
local Plots = { Get = function() return nil end }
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
	spawn = function() end, -- the income loop isn't needed here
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

local function held(profile): { any }
	local out = {}
	for _, r in profile.Critters do
		if r.st == "Held" then
			table.insert(out, r)
		end
	end
	return out
end
local function newPlayer(name: string)
	local p = Instance.new("Player")
	p.Name = name
	return p
end
local function landSeed(p, shot)
	return CS.Release(p, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = shot }, 1)
end

----------------------------------------------------------------------
print("Award goes to the hand at the end of the reveal:")
local a = newPlayer("A")
local pa = newProfile()
join(a, pa)
local shot1 = {}
check(landSeed(a, shot1) == true, "Release sends a reveal")
local caught = messages("Caught")[1]
check(caught ~= nil and caught.where == "Held", "Caught says where = Held")
check(caught and caught.deliverAt == clock + T.walkEnd, "Caught gives deliverAt = stopAt + growthTimes.walkEnd")
check(caught and caught.stopAt == clock and caught.id == 1 and caught.gardenAt == nil, "Caught keeps stopAt/id and has no garden spot")
check(#pa.Critters == 1 and pa.Critters[1].st == "Held", "the save has it as Held straight away (not Pen)")
check(a:GetAttribute("Carrying") == "", "not in the hands while it's still growing")
check(CS.HasHeld(a), "HasHeld blocks throwing during the reveal")
check(landSeed(a, shot1) == false and #pa.Critters == 1, "the same throw can't award twice")
act(a, "PlaceHeld")
check(pa.Critters[1].st == "Held", "can't place it before it arrives")
act(a, "Sell", 1)
check(#pa.Critters == 1 and (money[a] or 0) == 0, "can't sell it before it arrives")
act(a, "EquipBest")
check(pa.Critters[1].st == "Held", "Equip Best can't move it before it arrives")
advance(T.walkEnd - 0.1)
check(a:GetAttribute("Carrying") == "", "still growing just before the reveal ends")
advance(0.2)
check(a:GetAttribute("Carrying") == pa.Critters[1].s, "in the hands when the reveal ends")
check(#messages("Delivered") == 1 and messages("Delivered")[1].id == 1, "one Delivered message")
check(CS.Deliver(a) == false and #messages("Delivered") == 1, "a second Deliver does nothing")
advance(100)
check(#messages("Delivered") == 1, "no late timer delivers again")

print("Skip delivers now, and the old timer doesn't fire twice:")
local b = newPlayer("B")
local pb = newProfile()
join(b, pb)
landSeed(b, {})
advance(T.card + Config.Growth.TapAfter)
check(CS.Deliver(b) == true and b:GetAttribute("Carrying") ~= "", "skip puts it in the hands")
local delivered = #messages("Delivered")
advance(T.walkEnd)
check(#messages("Delivered") == delivered and #held(pb) == 1, "the reveal timer doesn't deliver again")

print("Respawn during the reveal:")
local c = newPlayer("C")
local pc = newProfile()
join(c, pc)
landSeed(c, {})
CS.Respawned(c)
check(c:GetAttribute("Carrying") ~= "" and #held(pc) == 1, "respawn mid-reveal delivers it")
CS.Respawned(c)
check(c:GetAttribute("Carrying") ~= "" and #held(pc) == 1, "respawn while carrying keeps it")

print("Leave mid-reveal and rejoin:")
local d = newPlayer("D")
local pd = newProfile()
join(d, pd)
landSeed(d, {})
delivered = #messages("Delivered")
for _, fn in Players.PlayerRemoving.fns do
	fn(d)
end
profiles[d] = nil
advance(T.walkEnd + 1) -- the old timer fires after they left
check(#messages("Delivered") == delivered, "no delivery to a player who left")
local saved = pd -- the save that was written on leave
local d2 = newPlayer("D")
join(d2, saved)
check(#held(saved) == 1 and #saved.Critters == 1, "rejoin: still exactly one plant, Held")
check(d2:GetAttribute("Carrying") == saved.Critters[1].s, "rejoin: it's in the hands")

print("A broken save with two Held keeps only one in hand:")
local e = newPlayer("E")
local pe = newProfile()
pe.Critters = { { i = 1, s = Config.Critters[1].Id, st = "Held" }, { i = 2, s = Config.Critters[1].Id, st = "Held" } }
pe.NextId = 3
join(e, pe)
check(#held(pe) == 1 and #pe.Critters == 2, "one Held, the other picked up, none lost")

print("Old saves: Waiting critters are picked up")
local w = newPlayer("W")
local pw = newProfile()
pw.Critters = { { i = 1, s = Config.Critters[1].Id, st = "Waiting" } }
pw.NextId = 2
join(w, pw)
check(pw.Critters[1].st == "Stored" and w:GetAttribute("Carrying") == "", "Waiting -> Stored")

print("S9: already holding one: the old one goes to My Plants, the new one comes to the hands, never two Held:")
local f = newPlayer("F")
local pf = newProfile()
pf.Critters = { { i = 1, s = Config.Critters[1].Id, st = "Held" } }
pf.NextId = 2
join(f, pf)
landSeed(f, {})
local last = messages("Caught")[#messages("Caught")]
check(last.where == "Held" and last.deliverAt ~= nil and last.swapped == 1, "Caught says Held and names the swapped plant")
check(#held(pf) == 1 and #pf.Critters == 2 and pf.Critters[1].st == "Stored" and pf.Critters[2].st == "Held", "save: old one Stored, new one Held")

print("Full inventory is sold straight away:")
local g = newPlayer("G")
local pg = newProfile()
for i = 1, Config.Pen.MaxOwned do
	table.insert(pg.Critters, { i = i, s = Config.Critters[1].Id, st = "Stored" })
end
pg.NextId = Config.Pen.MaxOwned + 1
join(g, pg)
landSeed(g, {})
last = messages("Caught")[#messages("Caught")]
check(last.where == "Sold" and last.autoSold == true and last.id == 0, "Caught says Sold")
check(#pg.Critters == Config.Pen.MaxOwned and (money[g] or 0) == last.sellPrice, "nothing added, paid the sell price once")
check(not CS.HasHeld(g) and g:GetAttribute("Carrying") == "", "hands stay empty")

print("Carry, place and sell after delivery still work:")
act(a, "Sell", 1)
check(#pa.Critters == 0 and a:GetAttribute("Carrying") == "" and (money[a] or 0) > 0, "selling the carried plant empties the hands")
check(not CS.HasHeld(a), "can throw again")

print("LaunchServer wiring (source):")
local ls = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(string.find(ls, "Critters.HasHeld(player)", 1, true) == nil, "S9: holding a plant no longer blocks aiming")
check(string.find(ls, "Critters.Deliver(player)", 1, true) ~= nil, "SkipReveal delivers to the hand")
check(string.find(ls, "shot = shot", 1, true) ~= nil, "Release gets the throw so it can't award twice")

if failures > 0 then
	error(`{failures} hand delivery check(s) failed`)
end
print("All hand delivery checks passed.")
