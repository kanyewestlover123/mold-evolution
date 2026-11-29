from pathlib import Path
R=Path(__file__).resolve().parents[1]
p=R/'src/StarterPlayerScripts/CritterUi.client.lua';s=p.read_text();start=s.index('local function sparkle(');end=s.index('\nend',start)+4
s=s[:start]+'''local function sparkle(at: Vector3, color: Color3, amount: number, size: number)
 -- Cut paper diamonds and voxel confetti, no default sparkle texture.
 local A=Config.VisualFinish.Reveal
 local holder=Instance.new("Folder");holder.Name="RewardConfetti";holder.Parent=revealFx
 for i=1,amount do
  local p=Instance.new("Part");p.Name="Diamond";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.Material=Enum.Material.SmoothPlastic;p.Color=if i%3==0 then Config.UI.Gold else color
  p.Size=Vector3.new(size,size,math.max(A.ShardWidth,size/4));p.CFrame=CFrame.new(at)*CFrame.Angles(0,0,math.pi/4);p.Parent=holder
  local a=i/math.max(1,amount)*math.pi*2
  local target=at+Vector3.new(math.cos(a)*size*6,math.sin(a)*size*4+size*3,math.sin(a*2)*size*4)
  TweenService:Create(p,TweenInfo.new(A.BurstSeconds,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{
   CFrame=CFrame.new(target)*CFrame.Angles(a,a,a),Size=p.Size*.2,Transparency=1}):Play()
 end
 task.delay(A.BurstSeconds,function()holder:Destroy()end)
end'''+s[end:]
# Left-to-right actual name reveal is easier to read than an alternating puzzle.
s=s.replace('local rank = if i % 2 == 1 then math.ceil(i / 2) else math.ceil(#full / 2) + i / 2','local rank = i')
p.write_text(s)
# Reward mix: stronger rare payoff, softer routine feedback, same cue clock.
p=R/'src/ReplicatedStorage/Config.lua';s=p.read_text();needle='\nreturn Config'
s=s.replace(needle,'''
Config.VisualFinish.RewardPulse = 1.12
Config.VisualFinish.RewardPulseSeconds = 0.16
Config.VisualFinish.XpScale = 1.2
Config.VisualFinish.PreviewFov = 38
Config.VisualFinish.PreviewTurn = 0.38
Config.VisualFinish.PreviewBob = 0.06
Config.Sounds.Cues.PerfectThrow.Volume = 0.46
Config.Sounds.Cues.RevealRare.Volume = 0.46
Config.Sounds.Cues.RevealEpic.Volume = 0.55
Config.Sounds.Cues.RevealLegendary.Volume = 0.65
Config.Sounds.Cues.RevealDivine.Volume = 0.72
Config.Sounds.Cues.LevelUp.Volume = 0.4
Config.Sounds.Cues.TrainerUpgraded.Volume = 0.46
Config.Sounds.Cues.SeedBought.Volume = 0.38
Config.Sounds.Cues.Notice.Volume = 0.06
'''+needle)
p.write_text(s)
# Restore the live XP figure after each bold, short level/rep feedback.
p=R/'src/StarterPlayerScripts/TrainingUi.client.lua';s=p.read_text();needle='local function xpPop(gain: number, boost: number)\n'
s=s.replace(needle,needle+''' local pulse=barText:FindFirstChild("RewardPulse")
 if not pulse then pulse=Instance.new("UIScale");pulse.Name="RewardPulse";pulse.Parent=barText end
 pulse.Scale=Config.VisualFinish.RewardPulse
 TweenService:Create(pulse,TweenInfo.new(Config.VisualFinish.RewardPulseSeconds,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
''')
p.write_text(s)
# Premium seed previews rotate gently only while the shop is actually open.
p=R/'src/StarterPlayerScripts/ShopUi.client.lua';s=p.read_text()
s=s.replace('local TweenService = game:GetService("TweenService")','local TweenService = game:GetService("TweenService")\nlocal RunService = game:GetService("RunService")')
s=s.replace('local cards: { [number]: any } = {}','local cards: { [number]: any } = {}\nlocal seedPreviews: {any} = {}')
s=s.replace('    vp.CurrentCamera = cam\n','    vp.CurrentCamera = cam\n    table.insert(seedPreviews,{model=m,diameter=d,index=index})\n')
s=s.replace('buildCards()\n\nlocal openedFromNav','''buildCards()
RunService.RenderStepped:Connect(function()
 if not panel.Visible then return end
 local A=Config.VisualFinish
 local clock=os.clock()
 for _,preview in seedPreviews do
  if preview.model.Parent then
   SeedModels.place(preview.model,CFrame.new(0,math.sin(clock+preview.index)*preview.diameter*A.PreviewBob,0)*CFrame.Angles(math.rad(-15),clock*A.PreviewTurn+preview.index,math.rad(-8)))
  end
 end
end)

local openedFromNav''')
p.write_text(s)
print('S10 custom confetti, readable reward text, XP pulse, sound mix and animated previews applied')
