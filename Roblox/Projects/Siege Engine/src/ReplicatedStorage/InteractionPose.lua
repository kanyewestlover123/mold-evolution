--!strict
-- Client presentation: reach actual world-space grips on R6, R15 and upgraded rigs.
-- Computes joint Transform after Animator; never changes bind frames or attachments.
local InteractionPose = {}
local cache: { [Model]: { [string]: Instance } } = setmetatable({}, { __mode = "k" })
local active: { [Model]: { Instance } } = {}

local function joint(char: Model, name: string): any
 local rig = cache[char]
 if not rig then
  rig = {}
  for _, d in char:GetDescendants() do
   if d:IsA("Motor6D") or d.ClassName == "AnimationConstraint" then rig[d.Name] = d end
  end
  cache[char] = rig
 end
 local d = rig[name]
 if not d then
  -- Imported/upgraded avatars can name constraints differently from the default rig.
  local limb = name:gsub("Shoulder", "UpperArm"):gsub("Elbow", "LowerArm"):gsub("Wrist", "Hand")
  if name=="Right Shoulder" then limb="Right Arm" elseif name=="Left Shoulder" then limb="Left Arm" elseif name=="Waist" then limb="UpperTorso" end
  for _,candidate in rig do
   local part = if candidate:IsA("Motor6D") then candidate.Part1 else (candidate :: any).Attachment1 and (candidate :: any).Attachment1.Parent
   if part and part.Name==limb then d=candidate;break end
  end
 end
 if not d or not d.Parent then cache[char] = nil; return nil end
 if d:IsA("Motor6D") and d.Part0 and d.Part1 then
  return { inst = d, p0 = d.Part0, p1 = d.Part1, c0 = d.C0, c1 = d.C1 }
 elseif d.ClassName == "AnimationConstraint" then
  local a, b = (d :: any).Attachment0, (d :: any).Attachment1
  if a and b then return { inst = d, p0 = a.Parent, p1 = b.Parent, c0 = a.CFrame, c1 = b.CFrame } end
 end
 return nil
end

local function aim(j: any, parentCF: CFrame, tip: Vector3, target: Vector3): CFrame
 local pivot = parentCF * j.c0
 local rest = pivot * j.c1:Inverse()
 local source = rest:VectorToWorldSpace(tip - j.c1.Position)
 local dest = target - pivot.Position
 if source.Magnitude < 0.001 or dest.Magnitude < 0.001 then return rest end
 local u, v = source.Unit, dest.Unit
 local axis = u:Cross(v)
 local dot = math.clamp(u:Dot(v), -1, 1)
 local rotation = CFrame.identity
 if axis.Magnitude > 0.001 then
  rotation = CFrame.fromAxisAngle(axis.Unit, math.acos(dot))
 elseif dot < 0 then
  rotation = CFrame.fromAxisAngle(rest.RightVector, math.pi)
 end
 local desired = CFrame.new(pivot.Position) * rotation * rest.Rotation * CFrame.new(-j.c1.Position)
 j.inst.Transform = pivot:ToObjectSpace(desired * j.c1)
 return desired
end

function InteractionPose.reach(char: Model, side: string, target: Vector3)
 local r6 = char:FindFirstChild("UpperTorso") == nil
 local shoulder = joint(char, if r6 then side .. " Shoulder" else side .. "Shoulder")
 if not shoulder then return end
 local list = active[char]
 if not list then list = {}; active[char] = list end
 if not table.find(list, shoulder.inst) then table.insert(list, shoulder.inst) end
 local elbow = if not r6 then joint(char, side .. "Elbow") else nil
 if not elbow then
  local tip=Vector3.new(0, -shoulder.p1.Size.Y / 2, 0)
  return aim(shoulder, shoulder.p0.CFrame, tip, target):PointToWorldSpace(tip)
 end
 if not table.find(list, elbow.inst) then table.insert(list, elbow.inst) end
 local wrist = joint(char, side .. "Wrist")
 local tip = if wrist then wrist.c0:PointToWorldSpace(-wrist.c1.Position) else Vector3.new(0, -elbow.p1.Size.Y / 2, 0)
 local start = (shoulder.p0.CFrame * shoulder.c0).Position
 local upper = (elbow.c0.Position - shoulder.c1.Position).Magnitude
 local lower = (tip - elbow.c1.Position).Magnitude
 local delta = target - start
 if delta.Magnitude < 0.001 or upper < 0.001 or lower < 0.001 then return end
 local distance = math.clamp(delta.Magnitude, math.abs(upper - lower) + 0.001, upper + lower - 0.001)
 local dir = delta.Unit
 local along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
 local bend = Vector3.new(0, -1, 0) - dir * dir:Dot(Vector3.new(0, -1, 0))
 if bend.Magnitude < 0.001 then bend = shoulder.p0.CFrame.LookVector end
 local middle = start + dir * along + bend.Unit * math.sqrt(math.max(0, upper * upper - along * along))
 local upperCF = aim(shoulder, shoulder.p0.CFrame, elbow.c0.Position, middle)
 aim(elbow, upperCF, tip, start + dir * distance)
 local endpoint=start + dir * distance
 if wrist then
  if not table.find(list, wrist.inst) then table.insert(list, wrist.inst) end
  wrist.inst.Transform = CFrame.identity
 end
 return endpoint
end

-- Training-only torso anticipation; applied before solving the arms.
function InteractionPose.trainBody(char: Model, lean: number)
 local j=joint(char,"Waist")
 if not j then return end
 local list=active[char]
 if not list then list={};active[char]=list end
 if not table.find(list,j.inst) then table.insert(list,j.inst) end
 j.inst.Transform=CFrame.Angles(lean,0,0)
end

function InteractionPose.stop(char: Model)
 local list = active[char]
 if not list then return end
 for _, inst in list do if inst.Parent then (inst :: any).Transform = CFrame.identity end end
 active[char] = nil
 cache[char] = nil
end

return InteractionPose
