-- Build the normal-place candidate with the actual S11 authored model modules.
local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('./model_runtime')
rb.implementMethod('Instance','WaitForChild',function(parent,name) return assert(parent:FindFirstChild(name),name) end)
local world=rb.deserializePlace(fs.readFile('build/s14-scripts.rbxl'))
local env=setmetatable({game=world},{__index=_G})
for _,k in {'Instance','Vector3','Vector2','CFrame','Color3','UDim','UDim2','Enum','Font','NumberRange','NumberSequence','NumberSequenceKeypoint','ColorSequence','ColorSequenceKeypoint'} do env[k]=rb[k] end
local modules={}
env.require=function(obj)
 if modules[obj] then return modules[obj] end
 local scope=table.clone(env);scope.script=obj
 local value=luau.load(obj.Source,{debugName=obj:GetFullName(),environment=scope})()
 modules[obj]=value
 return value
end
local rs=world:GetService('ReplicatedStorage')
local cfg=env.require(rs.Config)
local fmt=env.require(rs.Format)
local builder=env.require(world:GetService('ServerScriptService').MapBuilder)
local map=builder.Build(cfg,fmt,{Workspace=world:GetService('Workspace'),Lighting=world:GetService('Lighting')})
local parts=0
for _,p in map:GetDescendants() do if p:IsA('BasePart') then parts+=1 end end
fs.writeFile('build/s14-candidate.rbxl',rb.serializePlace(world))
local round=rb.deserializePlace(fs.readFile('build/s14-candidate.rbxl'))
local sources=0
for _,obj in round:GetDescendants() do
 if obj:IsA('LuaSourceContainer') then
  local original=world
  local names={};local at=obj
  while at.Parent do table.insert(names,1,at.Name);at=at.Parent end
  for _,name in names do original=assert(original:FindFirstChild(name),name) end
  assert(obj.Source==original.Source,'source roundtrip mismatch')
  sources+=1
 end
end
print(`PASS S14 authored map build and serialization: {parts} parts, {sources} sources match. Candidate stays in build until live verification.`)
