-- S17 checks outside Studio (Lune): twenty zones, pacing, luck caps, flight cap,
-- fast-forward, discovery, zone completion, the Richest board and old saves.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s17_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()

local failures = 0
local function check(ok: any, text: string)
	print((if ok then "  ok   " else "  FAIL ") .. text)
	if not ok then
		failures += 1
	end
end

----------------------------------------------------------------------
print("Twenty zones:")
check(#Config.Bands == 20 and Config.Map.ValleyLength == 45000, "20 zones, 45,000-stud valley")
check(next(Config.Rolls.LockedBands) == nil, "no zone is locked (Sky Garden is open)")
local startsUp, placeholders = true, 0
for i, b in Config.Bands do
	if i > 1 and b.Start <= Config.Bands[i - 1].Start then
		startsUp = false
	end
	if b.PlainGround then
		placeholders += 1
	end
end
check(startsUp and Config.Bands[20].Start < Config.Map.ValleyLength, "zone starts climb and the last one is inside the valley")
check(placeholders == 14, "zones 7-20 use placeholder ground until S19")
-- 2026-11-18 more plants: zones 1-2 keep 7, zone 3 has 8, zone 4 has 9 ... zones 10-20 have 15 (256)
local PER_ZONE = { 7, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15 }
check(#Config.Critters == 256 and #Config.Seeds == 15 and #Config.CrankStations == 15, "256 plants, 15 seeds, 15 trainers")
local perZone = {}
for _, c in Config.Critters do
	perZone[c.Band] = (perZone[c.Band] or 0) + 1
end
local sevenEach = true
for b = 1, 20 do
	sevenEach = sevenEach and perZone[b] == PER_ZONE[b]
end
check(sevenEach, "7 plants in zones 1-2, then one more per zone up to 15")
local pricesUp = true
for i = 2, 15 do
	pricesUp = pricesUp and Config.Seeds[i].Price > Config.Seeds[i - 1].Price and Config.Seeds[i].Luck > Config.Seeds[i - 1].Luck
	pricesUp = pricesUp and Config.CrankStations[i].Price > Config.CrankStations[i - 1].Price and Config.CrankStations[i].XpPerRep > Config.CrankStations[i - 1].XpPerRep
end
check(pricesUp, "every seed and trainer costs more and gives more than the one before")

----------------------------------------------------------------------
print("Pacing (the pretend player, tools/pacing.luau):")
-- 2026-11-18 economy (Selim picked "zones a bit sooner"): zones 3-7 were 5.5, 12.5, 22, 34, 49
local targets = { 0, 1.5, 5, 9, 15.5, 23.5, 34, 67, 90, 120, 160, 210, 270, 360, 480, 660, 900, 1200, 1680, 2400 } -- S22: slower start (Selim)
local reach, _, stats = Pacing.run(Config, GM, LM, 4000, true)
for b = 2, 20 do
	local got = reach[b]
	-- the pretend player moves in throw-sized steps (about 45 s), so the two earliest
	-- zones are checked to within one step; every other zone to within 20%
	local ok
	if b <= 3 then
		ok = got ~= nil and math.abs(got - targets[b]) <= 0.75
	else
		ok = got ~= nil and math.abs(got / targets[b] - 1) <= 0.2
	end
	check(ok, string.format("zone %d %s at %.1f min (target %g)", b, Config.Bands[b].Name, got or -1, targets[b]))
end
local early, earlyWorst = Pacing.levelGaps(stats, 0, 15)
check(earlyWorst <= 10, string.format("first 15 minutes: a level-up at least every 10 s (avg %.1f s, longest %.1f s)", early, earlyWorst))
local _, lateWorst = Pacing.levelGaps(stats, 15, reach[20] or 4000)
check(lateWorst <= 40, string.format("never slower than a level every 40 s later on (longest %.1f s)", lateWorst))
local top = LM.maxRange(Config.Crank, GM.crankPower(Config, Config.Crank.MaxLevel)) * Config.Launch.Zones[#Config.Launch.Zones].Power
check(top >= Config.Map.ValleyLength, string.format("max level reaches the end of the valley with a Green shot (%d studs)", math.floor(top)))
check(GM.levelForPower(Config, GM.crankPower(Config, 3000)) == 3000, "levelForPower undoes crankPower")

----------------------------------------------------------------------
print("Luck caps:")
local maxSeed = 0
for _, s in Config.Seeds do
	maxSeed = math.max(maxSeed, s.Luck)
end
local strongest = maxSeed * Config.Launch.Perfect.LuckMultiplier * LM.zoneLuck(Config, Config.Map.ValleyLength)
check(strongest <= Config.Rolls.MaxLuck, string.format("strongest real luck (%.0f) is within MaxLuck", strongest))
local worstTop, worstSecret = 0, 0
for band = 1, 20 do
	local pool, total = GM.rollPool(Config, band, strongest)
	local topRarity = 0
	for _, e in pool do
		topRarity = math.max(topRarity, GM.rarityIndex(Config, e.def.Rarity))
	end
	for _, e in pool do
		local p = e.weight / total
		if GM.rarityIndex(Config, e.def.Rarity) == topRarity then
			worstTop = math.max(worstTop, p)
		end
		if e.def.Rarity == "Secret" then
			worstSecret = math.max(worstSecret, p)
		end
	end
end
check(worstTop < Config.Rolls.TopTierMaxChance, string.format("rarest plant in any zone under 2%% at max luck (%.2f%%)", worstTop * 100))
check(worstSecret > 0 and worstSecret < Config.Rolls.SecretMaxChance, string.format("Secret under 0.5%% at max luck (%.2f%%)", worstSecret * 100))
local t1 = GM.luckTier(Config, 2e6, "Prismatic")
local t2 = GM.luckTier(Config, 2e6, "Secret")
check(Config.LuckLabels.Tiers[t2].Text == "SECRET!!" and Config.LuckLabels.Tiers[t1].Text ~= "SECRET!!", "only Secret plants get the SECRET!! label")

----------------------------------------------------------------------
print("Flight cap and fast-forward:")
local L = Config.Launch
check(LM.flightDuration(L, 4000, Config.Bands) == LM.flightDuration(L, 4000), "zones 1-6 fly exactly as before")
local d20 = LM.flightDuration(L, 44000, Config.Bands)
check(d20 <= L.FlightCapMax and d20 > L.MaxFlightSeconds, string.format("a throw to zone 20 flies longer but at most %g s (%.1f s)", L.FlightCapMax, d20))
local longer = true
for b = 7, 20 do
	longer = longer and LM.flightCap(L, Config.Bands[b].Start + 1, Config.Bands) >= LM.flightCap(L, Config.Bands[b - 1].Start + 1, Config.Bands)
end
check(longer, "the flight cap never shrinks for further zones")
local ff = { at = 3, seconds = L.FastForwardSeconds }
local before = LM.progressAt(L, 44000, 3, d20, ff)
local at3 = LM.progressAt(L, 44000, 3, d20)
check(math.abs(before - at3) < 1e-9, "fast-forward starts from where the seed is")
check(LM.progressAt(L, 44000, 3 + L.FastForwardSeconds, d20, ff) >= 1 - 1e-9, "...and lands FastForwardSeconds later")
check(LM.progressAt(L, 44000, 3.4, d20, ff) > LM.progressAt(L, 44000, 3.4, d20), "fast-forward moves the seed faster")
local src = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(src:find('elapsed < L.FastForwardAfter', 1, true) ~= nil and src:find('action == "FastForward"', 1, true) ~= nil, "the server only fast-forwards after FastForwardAfter seconds")
check(src:find("RequestStreamAroundAsync(rest", 1, true) ~= nil, "the server streams in the landing spot during the windup")
check(src:find("StudioMaxPower", 1, true) ~= nil and src:find("RunService:IsStudio()", 1, true) ~= nil, "max-power test switch is Studio only")
check(Config.Testing.StudioMaxPower == false, "max-power test switch is off")

----------------------------------------------------------------------
print("Discovery and zone completion:")
check(GM.discoveryReward(Config, 2) == math.floor(GM.commonestPlant(Config, 2).Income * Config.Discovery.RewardSeconds), "discovery cash = the zone's commonest plant x RewardSeconds")
local old = LM.discoveredFrom(Config.Bands, 2900, { ["2"] = true })
check(old["1"] and old["2"] and old["3"] and old["4"] and old["5"] and not old["6"], "old save with a 2,900-stud best throw has zones 1-5 found")
local kept = LM.discoveredFrom(Config.Bands, 0, { ["7"] = true }, { ["1"] = true })
check(kept["7"] and kept["6"] and kept["1"], "zones reached before (BandsCleared) count too, and nothing is lost")
local newbie = LM.discoveredFrom(Config.Bands, 0, {})
check(newbie["1"] and not newbie["2"], "a new player has only Sunflower Fields")
check(src:find("discover(player, profile, shot.band)", 1, true) ~= nil and src:find('"ZoneDiscovered"', 1, true) ~= nil, "the first landing in a new zone pays and fires ZoneDiscovered")
local found = {}
for _, c in Config.Critters do
	if c.Band == 1 or c.Band == 3 then
		found[c.Id] = true
	end
end
found.Chick = true -- old animals don't count
local done = GM.completedZones(Config, found)
check(#done == 2 and done[1] == 1 and done[2] == 3, "finding all 7 plants of a zone completes it")
check(math.abs(GM.completionMultiplier(Config, found) - (1 + 2 * Config.ZoneCompletion.IncomeBonus)) < 1e-9, "each completed zone adds +5% income")
check(GM.completionMultiplier(Config, {}) == 1, "no completed zones: no bonus")
local cs = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(cs:find("GameMath.completionMultiplier(Config, profile.Discovered)", 1, true) ~= nil, "the server's income tick uses the completion bonus")
check(fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua"):find("ZONE BONUS", 1, true) ~= nil, "My Plants shows the zone bonus")

----------------------------------------------------------------------
print("Reveal size and announcements in far zones:")
-- 2026-11-18 more plants: the server passes the TIER step (GM.tierStep, 0..PlantTiers.Top).
-- Zones 1-2 still have 7 plants, so their reveals are exactly what the old raw-step table gave.
local OLD_DRAMA_STEP = { [3] = 2, [4] = 3, [5] = 4, [6] = 5 }
local zone12Same = true
for _, def in Config.Critters do
	if def.Band <= 2 then
		local bump = Config.Growth.DramaRarity[def.Rarity]
		local old = if bump then math.max(0, math.min(bump, OLD_DRAMA_STEP[GM.rarityStep(Config, def)] or 0)) else 0
		zone12Same = zone12Same and GM.drama(Config, 0, def.Rarity, GM.tierStep(Config, def)) == old
	end
end
check(zone12Same, "zones 1-2 reveals unchanged (tier step)")
local topsBig = true
for band = 1, 20 do
	local pool = GM.rollPool(Config, band, 1)
	local best
	for _, e in pool do
		if not best or e.step > best.step then
			best = e
		end
	end
	topsBig = topsBig and best and GM.tierStep(Config, best.def) == Config.PlantTiers.Top
end
check(topsBig, "every zone's rarest plant is on the top tier step")
local farCommon = GM.commonestPlant(Config, 20)
check(GM.drama(Config, 0, farCommon.Rarity, GM.rarityStep(Config, farCommon)) == 0, "zone 20's everyday plant is a normal reveal")
check(GM.rarityStep(Config, farCommon) < Config.CritterRelease.AnnounceMinStep, "zone 20's everyday plant isn't announced to the server")

----------------------------------------------------------------------
print("Richest board:")
local stub = { GetService = function() return {} end }
local lbEnv = setmetatable({ game = stub }, { __index = env })
local LB = luau.load(fs.readFile("src/ServerScriptService/LeaderboardServer.lua"), { environment = lbEnv })()
local rich
for _, def in Config.Leaderboards do
	if def.Stat == "Money" then
		rich = def
	end
end
check(rich and rich.Encode == "Log10" and rich.Store ~= "LB_Richest_v1", "Richest saves a log value in a new list")
local okRound = true
for _, v in { 0, 1, 999, 123456, 4.3e21, 1e30 } do
	local e = LB.Encode(rich, v)
	local back = LB.Decode(rich, e)
	if e ~= math.floor(e) or e > 2 ^ 53 or (v > 0 and math.abs(back / v - 1) > 1e-5) or (v == 0 and back ~= 0) then
		okRound = false
	end
end
check(okRound, "huge money fits and comes back within 0.001%")
check(LB.Encode(rich, 2e20) > LB.Encode(rich, 1e20), "more money still ranks higher")
for _, def in Config.Leaderboards do
	if def.Stat ~= "Money" then
		check(LB.Encode(def, 45000) == 45000, `{def.Title} stays a plain number (small enough)`)
	end
end

----------------------------------------------------------------------
print("Old saves:")
local legacyOk = true
for _, c in Config.LegacyCritters do
	legacyOk = legacyOk and GM.critter(Config, c.Id) == c
end
check(legacyOk, "old animals still look up")
local ids = {}
local unique = true
for _, c in Config.Critters do
	unique = unique and not ids[c.Id]
	ids[c.Id] = true
end
check(unique and ids.Piproot and ids.Cloudcot and ids.PrismParagon, "plant IDs are unique and the S3 IDs are still there")

print(if failures == 0 then "\nAll S17 checks passed." else `\n{failures} S17 check(s) FAILED.`)
if failures > 0 then
	error(`{failures} failure(s)`)
end
