local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('@lune/roblox')
local h=require('./s5_ui_test')
local me,env=h.me,h.env
local mt=getmetatable(h.new('Model'));local oldIndex=mt.__index
mt.__index=function(self,key)
 if key=='GetExtentsSize' then return function()return rb.Vector3.new(4,8,4)end end
 if key=='ScaleTo' then return function(_,value)self.scale=value end end
 if key=='GetScale' then return function()return self.scale or 1 end end
 if key=='FindFirstChildWhichIsA' then return function(_,class,recursive) for _,c in (if recursive then self:GetDescendants() else self:GetChildren()) do if c.ClassName==class then return c end end end end
 if key=='PivotTo' then return function(_,cf)
  local delta=cf*self.PrimaryPart.CFrame:Inverse()
  for _,p in self:GetDescendants() do if p:IsA('BasePart') then p.CFrame=delta*p.CFrame end end
 end end
 return oldIndex(self,key)
end
local reach,stops=0,0
local pose={reach=function()reach+=1 end,stop=function()stops+=1 end}
local oldRequire=env.require
local emoting=false
env.require=function(obj)
 if obj.Name=='InteractionPose' then return pose end
 if obj.Name=='ThrowAnimation' then return {bind=function()end,play=function()end,IsEmoting=function()return emoting end} end
 return oldRequire(obj)
end
h.child(h.rs,'ModuleScript','ThrowAnimation')
local char=me.Character
local model=h.child(char,'Model','CarriedCritter')
local root=char.HumanoidRootPart
local core=h.child(model,'Part','Core');model.PrimaryPart=core
local leaf=h.child(model,'Part','Leaf')
local aura=h.child(core,'ParticleEmitter','Aura');aura.Enabled=true
local disabled=h.child(core,'ParticleEmitter','Inactive');disabled.Enabled=false
local weld=h.child(core,'Weld','CarryWeld');weld.Part0=root;weld.C0=rb.CFrame.new(0,1,-2)
local rest=weld.C0
luau.load(fs.readFile('src/StarterPlayerScripts/CarryPresentation.client.lua'),{environment=env})()
local pre=h.services.RunService.PreSimulation
me:SetAttribute('ThrowState','Idle');pre:Fire();assert(reach==2 and model.scale<1)
for _,state in {'Aiming','Thrown'} do
 me:SetAttribute('ThrowState',state);local before=reach;pre:Fire()
 assert(reach==before and core.LocalTransparencyModifier==1 and leaf.LocalTransparencyModifier==1,'carry yields both arms and hides during throw')
end
me:SetAttribute('ThrowState','Idle');pre:Fire();assert(core.LocalTransparencyModifier==0 and reach==4,'cancel/finish restores carry')
me:SetAttribute('Training',true)
local beforeReach,beforeStops=reach,stops
pre:Fire();assert(reach==beforeReach and core.LocalTransparencyModifier==1,'training hides carried plant and yields its arms')
local released=stops
pre:Fire();pre:Fire();assert(stops==released,'carry never resets trainer joints every frame')
assert(not aura.Enabled and not disabled.Enabled,'hidden carried plant has no floating aura')
me:SetAttribute('Training',false);pre:Fire();assert(reach==beforeReach+2 and core.LocalTransparencyModifier==0 and aura.Enabled and not disabled.Enabled,'training exit restores held plant and original effect states')
local right=h.child(char,'Part','RightHand');right.Size=rb.Vector3.new(1,1,1);right.CFrame=rb.CFrame.new(1,6,0)
local left=h.child(char,'Part','LeftHand');left.Size=rb.Vector3.new(1,1,1);left.CFrame=rb.CFrame.new(-1,6,0)
local beforeEmote=reach
emoting=true;pre:Fire()
assert(reach==beforeEmote and core.LocalTransparencyModifier==0,'emote keeps the plant visible and yields both arms')
assert(math.abs(weld.C0.Position.Y-(5.5-h.cfg.InteractionArt.CarryHandY))<0.001,'plant follows the raised palms during an emote')
me:SetAttribute('ThrowState','Aiming');pre:Fire()
assert(reach==beforeEmote and core.LocalTransparencyModifier==0,'automatic re-aim after reveal does not hide the celebration plant')
me:SetAttribute('ThrowState','Thrown');pre:Fire()
assert(core.LocalTransparencyModifier==1,'actual throws still hide the plant during an emote')
me:SetAttribute('ThrowState','Idle')
emoting=false;pre:Fire();assert(reach==beforeEmote+2,'carry pose resumes after the emote')
model.Parent=nil;pre:Fire();assert(weld.C0==rest and stops>0,'removed model cleanup')
local remote=h.child(h.rs.Remotes,'RemoteEvent','Launch')
h.setClock(100)
luau.load(fs.readFile('src/StarterPlayerScripts/LaunchVisuals.client.lua'),{environment=env})()
local function shot(extra)
 return {userId=me.UserId,ball=1,extra=extra,from=rb.Vector3.new(0,5,0),to=rb.Vector3.new(0,0,100),rest=rb.Vector3.new(0,0,105),flyAt=101,flight=2,distance=100,apex=20}
end
local render=h.services.RunService.RenderStepped
remote.OnClientEvent:Fire('Shot',shot(1))
local fx=h.ws.LaunchFX
assert(fx:FindFirstChild('ExtraSeed'),'extra seed created')
h.setClock(102);render:Fire()
local main
for _,c in fx:GetChildren() do if c:IsA('Model') and c.Name~='ExtraSeed' then main=c end end
assert(main)
assert((fx.ExtraSeed.PrimaryPart.CFrame.Position-main.PrimaryPart.CFrame.Position-h.cfg.StoreArt.ExtraSeedOffset).Magnitude<0.01,'parallel flight offset')
remote.OnClientEvent:Fire('Shot',shot(0));assert(not fx:FindFirstChild('ExtraSeed'),'replacement cleans second seed')
remote.OnClientEvent:Fire('Shot',shot(1));me.CharacterAdded:Fire();assert(not fx:FindFirstChild('ExtraSeed'),'respawn cleans second seed')
remote.OnClientEvent:Fire('Shot',shot(1));h.setClock(200);render:Fire();assert(not fx:FindFirstChild('ExtraSeed'),'expiry cleans second seed')
print('PASS S9 motion: carry arm yield/hide/restore/cleanup; actual two-seed flight position, replacement/respawn/expiry cleanup.')
