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
local env = { Vector3 = roblox.Vector3, Color3 = roblox.Color3, math = math }
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local L = Config.Launch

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
check(zoneName(0.89) == "Perfect", "gold band in the middle of the green")
check(zoneName(0.97) == "Green", "green above the gold band")

local powers = { Red = 0.30, Orange = 0.55, Yellow = 0.75, Green = 0.95 }
for _, z in L.Zones do
	check(z.Power == powers[z.Name], `{z.Name} power is {powers[z.Name] * 100}%`)
end
check(L.Perfect.Power == 1.10 and L.Perfect.DamageMultiplier == nil, "Perfect is 110% range (no damage any more)")

local C = Config.Crank
check(LM.maxRange(C, 20) == 220, "start Crank Power 20 -> 220 studs max range (zones doubled)")
check(LM.maxRange(C, 330) >= 1700, "330 Crank Power reaches the Cloud band")
check(LM.pullDistance(C, 20) == C.PullMin and LM.pullDistance(C, 330) == C.PullMax, "stronger players pull further back")

check(LM.bandAt(Config.Bands, 60) == 0, "60 studs is short of Farmland")
check(LM.bandAt(Config.Bands, 80) == 1, "80 studs is Farmland")
check(LM.bandAt(Config.Bands, 242) == 2, "242 studs is Forest")
check(LM.bandAt(Config.Bands, 1800) == 6, "1800 studs is Cloud")

local d = 104.5
local dur = LM.flightDuration(L, d)
check(L.SlowMoStart == nil and L.SlowMoSpeed == nil, "no slow motion")
check(math.abs(LM.progressAt(L, d, dur) - 1) < 1e-9, "flight ends exactly when the server lands it")
check(math.abs(LM.progressAt(L, d, dur / 2) - 0.5) < 1e-9, "flight moves at an even pace")

print("Shot table at the starting Crank Power (20):")
for _, z in L.Zones do
	local dist = LM.maxRange(C, 20) * z.Power
	local b = Config.Bands[LM.bandAt(Config.Bands, dist)]
	print(string.format("  %-7s %5.1f studs  %-9s %.2fs flight", z.Name, dist, if b then b.Name else "Short", LM.flightDuration(L, dist)))
end
local pd = LM.maxRange(C, 20) * L.Perfect.Power
local pb = Config.Bands[LM.bandAt(Config.Bands, pd)]
print(string.format("  %-7s %5.1f studs  %-9s %.2fs flight", "Perfect", pd, if pb then pb.Name else "Short", LM.flightDuration(L, pd)))

-- 3. Castles and critters (changed after the M3 playtest)
local GM = load("src/ReplicatedStorage/GameMath.lua")
print("Castles and critters:")
for band = 1, #Config.Bands do
	local spot = GM.castleSpot(Config, band)
	check(LM.bandAt(Config.Bands, spot.Z) == band, `Band {band} castle stands inside its band (Z {math.floor(spot.Z)})`)
	local look = Config.BandCastleLooks[band]
	check(look and look.Scale and (look.Style == "Hut" or look.Style == "Keep" or look.Style == "Fortress"), `Band {band} castle has a style and size`)
end
for i, b in Config.WreckingBalls do
	check(b.Luck ~= nil and b.Damage == nil, `{b.Name}: Luck {b.Luck}, no damage`)
	if i > 1 then
		check(b.Luck > Config.WreckingBalls[i - 1].Luck, `{b.Name} is luckier than the ball before`)
	end
end
check(GM.shotLuck(Config, 1, false) == 1, "Rusty Ball has luck 1")
check(GM.shotLuck(Config, 3, true) == Config.WreckingBalls[3].Luck * L.Perfect.LuckMultiplier, "Perfect luck uses LuckMultiplier")
check(#Config.Critters >= 25, `roster has {#Config.Critters} critters (about 25)`)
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
	if not rarityIds[c.Rarity] or typeof(c.Odds) ~= "number" or not c.Body or not c.Accent then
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
local goatLuck1, goatLuck8 = 0, 0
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
	if def.Id == "Goat" then
		if luck == 1 then
			goatLuck1 += 1
		else
			goatLuck8 += 1
		end
	end
end
check(wrongBand == 0, "rolls only give critters from that band, with sensible odds")
check(goatLuck8 > goatLuck1 * 5, `more luck gives rarer critters (Goat: luck 1 {goatLuck1}, luck 8 {goatLuck8})`)
local expectMut = 0
local left = 1
for _, m in Config.Mutations do
	expectMut += left * m.Chance
	left *= 1 - m.Chance
end
check(math.abs(mutated / rolls - expectMut) < 0.01, string.format("mutation rate %.1f%% (expected %.1f%%)", mutated / rolls * 100, expectMut * 100))
print("  Farmland odds with each ball (1 in X):")
for _, b in Config.WreckingBalls do
	local pool, total = GM.rollPool(Config, 1, b.Luck)
	local parts = {}
	for _, e in pool do
		table.insert(parts, string.format("%s %d", e.def.Id, math.floor(total / e.weight + 0.5)))
	end
	print(string.format("    %-12s %s", b.Name, table.concat(parts, ", ")))
end
check(GM.income(Config, "Chick", "Golden") == 3 * GM.income(Config, "Chick", nil), "Golden is 3x income")
check(GM.income(Config, "Chick", "Rainbow") == 8 * GM.income(Config, "Chick", nil), "Rainbow is 8x income")
check(GM.income(Config, "Chick", "Giant") == 5 * GM.income(Config, "Chick", nil), "Giant is 5x income")
check(Config.Pen.StartSlots == 10 and Config.Pen.ExpandSlots == 2, "pen starts at 10 slots, +2 per expand")
check(GM.expandPrice(Config, 1) > GM.expandPrice(Config, 0), "Expand Pen price rises each time")
check(Config.Income.OfflineCapHours == 4, "offline earnings capped at 4 hours")
print(string.format("  Expand Pen prices: %s, %s, %s, %s", GM.expandPrice(Config, 0), GM.expandPrice(Config, 1), GM.expandPrice(Config, 2), GM.expandPrice(Config, 3)))

-- shots fly straight: the flight ends on the castle
local Vector3 = roblox.Vector3
local from, to = Vector3.new(0, 25, -10), GM.castleHitPoint(Config, 2)
check((LM.shotPoint(from, to, 30, 1, nil) - to).Magnitude < 1e-6, "a shot ends on the castle")
check((LM.shotPoint(from, to, 30, 0, nil) - from).Magnitude < 1e-6, "a shot starts at the slingshot")


-- 4. M4: wrecking balls, crank stations and training
print("Wrecking balls and crank training (M4):")
local briefBalls = {
	{ "Rusty Ball", 1, 1, 0 }, { "Iron Ball", 1.5, 1.3, 60 }, { "Spiked Ball", 2, 1.7, 1000 },
	{ "Fire Ball", 3, 2.2, 20000 }, { "Frost Ball", 5, 3, 350000 }, { "Titan Ball", 8, 4, 6000000 },
}
check(#Config.WreckingBalls == 6, "6 wrecking balls")
for i, want in briefBalls do
	local b = Config.WreckingBalls[i]
	check(b.Name == want[1] and b.Luck == want[2] and b.Size == want[3] and b.Price == want[4], `{want[1]}: luck {want[2]}, size {want[3]}x, price {want[4]}`)
	check(rarityIds[b.Rarity] == true and b.Look ~= nil and b.Impact ~= nil, `{want[1]} has a rarity, look and impact`)
	if i > 1 then
		check(b.Size > Config.WreckingBalls[i - 1].Size, `{want[1]} is bigger than the ball before`)
	end
end
local briefStations = { { "Wooden Crank", 1, 0 }, { "Iron Crank", 2, 50 }, { "Steel Crank", 4, 2000 }, { "Gold Crank", 10, 60000 }, { "Dragon Bone Crank", 25, 1500000 } }
for i, want in briefStations do
	local s = Config.CrankStations[i]
	check(s.Name == want[1] and s.XpPerRep == want[2] and s.Price == want[3], `{want[1]}: +{want[2]} XP / rep, price {want[3]}`)
	if i > 1 then
		check(s.Scale > Config.CrankStations[i - 1].Scale, `{want[1]} is bigger than the station before`)
	end
end

check(GM.crankPower(Config, 1) == 20, "level 1 = Crank Power 20")
check(GM.crankPower(Config, 2) == 25, "each level adds Crank Power +5")
check(GM.xpToNext(Config, 1) == 5, "level 1 needs 5 XP (\"Level 1  0/5\")")
check(GM.xpToNext(Config, 10) > GM.xpToNext(Config, 9), "each level needs more XP")
local lv, xp, gained = GM.addXp(Config, 1, 0, 5 + GM.xpToNext(Config, 2) + 1)
check(lv == 3 and xp == 1 and gained == 2, "a big rep can give two levels at once, with XP left over")
check(LM.maxRange(C, GM.crankPower(Config, 3)) * L.Zones[4].Power >= Config.Bands[2].Start, "level 3 + a Green shot reaches Forest (onboarding step)")
check(LM.maxRange(C, GM.crankPower(Config, 1)) * L.Zones[4].Power < Config.Bands[2].Start, "at level 1 a Green shot stays in Farmland")
check(math.abs(GM.repSeconds(Config, 20) - Config.Training.RepSecondsSlow) < 1e-9 and math.abs(GM.repSeconds(Config, 400) - Config.Training.RepSecondsFast) < 1e-9, "cranking speeds up with Crank Power")
check(GM.repSeconds(Config, 100) < GM.repSeconds(Config, 50), "a stronger player cranks faster")

local o = GM.parseOwned("")
check(o[1] == true and GM.nextBall(Config, o) == 2, "new player: owns the Rusty Ball, next is the Iron Ball")
check(GM.nextBall(Config, GM.parseOwned("1,4")) == 5, "skipped balls: next is the one after your best")
check(GM.nextBall(Config, GM.parseOwned("1,2,3,4,5,6")) == nil, "all balls owned: no next ball")
check(GM.nextStation(Config, 1) == 2 and GM.nextStation(Config, 5) == nil, "station upgrades go one at a time and stop at the Dragon Bone Crank")
local T = Config.Training
check(T.BubbleEveryMin == 8 and T.BubbleEveryMax == 15 and T.BubbleSeconds == 3, "2x bubbles every 8-15 s, 3 s to tap")
check(T.BoostMultiplier == 2 and T.BoostSeconds == 10 and T.BoostMax == 4, "2x for 10 s, stacks up to 4x")
check(T.AfkMinutes == 15, "training stops after 15 minutes AFK")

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

-- M5: the onboarding guide, Index and friend boost
print("Guide (M5):")
local function money(n: number): string
	return "$" .. tostring(n)
end
local function state(over: any): any
	local s = { shots = 0, carrying = false, level = 1, bands = {}, balls = { [1] = true }, station = 1, money = 0 }
	for k, v in over do
		s[k] = v
	end
	return s
end
local step, text, target = GM.guide(Config, 1, state({}), money)
check(step == 1 and target == "Pad" and text == "Fire your slingshot! (0/2)", "new player: \"Fire your slingshot! (0/2)\", arrows to the launch pad")
step, text, target = GM.guide(Config, 1, state({ shots = 1, carrying = true }), money)
check(step == 1 and text == "" and target == "Pen", "after shot 1, carrying: arrows to the pen (critter screen says \"Place your critter\")")
step, text, target = GM.guide(Config, 1, state({ shots = 1 }), money)
check(text == "Fire your slingshot! (1/2)", "placed: back to firing (1/2)")
step, text, target = GM.guide(Config, 1, state({ shots = 2, carrying = true }), money)
check(step == 2 and target == "Pen", "after shot 2: place your critter")
step, text, target = GM.guide(Config, step, state({ shots = 2 }), money)
check(step == 3 and target == "Crank" and text == "Train your Crank Power! (Level 1/3)", "then: train to level 3 at your crank station")
step, text, target = GM.guide(Config, step, state({ shots = 2, level = 3 }), money)
check(step == 4 and target == "Pad" and text == "Fire again and reach Forest!", "level 3: fire again and reach Forest")
step, text, target = GM.guide(Config, step, state({ shots = 3, level = 3, bands = { ["1"] = true, ["2"] = true }, money = 20 }), money)
check(step == 5 and target == "Pad" and text == "Earn $60 for the Iron Ball ($20/$60)", "Forest reached, $20: earn $60 for the Iron Ball (arrows to the pad)")
step, text, target = GM.guide(Config, step, state({ shots = 3, level = 3, money = 70 }), money)
check(step == 5 and target == "BallShop" and text == "Buy the Iron Ball", "$70: buy the Iron Ball (arrows to the Ball Shop); steps never go back")
step, text, target = GM.guide(Config, step, state({ balls = { [1] = true, [2] = true }, money = 10 }), money)
check(step == 6 and target == "Pad" and text == "Earn $50 for the Iron Crank ($10/$50)", "Iron Ball bought: earn $50 for the Iron Crank")
step, text, target = GM.guide(Config, step, state({ balls = { [1] = true, [2] = true }, money = 50 }), money)
check(target == "Upgrade" and text == "Buy the Iron Crank", "$50: buy the Iron Crank (marker over the UPGRADE banner)")
step, text, target = GM.guide(Config, step, state({ station = 2 }), money)
check(step == 7 and text == "" and target == "", "Iron Crank bought: guide finished")
step = GM.guide(Config, 1, state({ shots = 40, level = 20, bands = { ["4"] = true }, balls = { [1] = true, [3] = true }, station = 3 }), money)
check(step == 7, "an old save that's done everything skips the whole guide")
check(Config.Guide.FireShots == Config.Launch.GuaranteedPerfectShots, "the guide's \"fire twice\" matches the free Perfect shots")
check(LM.maxRange(C, GM.crankPower(Config, Config.Guide.LevelGoal)) * L.Zones[4].Power >= Config.Bands[Config.Guide.ReachBand].Start, "the guide's training goal is enough to reach its zone with a Green shot")

print("Index and friend boost (M5):")
local inIndex = 0
for band in Config.Bands do
	inIndex += #GM.bandCritters(Config, band)
end
check(inIndex == #Config.Critters and #Config.Critters == 25, "the Index shows all 25 critters, grouped by zone")
check(math.abs(GM.friendBoost(Config, 1) - 0.1) < 1e-9 and math.abs(GM.friendBoost(Config, 3) - 0.3) < 1e-9, "+10% income per friend")
check(math.abs(GM.friendBoost(Config, 9) - Config.FriendBoost.MaxFriends * 0.1) < 1e-9, "friend boost stops at MaxFriends")
check(#Config.Leaderboards == 3, "three leaderboards: Most Critters, Top Money, Biggest Hit")

if failures > 0 then
	error(`{failures} check(s) failed`)
end
print("All checks passed.")
