-- S9 checks outside Studio (Lune): the inventory (Equip / Unequip, throwing while
-- holding, Equip Best into the hands), gamepasses and dev products. Runs the real
-- CritterServer, MonetizationServer and WeatherServer with stand-in Roblox pieces
-- (copied from tools/hand_delivery_test.luau).
-- Usage (from "Projects/Siege Engine"):  lune run tools/s9_test.luau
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
-- Existing scenarios deliberately test unconfigured IDs and free Studio buys.
-- Use explicit fixtures now that production has real purchase IDs.
local configuredIds = {}
local configuredFakePurchases = Config.Testing.StudioFakePurchases
for _, entries in { Config.Monetization.Passes, Config.Monetization.Products } do
	for _, entry in entries do
		configuredIds[entry.Key] = entry.Id
		entry.Id = 0
	end
end
Config.Testing.StudioFakePurchases = true
local GM = loadWith("src/ReplicatedStorage/GameMath.lua", table.clone(baseEnv))
local T = GM.growthTimes(Config, 4) -- S10: the longest (luckiest) reveal, so every wait covers delivery
local MZ = Config.Monetization

----------------------------------------------------------------------
print("Config:")
local keys = {}
for _, p in MZ.Passes do
	keys[p.Key] = p
end
check(keys.DoubleMoney and keys.DoubleTraining and keys.ExtraThrow and keys.ExtraSlots ~= nil, "4 gamepasses: 2x Money, 2x Training, +1 Seed, Extra Garden Slots")
check(keys.AutoThrow == nil and #MZ.Passes == 4, "no Auto Throw")
check(Config.Rebirth == nil, "no rebirth")
local lucky = GM.product(Config, "LuckyThrow")
check(lucky ~= nil and lucky.Robux == 8 and MZ.LuckyThrowLuck == 100 and MZ.LuckyThrowsPerPurchase == 1, "100x Luck Throw: 8 Robux, 100x, one throw per purchase")
check(GM.product(Config, "ServerLuck") and GM.product(Config, "WeatherSummon") and GM.product(Config, "SeedPack") ~= nil, "Server Luck, Summon Rain and Seed Pack products")
check(GM.productById(Config, 0) == nil, "Id 0 (not set up) never matches a receipt")

----------------------------------------------------------------------
print("Luck boost (paid luck is real, past MaxLuck):")
local maxed = GM.rollOdds(Config, 1, 1e9, 1) -- base luck far over MaxLuck: same as MaxLuck
local capped = GM.rollOdds(Config, 1, Config.Rolls.MaxLuck, 1)
check(math.abs(maxed.plants[#maxed.plants].chance - capped.plants[#capped.plants].chance) < 1e-12, "base luck is still held to MaxLuck")
local boosted = GM.rollOdds(Config, 1, Config.Rolls.MaxLuck, 100)
check(boosted.plants[#boosted.plants].chance > capped.plants[#capped.plants].chance * 2, "a 100x boost on top makes the rarest plant much likelier")
local sum = 0
for _, p in boosted.plants do
	sum += p.chance
end
check(math.abs(sum - 1) < 1e-9, "boosted odds add up to 100%")
local plain = GM.seedOdds(Config, 1, 2, 1, false)
local lt = GM.luckyThrowOdds(Config, 1, 2)
check(lt.boost == 100 and lt.plants[#lt.plants].chance > plain.plants[#plain.plants].chance, "100x Luck Throw odds table (shown on the button) is better than a plain throw")
local pack = GM.packOdds(Config, 3)
check(pack.band == 3 and #pack.plants > 0 and pack.luck == MZ.PackLuck, "Seed Pack odds table for the buyer's zone")
check(GM.packOdds(Config, 7).band == 7 and GM.packOdds(Config, 99).band == 20, "Seed Pack from Sky Garden uses zone 7 (S17: open); past the end uses zone 20")
check(GM.furthestBand({ ["1"] = true, ["4"] = true, ["2"] = true }) == 4 and GM.furthestBand(nil) == 1, "furthest zone reached")

----------------------------------------------------------------------
print("Garden boxes with Extra Garden Slots:")
check(GM.gardenCapacity(Config) >= Config.Pen.MaxSlots + MZ.ExtraSlots, "layout has room for MaxSlots + pass boxes")
local half = (Config.Map.PenSize - 2) / 2
local inside = true
for slot = 1, GM.gardenCapacity(Config) do
	local x, z = GM.gardenSlotOffset(Config, slot)
	if math.abs(x) > half - 2 or math.abs(z) > half - 2 then
		inside = false
	end
end
check(inside, "all 36 boxes are at least 2 studs inside the fence")
check(GM.gardenSlots(Config, 6, 6) == 12 and GM.gardenSlots(Config, 999, 6) == Config.Pen.MaxSlots + 6 and GM.gardenSlots(Config, 999) == Config.Pen.MaxSlots, "pass adds 6 on top, up to MaxSlots + 6")
local MAX = Config.Pen.MaxSlots -- S22: 18 (was 30)
check(GM.freeGardenSlot(Config, {}, MAX, nil, nil, 6) == 1, "free box with pass")
local full = {}
for i = 1, MAX do
	full[i] = true
end
check(GM.freeGardenSlot(Config, full, MAX) == nil and GM.freeGardenSlot(Config, full, MAX, nil, nil, 6) == MAX + 1, "a maxed garden gets the next box from the pass")

----------------------------------------------------------------------
-- Stand-ins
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
	function s:Fire(...)
		for _, fn in self.fns do
			fn(...)
		end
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
local function lastOf(kind: string): any
	local m = messages(kind)
	return m[#m]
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
local saves = 0
local saveOk = true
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
function Data.SaveNow()
	saves += 1
	return saveOk
end
local function newProfile()
	return { Critters = {}, NextId = 1, PenSlots = 6, PenExpands = 0, Discovered = {}, FirstCatchDone = false, BandsCleared = { ["1"] = true } }
end
local function join(p, profile, away)
	profiles[p] = profile
	for _, fn in readyFns do
		fn(p, profile, false, away or 0)
	end
end

local wsAttrs = {}
local Workspace = {}
function Workspace:GetServerTimeNow()
	return clock
end
function Workspace:SetAttribute(k, v)
	wsAttrs[k] = v
end
function Workspace:GetAttribute(k)
	return wsAttrs[k]
end
local byUserId = {}
local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
function Players:GetPlayers()
	return {}
end
function Players:GetPlayerByUserId(id)
	return byUserId[id]
end
local isStudio = true
local RunService = {}
function RunService:IsStudio()
	return isStudio
end
local prompts = {}
local ownsPass = {}
local Marketplace = { PromptGamePassPurchaseFinished = signal() }
function Marketplace:UserOwnsGamePassAsync(_userId, passId)
	return ownsPass[passId] == true
end
function Marketplace:PromptGamePassPurchase(_p, id)
	table.insert(prompts, { kind = "Pass", id = id })
end
function Marketplace:PromptProductPurchase(_p, id)
	table.insert(prompts, { kind = "Product", id = id })
end
local CritterModelsMarker = {}
local ReplicatedStorage = {}
function ReplicatedStorage:WaitForChild()
	return CritterModelsMarker
end
local services = { Players = Players, Workspace = Workspace, ReplicatedStorage = ReplicatedStorage, RunService = RunService, MarketplaceService = Marketplace }
local env = table.clone(baseEnv)
env.game = { GetService = function(_, name) return services[name] end }
env.task = {
	delay = function(s, fn)
		table.insert(timers, { at = clock + s, fn = fn })
	end,
	spawn = function(fn, ...)
		if type(fn) == "function" then
			fn(...)
		end
	end,
}
env.os = { clock = function() return actionClock end, time = os.time }
env.Random = { new = function() return { NextNumber = function(_, a, b)
	local r = math.random()
	return if a then a + (b - a) * r else r
end } end }
env.require = function(x)
	if x == CritterModelsMarker then
		return {}
	end
	return require(x)
end
env.warn = function() end
local emptyMap = {}
function emptyMap:WaitForChild(name)
	if name == "Plots" then
		return { GetChildren = function() return {} end }
	end
	return { FindFirstChild = function() return nil end }
end
local Pose = { Set = function() end, Refresh = function() end, Forget = function() end }
local Plots = { Get = function() return nil end }

-- Start order as in Main: Monetization first (its OnReady runs first)
local MS = loadWith("src/ServerScriptService/MonetizationServer.lua", table.clone(env))
MS.Start(Config, GM, remote, Data)
-- CritterServer's income loop is a task.spawn(while true...) - keep it out
local critterEnv = table.clone(env)
critterEnv.task = { delay = env.task.delay, spawn = function() end, defer = function(fn, ...) fn(...) end }
-- S9 fix (hotbar): Lune Instances have no events, so each Tool CritterServer makes
-- is wrapped: its AncestryChanged handler is kept in toolMoved[tool] and the
-- test calls it after moving the Tool like a phone would.
local toolMoved = {}
critterEnv.Instance = {
	new = function(className)
		local real = Instance.new(className)
		if className ~= "Tool" then
			return real
		end
		local fake = {
			AncestryChanged = { Connect = function(_, fn)
				toolMoved[real] = fn
				return { Disconnect = function() end }
			end },
		}
		return setmetatable(fake, {
			__index = function(_, k)
				local v = real[k]
				if type(v) == "function" then
					return function(_, ...)
						return v(real, ...)
					end
				end
				return v
			end,
			__newindex = function(_, k, v)
				real[k] = v
			end,
		})
	end,
}
local CS = loadWith("src/ServerScriptService/CritterServer.lua", critterEnv)
CS.Start(Config, GM, remote, Data, Plots, emptyMap, Pose)
local WS = loadWith("src/ServerScriptService/WeatherServer.lua", table.clone(env))
local weatherCfg = table.clone(Config)
weatherCfg.Weather = table.clone(Config.Weather)
weatherCfg.Weather.Enabled = false -- no natural events in this test: only summons
WS.Start(weatherCfg, GM, remote)
CS.SetWeather(WS.EventAt)
MS.SetServices({ Critters = CS, Weather = WS })

local nextUserId = 100
local playersFolder = Instance.new("Folder")
local function newPlayer(name: string)
	local p = Instance.new("Player")
	p.Name = name
	p.DisplayName = name
	p.Parent = playersFolder -- in the game (MonetizationServer skips players who left)
	nextUserId += 1
	p.UserId = nextUserId
	byUserId[nextUserId] = p
	return p, nextUserId
end
local function held(profile)
	local out = {}
	for _, r in profile.Critters do
		if r.st == "Held" then
			table.insert(out, r)
		end
	end
	return out
end
local function rec(profile, id)
	for _, r in profile.Critters do
		if r.i == id then
			return r
		end
	end
	return nil
end
local function landSeed(p, extra, boost)
	p.Character = Instance.new("Model") -- no root: the carried model needs Studio
	CS.Release(p, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = {}, extra = extra }, 1, boost)
end

----------------------------------------------------------------------
print("Inventory: equip, unequip, throw while holding:")
local a = newPlayer("A")
local pa = newProfile()
join(a, pa)
landSeed(a)
advance(T.walkEnd + 0.1)
check(#held(pa) == 1 and pa.Critters[1].st == "Held", "first plant is in the hands")
check(not (fs.readFile("src/ServerScriptService/LaunchServer.lua"):find("Critters.HasHeld(player)", 1, true)), "LaunchServer lets you aim while holding")
check(not (fs.readFile("src/StarterPlayerScripts/LaunchClient.client.lua"):find("Place your critter in your pen first!", 1, true)), "the phone no longer stops you aiming while holding")
-- throw again while holding: the old one goes to My Plants, the new one comes to the hands
landSeed(a)
local c = lastOf("Caught")
check(c.where == "Held" and c.swapped == 1 and c.source == "Throw", "new plant: Held, old one swapped out")
check(rec(pa, 1).st == "Stored" and rec(pa, 2).st == "Held" and #held(pa) == 1, "save: one Held (the new one), old in My Plants")
act(a, "Equip", 1)
check(rec(pa, 1).st == "Stored", "Equip during the reveal is refused (still growing)")
advance(T.walkEnd + 0.1)
act(a, "Equip", 1)
check(rec(pa, 1).st == "Held" and rec(pa, 2).st == "Stored" and #held(pa) == 1, "Equip swaps: plant 1 in hands, plant 2 to My Plants")
act(a, "Unequip")
check(#held(pa) == 0 and rec(pa, 1).st == "Stored" and a:GetAttribute("Carrying") == "", "Unequip empties the hands")
act(a, "Unequip")
check(#held(pa) == 0, "Unequip with empty hands does nothing")
act(a, "Equip", 999)
check(#held(pa) == 0, "Equip of a plant you don't own does nothing")
act(a, "Equip", "1")
check(#held(pa) == 0, "Equip with a bad id does nothing")
-- equip from the garden
pa.Critters[1].st = "Pen"
pa.Critters[1].sl = 1
act(a, "Equip", 1)
check(rec(pa, 1).st == "Held" and rec(pa, 1).sl == nil, "Equip from the garden frees its box")
local cfgInv = Config.Inventory
Config.Inventory = { NewPlantToHand = false, EquipBestFillsHand = true }
landSeed(a)
c = lastOf("Caught")
check(c.where == "Stored" and rec(pa, 1).st == "Held", "NewPlantToHand = false: keep holding, new one to My Plants")
Config.Inventory = cfgInv

----------------------------------------------------------------------
print("Equip Best with a full garden puts the best leftover in your hands:")
local b = newPlayer("B")
local pb = newProfile()
for i = 1, 8 do
	table.insert(pb.Critters, { i = i, s = Config.Critters[1].Id, st = "Stored" })
end
pb.Critters[8].s = Config.Critters[#Config.Critters].Id -- the very best: goes into the garden
pb.Critters[7].s = Config.Critters[2].Id -- second tier: best leftover
pb.NextId = 9
join(b, pb)
b.Character = Instance.new("Model")
act(b, "EquipBest")
local inPen = 0
for _, r in pb.Critters do
	if r.st == "Pen" then
		inPen += 1
	end
end
local h = held(pb)
check(inPen == 6 and rec(pb, 8).st == "Pen", "6 best in the garden")
check(#h == 1, "one plant in the hands")
local bestLeft = 0
for _, r in pb.Critters do
	if r.st ~= "Pen" then
		bestLeft = math.max(bestLeft, GM.income(Config, r.s, r.m, r.w))
	end
end
check(#h == 1 and GM.income(Config, h[1].s, h[1].m, h[1].w) == bestLeft, "it's the best plant that didn't fit")
act(b, "EquipBest")
check(#held(pb) == 1 and inPen == 6, "pressing it again keeps one in the hands")

----------------------------------------------------------------------
print("Gamepasses (Studio test purchases):")
local d, dId = newPlayer("D")
local pd = newProfile()
table.insert(pd.Critters, { i = 1, s = Config.Critters[1].Id, st = "Pen", sl = 1 })
pd.NextId = 2
join(d, pd, 3600)
local off1 = lastOf("Offline")
local perSec = GM.income(Config, Config.Critters[1].Id, nil)
check(off1 and off1.amount == math.floor(perSec * 3600), "offline income without 2x Money")
check(d:GetAttribute("Pass_DoubleMoney") == false and d:GetAttribute("LuckyThrows") == 0, "attributes start off")
act(d, "Buy", { kind = "Pass", key = "DoubleMoney" })
check(d:GetAttribute("Pass_DoubleMoney") == true and lastOf("Purchased").key == "DoubleMoney", "Studio: 2x Money given for free")
check(pd.OwnedPasses == nil or pd.OwnedPasses.DoubleMoney == nil, "Studio test passes are not saved")
act(d, "Buy", { kind = "Pass", key = "DoubleMoney" })
check(string.find(lastOf("Notice") or "", "already own") ~= nil, "buying it twice says you own it")
-- rejoin with the pass remembered: offline income doubles
local d2 = newPlayer("D2")
local pd2 = newProfile()
pd2.OwnedPasses = { DoubleMoney = true, ExtraSlots = true }
pd2.PenSlots = Config.Pen.MaxSlots
table.insert(pd2.Critters, { i = 1, s = Config.Critters[1].Id, st = "Pen", sl = Config.Pen.MaxSlots + 3 })
pd2.NextId = 2
join(d2, pd2, 3600)
local off2 = lastOf("Offline")
check(off2 and off2.amount == math.floor(perSec * 3600 * MZ.DoubleMoney), "remembered 2x Money doubles offline income from the first second")
check(rec(pd2, 1).st == "Pen" and rec(pd2, 1).sl == Config.Pen.MaxSlots + 3, "remembered Extra Garden Slots keeps a plant in a pass box on join")
check(d2:GetAttribute("PenSlots") == Config.Pen.MaxSlots + 6 and d2:GetAttribute("PenBought") == Config.Pen.MaxSlots and d2:GetAttribute("PenBonus") == 6, "PenSlots = MaxSlots bought + 6 pass")
-- the pass turns out not to be owned (refund): box 33's plant goes to My Plants, nothing lost
isStudio = false
local slotsPass = GM.pass(Config, "ExtraSlots")
slotsPass.Id = 555
ownsPass[555] = false
local d3 = newPlayer("D3")
local pd3 = newProfile()
pd3.OwnedPasses = { ExtraSlots = true }
pd3.PenSlots = Config.Pen.MaxSlots
table.insert(pd3.Critters, { i = 1, s = Config.Critters[1].Id, st = "Pen", sl = Config.Pen.MaxSlots + 4 })
pd3.NextId = 2
join(d3, pd3)
check(d3:GetAttribute("Pass_ExtraSlots") == false and rec(pd3, 1).st == "Stored" and pd3.OwnedPasses.ExtraSlots == nil, "pass not owned after the check: its box's plant goes to My Plants")
-- buying for real prompts Roblox, and the finished signal gives it
act(d3, "Buy", { kind = "Pass", key = "ExtraSlots" })
check(#prompts == 1 and prompts[1].kind == "Pass" and prompts[1].id == 555, "real game: Buy prompts the gamepass purchase")
Marketplace.PromptGamePassPurchaseFinished:Fire(d3, 555, true)
check(d3:GetAttribute("Pass_ExtraSlots") == true and pd3.OwnedPasses.ExtraSlots == true and d3:GetAttribute("PenSlots") == Config.Pen.MaxSlots + 6, "bought: owned, saved, MaxSlots + 6 boxes")
act(d3, "Buy", { kind = "Pass", key = "DoubleTraining" })
check(string.find(lastOf("Notice") or "", "isn't set up") ~= nil and #prompts == 1, "Id 0 in the real game: says not set up, no prompt")
slotsPass.Id = 0
isStudio = true
check(fs.readFile("src/ServerScriptService/TrainingServer.lua"):find('GetAttribute("Pass_DoubleTraining")', 1, true) ~= nil, "TrainingServer doubles XP with 2x Training")

----------------------------------------------------------------------
print("+1 Seed per Throw:")
local e = newPlayer("E")
local pe = newProfile()
join(e, pe)
act(e, "Buy", { kind = "Pass", key = "ExtraThrow" })
check(MS.ExtraSeeds(e) == 1, "ExtraSeeds = 1 with the pass")
local before = #messages("Caught")
landSeed(e, MS.ExtraSeeds(e))
local caught = messages("Caught")
check(#caught == before + 2 and caught[before + 1].source == "Throw" and caught[before + 2].source == "Extra", "two plants: the throw's and the extra")
check(#pe.Critters == 2 and pe.Critters[1].st == "Held" and pe.Critters[2].st == "Stored", "extra plant goes straight to My Plants")
check(pe.Grown == 2 and MS.ExtraSeeds(a) == 0, "both count as grown; no pass = no extra")

----------------------------------------------------------------------
print("100x Luck Throw:")
local f, fId = newPlayer("F")
local pf = newProfile()
join(f, pf)
local boost0, used0 = MS.ThrowBoost(f)
check(boost0 == 1 and used0 == false, "no purchase: no boost")
act(f, "Buy", { kind = "Product", key = "LuckyThrow" })
check(pf.LuckyThrows == 1 and f:GetAttribute("LuckyThrows") == 1, "Studio: one 100x Luck Throw given")
local boost1, used1 = MS.ThrowBoost(f)
check(boost1 == 100 and used1 == true and pf.LuckyThrows == 0 and f:GetAttribute("LuckyThrows") == 0, "the next throw uses it: 100x, then it's gone")
local boost2 = MS.ThrowBoost(f)
check(boost2 == 1, "the throw after is normal again")
landSeed(f, 0, 100)
check(lastOf("Caught").boost == 100, "Caught reports the 100x boost")
local lsrc = fs.readFile("src/ServerScriptService/LaunchServer.lua")
local fireAt = lsrc:find("local function onFire", 1, true) or 0
local boostAt = lsrc:find("monetization.ThrowBoost(player)", 1, true) or 0
local distAt = lsrc:find("local distance = math.clamp", 1, true) or math.huge
check(boostAt > fireAt and boostAt > distAt, "LaunchServer takes the boost at the tap, after distance is decided")
check(not lsrc:find("boost * maxRange", 1, true) and not lsrc:find("distance * boost", 1, true), "boost never touches distance (Longest Throw stays fair)")

----------------------------------------------------------------------
print("Luck popups (2026-11-18): 500x Luck Throw and 3 Lucky Throws:")
local mega, bundle = GM.product(Config, "MegaLuckThrow"), GM.product(Config, "LuckyThrowBundle")
check(mega ~= nil and mega.Robux == 28 and MZ.MegaLuck == 500 and MZ.MegaLuckThrowsPerPurchase == 1, "500x Luck Throw: 28 Robux, 500x, one throw")
check(bundle ~= nil and bundle.Robux == 38 and MZ.LuckyBundleThrows == 3 and MZ.LuckyThrowLuck == 100, "3 Lucky Throws: 38 Robux, three 100x throws")
check(Config.LuckOffers.ThrowOffer == "MegaLuckThrow" and Config.LuckOffers.LeaveOffer == "LuckyThrowBundle", "the throw popup offers 500x, the leave popup 3 x 100x")
check(lucky.Robux == 8, "the 8 Robux 100x Luck Throw stays in the Store")
local k = newPlayer("K")
local pk = newProfile()
join(k, pk)
check(k:GetAttribute("MegaLuckThrows") == 0 and pk.MegaLuckThrows == 0, "a new player has no 500x throws")
act(k, "Buy", { kind = "Product", key = "LuckyThrowBundle" })
check(pk.LuckyThrows == 3 and k:GetAttribute("LuckyThrows") == 3, "3 Lucky Throws gives three 100x throws")
act(k, "Buy", { kind = "Product", key = "MegaLuckThrow" })
check(pk.MegaLuckThrows == 1 and k:GetAttribute("MegaLuckThrows") == 1, "500x Luck Throw gives one 500x throw")
local kb, ku, kl = MS.ThrowBoost(k)
check(kb == 500 and ku == true and kl == 500 and pk.MegaLuckThrows == 0 and pk.LuckyThrows == 3, "the 500x throw is used first")
local hundreds = 0
for _ = 1, 3 do
	local b, u, l = MS.ThrowBoost(k)
	if b == 100 and u == true and l == 100 then
		hundreds += 1
	end
end
check(hundreds == 3 and pk.LuckyThrows == 0 and k:GetAttribute("LuckyThrows") == 0, "then three 100x throws")
local nb, nu, nl = MS.ThrowBoost(k)
check(nb == 1 and nu == false and nl == 0, "then normal throws again")
check(lsrc:find("luckyLuck = luckyLuck", 1, true) ~= nil, "the Shot message tells the phone which LUCK was used")

----------------------------------------------------------------------
print("Dev product receipts (each purchase given exactly once):")
isStudio = false
lucky.Id = 7001
local info = { PlayerId = fId, ProductId = 7001, PurchaseId = "abc-1" }
local r1 = Marketplace.ProcessReceipt(info)
check(r1 == roblox.Enum.ProductPurchaseDecision.PurchaseGranted and pf.LuckyThrows == 1, "receipt gives one 100x Luck Throw")
local r2 = Marketplace.ProcessReceipt(info)
check(r2 == roblox.Enum.ProductPurchaseDecision.PurchaseGranted and pf.LuckyThrows == 1, "the same receipt again is not given twice")
saveOk = false
local r3 = Marketplace.ProcessReceipt({ PlayerId = fId, ProductId = 7001, PurchaseId = "abc-2" })
check(r3 == roblox.Enum.ProductPurchaseDecision.NotProcessedYet and pf.LuckyThrows == 2, "save failed: Roblox is told to retry")
saveOk = true
local r4 = Marketplace.ProcessReceipt({ PlayerId = fId, ProductId = 7001, PurchaseId = "abc-2" })
check(r4 == roblox.Enum.ProductPurchaseDecision.PurchaseGranted and pf.LuckyThrows == 2, "the retry is not given again")
check(Marketplace.ProcessReceipt({ PlayerId = 99999, ProductId = 7001, PurchaseId = "x" }) == roblox.Enum.ProductPurchaseDecision.NotProcessedYet, "player not here: retry later")
check(Marketplace.ProcessReceipt({ PlayerId = fId, ProductId = 123, PurchaseId = "y" }) == roblox.Enum.ProductPurchaseDecision.NotProcessedYet, "unknown product: not granted")
for i = 1, 60 do
	Marketplace.ProcessReceipt({ PlayerId = fId, ProductId = 7001, PurchaseId = "bulk-" .. i })
end
check(#pf.Receipts == MZ.ReceiptMemory and pf.LuckyThrows == 62, "receipt memory stays bounded")
act(f, "Buy", { kind = "Product", key = "LuckyThrow" })
check(prompts[#prompts].kind == "Product" and prompts[#prompts].id == 7001, "real game: Buy prompts the product purchase")
lucky.Id = 0
isStudio = true

----------------------------------------------------------------------
print("Server Luck Boost:")
check(MS.ServerLuck() == 1 and wsAttrs.ServerLuck == 1, "off at the start")
act(f, "Buy", { kind = "Product", key = "ServerLuck" })
check(MS.ServerLuck() == MZ.ServerLuck and wsAttrs.ServerLuckBy == f.DisplayName, "on for everyone, buyer's name shown")
check(math.abs(wsAttrs.ServerLuckEnds - (clock + MZ.ServerLuckMinutes * 60)) < 1e-6, "lasts 15 minutes")
local sb = lastOf("ServerBoost")
check(sb and sb.kind == "ServerLuck" and sb.multiplier == MZ.ServerLuck, "everyone is told")
local g = newPlayer("G")
join(g, newProfile())
check(MS.ThrowBoost(g) == MZ.ServerLuck, "another player's throw gets the server boost")
act(g, "Buy", { kind = "Product", key = "LuckyThrow" })
check(MS.ThrowBoost(g) == MZ.ServerLuck * 100, "server boost x 100x Luck Throw multiply")
advance(5 * 60)
act(g, "Buy", { kind = "Product", key = "ServerLuck" })
check(math.abs(wsAttrs.ServerLuckEnds - (clock + 25 * 60)) < 1e-6 and MS.ServerLuck() == MZ.ServerLuck, "buying again adds 15 minutes, the boost doesn't stack")
advance(25 * 60 + 1)
check(MS.ServerLuck() == 1 and wsAttrs.ServerLuck == 1 and wsAttrs.ServerLuckBy == "", "ends on time")

----------------------------------------------------------------------
print("Summon Rain:")
act(g, "Buy", { kind = "Product", key = "WeatherSummon" })
check(wsAttrs.Weather == "Rain" and wsAttrs.WeatherBy == g.DisplayName, "Rain starts now, with the buyer's name")
check(lastOf("WeatherStart").by == g.DisplayName and lastOf("ServerBoost").kind == "Weather", "banner and server message")
act(f, "Buy", { kind = "Product", key = "WeatherSummon" })
check(lastOf("ServerBoost").queued == true and wsAttrs.WeatherQueued == 1, "a second summon during Rain waits its turn (never lost)")
advance(weatherCfg.Weather.Seconds + 1)
check(wsAttrs.Weather == "Rain" and wsAttrs.WeatherBy == f.DisplayName and wsAttrs.WeatherQueued == 0, "it starts right after the first one ends")
advance(weatherCfg.Weather.Seconds + 1)
check(wsAttrs.Weather == "" and wsAttrs.WeatherBy == "", "then the sky clears")

----------------------------------------------------------------------
print("Seed Pack:")
local k = newPlayer("K")
local pk = newProfile()
pk.BandsCleared = { ["1"] = true, ["3"] = true }
join(k, pk)
before = #messages("Caught")
act(k, "Buy", { kind = "Product", key = "SeedPack" })
caught = messages("Caught")
check(#caught == before + MZ.PackPlants and #pk.Critters == MZ.PackPlants, "3 plants")
local allPack, allZone, allStored = true, true, true
for i = before + 1, #caught do
	allPack = allPack and caught[i].source == "Pack"
	allZone = allZone and caught[i].band == 3 and GM.critter(Config, caught[i].species).Band == 3
	allStored = allStored and caught[i].where == "Stored"
end
check(allPack and allZone and allStored, "from the furthest zone (3), straight into My Plants")
check(#held(pk) == 0, "hands stay as they were")

----------------------------------------------------------------------
print("Hotbar (S9 fix): plants are Tools in the Backpack / character:")
local function toolsIn(where)
	local out = {}
	for _, t in where:GetChildren() do
		if t:IsA("Tool") and t:GetAttribute("PlantTool") == true then
			table.insert(out, t)
		end
	end
	return out
end
local function toolFor(p, id)
	for _, where in { p:FindFirstChildOfClass("Backpack"), p.Character } do
		for _, t in toolsIn(where) do
			if t:GetAttribute("PlantId") == id then
				return t
			end
		end
	end
	return nil
end
-- the phone taps a hotbar item: the Tool moves, then the server hears about it
local function tapTool(t, to)
	t.Parent = to
	toolMoved[t]()
end
local h = newPlayer("H")
local bag = Instance.new("Backpack")
bag.Parent = h
local body = Instance.new("Model")
body.Parent = playersFolder -- stands in for Workspace (a live body has a Parent)
h.Character = body
local ph = newProfile()
ph.Critters = { { i = 1, s = pa.Critters[1].s, st = "Pen", sl = 1 }, { i = 2, s = pa.Critters[1].s, st = "Stored" } }
ph.NextId = 3
join(h, ph)
check(#toolsIn(bag) == 1 and toolFor(h, 2) ~= nil and toolFor(h, 1) == nil, "join: My Plants plant is in the hotbar, garden plant is not")
local t2 = toolFor(h, 2)
check(t2.RequiresHandle == false and t2.CanBeDropped == false and t2:GetAttribute("Species") == ph.Critters[2].s and t2.Name ~= "", "Tool: no handle, can't drop, named, carries the plant id and species")
-- +1 Seed: the throw's plant (in hands after the reveal) and the extra one (hotbar now)
h:SetAttribute("Pass_ExtraThrow", true)
CS.Release(h, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = {}, extra = MS.ExtraSeeds(h) }, 1)
check(#ph.Critters == 4 and rec(ph, 3).st == "Held" and rec(ph, 4).st == "Stored", "+1 Seed throw: two new plants saved (one Held, one Stored)")
check(toolFor(h, 4) ~= nil and toolFor(h, 4).Parent == bag, "the extra plant shows up in the hotbar straight away")
check(toolFor(h, 3) == nil, "the throw's plant has no hotbar item while it's still growing")
advance(T.walkEnd + 0.1)
check(toolFor(h, 3) ~= nil and toolFor(h, 3).Parent == body, "after the reveal the throw's plant is equipped (its Tool is in the character)")
check(#toolsIn(body) == 1, "only one plant Tool is ever in the character")
-- tap another plant in the hotbar = Equip it
tapTool(toolFor(h, 2), body)
check(rec(ph, 2).st == "Held" and rec(ph, 3).st == "Stored" and #held(ph) == 1, "hotbar equip: tapped plant Held, the old one back in My Plants")
check(toolFor(h, 2).Parent == body and toolFor(h, 3).Parent == bag and #toolsIn(body) == 1, "Tools follow: new one in the character, old one in the Backpack")
check(h:GetAttribute("Carrying") == ph.Critters[2].s, "Carrying matches the hotbar plant")
-- Roblox moves the old Tool out before the new one comes in; the server only
-- hears afterwards (deferred events): both handlers run with both moves done
local t4 = toolFor(h, 4)
toolFor(h, 2).Parent = bag
t4.Parent = body
toolMoved[toolFor(h, 2)]()
toolMoved[t4]()
check(rec(ph, 4).st == "Held" and rec(ph, 2).st == "Stored" and #held(ph) == 1, "switching hotbar items in one go equips the new one")
-- tap the equipped item again = put it away
tapTool(toolFor(h, 4), bag)
check(#held(ph) == 0 and rec(ph, 4).st == "Stored" and h:GetAttribute("Carrying") == "", "hotbar unequip: hands empty, plant in My Plants")
check(#toolsIn(body) == 0 and #toolsIn(bag) == 3, "all three My Plants plants are in the Backpack")
-- My Plants Equip button moves the Tool too
act(h, "Equip", 3)
check(rec(ph, 3).st == "Held" and toolFor(h, 3).Parent == body, "My Plants Equip puts the plant's Tool in the character")
act(h, "Unequip")
check(toolFor(h, 3).Parent == bag and #held(ph) == 0, "My Plants Unequip puts it back in the Backpack")
-- garden / sell remove the hotbar item; pick up adds it
act(h, "Place", 3)
check(rec(ph, 3).st == "Pen" and toolFor(h, 3) == nil, "planting from My Plants removes its hotbar item")
act(h, "PickUp", 1)
check(toolFor(h, 1) ~= nil and toolFor(h, 1).Parent == bag, "picking up a garden plant adds a hotbar item")
act(h, "Sell", 4)
check(toolFor(h, 4) == nil and rec(ph, 4) == nil, "selling removes its hotbar item")
-- equipping a garden plant from My Plants
act(h, "Equip", 3)
check(rec(ph, 3).st == "Held" and toolFor(h, 3).Parent == body, "Equip from the garden: Tool appears in the character")
-- during a reveal, a hotbar equip is refused and put back
CS.Release(h, { band = 1, spot = Vector3.new(0, 0, 100), stopAt = clock, shot = {}, extra = 0 }, 1)
local growing = ph.Critters[#ph.Critters]
check(growing.st == "Held" and toolFor(h, growing.i) == nil and toolFor(h, 3).Parent == bag, "new throw: old plant's Tool back to the Backpack, growing plant has none")
tapTool(toolFor(h, 1), body)
check(rec(ph, 1).st == "Stored" and toolFor(h, 1).Parent == bag and #toolsIn(body) == 0, "hotbar equip during the reveal is refused and the Tool goes back")
advance(T.walkEnd + 0.1)
check(toolFor(h, growing.i).Parent == body, "reveal over: the new plant's Tool is in the character")
-- a Tool that went missing (respawn = new Backpack) is made again
local newBag = Instance.new("Backpack")
bag:Destroy()
newBag.Parent = h
body = Instance.new("Model")
body.Parent = playersFolder
h.Character = body
CS.Respawned(h)
local stored = 0
for _, r in ph.Critters do
	if r.st == "Stored" then
		stored += 1
	end
end
check(#toolsIn(newBag) == stored and toolFor(h, growing.i).Parent == body, "respawn: every hotbar item is back, the held one equipped")
local saveOk2 = true
for _, r in ph.Critters do
	if r.st ~= "Pen" and toolFor(h, r.i) == nil then
		saveOk2 = false
	end
end
check(saveOk2 and #held(ph) == 1, "save and hotbar agree: one Held, every non-garden plant has a Tool")
-- switched off in Config: no Tools, My Plants still works
Config.Inventory.HotbarTools = false
local n = newPlayer("N")
local nb = Instance.new("Backpack")
nb.Parent = n
local pn = newProfile()
pn.Critters = { { i = 1, s = pa.Critters[1].s, st = "Stored" } }
pn.NextId = 2
join(n, pn)
check(#toolsIn(nb) == 0, "HotbarTools = false: no hotbar items")
Config.Inventory.HotbarTools = true
-- LaunchServer: the extra count goes from the gamepass to the landing
local launchSrc = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(launchSrc:find("extra = monetization.ExtraSeeds(player),", 1, true) ~= nil and launchSrc:find("extra = shot.extra, -- S9: +1 Seed gamepass", 1, true) ~= nil, "LaunchServer reads +1 Seed at the throw and passes it to the landing")

----------------------------------------------------------------------
print("Bad requests:")
act(k, "Buy", "nope")
act(k, "Buy", { kind = "Pass", key = "AutoThrow" })
act(k, "Buy", { kind = "Product", key = "Rebirth" })
check(true, "bad Buy requests are ignored without errors")

print("Configured purchase IDs: real prompt and receipt routes:")
local expectedIds = {
	DoubleMoney = 2092671182, DoubleTraining = 2092971101,
	ExtraSlots = 2094417152, ExtraThrow = 2092419085,
	LuckyThrowBundle = 3733065037, MegaLuckThrow = 3733064886,
	SeedPack = 3733064679, WeatherSummon = 3733064575,
	ServerLuck = 3733064470, LuckyThrow = 3733064351,
}
check(configuredFakePurchases == false, "normal Studio play uses Roblox prompts, not free simulated purchases")
Config.Testing.StudioFakePurchases = false
isStudio = true -- exercise real prompt routing even inside Studio
for _, entries in { MZ.Passes, MZ.Products } do
	for _, entry in entries do entry.Id = configuredIds[entry.Key] end
end
for _, kind in { "Pass", "Product" } do
	local seen = {}
	for _, entry in (if kind == "Pass" then MZ.Passes else MZ.Products) do
		check(entry.Id == expectedIds[entry.Key] and not seen[entry.Id], entry.Key .. " has the correct distinct ID")
		seen[entry.Id] = true
		local buyer, buyerId = newPlayer("RealId" .. entry.Key)
		local profile = newProfile()
		join(buyer, profile)
		local promptCount = #prompts
		act(buyer, "Buy", { kind = kind, key = entry.Key })
		check(#prompts == promptCount + 1 and prompts[#prompts].kind == kind and prompts[#prompts].id == entry.Id, entry.Key .. " prompts its configured Roblox purchase")
		if kind == "Pass" then
			Marketplace.PromptGamePassPurchaseFinished:Fire(buyer, entry.Id, false)
			check(not MS.Owns(buyer, entry.Key), entry.Key .. " cancellation grants nothing")
			Marketplace.PromptGamePassPurchaseFinished:Fire(buyer, entry.Id, true)
			check(MS.Owns(buyer, entry.Key) and profile.OwnedPasses[entry.Key], entry.Key .. " completed purchase grants and saves ownership")
		else
			check(profile.Receipts == nil or #profile.Receipts == 0, entry.Key .. " prompt alone acknowledges no receipt")
			local receipt = { PlayerId = buyerId, ProductId = entry.Id, PurchaseId = "configured-" .. entry.Key }
			check(Marketplace.ProcessReceipt(receipt) == roblox.Enum.ProductPurchaseDecision.PurchaseGranted, entry.Key .. " configured receipt reaches its existing reward handler")
			local luckyCount, megaCount, plants = profile.LuckyThrows, profile.MegaLuckThrows, #profile.Critters
			local luckEnds, weatherBy = wsAttrs.ServerLuckEnds, wsAttrs.WeatherBy
			check(Marketplace.ProcessReceipt(receipt) == roblox.Enum.ProductPurchaseDecision.PurchaseGranted and #profile.Receipts == 1 and profile.LuckyThrows == luckyCount and profile.MegaLuckThrows == megaCount and #profile.Critters == plants and wsAttrs.ServerLuckEnds == luckEnds and wsAttrs.WeatherBy == weatherBy, entry.Key .. " repeated receipt does not give the reward twice")
		end
	end
end

-- playtest 2026-11-18: SELL ALL (the Sell stall's menu) sells every plant NOT in the garden
do
	local s = newPlayer("S")
	local sbag = Instance.new("Backpack")
	sbag.Parent = s
	local sbody = Instance.new("Model")
	sbody.Parent = playersFolder
	s.Character = sbody
	local ps = newProfile()
	local sp = pa.Critters[1].s
	ps.Critters = { { i = 1, s = sp, st = "Pen", sl = 1 }, { i = 2, s = sp, st = "Stored" }, { i = 3, s = sp, st = "Stored", m = "Golden" }, { i = 4, s = sp, st = "Held" } }
	ps.NextId = 5
	join(s, ps)
	local moneyBefore = money[s] or 0
	local expected = 0
	for _, r in ps.Critters do
		if r.st ~= "Pen" then
			expected += GM.sellPrice(Config, r.s, r.m, r.w)
		end
	end
	act(s, "SellAll")
	check(#ps.Critters == 1 and ps.Critters[1].i == 1 and ps.Critters[1].st == "Pen", "SELL ALL: the 3 plants in hands / picked up are sold, the garden plant stays")
	check(math.abs((money[s] or 0) - moneyBefore - expected) < 1e-6, "SELL ALL: paid exactly their sell prices (" .. expected .. ")")
	local sold = lastOf("Sold")
	check(sold and sold.count == 3 and math.abs(sold.amount - expected) < 1e-6, "SELL ALL: one Sold message with the count and total")
	check(#toolsIn(sbody) == 0 and #toolsIn(sbag) == 0, "SELL ALL: no hotbar items left")
	act(s, "SellAll")
	check(lastOf("Sold") == sold and #ps.Critters == 1, "SELL ALL with nothing to sell does nothing")
end

if failures > 0 then
	error(failures .. " S9 check(s) failed")
end
print("All S9 checks passed.")
