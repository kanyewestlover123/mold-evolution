-- S3 plant catalog and roll checks outside Studio (Lune).
--   * the first 49 plants match Design/S3 plant roster and interfaces.md (names, PlantKind, Crown)
--   * seven per zone in all 20 zones (S17), unique IDs, right rarity spread, Sky Garden open
--   * zone pools and zone lines, roll luck = seed Luck x Perfect x zone LUCK
--   * every seed's weights are finite and add up, more luck = rarer plants, top tier stays rare
--   * old saved critters (LegacyCritters, "Mythic") still look up with the same income
-- Usage (from "Projects/Siege Engine"):  lune run tools/s3_rolls_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok   " else "  FAIL ") .. msg)
	if not ok then
		failures += 1
	end
end

local env = { Vector3 = roblox.Vector3, Color3 = roblox.Color3, math = math, string = string, tostring = tostring, assert = assert, typeof = typeof }
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(table.clone(env), { __index = _G }) })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")

local function finite(x: number): boolean
	return typeof(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

----------------------------------------------------------------------
print("Rarities:")
-- 2026-11-18 more plants: eight more between Infinite and Secret (21 in all)
local EXPECT_RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Divine", "Prismatic", "Cosmic", "Celestial", "Eternal", "Infinite", "Luminous", "Stellar", "Ethereal", "Primordial", "Supreme", "Transcendent", "Godly", "Omega", "Secret" }
check(#Config.Rarities == 21, `21 rarities (S17: five new; 2026-11-18: eight more, hidden from players) ({#Config.Rarities})`)
for i, id in EXPECT_RARITIES do
	check(Config.Rarities[i] and Config.Rarities[i].Id == id, `rarity {i} is {id}`)
end
check(GM.rarityName(Config, "Mythic") == "Mythical", "old 'Mythic' means Mythical")
check(GM.rarityIndex(Config, "Mythic") == GM.rarityIndex(Config, "Mythical"), "Mythic sorts as Mythical")
check(GM.rarityColor(Config, "Mythic") == GM.rarityColor(Config, "Mythical"), "Mythic uses Mythical's colour")
check(GM.rarityIndex(Config, "Mythical") > GM.rarityIndex(Config, "Legendary"), "Mythical ranks above Legendary")
check(GM.rarityIndex(Config, Config.CritterRelease.AnnounceFrom) == 7, "server announcement starts at Divine (S8, the brief)")
for _, s in Config.Seeds do
	check(GM.rarityName(Config, s.Rarity) == s.Rarity and GM.rarityIndex(Config, s.Rarity) >= 1 and Config.Rarities[GM.rarityIndex(Config, s.Rarity)].Id == s.Rarity, `seed {s.Name} rarity '{s.Rarity}' is a real rarity`)
end

----------------------------------------------------------------------
print("Catalog matches the roster note:")
-- { zone, name, PlantKind, Crown } from Design/S3 plant roster and interfaces.md
local ROSTER = {
	{ 1, "Piproot", "Carrot", "Sprig" }, { 1, "Butterbutton", "Flower", "Buttons" }, { 1, "Rosy Nibble", "Berry", "Seeds" },
	{ 1, "Clover Captain", "Clover", "Cap" }, { 1, "Honeywheel", "Sunflower", "Rays" }, { 1, "Tulip Tumbler", "Tulip", "Ribbon" },
	{ 1, "Dawn Duchess", "Lotus", "Crown" },
	{ 2, "Bilberry Buddy", "Berry", "Sprig" }, { 2, "Button Bonnet", "Mushroom", "Spots" }, { 2, "Acorn Scout", "Acorn", "Cap" },
	{ 2, "Fern Fiddler", "Fern", "Spiral" }, { 2, "Bramble Bunch", "Cluster", "Thorns" }, { 2, "Lantern Morel", "Mushroom", "Lattice" },
	{ 2, "Elderbloom Sage", "Tree", "Antlers" },
	{ 3, "Pebble Prickle", "Cactus", "Thorns" }, { 3, "Pear Paddle", "Paddle", "Blossom" }, { 3, "Dune Dancer", "Tumble", "Ribbon" },
	{ 3, "Aloe Admiral", "Aloe", "Cap" }, { 3, "Barrel Baron", "Barrel", "Ribs" }, { 3, "Oasis Oracle", "Palm", "Droplets" },
	{ 3, "Sunspine Sovereign", "Agave", "Crown" },
	{ 4, "Coco Caper", "Coconut", "Sprig" }, { 4, "Mango Mambo", "Mango", "Ribbon" }, { 4, "Snapleaf", "Flytrap", "Teeth" },
	{ 4, "Papaya Paddle", "Papaya", "Seeds" }, { 4, "Bromelia Belle", "Bromeliad", "Blossom" }, { 4, "Monstera Monarch", "Monstera", "Crown" },
	{ 4, "Dragonfruit Duke", "Dragonfruit", "Spikes" },
	{ 5, "Snowbell Sprite", "Bell", "Droplets" }, { 5, "Icicle Iris", "Iris", "Spikes" }, { 5, "Pine Pompom", "Pine", "Snow" },
	{ 5, "Cranberry Cozy", "Cluster", "Scarf" }, { 5, "Glacier Rosette", "Rosette", "Crystal" }, { 5, "Aurora Orchid", "Orchid", "Ribbon" },
	{ 5, "Rime Regent", "Lotus", "Crystal" },
	{ 6, "Pepper Peppy", "Pepper", "Sprig" }, { 6, "Cinder Cone", "Cone", "Ribs" }, { 6, "Saffron Spark", "Flower", "Rays" },
	{ 6, "Magma Maraca", "Melon", "Lattice" }, { 6, "Obsidian Okra", "Okra", "Spikes" }, { 6, "Phoenix Petal", "Lily", "Wings" },
	{ 6, "Solstice Sultan", "Sunflower", "Crown" },
	{ 7, "Cloudcot", "Cotton", "Cloud" }, { 7, "Comet Carambola", "Star", "Ribbon" }, { 7, "Moonmallow", "Bell", "Crescent" },
	{ 7, "Nimbus Nectar", "Pitcher", "Droplets" }, { 7, "Orbit Olive", "Olive", "Orbit" }, { 7, "Aster Astronaut", "Aster", "Crystal" },
	{ 7, "Prism Paragon", "Lotus", "Prism" },
}
check(#ROSTER == 49 and #Config.Critters == 256, `49 S3 plants + 91 S17 plants + 116 more plants (Config has {#Config.Critters})`)
local byId, dupes, rosterBad = {}, 0, {}
for _, c in Config.Critters do
	if byId[c.Id] then
		dupes += 1
	end
	byId[c.Id] = c
end
check(dupes == 0, "all 140 plant IDs are unique")
for _, r in ROSTER do
	local id = string.gsub(r[2], " ", "")
	local c = byId[id]
	if not (c and c.Name == r[2] and c.Band == r[1] and c.PlantKind == r[3] and c.Crown == r[4]) then
		table.insert(rosterBad, id)
	end
end
check(#rosterBad == 0, "every roster plant has its exact name, ID, zone, PlantKind and Crown" .. (if #rosterBad > 0 then ": " .. table.concat(rosterBad, ", ") else ""))
local legacyClash = 0
for _, c in Config.LegacyCritters do
	if byId[c.Id] then
		legacyClash += 1
	end
end
check(legacyClash == 0, "no plant ID reuses an old critter ID")

local badDef = {}
for _, c in Config.Critters do
	local ok = c.Shape == "Plant"
		and typeof(c.Body) == "Color3" and typeof(c.Accent) == "Color3" and c.Body ~= c.Accent
		and finite(c.Income) and c.Income > 0 and finite(c.Odds) and c.Odds > 0
		and finite(c.Size) and c.Size > 0 and c.Size <= Config.CritterRelease.CarryMaxSize / Config.CritterRelease.CarryScale
		and Config.Rarities[GM.rarityIndex(Config, c.Rarity)].Id == c.Rarity
	if not ok then
		table.insert(badDef, c.Id)
	end
end
check(#badDef == 0, "every plant: Shape=Plant, two colours, positive finite Income/Odds/Size, real rarity" .. (if #badDef > 0 then ": " .. table.concat(badDef, ", ") else ""))

print("Zones:")
for band = 1, #Config.Bands do
	local list = {}
	for _, c in Config.Critters do
		if c.Band == band then
			table.insert(list, c)
		end
	end
	table.sort(list, function(a, b)
		return GM.rarityIndex(Config, a.Rarity) < GM.rarityIndex(Config, b.Rarity)
	end)
	local first = if list[1] then GM.rarityIndex(Config, list[1].Rarity) else 0
	if band <= 7 then
		-- 2026-11-19 money fix (Selim): zones 3-7 start one rarity higher each (zone 6 = Legendary)
		first = ({ 1, 1, 2, 3, 4, 5, 6 })[band]
	end
	local PER_ZONE = { 7, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15 } -- 2026-11-18 more plants
	local n = PER_ZONE[band]
	local spread, incomeUp, oddsDown = #list == n, true, true
	for i, c in list do
		if GM.rarityIndex(Config, c.Rarity) ~= first + i - 1 then
			spread = false
		end
		if i > 1 and (c.Income <= list[i - 1].Income) then
			incomeUp = false
		end
		if i > 1 and (c.Odds >= list[i - 1].Odds) then
			oddsDown = false
		end
	end
	check(spread, `zone {band}: exactly {n} plants, one each {EXPECT_RARITIES[first]} -> {EXPECT_RARITIES[first + n - 1]}`)
	check(GM.rarityIndex(Config, list[#list].Rarity) >= (if band <= 7 then 0 else 9), `zone {band}: its rarest plant is one of the new tiers from zone 8 on`)
	if band > 1 then
		local prevFirst = math.huge
		for _, c in Config.Critters do
			if c.Band == band - 1 then
				prevFirst = math.min(prevFirst, GM.rarityIndex(Config, c.Rarity))
			end
		end
		check(first >= prevFirst, `zone {band}: its commonest plant is never a lower rarity than zone {band - 1}'s (2026-11-19)`)
	end
	check(incomeUp and oddsDown, `zone {band}: rarer plants earn more and have smaller Odds`)
	if band > 1 then
		local prevLow, low = math.huge, math.huge
		for _, c in Config.Critters do
			if c.Band == band - 1 then
				prevLow = math.min(prevLow, c.Income)
			elseif c.Band == band then
				low = math.min(low, c.Income)
			end
		end
		check(low > prevLow, `zone {band}'s commonest plant earns more than zone {band - 1}'s`)
	end
end

----------------------------------------------------------------------
print("Sky Garden open (S17):")
check(#Config.Bands == 20, "20 zones are on the map")
check(Config.Rolls and Config.Rolls.LockedBands and next(Config.Rolls.LockedBands) == nil, "no zone is locked")
check(GM.bandRollable(Config, 7) and GM.bandRollable(Config, 20), "zones 7 and 20 are rollable")
local p7, t7 = GM.rollPool(Config, 7, 22.5)
check(#p7 == 12 and t7 > 0, "zone 7 roll pool has its 12 plants")
check(GM.rollBand(Config, 7) == 7 and GM.rollBand(Config, 99) == 20, "zone 7 rolls Sky Garden; past the end rolls the last zone")
check(GM.rollBand(Config, 0) == 1 and GM.rollBand(Config, -3) == 1 and GM.rollBand(Config, 0 / 0) == 1, "zone 0, negative or NaN rolls zone 1")

local seedState = 987654
local function rng(): number
	seedState = (seedState * 16807) % 2147483647
	return seedState / 2147483647
end
local skyRolls = 0
for _ = 1, 5000 do
	local def = GM.rollCritter(Config, 7, 22.5, rng)
	if def.Band == 7 then
		skyRolls += 1
	end
end
check(skyRolls == 5000, "5000 rolls aimed at zone 7 all give Sky Garden plants")

----------------------------------------------------------------------
print("Zone lines and roll luck:")
local function zoneOfThrow(distance: number): number
	return math.max(1, LM.bandAt(Config.Bands, distance)) -- what LaunchServer does
end
local lineBad = {}
for band = 1, #Config.Bands do
	local start = Config.Bands[band].Start
	local before, at = zoneOfThrow(start - 0.01), zoneOfThrow(start)
	if band > 1 and (before ~= band - 1 or at ~= band) then
		table.insert(lineBad, `line {band}`)
	end
	for _ = 1, 200 do
		local d = GM.rollCritter(Config, zoneOfThrow(start + 0.01), 3, rng)
		if d.Band ~= band then
			table.insert(lineBad, `roll at zone {band}`)
			break
		end
	end
	if band > 1 then
		for _ = 1, 200 do
			local d = GM.rollCritter(Config, zoneOfThrow(start - 0.01), 3, rng)
			if d.Band ~= band - 1 then
				table.insert(lineBad, `roll before zone {band}`)
				break
			end
		end
	end
	-- S21: with Config.Flight.ZoneLuckEnd, a zone starts at the LUCK the zone before ended on
	local ends = Config.Flight.ZoneLuckEnd
	local expected = if Config.Flight.LuckCarries and ends and band > 1 then ends[band - 1]
		elseif Config.Flight.LuckCarries then Config.Flight.LuckStart + (Config.Flight.LuckEnd - Config.Flight.LuckStart) * (band - 1)
		else Config.Flight.LuckStart
	check(math.abs(LM.zoneLuck(Config, start) - expected) < 1e-9, `zone {band} LUCK starts at {expected}`)
end
check(#lineBad == 0, "a throw just before / after each zone line rolls that side's plants" .. (if #lineBad > 0 then ": " .. table.concat(lineBad, ", ") else ""))
check(zoneOfThrow(-5) == 1 and zoneOfThrow(Config.Map.ValleyLength + 500) == #Config.Bands, "short throws roll zone 1, past the valley rolls the last open zone")

local L = Config.Launch
check(GM.rollLuck(Config, 1, false, 1) == 1, "Basic Seed, not Perfect, zone line: luck 1")
check(math.abs(GM.rollLuck(Config, 3, true, 2) - Config.Seeds[3].Luck * L.Perfect.LuckMultiplier * 2) < 1e-9, "roll luck = seed Luck x Perfect x zone LUCK")
check(GM.rollLuck(Config, 2, false, 0 / 0) == Config.Seeds[2].Luck and GM.rollLuck(Config, 2, false, nil :: any) == Config.Seeds[2].Luck, "missing / NaN zone LUCK counts as 1")
check(GM.rollLuck(Config, 999, false, 1) == Config.Seeds[1].Luck, "unknown seed counts as the Basic Seed")
local src = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(string.find(src, "GameMath.rollLuck(Config, ball, perfect, LaunchMath.zoneLuck(Config, distance), if perfect then nil else zone.LuckMultiplier)", 1, true) ~= nil, "LaunchServer rolls with the server's own stopping distance and the meter colour's luck")
check(math.abs(GM.rollLuck(Config, 1, false, 1, 0.7) - 0.7) < 1e-9 and GM.rollLuck(Config, 1, false, 1, 5) == 1, "2026-11-19: below GREAT scales the luck down, never up")

----------------------------------------------------------------------
print("Weights for every seed:")
local maxSeedLuck = 0
for _, s in Config.Seeds do
	maxSeedLuck = math.max(maxSeedLuck, s.Luck)
end
-- S17: zone LUCK carries through all 20 zones, so the strongest setup is the best seed, a
-- Perfect, at the very end of the valley
local strongest = maxSeedLuck * L.Perfect.LuckMultiplier * LM.zoneLuck(Config, Config.Map.ValleyLength)
local weightBad = {}
for seedIndex in Config.Seeds do
	for _, perfect in { false, true } do
		for _, zl in { Config.Flight.LuckStart, (Config.Flight.LuckStart + Config.Flight.LuckEnd) / 2, Config.Flight.LuckEnd } do
			local luck = GM.rollLuck(Config, seedIndex, perfect, zl)
			for band = 1, #Config.Bands do
				local pool, total = GM.rollPool(Config, band, luck)
				local sum = 0
				local zoneCount = 0
				for _, c in Config.Critters do
					if c.Band == band then
						zoneCount += 1
					end
				end
				local ok = #pool == zoneCount and #pool >= 7 and finite(total) and total > 0
				for _, e in pool do
					if not (finite(e.weight) and e.weight > 0) then
						ok = false
					end
					sum += e.weight / total
				end
				if not ok or math.abs(sum - 1) > 1e-9 then
					table.insert(weightBad, `seed {seedIndex} zone {band}`)
				end
			end
		end
	end
end
check(#weightBad == 0, "every seed / Perfect / zone LUCK / zone: a finite weight per plant whose chances add to 1" .. (if #weightBad > 0 then ": " .. table.concat(weightBad, ", ") else ""))
for _, bad in { 0, -4, 0 / 0, math.huge } do
	local pool, total = GM.rollPool(Config, 1, bad)
	local ok = finite(total) and total > 0
	for _, e in pool do
		ok = ok and finite(e.weight)
	end
	check(ok, `luck {bad} still gives finite weights`)
end

local function chances(band: number, luck: number): { [number]: number }
	local pool, total = GM.rollPool(Config, band, luck)
	local out = {}
	for _, e in pool do
		out[GM.rarityIndex(Config, e.def.Rarity)] = e.weight / total
	end
	return out
end

print("More luck, rarer plants:")
local lucks = { 1, 1.5, 2, 3, 5, 7.5, 10, 15, strongest, Config.Rolls.MaxLuck }
table.sort(lucks)
local function tiers(band: number): (number, number)
	local lo, hi = math.huge, 0
	for _, c in Config.Critters do
		if c.Band == band then
			local r = GM.rarityIndex(Config, c.Rarity)
			lo, hi = math.min(lo, r), math.max(hi, r)
		end
	end
	return lo, hi
end
for band = 1, #Config.Bands do
	local commonest, top = tiers(band)
	local monotonic = true
	local prev = chances(band, lucks[1])
	for i = 2, #lucks do
		local cur = chances(band, lucks[i])
		-- chance of "this rarity or better" never drops, for every rarity above the commonest
		for r = commonest + 1, top do
			local a, b = 0, 0
			for k = r, top do
				a += prev[k] or 0
				b += cur[k] or 0
			end
			if b < a - 1e-12 then
				monotonic = false
			end
		end
		prev = cur
	end
	check(monotonic, `zone {band}: chance of each rarity-or-better rises with luck`)
	local low, high = chances(band, 1), chances(band, strongest)
	check(high[top] > low[top] * 3, string.format("zone %d: strongest setup makes the top plant much likelier (1 in %d -> 1 in %d)", band, math.floor(1 / low[top] + 0.5), math.floor(1 / high[top] + 0.5)))
	check(high[top] < Config.Rolls.TopTierMaxChance, string.format("zone %d: top plant stays rare at strongest luck %.1f (%.2f%% < %.0f%%)", band, strongest, high[top] * 100, Config.Rolls.TopTierMaxChance * 100))
	-- playtest 2026-11-18 (Selim: odds "annoying and repetitive"): the flatter StepOdds let the
	-- Uncommon pass the Common at the very strongest luck; every Rare-or-better plant stays below it
	local rarer = 0
	for r, v in high do
		if r >= commonest + 2 then
			rarer = math.max(rarer, v)
		end
	end
	check(high[commonest] > rarer, `zone {band}: the commonest plant is still likelier than any Rare-or-better at strongest luck`)
	check(low[commonest] == math.max(table.unpack((function()
		local t = {}
		for _, v in low do
			table.insert(t, v)
		end
		return t
	end)())), `zone {band}: the commonest plant is the most likely at normal luck`)
end
local capA, capB = chances(1, Config.Rolls.MaxLuck), chances(1, Config.Rolls.MaxLuck * 100)
check(math.abs(capA[7] - capB[7]) < 1e-12, "luck above Config.Rolls.MaxLuck adds nothing")
check(strongest <= Config.Rolls.MaxLuck, `strongest real setup ({strongest}) is within MaxLuck ({Config.Rolls.MaxLuck})`)

-- sampled: the rolls follow the weights (Sunflower Fields, strongest luck)
local counts, n = {}, 60000
for _ = 1, n do
	local def = GM.rollCritter(Config, 1, strongest, rng)
	counts[def.Id] = (counts[def.Id] or 0) + 1
end
local exp = chances(1, strongest)
local sampleOk = true
for _, c in Config.Critters do
	if c.Band == 1 then
		local p = exp[GM.rarityIndex(Config, c.Rarity)]
		local got = (counts[c.Id] or 0) / n
		if math.abs(got - p) > 4 * math.sqrt(p * (1 - p) / n) + 1e-4 then
			sampleOk = false
		end
	end
end
check(sampleOk, "60000 sampled rolls match the weights")
local _, _, oneIn = GM.rollCritter(Config, 1, 1, function()
	return 0
end)
check(finite(oneIn) and oneIn >= 1, "the '1 in X' number is finite and at least 1")

----------------------------------------------------------------------
print("Old saves:")
local legacyBad = {}
for _, c in Config.LegacyCritters do
	local found = GM.critter(Config, c.Id)
	if found ~= c or GM.income(Config, c.Id, nil) ~= c.Income then
		table.insert(legacyBad, c.Id)
	end
	for _, m in Config.Mutations do
		if GM.income(Config, c.Id, m.Id) ~= c.Income * m.Multiplier then
			table.insert(legacyBad, c.Id .. "+" .. m.Id)
		end
	end
end
check(#Config.LegacyCritters == 25 and #legacyBad == 0, "all 25 old critters look up with the same income and mutation multipliers" .. (if #legacyBad > 0 then ": " .. table.concat(legacyBad, ", ") else ""))
-- spot values recorded before S3 (M3 roster)
check(GM.income(Config, "Chick", nil) == 1 and GM.income(Config, "Goat", nil) == 8 and GM.income(Config, "SkyDragon", nil) == 600000, "Chick 1/s, Goat 8/s, Sky Dragon 600000/s as before")
check(GM.rarityIndex(Config, GM.critter(Config, "Phoenix").Rarity) == 6, "old Mythic Phoenix ranks as Mythical")
local legacyRolled = 0
for band = 1, #Config.Bands do
	for _ = 1, 500 do
		local def = GM.rollCritter(Config, band, strongest, rng)
		if def.Shape ~= "Plant" then
			legacyRolled += 1
		end
	end
end
check(legacyRolled == 0, "old critters are never rolled")
check(GM.critter(Config, "NoSuchThing") == nil and GM.income(Config, "NoSuchThing", nil) == 0, "unknown species looks up as nothing and earns 0")
local pd = fs.readFile("src/ServerScriptService/PlayerData.lua")
check(not string.find(pd, "GameMath", 1, true) and not string.find(pd, "Config.Critters", 1, true), "PlayerData loads saved critters without filtering species (old animals are kept)")

print(if failures == 0 then "\nAll S3 roll checks passed." else `\n{failures} S3 roll check(s) FAILED.`)
if failures > 0 then
	error(`{failures} failure(s)`)
end
