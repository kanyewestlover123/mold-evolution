--!strict
-- One shared message surface across shops, quests, training and announcements.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(RS:WaitForChild("Config"))
local Ui = require(RS:WaitForChild("UiKit"))
local Queue = require(RS:WaitForChild("PopupQueue"))
local A = Config.PopupArt
local queue = Queue.new(A)
local Popup = {}
local started = false
function Popup.Push(item: any)
 queue:Push(item)
 if started then return end
 started = true
 local me = Players.LocalPlayer
 local gui = Instance.new("ScreenGui")
 gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "PopupGui", false, A.DisplayOrder
 gui.IgnoreGuiInset = false
 gui.Parent = me:WaitForChild("PlayerGui")
 local frame = Instance.new("Frame")
 frame.Name, frame.AnchorPoint = "Message", Vector2.new(0.5, 0)
 frame.BackgroundTransparency, frame.BorderSizePixel, frame.Visible = 1, 0, false
 frame.Parent = gui
 -- Notifications are floating outlined words; only their optional action is a button.
 local limit = Instance.new("UISizeConstraint")
 limit.MaxSize = Vector2.new(A.Width, A.ActionHeight); limit.Parent = frame
 local title = Ui.label(frame, "", Config.Colors.TextWhite, UDim2.new(1,-24,0,A.TitleHeight), UDim2.fromOffset(12,8), 2)
 title.Name, title.TextWrapped = "Title", true
 local sub = Ui.label(frame, "", Config.Colors.TextWhite, UDim2.new(1,-24,0,A.SubHeight), UDim2.fromOffset(12,A.TitleHeight+12), 2)
 sub.Name, sub.TextWrapped = "Detail", true
 local action = Ui.button(frame,"Upgrade",Config.UI.Green,UDim2.new(1,-24,0,A.ButtonHeight),UDim2.fromOffset(12,A.Height+4))
 action.Name = "Action"
 -- S23: stamp-in motion and a shine across the title
 local scale = Instance.new("UIScale"); scale.Parent = frame
 local shine = Instance.new("UIGradient")
 shine.Color = ColorSequence.new(Color3.new(1, 1, 1))
 shine.Transparency = NumberSequence.new({
  NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.42, 0), NumberSequenceKeypoint.new(0.5, 0.55),
  NumberSequenceKeypoint.new(0.58, 0), NumberSequenceKeypoint.new(1, 0),
 })
 shine.Rotation = 20
 shine.Offset = Vector2.new(-1.2, 0)
 shine.Parent = title
 local titleStroke = title:FindFirstChildOfClass("UIStroke")
 if titleStroke then titleStroke.Thickness = A.TitleStroke or titleStroke.Thickness end
 local TweenService = game:GetService("TweenService")
 local function stampIn()
  scale.Scale = A.StampFrom or 1
  frame.Rotation = -(A.StampTilt or 0)
  local t = TweenInfo.new(A.StampSeconds or 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
  TweenService:Create(scale, t, { Scale = 1 }):Play()
  TweenService:Create(frame, t, { Rotation = 0 }):Play()
  shine.Offset = Vector2.new(-1.2, 0)
  TweenService:Create(shine, TweenInfo.new(A.ShineSeconds or 0.7, Enum.EasingStyle.Quad), { Offset = Vector2.new(1.2, 0) }):Play()
  sub.TextTransparency = 1
  local subStroke = sub:FindFirstChildOfClass("UIStroke")
  if subStroke then subStroke.Transparency = 1 end
  task.delay(A.SubDelay or 0, function()
   TweenService:Create(sub, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
   if subStroke then TweenService:Create(subStroke, TweenInfo.new(0.2), { Transparency = 0 }):Play() end
  end)
 end
 -- S23: a small picture beside the title, by kind of toast (kept out of the title words)
 local iconLabel = Ui.label(frame, "", Config.Colors.TextWhite, UDim2.fromOffset(A.TitleHeight + 6, A.TitleHeight + 6), UDim2.fromOffset(0, 5), 0)
 iconLabel.Name, iconLabel.Visible = "Icon", false
 local function placeIcon()
  pcall(function()
   local w = math.min(title.TextBounds.X, title.AbsoluteSize.X)
   iconLabel.Position = UDim2.new(0.5, -w / 2 - iconLabel.AbsoluteSize.X - 6, 0, title.Position.Y.Offset - 3)
  end)
 end
 title:GetPropertyChangedSignal("TextBounds"):Connect(placeIcon)
 local shown: any = nil
 action.Activated:Connect(function()
  local item = shown
  if item and item.action then
   queue.current, queue.remaining = nil, 0
   frame.Visible = false
   item.action()
  end
 end)
 RunService.Heartbeat:Connect(function(dt)
  local blocked = me:GetAttribute("CameraBusy") == true or me:GetAttribute("ThrowPresentationBusy") == true or me:GetAttribute("UiBusy") == true
  local item = queue:Step(dt, blocked, me:GetAttribute("Training") == true)
  frame.Visible = item ~= nil
  me:SetAttribute("PopupActive", item ~= nil)
  if not item then return end
  local short = gui.AbsoluteSize.Y < A.ShortHeight and Ui.touchScreen() -- playtest 2026-11-18: never on a PC
  frame.Position = UDim2.new(0.5,0,0,if short then A.ShortTop else A.Top)
  frame.Size = UDim2.new(1,-A.Margin*2,0,A.Height)
  action.Size = UDim2.new(0,A.ShortActionWidth,0,A.ButtonHeight)
  action.Position = UDim2.new(1,-A.ShortActionWidth-12,0,(A.Height-A.ButtonHeight)/2)
  local inset = if item.action then A.ShortActionWidth+36 else 24
  title.Size = UDim2.new(1,-inset,0,if (item.sub or "") == "" then A.Height-16 else A.TitleHeight)
  sub.Size = UDim2.new(1,-inset,0,A.SubHeight)
  if item ~= shown then
   shown = item
   local icon = if item.style and A.Icons then A.Icons[item.style] else nil
   title.Text, sub.Text = item.title or "", item.sub or ""
   iconLabel.Text, iconLabel.Visible = icon or "", icon ~= nil
   placeIcon()
   title.TextColor3 = item.color or Config.Colors.TextWhite
   action.Visible = item.action ~= nil
   stampIn() -- S23 (was a plain pop-in)
  end
 end)
end
return Popup
