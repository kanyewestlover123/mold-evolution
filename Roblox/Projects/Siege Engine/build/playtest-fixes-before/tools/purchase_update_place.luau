-- Merge verified source into the normal local place without rebuilding its map.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local original = "C:/Users/Selim/Desktop/Roblox/Projects/Siege Engine/SiegeEngine.rbxl"
local backup = "build/purchase-hookup/normal-before.rbxl"
assert(not fs.isFile(backup), "Backup exists; inspect before rerunning")
local bytes = fs.readFile(original)
fs.writeFile(backup, bytes)
local world = rb.deserializePlace(bytes)
local sources = rb.deserializePlace(fs.readFile("build/purchase-hookup/scripts.rbxl"))
local function path(obj)
	local names = {}
	while obj.Parent do table.insert(names, 1, obj.Name) obj = obj.Parent end
	return names
end
local function name(obj) return table.concat(path(obj), "/") end
local function normalize(text) return text:gsub("\r\n", "\n") end
local function geometry(model)
	local rows = {}
	for _, obj in model:GetDescendants() do
		if obj:IsA("BasePart") then
			rows[name(obj)] = { obj.ClassName, obj.CFrame, obj.Size, obj.Color, obj.Material, obj.Transparency, obj.Anchored, obj.CanCollide }
		end
	end
	return rows
end
local before = geometry(world)
local expected, changed = {}, 0
for _, script in sources:GetDescendants() do
	if script:IsA("LuaSourceContainer") then
		local destination = world
		local nodes = path(script)
		for i, segment in nodes do
			local child = destination:FindFirstChild(segment)
			if not child then
				local template = sources
				for j = 1, i do template = template:FindFirstChild(nodes[j]) end
				child = rb.Instance.new(template.ClassName)
				child.Name = segment
				child.Parent = destination
			end
			destination = child
		end
		assert(destination.ClassName == script.ClassName)
		destination.Source = script.Source
		expected[name(script)] = normalize(script.Source)
		changed += 1
	end
end
for _, script in world:GetDescendants() do
	if script:IsA("LuaSourceContainer") then assert(expected[name(script)], "Unexpected older script: " .. name(script)) end
end
local out = "build/purchase-hookup/normal-updated.rbxl"
fs.writeFile(out, rb.serializePlace(world))
local saved = rb.deserializePlace(fs.readFile(out))
local checked = 0
for _, script in saved:GetDescendants() do
	if script:IsA("LuaSourceContainer") then
		assert(normalize(script.Source) == expected[name(script)], "Saved source differs: " .. name(script))
		checked += 1
	end
end
assert(checked == changed and checked == 75)
local after, count = geometry(saved), 0
for key, values in before do
	assert(after[key], "Missing part: " .. key)
	for k, v in values do assert(after[key][k] == v, "Part changed: " .. key) end
	count += 1
end
for key in after do assert(before[key], "Unexpected part: " .. key) end
print(`PASS: {checked} saved source scripts match; all {count} existing parts preserved. Candidate: {out}`)
