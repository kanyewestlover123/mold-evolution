-- Circular training bubble correction; preserve every existing map part.
local fs=require('@lune/fs')
local rb=require('@lune/roblox')
local original='C:/Users/Selim/Desktop/Roblox/Projects/Siege Engine/SiegeEngine.rbxl'
local before=fs.readFile(original)
local world=rb.deserializePlace(before)
local sources=rb.deserializePlace(fs.readFile('build/bubble-circle-source.rbxl'))
local function sourcePath(obj)
 local names={}
 while obj.Parent do table.insert(names,1,obj.Name); obj=obj.Parent end
 return names
end
local expected={}
local count=0
for _,obj in sources:GetDescendants() do if obj:IsA('LuaSourceContainer') then
 local names=sourcePath(obj);local dest=world
 for _,name in names do dest=assert(dest:FindFirstChild(name),'Missing '..name) end
 assert(dest.ClassName==obj.ClassName)
 dest.Source=obj.Source
 expected[table.concat(names,'/')]=obj.Source
 count+=1
end end
local function parts(w)
 local out={}
 for _,obj in w:GetService('Workspace').Map:GetDescendants() do
  if obj:IsA('BasePart') then table.insert(out,{obj.Name,obj.ClassName,obj.CFrame,obj.Size,obj.Color,obj.Material,obj.Transparency}) end
 end
 return out
end
local oldParts=parts(world)
fs.writeFile('build/bubble-circle-normal.rbxl',rb.serializePlace(world))
local saved=rb.deserializePlace(fs.readFile('build/bubble-circle-normal.rbxl'))
local checked=0
for _,obj in saved:GetDescendants() do if obj:IsA('LuaSourceContainer') then
 assert(obj.Source==expected[table.concat(sourcePath(obj),'/')],'Source mismatch')
 checked+=1
end end
local newParts=parts(saved)
assert(#newParts==#oldParts)
for i,row in oldParts do for k,v in row do assert(v==newParts[i][k],'Map property changed') end end
assert(checked==count and count==55)
print(`PASS {checked} source units; {#newParts} existing map parts retain names, transforms, colours and materials.`)
