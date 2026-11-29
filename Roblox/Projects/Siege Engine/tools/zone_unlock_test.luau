-- 2026-11-19 checks outside Studio (Lune): DEEPER INTO A ZONE OPENS RARER PLANTS
-- (Selim: "like TFFA, further into a zone unlocks more of its animals, not disclosed").
-- Usage (from "Projects/Siege Engine"):  lune run tools/zone_unlock_test.luau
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

local failures = 0
local function check(ok: any, text: string)
	print((if ok then "  ok   " else "  FAIL ") .. text)
	if not ok then
		failures += 1
	end
end

local U = Config.ZoneUnlock
print("Config:")
check(U and U.Enabled == true, "Config.ZoneUnlock is on")
check(
	U and U.OpenAtStart > 0 and U.OpenAtStart < 1 and U.AllOpenAt > 0 and U.AllOpenAt <= 1,
	"OpenAtStart and AllOpenAt are shares of a zone"
)
check(
	typeof(GM.openSteps) == "function" and typeof(LM.zoneDepth) == "function",
	"GameMath.openSteps and LaunchMath.zoneDepth exist"
)

print("How far into a zone:")
local b5 = Config.Bands[5]
local b5End = LM.bandEnd(Config.Bands, 5, Config.Map.ValleyLength)
check(LM.zoneDepth(Config, b5.Start) == 0, "a zone's first stud is depth 0")
check(math.abs(LM.zoneDepth(Config, (b5.Start + b5End) / 2) - 0.5) < 1e-6, "its middle is depth 0.5")
check(LM.zoneDepth(Config, b5End - 0.001) > 0.99, "its last stud is depth ~1")

print("Which plants are open:")
check(GM.openSteps(Config, 1, 0) == 3, "a 7-plant zone opens its 4 commonest at the start")
check(GM.openSteps(Config, 10, 0) == 7, "a 15-plant zone opens its 8 commonest at the start")
check(
	GM.openSteps(Config, 1, U.AllOpenAt) == 6 and GM.openSteps(Config, 20, U.AllOpenAt) == 14,
	"every plant is open from AllOpenAt"
)
check(GM.openSteps(Config, 20, 1) == 14, "...and at the zone's end")
check(GM.openSteps(Config, 3, nil) == math.huge, "no depth (packs, shown odds) = every plant")
local rising = true
for band = 1, 20 do
	local last = -1
	for i = 0, 100 do
		local top = GM.openSteps(Config, band, i / 100)
		rising = rising and top >= last
		last = top
	end
end
check(rising, "deeper never closes a plant (every zone)")
-- evenly: in a 15-plant zone, a new plant every (AllOpenAt / 7) of the zone
check(
	GM.openSteps(Config, 10, U.AllOpenAt / 7 * 3 + 1e-6) == 10,
	"15-plant zone: 3/7 of the way to AllOpenAt opens 3 more"
)

print("The roll:")
local pool0 = GM.rollPool(Config, 10, 1, nil, nil, 0)
local pool1 = GM.rollPool(Config, 10, 1, nil, nil, 1)
local poolAll = GM.rollPool(Config, 10, 1)
check(
	#pool0 == 8 and #pool1 == 15 and #poolAll == 15,
	`zone 10 pool: 8 plants at the start, 15 deep in, 15 with no depth ({#pool0}, {#pool1}, {#poolAll})`
)
local seed = 7
local function rng(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local lockedSeen, openSeen = 0, 0
local strongest = 4.5e6
for _ = 1, 3000 do
	local def = GM.rollCritter(Config, 20, strongest, rng, 100, nil, nil, 0)
	local step = GM.rarityIndex(Config, def.Rarity) - GM.rarityIndex(Config, GM.commonestPlant(Config, 20).Rarity)
	if step > 7 then
		lockedSeen += 1
	else
		openSeen += 1
	end
end
check(
	lockedSeen == 0 and openSeen == 3000,
	`huge luck at zone 20's start never grows a locked plant ({lockedSeen} of 3000)`
)
local secret = 0
for _ = 1, 3000 do
	local def = GM.rollCritter(Config, 20, strongest, rng, 100, nil, nil, 0.99)
	if GM.rarityIndex(Config, def.Rarity) >= GM.rarityIndex(Config, "Omega") then
		secret += 1
	end
end
check(secret > 0, `deep in zone 20 the rarest plants can grow ({secret} of 3000 at huge luck)`)
local first = GM.rollCritter(Config, 1, 1, rng, nil, 1, nil, 0)
check(first ~= nil and first.Band == 1, "a new player's first (Starter Throw) roll at a zone start still works")
local moved = GM.rollCritter(Config, 99, 1, rng, nil, nil, nil, 0)
check(moved ~= nil and moved.Band == 20, "a roll past the last zone still works")
Config.ZoneUnlock.Enabled = false
check(#GM.rollPool(Config, 10, 1, nil, nil, 0) == 15, "ZoneUnlock.Enabled = false: every plant everywhere")
Config.ZoneUnlock.Enabled = true

print("Server wiring:")
local launch = fs.readFile("src/ServerScriptService/LaunchServer.lua")
local critter = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(
	launch:find("depth = LaunchMath.zoneDepth(Config, shot.distance)", 1, true) ~= nil,
	"the throw sends how far into the zone it landed"
)
check(
	critter:find("GameMath.rollCritter(Config, opts.band, opts.luck, roll, boost, shots, streak, opts.depth)", 1, true)
		~= nil,
	"the roll uses it"
)
local _, throwUses = critter:gsub("depth = castle.depth", "")
check(throwUses == 2, "the throw's plant and its +1 Seed plants use it")
check(
	critter:find('source = source or "Pack"', 1, true) ~= nil
		and not critter:find("depth = castle.depth, luck = luck, boost = 1", 1, true),
	"Seed Packs don't (whole zone)"
)
local pacing = fs.readFile("tools/pacing.luau")
check(
	pacing:find("LM.zoneDepth(cfg, distance)", 1, true) ~= nil,
	"the pretend player (tools/pacing.luau) rolls the same way"
)

if failures > 0 then
	error(`{failures} zone unlock check(s) FAILED`)
end
print("All zone unlock checks passed.")
