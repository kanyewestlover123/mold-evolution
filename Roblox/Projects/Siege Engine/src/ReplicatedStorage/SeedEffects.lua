--!strict
-- S10 authored geometry effects. Fixed allocations, no stock particle textures.
local Effects = {}
local UP = Vector3.new(0,1,0)
local function bit(parent: Instance, name: string, color: Color3): Part
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Material=Enum.Material.SmoothPlastic;p.Color=color;p.Transparency=1
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end
function Effects.flight(cfg: any, seed: Model, index: number): any
 local A=cfg.VisualFinish.SeedFx
 local folder=Instance.new("Folder");folder.Name="AuthoredFlightFX";folder.Parent=seed
 local s={folder=folder,tail={},orbit={},index=index,diameter=seed:GetAttribute("Diameter") or 1}
 for i=1,A.Segments[index] or 0 do table.insert(s.tail,bit(folder,"Comet"..i,A.Palette[index])) end
 for i=1,A.Orbit[index] or 0 do table.insert(s.orbit,bit(folder,"Satellite"..i,if i%2==0 then cfg.UI.Gold else A.Palette[index])) end
 return s
end
function Effects.updateFlight(cfg: any, s: any, pos: Vector3, t: number, active: boolean, sample: (number)->Vector3)
 local A=cfg.VisualFinish.SeedFx
 local d=s.diameter
 for i,p in s.tail do
  if not active then p.Transparency=1;continue end
  local u=i/(#s.tail+1)
  local here=sample(t-i*A.TailSpacing)
  local before=sample(t-(i+1)*A.TailSpacing)
  local delta=here-before
  p.Transparency=A.Fade+u*(1-A.Fade)
  p.Size=Vector3.new(A.Width*d*(1-u),A.Width*d*(1-u),math.max(A.Width,delta.Magnitude*A.TailLength))
  if delta.Magnitude>0.001 then p.CFrame=CFrame.lookAt((here+before)/2,here) else p.CFrame=CFrame.new(here) end
 end
 for i,p in s.orbit do
  if not active then p.Transparency=1;continue end
  local a=i/#s.orbit*math.pi*2+t*A.Speed
  local radius=d*A.Radius
  local location=pos+Vector3.new(math.cos(a)*radius,math.sin(a)*radius,A.Lift*d*math.sin(a*2))
  p.Transparency=A.Fade/2
  p.Size=Vector3.new(A.OrbitSize,A.OrbitSize,A.OrbitSize)*d
  p.CFrame=CFrame.new(location)*CFrame.Angles(a,a,a)
 end
end
function Effects.reveal(cfg: any,parent: Instance,color: Color3,tier: number): any
 local A=cfg.VisualFinish.Reveal
 local s={rays={},tier=tier}
 -- A quiet common reveal and a crown of rotating shards for the higher rarities.
 local count=if tier<3 then 0 else math.min(A.Rays,tier*3)
 for i=1,count do table.insert(s.rays,bit(parent,"RarityShard"..i,if i%3==0 then cfg.UI.Gold else color)) end
 return s
end
function Effects.updateReveal(cfg: any,s: any,feet: Vector3,height: number,scale: number,t: number,wake: number)
 local A=cfg.VisualFinish.Reveal
 local since=t-wake
 for i,p in s.rays do
  if since<0 then p.Transparency=1;continue end
  local u=math.clamp(since/A.BurstSeconds,0,1)
  local a=i/#s.rays*math.pi*2+since*A.Speed
  local radius=A.Radius*scale*(0.45+u*.55)
  local y=height*(.3+.45*((i%3)/2))+math.sin(a*2)*scale*.25
  p.CFrame=CFrame.new(feet+Vector3.new(math.cos(a)*radius,y,math.sin(a)*radius))*CFrame.Angles(a*.4,a,math.pi/4)
  p.Size=Vector3.new(A.ShardWidth,A.ShardHeight*(.6+.4*math.sin(a)^2),A.ShardWidth)*scale
  p.Transparency=A.Fade+.18*math.sin(a)^2
 end
end
return Effects
