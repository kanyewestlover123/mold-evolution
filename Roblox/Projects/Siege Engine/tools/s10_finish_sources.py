"""Apply authored S10 visual data and focused adapters in the Codex worktree."""
from pathlib import Path
import json
R=Path(__file__).resolve().parents[1]
def edit(path,old,new):
 p=R/path;s=p.read_text(encoding='utf-8');assert old in s,(path,old[:60]);p.write_text(s.replace(old,new),encoding='utf-8')
assets=json.loads((R/'assets/s10/blocks.json').read_text())
def vec(v):return 'Vector3.new('+','.join(str(round(n,5)) for n in v)+')'
rows=[]
for name,pieces in assets.items():
 rows.append('\t'+name+' = {')
 for p in pieces:
  rows.append('\t\t{ Name = '+json.dumps(p['name'])+', Size = '+vec(p['size'])+', At = '+vec(p['at'])+', Color = Color3.fromRGB('+','.join(map(str,p['rgb']))+'), Tilt = '+str(round(p['tilt'],6))+' },')
 rows.append('\t},')
data='''
-- S10 final art: authored in assets/s10/S10 block garden.blend.
-- All visual dimensions, motion and budgets live here; no gameplay changes.
Config.VisualFinish = {
 Assets = {
'''+ '\n'.join(rows)+'''
 },
 PanelStroke = 4, PanelRadius = 12, HeaderRadius = 8,
 CardShade = 0.16, CardPreviewRadius = 8,
 HoverScale = 1.035, PressScale = 0.94, PressSeconds = 0.09,
 StoreIcon = 82, StoreTextInset = 110, StorePreviewTop = 10,
 LeafRoot = 0.22, RootStride = 0.16, RootLift = 0.09,
 FaceOutline = Color3.fromRGB(44,49,58),
 OrbitSpeed = 1.8,
 FlightSpin = { 7, 6, 5, 4, 3 },
 SeedFx = {
  Segments = {0,0,7,10,14}, Orbit = {0,0,3,4,6},
  Palette = {Color3.fromRGB(235,204,134),Color3.fromRGB(160,241,87),Color3.fromRGB(255,215,90),Color3.fromRGB(143,237,255),Color3.fromRGB(229,151,255)},
  Width = 0.14, TailLength = 1.5, TailSpacing = 0.018, Fade = 0.38,
  Radius = 0.9, OrbitSize = 0.12, Speed = 3.4, Lift = 0.28,
  MaxVisibleDistance = 220,
 },
 Reveal = { Rays = 18, Radius = 5.5, Height = 4.8, Speed = 0.5,
  ShardWidth = 0.15, ShardHeight = 1.1, Fade = 0.5, BurstSeconds = 0.65 },
 Map = { TreeScale = 1.45, SeedScale = 1.3, FlowerScale = 1.1,
  TreeInset = 12, TreeBack = 16, SeedInset = 8, SeedZ = -20,
  FlowersInset = 9, FlowersBack = 9, ValleySpacing = 180,
  ValleyOffset = 8, ValleyScale = 1.2, CanopyWidth = 0.9,
 },
}
-- Same visual language as the approved shop images, shared across menus.
Config.Colors.TextOutline = Color3.fromRGB(44,49,58)
Config.UI.HeaderA = Color3.fromRGB(144,217,65)
Config.UI.HeaderB = Config.UI.HeaderA
Config.UI.Panel = Color3.fromRGB(249,245,231)
Config.UI.Row = Color3.fromRGB(219,225,229)
Config.UI.Ink = Color3.fromRGB(48,51,61)
Config.UI.Close = Color3.fromRGB(239,80,87)
Config.UI.Green = Color3.fromRGB(130,215,62)
Config.UI.StudTransparency = 0.89
Config.StoreArt.Color = Color3.fromRGB(144,217,65)
Config.StoreArt.RowHeight = 200
Config.GardenArt.BobHeight = 0.07
Config.GardenArt.WalkHop = 0.12
Config.GardenArt.IdleLeaf = 0.22
Config.GardenArt.Sway = 0.035
Config.RevealArt.RingRadius = 3.8
Config.RevealArt.RingLife = 0.75
Config.RevealArt.OrbitSize = 0.3
Config.RevealArt.NamePop = 1.22
Config.RevealArt.SettleSeconds = 0.38
'''
edit('src/ReplicatedStorage/Config.lua','return Config',data+'\nreturn Config')
# Replace generic seed primitive assembly with the exact Blender-authored parts.
p=R/'src/ReplicatedStorage/SeedModels.lua';s=p.read_text();a=s.index('\tif look == "Plain" then');b=s.index('\n\tfor _, p in m:GetChildren() do',a)
# first subsequent loop is inside Golden, so find final transparency capture.
b=s.index('\n\tfor _, p in m:GetChildren() do\n\t\tif p:IsA("BasePart") then\n\t\t\tp:SetAttribute("BaseTransparency"',a)
s=s[:a]+'''\tlocal authored = cfg.VisualFinish and cfg.VisualFinish.Assets["Seed" .. look]
 if authored then
  for _, old in m:GetChildren() do if old:IsA("BasePart") then old:Destroy() end end
  for _, piece in authored do
   local p = part(m, piece.Name, piece.Size*d, piece.Color, CFrame.new(piece.At*d)*CFrame.Angles(0,0,piece.Tilt))
   if piece.Name == "Core" then m.PrimaryPart = p end
   if piece.Name == "Orbit" then p:SetAttribute("OrbitSpeed",cfg.VisualFinish.OrbitSpeed) end
  end
 end
''' + s[b:]
s=s.replace('p.CFrame = cf * (offset.Rotation + offset.Position * k)','''local speed = p:GetAttribute("OrbitSpeed")
    local orbit = if typeof(speed) == "number" then CFrame.Angles(0,0,os.clock()*speed) else CFrame.identity
    p.CFrame = cf * orbit * (offset.Rotation + offset.Position * k)''')
p.write_text(s)
# Additional plant finish is semantic: mutations recolor leaf/root; face stays ink.
edit('src/ReplicatedStorage/PlantModels.lua','\t\tadd(V3(0.46, 0.13, 0.1), V3(0, 2.95, -0.83), EYE, { kind = "eye" })','''\t\tadd(V3(0.46, 0.13, 0.1), V3(0, 2.95, -0.83), EYE, { kind = "eye" })
  if cfg.VisualFinish then
   for _, piece in cfg.VisualFinish.Assets.PlantFinish do
    local faceDetail = piece.Name == "Brow" or piece.Name == "SmileTip"
    local color = if faceDetail then cfg.VisualFinish.FaceOutline elseif piece.Name == "RootToe" then G.Root else leaf
    add(piece.Size,piece.At,color,{kind=if faceDetail then "eye" else nil,rot=tilt(piece.Tilt)})
   end
  end''')
# Shared button compression uses a separate scale, so menu entrance keeps its own.
edit('src/ReplicatedStorage/UiKit.lua','\tUiKit.bevel(b)\n','''\tUiKit.bevel(b)
 local motion = Config.VisualFinish
 if motion then
  local scale = Instance.new("UIScale"); scale.Name="PressScale"; scale.Parent=b
  local function animate(value)
   game:GetService("TweenService"):Create(scale,TweenInfo.new(motion.PressSeconds,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=value}):Play()
  end
  b.MouseEnter:Connect(function() animate(motion.HoverScale) end)
  b.MouseLeave:Connect(function() animate(1) end)
  b.MouseButton1Down:Connect(function() animate(motion.PressScale) end)
  b.MouseButton1Up:Connect(function() animate(1) end)
 end
''')
edit('src/ReplicatedStorage/UiKit.lua','UiKit.corner(panel, 22)','UiKit.corner(panel, Config.VisualFinish.PanelRadius)')
edit('src/ReplicatedStorage/UiKit.lua','UiKit.stroke(panel, 5)','UiKit.stroke(panel, Config.VisualFinish.PanelStroke, UI.Ink)')
edit('src/ReplicatedStorage/UiKit.lua','UiKit.corner(h, 18)','UiKit.corner(h, Config.VisualFinish.HeaderRadius)')
# Store rows get genuine 3D seeds, never a decorative random result.
edit('src/StarterPlayerScripts/StoreUi.client.lua','local Plants = require(RS:WaitForChild("PlantModels"))','''local Plants = require(RS:WaitForChild("PlantModels"))
local Seeds = require(RS:WaitForChild("SeedModels"))''')
edit('src/StarterPlayerScripts/StoreUi.client.lua','  text(r,"Name",def.Name,8,30,if def.Key=="LuckyThrow" then A.Gold else Config.Colors.TextWhite)\n  text(r,"Description",def.Text..(if def.Key=="LuckyThrow" then " One purchase, one throw." else ""),42,60)','''  local art = Config.VisualFinish
  local vp=Instance.new("ViewportFrame");vp.Name="OfferPreview";vp.BackgroundColor3=if def.Key=="LuckyThrow" then A.Color else UI.Blue
  vp.Size=UDim2.fromOffset(art.StoreIcon,art.StoreIcon);vp.Position=UDim2.fromOffset(12,art.StorePreviewTop);vp.ZIndex=13;vp.Parent=r;Ui.corner(vp,UI.ButtonRadius)
  vp.Ambient=Config.Colors.TextWhite;vp.LightColor=Config.Colors.TextWhite
  local preview=Seeds.build(Config,if def.Key=="LuckyThrow" then #Config.Seeds elseif def.Key=="DoubleMoney" then 3 else 2)
  Seeds.place(preview,CFrame.Angles(0,math.rad(135),math.rad(-20)));preview.Parent=vp
  local d=preview:GetAttribute("Diameter")
  local camera=Instance.new("Camera");camera.FieldOfView=Config.ProgressArt.PreviewFov;camera.CFrame=CFrame.lookAt(Vector3.new(0,d*.5,-d*2.8),Vector3.zero);camera.Parent=vp;vp.CurrentCamera=camera
  local title=text(r,"Name",def.Name,12,34,if def.Key=="LuckyThrow" then A.Gold else Config.Colors.TextWhite)
  title.Position=UDim2.fromOffset(art.StoreTextInset,12);title.Size=UDim2.new(1,-art.StoreTextInset-12,0,34)
  local description=text(r,"Description",def.Text..(if def.Key=="LuckyThrow" then " One purchase, one throw." else ""),52,72,UI.Ink)
  description.Position=UDim2.fromOffset(art.StoreTextInset,52);description.Size=UDim2.new(1,-art.StoreTextInset-12,0,72)''')
print('Applied S10 authored art and presentation adapters')
