-- Checks the game code outside Studio with Lune:
--   * every script compiles
--   * the launch math gives the numbers the brief asks for
-- Usage (from the "Projects/Siege Engine" folder):  lune run tools/check.luau

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local failures = 0
local function check(ok: boolean, msg: string)
	if ok then
		print("  ok   " .. msg)
	else
		failures += 1
		print("  FAIL " .. msg)
	end
end

-- 1. everything compiles
print("Compiling scripts:")
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			walk(path)
		elseif string.match(name, "%.luau?$") then
			local ok, err = pcall(luau.compile, fs.readFile(path))
			check(ok, path .. (if ok then "" else ": " .. tostring(err)))
		end
	end
end
walk("src")
walk("plugin")

-- 2. launch math
local env = { Vector3 = roblox.Vector3, Color3 = roblox.Color3, math = math, string = string, tostring = tostring, assert = assert }
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local L = Config.Launch
local function GM_crankPowerAtMax(cfg: any): number
	return cfg.Crank.StartPower + (cfg.Crank.MaxLevel - 1) * cfg.Crank.PowerPerLevel
end

print("Launch math:")
check(LM.markerAt(L, 0) == 0, "marker starts at the bottom")
check(math.abs(LM.markerAt(L, L.MeterCycleSeconds / 2) - 1) < 1e-9, "marker reaches the top at half a cycle")
check(math.abs(LM.markerAt(L, L.MeterCycleSeconds) - 0) < 1e-9, "marker is back at the bottom after a cycle")
local speedA = LM.markerAt(L, 0.2) - LM.markerAt(L, 0.1)
local speedB = LM.markerAt(L, 0.6) - LM.markerAt(L, 0.5)
check(math.abs(speedA - speedB) < 1e-9, "marker speed never changes")

local function zoneName(p: number): string
	local z, perfect = LM.zoneAt(L, p)
	return if perfect then "Perfect" else z.Name
end
check(zoneName(0.1) == "Red", "bottom is red")
check(zoneName(0.5) == "Orange", "then orange")
check(zoneName(0.7) == "Yellow", "then yellow")
check(zoneName(0.8) == "Green", "green near the top")
check(zoneName(0.89) == "Green", "S10: the middle of the green is GREAT!, not Perfect")
check(zoneName(0.97) == "Perfect" and zoneName(1) == "Perfect", "S10: Perfect is the very top (the last second)")

-- playtest 2026-11-19 (Selim): GREAT and PERFECT go the full range; below GREAT loses a
-- little distance and luck, never a huge margin (at most 20% distance, 30% luck)
local lastPower, lastLuck = 0, 0
for _, z in L.Zones do
	local share = z.Power / L.Zones[#L.Zones].Power
	check(share >= 0.79 and share <= 1 and z.Power >= lastPower, `{z.Name} throws go {math.floor(share * 100 + 0.5)}% of a GREAT throw (80-100%, more up the meter)`)
	check(z.LuckMultiplier >= 0.7 and z.LuckMultiplier <= 1 and z.LuckMultiplier >= lastLuck, `{z.Name} throws keep x{z.LuckMultiplier} luck (0.7-1, more up the meter)`)
	lastPower, lastLuck = z.Power, z.LuckMultiplier
end
check(L.Zones[#L.Zones].Power == 0.95 and L.Zones[#L.Zones].LuckMultiplier == 1, "GREAT! goes the full range (95% of max range, as before) with full luck")
check(L.Perfect.Power == L.Zones[#L.Zones].Power and L.Perfect.DamageMultiplier == nil, "Perfect goes exactly as far as GREAT! (no damage any more)")
check(L.Perfect.LuckMultiplier > 1, "...and a Perfect is the luck shot")

local C = Config.Crank
check(LM.maxRange(C, 20) == 160, "start Crank Power 20 -> 160 studs max range (A1)")

-- S1: the six Throw Seeds zones, same distances as Addendum 1
local wantStarts = { { "Sunflower Fields", 0 }, { "Berry Forest", 400 }, { "Cactus Desert", 1000 }, { "Tropic Jungle", 1800 }, { "Frost Peaks", 2800 }, { "Lava Gardens", 4000 } }
check(#Config.Bands == 20, "20 zones (S17)")
for i, w in wantStarts do
	local b = Config.Bands[i]
	check(b.Name == w[1] and b.Start == w[2], `zone {i} is {w[1]}, starting at {w[2]} studs`)
	check(b.CliffTop ~= nil and b.CliffDirt ~= nil and b.Label ~= nil and typeof(b.Props) == "table" and #b.Props > 0, `{w[1]} has cliff colours, a label colour and props`)
end
check(Config.Map.ValleyLength == 45000, "the valley ends at 45,000 studs (S17: 20 zones)")
check(LM.bandAt(Config.Bands, 0) == 1 and LM.bandAt(Config.Bands, 399) == 1, "0 to 399 studs is Sunflower Fields")
check(LM.bandAt(Config.Bands, 400) == 2, "400 studs is Berry Forest")
check(LM.bandAt(Config.Bands, 4500) == 6, "4500 studs is Lava Gardens")
local topRange = LM.maxRange(C, GM_crankPowerAtMax(Config)) * L.Zones[4].Power
check(topRange >= Config.Map.ValleyLength, `at the top level a Green shot reaches the end of the valley ({math.floor(topRange)} studs)`)

local d = 104.5
local dur = LM.flightDuration(L, d)
check(L.SlowMoStart == nil and L.SlowMoSpeed == nil, "no slow motion")
check(math.abs(LM.progressAt(L, d, dur) - 1) < 1e-9, "flight ends exactly when the server lands it")
check(math.abs(LM.progressAt(L, d, dur / 2) - 0.5) < 1e-9, "flight moves at an even pace")

-- S1: long throws are capped, the LUCK counter climbs 1.00X -> 3.00X through each zone
check(LM.flightDuration(L, 5400) <= L.MaxFlightSeconds + 1e-9, string.format("the longest throw flies %.1f s (cap %d s)", LM.flightDuration(L, 5400), L.MaxFlightSeconds))
check(math.abs(LM.zoneLuck(Config, 0) - 1) < 1e-9, "LUCK is 1.00X at the start of Sunflower Fields")
check(math.abs(LM.zoneLuck(Config, 200) - 2) < 1e-9, "LUCK is 2.00X halfway through Sunflower Fields")
if Config.Flight.LuckCarries then
	-- S10: luck keeps climbing through every zone
	check(math.abs(LM.zoneLuck(Config, 400) - 3) < 1e-9, "LUCK carries on from 3.00X at the Berry Forest line")
	check(LM.zoneLuck(Config, 999.9) > 4.99 and LM.zoneLuck(Config, 999.9) <= 5 + 1e-9, "LUCK reaches 5.00X at the end of Berry Forest")
	local last = 0
	local rising = true
	for d = 0, 5500, 25 do
		local l = LM.zoneLuck(Config, d)
		if l < last - 1e-9 then rising = false end
		last = l
	end
	check(rising, "LUCK never goes down during a throw")
else
	check(math.abs(LM.zoneLuck(Config, 400) - 1) < 1e-9, "LUCK drops back to 1.00X on the Berry Forest line")
	check(LM.zoneLuck(Config, 999.9) > 2.99 and LM.zoneLuck(Config, 5500) <= 3 + 1e-9, "LUCK reaches 3.00X at the end of a zone")
end
local Format = load("src/ReplicatedStorage/Format.lua")
check(Format.commas(1284) == "1,284" and Format.commas(152) == "152" and Format.commas(5400.4) == "5,400" and Format.commas(1000000) == "1,000,000", "distance counter shows 1,284 studs")

print("Shot table at the starting Crank Power (20):")
for _, z in L.Zones do
	local dist = LM.maxRange(C, 20) * z.Power
	local b = Config.Bands[LM.bandAt(Config.Bands, dist)]
	print(string.format("  %-7s %5.1f studs  %-9s %.2fs flight", z.Name, dist, if b then b.Name else "Short", LM.flightDuration(L, dist)))
	_ = b
end
local pd = LM.maxRange(C, 20) * L.Perfect.Power
local pb = Config.Bands[LM.bandAt(Config.Bands, pd)]
print(string.format("  %-7s %5.1f studs  %-9s %.2fs flight", "Perfect", pd, if pb then pb.Name else "Short", LM.flightDuration(L, pd)))

-- 3. Seeds and critters (S1: castles gone, seeds replaced the wrecking balls).
-- S3: the plant catalog and rolls are checked in detail by tools/s3_rolls_test.luau.
local GM = load("src/ReplicatedStorage/GameMath.lua")
print("Seeds and critters:")
check(Config.Castles == nil and Config.BandCastleLooks == nil and Config.WreckingBalls == nil, "no castles or wrecking balls left in Config")
for i, b in Config.Seeds do
	check(b.Luck ~= nil and b.Damage == nil, `{b.Name}: Luck {b.Luck}, no damage`)
	if i > 1 then
		check(b.Luck > Config.Seeds[i - 1].Luck, `{b.Name} is luckier than the seed before`)
	end
end
check(GM.shotLuck(Config, 1, false) == 1, "Basic Seed has luck 1")
check(GM.shotLuck(Config, 3, true) == Config.Seeds[3].Luck * L.Perfect.LuckMultiplier, "Perfect luck uses LuckMultiplier")
check(#Config.Critters == 256, `roster has {#Config.Critters} plants (2026-11-18: 7, 7, 8, 9 ... 15 per zone)`)
check(#Config.LegacyCritters == 25, `the 25 old critters are kept for saves ({#Config.LegacyCritters})`)
local rarityIds = {}
for _, r in Config.Rarities do
	rarityIds[r.Id] = true
end
for band = 1, #Config.Bands do
	local n = 0
	for _, c in Config.Critters do
		if c.Band == band then
			n += 1
		end
	end
	check(n >= 3, `band {band} has {n} critters`)
end
for _, c in Config.Critters do
	if not rarityIds[c.Rarity] or c.Shape ~= "Plant" or typeof(c.Odds) ~= "number" or not c.Body or not c.Accent then
		check(false, "critter " .. c.Id .. " has a bad rarity, odds or colours")
	end
end
-- roll lots: every roll is from the right band, luck makes rare ones commoner, mutations at the right rate
local seedState = 12345
local function rng(): number
	seedState = (seedState * 16807) % 2147483647
	return seedState / 2147483647
end
local wrongBand, mutated, rolls = 0, 0, 20000
local rareLuck1, rareLuck8 = 0, 0 -- Honeywheel: Sunflower Fields' Legendary
for i = 1, rolls do
	local luck = if i % 2 == 0 then 1 else 8
	local def, mut, oneIn = GM.rollCritter(Config, 1, luck, rng)
	if def.Band ~= 1 then
		wrongBand += 1
	end
	if mut then
		mutated += 1
	end
	if oneIn < 1 then
		wrongBand += 1
	end
	if def.Id == "Honeywheel" then
		if luck == 1 then
			rareLuck1 += 1
		else
			rareLuck8 += 1
		end
	end
end
check(wrongBand == 0, "rolls only give critters from that band, with sensible odds")
-- S17: the luck curve is gentler (LuckPower 0.105) so max luck stays under the 2% / 0.5% caps
-- S21: LuckPower is lower again (0.068, zone LUCK reaches 10,000X), so 10,000 rolls each are
-- too few to see luck 8 beat luck 1 reliably. Compare the real chances instead (same weights).
local function honeyChance(l: number): number
	for _, p in GM.rollOdds(Config, 1, l).plants do
		if p.id == "Honeywheel" then
			return p.chance
		end
	end
	return 0
end
check(honeyChance(8) > honeyChance(1) * 1.1 and honeyChance(1000) > honeyChance(8) * 1.3, `more luck gives rarer plants (Honeywheel: luck 1 {string.format("%.3f%%", honeyChance(1) * 100)}, luck 8 {string.format("%.3f%%", honeyChance(8) * 100)}, luck 1000 {string.format("%.3f%%", honeyChance(1000) * 100)}; sampled {rareLuck1} / {rareLuck8})`)
local expectMut = 0
for _, m in Config.Mutations do
	if not m.Weather then
		expectMut += m.Chance -- S7: one roll, so the chances add up
	end
end
check(math.abs(mutated / rolls - expectMut) < 0.01, string.format("mutation rate %.1f%% (expected %.1f%%)", mutated / rolls * 100, expectMut * 100))
print("  Sunflower Fields odds with each seed (1 in X):")
for _, b in Config.Seeds do
	local pool, total = GM.rollPool(Config, 1, b.Luck)
	local parts = {}
	for _, e in pool do
		table.insert(parts, string.format("%s %d", e.def.Id, math.floor(total / e.weight + 0.5)))
	end
	print(string.format("    %-12s %s", b.Name, table.concat(parts, ", ")))
end
check(GM.income(Config, "Chick", "Golden") == 10 * GM.income(Config, "Chick", nil), "Gold is 10x income (S7)")
check(GM.income(Config, "Chick", "Rainbow") == 25 * GM.income(Config, "Chick", nil), "Rainbow is 25x income (S7)")
check(GM.income(Config, "Chick", "Giant") == 2 * GM.income(Config, "Chick", nil), "Big is 2x income (S7)")
check(Config.Pen.StartSlots == 8 and Config.Pen.ExpandSlots == 2 and Config.Pen.MaxSlots == 18, "garden starts with 8 plants, +2 per expand, 18 at most (S22)")
check(GM.expandPrice(Config, 1) > GM.expandPrice(Config, 0), "Expand Pen price rises each time")
check(Config.Income.OfflineCapHours == 4, "offline earnings capped at 4 hours")
print(string.format("  Expand Pen prices: %s, %s, %s, %s", GM.expandPrice(Config, 0), GM.expandPrice(Config, 1), GM.expandPrice(Config, 2), GM.expandPrice(Config, 3)))

-- S1: throws fly free and land exactly where the server says
local Vector3 = roblox.Vector3
local from, to = Vector3.new(1, 25, -7), Vector3.new(1, 1, 1234)
check((LM.arcPoint(from, to, 30, 1) - to).Magnitude < 1e-6, "a throw ends exactly at its landing spot")
check((LM.arcPoint(from, to, 30, 0) - from).Magnitude < 1e-6, "a throw starts at the hand")


-- 4. Seeds, crank stations and training
print("Seeds and crank training:")
local briefSeeds = {
	-- S21 (big numbers): zones 3+ earn more, so the Crystal and Cosmic Seeds cost more (were 20,000 and 350,000)
	{ "Basic Seed", 1, 0 }, { "Sprouty Seed", 1.5, 60 }, { "Golden Seed", 2, 1000 }, { "Crystal Seed", 3, 25e3 }, { "Cosmic Seed", 5, 700e3 }, -- playtest 2026-11-18 price ladder
}
check(#Config.Seeds == 15, "15 seed tiers (S17)")
for i, want in briefSeeds do
	local b = Config.Seeds[i]
	check(b.Name == want[1] and b.Luck == want[2] and b.Price == want[3], `{want[1]}: luck {want[2]}, price {want[3]}`)
	check(rarityIds[b.Rarity] == true and b.Look ~= nil and b.Trail ~= nil, `{want[1]} has a rarity, look and trail`)
	if i > 1 then
		check(b.Size > Config.Seeds[i - 1].Size, `{want[1]} is bigger than the seed before`)
	end
end
-- S6: Seed Toss Trainers (were crank stations), bigger XP jumps per upgrade
-- S21 (big numbers): Pumpkin and Giant Melon cost more (were 60,000 and 1,500,000)
local briefStations = { { "Acorn Toss", 1, 0 }, { "Pinecone Toss", 3, 50 }, { "Coconut Toss", 8, 2000 }, { "Pumpkin Toss", 20, 90000 }, { "Giant Melon Toss", 50, 14e6 } }
for i, want in briefStations do
	local s = Config.CrankStations[i]
	check(s.Name == want[1] and s.XpPerRep == want[2] and s.Price == want[3], `{want[1]}: +{want[2]} XP / rep, price {want[3]}`)
	if i > 1 then
		check(s.Scale > Config.CrankStations[i - 1].Scale, `{want[1]} is bigger than the station before`)
	end
end

check(GM.crankPower(Config, 1) == 20, "level 1 = Crank Power 20")
check(GM.crankPower(Config, 2) == 25, "each level adds Crank Power +5")
check(GM.xpToNext(Config, 1) == math.floor(Config.Crank.XpBase * (1 + Config.Crank.XpEarly.Extra) + 0.5), "level 1 needs XpBase x (1 + XpEarly.Extra) XP (S22; S6 was 5)")
check(GM.xpToNext(Config, Config.Crank.XpEarly.FadeLevel + 1) == math.floor(Config.Crank.XpBase * Config.Crank.XpGrowth ^ Config.Crank.XpEarly.FadeLevel + Config.Crank.XpPerLevel * Config.Crank.XpEarly.FadeLevel + Config.Crank.XpQuad * Config.Crank.XpEarly.FadeLevel ^ 2 + 0.5), "the early XP extra is gone by FadeLevel (S22)")
check(GM.xpToNext(Config, 20) > GM.xpToNext(Config, 10) and GM.xpToNext(Config, 10) >= GM.xpToNext(Config, 9), "later levels need more XP")
local lv, xp, gained = GM.addXp(Config, 1, 0, GM.xpToNext(Config, 1) + GM.xpToNext(Config, 2) + 1)
check(lv == 3 and xp == 1 and gained == 2, "a big rep can give two levels at once, with XP left over")
check(LM.maxRange(C, GM.crankPower(Config, 1)) * L.Zones[4].Power < Config.Bands[2].Start, "at level 1 a Green shot stays in Sunflower Fields")
local perLevel = (LM.maxRange(C, GM.crankPower(Config, 2)) - LM.maxRange(C, GM.crankPower(Config, 1))) * L.Zones[4].Power
check(perLevel >= 10 and perLevel <= 30, `each level adds a little range (+{perLevel} studs on a Green shot), so zones take many levels`)

-- Addendum 1, A1: pacing with normal play (train, throw, place, buy upgrades)
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()
local reach, paceLog = Pacing.run(Config, GM, LM, 60)
print("  Pacing (a pretend player: trains ~45 s per throw, taps half the 2x bubbles, Green shots):")
for _, line in paceLog do
	print("    " .. line)
end
-- S22 (Selim): Berry in 1-2 minutes, Cactus about 5.5, Jungle about 12.5 (all 20 zones: tools/s17_test.luau)
check(reach[2] ~= nil and reach[2] >= 1 and reach[2] <= 2, string.format("crosses into Berry Forest in 1-2 minutes (%.1f)", reach[2] or -1))
check(reach[3] ~= nil and reach[3] >= 4.5 and reach[3] <= 6.5, string.format("crosses into Cactus Desert at about 5.5 minutes (%.1f)", reach[3] or -1))
check(reach[4] ~= nil and reach[4] >= 7.5 and reach[4] <= 11, string.format("crosses into Tropic Jungle (4th zone) at about 9 minutes (%.1f)", reach[4] or -1)) -- 2026-11-18 economy: was about 12.5 (10-15)
check(math.abs(GM.repSeconds(Config, 20) - Config.Training.RepSecondsSlow) < 1e-9 and math.abs(GM.repSeconds(Config, 400) - Config.Training.RepSecondsFast) < 1e-9, "cranking speeds up with Crank Power")
check(GM.repSeconds(Config, 100) < GM.repSeconds(Config, 50), "a stronger player cranks faster")

local o = GM.parseOwned("")
check(o[1] == true and GM.nextBall(Config, o) == 2, "new player: owns the Basic Seed, next is the Sprouty Seed")
check(GM.nextBall(Config, GM.parseOwned("1,4")) == 5, "skipped seeds: next is the one after your best")
check(GM.nextBall(Config, GM.parseOwned("1,2,3,4,5")) == 6 and GM.nextBall(Config, GM.parseOwned("1,2,3,4,5,6,7,8,9,10,11,12,13,14,15")) == nil, "all seeds owned: no next seed")
check(GM.nextStation(Config, 1) == 2 and GM.nextStation(Config, 5) == 6 and GM.nextStation(Config, 15) == nil, "station upgrades go one at a time and stop at the last trainer")
local T = Config.Training
check(T.BubbleEveryMin == 3 and T.BubbleEveryMax == 5 and T.BubbleSeconds == 3, "2x bubbles every 3-5 s, 3 s to tap (S6)")
check(T.BoostMultiplier == 2 and T.BoostSeconds == 3 and T.BoostMax == nil, "2x for 3 s, never stacks to 4x (S6)")
check(T.AfkMinutes == 0 and T.AntiIdle == true, "2026-11-19: training never stops for AFK, and AFK trainers stay in the game")

print("  Training needed for each zone (Green shot), no boosts, at ~1 rep per rep-time:")
print("    zone       power  level  total XP   minutes on: Wooden  Iron  Steel  Gold  Dragon")
for bi, band in Config.Bands do
	local power = GM.powerToReach(Config, band.Start, L.Zones[4].Power)
	local level = 1 + math.ceil((power - C.StartPower) / C.PowerPerLevel)
	local total = 0
	local seconds = {}
	for _, st in Config.CrankStations do
		table.insert(seconds, 0)
	end
	for l = 1, level - 1 do
		local need = GM.xpToNext(Config, l)
		total += need
		for si, st in Config.CrankStations do
			seconds[si] += math.ceil(need / st.XpPerRep) * GM.repSeconds(Config, GM.crankPower(Config, l))
		end
	end
	local mins = {}
	for si in Config.CrankStations do
		table.insert(mins, string.format("%5.1f", seconds[si] / 60))
	end
	print(string.format("    %-9s %5d  %5d  %8d   %s", band.Name, power, math.max(1, level), total, table.concat(mins, "  ")))
end

if failures > 0 then
	error(`{failures} check(s) failed`)
end
print("All checks passed.")
