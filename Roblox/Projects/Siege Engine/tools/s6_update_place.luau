-- S6 saved-place update. Change only each plot's trainer and upgrade sign.
local fs=require('@lune/fs')
local rb=require('@lune/roblox')
local luau=require('@lune/luau')
local env={Instance=rb.Instance,Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=rb.CFrame,Color3=rb.Color3,UDim=rb.UDim,UDim2=rb.UDim2,Enum=rb.Enum,Font=rb.Font,NumberRange=rb.NumberRange,NumberSequence=rb.NumberSequence,ColorSequence=rb.ColorSequence}
local function load(path)return luau.load(fs.readFile(path),{environment=env})()end
local cfg=load('src/ReplicatedStorage/Config.lua')
local fresh=load('src/ServerScriptService/MapBuilder.lua').Build(cfg,load('src/ReplicatedStorage/Format.lua'),{Workspace=rb.Instance.new('Workspace'),Lighting=rb.Instance.new('Lighting')})
local world=rb.deserializePlace(fs.readFile('build/s6-source-updated.rbxl'))
local map=world:GetService('Workspace').Map
local function permitted(p)
 for i=1,cfg.Map.PlotCount do
  local plot=map.Plots:FindFirstChild('Plot'..i)
  for _,name in {'CrankStation','UpgradeBanner'} do
   local obj=plot:FindFirstChild(name)
   if obj and p:IsDescendantOf(obj) then return true end
  end
 end
 return false
end
local retained={}
local removed=0
for _,p in map:GetDescendants() do if p:IsA('BasePart') then
 if permitted(p) then removed+=1 else table.insert(retained,{p:GetFullName(),p.CFrame,p.Size,p.Color}) end
end end
for i=1,cfg.Map.PlotCount do
 local plot=map.Plots:FindFirstChild('Plot'..i)
 for _,name in {'CrankStation','UpgradeBanner'} do
  plot:FindFirstChild(name):Destroy()
  fresh.Plots:FindFirstChild('Plot'..i):FindFirstChild(name):Clone().Parent=plot
 end
end
fs.writeFile('build/s6-normal-place.rbxl',rb.serializePlace(world))
local saved=rb.deserializePlace(fs.readFile('build/s6-normal-place.rbxl'))
map=saved:GetService('Workspace').Map
local j,added=0,0
for _,p in map:GetDescendants() do if p:IsA('BasePart') then
 if permitted(p) then added+=1 else
  j+=1;local old=assert(retained[j])
  assert(p:GetFullName()==old[1] and p.CFrame==old[2] and p.Size==old[3] and p.Color==old[4],'unrelated map geometry changed')
 end
end end
assert(j==#retained)
local count=0
local function verify(folder,path)
 for _,obj in folder:GetChildren() do
  if obj:IsA('LuaSourceContainer') then
   local suffix=if obj:IsA('LocalScript') then '.client.lua' elseif obj:IsA('Script') then '.server.lua' else '.lua'
   assert(obj.Source:gsub('\r\n','\n')==fs.readFile(path..'/'..obj.Name..suffix):gsub('\r\n','\n'),'source mismatch')
   count+=1
  elseif obj:IsA('Folder') then verify(obj,path..'/'..obj.Name) end
 end
end
verify(saved:GetService('ReplicatedStorage'),'src/ReplicatedStorage')
verify(saved:GetService('ServerScriptService'),'src/ServerScriptService')
verify(saved:GetService('StarterPlayer').StarterPlayerScripts,'src/StarterPlayerScripts')
assert(count==33)
print(`PASS: {count} saved sources match; {removed} old trainer/sign parts replaced by {added}; {j} other map parts exactly preserved`)
