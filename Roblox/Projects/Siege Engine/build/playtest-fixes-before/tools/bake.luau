-- Runs MapBuilder outside Studio with Lune, checks the result, and bakes it into a place file.
-- Usage (from the "Projects/Siege Engine" folder):
--   lune run tools/bake.luau <input.rbxl> <output.rbxl>
-- The input is the place Rojo builds from default.project.json (scripts only).

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local input = process.args[1] or "build/scripts.rbxl"
local output = process.args[2] or "build/baked.rbxl" -- S1: never overwrite SiegeEngine.rbxl by accident (pass it on purpose)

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

local buildStart = os.clock()
local map = MapBuilder.Build(Config, Format, { Workspace = workspace, Lighting = lighting })
local buildSeconds = os.clock() - buildStart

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
for _, child in { "LaunchPad", "ThrowSpot", "SellStall", "PadZone" } do
	assert(map.Launch:FindFirstChild(child), `shared launch area is missing {child}`)
end
local bands = map.Valley.Bands
assert(#bands:GetChildren() == #Config.Bands, "wrong number of bands")
assert(#map.Leaderboards:GetChildren() == #Config.Leaderboards, "wrong number of leaderboards")
assert(map.Spawn:FindFirstChild("Spawn"), "missing spawn")

-- Addendum 1, A1: long valley, distance signs, streaming
local signs = map.Valley.DistanceSigns:GetChildren()
-- S17: every DistanceSignEvery studs up to FarSignsFrom, then every DistanceSignEveryFar
local M = Config.Map
local wantSigns = 0
local lastSign = 0
local d = M.DistanceSignEvery
while d < M.ValleyLength - 1 do
	if d <= M.FarSignsFrom or d % M.DistanceSignEveryFar == 0 then
		wantSigns += 2
		lastSign = d
	end
	d += M.DistanceSignEvery
end
assert(#signs == wantSigns, `expected {wantSigns} distance signs, got {#signs}`)
assert(map.Valley.DistanceSigns:FindFirstChild("Sign100") and map.Valley.DistanceSigns:FindFirstChild("Sign5400") and map.Valley.DistanceSigns:FindFirstChild("Sign" .. lastSign), `distance signs should run from 100 to {lastSign}`)
assert(not map.Valley.DistanceSigns:FindFirstChild("Sign5600"), "past 5,500 the signs are 500 apart")

-- S17 part budget: the hub doesn't change, each placeholder zone stays small, and the build is quick
local hubParts = 0
for _, name in { "Ridge", "HubDecor", "Plots", "Launch", "Spawn", "Leaderboards", "Cliffs" } do
	local m = map:FindFirstChild(name)
	if m then
		for _, x in m:GetDescendants() do
			if x:IsA("BasePart") then
				hubParts += 1
			end
		end
	end
end
local zoneParts = {}
for _, x in map.Valley:GetDescendants() do
	if x:IsA("BasePart") then
		local z = x.CFrame.Position.Z
		local band = 1
		for i, b in Config.Bands do
			if z >= b.Start then
				band = i
			end
		end
		zoneParts[band] = (zoneParts[band] or 0) + 1
	end
end
local worstPlaceholder = 0
for i, b in Config.Bands do
	if b.PlainGround then
		worstPlaceholder = math.max(worstPlaceholder, zoneParts[i] or 0)
	end
end
print(string.format("S17 budget: hub %d parts, biggest placeholder zone %d parts, built in %.2f s", hubParts, worstPlaceholder, buildSeconds))
assert(hubParts == 1676, `the hub should stay at 1,676 parts (as in S16), got {hubParts}`)
assert(worstPlaceholder <= 1800, `a placeholder zone should be at most 1,800 parts, got {worstPlaceholder}`)
assert(buildSeconds < 20, "the map should build in under 20 s")
local P = roblox.Enum.ModelStreamingMode.Persistent
for _, m in { map.Launch, map.Ridge, map.Spawn, map.Leaderboards, plots.Plot1, map.Valley.Bands:FindFirstChild("Berry Forest") } do
	assert(m:IsA("Model") and m.ModelStreamingMode == P, m.Name .. " should always stay loaded (Persistent)")
end
local tiles = #map.Valley.Ground:GetChildren()
local props = #map.Valley.Props:GetChildren()
print(`Valley: {Config.Map.ValleyLength} studs long, {tiles} ground tiles, {#signs} distance signs, {props} props`)
-- S1: every zone has props, Lava Gardens has its rivers, and no slingshot is left
assert(not map.Launch:FindFirstChild("Slingshot", true), "the slingshot should be gone")
assert(#map.Valley.LavaRivers:GetChildren() == (Config.Bands[6].LavaRivers or 0), "wrong number of lava rivers")
local propKinds = {}
for _, p in map.Valley.Props:GetChildren() do
	propKinds[p.Name] = (propKinds[p.Name] or 0) + 1
end
local kinds = {}
for name, count in propKinds do
	table.insert(kinds, name .. " " .. count)
end
table.sort(kinds)
print("  Props: " .. table.concat(kinds, ", "))
if workspace.StreamingEnabled ~= true then
	print("  (streaming is off in the input place; Rojo turns it on from default.project.json)")
end

-- M3 pieces on every pen
for i = 1, Config.Map.PlotCount do
	local pen = plots["Plot" .. i].Pen
	for _, child in { "PenArea", "GateSpot", "ExpandSign" } do
		assert(pen:FindFirstChild(child), `Plot{i} pen is missing {child}`)
	end
	assert(pen:FindFirstChild("PenFullSign", true), `Plot{i} pen is missing PenFullSign`)
end

-- M3: build every critter (with each mutation) to catch mistakes.
-- These are drawn on phones, not saved in the place. (S1: castles are gone.)
-- Resolve the same shared plant modules as Studio without executing place scripts.
local PlantModels = loadModule("src/ReplicatedStorage/PlantModels.lua")
env.game = { GetService = function(_, name: string): any
	assert(name == "ReplicatedStorage", "Unexpected bake model service: " .. name)
	return { WaitForChild = function(_, moduleName: string): Instance
		local module = game:GetService(name):FindFirstChild(moduleName)
		assert(module, "Missing shared model module: " .. moduleName)
		return module
	end }
end }
env.require = function(module: Instance): any
	if module.Name == "PlantModels" then
		return PlantModels
	elseif module.Name == "Config" then
		return Config
	end
	error("Unexpected bake model dependency: " .. module.Name)
end
local CritterModels = loadModule("src/ReplicatedStorage/CritterModels.lua")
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
for i = 2, #Config.Seeds + 1 do
	MapBuilder.SetPedestal(plot1, i)
	assert(plot1:FindFirstChild("NextBallPedestal"):GetAttribute("BallIndex") == i, `pedestal {i} didn't build`)
end
MapBuilder.SetStation(plot1, 1)
MapBuilder.SetPedestal(plot1, 2)
print(`Crank stations: all {#Config.CrankStations} build, and the pedestal shows every seed`)
local SeedModels = loadModule("src/ReplicatedStorage/SeedModels.lua")
for i, def in Config.Seeds do
	local m = SeedModels.build(Config, i)
	SeedModels.place(m, roblox.CFrame.new(0, 10, 0))
	SeedModels.setTransparency(m, 0.5)
	assert(m:FindFirstChild("Core") and m:FindFirstChild("Tip") and m:FindFirstChild("Back"), def.Name .. " is missing parts")
	print(`  {def.Name}: {def.Look}, {#m:GetChildren()} parts, {m:GetAttribute("Diameter")} studs`)
end

-- print plot positions so the layout can be eyeballed
local cliffParts = 0
for _, d in map.Cliffs:GetDescendants() do if d:IsA("BasePart") then cliffParts += 1 end end
local groundParts = #map.Valley.Ground:GetChildren()
print(`Terrain: {groundParts} valley ground parts, {cliffParts} cliff parts`)
for i = 1, Config.Map.PlotCount do
	local p = plots["Plot" .. i].Pen.OwnerSign.CFrame.Position
	print(`Plot{i} gate at X = {math.floor(p.X)}, Z = {math.floor(p.Z)}`)
end

fs.writeFile(output, roblox.serializePlace(game))
print("Saved " .. output)
