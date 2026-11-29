--!strict
-- LaunchClient: your controls for the shared slingshot (M2).
--   * stepping on the launch pad grabs the band and pulls back
--   * the power meter, and tap anywhere to throw ("TAP TO THROW!", or Space on a keyboard)
--   * the camera: aiming view, following the ball, holding on the landing
--   * tap anywhere to skip a flight to a band you've already reached
--   * hold the joystick to let go of the band and walk off the pad
-- The server decides the result. This script only asks and shows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Launch") :: RemoteEvent

local L = Config.Launch
local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local launchArea = map:WaitForChild("Launch")

local FONT = Font.fromEnum(Enum.Font.FredokaOne)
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
local pullDistance = 3
local tappedMarker: number? = nil
local shot: any = nil
local skipSent = false
local cameraMode = "Off" -- "Off", "Aim", "Follow", "Hold"
local holdLook = Vector3.zero
local shakeUntil = 0
local shakeAmount = 0
local carryWarned = false

----------------------------------------------------------------------
-- UI
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LaunchGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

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

-- Power meter (vertical, right of the character), drawn like Throw Food For
-- Animals: a tall pill with a thick dark outline, one smooth fade from red
-- (bottom) through orange and yellow to green (top), split into equal
-- segments by thin dark lines, a wide white pill marker, and the bonus
-- number riding along beside the marker.
local MS = L.Meter
local meter = Instance.new("Frame")
meter.Name = "Meter"
meter.AnchorPoint = Vector2.new(0.5, 0.5)
meter.Position = UDim2.fromScale(MS.X, MS.Y)
meter.Size = UDim2.new(0, MS.Width, MS.Height, 0)
meter.BackgroundColor3 = Color3.new(1, 1, 1)
meter.BorderSizePixel = 0
meter.Visible = false
meter.Parent = gui
local meterCorner = Instance.new("UICorner")
meterCorner.CornerRadius = UDim.new(0.5, 0) -- fully rounded ends (pill)
meterCorner.Parent = meter
stroke(meter, MS.Outline, OUTLINE)

-- the smooth colour fade (top of the gradient = top of the meter)
local fade = Instance.new("UIGradient")
fade.Rotation = 90
do
	local keys = {}
	local zones = L.Zones
	-- one colour at the middle of each zone, plus the very top and bottom
	table.insert(keys, ColorSequenceKeypoint.new(0, zones[#zones].Color:Lerp(Color3.new(1, 1, 1), MS.TopLighten)))
	for i = #zones, 1, -1 do
		local z = zones[i]
		local t = 1 - (z.From + z.To) / 2
		if t > keys[#keys].Time + 0.01 and t < 0.99 then
			table.insert(keys, ColorSequenceKeypoint.new(t, z.Color))
		end
	end
	table.insert(keys, ColorSequenceKeypoint.new(1, zones[1].Color))
	fade.Color = ColorSequence.new(keys)
end
fade.Parent = meter

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.BackgroundTransparency = 1
bar.Size = UDim2.fromScale(1, 1)
bar.ClipsDescendants = true
bar.Parent = meter

-- thin dark lines between the segments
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

-- the Perfect band (brief section 4), kept subtle so the bar still reads as one fade
local gold = Instance.new("Frame")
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
markerCorner.CornerRadius = UDim.new(0.5, 0)
markerCorner.Parent = markerFrame
stroke(markerFrame, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- the bonus number right of the marker ("+6"), moving with it
local bonus = text(markerFrame, "Bonus", "", Color3.new(1, 1, 1))
bonus.AnchorPoint = Vector2.new(0, 0.5)
bonus.Size = UDim2.fromOffset(90, 34)
bonus.Position = UDim2.new(1, 10, 0.5, 0)
bonus.TextXAlignment = Enum.TextXAlignment.Left
bonus.ZIndex = 6

-- "TAP TO THROW!" under the character, like Throw Food For Animals.
-- No button: tap anywhere on the screen to fire (or Space on a keyboard).
local fire = text(gui, "TapHint", L.TapText, Color3.new(1, 1, 1))
fire.AnchorPoint = Vector2.new(0.5, 0.5)
fire.Position = UDim2.fromScale(L.TapTextX, L.TapTextY)
fire.Size = UDim2.fromScale(0.42, 0.075)
fire.Visible = false
local fireText = fire
local fireScale = Instance.new("UIScale")
fireScale.Parent = fire

-- Big word popup ("PERFECT!", "GREAT!")
local word = text(gui, "ZoneWord", "", Color3.new(1, 1, 1))
word.AnchorPoint = Vector2.new(0.5, 0.5)
word.Position = UDim2.fromScale(0.5, 0.24)
word.Size = UDim2.fromScale(0.5, 0.13)
word.Visible = false
local wordScale = Instance.new("UIScale")
wordScale.Parent = word

-- Band banner on landing ("FARMLAND" / "104 studs")
local banner = text(gui, "BandBanner", "", Color3.new(1, 1, 1))
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.17)
banner.Size = UDim2.fromScale(0.6, 0.12)
banner.Visible = false
local bannerSub = text(banner, "Sub", "", Color3.fromRGB(255, 235, 120))
bannerSub.AnchorPoint = Vector2.new(0.5, 0)
bannerSub.Position = UDim2.fromScale(0.5, 1)
bannerSub.Size = UDim2.fromScale(0.6, 0.55)

-- "Tap anywhere to skip"
local skipHint = text(gui, "SkipHint", "Tap anywhere to skip", Color3.new(1, 1, 1))
skipHint.AnchorPoint = Vector2.new(0.5, 1)
skipHint.Position = UDim2.new(0.5, 0, 1, -24)
skipHint.Size = UDim2.fromScale(0.4, 0.06)
skipHint.Visible = false

-- "Walk to let go" hint under TAP TO THROW!
local leaveHint = text(gui, "LeaveHint", "Step off the pad to let go", Color3.new(1, 1, 1))
leaveHint.AnchorPoint = Vector2.new(0.5, 0)
leaveHint.Position = UDim2.fromScale(0.5, L.TapTextY + 0.05)
leaveHint.Size = UDim2.fromOffset(240, 26)
leaveHint.TextTransparency = 0.25
leaveHint.Visible = false

local function popWord(value: string, color: Color3, big: boolean)
	word.Text = value
	word.TextColor3 = color
	word.Visible = true
	word.TextTransparency = 0
	wordScale.Scale = if big then 1.8 else 1.4
	TweenService:Create(wordScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if big then 1.15 else 1 }):Play()
	local token = value .. tostring(os.clock())
	word:SetAttribute("Token", token)
	task.delay(1.1, function()
		if word:GetAttribute("Token") == token then
			word.Visible = false
		end
	end)
end

local function showBanner(title: string, sub: string)
	banner.Text = title
	bannerSub.Text = sub
	banner.Visible = true
	local token = title .. tostring(os.clock())
	banner:SetAttribute("Token", token)
	task.delay(2, function()
		if banner:GetAttribute("Token") == token then
			banner.Visible = false
		end
	end)
end

----------------------------------------------------------------------
-- The shared launch pad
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

-- where you grab the band, and which way is down the valley
local function grabSpot(rootY: number): Vector3
	local sling = launchArea:FindFirstChild("Slingshot")
	local base = sling and sling:FindFirstChild("Base")
	local p = if base and base:IsA("BasePart") then base.Position else (launchArea:FindFirstChild("PadZone") :: BasePart).Position
	return Vector3.new(p.X, rootY, p.Z - L.GrabBehindSlingshot)
end

----------------------------------------------------------------------
-- Holding the band: keeps your character in place, facing down the valley
----------------------------------------------------------------------
local hold: { att: Attachment, pos: AlignPosition, rot: AlignOrientation, grab: Vector3, jump: number, jumpH: number }? = nil
local holdTarget = Vector3.zero

local function startHold(root: BasePart, hum: Humanoid)
	if hold then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "SlingHold"
	att.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Name = "SlingHoldPos" -- CritterUi removes these by name before taking you home
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	ap.MaxAxesForce = Vector3.new(1e6, 0, 1e6)
	ap.Responsiveness = 30
	ap.Position = root.Position
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "SlingHoldRot"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e7
	ao.Responsiveness = 40
	ao.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1))
	ao.Parent = root
	hum.AutoRotate = false
	local grab = grabSpot(root.Position.Y)
	hold = { att = att, pos = ap, rot = ao, grab = grab, jump = hum.JumpPower, jumpH = hum.JumpHeight }
	-- no jumping while holding the band (also hides the phone jump button)
	hum.JumpPower = 0
	hum.JumpHeight = 0
	holdTarget = grab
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

local function shake(amount: number)
	shakeAmount = amount
	shakeUntil = os.clock() + L.ShakeSeconds
end

local function ballPosition(t: number): Vector3
	if not shot then
		return Vector3.zero
	end
	if t < shot.flyAt then
		return shot.from
	end
	local u = LaunchMath.progressAt(L, shot.distance, t - shot.flyAt)
	return LaunchMath.shotPoint(shot.from, shot.to, shot.apex, u, shot.aim)
end

-- M4: bigger balls need the camera further back so they don't fill the screen
local function ballExtra(): number
	local def = Config.WreckingBalls[(player:GetAttribute("BallIndex") :: number?) or 1] or Config.WreckingBalls[1]
	return (def.Size - 1) * L.CameraPerBallSize
end

local function updateCamera(dt: number, t: number)
	if cameraMode == "Off" or player:GetAttribute("CameraBusy") then
		return -- M3: the critter scripts borrow the camera for a moment (first catch)
	end
	local cam = Workspace.CurrentCamera
	local target: CFrame
	local speed = 8
	if cameraMode == "Aim" and hold then
		local g = hold.grab
		local look = Vector3.new(g.X, g.Y + 2, g.Z + 45)
		local extra = ballExtra()
		target = CFrame.lookAt(Vector3.new(g.X + 5, g.Y + L.AimCameraUp + extra * 0.6, g.Z - L.AimCameraBack - extra), look)
	elseif cameraMode == "Follow" and shot then
		local b = ballPosition(t)
		local extra = ballExtra()
		target = CFrame.lookAt(b + Vector3.new(0, L.FollowCameraUp + extra * 0.5, -L.FollowCameraBack - extra), b + Vector3.new(0, -2, 14))
		speed = 7
	elseif cameraMode == "Hold" then
		target = CFrame.lookAt(cam.CFrame.Position, holdLook)
		speed = 5
	else
		return
	end
	local alpha = 1 - math.exp(-dt * speed)
	local cf = cam.CFrame:Lerp(target, alpha)
	-- remove last frame's shake before blending, then add this frame's
	local shakeLeft = shakeUntil - os.clock()
	if shakeLeft > 0 then
		local k = shakeAmount * (shakeLeft / L.ShakeSeconds)
		cam.CFrame = cf * CFrame.new((math.random() - 0.5) * 2 * k, (math.random() - 0.5) * 2 * k, 0)
	else
		cam.CFrame = cf
	end
end

----------------------------------------------------------------------
-- Show / hide the aiming UI
----------------------------------------------------------------------
local function showAimUI(on: boolean)
	meter.Visible = on
	fire.Visible = on
	leaveHint.Visible = on
	if on then
		fireText.Text = L.TapText
		fireScale.Scale = 1
	end
end

local function letGo()
	if phase == "Aiming" or phase == "Requested" then
		remote:FireServer("Cancel")
	end
	phase = "Idle"
	showAimUI(false)
	stopHold()
	setCamera("Off")
end

----------------------------------------------------------------------
-- Firing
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
	-- fired while walking: plant your feet where you are for the release
	local _, _, hum = character()
	if hold and hum then
		setHoldEnabled(hold, hum, true)
	end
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
	-- aiming: tap anywhere (not on a button or the joystick) to fire
	if not processed and phase == "Aiming" then
		local kind = input.UserInputType
		if input.KeyCode == Enum.KeyCode.Space or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			tryFire()
			return
		end
	end
	-- tap anywhere to skip
	if phase == "Flying" and shot and shot.canSkip and not skipSent then
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
			if now() - shot.flyAt >= L.SkipAfterSeconds then
				skipSent = true
				skipHint.Visible = false
				remote:FireServer("Skip")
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
		pullDistance = data.pull
		tappedMarker = nil
		startHold(root, hum)
		showAimUI(true)
		setCamera("Aim")
	elseif action == "Shot" then
		if data.userId ~= player.UserId then
			return
		end
		shot = data
		skipSent = false
		phase = "Flying"
		tappedMarker = data.marker
		markerFrame.Position = UDim2.fromScale(0.5, 1 - data.marker)
		local zone = if data.perfect then L.Perfect else nil
		if not zone then
			for _, z in L.Zones do
				if z.Name == data.zone then
					zone = z
				end
			end
		end
		if zone then
			popWord(zone.Word, zone.Color, data.perfect)
		end
		fire.Visible = false
		leaveHint.Visible = false
		task.delay(0.45, function()
			if shot == data then
				meter.Visible = false
			end
		end)
		-- body lunges forward as the band snaps
		if hold then
			holdTarget = hold.grab
		end
		task.delay(L.SnapSeconds, function()
			if shot == data and phase == "Flying" then
				setCamera("Follow")
			end
		end)
	elseif action == "Landed" then
		if data.userId ~= player.UserId then
			return
		end
		phase = "Landed"
		skipHint.Visible = false
		holdLook = data.position
		setCamera("Hold")
		-- M4: bigger balls shake the screen a bit harder
		local ballDef = Config.WreckingBalls[data.ball] or Config.WreckingBalls[1]
		shake((if data.perfect then L.ShakePerfect else L.ShakeNormal) * math.sqrt(ballDef.Size))
		local band = Config.Bands[data.band]
		local title = if band then string.upper(band.Name) else string.upper(L.ShortName)
		showBanner(title, string.format("%d studs", math.floor(data.distance + 0.5)))
		local holdSeconds = if data.skipped then 0.3 else L.LandingHoldSeconds
		task.delay(holdSeconds, function()
			if phase == "Landed" then
				shot = nil
				setCamera(if hold then "Aim" else "Off")
			end
		end)
	elseif action == "Ready" then
		if phase == "Landed" or phase == "Flying" then
			shot = nil
			phase = "Idle"
		end
	end
end)

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
	local t = now()
	local _, root, hum = character()

	-- step on the launch pad -> ask to grab the band
	if root and hum then
		local inside = onPad(root)
		if phase == "Idle" then
			if inside and player:GetAttribute("UiBusy") then
				-- M3: wait (still holding) while a critter card or a panel is open
			elseif inside and ((player:GetAttribute("Carrying") :: string?) or "") ~= "" then
				-- carrying a critter: place it in your pen before firing again
				if not carryWarned then
					carryWarned = true
					popWord("Place your critter in your pen first!", Color3.fromRGB(255, 220, 60), false)
				end
			elseif inside then
				phase = "Requested"
				requestedAt = os.clock()
				remote:FireServer("Aim")
			elseif hold then
				stopHold()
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
		-- stepped off the pad before firing: let go of the band
		if not inside and (phase == "Aiming" or phase == "Requested") then
			letGo()
		end
	elseif phase ~= "Idle" or hold then
		phase = "Idle"
		shot = nil
		showAimUI(false)
		stopHold()
		setCamera("Off")
	end

	-- aiming: meter, pull-back, walking away
	if phase == "Aiming" or phase == "Tapped" then
		local elapsed = t - meterStart
		local pos = tappedMarker or LaunchMath.markerAt(L, elapsed)
		markerFrame.Position = UDim2.fromScale(0.5, 1 - pos)
		local zone = LaunchMath.zoneAt(L, pos)
		local maxRange = LaunchMath.maxRange(Config.Crank, (player:GetAttribute("CrankPower") :: number?) or Config.Crank.StartPower)
		bonus.Text = "+" .. tostring(math.floor(maxRange * zone.Power + 0.5))
		-- pull the band back over PullSeconds (ease out)
		if hold then
			local k = math.clamp(elapsed / L.PullSeconds, 0, 1)
			k = 1 - (1 - k) * (1 - k)
			holdTarget = hold.grab - Vector3.new(0, 0, pullDistance * k)
		end
		-- the button breathes gently so it's obvious what to press
		if phase == "Aiming" then
			fireScale.Scale = 1 + math.sin(os.clock() * 6) * 0.03
		end
		-- walking on the pad while aiming is fine: let go of the hold while the
		-- joystick is pushed, and hold again (where you stopped) when it's let go.
		-- Only stepping off the pad ends the throw (checked above).
		if phase == "Aiming" and hum and root and hold then
			local h = hold
			if hum.MoveDirection.Magnitude > 0.1 then
				setHoldEnabled(h, hum, false)
				local k = math.clamp(elapsed / L.PullSeconds, 0, 1)
				k = 1 - (1 - k) * (1 - k)
				h.grab = root.Position + Vector3.new(0, 0, pullDistance * k)
				holdTarget = root.Position
			else
				setHoldEnabled(h, hum, true)
			end
		end
	elseif phase == "Flying" and shot then
		skipHint.Visible = shot.canSkip and not skipSent and t - shot.flyAt >= L.SkipAfterSeconds
	end

	if hold then
		hold.pos.Position = holdTarget
	end
	updateCamera(dt, t)
end)

player.CharacterAdded:Connect(function()
	hold = nil -- the old constraints went away with the old character
	phase = "Idle"
	shot = nil
	showAimUI(false)
	skipHint.Visible = false
	cameraMode = "Off"
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end)

-- After the critter card: CritterUi flashes white and takes you to your pen.
-- Let go of the band first so nothing pulls you back to the pad.
player:GetAttributeChangedSignal("GoHome"):Connect(function()
	if phase == "Aiming" or phase == "Requested" then
		remote:FireServer("Cancel")
	end
	phase = "Idle"
	shot = nil
	showAimUI(false)
	skipHint.Visible = false
	stopHold()
	cameraMode = "Off"
end)

-- The critter reveal gives the camera back: if you're still on the pad, take it again
player:GetAttributeChangedSignal("CameraBusy"):Connect(function()
	if not player:GetAttribute("CameraBusy") and cameraMode ~= "Off" then
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	end
end)
