from pathlib import Path
R=Path(__file__).resolve().parents[1]
def edit(path,old,new):
 p=R/path;s=p.read_text();assert old in s,(path,old[:60]);p.write_text(s.replace(old,new))
p=R/'src/StarterPlayerScripts/CritterUi.client.lua';s=p.read_text()
line='        local rarityGeometry = SeedEffects.reveal(Config, mound.Parent, rarityColor, GameMath.rarityIndex(Config,def.Rarity))\n'
assert line in s;s=s.replace(line,'');s=s.replace('\t\tlocal function showCard(t: number)',line+'\t\tlocal function showCard(t: number)');p.write_text(s)
# Keep the test harness on the actual configured motion, including S10 overrides.
edit('tools/throwanim_test.luau','local TA = luau.load','local cfg=luau.load(fs.readFile("src/ReplicatedStorage/Config.lua"),{environment=env})()\nlocal TA = luau.load')
edit('tools/throwanim_test.luau','TA.Throw(char, 1.1, 0.5, { Width = 3, Lifetime = 0.25 })','TA.Throw(char, 1.1, 0.5, cfg.Launch.Slash)')
edit('tools/throwanim_test.luau','TA.Throw(char, 1.1, 0.5)','TA.Throw(char, 1.1, 0.5,cfg.Launch.Slash)')
# Replace the repeating garden sparkle emitter with three small, rotating diamonds.
p=R/'src/StarterPlayerScripts/PenClient.client.lua';s=p.read_text()
a=s.index('  local attachment = Instance.new("Attachment")');b=s.index('\n end',a)
s=s[:a]+'''  local aura=Instance.new("Folder");aura.Name="GardenGeometry";aura.Parent=m
  for i=1,Config.VisualFinish.GardenAura.Count do
   local p=Instance.new("Part");p.Name="Diamond";p.Size=Vector3.one*Config.VisualFinish.GardenAura.Size
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
   p.Color=if i%2==0 then Config.UI.Gold else color;p.Material=Enum.Material.SmoothPlastic;p.Parent=aura
  end'''+s[b:]
a=s.index('     local emitter = m:FindFirstChild("GardenSparkles", true)');b=s.index('\n    end',a)
s=s[:a]+'''     local aura=m:FindFirstChild("GardenGeometry")
     if aura then
      local art=Config.VisualFinish.GardenAura
      local visible=camera~=nil and (camera.CFrame.Position-placed).Magnitude<A.ParticleDistance
      for i,part in aura:GetChildren() do
       if part:IsA("BasePart") then
        local a=clock*art.Speed+pet.phase+i/art.Count*math.pi*2
        part.CFrame=CFrame.new(position+Vector3.new(math.cos(a)*scale*art.Radius,scale*art.Height+math.sin(a*2)*art.Bob,math.sin(a)*scale*art.Radius))*CFrame.Angles(a,0,math.pi/4)
        part.Transparency=if visible then art.Transparency else 1
       end
      end
     end'''+s[b:]
p.write_text(s)
edit('src/ReplicatedStorage/Config.lua','return Config','Config.VisualFinish.GardenAura = {Count=3,Size=0.16,Speed=0.9,Radius=1.7,Height=2.3,Bob=0.25,Transparency=0.2}\n\nreturn Config')
# Remove a dead stock-particle function, all seed looks are authored geometry now.
p=R/'src/ReplicatedStorage/SeedModels.lua';s=p.read_text();a=s.index('local function sparkles(');b=s.index('\nend',a)+4;s=s[:a]+s[b:];p.write_text(s)
print('S10 review fixes: rarity setup isolation, configured throw test, geometric garden auras')
