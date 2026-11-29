--!strict
-- Local training hold/camera. Server Training, XP and ring checks remain authoritative.
local TrainingView = {}
function TrainingView.start(character: Model, station: Model, camera: Camera?, cfg: any): any
 local root = character:FindFirstChild("HumanoidRootPart")
 local hum = character:FindFirstChildOfClass("Humanoid")
 local spot, axle = station:FindFirstChild("StandSpot"), station:FindFirstChild("Axle")
 if not (root and root:IsA("BasePart") and hum and spot and spot:IsA("BasePart") and axle and axle:IsA("BasePart") and camera) then return nil end
 local at = Vector3.new(spot.CFrame.Position.X, root.CFrame.Position.Y, spot.CFrame.Position.Z)
 local frame = CFrame.lookAt(at, Vector3.new(axle.CFrame.Position.X, at.Y, axle.CFrame.Position.Z))
 local state = { character=character, station=station, root=root, hum=hum, frame=frame, cfg=cfg,
  walk=hum.WalkSpeed, rotate=hum.AutoRotate, cameraObject=camera, cameraType=camera.CameraType,
  cameraSubject=camera.CameraSubject, cameraFrame=camera.CFrame, fov=camera.FieldOfView, collisions={} }
 -- Moving decorative parts must never knock the trainee away.
 for _,part in station:GetDescendants() do
  if part:IsA("BasePart") and part.Name ~= "Platform" then
   state.collisions[part] = part.CanCollide
   part.CanCollide = false
  end
 end
 root.CFrame = frame
 root.AssemblyLinearVelocity = Vector3.zero
 root.AssemblyAngularVelocity = Vector3.zero
 local attachment = Instance.new("Attachment")
 attachment.Name = "TrainingHold"
 attachment.Parent = root
 local position = Instance.new("AlignPosition")
 position.Mode = Enum.PositionAlignmentMode.OneAttachment
 position.Attachment0 = attachment
 position.Position = at
 position.MaxForce = cfg.TrainingHoldForce
 position.Responsiveness = cfg.TrainingHoldResponse
 -- Hold X/Z only. Gravity and Humanoid floor contact own the vertical axis.
 -- Rigid mode bypasses force limits and would suspend the character in midair.
 position.ApplyAtCenterOfMass = true
 position.RigidityEnabled = false
 position.ForceLimitMode = Enum.ForceLimitMode.PerAxis
 position.ForceRelativeTo = Enum.ActuatorRelativeTo.World
 position.MaxAxesForce = Vector3.new(cfg.TrainingHoldForce, 0, cfg.TrainingHoldForce)
 position.Parent = root
 local rotation = Instance.new("AlignOrientation")
 rotation.Mode = Enum.OrientationAlignmentMode.OneAttachment
 rotation.Attachment0 = attachment
 rotation.CFrame = frame.Rotation
 rotation.MaxTorque = cfg.TrainingHoldForce
 rotation.Responsiveness = cfg.TrainingHoldResponse
 rotation.RigidityEnabled = true
 rotation.Parent = root
 state.attachment, state.position, state.rotation = attachment, position, rotation
 hum.WalkSpeed, hum.AutoRotate = 0, false
 return state
end
function TrainingView.step(state: any)
 state.frame = CFrame.new(state.frame.Position.X, state.root.CFrame.Position.Y, state.frame.Position.Z) * state.frame.Rotation
 state.hum:Move(Vector3.zero, false)
 -- JumpRequest remains connected; keep the native phone jump control available.
 state.hum.Jump = false
end
function TrainingView.camera(state: any)
 local camera, cfg = state.cameraObject, state.cfg
 local aspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
 local fit = math.max(1, cfg.TrainingCameraPortraitFit / aspect)
 local axle = state.station:FindFirstChild("Axle")
 local target = if axle and axle:IsA("BasePart") then (axle.CFrame.Position + state.frame.Position) / 2 else state.frame.Position
 target += Vector3.yAxis * cfg.TrainingCameraFocusY
 -- S22: keep the camera on the open walkway side of the trainer
 local side = cfg.TrainingCameraSide
 local toward = state.station:GetAttribute("CameraToward")
 if typeof(toward) == "Vector3" and state.frame.RightVector:Dot(toward) < 0 then side = -side end
 local offset = state.frame.RightVector * side - state.frame.LookVector * cfg.TrainingCameraBack
 camera.CameraType = Enum.CameraType.Scriptable
 camera.FieldOfView = cfg.TrainingCameraFov
 camera.CFrame = CFrame.lookAt(target + (offset + Vector3.yAxis * cfg.TrainingCameraUp) * fit, target)
 camera.Focus = CFrame.new(target)
end
function TrainingView.stop(state: any, restoreCamera: boolean?)
 state.position:Destroy(); state.rotation:Destroy(); state.attachment:Destroy()
 for part, collide in state.collisions do if part.Parent then part.CanCollide = collide end end
 if state.hum.Parent then state.hum.WalkSpeed, state.hum.AutoRotate = state.walk, state.rotate end
 if state.root.Parent then
  state.root.AssemblyLinearVelocity = Vector3.zero
  state.root.AssemblyAngularVelocity = Vector3.zero
 end
 local camera = state.cameraObject
 -- Do not overwrite a reward/reveal camera that took over meanwhile.
 if restoreCamera ~= false and camera.CameraType == Enum.CameraType.Scriptable then
  camera.CameraType = state.cameraType
  camera.CameraSubject = state.cameraSubject
  camera.CFrame = state.cameraFrame
  camera.FieldOfView = state.fov
 end
end
return TrainingView
