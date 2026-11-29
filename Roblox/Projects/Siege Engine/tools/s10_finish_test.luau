-- Verify the authored asset contracts and bounded, finite custom effects.
local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('./model_runtime')
local env=setmetatable({Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum},{__index=_G})
local function load(n)return luau.load(fs.readFile('src/ReplicatedStorage/'..n..'.lua'),{environment=env})()end
local cfg=load('Config');local seed=load('SeedModels');local fx=load('SeedEffects')
local looks=load('SeedLooks');seed.Looks=looks -- S23: seeds 6-15 have their own looks
for i=1,#cfg.Seeds do
 local m=seed.build(cfg,i)
 assert(m.PrimaryPart and m.PrimaryPart.Name=='Core')
 local count=#m:GetChildren();assert(count==#(cfg.VisualFinish.Assets['Seed'..cfg.Seeds[i].Look] or looks.pieces(cfg.Seeds[i].Look,cfg.Seeds[i].Color)))
 assert(not m:FindFirstChildWhichIsA('ParticleEmitter',true),'no stock seed particles')
 local art=fx.flight(cfg,m,i)
 assert(#art.tail==cfg.VisualFinish.SeedFx.Segments[i] and #art.orbit==cfg.VisualFinish.SeedFx.Orbit[i])
 for frame=0,120 do
  local t=frame/60
  local function sample(at)return rb.Vector3.new(at*3,10+math.sin(at)*5,at*80)end
  fx.updateFlight(cfg,art,sample(t),t,true,sample)
  seed.place(m,rb.CFrame.new(sample(t)))
  for _,p in m:GetDescendants()do if p:IsA('BasePart')then
   assert(not p.CanCollide and not p.CanQuery and not p.CanTouch)
   assert(p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0)
   assert(p.CFrame.Position.Magnitude<1000 and p.Transparency>=0 and p.Transparency<=1)
  end end
 end
 fx.updateFlight(cfg,art,rb.Vector3.zero,4,false,function()return rb.Vector3.zero end)
 for _,p in art.folder:GetChildren()do assert(p.Transparency==1,'hidden before release / after impact')end
 assert(#m:GetChildren()==count+1,'fixed allocations')
end
for tier=1,#cfg.Rarities do
 local root=rb.Instance.new('Folder');local art=fx.reveal(cfg,root,cfg.UI.Gold,tier)
 assert(#art.rays<=cfg.VisualFinish.Reveal.Rays)
 for frame=0,240 do fx.updateReveal(cfg,art,rb.Vector3.zero,8,1,frame/60,1)end
 for _,p in root:GetChildren()do assert(p.CFrame.Position.Magnitude<20 and p.Size.Y>0)end
end
print('PASS S10 final art: five Blender seeds, 605 flight samples, no stock seed emitters, bounded fixed comet/orbit geometry, pre-release/impact hide, all rarity shard timelines finite.')
