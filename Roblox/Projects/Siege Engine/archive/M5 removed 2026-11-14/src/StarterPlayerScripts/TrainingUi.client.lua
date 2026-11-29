--!strict
-- TrainingUi (M4): everything you see while training at your crank station.
--   * a big red STOP button at the bottom middle, with the level bar under it ("Level 2  2/5")
--   * "+1 XP" for every rep, and "LEVEL UP!  Crank Power +5" at the top
--   * the round "2x" bubbles: tap one in time for double XP (and a "2x! 7s" timer by the bar)
--   * the wheel turning and the character's arms cranking, for every player who
--     is training (faster as their Crank Power rises)
--   * tells the server you're still here when you touch the screen (for the AFK stop)
-- The server counts every rep and decides every boost; this only shows it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent

local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local plotsFolder = map:WaitForChild("Plots")
local T = Config.Training
local UI = Config.UI
local label, button = UiKit.label, UiKit.button

local function now(): number
	return Workspace:GetServerTimeNow()
end

local gui = Instance.new("ScreenGui")
gui.Name = "TrainingGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 4
gui.Parent = me:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- STOP button and level bar (bottom middle)
----------------------------------------------------------------------
local bottom = Instance.new("Frame")
bottom.Name = "TrainingBar"
bottom.AnchorPoint = Vector2.new(0.5, 1)
bottom.Position = UDim2.new(0.5, 0, 1, -14)
bottom.Size = UDim2.new(0.34, 0, 0, 132)
bottom.BackgroundTransparency = 1
bottom.Visible = false
bottom.Parent = gui
local bottomLimit = Instance.new("UISizeConstraint")
bottomLimit.MaxSize = Vector2.new(320, 132)
bottomLimit.MinSize = Vector2.new(230, 132)
bottomLimit.Parent = bottom

local stopButton = button(bottom, "STOP", UI.Red, UDim2.new(0.66, 0, 0, 72), UDim2.new(0.17, 0, 0, 0), 18)
local stopGrad = Instance.new("UIGradient")
stopGrad.Color = ColorSequence.new(Color3.fromRGB(255, 110, 100), Color3.fromRGB(220, 45, 45))
stopGrad.Rotation = 90
stopGrad.Parent = stopButton

local bar = Instance.new("Frame")
bar.Name = "LevelBar"
bar.Position = UDim2.new(0, 0, 0, 84)
bar.Size = UDim2.new(1, 0, 0, 40)
bar.BackgroundColor3 = Color3.fromRGB(70, 60, 95)
bar.Parent = bottom
UiKit.corner(bar, 14)
UiKit.stroke(bar, 3.5)
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.new(1, 1, 1)
fill.BorderSizePixel = 0
fill.Parent = bar
UiKit.corner(fill, 14)
local fillGrad = Instance.new("UIGradient")
fillGrad.Color = ColorSequence.new(Color3.fromRGB(140, 235, 80), Color3.fromRGB(70, 200, 60))
fillGrad.Rotation = 90
fillGrad.Parent = fill
local barText = label(bar, "Level 1  0/5", Color3.new(1, 1, 1), UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), 2.5)
barText.ZIndex = 3

local boostTag = label(bottom, "", Color3.fromRGB(255, 200, 40), UDim2.fromOffset(110, 36), UDim2.new(1, 8, 0, 86), 3)
boostTag.TextXAlignment = Enum.TextXAlignment.Left

local function refreshBar()
	local level = (me:GetAttribute("CrankLevel") :: number?) or 1
	local xp = (me:GetAttribute("CrankXp") :: number?) or 0
	local need = (me:GetAttribute("CrankXpNeeded") :: number?) or GameMath.xpToNext(Config, level)
	barText.Text = "Level " .. level .. "  " .. math.floor(xp) .. "/" .. need
	local k = math.clamp(xp / math.max(1, need), 0, 1)
	TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.max(k, 0.04), 1) }):Play()
	fill.Visible = k > 0
end
for _, attr in { "CrankLevel", "CrankXp", "CrankXpNeeded" } do
	me:GetAttributeChangedSignal(attr):Connect(refreshBar)
end
refreshBar()

local canPress = UiKit.cooldown()
stopButton.Activated:Connect(function()
	if canPress() then
		gameRemote:FireServer("StopTraining")
	end
end)

-- "+1 XP" rising from the bar
local function xpPop(gain: number, boost: number)
	local t = label(bottom, "+" .. gain .. " XP", if boost > 1 then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(150, 245, 110), UDim2.fromOffset(110, 30), UDim2.new(0.5, -55 + math.random(-50, 50), 0, 70), 2.5)
	t.ZIndex = 5
	local s = t:FindFirstChildOfClass("UIStroke") :: UIStroke
	TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = t.Position - UDim2.fromOffset(0, 70), TextTransparency = 1 }):Play()
	TweenService:Create(s, TweenInfo.new(0.8), { Transparency = 1 }):Play()
	task.delay(0.85, function()
		t:Destroy()
	end)
end

----------------------------------------------------------------------
-- LEVEL UP! (top middle)
----------------------------------------------------------------------
local levelUp = Instance.new("Frame")
levelUp.Name = "LevelUp"
levelUp.AnchorPoint = Vector2.new(0.5, 0)
levelUp.Position = UDim2.fromScale(0.5, 0.17)
levelUp.Size = UDim2.new(0.7, 0, 0, 110)
levelUp.BackgroundTransparency = 1
levelUp.Visible = false
levelUp.Parent = gui
local luTitle = label(levelUp, "LEVEL UP!", Color3.fromRGB(255, 225, 50), UDim2.new(1, 0, 0, 66), nil, 4.5)
local luSub = label(levelUp, "Crank Power +5", Color3.new(1, 1, 1), UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 68), 3)
local luToken = 0
local function showLevelUp(gained: number)
	luToken += 1
	local token = luToken
	luSub.Text = "Crank Power +" .. gained
	luTitle.Rotation = math.random(-4, 4)
	levelUp.Visible = true
	UiKit.popIn(levelUp, 0.4)
	task.delay(T.LevelUpSeconds, function()
		if luToken == token then
			levelUp.Visible = false
		end
	end)
end

----------------------------------------------------------------------
-- 2x boost bubbles
----------------------------------------------------------------------
local activeBubble: TextButton? = nil

local function sparkleBurst(center: UDim2, color: Color3)
	for i = 1, 12 do
		local s = Instance.new("Frame")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = center
		s.Size = UDim2.fromOffset(16, 16)
		s.Rotation = 45
		s.BackgroundColor3 = if i % 2 == 0 then color else Color3.new(1, 1, 1)
		s.ZIndex = 40
		s.Parent = gui
		UiKit.corner(s, 3)
		UiKit.stroke(s, 2)
		local a = (i / 12) * math.pi * 2
		local dist = 90 + math.random() * 40
		TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = center + UDim2.fromOffset(math.cos(a) * dist, math.sin(a) * dist),
			Size = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.6, function()
			s:Destroy()
		end)
	end
end

local function removeBubble(fade: boolean)
	local b = activeBubble
	activeBubble = nil
	if not b then
		return
	end
	if fade then
		local s = b:FindFirstChildOfClass("UIScale")
		if s then
			TweenService:Create(s, TweenInfo.new(0.25), { Scale = 0.2 }):Play()
		end
		TweenService:Create(b, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		task.delay(0.26, function()
			b:Destroy()
		end)
	else
		b:Destroy()
	end
end

local function showBubble(id: number, expires: number)
	removeBubble(false)
	local size = T.BubbleSize
	local pos = UDim2.fromScale(0.18 + math.random() * 0.64, 0.2 + math.random() * 0.42)
	local b = Instance.new("TextButton")
	b.Name = "Bubble"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = pos
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 35
	b.Parent = gui
	UiKit.corner(b, size)
	UiKit.stroke(b, 5).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(255, 230, 80), Color3.fromRGB(255, 140, 30))
	g.Rotation = 90
	g.Parent = b
	local text = label(b, "2x", Color3.new(1, 1, 1), UDim2.fromScale(0.74, 0.5), UDim2.fromScale(0.13, 0.2), 4)
	text.ZIndex = 36
	local hint = label(b, "XP", Color3.fromRGB(255, 255, 220), UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.25, 0.68), 2.5)
	hint.ZIndex = 36
	-- the time left: a ring around it that shrinks
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(1.35, 1.35)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 34
	ring.Parent = b
	UiKit.corner(ring, size * 2)
	local ringStroke = UiKit.stroke(ring, 5, Color3.fromRGB(255, 255, 255))
	ringStroke.Transparency = 0.15
	local left = math.max(0.2, expires - now())
	TweenService:Create(ring, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	UiKit.popIn(b, 0.3)
	activeBubble = b

	local tapped = false
	b.Activated:Connect(function()
		if tapped then
			return
		end
		tapped = true
		gameRemote:FireServer("TapBubble", id)
		sparkleBurst(b.Position, Color3.fromRGB(255, 200, 40))
		if activeBubble == b then
			removeBubble(false)
		end
	end)
	-- gentle bob, then fade when time is up
	task.spawn(function()
		local start = os.clock()
		while b.Parent and activeBubble == b do
			b.Rotation = math.sin((os.clock() - start) * 5) * 6
			if now() >= expires then
				removeBubble(true)
				break
			end
			task.wait()
		end
	end)
end

-- boost timer by the bar
RunService.Heartbeat:Connect(function()
	local boost = (me:GetAttribute("Boost") :: number?) or 1
	local ends = (me:GetAttribute("BoostEnds") :: number?) or 0
	local left = ends - now()
	if boost > 1 and left > 0 then
		boostTag.Text = boost .. "x! " .. math.ceil(left) .. "s"
		boostTag.Visible = true
	else
		boostTag.Visible = false
	end
end)

----------------------------------------------------------------------
-- Show / hide with the Training attribute; face the wheel when training starts
----------------------------------------------------------------------
local function myStation(): Model?
	local plotId = me:GetAttribute("PlotId")
	local plot = plotId and plotsFolder:FindFirstChild("Plot" .. tostring(plotId))
	local station = plot and plot:FindFirstChild("CrankStation")
	if station and station:IsA("Model") then
		return station
	end
	return nil
end

local autoRotateOff = false
local function faceWheel()
	local station = myStation()
	local spot = station and station:FindFirstChild("StandSpot")
	local wheel = station and station:FindFirstChild("Axle")
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (spot and wheel and spot:IsA("BasePart") and wheel:IsA("BasePart") and root and root:IsA("BasePart") and hum) then
		return
	end
	local standAt = Vector3.new(spot.Position.X, root.Position.Y, spot.Position.Z)
	local lookAt = Vector3.new(wheel.Position.X, root.Position.Y, wheel.Position.Z)
	char:PivotTo(CFrame.lookAt(standAt, lookAt))
	hum.AutoRotate = false
	autoRotateOff = true
end

local function restoreAutoRotate()
	if not autoRotateOff then
		return
	end
	autoRotateOff = false
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.AutoRotate = true
	end
end

local function onTraining()
	local on = me:GetAttribute("Training") == true
	bottom.Visible = on
	if on then
		refreshBar()
		UiKit.popIn(bottom, 0.7)
		faceWheel()
	else
		removeBubble(true)
		restoreAutoRotate()
	end
end
me:GetAttributeChangedSignal("Training"):Connect(onTraining)
onTraining()

-- pushing the joystick gives the turning back straight away (so walking off feels normal)
RunService.RenderStepped:Connect(function()
	if autoRotateOff then
		local char = me.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude > 0.1 then
			restoreAutoRotate()
		end
	end
end)

----------------------------------------------------------------------
-- The cranking animation (every training player, drawn on this screen only)
----------------------------------------------------------------------
local SPIN_PARTS = { "Wheel", "Spoke1", "Spoke2", "Handle", "Grip" }
type Spin = { station: Model, axle: BasePart, parts: { [BasePart]: CFrame }, angle: number }
local spins: { [Player]: Spin } = {}

local ARM_JOINTS = {
	{ part = "RightUpperArm", joint = "RightShoulder", axis = "X", sign = 1 },
	{ part = "LeftUpperArm", joint = "LeftShoulder", axis = "X", sign = 1 },
	{ part = "Torso", joint = "Right Shoulder", axis = "Z", sign = 1 },
	{ part = "Torso", joint = "Left Shoulder", axis = "Z", sign = -1 },
}
type Arms = { char: Model, base: { [Motor6D]: CFrame } }
local arms: { [Player]: Arms } = {}

local function stationOf(p: Player): Model?
	local plotId = p:GetAttribute("PlotId")
	local plot = plotId and plotsFolder:FindFirstChild("Plot" .. tostring(plotId))
	local station = plot and plot:FindFirstChild("CrankStation")
	if station and station:IsA("Model") then
		return station
	end
	return nil
end

local function stopSpin(p: Player)
	local s = spins[p]
	if not s then
		return
	end
	spins[p] = nil
	if s.station.Parent then
		local axleCf = s.axle.CFrame
		for part, rel in s.parts do
			part.CFrame = axleCf * rel
		end
	end
end

local function stopArms(p: Player)
	local a = arms[p]
	if not a then
		return
	end
	arms[p] = nil
	for motor, c0 in a.base do
		if motor.Parent then
			motor.C0 = c0
		end
	end
end

local function spinFor(p: Player): Spin?
	local station = stationOf(p)
	if not station then
		return nil
	end
	local s = spins[p]
	if s and s.station == station then
		return s
	end
	if s then
		stopSpin(p)
	end
	local axle = station:FindFirstChild("Axle")
	if not (axle and axle:IsA("BasePart")) then
		return nil
	end
	local parts: { [BasePart]: CFrame } = {}
	for _, name in SPIN_PARTS do
		local part = station:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			parts[part] = axle.CFrame:ToObjectSpace(part.CFrame)
		end
	end
	local ns: Spin = { station = station, axle = axle, parts = parts, angle = 0 }
	spins[p] = ns
	return ns
end

local function armsFor(p: Player): Arms?
	local char = p.Character
	if not char then
		return nil
	end
	local a = arms[p]
	if a and a.char == char then
		return a
	end
	if a then
		stopArms(p)
	end
	local base: { [Motor6D]: CFrame } = {}
	for _, j in ARM_JOINTS do
		local part = char:FindFirstChild(j.part)
		local motor = part and part:FindFirstChild(j.joint)
		if motor and motor:IsA("Motor6D") then
			base[motor] = motor.C0
		end
	end
	local na: Arms = { char = char, base = base }
	arms[p] = na
	return na
end

RunService.RenderStepped:Connect(function(dt)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Training") == true then
			local power = (p:GetAttribute("CrankPower") :: number?) or Config.Crank.StartPower
			local s = spinFor(p)
			if s then
				s.angle += dt * math.pi * 2 / GameMath.repSeconds(Config, power)
				local axleCf = s.axle.CFrame * CFrame.Angles(-s.angle, 0, 0)
				for part, rel in s.parts do
					part.CFrame = axleCf * rel
				end
				local a = armsFor(p)
				if a then
					local swing = math.rad(75 + math.sin(s.angle) * 28)
					for motor, c0 in a.base do
						local axis = "X"
						local sign = 1
						for _, j in ARM_JOINTS do
							if j.joint == motor.Name then
								axis, sign = j.axis, j.sign
							end
						end
						motor.C0 = c0 * (if axis == "X" then CFrame.Angles(swing, 0, 0) else CFrame.Angles(0, 0, swing * sign))
					end
				end
			end
		else
			if spins[p] then
				stopSpin(p)
			end
			if arms[p] then
				stopArms(p)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	spins[p] = nil
	arms[p] = nil
end)

----------------------------------------------------------------------
-- Server messages
----------------------------------------------------------------------
gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Rep" then
		xpPop(data.gain, data.boost)
	elseif action == "LevelUp" then
		showLevelUp(data.gained)
	elseif action == "Bubble" then
		showBubble(data.id, data.expires)
	elseif action == "Boosted" then
		sparkleBurst(UDim2.new(0.5, 0, 1, -60), Color3.fromRGB(255, 200, 40))
	elseif action == "TrainingStopped" then
		removeBubble(true)
	end
end)

----------------------------------------------------------------------
-- Still here? (training stops after Config.Training.AfkMinutes with no input)
----------------------------------------------------------------------
local lastPing = 0
UserInputService.InputBegan:Connect(function()
	if os.clock() - lastPing > 20 then
		lastPing = os.clock()
		gameRemote:FireServer("Active")
	end
end)
