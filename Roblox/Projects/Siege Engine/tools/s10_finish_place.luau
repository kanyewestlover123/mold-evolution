local fs=require('@lune/fs');local rb=require('@lune/roblox');local luau=require('@lune/luau');local serde=require('@lune/serde')
local env=setmetatable({Instance=rb.Instance,Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum},{__index=_G})
local cfg=luau.load(fs.readFile('src/ReplicatedStorage/Config.lua'),{environment=env})()
local builder=luau.load(fs.readFile('src/ServerScriptService/MapBuilder.lua'),{environment=env})()
local world=rb.deserializePlace(fs.readFile('build/s10-finish-candidate.rbxl'))
local map=world:GetService('Workspace'):FindFirstChild('Map')
local originals={}
for _,p in map:GetDescendants()do if p:IsA('BasePart')then originals[p]={cf=p.CFrame,size=p.Size,color=p.Color,name=p:GetFullName()}end end
builder.Polish(cfg,map)
local changed,added,kept=0,0,0
for _,p in map:GetDescendants()do if p:IsA('BasePart')then
 local before=originals[p]
 if before then
  assert(p.CFrame==before.cf and p.Color==before.color and p:GetFullName()==before.name,'existing map moved or recolored')
  if p.Size~=before.size then assert(p.Name=='Leaves' and p.Parent.Name=='Tree','unapproved geometry change');changed+=1 else kept+=1 end
 else assert(not p.CanCollide and not p.CanQuery and not p.CanTouch,'decoration collision');added+=1 end
end end
local n=#map:GetDescendants();builder.Polish(cfg,map);assert(n==#map:GetDescendants(),'map polish not idempotent')
fs.writeFile('build/s10-finished.rbxl',rb.serializePlace(world))
-- Geometry renders are offline QA, not screenshots of Roblox lighting/studs.
local function dump(parent,filter)
 local result={}
 for _,p in parent:GetDescendants()do if p:IsA('BasePart')and p.Transparency<.95 and (not filter or filter(p))then
  table.insert(result,{name=p.Name,size={p.Size.X,p.Size.Y,p.Size.Z},cf={p.CFrame:GetComponents()},color={p.Color.R,p.Color.G,p.Color.B},transparency=p.Transparency})
 end end
 return result
end
fs.writeFile('build/s10-hub-geometry.json',serde.encode('json',dump(map,function(p)local pos=p.CFrame.Position;return pos.Z<430 and pos.Z> -210 and math.abs(pos.X)<165 end)))
local seed=luau.load(fs.readFile('src/ReplicatedStorage/SeedModels.lua'),{environment=env})()
local gallery={}
for i=1,#cfg.Seeds do local m=seed.build(cfg,i);seed.place(m,rb.CFrame.new((i-1)*8,3,0));for _,p in dump(m)do table.insert(gallery,p)end end
fs.writeFile('build/s10-seed-geometry.json',serde.encode('json',gallery))
print(`PASS finished map: {kept} original parts unchanged; {changed} tree canopy sizes refined; {added} noncolliding decoration pieces; idempotent; sources retained. build/s10-finished.rbxl`)
