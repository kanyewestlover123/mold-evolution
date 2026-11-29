--!strict
-- S6 client presentation. One reusable seed and bounded chip pool per trainer.
local TrainerMotion = {}
function TrainerMotion.start(station: Model, cfg: any): any
 local core, target = station:FindFirstChild("SeedCore"), station:FindFirstChild("TargetBody")
 if not (core and core:IsA("BasePart") and target and target:IsA("BasePart")) then return nil end
 local state = {station=station, cfg=cfg, seed={}, target={}, chips={}, trails={}, core=core, aim=target.CFrame, hit=target.CFrame.Position+target.CFrame.RightVector*target.Size.X*0.55, rest=core.CFrame, react=nil}
 local baseY = math.huge
 for _,p in station:GetChildren() do
  if p:IsA("BasePart") then
   if p.Name:sub(1,4)=="Seed" then state.seed[p]=core.CFrame:ToObjectSpace(p.CFrame)
   elseif p.Name:sub(1,6)=="Target" then state.target[p]=target.CFrame:ToObjectSpace(p.CFrame); baseY=math.min(baseY,p.CFrame.Position.Y-p.Size.Y/2)
   elseif p.Name=="FlightStreak" then table.insert(state.trails,p)
   elseif p.Name=="ImpactChip" then table.insert(state.chips,p) end
  end
 end
 -- S22: the dummy tips over from its feet (the lowest Target part), not its middle
 local tp = target.CFrame.Position
 if baseY == math.huge then baseY = tp.Y - target.Size.Y/2 end
 state.base = CFrame.new(tp.X, baseY, tp.Z) * target.CFrame.Rotation
 return state
end
-- S22: the dummy reacts. "Spin" = a crit rep spins it round; "Flat" = a level-up
-- knocks it flat on its back, then it pops back up with a bounce.
function TrainerMotion.react(state: any, kind: string)
 if state.react and state.react.kind == "Flat" and kind == "Spin" then return end -- don't cut a knock-down short
 state.react = {kind=kind, at=os.clock()}
end
local function reaction(state: any): (number, number)
 local r = state.react
 if not r then return 0, 0 end
 local D = state.cfg.Dummy or {}
 local t = os.clock() - r.at
 if r.kind == "Spin" then
  local len = D.SpinSeconds or 0.55
  if t >= len then state.react = nil; return 0, 0 end
  local k = t/len
  return 0, (1-(1-k)^3) * math.pi * 2 * (D.SpinTurns or 1)
 end
 local fall, lie, rise = D.FallSeconds or 0.16, D.LieSeconds or 0.45, D.RiseSeconds or 0.4
 local angle = math.rad(D.FallDegrees or 85)
 if t < fall then return (t/fall)^2 * angle, 0 end
 if t < fall+lie then return angle - math.sin((t-fall)/lie*math.pi)*0.08*angle*(1-(t-fall)/lie), 0 end
 if t < fall+lie+rise then
  local k = (t-fall-lie)/rise
  -- back up past straight, then settle (a springy pop)
  return angle*(1-k) - math.sin(k*math.pi)*math.rad(D.OvershootDegrees or 14), 0
 end
 state.react = nil
 return 0, 0
end
-- Shared trajectory drives the body, palms and seed, with a continuous release.
function TrainerMotion.hands(frame: CFrame, phase: number, a: any): (Vector3, Vector3, number)
 local ready=Vector3.new(0,a.HandHeight,-a.HandForward)
 local wind=Vector3.new(0,a.WindHeight,-a.WindBack)
 local release=Vector3.new(0,a.ReleaseHeight,-a.ReleaseForward)
 local follow=Vector3.new(0,a.FollowHeight,-a.FollowForward)
 local function smooth(t: number): number return t*t*(3-2*t) end
 local center,lean
 if phase<a.WindPhase then
  local t=smooth(phase/a.WindPhase);center=ready:Lerp(wind,t);lean=-a.BodyLean*t
 elseif phase<a.Release then
  local t=smooth((phase-a.WindPhase)/(a.Release-a.WindPhase));center=wind:Lerp(release,t);lean=a.BodyLean*(2*t-1)
 elseif phase<a.RecoverPhase then
  local t=smooth((phase-a.Release)/(a.RecoverPhase-a.Release));center=release:Lerp(follow,t);lean=a.BodyLean
 else
  local t=smooth((phase-a.RecoverPhase)/(1-a.RecoverPhase));center=follow:Lerp(ready,t);lean=a.BodyLean*(1-t)
 end
 local right=frame:PointToWorldSpace(center+Vector3.xAxis*a.HandSpacing)
 local left=if phase<a.Release then frame:PointToWorldSpace(center-Vector3.xAxis*a.HandSpacing) else frame:PointToWorldSpace(ready-Vector3.xAxis*a.HandSpacing)
 return right,left,lean
end
function TrainerMotion.step(state: any, frame: CFrame, phase: number, palmCenter: Vector3?): (Vector3, Vector3)
 local a=state.cfg
 local right,left=TrainerMotion.hands(frame,phase,a)
 local release=frame:PointToWorldSpace(Vector3.new(0,a.ReleaseHeight,-a.ReleaseForward))
 local cf=CFrame.new(palmCenter or (right+left)/2)*frame.Rotation
 local hit=state.hit
 if phase<a.Release then
  state.release=cf.Position
 else
  local hand=state.release or release
  local t=math.clamp((phase-a.Release)/(a.Impact-a.Release),0,1)
  cf=CFrame.new(hand:Lerp(hit,t)+Vector3.yAxis*math.sin(t*math.pi)*a.ArcHeight)*frame.Rotation*CFrame.Angles(t*a.Spin,0,t*a.Spin*0.3)
 end
 for p,rel in state.seed do
  p.CFrame=cf*rel
  p.LocalTransparencyModifier=if phase>=a.Impact then 1 else 0
 end
 for i,p in state.trails do
  p.Transparency=if phase>a.Release and phase<a.Impact then 0.25+i*0.15 else 1
  local back=(hit-release).Unit
  local at=cf.Position-back*(i*a.TrailLength*0.7)+frame.RightVector*(i-2)*0.3
  p.CFrame=CFrame.lookAt(at,at+back)
 end
 local k=math.clamp((phase-a.Impact)/(1-a.Impact),0,1)
 local kick=math.sin(k*math.pi)*(1-k)
 local fall,spin=reaction(state)
 local base=state.base or state.aim
 local targetCF=base*CFrame.Angles(0,0,fall)*CFrame.Angles(0,spin,0)*base:ToObjectSpace(state.aim)*CFrame.Angles(0,0,kick*a.Recoil)*CFrame.new(0,kick*a.RecoilLift,0)
 for p,rel in state.target do p.CFrame=targetCF*rel end
 for i,p in state.chips do
  local theta=i/#state.chips*math.pi*2
  p.Transparency=if phase<a.Impact then 1 else k
  p.CFrame=CFrame.new(hit+Vector3.new(math.cos(theta)*k*a.ChipTravel,math.sin(k*math.pi)*a.ChipLift,math.sin(theta)*k*a.ChipTravel))*CFrame.Angles(k*a.Spin,i,k*a.Spin)
 end
 return right,left
end
function TrainerMotion.stop(state: any)
 for p,rel in state.seed do if p.Parent then p.CFrame=state.rest*rel;p.LocalTransparencyModifier=0 end end
 state.react=nil
 for p,rel in state.target do if p.Parent then p.CFrame=state.aim*rel end end
 for _,list in {state.chips,state.trails} do
  for _,p in list do if p.Parent then p.Transparency=1 end end
 end
end
return TrainerMotion
