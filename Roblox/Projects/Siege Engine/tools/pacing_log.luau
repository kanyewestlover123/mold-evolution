-- S21 helper: prints the pretend player's whole run (buys, zones, money).
-- Usage (from "Projects/Siege Engine"): lune run tools/pacing_log.luau [minutes]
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
local minutes = tonumber(process.args[1]) or 2600
local _, log = Pacing.run(Config, GM, LM, minutes, false)
for _, l in log do
	print(l)
end
