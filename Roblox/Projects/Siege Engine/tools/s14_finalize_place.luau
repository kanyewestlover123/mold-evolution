-- Retain the normal place's settings/unknown content; replace only authored Map and source units.
local fs=require('@lune/fs');local rb=require('@lune/roblox')
local world=rb.deserializePlace(fs.readFile('build/s14-before-integration/SiegeEngine.rbxl'))
local candidate=rb.deserializePlace(fs.readFile('build/s14-candidate.rbxl'))
local function path(obj)
 local names={}
 while obj.Parent do table.insert(names,1,obj.Name);obj=obj.Parent end
 return names
end
local expected={}
for _,source in candidate:GetDescendants() do if source:IsA('LuaSourceContainer') then
 local names=path(source);local parent=world
 for i=1,#names-1 do
  local child=parent:FindFirstChild(names[i])
  if not child then error('Missing service/container '..names[i]) end
  parent=child
 end
 local existing=parent:FindFirstChild(source.Name)
 if existing then assert(existing.ClassName==source.ClassName);existing.Source=source.Source
 else source:Clone().Parent=parent end
 expected[table.concat(names,'/')]=source.Source
end end
local ws=world:GetService('Workspace')
local old=ws:FindFirstChild('Map');if old then old:Destroy() end
candidate:GetService('Workspace').Map:Clone().Parent=ws
fs.writeFile('build/s14-normal-place.rbxl',rb.serializePlace(world))
local saved=rb.deserializePlace(fs.readFile('build/s14-normal-place.rbxl'))
local count,parts=0,0
for _,obj in saved:GetDescendants() do
 if obj:IsA('LuaSourceContainer') then
  local name=table.concat(path(obj),'/')
  assert(expected[name]==obj.Source,'Unexpected or mismatched source '..name)
  count+=1
 end
end
for _,obj in saved:GetService('Workspace').Map:GetDescendants() do if obj:IsA('BasePart') then parts+=1 end end
assert(count==55 and parts==25455,'Incomplete saved place')
print(`PASS normal-place roundtrip: {count} matching sources and {parts} authored map parts; existing place services/settings retained.`)
