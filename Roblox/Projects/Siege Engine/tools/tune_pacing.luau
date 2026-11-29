-- S22 helper: runs the pretend player with some Config numbers changed, without
-- editing Config.lua. Prints the minute each zone is first reached, one per line.
-- Usage (from "Projects/Siege Engine"):
--   lune run tools/tune_pacing.luau '{"Crank.XpBase":10,"CrankStations.2.Price":400}' [minutes]
-- Keys are dotted paths into Config (numbers index lists).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()
Pacing.Format = load("src/ReplicatedStorage/Format.lua")
local overrides = serde.decode("json", process.args[1] or "{}")
for path, value in overrides do
	local node = Config
	local parts = string.split(path, ".")
	for i = 1, #parts - 1 do
		local k = tonumber(parts[i]) or parts[i]
		node = node[k]
	end
	local last = parts[#parts]
	node[tonumber(last) or last] = value
end
local minutes = tonumber(process.args[2]) or 3000
local reach, log, stats = Pacing.run(Config, GM, LM, minutes, process.args[3] ~= "log")
for b = 2, #Config.Bands do
	print(string.format("%d %.2f", b, reach[b] or -1))
end
local early, earlyWorst = Pacing.levelGaps(stats, 0, 15)
local _, lateWorst = Pacing.levelGaps(stats, 15, reach[#Config.Bands] or minutes)
print(string.format("gaps %.1f %.1f %.1f", early, earlyWorst, lateWorst))
if process.args[3] == "log" then
	for _, l in log do
		print(l)
	end
end
