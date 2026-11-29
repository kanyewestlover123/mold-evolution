-- S23 checks outside Studio (Lune): menus and HUD (matrix rows 9-12, 17) and the
-- walk speed Selim asked for when passing S22.
-- Usage (from "Projects/Siege Engine"): lune run tools/s23_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local rb = require("./model_runtime")

local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame, Instance = rb.Instance, Enum = rb.Enum }, { __index = _G })
local function load(path: string, e: any?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = e or env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local View = load("src/ReplicatedStorage/SeedShopPresentation.lua")
local Looks = load("src/ReplicatedStorage/SeedLooks.lua")
local SeedModels = load("src/ReplicatedStorage/SeedModels.lua", setmetatable({ Instance = rb.Instance, Vector3 = rb.Vector3, CFrame = rb.CFrame, Color3 = rb.Color3, Enum = rb.Enum }, { __index = _G }))
SeedModels.Looks = Looks

local failures = 0
local function check(ok: any, text: string)
	if ok then
		print("  ok   " .. text)
	else
		failures += 1
		print("  FAIL " .. text)
	end
end

----------------------------------------------------------------------
print("Walk speed (Selim: walking to a far garden is annoying):")
check(Config.Player and Config.Player.WalkSpeed > 16 and Config.Player.WalkSpeed <= 28, "walk speed raised a bit above Roblox's 16 (" .. tostring(Config.Player and Config.Player.WalkSpeed) .. ")")
local main = fs.readFile("src/ServerScriptService/Main.server.lua")
check(string.find(main, "CharacterWalkSpeed = speed", 1, true) and string.find(main, "hum.WalkSpeed = speed", 1, true), "the server applies it to every character")

----------------------------------------------------------------------
print("Seed Shop (row 10): 15 seeds, each its own model, idle and trail:")
local lookSeen = {}
for i, def in Config.Seeds do
	check(not lookSeen[def.Look], def.Name .. " has its own look (" .. def.Look .. ")")
	lookSeen[def.Look] = true
	local m = SeedModels.build(Config, i)
	local parts = #m:GetChildren()
	check(m.PrimaryPart and m.PrimaryPart.Name == "Core" and parts >= 6 and parts <= 30, def.Name .. ": " .. parts .. " pieces, with a Core")
	check(Config.SeedShopArt.Idle[i] ~= nil and def.Trail ~= nil, def.Name .. " has an idle style and a trail colour")
end
check(#Config.Seeds == 15, "15 seeds")
for _, style in { "Float", "Hop", "Spin", "Wobble", "Flip" } do
	local ok = true
	for t = 0, 10, 0.05 do
		local lift, yaw, roll, flip = View.idle(style, t, 1)
		if not (math.abs(lift) <= 0.35 and yaw == yaw and roll == roll and flip >= 0 and flip <= math.pi * 2 + 1e-6) then ok = false end
	end
	check(ok, style .. " idle stays small and finite")
end
local trailOk = true
for k = 1, 7 do
	for t = 0, 5, 0.1 do
		local u, fade = View.trailDot(k, 7, t, Config.SeedShopArt.TrailSpeed)
		if u < 0 or u >= 1 or fade < 0 or fade > 1 then trailOk = false end
	end
end
check(trailOk, "trail dots stay on the trail and fade out")

print("Odds browser: the real roll maths, all 20 zones, no rarity words:")
for _, band in { 1, 7, 20 } do
	for _, seed in { 1, 8, 15 } do
		local rows = View.oddsRows(Config, GM, LM, seed, band, {})
		local real = GM.seedOdds(Config, seed, band, LM.zoneLuck(Config, Config.Bands[band].Start), false)
		local same = #rows == #real.plants
		for k, r in rows do
			if r.oneIn ~= real.plants[k].oneIn or r.name ~= Config.SeedShopArt.OddsUnknownName then same = false end
		end
		if #rows > 0 and rows[#rows].bestOneIn > rows[#rows].oneIn then same = false end -- a Perfect at the zone's end helps the rarest plant
		check(same, string.format("seed %d in zone %d: %d plants, same 1 in X as the server, ??? until found", seed, band, #rows))
	end
end
local first = GM.seedOdds(Config, 1, 1, 1, false).plants[1]
local named = View.oddsRows(Config, GM, LM, 1, 1, { [first.id] = true })
check(named[1].name == first.name and named[1].known, "a found plant shows its name")
local shop = fs.readFile("src/StarterPlayerScripts/ShopUi.client.lua")
check(not string.find(shop, "rarityName", 1, true), "the shop never prints a rarity name")

----------------------------------------------------------------------
print("Quests (row 17): the chain reaches zone 20:")
local Q = Config.Quests
local maxDiscover, maxSeed, maxTrainer = 0, 0, 0
local kinds = {}
for step = 1, #Q.List do
	local q = GM.questAt(Config, step)
	kinds[q.Kind] = true
	if q.Kind == "Discover" then maxDiscover = math.max(maxDiscover, q.Goal) end
	if q.Kind == "Seed" then maxSeed = math.max(maxSeed, q.Goal) end
	if q.Kind == "Trainer" then maxTrainer = math.max(maxTrainer, q.Goal) end
	if step > Q.OldLength then
		local text = GM.questText(Config, q)
		check(not string.find(text, "[{}]") and q.RewardSeconds and q.RewardSeconds > 0, "quest " .. step .. ": " .. text)
	end
end
check(maxDiscover == #Config.Bands, "discover quests go to zone " .. maxDiscover)
check(maxSeed == #Config.Seeds and maxTrainer == #Config.CrankStations, "seed and trainer quests go to the last ones")
check(kinds.Discover and kinds.CompleteZone and kinds.Zones and kinds.Perfect, "quests for discovering zones, completing zones and Perfect streaks")
local cz = nil
for step = 1, #Q.List do
	local q = GM.questAt(Config, step)
	if q.Kind == "CompleteZone" then cz = q break end
end
check(cz and cz.Goal == GM.zonePlantCount(Config, cz.Band) and string.find(GM.questText(Config, cz), Config.Bands[cz.Band].Name, 1, true), "a complete-zone quest names its zone and needs all its plants")
-- values
local profile = { DiscoveredZones = { ["1"] = true, ["2"] = true, ["9"] = true }, Discovered = {}, PerfectStreak = 4 }
check(GM.questValue(Config, { Kind = "Discover", Goal = 9 }, profile, 0) == 9, "Discover counts your furthest discovered zone")
check(GM.questValue(Config, { Kind = "Perfect", Goal = 5 }, profile, 0) == 4, "Perfect reads the streak")
for _, c in Config.Critters do
	if c.Band == 3 then profile.Discovered[c.Id] = true end
end
check(GM.questValue(Config, { Kind = "Zones", Goal = 1 }, profile, 0) == 1, "Zones counts completed zones")
check(GM.questValue(Config, { Kind = "CompleteZone", Band = 3, Goal = 7 }, profile, 0) == GM.zonePlantCount(Config, 3), "CompleteZone counts that zone's found plants")
check(GM.questReward(Config, { RewardSeconds = 100 }, 5e20) == 5e22, "late quests pay seconds of income")
check(GM.questReward(Config, { RewardSeconds = 100 }, 0) == Q.MinReward, "...at least MinReward")
local rep = GM.questAt(Config, #Q.List + #Q.Repeat * 40)
check(rep.Kind ~= "Perfect" or rep.Goal <= 6, "repeat Perfect streaks stop growing at 6")

print("Quests through the real QuestServer:")
local sent = {}
local remote = {}
function remote:FireClient(p, kind, data) table.insert(sent, { kind = kind, data = data }) end
local players = {}
local qenv = setmetatable({ game = { GetService = function() return { GetPlayers = function() return players end } end },
	task = { spawn = function() end, wait = function() end, delay = function() end } }, { __index = env })
local Progress = load("src/ServerScriptService/Progress.lua")
local QS = load("src/ServerScriptService/QuestServer.lua", qenv)
local profiles, ready = {}, {}
local attrs = {}
local function newPlayer(name: string): any
	local p = { Name = name, _a = {} }
	function p:SetAttribute(k, v) self._a[k] = v end
	function p:GetAttribute(k) return self._a[k] end
	return p
end
QS.Start(Config, GM, remote, { Get = function(p) return profiles[p] end, AddMoney = function(p, n) profiles[p].Money += n end, OnReady = function(fn) table.insert(ready, fn) end }, Progress)
local function join(p, prof, isNew)
	profiles[p] = prof
	table.insert(players, p)
	for _, fn in ready do fn(p, prof, isNew) end
end
local function base(): any
	return { Money = 0, Shots = 50, BandsCleared = {}, Critters = {}, PenSlots = 8, Discovered = {}, Balls = { ["1"] = true }, Station = 1, CrankLevel = 1, BestThrow = 0, DiscoveredZones = { ["1"] = true } }
end
-- an old save already in the repeats (step 30 of the old list) starts the new part
local old = base()
old.Quest, old.QuestCount = 30, 3
local p1 = newPlayer("Veteran")
join(p1, old, false)
check(old.Quest == Q.OldLength + 1 and old.QuestVersion == Q.Version, "an old save past the old list starts the new quests (step " .. old.Quest .. ")")
check(p1:GetAttribute("QuestKind") == "Perfect", "...the first one is the Perfect streak")
-- a save in the middle of the old list keeps its place
local mid = base()
mid.Quest, mid.QuestCount = 5, 0
local p2 = newPlayer("Middle")
join(p2, mid, false)
check(mid.Quest >= 5 and mid.Quest <= Q.OldLength, "a save in the old list keeps its place")
-- Perfect streak: two Perfects then a miss resets; three in a row finishes it
local before = old.Money
Progress.Note(p1, "Throw", { perfect = true })
Progress.Note(p1, "Throw", { perfect = true })
Progress.Note(p1, "Throw", { perfect = false })
check(old.PerfectStreak == 0 and old.Quest == Q.OldLength + 1, "a throw that isn't Perfect starts the streak again")
for _ = 1, 3 do Progress.Note(p1, "Throw", { perfect = true }) end
check(old.Quest == Q.OldLength + 2 and old.Money > before, "3 Perfects in a row finish the quest and pay")
local launch = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(string.find(launch, "perfect = shot.perfect == true", 1, true) ~= nil, "the throw tells quests if it was Perfect")

----------------------------------------------------------------------
print("Index (row 11) and ZONE COMPLETE:")
local critter = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(string.find(critter, "zoneComplete = zoneComplete", 1, true) ~= nil, "a plant that finishes its zone says so (Caught.zoneComplete)")
local found, total = GM.zoneProgress(Config, 3, profile.Discovered)
check(found == total and total == 8, "zone progress: 8/8 in a completed zone 3 (2026-11-18: zone 3 has 8 plants)")
local progressUi = fs.readFile("src/StarterPlayerScripts/ProgressUi.client.lua")
check(string.find(progressUi, "ZONE COMPLETE!", 1, true) and string.find(progressUi, "slamStamp", 1, true), "a ZONE COMPLETE! toast and the Index stamp")
check(Config.ProgressArt.SpinSpeed > 0, "found plants spin in the Index")

----------------------------------------------------------------------
print("HUD (rows 9 and 12):")
local hud = fs.readFile("src/StarterPlayerScripts/Hud.client.lua")
check(string.find(hud, "ZoneStrip", 1, true) and not string.find(hud, "studs to go", 1, true) and not string.find(hud, "NextZoneBar", 1, true), "zone strip shows only the zone count (Selim: no next-zone distance)")
check(string.find(hud, "MoneyRollRate", 1, true) and string.find(hud, "SpendColor", 1, true), "money always rolls; spending floats a red -$")
check(string.find(hud, "IncomeCountSeconds", 1, true) ~= nil, "income counts up")
local critterUi = fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua")
check(not string.find(critterUi, "CoinRain", 1, true) and string.find(critterUi, "OfflineCountSeconds", 1, true), "Welcome back counts up, no coin rain")
check(string.find(critterUi, "UiKit.panel(holder", 1, true) and string.find(critterUi, "HA.CollectText", 1, true) and string.find(critterUi, "Hype.coinsTo(", 1, true), "Welcome back uses the house panel, a COLLECT button and coins into the money counter")
check(Config.HudArt.WelcomeWidth <= 440 and Config.HudArt.OfflineCoins > 0, "Welcome back card size and coin count in Config")

print("Training level bar (Selim: like TFFA's):")
local training = fs.readFile("src/StarterPlayerScripts/TrainingUi.client.lua")
local TB = Config.TrainingBar
check(TB and TB.Height >= 40 and TB.MinWidth >= 280 and TB.MaxWidth > TB.MinWidth, "bar size in Config (height " .. tostring(TB and TB.Height) .. ")")
check(TB and TB.Fill.B > TB.Fill.R and TB.Fill.B > TB.Fill.G, "blue fill")
check(string.find(training, "\"Level \" .. level", 1, true) and string.find(training, "CountText", 1, true) and string.find(training, "bar.BackgroundColor3 = TB.Track", 1, true) ~= nil, "visible track, \"Level N\" on the left and \"x/y\" on the right")
check(string.find(training, "math.min(TB.MinWidth, w - 32)", 1, true) ~= nil, "the bar never runs off a 375 px phone")
local popup = fs.readFile("src/ReplicatedStorage/PopupPresentation.lua")
check(string.find(popup, "stampIn", 1, true) ~= nil, "toasts stamp in")
for _, t in { "NEW ZONE DISCOVERED!", "NEW SEED!", "ZONE COMPLETE!", "QUEST COMPLETE!" } do
	local any = false
	for _, f in { "ShopUi", "ProgressUi", "ZoneDiscovery" } do
		if string.find(fs.readFile("src/StarterPlayerScripts/" .. f .. ".client.lua"), t, 1, true) then any = true end
	end
	check(any, "toast: " .. t)
end
-- placeholder words that should never ship
for _, f in { "Hud", "ShopUi", "ProgressUi" } do
	local src = fs.readFile("src/StarterPlayerScripts/" .. f .. ".client.lua")
	check(not string.find(src, "TODO", 1, true), f .. ": no TODOs")
end

print("")
if failures > 0 then
	error(failures .. " S23 check(s) FAILED")
end
print("PASS all S23 checks")
