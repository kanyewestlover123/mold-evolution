-- Runs MapBuilder outside Studio with Lune, checks the result, and bakes it into a place file.
-- Usage (from the "Projects/Siege Engine" folder):
--   lune run tools/bake.luau <input.rbxl> <output.rbxl>
-- The input is the place Rojo builds from default.project.json (scripts only).

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local input = process.args[1] or "build/scripts.rbxl"
local output = process.args[2] or "SiegeEngine.rbxl"

-- Roblox types the game code expects as globals
local env = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Enum = roblox.Enum,
	Font = roblox.Font,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
}

local function loadModule(path: string): any
	local source = fs.readFile(path)
	local fn = luau.load(source, { debugName = path, environment = env })
	return fn()
end

local Config = loadModule("src/ReplicatedStorage/Config.lua")
local Format = loadModule("src/ReplicatedStorage/Format.lua")
local MapBuilder = loadModule("src/ServerScriptService/MapBuilder.lua")

-- quick checks on Format
local cases = { [0] = "$0", [60] = "$60", [1000] = "$1K", [20000] = "$20K", [350000] = "$350K", [1500000] = "$1.5M", [6000000] = "$6M" }
for n, want in cases do
	local got = Format.money(n)
	assert(got == want, `Format.money({n}) gave {got}, expected {want}`)
end

local game = roblox.deserializePlace(fs.readFile(input))
local workspace = game:GetService("Workspace")
local lighting = game:GetService("Lighting")

local map = MapBuilder.Build(Config, Format, { Workspace = workspace, Lighting = lighting })

-- count what was built
local parts, guis, total = 0, 0, 0
for _, d in map:GetDescendants() do
	total += 1
	if d:IsA("BasePart") then
		parts += 1
	elseif d:IsA("LayerCollector") then
		guis += 1
	end
end
print(`Map built: {parts} parts, {guis} GUIs, {total} objects`)

-- sanity checks
local plots = map:FindFirstChild("Plots")
assert(plots and #plots:GetChildren() == Config.Map.PlotCount, "wrong number of plots")
for i = 1, Config.Map.PlotCount do
	local plot = plots:FindFirstChild("Plot" .. i)
	assert(plot, "missing Plot" .. i)
	for _, child in { "CrankStation", "UpgradeBanner", "BallShop", "NextBallPedestal", "Pen" } do
		assert(plot:FindFirstChild(child), `Plot{i} is missing {child}`)
	end
end
for _, child in { "LaunchPad", "Slingshot", "SellStall", "PadZone" } do
	assert(map.Launch:FindFirstChild(child), `shared launch area is missing {child}`)
end
local bands = map.Valley.Bands
assert(#bands:GetChildren() == #Config.Bands, "wrong number of bands")
assert(#map.Leaderboards:GetChildren() == #Config.Leaderboards, "wrong number of leaderboards")
assert(map.Spawn:FindFirstChild("Spawn"), "missing spawn")

-- M3 pieces on every pen
for i = 1, Config.Map.PlotCount do
	local pen = plots["Plot" .. i].Pen
	for _, child in { "PenArea", "GateSpot", "ExpandSign" } do
		assert(pen:FindFirstChild(child), `Plot{i} pen is missing {child}`)
	end
	assert(pen:FindFirstChild("PenFullSign", true), `Plot{i} pen is missing PenFullSign`)
end

-- M3: build every castle and every critter (with each mutation) to catch mistakes.
-- These are drawn on phones, not saved in the place.
local CastleModels = loadModule("src/ReplicatedStorage/CastleModels.lua")
local CritterModels = loadModule("src/ReplicatedStorage/CritterModels.lua")
local castleParts = 0
for band = 1, #Config.Bands do
	local m = CastleModels.build(Config, band, roblox.CFrame.new(0, 0, 0))
	local n = #m:GetChildren()
	castleParts += n
	assert(n > 5, `castle {band} has too few parts`)
	print(`  Band {band} castle: {Config.BandCastleLooks[band].Style}, {math.floor(m:GetAttribute("Width"))} studs wide, {math.floor(m:GetAttribute("Top"))} tall`)
end
print(`Castles: one player's {#Config.Bands} castles use {castleParts} parts`)
local critterParts, most, mostName = 0, 0, ""
for _, def in Config.Critters do
	for _, mut in { false, Config.Mutations[1], Config.Mutations[2], Config.Mutations[3] } do
		local m = CritterModels.build(def, if mut then mut else nil)
		local n = #m:GetChildren()
		if not mut then
			critterParts += n
			if n > most then
				most, mostName = n, def.Id
			end
		end
		assert(m.PrimaryPart and m.PrimaryPart.Name == "Root", def.Id .. " has no Root")
	end
end
print(string.format("Critters: %d built, %.0f parts each on average (most: %s, %d)", #Config.Critters, critterParts / #Config.Critters, mostName, most))


-- M4: every crank station and UPGRADE banner, every pedestal, and every ball's look
local plot1 = plots.Plot1
for i = 1, #Config.CrankStations do
	MapBuilder.SetStation(plot1, i)
	local st = plot1:FindFirstChild("CrankStation")
	assert(st and st:GetAttribute("StationIndex") == i, `station {i} didn't build`)
	assert(st:FindFirstChild("Axle") and st:FindFirstChild("StandSpot") and st:FindFirstChild("Platform"), `station {i} is missing parts`)
	assert(plot1:FindFirstChild("UpgradeBanner"), `station {i} has no banner`)
end
for i = 2, #Config.WreckingBalls + 1 do
	MapBuilder.SetPedestal(plot1, i)
	assert(plot1:FindFirstChild("NextBallPedestal"):GetAttribute("BallIndex") == i, `pedestal {i} didn't build`)
end
MapBuilder.SetStation(plot1, 1)
MapBuilder.SetPedestal(plot1, 2)
print(`Crank stations: all {#Config.CrankStations} build, and the pedestal shows every ball`)
local BallModels = loadModule("src/ReplicatedStorage/BallModels.lua")
for i, def in Config.WreckingBalls do
	local m = BallModels.build(Config, i)
	BallModels.place(m, roblox.CFrame.new(0, 10, 0))
	BallModels.setTransparency(m, 0.5)
	assert(m:FindFirstChild("Core") and m:FindFirstChild("Ring") and m:FindFirstChild("Hook"), def.Name .. " is missing parts")
	print(`  {def.Name}: {def.Look}, {#m:GetChildren()} parts, {m:GetAttribute("Diameter")} studs`)
end

-- print plot positions so the layout can be eyeballed
local ground = map.Ridge.RidgeBody
print(`Hub: {ground.Size.X} wide x {ground.Size.Z} deep`)
for i = 1, Config.Map.PlotCount do
	local p = plots["Plot" .. i].Pen.OwnerSign.CFrame.Position
	print(`Plot{i} gate at X = {math.floor(p.X)}, Z = {math.floor(p.Z)}`)
end

fs.writeFile(output, roblox.serializePlace(game))
print("Saved " .. output)
