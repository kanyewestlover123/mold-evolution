--!strict
-- Server-confirmed saved setting. A pending request never invents local state.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Config"))
local Ui = require(RS:WaitForChild("UiKit"))
local me = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Game")
local A = Config.PopupArt
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "SoundSettingsGui", false, 9, true
gui.Parent = me:WaitForChild("PlayerGui")
local button = Ui.button(gui,"Sound: ON",Config.UI.Green,UDim2.fromOffset(A.SoundWidth,A.SoundHeight),UDim2.new(0,A.SoundMargin,A.SoundY,A.SoundOffset))
button.Name = "SoundToggle"
-- S18: camera shake comfort (SHAKE / LOW SHAKE / NO SHAKE), right under SOUND
local CC = Config.CameraComfort
local shakeButton = Ui.button(gui,CC.Names[1],Config.UI.Green,UDim2.fromOffset(A.SoundWidth,A.SoundHeight),UDim2.new(0,A.SoundMargin,A.SoundY,A.SoundOffset))
shakeButton.Name = "ShakeToggle"
local pendingUntil = 0
local function sync()
 local on = me:GetAttribute("SoundOn") ~= false
 -- S12: a small tile under the two right-hand menu tiles (same column and scale)
 local P = Config.ProgressArt
 local short = gui.AbsoluteSize.Y < A.ShortHeight
 local k = if short then P.NavShortScale else 1
 local top = (if short then P.NavShortTop else P.NavTop) + 2 * (P.NavHeight + P.NavGap) * k
 button.AnchorPoint = Vector2.new(1,0)
 button.Position = UDim2.new(1,-P.NavMargin,0,top)
 Ui.setButtonText(button,if me:GetAttribute("SoundOn") == nil then "..." else if on then "SOUND" else "MUTED") -- S10: small tile
 button.BackgroundColor3 = if on then Config.UI.Green else Config.UI.Grey
 button.Visible = me:GetAttribute("CameraBusy") ~= true and me:GetAttribute("ThrowPresentationBusy") ~= true and me:GetAttribute("Training") ~= true and me:GetAttribute("UiBusy") ~= true
 local level = me:GetAttribute("ShakeLevel")
 shakeButton.AnchorPoint = Vector2.new(1,0)
 shakeButton.Position = UDim2.new(1,-P.NavMargin,0,top + (A.SoundHeight + P.NavGap) * k)
 Ui.setButtonText(shakeButton,if typeof(level) == "number" then CC.Names[level] or CC.Names[1] else "...")
 shakeButton.BackgroundColor3 = if level == 1 or level == nil then Config.UI.Green else Config.UI.Grey
 shakeButton.Visible = button.Visible
end
button.Activated:Connect(function()
 if me:GetAttribute("SoundOn") == nil or os.clock() < pendingUntil then return end
 pendingUntil = os.clock() + Config.UI.ActionCooldown
 remote:FireServer("SetSound",me:GetAttribute("SoundOn") == false)
end)
shakeButton.Activated:Connect(function()
 local level = me:GetAttribute("ShakeLevel")
 if typeof(level) ~= "number" or os.clock() < pendingUntil then return end
 pendingUntil = os.clock() + Config.UI.ActionCooldown
 remote:FireServer("SetShake",level % #CC.Levels + 1)
end)
for _, attr in {"SoundOn","ShakeLevel","CameraBusy","ThrowPresentationBusy","Training","UiBusy"} do me:GetAttributeChangedSignal(attr):Connect(sync) end
sync()

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
