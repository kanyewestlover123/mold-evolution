--!strict
-- Display replicated weather, including late joins. Attributes remain authoritative.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Config = require(RS:WaitForChild("Config"))
local GameMath = require(RS:WaitForChild("GameMath"))
local UiKit = require(RS:WaitForChild("UiKit"))
local WeatherScene = require(RS:WaitForChild("WeatherScene"))
local A = Config.WeatherArt
local scene = WeatherScene.new(Config, Workspace)
-- sound pass: thunder a beat after each bolt's flash, a soft whoosh per shooting star
local SoundCues = require(RS:WaitForChild("SoundCues"))
;(scene :: any).onBolt = function()
	task.delay(Config.Sounds.ThunderDelay or 0, function()
		pcall(SoundCues.Play, "Thunder")
	end)
end
;(scene :: any).onMeteor = function()
	pcall(SoundCues.Play, "Meteor")
end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "WeatherGui", false, 4
gui.IgnoreGuiInset = true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local banner = Instance.new("Frame")
banner.Name = "EventBanner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, A.BannerTop)
banner.Size = UDim2.new(1, -A.BannerMargin*2, 0, Config.PopupArt.StatusHeight)
banner.Visible, banner.BorderSizePixel = false, 0
banner.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(A.BannerWidth, Config.PopupArt.StatusHeight)
limit.Parent = banner
banner.BackgroundTransparency = 1 -- passive status is text only
local title = Instance.new("TextLabel")
title.Name = "EventText"
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 4)
title.Size = UDim2.new(1, -20, 1, -8)
title.TextColor3, title.FontFace, title.TextScaled = Config.Colors.TextWhite, UiKit.FONT, true
title.ZIndex = 2
title.Parent = banner
UiKit.stroke(title, 2.5)
local invitation = title:Clone()
invitation.Name = "Invitation"
invitation.Position = UDim2.new(0, 10, 0.45, 0)
invitation.Size = UDim2.new(1, -20, 0.55, -4)
invitation.Parent = banner
invitation.Visible = false
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "WeatherTint"
cc.Parent = Lighting
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
-- S24: Haze and Glare too, so an event can colour the sky properly (old events keep the place's own values)
local original = if atmosphere then {Color=atmosphere.Color, Decay=atmosphere.Decay, Density=atmosphere.Density, Haze=atmosphere.Haze, Glare=atmosphere.Glare} else nil
-- S24 Golden Hour: warm light on sunlit faces (ColorShift_Top, small values) and stronger sun rays
local shiftOriginal = Lighting.ColorShift_Top
-- S24 Golden Hour (Selim chose the evening sun): the sun drops to late afternoon for the event
local clockOriginal, outdoorOriginal = Lighting.ClockTime, Lighting.OutdoorAmbient
local rays = if Lighting.FindFirstChildOfClass then Lighting:FindFirstChildOfClass("SunRaysEffect") else nil
local madeRays = false
if not rays and Lighting.FindFirstChildOfClass then
 -- the place has no sun rays: add a quiet one (off until Golden Hour) so the event's rays can show
 local ok, made = pcall(Instance.new, "SunRaysEffect")
 if ok and made then
  made.Name, made.Intensity, made.Spread = "WeatherRays", 0, Config.WeatherFx.GoldSunSpread
  made.Parent = Lighting
  rays, madeRays = made, true
 end
end
local raysOriginal = if rays then {Intensity=rays.Intensity, Spread=rays.Spread} else nil
local tweens = {}
local active = ""
local function transition(obj: Instance, props: any)
 local tween = TweenService:Create(obj, TweenInfo.new(A.TransitionSeconds), props)
 table.insert(tweens, tween)
 tween:Play()
end
local function sync()
 local id = Workspace:GetAttribute("Weather")
 local event = if typeof(id) == "string" then GameMath.weatherEvent(Config, id) else nil
 local ends = tonumber(Workspace:GetAttribute("WeatherEnds")) or 0
 if not event or ends <= Workspace:GetServerTimeNow() then id = "" end
 if id ~= active then
  active = id :: string
  for _, tween in tweens do tween:Cancel() end
  table.clear(tweens)
  scene:Set(active)
  local style = A[active]
  transition(cc, {TintColor=if style then style.Tint else Color3.new(1,1,1), Brightness=0})
  if atmosphere and original then
   transition(atmosphere, if style then {Color=style.Sky, Decay=style.Decay or style.Sky, Density=style.Density, Haze=style.Haze or original.Haze, Glare=style.Glare or original.Glare} else original)
  end
  local shift = if style and style.Shift then style.Shift else Color3.new()
  if typeof(shiftOriginal) == "Color3" then
   transition(Lighting, {ColorShift_Top=Color3.new(math.min(1, shiftOriginal.R + shift.R), math.min(1, shiftOriginal.G + shift.G), math.min(1, shiftOriginal.B + shift.B))})
  end
  if typeof(clockOriginal) == "number" and typeof(outdoorOriginal) == "Color3" then
   transition(Lighting, {ClockTime=if style and style.ClockTime then style.ClockTime else clockOriginal, OutdoorAmbient=if style and style.OutdoorAmbient then style.OutdoorAmbient else outdoorOriginal})
  end
  if rays and raysOriginal then
   transition(rays, if active == "GoldenHour" then {Intensity=Config.WeatherFx.GoldSunRays, Spread=Config.WeatherFx.GoldSunSpread} else raysOriginal)
  end
 end
 banner.Position = UDim2.new(0.5, 0, 0, Config.PopupArt.StatusTop + (if (tonumber(Workspace:GetAttribute("ServerLuck")) or 1) > 1 then Config.PopupArt.StatusHeight + Config.PopupArt.StatusGap else 0))
 banner.Size = UDim2.new(1,if gui.AbsoluteSize.Y < Config.PopupArt.ShortHeight then -Config.PopupArt.ShortStatusMargin else -A.BannerMargin*2,0,Config.PopupArt.StatusHeight)
 banner.Visible = active ~= "" and not (Players.LocalPlayer:GetAttribute("PopupActive") == true) and Players.LocalPlayer:GetAttribute("UiBusy") ~= true and Players.LocalPlayer:GetAttribute("CameraBusy") ~= true and Players.LocalPlayer:GetAttribute("ThrowPresentationBusy") ~= true and Players.LocalPlayer:GetAttribute("Training") ~= true
 if active ~= "" and event then
  banner.BackgroundColor3 = A[active].Color:Lerp(Config.UI.Ink, A.BannerShade)
  local remaining = math.max(0, math.ceil(ends - Workspace:GetServerTimeNow()))
  local by = Workspace:GetAttribute("WeatherBy") or ""
  local queued = Workspace:GetAttribute("WeatherQueued")
  invitation.Text = (if by ~= "" then "By " .. by .. "  |  " else "") .. (if (tonumber(queued) or 0) > 0 then "Rain coming next" else event.Banner:match("!%s*(.*)") or event.Banner)
  title.Text = (if event.Emoji then event.Emoji .. " " else "") .. string.upper(event.Name) .. (if by ~= "" then " by " .. tostring(by) else "") .. "  " .. string.format("%d:%02d", math.floor(remaining/60), remaining%60) .. (if (tonumber(queued) or 0) > 0 then " | Rain next" else "")
 end
end
-- Both fields can arrive separately. Poll also handles stale/expired replicated state.
Workspace:GetAttributeChangedSignal("Weather"):Connect(sync)
Workspace:GetAttributeChangedSignal("WeatherEnds"):Connect(sync)
local elapsed = 0
-- S16: the rain boxes follow the camera every frame (smooth), status text 10x a second
RunService:BindToRenderStep("WeatherScene", Enum.RenderPriority.Camera.Value + 1, function()
 local camera = Workspace.CurrentCamera
 if camera then scene:Step(Workspace:GetServerTimeNow(), camera.CFrame, camera.FieldOfView) end
end)
RunService.Heartbeat:Connect(function(dt: number)
 elapsed += dt
 if elapsed < A.UpdateSeconds then return end
 elapsed = 0
 sync() -- S16: thunderstorm light now comes from real bolts in WeatherScene
end)
sync()
script.Destroying:Connect(function()
 RunService:UnbindFromRenderStep("WeatherScene")
 for _, tween in tweens do tween:Cancel() end
 if atmosphere and original then
  for key, value in original do (atmosphere :: any)[key] = value end
 end
 if typeof(shiftOriginal) == "Color3" then
  Lighting.ColorShift_Top = shiftOriginal
 end
 if typeof(clockOriginal) == "number" and typeof(outdoorOriginal) == "Color3" then
  Lighting.ClockTime, Lighting.OutdoorAmbient = clockOriginal, outdoorOriginal
 end
 if rays and raysOriginal then
  rays.Intensity, rays.Spread = raysOriginal.Intensity, raysOriginal.Spread
 end
 if rays and madeRays then
  rays:Destroy()
 end
 scene:Destroy(); cc:Destroy(); gui:Destroy()
end)
