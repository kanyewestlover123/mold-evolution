-- 2026-11-19 checks outside Studio (Lune): the money fix and the forgiving throw.
--   * Selim's friend: "a plant that pays 70k and one that pays 2.5m in the same garden, and
--     the 2.5m one isn't a high rarity" (Snowbell Sprite, zone 5, and Pepper Peppy, zone 6,
--     were both Uncommon). Fix (Selim's pick): zones 3-7 start one rarity higher each, no zone
--     starts lower than the one before, top plants x1.4, and every plant shows its zone.
--   * Selim: "non-Perfect throws are too unforgiving ... Perfect is for max luck, not max
--     distance" and "anything below a GREAT should decrease distance and luck, not by a HUGE margin".
-- Usage (from "Projects/Siege Engine"):  lune run tools/money_throw_fix_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")

local failures = 0
local function check(ok: any, text: string)
	print((if ok then "  ok   " else "  FAIL ") .. text)
	if not ok then
		failures += 1
	end
end

print("The friend's two plants:")
local snow, pepper = GM.critter(Config, "SnowbellSprite"), GM.critter(Config, "PepperPeppy")
check(
	snow and pepper and snow.Rarity ~= pepper.Rarity,
	`Snowbell Sprite and Pepper Peppy no longer share a rarity ({snow and snow.Rarity}, {pepper and pepper.Rarity})`
)
check(
	GM.rarityIndex(Config, pepper.Rarity) > GM.rarityIndex(Config, snow.Rarity),
	"the one that pays more is the rarer colour"
)

print("Zone starts:")
local function firstOf(band: number): number
	local lo = math.huge
	for _, c in Config.Critters do
		if c.Band == band then
			lo = math.min(lo, GM.rarityIndex(Config, c.Rarity))
		end
	end
	return lo
end
local want = { 1, 1, 2, 3, 4, 5, 6 }
for band = 1, 7 do
	check(firstOf(band) == want[band], `zone {band} starts at {Config.Rarities[want[band]].Id}`)
end
local never = true
for band = 2, 20 do
	never = never and firstOf(band) >= firstOf(band - 1)
end
check(never, "no zone's commonest plant is a lower rarity than the zone before's")

print("Money inside a zone:")
local spread = true
for band = 1, 20 do
	local lo, hi = math.huge, 0
	for _, c in Config.Critters do
		if c.Band == band then
			lo, hi = math.min(lo, c.Income), math.max(hi, c.Income)
		end
	end
	spread = spread and hi < 1000 * lo
end
check(spread, "every zone's best plant earns under 1,000x its commonest (no huge overlaps)")

print("Every plant shows its zone:")
local ZT = Config.ZoneTag
check(ZT and ZT.Garden and ZT.MyPlants and ZT.Reveal and ZT.BonusCard, "Config.ZoneTag is on everywhere")
local text, color = GM.zoneTag(Config, pepper)
check(
	text == GM.zoneTitle(Config, 6) and color == Config.Bands[6].Label,
	`Pepper Peppy says "{text}" in zone 6's colour`
)
check(GM.zoneTag(Config, nil) == "" and GM.zoneTag(Config, { Band = 99 }) == "", "no zone, no words")
local pen = fs.readFile("src/StarterPlayerScripts/PenClient.client.lua")
local cui = fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua")
check(
	pen:find("weather or mutation, def)", 1, true) and pen:find('z.Name = "Zone"', 1, true),
	"the garden $/s tag gets a zone line"
)
local _, uses = cui:gsub("GameMath.zoneTag%(Config", "")
check(uses == 3, `My Plants rows, the reveal and the bonus card show the zone ({uses} of 3)`)

print("The throw:")
local L = Config.Launch
local great = L.Zones[#L.Zones]
check(
	great.Name == "Green" and great.Power == 0.95 and great.LuckMultiplier == 1 and L.Perfect.Power == great.Power,
	"GREAT! and PERFECT! both go the full range (GREAT's old 95%)"
)
check(L.Perfect.LuckMultiplier > 1, "PERFECT! is the luck shot")
local gentle = true
for _, z in L.Zones do
	gentle = gentle and z.Power >= 0.79 * great.Power and z.LuckMultiplier >= 0.7
end
check(gentle, "below GREAT loses at most 20% distance and 30% luck (was down to 30% distance)")
check(
	math.abs(GM.rollLuck(Config, 1, false, 2, L.Zones[1].LuckMultiplier) - 2 * L.Zones[1].LuckMultiplier) < 1e-9,
	"a WEAK throw's luck is scaled by its LuckMultiplier"
)
local client = fs.readFile("src/StarterPlayerScripts/LaunchClient.client.lua")
check(
	client:find("L.PerfectLuckText", 1, true) ~= nil and L.PowerText == false,
	'a Perfect shows "x1.5 LUCK", not "+N POWER"'
)

if failures > 0 then
	error(`{failures} money / throw check(s) FAILED`)
end
print("All money / throw checks passed.")
