--!strict
-- Run a Command Bar installer (assets/effect/install_*.luau) on a place file, without Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local installer, inputPath, outputPath = table.unpack(process.args)
assert(
	installer and inputPath and outputPath,
	"Usage: lune run scripts/install_into_place <installer.luau> <place in> <place out>"
)
assert(not fs.isFile(outputPath), "Choose a new output filename to preserve the existing place")

local place = roblox.deserializePlace(fs.readFile(inputPath))
local environment: { [string]: any } = { game = place }
for name, value in roblox :: any do
	environment[name] = value
end
luau.load(fs.readFile(installer), { debugName = installer, environment = environment })()
fs.writeFile(outputPath, roblox.serializePlace(place))
print(`Wrote {outputPath}`)
