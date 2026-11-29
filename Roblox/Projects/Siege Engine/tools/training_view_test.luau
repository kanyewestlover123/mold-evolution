local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('@lune/roblox')
local env={Instance=rb.Instance,Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum}
local function load(name)return luau.load(fs.readFile('src/ReplicatedStorage/'..name..'.lua'),{environment=env})()end
local cfg,view=load('Config'),load('TrainingView')
local model=rb.Instance.new('Model')
local root=rb.Instance.new('Part');root.Name='HumanoidRootPart';root.CFrame=rb.CFrame.new(0,8,0);root.Parent=model
local hum={WalkSpeed=19,AutoRotate=true,Parent=model,Jump=true,Move=function(self,v)self.lastMove=v end}
local character={FindFirstChild=function(_,n)return model:FindFirstChild(n)end,FindFirstChildOfClass=function()return hum end}
for _,def in cfg.CrankStations do
 local station=rb.Instance.new('Model')
 for _,name in {'StandSpot','Axle','Wheel','Platform'} do
  local p=rb.Instance.new('Part');p.Name=name;p.CFrame=rb.CFrame.new(if name=='StandSpot' then 4.2*def.Scale else 0,8,0);p.CanCollide=true;p.Parent=station
 end
 local camera={CameraType=rb.Enum.CameraType.Custom,CameraSubject=model,CFrame=rb.CFrame.new(0,20,30),FieldOfView=74,ViewportSize=rb.Vector2.new(390,844)}
 local original=camera.CFrame
 local beforeY=root.CFrame.Position.Y
 local state=assert(view.start(character,station,camera,cfg.InteractionArt))
 assert(hum.WalkSpeed==0 and not hum.AutoRotate)
 assert(not station.Wheel.CanCollide and station.Platform.CanCollide)
 assert(not state.position.RigidityEnabled,'rigid alignment ignores vertical force limit')
 assert(state.position.ForceLimitMode==rb.Enum.ForceLimitMode.PerAxis and state.position.ForceRelativeTo==rb.Enum.ActuatorRelativeTo.World)
 assert(state.position.MaxAxesForce.Y==0 and state.position.MaxAxesForce.X>0 and state.position.MaxAxesForce.Z>0,'horizontal hold cannot lift character')
 assert(root.CFrame.Position.Y==beforeY,'training entry must not raise the character')
 assert(root.CFrame.Position.Y-station.Platform.CFrame.Position.Y<12,'held inside unchanged server height check')
 view.step(state);assert(hum.lastMove==rb.Vector3.zero and not hum.Jump)
 for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390)} do
  camera.ViewportSize=size;view.camera(state)
  assert(camera.CameraType==rb.Enum.CameraType.Scriptable and camera.FieldOfView==cfg.InteractionArt.TrainingCameraFov)
  assert(camera.CFrame.Position.Magnitude<math.huge)
 end
 view.stop(state)
 assert(hum.WalkSpeed==19 and hum.AutoRotate and station.Wheel.CanCollide)
 assert(#root:GetChildren()==0,'all hold objects removed')
 assert(camera.CameraType==rb.Enum.CameraType.Custom and camera.FieldOfView==74 and camera.CFrame==original)
 for retry=1,5 do
  local entryY=root.CFrame.Position.Y
  local again=assert(view.start(character,station,camera,cfg.InteractionArt))
  assert(root.CFrame.Position.Y==entryY,'repeated entry or upgrade must not accumulate height')
  root.CFrame=root.CFrame-rb.Vector3.yAxis*0.1
  view.step(again)
  assert(again.frame.Position.Y==root.CFrame.Position.Y,'camera frame follows grounding')
  view.stop(again)
 end
 local second=assert(view.start(character,station,camera,cfg.InteractionArt));view.camera(second)
 view.stop(second,false);assert(camera.CameraType==rb.Enum.CameraType.Scriptable,'reward camera ownership respected')
 station:Destroy()
end
assert(not fs.readFile('src/StarterPlayerScripts/PenClient.client.lua'):find('GardenModels.build',1,true),'garden boxes no longer instantiated')
assert(cfg.GardenArt.SoilTop==0,'plants walk on grass')
assert(cfg.InteractionArt.TrainingGroundClearance==0 and cfg.TrainerArt.BodyLean==0,'no deliberate lift or torso lean')
assert(not fs.readFile('src/StarterPlayerScripts/TrainingUi.client.lua'):find('InteractionPose.trainBody(',1,true),'training moves arms without torso tilt')
print('PASS: all five station tiers hold, movement suppression, phone/landscape camera, collision/control/camera restoration, repeated entry, reveal ownership and box removal. Physics and native jump require Studio playtest.')
