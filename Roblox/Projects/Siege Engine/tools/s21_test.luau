-- S21 checks outside Studio (Lune): landing and reveal, plus Selim's four asks
-- (big numbers, big luck, zone emojis, bigger gardens and bigger, brighter plants).
-- Usage (from "Projects/Siege Engine"): lune run tools/s21_test.luau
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
local Format = load("src/ReplicatedStorage/Format.lua")
local PM = load("src/ReplicatedStorage/PlantModels.lua")
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()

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
print("Big LUCK (Selim: zone 20 capped at 41X):")
local ends = Config.Flight.ZoneLuckEnd
check(ends and #ends == #Config.Bands, "one LUCK end per zone")
local rising = true
for i = 2, #ends do
	if ends[i] <= ends[i - 1] then
		rising = false
	end
end
check(rising, "each zone ends on more LUCK than the one before")
check(ends[#ends] >= 1000, `zone 20 ends at {Format.commas(ends[#ends])}X (at least 1,000X)`)
check(ends[1] == 3 and ends[2] == 5, "Sunflower Fields and Berry Forest feel exactly as before (3X, 5X)")
local smooth, last = true, 0
for d = 0, Config.Map.ValleyLength, 10 do
	local l = LM.zoneLuck(Config, d)
	if l < last - 1e-9 then
		smooth = false
	end
	last = l
end
check(smooth, "LUCK never drops along the whole valley (no jump down at a zone line)")
for b = 2, #Config.Bands do
	local at = LM.zoneLuck(Config, Config.Bands[b].Start)
	if math.abs(at - ends[b - 1]) > 1e-6 then
		smooth = false
	end
end
check(smooth, "every zone starts on the LUCK the zone before ended on")
check(LM.zoneLuckEnd(Config, 20) == ends[20], "LaunchMath.zoneLuckEnd reads the table")
local strongest = 300 * Config.Launch.Perfect.LuckMultiplier * ends[#ends]
check(strongest <= Config.Rolls.MaxLuck, `the strongest real luck ({Format.short(strongest)}) fits under MaxLuck`)
check(math.abs(GM.luckStep(Config, 1, 100) - 100 ^ 0.105) < 1e-9, "a 100x Luck Throw is exactly as strong as before S21 (BoostPower)")
check(math.abs(GM.luckStep(Config, 8, 1) - 8 ^ Config.Rolls.LuckPower) < 1e-9, "zone/seed luck uses LuckPower")

----------------------------------------------------------------------
print("Big money (Selim: TFFA is in the Sx after 2 hours):")
local base = {}
for _, c in Config.Critters do
	if c.Rarity and (base[c.Band] == nil or c.Odds > base[c.Band].Odds) then
		base[c.Band] = c
	end
end
local suffixPerZone = true
for b = 9, #Config.Bands do
	local r = base[b].Income / base[b - 1].Income
	if math.abs(r - 1000) > 1e-6 then
		suffixPerZone = false
	end
end
check(suffixPerZone, "from Autumn Orchard on, every zone's plants earn the next number suffix (x1,000)")
check(base[1].Income == 1 and base[2].Income == 10, "the first two zones earn what they always did")
local ladderOk = true
-- which plants are new (2026-11-18), read from Config.lua's own line notes
local newPlant = {}
for line in fs.readFile("src/ReplicatedStorage/Config.lua"):gmatch("[^\n]+") do
	local id = line:match('^\t{ Id = "(%w+)", Name = "[^"]+", Band = %d+')
	if id and line:find("2026-11-18 new (on top)", 1, true) then
		newPlant[id] = "top"
	elseif id and line:find("2026-11-18 new (in between)", 1, true) then
		newPlant[id] = "between"
	end
end
for b = 1, #Config.Bands do
	local list = {}
	for _, c in Config.Critters do
		if c.Band == b then
			table.insert(list, c)
		end
	end
	table.sort(list, function(a, c)
		return a.Odds > c.Odds
	end)
	-- 2026-11-18/19 more plants: today's 7 plants keep x1, 2, 4, 8, 20, 50, 150 (a Secret plant
	-- may earn more so it stays its zone's best); a new in-between plant earns between its
	-- neighbours; a new top plant x1.4 the one below; the best stays under x1,000
	local old = 0
	for i, c in list do
		local isNew = newPlant[c.Id]
		if not isNew then
			old += 1
			local want = ({ 1, 2, 4, 8, 20, 50, 150 })[old] * list[1].Income
			local okOld = math.abs(c.Income - want) <= want * 1e-9 or (c.Rarity == "Secret" and c.Income > want)
			if not okOld then
				ladderOk = false
			end
		elseif isNew == "top" then
			if math.abs(c.Income / list[i - 1].Income - 1.4) > 0.05 then
				ladderOk = false
			end
		elseif not (c.Income > list[i - 1].Income and c.Income < list[i + 1].Income) then
			ladderOk = false
		end
		if i > 1 and c.Income <= list[i - 1].Income then
			ladderOk = false
		end
	end
	if list[#list].Income >= 1000 * list[1].Income then
		ladderOk = false
	end
end
check(ladderOk, "inside every zone: today's plants keep x1, 2, 4, 8, 20, 50, 150, new ones fit between or x1.4 on top, best < x1,000")
local top = 0
for _, c in Config.Critters do
	top = math.max(top, c.Income)
end
check(string.match(Format.short(top), "%a+$") ~= nil and not string.find(Format.short(top), "e", 1, true), `the richest plant shows as {Format.money(top)}/s (a real suffix, never 1e+49)`)
check(Format.short(1e21) == "1Sx" and Format.short(2.5e36) == "2.5Ud", "Format has suffixes past Dc (1Sx, 2.5Ud)")
local pricesUp = true
for _, list in { Config.Seeds, Config.CrankStations } do
	for i = 2, #list do
		if list[i].Price <= list[i - 1].Price then
			pricesUp = false
		end
	end
end
check(pricesUp, "every seed and trainer costs more than the one before")
-- S22: the start is slower (Selim), so the same money comes later: Qi by 3 hours (S21: 2 hours)
local _, log = Pacing.run(Config, GM, LM, 180, false)
local lastLine = log[#log] or ""
local perSecond = tonumber(string.match(lastLine, "%$([%d%.e%+]+)/s")) or 0
check(perSecond >= 1e18, `after 3 hours the pretend player earns {Format.money(perSecond)}/s (Qi or more)`)

----------------------------------------------------------------------
print("Reveal levels (0 quick ... 5 Secret):")
local secret, common, impossibleNonSecret
for _, c in Config.Critters do
	if c.Rarity == "Secret" then
		secret = c
	end
end
for _, c in Config.Critters do
	if c.Band == 20 and GM.rarityStep(Config, c) == 0 then
		common = c
	end
	if c.Band == 20 and GM.rarityStep(Config, c) == 5 then
		impossibleNonSecret = c
	end
end
check(GM.drama(Config, 8, secret.Rarity, GM.rarityStep(Config, secret)) == 5, "a Secret plant gets the top reveal (5)")
check(GM.drama(Config, 0, secret.Rarity, GM.rarityStep(Config, secret)) == 5, "...even with no luck label")
check(GM.drama(Config, 7, impossibleNonSecret.Rarity, GM.rarityStep(Config, impossibleNonSecret)) == 4, "IMPOSSIBLE! luck on a non-Secret plant stays at 4 (honest: 5 means Secret)")
check(GM.drama(Config, 0, common.Rarity, GM.rarityStep(Config, common)) == 0, "zone 20's commonest plant is still a quick reveal")
local longer = true
for d = 1, 5 do
	if GM.growthTimes(Config, d).walkEnd <= GM.growthTimes(Config, d - 1).walkEnd then
		longer = false
	end
end
check(longer, "each reveal level lasts longer than the one below (server and phone share growthTimes)")
check(GM.growthTimes(Config, 5).card - GM.growthTimes(Config, 0).card >= 4, "a Secret build-up is clearly longer than a common one")
check(Config.RevealArt.Payoff.Shake[0] == 0, "no camera shake on an ordinary result")
local tablesOk = true
for _, t in { Config.RevealArt.Payoff.EdgeStrength, Config.RevealArt.Payoff.NamePop, Config.RevealArt.Payoff.FlashFrom, Config.RevealArt.Payoff.FlashSeconds, Config.RevealArt.Payoff.Shake, Config.RevealJuice.StarStrength, Config.RevealJuice.Cubes, Config.RevealJuice.Glints, Config.RevealJuice.Confetti, Config.RevealJuice.RayStrength, Config.RevealLevels.CrackGlow, Config.RevealLevels.CrackRays, Config.RevealLevels.CrackWiden } do
	for d = 0, 5 do
		if t[d] == nil then
			tablesOk = false
		end
	end
end
check(tablesOk and #Config.Hype.RevealBurst >= 6 and #Config.Hype.RevealLines >= 6, "every per-level table has levels 0 to 5")
check(Config.RevealLevels.CrackGlow[0] == 0 and Config.RevealLevels.CrackGlow[5] == 1, "the crack only glows for real rare results, brightest for Secret")
local sigSrc = fs.readFile("src/ReplicatedStorage/RevealSignature.lua")
local sigOk = true
for _, r in { "Cosmic", "Celestial", "Eternal", "Infinite", "Secret" } do
	local e = Config.RevealSignatures[r]
	if not (e and string.find(sigSrc, "players." .. e.Kind .. " = function", 1, true)) then
		sigOk = false
		print("     missing signature for " .. r)
	end
end
check(sigOk, "each of the 5 hidden tiers has its own signature effect")
local uiSrc = fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua")
check(string.find(uiSrc, "RevealSignature.play(Config, def.Rarity", 1, true) ~= nil, "the reveal plays the signature for the plant's real rarity")
check(string.find(uiSrc, "G.Crack:Lerp(rarityColor, crackGlow)", 1, true) ~= nil, "the crack is coloured by the plant's real rarity (no fake-outs)")

----------------------------------------------------------------------
print("Server beams and the Lucky Aura:")
local LA = Config.LuckyAura
check(LA.Enabled and LA.Seconds == 120 and LA.Luck > 1, "Lucky Aura: 2 minutes of extra luck")
check(GM.luckyAura(Config, 10, 20) == LA.Luck and GM.luckyAura(Config, 20, 20) == 1 and GM.luckyAura(Config, 10, nil) == 1, "it's on until it ends, then off")
check(GM.luckyAuraEnds(Config, 100, 0) == 220 and GM.luckyAuraEnds(Config, 150, 220) == 270 and GM.luckyAuraEnds(Config, 150, 400) == 400, "a second Secret restarts the 2 minutes; it never stacks")
check(GM.startsLuckyAura(Config, secret) and not GM.startsLuckyAura(Config, impossibleNonSecret), "only Secret plants start it")
local monSrc = fs.readFile("src/ServerScriptService/MonetizationServer.lua")
check(string.find(monSrc, "boost *= GameMath.luckyAura(Config, now(), Workspace:GetAttribute(\"LuckyAuraEnds\")", 1, true) ~= nil, "the server adds the aura to every throw's luck (decided at the throw)")
local critSrc = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(string.find(critSrc, "FireAllClients(\"Beam\"", 1, true) ~= nil and string.find(critSrc, "drama >= RS.BeamFrom", 1, true) ~= nil, "big reveals send a beam to everyone")
check(string.find(critSrc, "FireAllClients(\"LuckyAura\"", 1, true) ~= nil and string.find(critSrc, "SetAttribute(\"LuckyAuraEnds\"", 1, true) ~= nil, "a Secret plant starts the aura on the server")
local socialSrc = fs.readFile("src/StarterPlayerScripts/RevealSocial.client.lua")
check(string.find(socialSrc, "action == \"Beam\"", 1, true) and string.find(socialSrc, "action == \"LuckyAura\"", 1, true) and string.find(socialSrc, "DisplaySystemMessage", 1, true), "every phone draws the beam, the aura and the chat line")
local function notPurple(c: any): boolean
	local h, s = c:ToHSV()
	return s < 0.25 or h < 0.7 or h > 0.92
end
check(notPurple(LA.Color) and notPurple(Config.RevealSocial.ChatColor), "the new UI colours aren't purple")

----------------------------------------------------------------------
print("Tiered landing:")
local tiers = Config.LandingImpact.Tiers
local tierOk = tiers[1].From == 1
for i = 2, #tiers do
	if tiers[i].From <= tiers[i - 1].From or (tiers[i].Cubes or 0) < (tiers[i - 1].Cubes or 0) then
		tierOk = false
	end
end
check(tierOk and tiers[#tiers].From <= #Config.Seeds, "seeds hit harder the better they are (puff -> crater -> shockwave)")
check((tiers[1].Shake or 0) == 0, "the starting seeds never shake the camera")

----------------------------------------------------------------------
print("Zone emojis (Selim):")
local emojiOk = true
for i, b in Config.Bands do
	if typeof(b.Emoji) ~= "string" or b.Emoji == "" or GM.zoneTitle(Config, i) ~= b.Emoji .. " " .. b.Name then
		emojiOk = false
	end
end
check(emojiOk, "every zone has an emoji and GameMath.zoneTitle puts it before the name")
check(GM.zoneTitle(Config, 1, true) == "🌻 SUNFLOWER FIELDS", "zoneTitle upper: 🌻 SUNFLOWER FIELDS")
local shown = 0
for _, p in { "src/StarterPlayerScripts/LaunchClient.client.lua", "src/StarterPlayerScripts/ZoneDiscovery.client.lua", "src/StarterPlayerScripts/ZoneMap.client.lua", "src/ServerScriptService/MapBuilder.lua", "src/ReplicatedStorage/ProgressPresentation.lua", "src/StarterPlayerScripts/StoreUi.client.lua" } do
	if string.find(fs.readFile(p), "Emoji", 1, true) then
		shown += 1
	end
end
check(shown == 6, `the emoji shows in the flight, discovery, Zone Map, valley signs, Index and Store ({shown}/6)`)
check(Config.ZoneGates.StampSize < 0.75 and Config.ZoneDiscovery.NameSize < 0.13 and Config.Map.BandLabelWidth < 28, "zone names are smaller than before")

----------------------------------------------------------------------
print("Bigger gardens, bigger and brighter plants (Selim):")
local G, A = Config.Garden, Config.GardenArt
local half = (Config.Map.PenSize - 2) / 2
local fits = true
local boxes = G.Columns * G.Rows
for slot = 1, boxes do
	local x, z = GM.gardenSlotOffset(Config, slot)
	if math.abs(x) + A.BoxWidth / 2 > half or math.abs(z) + A.BoxWidth / 2 > half then
		fits = false
	end
end
check(fits, `all {boxes} planter boxes fit inside the {Config.Map.PenSize}-stud garden`)
check(G.ColumnSpacing >= A.BoxWidth + 1 and G.RowSpacing >= A.BoxWidth + 1, "boxes never touch")
check(Config.Map.PenSize >= 55 and Config.Map.PenSize <= Config.Map.PlotWidth - 12, "the garden is much bigger (was 34) and still fits its plot")
local same, bigger, ordered = true, true, true
local sum, n = 0, 0
for _, c in Config.Critters do
	for _, mid in { "", "Rainbow", "Golden", "Giant" } do
		local mut = GM.mutation(Config, mid)
		for _, wid in { "", "Wet", "Radiant" } do -- 2026-11-18: weather mutations have a size too
			local w = GM.mutation(Config, wid)
			if math.abs(PM.scale(Config, c, mut, 1.6, w) - GM.plantScale(Config, c, mut, 1.6, w)) > 1e-9 then
				same = false
			end
		end
	end
	local garden = GM.plantScale(Config, c, nil, Config.PlantSize.Garden)
	sum += garden / c.Size
	n += 1
	for _, o in Config.Critters do
		if o.Band == c.Band and GM.rarityStep(Config, o) > GM.rarityStep(Config, c) and GM.plantScale(Config, o) < GM.plantScale(Config, c) then
			ordered = false
		end
	end
end
check(same, "PlantModels and GameMath agree on every plant's size")
check(sum / n >= 1.8, string.format("garden plants are %.2fx bigger on average than before S21", sum / n))
check(ordered, "a rarer plant is never smaller than a commoner one in its zone")
local rb = GM.plantScale(Config, Config.Critters[1], GM.mutation(Config, "Rainbow"))
check(rb >= GM.plantScale(Config, Config.Critters[1]) * 1.3, "a Rainbow plant is clearly bigger")
check(Config.PlantSize.Vivid > 0 and Config.PlantSize.Vivid <= 0.4, "plants get a vivid colour pass (not blown out)")

-- live-check fixes
check(Config.PlantSize.GardenMaxWidth and Config.PlantSize.GardenMaxWidth >= Config.Garden.ColumnSpacing, "garden plants have a width limit (no plant swallows its neighbours)")
-- 2026-11-18 HUGE MUTANTS (Selim picked 3x-5x): the soft cap no longer eats a mutation's size
local hugeOk, maxScale = true, 0
for _, c in Config.Critters do
	for _, m in Config.Mutations do
		for _, extra in { 1, Config.PlantSize.Garden } do
			local plain = GM.plantScale(Config, c, nil, extra)
			local got = GM.plantScale(Config, c, m, extra)
			maxScale = math.max(maxScale, GM.plantScale(Config, c, m, extra, GM.mutation(Config, "Radiant")))
			if got <= Config.PlantSize.HugeCap and math.abs(got / plain - m.Scale) > 1e-9 then
				hugeOk = false
			end
			if m.Scale < 3 or m.Scale > 5 then
				hugeOk = false
			end
		end
	end
end
check(hugeOk, "every mutation is 3x-5x, and a mutated plant is exactly that much bigger than without it (below HugeCap)")
check(maxScale < 16, string.format("even the biggest double-mutated garden plant stays sane (%.1f)", maxScale))
check((Config.RevealSocial.BeamLift or 0) > 0, "seen from close by, the sky beam starts above the plant")
check((Config.LandingImpact.BounceMark or 0) > 0, "bounces leave a dirt scuff")

if failures > 0 then
	error(`{failures} S21 check(s) FAILED.`)
end
print("All S21 checks passed.")
