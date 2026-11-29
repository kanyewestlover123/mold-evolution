--!strict
-- LaunchClient: your controls for the shared throw strip (M2, reworked in S1).
--   * stepping on the throw strip (anywhere along the valley edge): you hold the seed ready
--   * the power meter, and tap anywhere to throw ("TAP TO THROW!", or Space on a keyboard)
--   * the throw (ThrowAnimation, playtest 3): white flash on the tap, a still beat,
--     a fast snap, then the camera CUTS to a close front shot with wind streaks
--   * the camera: close over-the-shoulder aiming view, the front shot, chasing
--     the seed, holding on the landing
--   * S1: live counters at the top during flight: distance ("1,284 studs"),
--     LUCK ("1.00X", climbing through each zone) and the zone name;
--     a big zone flash when the seed crosses a zone line; "NEW BEST!";
--     "Next zone in X studs" after landing
--   * tap anywhere to skip a flight to a zone you've already reached
--   * walk off the pad to stop aiming
-- The server decides the result. This script only asks and shows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local Hype = require(ReplicatedStorage:WaitForChild("Hype")) -- S16
local FlightFlair = require(ReplicatedStorage:WaitForChild("FlightFlair")) -- S18
local flightHype: any = nil -- S16: radial speed lines that build up with the luck
local perfectStreak = 0 -- S16: perfect throws in a row (display only)
local function stopFlightHype()
	if flightHype then
		flightHype.stop()
		flightHype = nil
	end
end
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local SoundCues = require(ReplicatedStorage:WaitForChild("SoundCues")) -- sound pass: zone gate + distance ticks
local ThrowAnimation = require(ReplicatedStorage:WaitForChild("ThrowAnimation"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Launch") :: RemoteEvent

local L = Config.Launch
local F = Config.Flight
local FA = Config.FlightArt
local zoneKickAt = -math.huge
local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local launchArea = map:WaitForChild("Launch")

local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])
local OUTLINE = Config.Colors.TextOutline

local function now(): number
	return Workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- State
----------------------------------------------------------------------
-- phase: "Idle", "Requested", "Aiming", "Tapped", "Flying", "Landed"
local phase = "Idle"
local requestedAt = 0
local meterStart = 0
local maxRange = 160
local tappedMarker: number? = nil
local shot: any = nil
local skipSent = false
local cameraMode = "Off" -- "Off", "Aim", "Throw", "Front", "Follow", "Hold"
local holdLook = Vector3.zero
local shakeUntil = 0
local shakeAmount = 0
local shakeSeconds = 1
local carryWarned = false
local flightBand = 0 -- zone the seed is over right now (for the zone flash)
local bestPopped = false
-- S18
local TF = Config.ThrowFlair
local ZR = Config.ZoneRush
local whipStart = -math.huge -- when the camera whipped into the chase (os.clock)
local whipSide = 1
local rushK = 0 -- 0..1, eases in while the flight is rushing through found zones
local ffWhooshAt = -math.huge -- when you tapped to speed up (os.clock)
local blipAt = -math.huge -- sound pass: when the last distance tick played (os.clock)
local slowTinted = false

-- S18: camera comfort (the SHAKE button): 1 = full shake, less for LOW / NO SHAKE
local function comfort(): number
	local level = player:GetAttribute("ShakeLevel")
	local levels = Config.CameraComfort and Config.CameraComfort.Levels
	if typeof(level) == "number" and levels and levels[level] then
		return levels[level]
	end
	return 1
end

----------------------------------------------------------------------
-- UI
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LaunchGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function stroke(parent: Instance, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or OUTLINE
	s.Parent = parent
	return s
end

local function text(parent: Instance, name: string, value: string, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextScaled = true
	t.Text = value
	t.TextColor3 = color
	stroke(t, 3)
	t.Parent = parent
	return t
end

-- Power meter (vertical, right of the character). S15: rebuilt to match Throw
-- Food For Animals exactly: a tall fully-round pill with a thick dark outline,
-- ONE smooth soft fade (green top, yellow, orange, red bottom), a glossy light
-- stripe down its left side, a lighter top cap, thick dark divider lines, and a
-- wide white pill marker with the "+N" riding beside it. Timing zones are
-- unchanged (Config.Launch.Zones / Perfect); only the drawing changed.
local MS = L.Meter
local meter = Instance.new("Frame")
meter.Name = "Meter"
meter.AnchorPoint = Vector2.new(0.5, 0.5)
meter.Position = UDim2.fromScale(MS.X, MS.Y)
meter.Size = UDim2.new(0, MS.Width, MS.Height, 0)
meter.BackgroundColor3 = Color3.new(1, 1, 1)
meter.BackgroundTransparency = MS.FillTransparency or 0
meter.BorderSizePixel = 0
meter.Visible = false
meter.Parent = gui
local meterCorner = Instance.new("UICorner")
meterCorner.CornerRadius = UDim.new(1, 0) -- fully rounded ends (pill)
meterCorner.Parent = meter
stroke(meter, MS.Outline, OUTLINE)
local meterSize = Instance.new("UISizeConstraint")
meterSize.MaxSize = Vector2.new(math.huge, MS.MaxHeight or 420)
meterSize.Parent = meter
local meterScale = Instance.new("UIScale")
meterScale.Parent = meter
local fade = Instance.new("UIGradient")
fade.Rotation = 90 -- keypoint 0 = top of the meter
local stops = {}
for _, k in MS.Fade do
	table.insert(stops, ColorSequenceKeypoint.new(k[1], k[2]))
end
fade.Color = ColorSequence.new(stops)
fade.Parent = meter

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.BackgroundTransparency = 1
bar.Size = UDim2.fromScale(1, 1)
bar.Parent = meter

-- the glossy stripe and the lighter top cap
local gloss = Instance.new("Frame")
gloss.Name = "Gloss"
gloss.AnchorPoint = Vector2.new(0, 0.5)
gloss.Position = UDim2.fromScale(MS.GlossX, 0.5)
gloss.Size = UDim2.new(MS.GlossWidth, 0, 1, -MS.Width * 0.7)
gloss.BackgroundColor3 = Color3.new(1, 1, 1)
gloss.BackgroundTransparency = MS.GlossTransparency
gloss.BorderSizePixel = 0
gloss.ZIndex = 2
gloss.Parent = bar
local glossCorner = Instance.new("UICorner")
glossCorner.CornerRadius = UDim.new(1, 0)
glossCorner.Parent = gloss
local cap = Instance.new("Frame")
cap.Name = "TopCap"
cap.Size = UDim2.fromScale(1, 1 / MS.Segments)
cap.BackgroundColor3 = Color3.new(1, 1, 1)
cap.BackgroundTransparency = MS.CapTransparency
cap.BorderSizePixel = 0
cap.ZIndex = 2
cap.Parent = bar
local capCorner = Instance.new("UICorner")
capCorner.CornerRadius = UDim.new(1, 0)
capCorner.Parent = cap

for i = 1, MS.Segments - 1 do
	local line = Instance.new("Frame")
	line.Name = "Line"
	line.AnchorPoint = Vector2.new(0, 0.5)
	line.Position = UDim2.fromScale(0, i / MS.Segments)
	line.Size = UDim2.new(1, 0, 0, MS.LineThickness)
	line.BackgroundColor3 = OUTLINE
	line.BackgroundTransparency = MS.LineTransparency
	line.BorderSizePixel = 0
	line.ZIndex = 3
	line.Parent = bar
end

local gold = Instance.new("Frame") -- kept (hidden) so older checks still find it
gold.Name = "Perfect"
gold.AnchorPoint = Vector2.new(0, 1)
gold.Position = UDim2.fromScale(0, 1 - L.Perfect.From)
gold.Size = UDim2.fromScale(1, L.Perfect.To - L.Perfect.From)
gold.BackgroundColor3 = L.Perfect.Color
gold.BackgroundTransparency = MS.PerfectTransparency
gold.BorderSizePixel = 0
gold.ZIndex = 2
gold.Parent = bar

local markerFrame = Instance.new("Frame")
markerFrame.Name = "Marker"
markerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
markerFrame.Size = UDim2.new(1, MS.MarkerOverhang * 2, 0, MS.MarkerHeight)
markerFrame.Position = UDim2.fromScale(0.5, 1)
markerFrame.BackgroundColor3 = Color3.new(1, 1, 1)
markerFrame.BorderSizePixel = 0
markerFrame.ZIndex = 5
markerFrame.Parent = meter
local markerCorner = Instance.new("UICorner")
markerCorner.CornerRadius = UDim.new(1, 0)
markerCorner.Parent = markerFrame
stroke(markerFrame, MS.MarkerOutline).ApplyStrokeMode = Enum.ApplyStrokeMode.Border

local bonus = text(markerFrame, "Bonus", "", Color3.new(1, 1, 1))
bonus.AnchorPoint = Vector2.new(0, 0.5)
bonus.Size = UDim2.fromOffset(MS.BonusWidth, MS.BonusHeight)
bonus.Position = UDim2.new(1, MS.BonusGap, 0.5, 0)
bonus.TextXAlignment = Enum.TextXAlignment.Left
bonus.ZIndex = 6
local bonusStroke = bonus:FindFirstChildOfClass("UIStroke")
if bonusStroke then
	bonusStroke.Thickness = MS.BonusOutline
end

-- S15: "+19 POWER" slides off the marker and fades (TFFA), and the meter shrinks away
local powerFloat = text(gui, "PowerFloat", "", MS.PowerColor)
powerFloat.AnchorPoint = Vector2.new(0, 0.5)
powerFloat.Size = UDim2.fromOffset(MS.PowerWidth, MS.PowerHeight)
powerFloat.TextXAlignment = Enum.TextXAlignment.Left
powerFloat.Visible = false
powerFloat.ZIndex = 8
local function floatPower(value: string)
	local abs, size = markerFrame.AbsolutePosition, markerFrame.AbsoluteSize
	local inset = gui.AbsolutePosition
	local x = abs.X - inset.X + size.X + MS.BonusGap
	local y = abs.Y - inset.Y + size.Y / 2
	powerFloat.Text = value
	powerFloat.Position = UDim2.fromOffset(x - 6, y + MS.PowerRise * 0.35)
	powerFloat.TextTransparency = 0
	local st = powerFloat:FindFirstChildOfClass("UIStroke")
	if st then st.Transparency = 0 end
	powerFloat.Visible = true
	local info = TweenInfo.new(MS.PowerSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(powerFloat, info, { Position = UDim2.fromOffset(x + MS.PowerDrift, y - MS.PowerRise), TextTransparency = 1 }):Play()
	if st then TweenService:Create(st, info, { Transparency = 1 }):Play() end
end
local function shrinkMeter()
	local tw = TweenService:Create(meterScale, TweenInfo.new(MS.ShrinkSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	tw.Completed:Once(function()
		if meterScale.Scale < 0.05 then
			meter.Visible = false
			meterScale.Scale = 1
		end
	end)
	tw:Play()
end

-- "TAP TO THROW!" under the character. Tap anywhere (or Space on a keyboard).
local fire = text(gui, "TapHint", L.TapText, Color3.new(1, 1, 1))
fire.AnchorPoint = Vector2.new(0.5, 0.5)
fire.Position = UDim2.fromScale(L.TapTextX, L.TapTextY)
fire.Size = UDim2.fromScale(0.42, 0.075)
fire.Visible = false
fire.BackgroundTransparency = 1 -- S10: plain outlined words, like TFFA (no green band)
local fireScale = Instance.new("UIScale")
fireScale.Parent = fire

-- Big word popup ("PERFECT!", "GREAT!", "NEW BEST!") with a small line under it ("+19 POWER")
local word = text(gui, "ZoneWord", "", Color3.new(1, 1, 1))
word.AnchorPoint = Vector2.new(0.5, 0.5)
word.Position = UDim2.fromScale(0.5, 0.36)
word.Size = UDim2.fromScale(0.5, 0.11)
word.Visible = false
local wordScale = Instance.new("UIScale")
wordScale.Parent = word
local wordSub = text(word, "Sub", "", Color3.fromRGB(255, 235, 120))
wordSub.AnchorPoint = Vector2.new(0.5, 0)
wordSub.Position = UDim2.fromScale(0.5, 1)
wordSub.Size = UDim2.fromScale(0.7, 0.5)

-- S1: the live counters, top center: distance, then LUCK, then the zone name
local counters = Instance.new("Frame")
counters.Name = "FlightCounters"
counters.AnchorPoint = Vector2.new(0.5, 0)
counters.Position = UDim2.new(0.5, 0, 0, 52)
counters.Size = UDim2.fromScale(0.5, 0.25)
counters.BackgroundTransparency = 1
counters.Visible = false
counters.Parent = gui
local countersScale = Instance.new("UIScale")
countersScale.Parent = counters
-- S10 feel fix: like TFFA, only the luck number, a small LUCK word and the zone.
-- (distanceText stays as a hidden label so older code paths keep working)
local HUD = Config.FlightHud
counters.Position = UDim2.new(0.5, 0, 0, HUD.Top)
counters.Size = UDim2.fromScale(HUD.Width, HUD.Height)
local distanceText = text(counters, "Distance", "", Color3.new(1, 1, 1))
distanceText.Visible = false
local luckText = text(counters, "Luck", "1.00X", HUD.LuckColors[1])
luckText.AnchorPoint = Vector2.new(0.5, 0)
luckText.Position = UDim2.fromScale(0.5, 0)
luckText.Size = UDim2.fromScale(1, HUD.LuckShare)
local luckStroke = luckText:FindFirstChildOfClass("UIStroke")
if luckStroke then
	luckStroke.Thickness = HUD.LuckOutline
end
local luckScale = Instance.new("UIScale")
luckScale.Parent = luckText
-- TFFA: translucent early pill, colour-changing number, late serrated red banner.
local luckPlate = Instance.new("Frame")
luckPlate.Name = "LuckPlate"
luckPlate.AnchorPoint = Vector2.new(0.5, 0)
luckPlate.Position = UDim2.fromScale(0.5, -0.04)
luckPlate.Size = UDim2.fromScale(HUD.PlateWidth, HUD.LuckShare + HUD.WordShare)
luckPlate.BackgroundColor3 = HUD.PlateColor
luckPlate.BackgroundTransparency = HUD.PlateTransparency
luckPlate.BorderSizePixel = 0
luckPlate.ZIndex = 0
luckPlate.Parent = counters
UiKit.corner(luckPlate, HUD.PlateRadius)
local spikes = Instance.new("Frame")
spikes.Name = "LateLuckSpikes"
spikes.BackgroundTransparency = 1
spikes.Size = UDim2.fromScale(1,1)
spikes.Visible = false
spikes.ZIndex = 0
spikes.Parent = luckPlate
for i = 1, HUD.SpikeCount do
 for _, y in {0, 1} do
  local tip = Instance.new("Frame")
  tip.Name = "Tip"
  tip.AnchorPoint = Vector2.new(0.5, 0.5)
  tip.Position = UDim2.fromScale(i / (HUD.SpikeCount + 1), y)
  tip.Size = UDim2.fromScale(HUD.SpikeSize, HUD.SpikeSize)
  tip.Rotation = 45
  tip.BackgroundColor3 = HUD.LatePlateColor
  tip.BackgroundTransparency = HUD.PlateTransparency
  tip.BorderSizePixel = 0
  tip.ZIndex = 0
  tip.Parent = spikes
 end
end
local plateScale = Instance.new("UIScale")
plateScale.Parent = luckPlate
luckText.ZIndex = 3
local luckWord = text(counters, "LuckWord", "LUCK", Color3.new(1, 1, 1))
luckWord.AnchorPoint = Vector2.new(0.5, 0)
luckWord.Position = UDim2.fromScale(0.5, HUD.LuckShare - 0.04)
luckWord.Size = UDim2.fromScale(0.3, HUD.WordShare)
local zonePill = Instance.new("Frame")
zonePill.Name = "ZonePill"
zonePill.AnchorPoint = Vector2.new(0.5, 0)
zonePill.Position = UDim2.fromScale(0.5, HUD.LuckShare + HUD.WordShare - 0.02)
zonePill.Size = UDim2.fromScale(HUD.PillWidth, HUD.PillShare)
zonePill.BackgroundColor3 = Color3.new(0, 0, 0)
zonePill.BackgroundTransparency = HUD.PillTransparency
zonePill.Parent = counters
local pillCorner = Instance.new("UICorner")
pillCorner.CornerRadius = UDim.new(0, 0)
pillCorner.Parent = zonePill
if HUD.PillFade and HUD.PillFade > 0 then
	-- S15: soft ends, like TFFA's zone strip
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(HUD.PillFade, 0),
		NumberSequenceKeypoint.new(1 - HUD.PillFade, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = zonePill
end
local pillScale = Instance.new("UIScale")
pillScale.Parent = zonePill
local zoneText = text(zonePill, "Zone", "", Color3.new(1, 1, 1))
zoneText.Position = UDim2.fromScale(0.06, 0.2) -- S21: smaller zone name (was 0.12 / 0.76)
zoneText.Size = UDim2.fromScale(0.88, 0.6)

-- the screen edges warm up as the luck climbs (strongest in the last zones)
local heat = Instance.new("Frame")
heat.Name = "LuckHeat"
heat.BackgroundTransparency = 1
heat.Size = UDim2.fromScale(1, 1)
heat.ZIndex = 0
heat.Visible = false
heat.Parent = gui
local heatEdges: { Frame } = {}
for i, e in { { 0, 0, 1, 0.3, 90 }, { 0, 0.7, 1, 0.3, -90 }, { 0, 0, 0.2, 1, 0 }, { 0.8, 0, 0.2, 1, 180 } } do
	local f = Instance.new("Frame")
	f.Name = "Heat" .. i
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(e[1], e[2])
	f.Size = UDim2.fromScale(e[3], e[4])
	f.BackgroundTransparency = 1
	f.Parent = heat
	local g = Instance.new("UIGradient")
	g.Rotation = e[5]
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
	table.insert(heatEdges, f)
end
local lastWholeLuck = 1

-- luck colour: white at 1X, warming through yellow and orange to pink/purple
local function luckColor(l: number): Color3
	local stops = HUD.LuckColors
	-- S21: LUCK now grows to 10,000X, so the colour climbs on a log scale (1X white ... LuckColorTop red)
	local k = math.clamp(math.log(math.max(1, l)) / math.log(math.max(1.01, HUD.LuckColorTop)), 0, 1) * (#stops - 1)
	local i = math.floor(k)
	if i >= #stops - 1 then
		return stops[#stops]
	end
	return stops[i + 1]:Lerp(stops[i + 2], k - i)
end

-- S21: "2.35X", then "145.5X", then "1,250X" (big numbers late in the valley)
local function luckString(l: number): string
	if l < 100 then
		return string.format("%.2fX", l)
	elseif l < 1000 then
		return string.format("%.1fX", l)
	end
	return Format.commas(l) .. "X"
end

-- S21: the number pops at every whole X below 10X, then every LuckPopStep (x1.15) above
local function luckMark(l: number): number
	if l < 10 then
		return math.floor(l)
	end
	return 10 + math.floor(math.log(l / 10) / math.log(HUD.LuckPopStep or 1.15))
end

local function showLuck(l: number)
	luckText.Text = luckString(l)
	local c = luckColor(l)
	local late = l >= HUD.LateLuck
	-- S18: past RainbowFrom the number cycles through the rainbow
	if HUD.RainbowFrom and l >= HUD.RainbowFrom then
		c = Color3.fromHSV(FlightFlair.rainbowHue(os.clock(), HUD.RainbowSpeed), 0.6, 1) -- never purple
	end
	luckText.TextColor3 = if late and not (HUD.RainbowFrom and l >= HUD.RainbowFrom) then HUD.LateTextColor else c
	-- S18: the number shakes at high luck (more the higher it is)
	if HUD.ShakeFrom and l >= HUD.ShakeFrom then
		local j = math.clamp((l - HUD.ShakeFrom) / math.max(0.01, HUD.ShakeFull - HUD.ShakeFrom), 0, 1) * HUD.ShakeMax * comfort()
		luckText.Position = UDim2.new(0.5, (math.random() - 0.5) * 2 * j, 0, (math.random() - 0.5) * 2 * j)
		luckText.Rotation = (math.random() - 0.5) * j * 0.8
	else
		luckText.Position = UDim2.fromScale(0.5, 0)
		luckText.Rotation = 0
	end
	luckPlate.BackgroundColor3 = if late then HUD.LatePlateColor else HUD.PlateColor
	spikes.Visible = late
	local whole = luckMark(l)
	if whole > lastWholeLuck then
		lastWholeLuck = whole
		luckScale.Scale = HUD.WholePop
		TweenService:Create(luckScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		plateScale.Scale = HUD.WholePop
		TweenService:Create(plateScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local strength = math.clamp((l - HUD.HeatFrom) / math.max(0.01, HUD.HeatFull - HUD.HeatFrom), 0, 1) * HUD.HeatMax
	heat.Visible = strength > 0.01
	for _, f in heatEdges do
		f.BackgroundColor3 = c
		f.BackgroundTransparency = 1 - strength
	end
end

-- S1: the big zone flash in the middle ("BERRY FOREST!")
local flash = text(gui, "ZoneFlash", "", Color3.new(1, 1, 1))
flash.AnchorPoint = Vector2.new(0.5, 0.5)
flash.Position = UDim2.fromScale(0.5, 0.5)
flash.Size = UDim2.fromScale(0.8, 0.14)
flash.Visible = false
local flashScale = Instance.new("UIScale")
flashScale.Parent = flash

-- Zone banner on landing ("SUNFLOWER FIELDS" / "152 studs" / "Next zone in 248 studs")
local banner = text(gui, "BandBanner", "", Color3.new(1, 1, 1))
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.15)
banner.Size = UDim2.fromScale(0.6, 0.1)
banner.Visible = false
local bannerSub = text(banner, "Sub", "", Color3.fromRGB(255, 235, 120))
bannerSub.AnchorPoint = Vector2.new(0.5, 0)
bannerSub.Position = UDim2.fromScale(0.5, 1)
bannerSub.Size = UDim2.fromScale(0.6, 0.55)
local nextZone = text(gui, "NextZone", "", Color3.new(1, 1, 1))
nextZone.AnchorPoint = Vector2.new(0.5, 0)
nextZone.Position = UDim2.fromScale(0.5, 0.26)
nextZone.Size = UDim2.fromScale(0.5, 0.05)
nextZone.Visible = false

local skipHint = text(gui, "SkipHint", "Tap anywhere to skip", Color3.new(1, 1, 1))
skipHint.AnchorPoint = Vector2.new(0.5, 1)
skipHint.Position = UDim2.new(0.5, 0, 1, -(if Config.Inventory.HotbarTools then Config.HotbarArt.Bottom else 24))
skipHint.Size = UDim2.fromScale(0.4, 0.06)
skipHint.Visible = false

-- S18: "TAP TO SPEED UP" on long flights to a new zone (the server checks the timing)
local ffHint = text(gui, "SpeedUpHint", Config.FastForwardHint.Text, Color3.new(1, 1, 1))
ffHint.AnchorPoint = Vector2.new(0.5, 1)
ffHint.Position = skipHint.Position
ffHint.Size = skipHint.Size
ffHint.Visible = false
local ffScale = Instance.new("UIScale")
ffScale.Parent = ffHint

local leaveHint = text(gui, "LeaveHint", "Step off the pad to stop", Color3.new(1, 1, 1))
leaveHint.AnchorPoint = Vector2.new(0.5, 0)
leaveHint.Position = UDim2.fromScale(0.5, L.TapTextY + 0.05)
leaveHint.Size = UDim2.fromOffset(240, 26)
leaveHint.TextTransparency = 0.25
leaveHint.Visible = false

-- Playtest 3: the throw's screen effects, from the reference.
-- A white flash when you tap.
local tapFlash = Instance.new("Frame")
tapFlash.Name = "TapFlash"
tapFlash.Size = UDim2.fromScale(1, 1)
tapFlash.BackgroundColor3 = Color3.new(1, 1, 1)
tapFlash.BackgroundTransparency = 1
tapFlash.BorderSizePixel = 0
tapFlash.Active = false
tapFlash.ZIndex = 50
tapFlash.Visible = false
tapFlash.Parent = gui

-- S18: the warm wash over the screen during a Perfect's slow motion
local slowWash = Instance.new("Frame")
slowWash.Name = "SlowMoWash"
slowWash.Size = UDim2.fromScale(1, 1)
slowWash.BackgroundTransparency = 1
slowWash.BorderSizePixel = 0
slowWash.Active = false
slowWash.ZIndex = 49
slowWash.Visible = false
slowWash.Parent = gui

local function flashScreen()
	if L.TapFlash <= 0 then
		return
	end
	tapFlash.Visible = true
	tapFlash.BackgroundTransparency = 1 - L.TapFlash
	local tw = TweenService:Create(tapFlash, TweenInfo.new(L.TapFlashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
	tw.Completed:Once(function()
		tapFlash.Visible = false
	end)
	tw:Play()
end

-- The front shot's wind: a bright haze along the bottom of the screen and
-- thin white streaks flying across it. All 2D, so it's cheap on phones.
local wind = Instance.new("Frame")
wind.Name = "Wind"
wind.Size = UDim2.fromScale(1, 1)
wind.BackgroundTransparency = 1
wind.ClipsDescendants = true
wind.Visible = false
wind.ZIndex = 40
wind.Parent = gui

local haze = Instance.new("Frame")
haze.Name = "Haze"
haze.AnchorPoint = Vector2.new(0, 1)
haze.Position = UDim2.fromScale(0, 1)
haze.Size = UDim2.fromScale(1, 0.45)
haze.BackgroundColor3 = Color3.new(1, 1, 1)
haze.BackgroundTransparency = 1
haze.BorderSizePixel = 0
haze.ZIndex = 40
haze.Parent = wind
local hazeFade = Instance.new("UIGradient")
hazeFade.Rotation = 90 -- top of the haze clear, bottom white
hazeFade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
hazeFade.Parent = haze

local streaks: { Frame } = {}
for i = 1, L.WindStreaks do
	local s = Instance.new("Frame")
	s.Name = "Streak"
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.BackgroundColor3 = Color3.new(1, 1, 1)
	s.BorderSizePixel = 0
	s.ZIndex = 41
	s.Visible = false
	local g = Instance.new("UIGradient") -- soft at both ends
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = s
	s.Parent = wind
	streaks[i] = s
end

local windToken = 0
local function windBurst(seconds: number)
	if L.WindHaze <= 0 and L.WindStreaks <= 0 then
		return
	end
	windToken += 1
	local my = windToken
	wind.Visible = true
	haze.BackgroundTransparency = 1 - L.WindHaze
	local untilAt = os.clock() + seconds
	-- each streak flies across, again and again, until the front shot ends
	for i, s in streaks do
		task.spawn(function()
			task.wait((i - 1) / math.max(1, #streaks) * L.WindStreakSeconds)
			while windToken == my and os.clock() < untilAt do
				local y = 0.45 + math.random() * 0.52
				s.Size = UDim2.new(0.18 + math.random() * 0.25, 0, 0, math.random(3, 7))
				s.Position = UDim2.fromScale(1.3, y)
				s.Visible = true
				local tw = TweenService:Create(s, TweenInfo.new(L.WindStreakSeconds * (0.8 + math.random() * 0.4), Enum.EasingStyle.Linear), { Position = UDim2.fromScale(-0.3, y) })
				tw:Play()
				tw.Completed:Wait()
			end
			s.Visible = false
		end)
	end
	task.delay(seconds, function()
		if windToken ~= my then
			return
		end
		TweenService:Create(haze, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
		task.delay(0.2, function()
			if windToken == my then
				wind.Visible = false
			end
		end)
	end)
end

local function hideLater(label: GuiObject, seconds: number)
	local token = tostring(os.clock()) .. tostring(math.random())
	label:SetAttribute("Token", token)
	task.delay(seconds, function()
		if label:GetAttribute("Token") == token then
			label.Visible = false
		end
	end)
end

local function popWord(value: string, color: Color3, big: boolean, sub: string?)
	word.Text = value
	word.TextColor3 = color
	wordSub.Text = sub or ""
	word.Visible = true
	wordScale.Scale = if big then 1.8 else 1.4
	TweenService:Create(wordScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if big then 1.15 else 1 }):Play()
	hideLater(word, if sub then 1.5 else 1.1)
end

-- S15 (TFFA): "PERFECT!" small and bright under the character, rising and fading
local throwWordLabel = text(gui, "ThrowWord", "", Color3.new(1, 1, 1))
throwWordLabel.AnchorPoint = Vector2.new(0.5, 0.5)
throwWordLabel.Size = UDim2.fromScale(MS.WordWidth, MS.WordHeight)
throwWordLabel.Visible = false
throwWordLabel.ZIndex = 8
local throwWordScale = Instance.new("UIScale")
throwWordScale.Parent = throwWordLabel
local function throwWord(value: string, color: Color3)
	throwWordLabel.Text = value
	throwWordLabel.TextColor3 = color
	throwWordLabel.TextTransparency = 0
	local st = throwWordLabel:FindFirstChildOfClass("UIStroke")
	if st then st.Transparency = 0 end
	throwWordLabel.Position = UDim2.fromScale(L.TapTextX, L.TapTextY + MS.WordRise)
	throwWordLabel.Visible = true
	throwWordScale.Scale = 0.6
	TweenService:Create(throwWordScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(throwWordLabel, TweenInfo.new(MS.WordSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(L.TapTextX, L.TapTextY - MS.WordRise) }):Play()
	task.delay(MS.WordSeconds * 0.55, function()
		local info = TweenInfo.new(MS.WordSeconds * 0.45)
		TweenService:Create(throwWordLabel, info, { TextTransparency = 1 }):Play()
		if st then TweenService:Create(st, info, { Transparency = 1 }):Play() end
	end)
	hideLater(throwWordLabel, MS.WordSeconds + 0.05)
end

local function showBanner(title: string, sub: string)
	banner.Text = title
	bannerSub.Text = sub
	banner.Visible = true
	hideLater(banner, 2.2)
end

local zoneJuice: ((band: any) -> ())? = nil -- set once the seed's position is known (below)
local function zoneFlash(_band: any)
	if zoneJuice then zoneJuice(_band) end
	pcall(SoundCues.Play, "ZoneCross") -- sound pass: the gate punch
	-- S18: the zone's name stamps onto the screen as the seed punches through its gate
	local ZG = Config.ZoneGates
	if ZG and ZG.Stamp and _band then
		flash.Text = (if _band.Emoji then _band.Emoji .. " " else "") .. string.upper(_band.Name) -- S21: emoji + name
		flash.TextColor3 = _band.Label or Color3.new(1, 1, 1)
		flash.TextTransparency = 0
		flash.Visible = true
		flash.Position = UDim2.fromScale(0.5, ZG.StampY or 0.5)
		local size = ZG.StampSize or 1
		flashScale.Scale = ZG.StampScale * size
		TweenService:Create(flashScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = size }):Play()
		task.delay(0.18, function()
			Juice.punch(flash, 0.12, 0.25)
		end)
		hideLater(flash, ZG.StampSeconds)
	end
	-- S10: no big word in the middle; the zone pill and the luck number jump instead
	pillScale.Scale = HUD.ZonePop
	TweenService:Create(pillScale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	luckScale.Scale = HUD.ZoneLuckPop
	TweenService:Create(luckScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

----------------------------------------------------------------------
-- The shared throw pad
----------------------------------------------------------------------
local function character(): (Model?, BasePart?, Humanoid?)
	local char = player.Character
	if not char then
		return nil, nil, nil
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and hum and hum.Health > 0 then
		return char, root, hum
	end
	return nil, nil, nil
end

local function onPad(root: BasePart): boolean
	local zone = launchArea:FindFirstChild("PadZone")
	if not (zone and zone:IsA("BasePart")) then
		return false
	end
	local rel = zone.CFrame:PointToObjectSpace(root.Position)
	local half = zone.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y + 2 and math.abs(rel.Z) <= half.Z
end

-- where you stand to throw: right where you stepped onto the strip, at the throw distance from the edge
local function throwSpot(rootPos: Vector3): Vector3
	local zone = launchArea:FindFirstChild("PadZone")
	local halfX = if zone and zone:IsA("BasePart") then zone.Size.X / 2 - 2 else 0
	return Vector3.new(math.clamp(rootPos.X, -halfX, halfX), rootPos.Y, Config.Map.ThrowSpotZ)
end

----------------------------------------------------------------------
-- Standing to throw: keeps your character in place, facing down the valley
----------------------------------------------------------------------
local hold: { att: Attachment, pos: AlignPosition, rot: AlignOrientation, grab: Vector3, jump: number, jumpH: number }? = nil

local function startHold(root: BasePart, hum: Humanoid)
	if hold then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "ThrowHold"
	att.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Name = "ThrowHoldPos" -- CritterUi removes these by name before taking you home
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	ap.MaxAxesForce = Vector3.new(1e6, 0, 1e6)
	ap.Responsiveness = 30
	ap.Position = root.Position
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "ThrowHoldRot"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e7
	ao.Responsiveness = 40
	ao.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1))
	ao.Parent = root
	hum.AutoRotate = false
	local grab = throwSpot(root.Position)
	hold = { att = att, pos = ap, rot = ao, grab = grab, jump = hum.JumpPower, jumpH = hum.JumpHeight }
	-- no jumping while aiming (also hides the phone jump button)
	hum.JumpPower = 0
	hum.JumpHeight = 0
end

local function stopHold()
	local h = hold
	if not h then
		return
	end
	hold = nil
	h.pos:Destroy()
	h.rot:Destroy()
	h.att:Destroy()
	local _, _, hum = character()
	if hum then
		hum.AutoRotate = true
		hum.JumpPower = h.jump
		hum.JumpHeight = h.jumpH
	end
end

-- Off = you can walk around the pad (still aiming); on = held in place facing the valley.
local function setHoldEnabled(h: any, hum: Humanoid, on: boolean)
	if h.pos.Enabled == on then
		return
	end
	h.pos.Enabled = on
	h.rot.Enabled = on
	hum.AutoRotate = not on
end

----------------------------------------------------------------------
-- S1 fix: the spin throw (the poses are in ReplicatedStorage.ThrowAnimation)
----------------------------------------------------------------------
local function setReady(on: boolean)
	ThrowAnimation.SetAiming(player.Character, on)
end

local throwCamStart = 0 -- when you tapped (os.clock), for the camera creeping in during the pause
local baseFov = Workspace.CurrentCamera.FieldOfView
local FS = L.FrontShot
local frontStart = 0 -- when the front shot cut in (os.clock)
local frontRoot = Vector3.zero -- where you stood when it cut in

----------------------------------------------------------------------
-- Camera
----------------------------------------------------------------------
local function setCamera(mode: string)
	local cam = Workspace.CurrentCamera
	if player:GetAttribute("CameraBusy") then
		-- the critter reveal has the camera; remember the mode and apply it when it gives it back
		cameraMode = mode
		return
	end
	if mode == "Off" then
		cam.FieldOfView = baseFov -- in case a throw ended mid front shot
		if cameraMode ~= "Off" then
			cam.CameraType = Enum.CameraType.Custom
			local _, _, hum = character()
			if hum then
				cam.CameraSubject = hum
			end
		end
	else
		cam.CameraType = Enum.CameraType.Scriptable
	end
	cameraMode = mode
end

local function shake(amount: number, seconds: number)
	shakeAmount = amount * comfort()
	shakeSeconds = seconds
	shakeUntil = os.clock() + seconds
end

local function seedPosition(t: number): Vector3
	if not shot then
		return Vector3.zero
	end
	if t < shot.flyAt then
		return shot.from
	end
	-- S2: after the first touch it bounces twice, rolls and stops at `rest`
	if shot.rest and shot.touchAt and t >= shot.touchAt then
		return (LaunchMath.settlePoint(Config.Landing, shot.to, shot.rest, t - shot.touchAt))
	end
	local u = LaunchMath.shownProgress(Config, shot, t - shot.flyAt) -- S18: + Perfect slow motion and Zone Rush (same landing time)
	return LaunchMath.arcPoint(shot.from, shot.to, shot.apex, u, L.ArcFloat) -- playtest 2026-11-18: the same floatier arc as the seed
end

-- bigger seeds need the camera a little further back
local function seedExtra(): number
	local def = Config.Seeds[(player:GetAttribute("BallIndex") :: number?) or 1] or Config.Seeds[1]
	return (def.Size - 1) * L.CameraPerBallSize
end

-- where the chase camera sits for the seed's position at time t
local function followTarget(t: number): CFrame
	local b = seedPosition(t)
	local extra = seedExtra()
	local u = if shot then math.clamp((t - shot.flyAt) / math.max(0.001, (shot.touchAt or (shot.flyAt + (shot.flight or L.MaxFlightSeconds))) - shot.flyAt), 0, 1) else 0
 local bank = math.sin(u * math.pi) * math.sin(t * FA.BankRate) * FA.Bank
 return CFrame.lookAt(b + Vector3.new(0, FA.ChaseUp + extra * 0.5, -FA.ChaseBack - extra), b + Vector3.new(0, -FA.ChaseLookDown, FA.ChaseLook)) * CFrame.Angles(0, 0, bank)
end

-- hard cut to chasing the seed, the view starting a little wide and settling
local function cutToFollow(cam: Camera, t: number)
	cameraMode = "Follow"
	cam.CFrame = followTarget(t)
	cam.FieldOfView = baseFov + L.ThrowFovKick
	-- S18: a Perfect whips round into the chase from the side, wide
	if shot and shot.perfect and TF then
		whipStart = os.clock()
		whipSide = if math.random() < 0.5 then -1 else 1
		cam.FieldOfView = baseFov + L.ThrowFovKick + TF.WhipFov
		Hype.fovPunch(-TF.WhipFov * 0.4, TF.WhipSeconds)
	end
	if slowTinted then
		slowTinted = false
		local tw = TweenService:Create(slowWash, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
		tw.Completed:Once(function()
			if not slowTinted then
				slowWash.Visible = false
			end
		end)
		tw:Play()
	end

end

local function updateCamera(dt: number, t: number)
	if cameraMode == "Off" or player:GetAttribute("CameraBusy") then
		return -- the critter reveal borrows the camera for a moment
	end
	local cam = Workspace.CurrentCamera
	local target: CFrame
	local speed = 8
	local _, root = character()
	-- Playtest 4 (from the reference): the camera rushes in over your shoulder as
	-- the spin starts, then CUTS to the front, so the coil and the throw itself are
	-- seen from the front. A moment after the seed leaves your hand it cuts to the chase.
	local sinceTap = os.clock() - throwCamStart
	local frontLen = math.max(0.2, L.WindupSeconds - FS.CutAt + FS.AfterRelease)
	if cameraMode == "Throw" then
		if FS.On and root and sinceTap >= L.ThrowPauseSeconds + FS.CutAt then
			cameraMode = "Front"
			frontStart = os.clock()
			frontRoot = root.Position
			cam.FieldOfView = baseFov + FS.Fov
			windBurst(frontLen)
		elseif not FS.On and shot and t >= shot.flyAt then
			cutToFollow(cam, t)
		end
	end
	-- S18: the front shot holds through the slow motion (playtest 2026-11-18: a new zone only, shot.slowMo)
	local slowHold = 0
	if shot and shot.slowMo and TF and LaunchMath.slowMoElapsed(TF, 0.01, shot.flight or 0) < 0.01 then
		slowHold = TF.SlowSeconds
		if cameraMode == "Front" and t >= shot.flyAt and not slowTinted then
			slowTinted = true
			slowWash.BackgroundColor3 = TF.SlowTint
			slowWash.BackgroundTransparency = 1 - TF.SlowTintStrength
			slowWash.Visible = true
		end
	end
	if cameraMode == "Front" and shot and t >= shot.flyAt + math.max(FS.AfterRelease, slowHold) then
		cutToFollow(cam, t)
	end
	if cameraMode == "Aim" and hold and root then
		-- close over-the-shoulder view, looking down the valley (like the reference)
		local g = root.Position
		local look = g + Vector3.new(0, L.AimLookUp, L.AimLookAhead)
		target = CFrame.lookAt(g + Vector3.new(L.AimCameraSide, L.AimCameraUp, -L.AimCameraBack), look)
		speed = 10
	elseif cameraMode == "Throw" and root then
		-- behind you through the pause and the snap, creeping in a little
		local u = math.clamp((os.clock() - throwCamStart) / math.max(0.05, L.ThrowPauseSeconds), 0, 1)
		local back = L.AimCameraBack - L.PausePushIn * (1 - (1 - u) * (1 - u))
		-- once the spin starts, rush in low over the shoulder (the front cut follows)
		local w = math.clamp((sinceTap - L.ThrowPauseSeconds) / math.max(0.05, FS.CutAt), 0, 1)
		back += (FS.RushBack - back) * w * w
		local up = L.AimCameraUp + (FS.RushUp - L.AimCameraUp) * w * w
		local g = root.Position
		local look = g + Vector3.new(0, L.AimLookUp, L.AimLookAhead)
		target = CFrame.lookAt(g + Vector3.new(L.AimCameraSide, up, -back), look)
		speed = 12 + 30 * w
	elseif cameraMode == "Front" then
		-- the hard cut: close and low in front of you, looking back at you,
		-- sliding back a little while it holds. Set directly, no smoothing.
		local u = math.clamp((os.clock() - frontStart) / frontLen, 0, 1)
		local g = frontRoot
		local dist = FS.Distance + FS.Drift * (1 - (1 - u) * (1 - u))
		local cf = CFrame.lookAt(g + Vector3.new(FS.Side, FS.Up, dist), g + Vector3.new(0, FS.LookUp, 0))
		if slowTinted and TF then
			cam.FieldOfView = baseFov + FS.Fov - TF.SlowZoom
		end
		local shakeLeft = shakeUntil - os.clock()
		if shakeLeft > 0 then
			local k = shakeAmount * (shakeLeft / shakeSeconds)
			cf *= CFrame.new((math.random() - 0.5) * 2 * k, (math.random() - 0.5) * 2 * k, 0)
		end
		cam.CFrame = cf
		return
	elseif cameraMode == "Follow" and shot then
		target = followTarget(t)
  local kick = math.max(0, 1 - (os.clock() - zoneKickAt) / FA.ZoneKickSeconds) * FA.ZoneKick
  -- S18: wider while rushing through zones you've found, and for a moment after a speed-up tap
  local rushFov = rushK * (if ZR then ZR.Fov else 0)
  local ff = math.max(0, 1 - (os.clock() - ffWhooshAt) / 0.8) * Config.FastForwardHint.Fov
  cam.FieldOfView += (baseFov + FA.Fov + kick + rushFov + ff - cam.FieldOfView) * (1 - math.exp(-FA.FovGlide * dt))
  -- S18: the Perfect whip swings in from the side and settles
  if TF then
   local w = math.clamp((os.clock() - whipStart) / TF.WhipSeconds, 0, 1)
   if w < 1 then
    local swing = (1 - w) ^ 3 * math.rad(TF.WhipAngle) * whipSide
    local pivot = seedPosition(t)
    local offset = target.Position - pivot
    target = CFrame.new(pivot) * CFrame.Angles(0, swing, 0) * CFrame.new(offset) * target.Rotation
    target = CFrame.lookAt(target.Position, pivot + Vector3.new(0, -FA.ChaseLookDown, 0)) * CFrame.Angles(0, 0, swing * 0.3)
    cam.CFrame = target
    return
   end
  end
  -- Match the seed's translation exactly, even on the longest, fastest throws.
  cam.CFrame = CFrame.new(target.Position) * cam.CFrame.Rotation:Lerp(target.Rotation, 1 - math.exp(-FA.FovGlide * dt))
  return
	elseif cameraMode == "Hold" then
		target = CFrame.lookAt(cam.CFrame.Position, holdLook)
		speed = 5
	else
		return
	end
	local alpha = 1 - math.exp(-dt * speed)
	local cf = cam.CFrame:Lerp(target, alpha)
	local shakeLeft = shakeUntil - os.clock()
	if shakeLeft > 0 then
		local k = shakeAmount * (shakeLeft / shakeSeconds)
		cam.CFrame = cf * CFrame.new((math.random() - 0.5) * 2 * k, (math.random() - 0.5) * 2 * k, 0)
	else
		cam.CFrame = cf
	end
end

----------------------------------------------------------------------
-- Show / hide the aiming UI
----------------------------------------------------------------------
-- S15: the floating zone names over the strip hide while a seed is in the air
-- (the zone already shows at the top of the screen, like TFFA)
local bandLabelsShown = true
RunService.Heartbeat:Connect(function()
	local want = (phase == "Idle" or phase == "Aiming" or phase == "Tapped") and not player:GetAttribute("CameraBusy")
	if want == bandLabelsShown then
		return
	end
	bandLabelsShown = want
	for _, d in workspace:GetDescendants() do
		if d.Name == "BandLabel" and d:IsA("BillboardGui") then
			d.Enabled = want
		end
	end
end)

local function showAimUI(on: boolean)
	meter.Visible = on
	fire.Visible = on
	leaveHint.Visible = false -- S10: removed (TFFA shows only TAP TO THROW!)
	if on then
		fire.Text = L.TapText
		fireScale.Scale = 1
		meterScale.Scale = 0.6
		TweenService:Create(meterScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local function letGo()
	stopFlightHype()
	if phase == "Aiming" or phase == "Requested" then
		remote:FireServer("Cancel")
	end
	phase = "Idle"
	showAimUI(false)
	stopHold()
	setReady(false)
	setCamera("Off")
end

----------------------------------------------------------------------
-- Throwing
----------------------------------------------------------------------
local function tryFire()
	if phase ~= "Aiming" then
		return
	end
	local t = now()
	if t - meterStart < L.MinAimSeconds then
		return
	end
	phase = "Tapped"
	tappedMarker = LaunchMath.markerAt(L, t - meterStart)
	-- threw while walking: plant your feet where you are
	local _, _, hum = character()
	if hold and hum then
		setHoldEnabled(hold, hum, true)
	end
	-- flash and start the throw straight away so the tap feels instant: the brace
	-- (while PERFECT shows), then the snap; the camera cuts to the front at release
	flashScreen()
	ThrowAnimation.Throw(player.Character, LaunchMath.releaseDelay(L), L.ThrowPauseSeconds, L.Slash)
	throwCamStart = os.clock()
	setCamera("Throw")
	fireScale.Scale = 0.9
	TweenService:Create(fireScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	remote:FireServer("Fire", t)
	-- if the server never answers, give the controls back
	local myMeter = meterStart
	task.delay(3, function()
		if phase == "Tapped" and meterStart == myMeter then
			letGo()
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and phase == "Aiming" then
		local kind = input.UserInputType
		if input.KeyCode == Enum.KeyCode.Space or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			tryFire()
			return
		end
	end
	if phase == "Flying" and shot and shot.canSkip and not skipSent then
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
			if now() - shot.flyAt >= L.SkipAfterSeconds then
				skipSent = true
				skipHint.Visible = false
				remote:FireServer("Skip")
			end
		end
	elseif phase == "Flying" and shot and not shot.canSkip and not skipSent and not processed then
		-- S17: a new zone can't be skipped, but a long ride can be sped up (the server checks)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
			if now() - shot.flyAt >= L.FastForwardAfter and shot.flyAt + shot.flight - now() > L.FastForwardSeconds then
				skipSent = true
				ffHint.Visible = false
				remote:FireServer("FastForward")
			end
		end
	end
end)

----------------------------------------------------------------------
-- Server messages
----------------------------------------------------------------------
remote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "AimStarted" then
		if phase ~= "Requested" then
			return
		end
		local _, root, hum = character()
		if not (root and hum) then
			remote:FireServer("Cancel")
			phase = "Idle"
			return
		end
		phase = "Aiming"
		meterStart = data.meterStart
		maxRange = data.maxRange or maxRange
		tappedMarker = nil
		startHold(root, hum)
		setReady(true) -- hold the seed ready beside your shoulder
		showAimUI(true)
		setCamera("Aim")
	elseif action == "Shot" then
		if data.userId ~= player.UserId then
			return
		end
		shot = data
		-- S2: when it first touches the ground (corrected by "Landed" if the flight is skipped)
		shot.touchAt = data.flyAt + data.flight
		shot.touches = 0
		skipSent = false
		phase = "Flying"
		flightBand = 0
		bestPopped = false
		tappedMarker = data.marker
		markerFrame.Position = UDim2.fromScale(0.5, 1 - data.marker)
		bonus.Text = "+" .. tostring(data.meterValue or LaunchMath.meterValue(L, data.marker))
		-- S15 (TFFA): the word sits small under the character and rises, and
		-- "+N POWER" slides off the marker; no big word in the middle
		local power = tonumber(data.meterValue) or LaunchMath.meterValue(L, data.marker)
		perfectStreak = if data.perfect then perfectStreak + 1 else 0
		if data.perfect then
			-- S16: perfects in a row count up ("PERFECT! x3") and burst squares
			local streak = perfectStreak >= Config.Hype.StreakShowFrom
			throwWord(L.Perfect.Word .. (if streak then " x" .. perfectStreak else ""), MS.PowerColor)
			-- 2026-11-19: every throw goes the full range; a Perfect is for luck
			if L.PowerText then
				floatPower("+" .. tostring(power) .. " POWER")
			elseif L.PerfectLuckText then
				floatPower(string.format(L.PerfectLuckText, tostring(L.Perfect.LuckMultiplier)))
			end
			shake(L.PerfectShake, 0.3)
			local at = gui.AbsoluteSize * Vector2.new(L.TapTextX, L.TapTextY)
			Hype.burst(at, Config.Hype.Candy, if streak then 14 + perfectStreak * 4 else 10, if streak then 0.8 else 0.6)
		else
			for _, z in L.Zones do
				if z.Name == data.zone then
					throwWord(z.Word, z.Color)
					if L.PowerText then
						floatPower("+" .. tostring(power) .. " POWER")
					end
				end
			end
		end
		-- (normally the throw already started on your tap; this covers anything that missed it)
		if not ThrowAnimation.IsThrowing(player.Character) and cameraMode ~= "Throw" then
			local left = math.max(0.05, data.flyAt - now())
			local pauseLeft = math.max(0, left - L.WindupSeconds)
			ThrowAnimation.Throw(player.Character, left, pauseLeft, L.Slash)
			throwCamStart = os.clock() - math.max(0, L.ThrowPauseSeconds - pauseLeft)
			setCamera("Throw")
		end
		fire.Visible = false
		leaveHint.Visible = false
		-- the meter stays up through the still beat, like the reference
		task.delay(math.max(0.45, L.ThrowPauseSeconds), function()
			if shot == data then
				shrinkMeter()
			end
		end)
		-- counters at the top: S15 (TFFA) the screen stays clean through the spin,
		-- and the luck appears with the cut to the seed
		lastWholeLuck = luckMark(F.LuckStart)
		showLuck(F.LuckStart)
		zoneText.Text = (if Config.Bands[1].Emoji then Config.Bands[1].Emoji .. " " else "") .. Config.Bands[1].Name
		task.delay(math.max(0, data.flyAt - now()), function()
			if shot ~= data or phase ~= "Flying" then
				return
			end
			counters.Visible = true
			countersScale.Scale = 0.6
			TweenService:Create(countersScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
		-- the camera switches to chasing the seed the moment it leaves your hand (see updateCamera)
	elseif action == "FastForward" then
		-- S17: the rest of the flight takes data.seconds (same landing spot)
		if data.userId ~= player.UserId or not shot or typeof(data.at) ~= "number" or typeof(data.seconds) ~= "number" then
			return
		end
		shot.ff = { at = data.at, seconds = data.seconds }
		shot.touchAt = shot.flyAt + data.at + data.seconds
		-- S18: the whoosh (wider view and full speed lines for a moment)
		ffWhooshAt = os.clock()
		Juice.flash(Color3.new(1, 1, 1), 0.25, 0.25)
	elseif action == "Landed" then
		if data.userId ~= player.UserId then
			return
		end
		phase = "Landed"
		stopFlightHype()
		skipHint.Visible = false
		ffHint.Visible = false
		rushK = 0
		slowTinted = false
		slowWash.Visible = false
		holdLook = data.position
		setCamera("Hold")
		local seedDef = Config.Seeds[data.ball] or Config.Seeds[1]
		shake((if data.perfect then L.ShakePerfect else L.ShakeNormal) * math.sqrt(seedDef.Size), L.ShakeSeconds)
		-- the counters settle on the real result (S10: nothing else on screen)
		local band = Config.Bands[math.max(1, data.band)]
		showLuck(LaunchMath.zoneLuck(Config, data.distance))
		zoneText.Text = (if band.Emoji then band.Emoji .. " " else "") .. band.Name
		hideLater(counters, L.LandingHoldSeconds + 0.4)
		task.delay(L.LandingHoldSeconds + 0.4, function()
			if not counters.Visible then
				heat.Visible = false
			end
		end)
		if data.newBest and not bestPopped then
			popWord("NEW BEST!", F.BestFlagColor, true)
		end
		local holdSeconds = if data.skipped then 0.3 else L.LandingHoldSeconds
		task.delay(holdSeconds, function()
			if phase == "Landed" then
				shot = nil
				setCamera(if hold then "Aim" else "Off")
			end
		end)
	elseif action == "Ready" then
		stopFlightHype()
		if phase == "Landed" or phase == "Flying" then
			shot = nil
			phase = "Idle"
			showAimUI(false)
			stopHold()
			setReady(false)
			setCamera("Off")
		end
	end
end)

----------------------------------------------------------------------
-- Live counters during flight
----------------------------------------------------------------------
-- S13: flying into a new zone: a ring bursts open around the seed and the
-- screen blinks in the zone's colour
zoneJuice = function(band: any)
	local TJ = Config.ThrowJuice
	local color = (band and band.GroundB) or Color3.new(1, 1, 1)
	Juice.shock(seedPosition(now()), Color3.new(1, 1, 1), 3, TJ.ZoneShock)
	Juice.shock(seedPosition(now()), color, 1, TJ.ZoneShock * 0.7, 0.55)
	Juice.flash(color, TJ.ZoneFlash, 0.3)
end

local function updateCounters(t: number)
	if not shot or phase ~= "Flying" then
		return
	end
	local z = math.clamp(seedPosition(t).Z, 0, shot.distance)
	local bandIndex = math.max(1, LaunchMath.bandAt(Config.Bands, z))
	local band = Config.Bands[bandIndex]
	local luckNow = LaunchMath.zoneLuck(Config, z)
	showLuck(luckNow)
	-- sound pass: a tick while the distance counts up, higher the further the seed is
	if os.clock() - blipAt >= Config.Sounds.Blip.Seconds then
		blipAt = os.clock()
		pcall(SoundCues.Play, "DistanceBlip", { speed = SoundCues.blipSpeed(Config, z / math.max(1, shot.distance)) })
	end
	-- S16: the faster the luck climbs, the more speed lines rush past
	local HY = Config.Hype
	local k = math.clamp((luckNow - HY.FlightLinesFrom) / math.max(0.01, HY.FlightLinesFull - HY.FlightLinesFrom), 0, 1) * HY.FlightLinesMax
	-- S18: Zone Rush (racing through zones you've found) and a speed-up tap max the lines out
	local _, rushing = LaunchMath.shownProgress(Config, shot, t - shot.flyAt)
	rushK += ((if rushing then 1 else 0) - rushK) * 0.12
	local ffK = math.max(0, 1 - (os.clock() - ffWhooshAt) / 0.8)
	k = math.max(k, rushK * (if ZR then ZR.Lines else 0), ffK * Config.FastForwardHint.Lines)
	if k > 0 then
		if flightHype then
			flightHype.set(k)
		else
			flightHype = Hype.speedLines(Color3.new(1, 1, 1), k)
		end
	end
	if bandIndex ~= flightBand then
		zoneText.Text = (if band.Emoji then band.Emoji .. " " else "") .. band.Name
		if flightBand > 0 then
			zoneKickAt = os.clock()
   zoneFlash(band) -- crossed a zone line mid-flight
		end
		flightBand = bandIndex
	end
	-- passing your best throw
	local best = shot.best or 0
	if best > 0 and not bestPopped and shot.distance > best + 0.5 and z >= best then
		bestPopped = true
		popWord("NEW BEST!", F.BestFlagColor, true)
	end
end

local speedLines = Instance.new("Frame")
speedLines.Name = "FlightSpeedLines"
speedLines.Size = UDim2.fromScale(1, 1)
speedLines.BackgroundTransparency = 1
speedLines.Visible = false
speedLines.Parent = gui
local flightLines: { Frame } = {}
for i = 1, FA.SpeedStreaks do
 local line = Instance.new("Frame")
 line.AnchorPoint = Vector2.new(0.5, 0.5)
 line.BackgroundColor3 = Config.Colors.TextWhite
 line.BorderSizePixel = 0
 line.Parent = speedLines
 table.insert(flightLines, line)
end
RunService.RenderStepped:Connect(function()
 local on = phase == "Flying" and cameraMode == "Follow" and not player:GetAttribute("CameraBusy")
 speedLines.Visible = on
 if not on then return end
 local size = speedLines.AbsoluteSize
 for i, line in flightLines do
  local angle = i / #flightLines * math.pi * 2
  local u = (os.clock() / FA.StreakSeconds + i / #flightLines) % 1
  local x, y = math.cos(angle), math.sin(angle)
  local radius = FA.StreakInset + u * (FA.StreakOuter - FA.StreakInset)
  line.Position = UDim2.fromScale(0.5 + x * radius, 0.5 + y * radius)
  line.Rotation = math.deg(math.atan2(y * size.Y, x * size.X))
  line.Size = UDim2.fromOffset(math.min(size.X, size.Y) * FA.StreakLength * u, FA.StreakWidth)
  line.BackgroundTransparency = 1 - math.sin(u * math.pi) * (1 - FA.StreakTransparency)
 end
end)

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
	local t = now()
	local _, root, hum = character()

	-- step on the throw pad -> ask to aim
	if root and hum then
		local inside = onPad(root)
		if phase == "Idle" then
			-- Always release the completed throw, even while a card is open or
			-- the reward is in hand. Those branches must never retain the hold.
			if hold then
				stopHold()
				setReady(false)
				setCamera("Off")
			end
			if inside and player:GetAttribute("UiBusy") then
				-- wait while a critter card or a panel is open
			-- S9: carrying a plant no longer blocks throwing (the server allows it)
			elseif inside then
				phase = "Requested"
				requestedAt = os.clock()
				remote:FireServer("Aim")
			elseif hold then
				stopHold()
				setReady(false)
				setCamera("Off")
			elseif cameraMode ~= "Off" then
				setCamera("Off")
			end
		elseif phase == "Requested" and os.clock() - requestedAt > 2 then
			phase = "Idle"
		end
		if not inside then
			carryWarned = false
		end
		if not inside and (phase == "Aiming" or phase == "Requested") then
			letGo()
		end
	elseif phase ~= "Idle" or hold then
		phase = "Idle"
		shot = nil
		showAimUI(false)
		counters.Visible = false
		stopHold()
		setCamera("Off")
	end

	if phase == "Aiming" or phase == "Tapped" then
		local elapsed = t - meterStart
		local pos = tappedMarker or LaunchMath.markerAt(L, elapsed)
		markerFrame.Position = UDim2.fromScale(0.5, 1 - pos)
		local zone = LaunchMath.zoneAt(L, pos)
		bonus.Text = "+" .. tostring(LaunchMath.meterValue(L, pos))
		if phase == "Aiming" then
			fireScale.Scale = 1 + math.sin(os.clock() * 6) * 0.03
		end
		-- walking on the pad while aiming is fine: let go of the hold while the
		-- joystick is pushed, and hold again where you stopped
		if phase == "Aiming" and hum and root and hold then
			local h = hold
			if hum.MoveDirection.Magnitude > 0.1 then
				setHoldEnabled(h, hum, false)
				h.grab = root.Position
			else
				setHoldEnabled(h, hum, true)
			end
		end
	elseif phase == "Flying" and shot then
		skipHint.Visible = shot.canSkip and not skipSent and t - shot.flyAt >= L.SkipAfterSeconds
		-- S18: the speed-up hint, pulsing gently
		local canSpeed = not shot.canSkip and not skipSent and t - shot.flyAt >= L.FastForwardAfter and shot.flyAt + shot.flight - t > L.FastForwardSeconds + 0.3
		ffHint.Visible = canSpeed
		if canSpeed then
			ffScale.Scale = 1 + math.sin(os.clock() * 6) * 0.05
		end
		updateCounters(t)
	end
	-- The reveal owns the camera, but it must not own the player's feet.
	if hold and player:GetAttribute("CameraBusy") then
		stopHold()
		setReady(false)
		setCamera("Off")
	end

	if hold then
		hold.pos.Position = hold.grab
	end
	updateCamera(dt, t)
    -- S8 presentation only: the quest/guide must clear the meter and flight.
    local presentationBusy = phase ~= "Idle"
    if player:GetAttribute("ThrowPresentationBusy") ~= presentationBusy then
        player:SetAttribute("ThrowPresentationBusy",presentationBusy)
    end
end)

player.CharacterAdded:Connect(function()
	hold = nil -- the old constraints went away with the old character
	phase = "Idle"
	shot = nil
	showAimUI(false)
	counters.Visible = false
	skipHint.Visible = false
	ffHint.Visible = false
	cameraMode = "Off"
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end)

-- After the critter card: CritterUi flashes white and takes you to your pen.
-- Stop aiming first so nothing pulls you back to the pad.
player:GetAttributeChangedSignal("GoHome"):Connect(function()
	if phase == "Aiming" or phase == "Requested" then
		remote:FireServer("Cancel")
	end
	phase = "Idle"
	shot = nil
	showAimUI(false)
	counters.Visible = false
	skipHint.Visible = false
	ffHint.Visible = false
	stopHold()
	ThrowAnimation.Stop(player.Character)
	cameraMode = "Off"
end)

-- The critter reveal gives the camera back: if you're still on the pad, take it again
player:GetAttributeChangedSignal("CameraBusy"):Connect(function()
	-- S15 (TFFA): the reveal's dip to black takes the screen; the flight luck goes with it
	if player:GetAttribute("CameraBusy") and phase == "Landed" then
		counters.Visible = false
		heat.Visible = false
	end
	if not player:GetAttribute("CameraBusy") and cameraMode ~= "Off" then
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	end
end)
