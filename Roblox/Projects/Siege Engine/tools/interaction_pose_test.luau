-- Forward-kinematics verification: hands reach world targets; bind frames stay intact.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local CF, V3 = rb.CFrame, rb.Vector3
local pose = luau.load(fs.readFile('src/ReplicatedStorage/InteractionPose.lua'), {
 environment = setmetatable({ CFrame = CF, Vector3 = V3 }, { __index = _G })
})()
local count = 0
for _, kind in { 'R15', 'R6', 'Upgraded', 'Renamed' } do
 local torso = { CFrame = CF.new(12, 5, -7) * CF.Angles(0, 0.7, 0), Size = V3.new(2,2,1) }
 local joints = {}
 local function make(name, parent, c0, c1, size)
  local part = { Name=name:gsub("Shoulder","UpperArm"):gsub("Elbow","LowerArm"):gsub("Wrist","Hand"), CFrame = parent.CFrame * c0 * c1:Inverse(), Size = size }
  local j = { Name = name, Parent = true, ClassName = (kind == 'Upgraded' or kind == 'Renamed') and 'AnimationConstraint' or 'Motor6D', Transform = CF.identity }
  function j:IsA(n) return self.ClassName == n end
  if kind=="Renamed" then j.Name="Custom_"..name.."Constraint" end
  j.Part0, j.Part1, j.C0, j.C1 = parent, part, c0, c1
  j.Attachment0 = { Parent = parent, CFrame = c0 }
  j.Attachment1 = { Parent = part, CFrame = c1 }
  table.insert(joints, j)
  return j, part
 end
 for _, side in { 'Right', 'Left' } do
  local sign = side == 'Right' and 1 or -1
  local shoulder, upper = make(kind == 'R6' and side .. ' Shoulder' or side .. 'Shoulder', torso, CF.new(sign,0.6,0), CF.new(0,0.5,0), V3.new(1,2,1))
  local elbow, lower, wrist, hand
  if kind ~= 'R6' then
   elbow, lower = make(side .. 'Elbow', upper, CF.new(0,-0.5,0), CF.new(0,0.5,0), V3.new(1,1,1))
   wrist, hand = make(side .. 'Wrist', lower, CF.new(0,-0.5,0), CF.new(0,0.3,0), V3.new(1,0.6,1))
  end
  local char = {}
  function char:GetDescendants() return joints end
  function char:FindFirstChild(n) return kind ~= 'R6' and n == 'UpperTorso' and torso or nil end
  local bind0, bind1 = shoulder.C0, shoulder.C1
  for i = 1, 120 do
   local a = i / 120 * math.pi * 2
   local target = torso.CFrame:PointToWorldSpace(V3.new(sign * 0.65 + math.sin(a)*0.3, 0.1 + math.cos(a)*0.4, -1.2))
   pose.reach(char, side, target)
   upper.CFrame = torso.CFrame * shoulder.C0 * shoulder.Transform * shoulder.C1:Inverse()
   local endpoint
   if elbow then
    lower.CFrame = upper.CFrame * elbow.C0 * elbow.Transform * elbow.C1:Inverse()
    hand.CFrame = lower.CFrame * wrist.C0 * wrist.Transform * wrist.C1:Inverse()
    endpoint = hand.CFrame.Position
    assert((endpoint-target).Magnitude < 0.001, kind .. ' palm misses target: ' .. (endpoint-target).Magnitude)
   else
    endpoint = upper.CFrame:PointToWorldSpace(V3.new(0,-upper.Size.Y/2,0))
    local pivot = (torso.CFrame * shoulder.C0).Position
    assert((endpoint-pivot).Unit:Dot((target-pivot).Unit) > 0.999, 'R6 hand direction')
   end
   assert(shoulder.C0 == bind0 and shoulder.C1 == bind1, 'bind frame changed')
   count += 1
  end
  pose.stop(char)
  for _, j in joints do assert(j.Transform == CF.identity, 'cleanup left a pose') end
 end
 print('PASS: ' .. kind .. ' both arms reach moving targets and reset')
end
print(`PASS: {count} forward-kinematics target samples`)
