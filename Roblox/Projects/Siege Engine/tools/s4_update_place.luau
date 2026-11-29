-- Preserve the normal saved map. Replace verified script sources and sign copy.
local fs = require('@lune/fs')
local rb = require('@lune/roblox')
local process = require('@lune/process')
local canonical = process.args[1]
assert(canonical, 'pass canonical game folder')
local world = rb.deserializePlace(fs.readFile(canonical .. '/SiegeEngine.rbxl'))
local function normalized(s) return string.gsub(s, '\r\n', '\n') end
local checked, changed = 0, 0
local function update(folder, relative)
 for _,obj in folder:GetChildren() do
  if obj:IsA('LuaSourceContainer') then
   local suffix = if obj:IsA('LocalScript') then '.client.lua' elseif obj:IsA('Script') then '.server.lua' else '.lua'
   local path = relative .. '/' .. obj.Name .. suffix
   assert(normalized(obj.Source) == normalized(fs.readFile(canonical..'/'..path)), 'saved place has different source: '..path)
   local replacement = fs.readFile(path)
   if normalized(obj.Source) ~= normalized(replacement) then changed += 1 end
   obj.Source = replacement
   checked += 1
  elseif obj:IsA('Folder') then update(obj, relative..'/'..obj.Name) end
 end
end
update(world:GetService('ReplicatedStorage'),'src/ReplicatedStorage')
update(world:GetService('ServerScriptService'),'src/ServerScriptService')
update(world:GetService('StarterPlayer'):FindFirstChild('StarterPlayerScripts'),'src/StarterPlayerScripts')
local storage = world:GetService('ReplicatedStorage')
assert(not storage:FindFirstChild('GardenModels'), 'unexpected pre-existing GardenModels')
local garden = rb.Instance.new('ModuleScript')
garden.Name = 'GardenModels'
garden.Source = fs.readFile('src/ReplicatedStorage/GardenModels.lua')
garden.Parent = storage
local signChanges = 0
for _,obj in world:GetService('Workspace'):GetDescendants() do
 if obj:IsA('TextLabel') then
  local replacement = ({['EXPAND PEN']='EXPAND GARDEN',['Pen full!']='Garden full!',['MOST CRITTERS']='MOST PLANTS'})[obj.Text]
  if replacement then obj.Text = replacement; signChanges += 1 end
 end
end
local output = 'build/s4-normal-place.rbxl'
fs.writeFile(output, rb.serializePlace(world))
local verified = rb.deserializePlace(fs.readFile(output))
assert(#verified:GetService('Workspace'):GetDescendants() == #world:GetService('Workspace'):GetDescendants(), 'map roundtrip mismatch')
print(`PASS: {checked} existing scripts verified; {changed} sources updated; GardenModels added; {signChanges} signs renamed; existing map preserved. Saved {output}`)
