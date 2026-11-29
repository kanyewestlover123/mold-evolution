local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('@lune/roblox')
local serde=require('@lune/serde')
local env={Instance=rb.Instance,Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=rb.CFrame,Color3=rb.Color3,UDim=rb.UDim,UDim2=rb.UDim2,Enum=rb.Enum,Font=rb.Font,NumberRange=rb.NumberRange,NumberSequence=rb.NumberSequence,ColorSequence=rb.ColorSequence}
local function load(path)return luau.load(fs.readFile('src/'..path..'.lua'),{environment=env})()end
local cfg,fmt,builder,motion=load('ReplicatedStorage/Config'),load('ReplicatedStorage/Format'),load('ServerScriptService/MapBuilder'),load('ReplicatedStorage/TrainerMotion')
local map=builder.Build(cfg,fmt,{Workspace=rb.Instance.new('Workspace'),Lighting=rb.Instance.new('Lighting')})
local plot=map.Plots.Plot1
local gallery={}
for i,def in cfg.CrankStations do
 builder.SetStation(plot,i)
 local station=plot.CrankStation
 assert(station.Platform and station.StandSpot and station.Axle and not station:FindFirstChild('Wheel'))
 assert(station:GetAttribute('StationIndex')==i)
 assert(math.abs(station.Ring.Size.Y-cfg.Map.CrankRingRadius*def.Scale*2)<0.01,'ring radius unchanged')
 local state=assert(motion.start(station,cfg.TrainerArt))
 assert(#state.chips==cfg.TrainerArt.ChipCount)
 local seedCount,targetCount=0,0
 for _ in state.seed do seedCount+=1 end
 for _ in state.target do targetCount+=1 end
 assert(seedCount>=2 and seedCount<=12 and targetCount==13)
 local spot=station.StandSpot.CFrame.Position
 local frame=rb.CFrame.lookAt(spot,rb.Vector3.new(station.Axle.CFrame.Position.X,spot.Y,station.Axle.CFrame.Position.Z))
 assert((rb.Vector3.new(state.aim.Position.X,spot.Y,state.aim.Position.Z)-spot).Magnitude>=11,'dummy separated from trainee')
 local ready=motion.hands(frame,0,cfg.TrainerArt)
 local wind=motion.hands(frame,cfg.TrainerArt.WindPhase,cfg.TrainerArt)
 assert((ready-wind).Magnitude>2.5,'readable overhead windup')
 local palmCenter=frame:PointToWorldSpace(rb.Vector3.new(0,1,-1))
 motion.step(state,frame,0.1,palmCenter)
 assert((state.core.CFrame.Position-palmCenter).Magnitude<0.001,'seed follows solved palms')
 motion.stop(state)
 local originals={}
 for _,p in station:GetChildren() do if p:IsA('BasePart') then originals[p]={p.CFrame,p.Transparency} end end
 local count=#station:GetDescendants()
 for rep=1,20 do
  for phase=0,60 do
   local right,left=motion.step(state,frame,phase/60)
   assert((right-frame.Position).Magnitude<5 and (left-frame.Position).Magnitude<5,'reachable hands')
   for p in state.seed do assert(p.CFrame.Position.Magnitude<math.huge) end
   if phase==60 then for p in state.seed do assert(p.LocalTransparencyModifier==1) end end
  end
 end
 assert(#station:GetDescendants()==count,'no per-frame or per-rep instances')
 motion.stop(state)
 for p,old in originals do
  assert((p.CFrame.Position-old[1].Position).Magnitude<0.0001 or p.Name=='ImpactChip' or p.Name=='FlightStreak','restored transforms')
  if p.Name=='ImpactChip' then assert(p.Transparency==1) end
 end
 local origin=station.Platform.CFrame
 local parts={}
 for _,p in station:GetChildren() do
  if p:IsA('BasePart') and p.Transparency<1 and p.Name~='Ring' and p.Name~='RingInner' then
   local vertices={}
   for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
    local v=origin:PointToObjectSpace(p.CFrame:PointToWorldSpace(p.Size*rb.Vector3.new(x,y,z)/2))
    -- Face the target and seed from their open front in the offline QA view.
    table.insert(vertices,{v.Z,v.Y+0.5,-v.X})
   end end end
   table.insert(parts,{name=p.Name,color={p.Color.R,p.Color.G,p.Color.B},vertices=vertices})
  end
 end
 table.insert(gallery,{name=def.Name,parts=parts})
 assert(plot.UpgradeBanner.Cloth and plot.UpgradeBanner.UpgradeRing)
 print(`PASS tier {i}: {seedCount} seed parts, {targetCount} target parts, 20 rapid cycles, reset, bounded pool, upgrade contract`)
end
fs.writeFile('build/s6-trainers.json',serde.encode('json',gallery))
print('PASS S6 motion, five trainer silhouettes, unchanged training rings, upgrade-in-place; offline geometry exported')

