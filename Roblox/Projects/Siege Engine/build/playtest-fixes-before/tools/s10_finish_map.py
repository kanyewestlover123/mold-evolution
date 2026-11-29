from pathlib import Path
p=Path(__file__).resolve().parents[1]/'src/ServerScriptService/MapBuilder.lua'
s=p.read_text()
code='''
-- S10 presentation-only finish, also applied to the normal saved place.
-- Idempotent. Never moves a gameplay marker, spawn, fence, pad or garden.
function MapBuilder.Polish(config: any,map: Model)
 local A=config.VisualFinish
 if not A or map:FindFirstChild("S10AuthoredScenery") then return end
 local decor=Instance.new("Folder");decor.Name="S10AuthoredScenery";decor.Parent=map
 local M=config.Map
 local depth=M.FrontAreaDepth+(M.PlotCount/2)*M.PlotWidth+M.BackAreaDepth
 local half=M.WalkwayWidth/2+M.PlotYardDepth+M.PenSize+2
 local art=A.Map
 local function asset(name: string,at: Vector3,scale: number)
  local model=Instance.new("Model");model.Name=name;model.Parent=decor
  for _,piece in A.Assets[name] do
   local p=Instance.new("Part");p.Name=piece.Name;p.Size=piece.Size*scale
   p.CFrame=CFrame.new(at+piece.At*scale)*CFrame.Angles(0,0,piece.Tilt)
   p.Color=piece.Color;p.Material=Enum.Material.Plastic;p.TopSurface=Enum.SurfaceType.Studs;p.BottomSurface=Enum.SurfaceType.Smooth
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=model
  end
 end
 for _,side in {-1,1} do
  asset("SeedMonument",Vector3.new(side*(half-art.SeedInset),M.RidgeHeight,art.SeedZ),art.SeedScale)
  asset("BlossomTree",Vector3.new(side*(half-art.TreeInset),M.RidgeHeight,-depth+art.TreeBack),art.TreeScale)
  asset("FlowerBox",Vector3.new(side*(M.WalkwayWidth/2+art.FlowersInset),M.RidgeHeight,-depth+art.FlowersBack),art.FlowerScale)
 end
 -- Planned first-zone rhythm: raised blossom accents outside the flight corridor.
 local band=config.Bands[1]
 for z=art.ValleySpacing/2,config.Bands[2].Start-art.ValleySpacing/2,art.ValleySpacing do
  for _,side in {-1,1} do
   asset("BlossomTree",Vector3.new(side*((band.ChannelHalf or M.ChannelHalf)+art.ValleyOffset),M.LedgeHeight,z),art.ValleyScale)
  end
 end
 -- Existing tree volumes gain tiered canopy edges rather than stacked cubes.
 local originals=map:GetDescendants()
 for _,tree in originals do
  if tree:IsA("Model") and tree.Name=="Tree" then
   local leaves=tree:FindFirstChild("Leaves")
   if leaves and leaves:IsA("BasePart") then
    local size=leaves.Size;local cf=leaves.CFrame
    for _,side in {-1,1} do
     local p=leaves:Clone();p.Name="CanopyLobe";p.Size=Vector3.new(size.X*.5,size.Y*.6,size.Z*.8)
     p.CFrame=cf*CFrame.new(side*size.X*.35,size.Y*.22,side*size.Z*.12)
     p.Color=leaves.Color:Lerp(config.Colors.AwningB,.1);p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=tree
    end
    leaves.Size=Vector3.new(size.X*art.CanopyWidth,size.Y*.8,size.Z)
   end
  end
 end
end

'''
assert '\nreturn MapBuilder' in s
s=s.replace('\nreturn MapBuilder','\n'+code+'return MapBuilder')
s=s.replace('\tsetupLighting(lightingRef, config.Lighting)','\tsetupLighting(lightingRef, config.Lighting)\n MapBuilder.Polish(config,map)')
p.write_text(s)
print('S10 map composition adapter added')
