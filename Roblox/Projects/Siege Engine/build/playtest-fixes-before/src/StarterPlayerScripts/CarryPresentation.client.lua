--!strict
-- Draw the existing server-awarded carried plant nestled between both palms.
-- The server still owns the model, inventory state and delivery timing.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(RS:WaitForChild("Config"))
local Pose = require(RS:WaitForChild("InteractionPose"))
local Animation = require(RS:WaitForChild("ThrowAnimation"))
local A = Config.InteractionArt
type Carry = { char: Model, weld: Weld, rest: CFrame, model: Model, scale: number, yielded: boolean?, effects: { [Instance]: boolean } }
local carried: { [Player]: Carry } = {}
local function clear(p: Player)
 local old = carried[p]
 if old then
  if old.model.Parent then
   old.model:ScaleTo(old.scale)
   for _, part in old.model:GetDescendants() do if part:IsA("BasePart") then part.LocalTransparencyModifier = 0 end end
   for effect, enabled in old.effects do if effect.Parent then (effect :: any).Enabled = enabled end end
  end
  if old.weld.Parent then old.weld.C0 = old.rest end
  Pose.stop(old.char)
  carried[p] = nil
 end
end
RunService.PreSimulation:Connect(function()
 for _, p in Players:GetPlayers() do
  local char = p.Character
  local model = char and char:FindFirstChild("CarriedCritter")
  local base = model and model:IsA("Model") and model.PrimaryPart
  local root = char and char:FindFirstChild("HumanoidRootPart")
  local weld = base and base:FindFirstChildOfClass("Weld")
  if not (char and root and root:IsA("BasePart") and base and weld and weld.Part0 == root) then
   clear(p)
  else
   local old = carried[p]
   if not old or old.char ~= char or old.weld ~= weld then
    clear(p)
    local m = model :: Model
    local size = m:GetExtentsSize()
    local originalScale = m:GetScale()
    carried[p] = { char = char, weld = weld, rest = weld.C0, model = m, scale = originalScale, effects = {} }
    if size.Y > A.CarryMaxHeight then m:ScaleTo(originalScale * A.CarryMaxHeight / size.Y) end
   end
   local state = p:GetAttribute("ThrowState")
   local emoting = Animation.IsEmoting(char)
   local hide = (state == "Aiming" and not emoting) or state == "Thrown" or p:GetAttribute("Training") == true
   for _, part in model:GetDescendants() do
    if part:IsA("BasePart") then part.LocalTransparencyModifier = if hide then 1 else 0 end
    if part:IsA("ParticleEmitter") or part:IsA("Trail") or part:IsA("Beam") or part:IsA("Highlight") or part:IsA("Light") then
     local effects = carried[p].effects
     if effects[part] == nil then effects[part] = (part :: any).Enabled end
     (part :: any).Enabled = if hide then false else effects[part]
    end
   end
   if hide then
    if not carried[p].yielded then Pose.stop(char); carried[p].yielded = true end
    continue
   end
   carried[p].yielded = false
   local rock = math.sin(os.clock() * A.CarryRockRate) * A.CarryRock
   weld.C0 = CFrame.new(0, A.CarryBaseY, -A.CarryForward) * CFrame.Angles(0, 0, rock)
   if emoting then
    -- Follow the animated palms instead of forcing them back to the carry pose.
    local right = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    local left = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
    if right and left and right:IsA("BasePart") and left:IsA("BasePart") then
     local r = right.CFrame:PointToWorldSpace(Vector3.new(0, -right.Size.Y / 2, 0))
     local l = left.CFrame:PointToWorldSpace(Vector3.new(0, -left.Size.Y / 2, 0))
     local at = (r + l) / 2 - Vector3.new(0, A.CarryHandY, 0)
     weld.C0 = CFrame.new(root.CFrame:PointToObjectSpace(at)) * CFrame.Angles(0, 0, rock)
    end
    continue
   end
   local cf = root.CFrame * weld.C0
   for _, side in { "Right", "Left" } do
    local sign = if side == "Right" then 1 else -1
    Pose.reach(char, side, cf:PointToWorldSpace(Vector3.new(sign * A.CarrySide, A.CarryHandY, 0)))
   end
  end
 end
end)
Players.PlayerRemoving:Connect(clear)
