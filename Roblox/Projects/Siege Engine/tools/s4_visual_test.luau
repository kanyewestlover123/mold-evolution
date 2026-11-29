-- Geometry and articulation regressions, no simulated gameplay results.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('./model_runtime')
local env = { Instance=rb.Instance, Vector3=rb.Vector3, Vector2=rb.Vector2, CFrame=rb.CFrame, Color3=rb.Color3, Enum=rb.Enum, UDim2=rb.UDim2 }
local function load(name)
 return luau.load(fs.readFile('src/ReplicatedStorage/'..name..'.lua'), {environment=env})()
end
local cfg, beds, mathLib, plants = load('Config'), load('GardenModels'), load('GameMath'), load('PlantModels')
local origin = rb.CFrame.new(350, 8, -200) * rb.CFrame.Angles(0, math.pi/2, 0)
local counts = 0
for slot=1,mathLib.gardenCapacity(cfg) do
 local x,z = mathLib.gardenSlotOffset(cfg,slot)
 for _,owned in {true,false} do
  local m = beds.build(cfg,slot,owned)
  local floor = origin * rb.CFrame.new(x,0,z)
  beds.place(m,floor)
  for _,p in m:GetChildren() do
   if p:IsA('BasePart') then
    local localPos = floor:PointToObjectSpace(p.CFrame.Position)
    assert(math.abs(localPos.X)<=cfg.GardenArt.BoxWidth/2+0.01)
    assert(math.abs(localPos.Z)<=cfg.GardenArt.BoxWidth/2+cfg.GardenArt.RimThickness)
    assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
   end
  end
  local at=m.PrimaryPart.CFrame.Position
  beds.place(m,floor)
  assert((m.PrimaryPart.CFrame.Position-at).Magnitude<0.001,'repeated placement drift')
  assert(m:GetAttribute('Owned')==owned)
  counts+=1
 end
end
for _,def in cfg.Critters do
 local m=plants.build(cfg,def,nil,3)
 local joints=plants.preparePose(m)
 local leaves,feet=0,0
 for _,joint in joints do if joint:GetAttribute('Foot') then feet+=1 else leaves+=1 end end
 assert(leaves==2 and feet==4,'two leaf arms and four connected root/foot pieces')
 for _,size in {0.2,1,1.25} do
  plants.pose(joints,0.4,size)
  for _,joint in joints do
   local rest=joint:GetAttribute('Rest')
   assert((joint.C0.Position-rest.Position*size).Magnitude<0.001,'pop scale preserves arm position')
  end
 end
 plants.pose(joints,0,1)
 for _,joint in joints do assert(joint.C0==joint:GetAttribute('Rest'),'pose returns to rest') end
end
assert(cfg.GardenArt.BoxWidth<cfg.Garden.ColumnSpacing and cfg.GardenArt.BoxWidth<cfg.Garden.RowSpacing,'boxes must not overlap')
print(`PASS: {counts} owned/locked planter geometries at rotated world positions; all 49 plants articulate, scale and return to rest.`)
