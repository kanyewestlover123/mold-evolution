--!strict
-- Build code with Rojo first, then pass that build alongside the asset-bearing place.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local assetPath, codePath, outputPath = table.unpack(process.args)
assert(
	assetPath and codePath and outputPath,
	"Usage: lune run scripts/package_place <asset-place> <rojo-place> <output-place>"
)
assert(outputPath ~= assetPath and outputPath ~= codePath, "Use a new output path")
assert(not fs.isFile(outputPath), "Choose a new output filename to preserve the existing build")

local source = roblox.deserializePlace(fs.readFile(codePath))
local place = roblox.deserializePlace(fs.readFile(assetPath))
local paths = {
	{ "ReplicatedStorage", "Shared" },
	{ "ServerScriptService", "Server" },
	{ "StarterPlayer", "StarterPlayerScripts", "Client" },
}

local function find(parent: Instance, path: { string }, count: number): Instance
	for i = 1, count do
		parent = assert(parent:FindFirstChild(path[i]), "Missing " .. table.concat(path, "/"))
	end
	return parent
end

local function assetCounts(root: Instance)
	local counts: { [string]: number } = {}
	for _, category in root:GetChildren() do
		local count = 0
		for _, asset in category:GetChildren() do
			if not asset:GetAttribute("IsPlaceholder") then
				count += 1
			end
		end
		counts[category.Name] = count
	end
	return counts
end

local function signature(instance: Instance): string
	local properties = { instance.ClassName, instance.Name }
	local contentProperties = if instance:IsA("MeshPart")
		then { "MeshContent", "TextureContent", "MeshId", "TextureID" }
		elseif instance:IsA("SurfaceAppearance") then {
			"ColorMap",
			"ColorMapContent",
			"NormalMap",
			"RoughnessMap",
			"MetalnessMap",
		}
		elseif instance:IsA("ImageLabel") or instance:IsA("ImageButton") then {
			"Image",
			"ImageContent",
		}
		elseif instance:IsA("ParticleEmitter") or instance:IsA("Decal") then {
			"Texture",
			"TextureContent",
		}
		elseif instance:IsA("Sound") then { "SoundId", "AudioContent" }
		else nil
	if contentProperties then
		for _, property in contentProperties do
			local readable, value = pcall(function()
				return (instance :: any)[property]
			end)
			if readable then
				table.insert(properties, tostring(value))
			end
		end
	elseif instance:IsA("LuaSourceContainer") then
		table.insert(properties, instance.Source)
	end
	local children = {}
	for _, child in instance:GetChildren() do
		table.insert(children, signature(child))
	end
	table.sort(children)
	for _, value in children do
		table.insert(properties, tostring(#value) .. ":" .. value)
	end
	return table.concat(properties, "\n")
end

local assetTree = find(place, { "ReplicatedStorage", "Assets" }, 2)
local assetSignature = signature(assetTree)
local counts = assetCounts(assetTree)
for category, count in
	{
		mold = 20,
		spore = 23,
		spore_variant = 46,
		unit = 120, -- 20 zones x 3 sizes, per world
		egg = 3,
		training_object = 11,
		zone_portal = 40,
		zone_arena = 40,
		hub = 14, -- 7 per hub (floor and World Portal included)
		effect = 50,
		audio = 1,
		ui = 18,
	}
do
	assert((counts[category] or 0) >= count, "Incomplete asset base: " .. category)
end

for _, path in paths do
	local container = find(place, path, #path - 1)
	local current = container:FindFirstChild(path[#path])
	if current then
		current:Destroy()
	end
	find(source, path, #path):Clone().Parent = container
end

local binary = roblox.serializePlace(place)
local verified = roblox.deserializePlace(binary)
assert(
	assetSignature == signature(find(verified, { "ReplicatedStorage", "Assets" }, 2)),
	"Asset tree changed after packing"
)
for _, path in paths do
	assert(
		signature(find(source, path, #path)) == signature(find(verified, path, #path)),
		"Source mismatch: " .. table.concat(path, "/")
	)
end
fs.writeFile(outputPath, binary)
local total = 0
for _, count in counts do
	total += count
end
print(
	`Verified all source trees and {total} assets ({counts.unit} units, {counts.zone_arena} arenas, {counts.effect} effects): {outputPath}`
)
