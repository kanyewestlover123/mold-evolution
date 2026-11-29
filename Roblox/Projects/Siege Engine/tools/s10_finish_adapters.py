from pathlib import Path
R=Path(__file__).resolve().parents[1]
def edit(path,old,new):
 p=R/path;s=p.read_text();assert old in s,(path,old[:70]);p.write_text(s.replace(old,new))
edit('src/StarterPlayerScripts/LaunchVisuals.client.lua','local ThrowAnimation = require','local SeedEffects = require(ReplicatedStorage:WaitForChild("SeedEffects"))\nlocal ThrowAnimation = require')
edit('src/StarterPlayerScripts/LaunchVisuals.client.lua','local function addTrail(m: Model, index: number)\n','local function addTrail(m: Model, index: number)\n if index >= 3 then return end -- higher tiers use authored geometric comet wakes\n')
edit('src/StarterPlayerScripts/LaunchVisuals.client.lua','landed: boolean }','landed: boolean, art: any? }')
edit('src/StarterPlayerScripts/LaunchVisuals.client.lua','\t\t\tseed = seed,','\t\t\tseed = seed,\n            art = SeedEffects.flight(Config,seed,data.ball),')
edit('src/StarterPlayerScripts/LaunchVisuals.client.lua','math.min(t, f.touchAt) - f.data.flyAt) * 9','math.min(t, f.touchAt) - f.data.flyAt) * Config.VisualFinish.FlightSpin[f.data.ball]')
edit('src/StarterPlayerScripts/LaunchVisuals.client.lua','\t\tSeedModels.place(f.seed, CFrame.new(pos)', '''        if f.art then
         local cam=Workspace.CurrentCamera
         local visible=t>=f.data.flyAt and t<f.touchAt and (not cam or (cam.CFrame.Position-pos).Magnitude<Config.VisualFinish.SeedFx.MaxVisibleDistance)
         SeedEffects.updateFlight(Config,f.art,pos,t,visible,function(at)
          local sample=flightPos(f,math.max(f.data.flyAt,at));return sample
         end)
        end
\t\tSeedModels.place(f.seed, CFrame.new(pos)''')
# Reveal custom geometry lives in the existing disposable reveal folder.
p=R/'src/StarterPlayerScripts/CritterUi.client.lua';s=p.read_text()
s=s.replace('local PlantModels = require','local SeedEffects = require(ReplicatedStorage:WaitForChild("SeedEffects"))\nlocal PlantModels = require')
needle='\t\tlocal cardShown = false'
assert needle in s
s=s.replace(needle,'''        local rarityGeometry = SeedEffects.reveal(Config, mound.Parent, rarityColor, GameMath.rarityIndex(Config,def.Rarity))
'''+needle)
needle='\t\t\t-- 4. the card'
# Existing comment indent differs; use exact distinctive text.
needle='   -- 4. the card';assert needle in s
s=s.replace(needle,'''   SeedEffects.updateReveal(Config,rarityGeometry,feet,focusHeight,scale,t,times.wake)
'''+needle)
p.write_text(s)
# Root articulation adds a planted staggered step instead of a whole-model float.
edit('src/ReplicatedStorage/PlantModels.lua','\t\t\tadd(V3(0.7, 0.5, 0.95), V3(x, 0.25, -0.12), G.Root)','\t\t\tlocal foot=add(V3(0.7, 0.5, 0.95), V3(x, 0.25, -0.12), G.Root)\n            foot:SetAttribute("RootFoot",if x<0 then -1 else 1)')
edit('src/ReplicatedStorage/PlantModels.lua','    add(piece.Size,piece.At,color,{kind=if faceDetail then "eye" else nil,rot=tilt(piece.Tilt)})','''    local detail=add(piece.Size,piece.At,color,{kind=if faceDetail then "eye" else nil,rot=tilt(piece.Tilt)})
    if piece.Name=="RootToe" then detail:SetAttribute("RootFoot",if piece.At.X<0 then -1 else 1) end''')
edit('src/ReplicatedStorage/PlantModels.lua','p:GetAttribute("LeafArm") then','(p:GetAttribute("LeafArm") or p:GetAttribute("RootFoot")) then')
edit('src/ReplicatedStorage/PlantModels.lua','joint:SetAttribute("Side", p:GetAttribute("LeafArm"))','joint:SetAttribute("Side", p:GetAttribute("LeafArm") or p:GetAttribute("RootFoot"))\n   joint:SetAttribute("Foot",p:GetAttribute("RootFoot")~=nil)')
edit('src/ReplicatedStorage/PlantModels.lua','function PlantModels.pose(joints: { Weld }, angle: number, shownScale: number?)','function PlantModels.pose(joints: { Weld }, angle: number, shownScale: number?, stride: number?)')
edit('src/ReplicatedStorage/PlantModels.lua','  joint.C0 = CFrame.new(rest.Position * (shownScale or 1)) * rest.Rotation * CFrame.Angles(0, 0, angle * side)','''  if joint:GetAttribute("Foot") then
   joint.C0 = CFrame.new(rest.Position * (shownScale or 1)) * rest.Rotation * CFrame.Angles((stride or 0)*side,0,0)
  else
   joint.C0 = CFrame.new(rest.Position * (shownScale or 1)) * rest.Rotation * CFrame.Angles(0,0,angle*side)
  end''')
edit('src/StarterPlayerScripts/PenClient.client.lua','PlantModels.pose(pet.joints, leaf)','PlantModels.pose(pet.joints, leaf, nil, if walking then math.sin(clock*A.WalkRate+pet.phase)*Config.VisualFinish.RootStride else 0)')
print('S10 flight/reveal/root articulation connected')
