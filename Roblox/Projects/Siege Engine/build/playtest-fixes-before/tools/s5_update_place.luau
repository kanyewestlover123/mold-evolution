-- Apply S5 map additions to the verified source-updated normal place.
-- Preserve saved map edits; only the S5 HubDecor movement is permitted.
local fs = require('@lune/fs')
local rb = require('@lune/roblox')
local luau = require('@lune/luau')
local serde = require('@lune/serde')
local env={Instance=rb.Instance,Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=rb.CFrame,Color3=rb.Color3,
 UDim=rb.UDim,UDim2=rb.UDim2,Enum=rb.Enum,Font=rb.Font,NumberRange=rb.NumberRange,
 NumberSequence=rb.NumberSequence,ColorSequence=rb.ColorSequence}
local function load(path)return luau.load(fs.readFile(path),{environment=env})()end
local cfg=load('src/ReplicatedStorage/Config.lua')
local format=load('src/ReplicatedStorage/Format.lua')
local old=load('build/s5-map-before.lua').Build(cfg,format,{Workspace=rb.Instance.new('Workspace'),Lighting=rb.Instance.new('Lighting')})
local fresh=load('src/ServerScriptService/MapBuilder.lua').Build(cfg,format,{Workspace=rb.Instance.new('Workspace'),Lighting=rb.Instance.new('Lighting')})
local world=rb.deserializePlace(fs.readFile('build/s5-source-updated.rbxl'))
local map=world:GetService('Workspace'):FindFirstChild('Map')
assert(not map.Launch:FindFirstChild('SeedStands'),'stands already exist')
local changes={}
local oldParts,newParts={},{}
for _,d in old.HubDecor:GetDescendants() do if d:IsA('BasePart') then table.insert(oldParts,d) end end
for _,d in fresh.HubDecor:GetDescendants() do if d:IsA('BasePart') then table.insert(newParts,d) end end
assert(#oldParts==#newParts,'unexpected hub topology change')
local function nearFrame(a,b)
 local aa,bb={a:GetComponents()},{b:GetComponents()}
 for k,v in aa do if math.abs(v-bb[k])>0.001 then return false end end
 return true
end
for i,p in oldParts do
 local n=newParts[i]
 assert(p:GetFullName()==n:GetFullName() and p.Size==n.Size and p.Color==n.Color,'only hub movement allowed')
 if p.CFrame~=n.CFrame then table.insert(changes,{old=p,delta=n.CFrame.Position-p.CFrame.Position,count=0}) end
end
local count=0
local retained={}
for _,p in map:GetDescendants() do
 if p:IsA('BasePart') then
  for _,change in changes do
   local oldPart=change.old
   if p:GetFullName()==oldPart:GetFullName() and nearFrame(p.CFrame,oldPart.CFrame) and (p.Size-oldPart.Size).Magnitude<0.001 and p.Color==oldPart.Color then
    change.count+=1;p.CFrame=p.CFrame+change.delta;count+=1;break
   end
  end
  table.insert(retained,{p:GetFullName(),p.CFrame,p.Size,p.Color})
 end
end
for _,change in changes do assert(change.count==1,'saved hub differs or part match ambiguous')end
local stands=fresh.Launch.SeedStands:Clone();stands.Parent=map.Launch
local added=0
for _,p in stands:GetDescendants()do if p:IsA('BasePart')then added+=1 end end
fs.writeFile('build/s5-normal-place.rbxl',rb.serializePlace(world))
local saved=rb.deserializePlace(fs.readFile('build/s5-normal-place.rbxl'))
local i,newCount=0,0
for _,p in saved:GetService('Workspace').Map:GetDescendants() do
 if p:IsA('BasePart')then
  if p:IsDescendantOf(saved:GetService('Workspace').Map.Launch.SeedStands)then newCount+=1
  else
   i+=1;local expected=assert(retained[i]);assert(p:GetFullName()==expected[1] and p.CFrame==expected[2] and p.Size==expected[3] and p.Color==expected[4],'old geometry lost or altered')
  end
 end
end
assert(i==#retained and newCount==added)
-- Actual stand geometry + actual seed models for an offline visual QA render.
local seedModels=load('src/ReplicatedStorage/SeedModels.lua')
local gallery={}
for index,def in cfg.Seeds do
 local stand=stands:FindFirstChild('Stand'..index)
 local seed=seedModels.build(cfg,index,stand.Top.Size.X,1.6)
 seedModels.place(seed,stand.Top.CFrame);seed.Parent=stand
 local item={name=def.Name,parts={}}
 local origin=rb.Vector3.new(stand.Top.CFrame.Position.X,cfg.Map.RidgeHeight,stand.Top.CFrame.Position.Z)
 for _,p in stand:GetDescendants()do
  if p:IsA('BasePart') and p.Transparency<1 then
   local vertices={}
   for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
    local v=p.CFrame:PointToWorldSpace(rb.Vector3.new(x*p.Size.X/2,y*p.Size.Y/2,z*p.Size.Z/2))-origin
    table.insert(vertices,{v.X,v.Y,v.Z})
   end end end
   table.insert(item.parts,{name=p.Name,vertices=vertices,color={p.Color.R,p.Color.G,p.Color.B}})
  end
 end
 table.insert(gallery,item)
end
fs.writeFile('build/s5-stands.json',serde.encode('json',gallery))
print(`PASS: {count} verified hub decoration parts moved; {added} stand parts added; all {i} existing map parts otherwise preserved; saved build/s5-normal-place.rbxl.`)
