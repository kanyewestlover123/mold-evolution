--!strict
-- Bounded, client-only ground chevrons. No pathfinding or gameplay decisions.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Config = require(RS:WaitForChild("Config"))
local View = require(RS:WaitForChild("ProgressPresentation"))
local A = Config.ProgressArt
local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "QuestGuide", Workspace
local parts = {}
for i=1,A.GuideCount do
 local pair = {}
 for side=-1,1,2 do
  local p = Instance.new("Part")
  p.Name, p.Anchored = "Chevron"..i,true
  p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow = false,false,false,false
  p.Material,p.Color,p.Transparency = Enum.Material.SmoothPlastic,A.Yellow,1
  p.Size = Vector3.new(A.GuideWidth,A.GuideThickness,A.GuideLength)
  p.Parent = folder
  table.insert(pair,{part=p,side=side})
 end
 table.insert(parts,pair)
end
local elapsed = 0
local connection = RunService.Heartbeat:Connect(function(dt: number)
 elapsed += dt
 if elapsed < A.GuideRefresh then return end
 elapsed = 0
 local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
 local target = View.position(View.target(map,me))
 local show = View.guideVisible(me) and root ~= nil and target ~= nil
 local distance, direction = 0,Vector3.zero
 if show and root and target then
  local delta = Vector3.new(target.X-root.Position.X,0,target.Z-root.Position.Z)
  distance = delta.Magnitude
  if distance > A.GuideArrival then direction = delta.Unit else show = false end
 end
 local ray = RaycastParams.new()
 ray.FilterType = Enum.RaycastFilterType.Exclude
 local excluded: {Instance} = {folder}
 if me.Character then table.insert(excluded,me.Character) end
 ray.FilterDescendantsInstances = excluded
 ray.RespectCanCollide = true
 for i,pair in parts do
  local along = A.GuideStart+(i-1)*A.GuideSpacing
  local enabled = show and along < distance-A.GuideArrival
  local hit = nil
  if enabled and root then
   local at = root.Position + direction*along
   hit = Workspace:Raycast(at+Vector3.new(0,A.GuideRayUp,0),Vector3.new(0,-A.GuideRayDepth,0),ray)
  end
  for _, entry in pair do
   entry.part.Transparency = if enabled and hit then 0 else 1
   if enabled and hit then
    local base = CFrame.lookAt(hit.Position+Vector3.new(0,A.GuideHeight,0),hit.Position+direction+Vector3.new(0,A.GuideHeight,0))
    entry.part.CFrame = base*CFrame.new(entry.side*A.GuideWidth/4,0,A.GuideLength/4)*CFrame.Angles(0,-entry.side*math.pi/4,0)
   end
  end
 end
end)
script.Destroying:Connect(function() connection:Disconnect(); folder:Destroy() end)
