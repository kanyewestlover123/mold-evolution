-- S22 checks outside Studio (Lune): hub, training and garden, plus Selim's asks
-- from the S21 playtest (slower climb per zone, pricey garden, 8 -> 18 plants,
-- roaming plants, sent home after a throw, 3D plants, better training throw).
-- Usage (from "Projects/Siege Engine"): lune run tools/s22_test.luau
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
local WorldArtData = load("src/ReplicatedStorage/WorldArtData.lua")
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()
Pacing.Format = Format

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
print("Pacing (Selim: zone 1 in a minute or two, then ~4 min, ~7 min, ... per zone):")
local reach, log = Pacing.run(Config, GM, LM, 4000, false)
check(reach[2] and reach[2] >= 0.75 and reach[2] <= 2.25, string.format("leave zone 1 after %.1f min (1-2)", reach[2] or -1))
local stay2 = (reach[3] or 0) - (reach[2] or 0)
local stay3 = (reach[4] or 0) - (reach[3] or 0)
check(stay2 >= 2.5 and stay2 <= 6, string.format("about 4 min in zone 2 (%.1f)", stay2))
check(stay3 >= 3 and stay3 <= 6, string.format("about 4 min in zone 3 (%.1f)", stay3)) -- 2026-11-18 economy: was about 7 (5-10), Selim picked zones a bit sooner
local growing = true
for b = 3, 12 do
	local a = (reach[b] or 0) - (reach[b - 1] or 0)
	local c = (reach[b + 1] or 0) - (reach[b] or 0)
	if c < a * 0.75 then -- the pretend player buys in steps, so allow a small dip
		growing = false
	end
end
check(growing, "no zone is much quicker than the one before (zones 2-13)")
check(reach[20] ~= nil, string.format("zone 20 still reachable (%.0f min)", reach[20] or -1))

----------------------------------------------------------------------
print("Garden (Selim: start 8, max 18, expansion one of the pricier things):")
local P = Config.Pen
check(P.StartSlots == 8, "start with 8 plants")
check(P.MaxSlots == 18, "garden maxes out at 18 plants")
local buys = math.ceil((P.MaxSlots - P.StartSlots) / P.ExpandSlots)
check(P.ExpandPrices and #P.ExpandPrices >= buys, string.format("a price for each of the %d expansions", buys))
local rising = true
for i = 2, #(P.ExpandPrices or {}) do
	if P.ExpandPrices[i] <= P.ExpandPrices[i - 1] then
		rising = false
	end
end
check(rising, "each expansion costs more than the last")
check(GM.expandPrice(Config, 0) == P.ExpandPrices[1], "first expansion price comes from the list")
check(GM.expandPrice(Config, 99) == P.ExpandPrices[#P.ExpandPrices], "past the list, the last price stays")
local maxedAt
for _, line in log do
	local minute, size = line:match("^%s*([%d%.]+) min  expands the garden to (%d+)")
	if minute and tonumber(size) == P.MaxSlots then
		maxedAt = tonumber(minute)
	end
end
check(maxedAt == nil or maxedAt >= 60, string.format("a normal run can't max the garden in under an hour (maxed at %s)", if maxedAt then string.format("%.0f min", maxedAt) else "never in the test run"))
check(Config.Monetization.ExtraSlots ~= nil, "Extra Garden Slots pass still exists (adds on top of 18)")

----------------------------------------------------------------------
print("Roaming, sent home, 3D plants:")
local GA = Config.GardenArt
check(GA.RoamWholeGarden == true and GA.WanderSpeed > 0, "plants wander the whole garden")
check(Config.PlantIdle.DanceSeconds < Config.PlantIdle.DanceCycle, "plants dance only part of the time")
check(Config.Launch.SendHomeAfterThrow == true, "players go back to their garden after a throw")
check(Config.PlantsPanel.Portrait3D == true, "the Plants panel shows 3D plants")

----------------------------------------------------------------------
print("Training:")
local T = Config.Training
check(T.CritChance > 0 and T.CritChance < 0.2, "crit reps are rare")
check(T.CritMultiplier > 1, "crit reps give more XP")
check(T.MilestoneEvery >= 10, "milestone level every " .. T.MilestoneEvery)
check(Config.TrainerArt.SeedSize < 2.3, "the thrown object no longer hides the dummy")
local allArt = true
for i = 1, #Config.CrankStations do
	local art = WorldArtData["TrainerSeed" .. i]
	local core = false
	for _, piece in art or {} do
		if piece.n == "SeedCore" then
			core = true
		end
		if piece.n:sub(1, 4) ~= "Seed" then
			allArt = false
		end
	end
	if not core then
		allArt = false
		print("    trainer " .. i .. " has no thrown object with a SeedCore")
	end
end
check(allArt, string.format("every trainer (%d) has its own thrown object", #Config.CrankStations))
local mapSrc = fs.readFile("src/ServerScriptService/MapBuilder.lua")
check(mapSrc:find('math.clamp(index, 1, 15)', 1, true) ~= nil, "MapBuilder uses all 15 thrown objects")

----------------------------------------------------------------------
print("Hub and garden extras:")
local H = Config.HubLife
check(H and H.Enabled, "hub life on")
check(#H.Windmills >= 2, "windmills placed")
check(H.Swoop and H.Swoop.Enabled, "first-join swoop on")
check(Config.Podium and Config.Podium.Enabled and #Config.Podium.Metals == 3, "podium with gold, silver and bronze")
local hasBoard = false
for _, def in Config.Leaderboards do
	if def.Id == Config.Podium.Board then
		hasBoard = true
	end
end
check(hasBoard, "podium follows a real leaderboard")
check(Config.GardenShow and Config.GardenShow.Showcase, "garden showcase configured")
for _, f in { "src/StarterPlayerScripts/HubLife.client.lua", "src/StarterPlayerScripts/GardenShow.client.lua", "src/ServerScriptService/PodiumServer.lua" } do
	check(fs.isFile(f), f .. " exists")
end

print("")
if failures > 0 then
	error(failures .. " S22 check(s) FAILED")
end
print("PASS all S22 checks")
