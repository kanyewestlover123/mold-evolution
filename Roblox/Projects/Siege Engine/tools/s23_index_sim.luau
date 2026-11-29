-- S23 helper: the pacing player's throws roll real plants (same pool as the server),
-- so we can see when Index counts and zone completions really happen.
-- Usage (from "Projects/Siege Engine"): lune run tools/s23_index_sim.luau [runs]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()
local runs = tonumber(process.args[1]) or 30
local findAt: { [number]: { number } } = {}
local zonesAt: { [number]: { number } } = {}
local completeAt: { [number]: { number } } = {}
for r = 1, runs do
	math.randomseed(r)
	local rng = { NextNumber = function(_) return math.random() end }
	local found: { [string]: boolean } = {}
	local nFound, nZones = 0, 0
	local done: { [number]: boolean } = {}
	Pacing.OnThrow = function(minute: number, band: number, luck: number)
		local pool, total = GM.rollPool(Config, GM.rollBand(Config, band), luck)
		local x = rng:NextNumber() * total
		local pick = pool[#pool].def
		for _, e in pool do
			x -= e.weight
			if x <= 0 then pick = e.def break end
		end
		if not found[pick.Id] then
			found[pick.Id] = true
			nFound += 1
			findAt[nFound] = findAt[nFound] or {}
			table.insert(findAt[nFound], minute)
			for _, b in GM.completedZones(Config, found) do
				if not done[b] then
					done[b] = true
					nZones += 1
					completeAt[b] = completeAt[b] or {}
					table.insert(completeAt[b], minute)
					zonesAt[nZones] = zonesAt[nZones] or {}
					table.insert(zonesAt[nZones], minute)
				end
			end
		end
	end
	Pacing.run(Config, GM, LM, 2600, true)
end
local function med(list: { number }?): string
	if not list then return "never" end
	table.sort(list)
	local share = #list / runs
	local m = list[math.max(1, math.floor(#list / 2))]
	return string.format("%6.0f min (%d%% of runs)", m, math.floor(share * 100))
end
print("Plants found (median minute):")
for _, n in { 8, 15, 25, 35, 50, 60, 80, 100, 120, 140 } do
	print(string.format("  %3d found: %s", n, med(findAt[n])))
end
print("Zones complete (median minute):")
for n = 1, 20 do
	if zonesAt[n] then print(string.format("  %2d zones: %s", n, med(zonesAt[n]))) end
end
print("Each zone completed (median minute):")
for b = 1, #Config.Bands do
	print(string.format("  %-18s %s", Config.Bands[b].Name, med(completeAt[b])))
end
