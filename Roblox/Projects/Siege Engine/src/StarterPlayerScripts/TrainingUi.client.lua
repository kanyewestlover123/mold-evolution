--!strict
-- S6 Seed Toss Trainer: server XP, boost bubbles, held camera and local toss effects.
-- Every rep restarts one reusable motion cycle. Server owns all training results.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Popup = require(ReplicatedStorage:WaitForChild("PopupPresentation"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local Animation = require(ReplicatedStorage:WaitForChild("ThrowAnimation"))
local Hype = require(ReplicatedStorage:WaitForChild("Hype")) -- S22
local Format = require(ReplicatedStorage:WaitForChild("Format")) -- S22
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent

local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local plotsFolder = map:WaitForChild("Plots")
local TrainingView = require(ReplicatedStorage:WaitForChild("TrainingView"))
local InteractionPose = require(ReplicatedStorage:WaitForChild("InteractionPose"))
local A = Config.InteractionArt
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

-- S23: a real level bar under STOP, like TFFA's (Selim asked for it): dark track
-- with an ink outline, a blue fill, "Level 4" on the left and "12/30" on the right.
local TB = Config.TrainingBar
local bar = Instance.new("Frame")
bar.Name = "LevelBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 72 + TB.Gap)
bar.Size = UDim2.fromOffset(TB.MinWidth, TB.Height)
bar.BackgroundColor3 = TB.Track
bar.BorderSizePixel = 0
bar.ClipsDescendants = false
bar.Parent = bottom
UiKit.corner(bar, 12)
UiKit.stroke(bar, 3.5, UI.Ink)
local fillHolder = Instance.new("Frame") -- keeps the fill inside the rounded track
fillHolder.Name = "FillArea"
fillHolder.BackgroundTransparency = 1
fillHolder.Position = UDim2.fromOffset(4, 4)
fillHolder.Size = UDim2.new(1, -8, 1, -8)
fillHolder.Parent = bar
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.new(1, 1, 1)
fill.BorderSizePixel = 0
fill.ZIndex = 2
fill.Parent = fillHolder
UiKit.corner(fill, 9)
local fillShade = Instance.new("UIGradient") -- lighter blue on top, like TFFA's bar
fillShade.Rotation = 90
fillShade.Color = ColorSequence.new(TB.FillTop, TB.Fill)
fillShade.Parent = fill
local levelText = label(bar, "Level 1", Color3.new(1, 1, 1), UDim2.new(0.6, -14, 1, -10), UDim2.fromOffset(14, 5), TB.TextOutline)
levelText.Name = "LevelText"
levelText.TextXAlignment = Enum.TextXAlignment.Left
levelText.ZIndex = 4
local countText = label(bar, "0/5", Color3.new(1, 1, 1), UDim2.new(0.4, -14, 1, -10), UDim2.new(0.6, 0, 0, 5), TB.TextOutline)
countText.Name = "CountText"
countText.TextXAlignment = Enum.TextXAlignment.Right
countText.ZIndex = 4
local barText = bar -- the +XP pulse scales the whole bar

-- the bar is wider than STOP: a share of the screen, kept on screen on phones
local function sizeBar()
	local w = gui.AbsoluteSize.X
	local width = math.clamp(w * TB.WidthScale, math.min(TB.MinWidth, w - 32), TB.MaxWidth)
	bar.Size = UDim2.fromOffset(width, TB.Height)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeBar)
sizeBar()

local boostTag = label(bottom, "", Color3.fromRGB(255, 200, 40), UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, -TB.BoostAbove), 3)
boostTag.TextXAlignment = Enum.TextXAlignment.Center

local shownLevel = -1
local function refreshBar()
	local level = (me:GetAttribute("CrankLevel") :: number?) or 1
	local xp = (me:GetAttribute("CrankXp") :: number?) or 0
	local need = (me:GetAttribute("CrankXpNeeded") :: number?) or GameMath.xpToNext(Config, level)
	levelText.Text = "Level " .. level
	countText.Text = Format.short(math.floor(xp)) .. "/" .. Format.short(need)
	local k = math.clamp(xp / math.max(1, need), 0, 1)
	if level ~= shownLevel then
		fill.Size = UDim2.fromScale(k, 1) -- a new level starts from its own progress
	else
		TweenService:Create(fill, TweenInfo.new(TB.FillSeconds, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(k, 1) }):Play()
	end
	shownLevel = level
	fill.Visible = k > 0
end
for _, attr in { "CrankLevel", "CrankXp", "CrankXpNeeded" } do
	me:GetAttributeChangedSignal(attr):Connect(refreshBar)
end
refreshBar()

local exitTraining: () -> ()
local canPress = UiKit.cooldown()
stopButton.Activated:Connect(function()
	if canPress() then
		exitTraining()
	end
end)

-- "+1 XP" rising from the bar
local lastXp: TextLabel? = nil
local function xpPop(gain: number, boost: number)
 local pulse=barText:FindFirstChild("RewardPulse")
 if not pulse then pulse=Instance.new("UIScale");pulse.Name="RewardPulse";pulse.Parent=barText end
 pulse.Scale=Config.VisualFinish.RewardPulse
 TweenService:Create(pulse,TweenInfo.new(Config.VisualFinish.RewardPulseSeconds,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
 if lastXp then lastXp:Destroy() end
	local t = label(bottom, "+" .. gain .. " XP", if boost > 1 then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(150, 245, 110), UDim2.fromOffset(110, 30), UDim2.new(0.5, -55 + math.random(-50, 50), 0, 70), 2.5)
	lastXp = t
	t.ZIndex = 5
	local s = t:FindFirstChildOfClass("UIStroke") :: UIStroke
	TweenService:Create(t, TweenInfo.new(Config.TrainerArt.XpSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = t.Position - UDim2.fromOffset(0, Config.TrainerArt.XpRise), TextTransparency = 1 }):Play()
	TweenService:Create(s, TweenInfo.new(Config.TrainerArt.XpSeconds), { Transparency = 1 }):Play()
	task.delay(Config.TrainerArt.XpSeconds + 0.02, function()
		t:Destroy()
	end)
end

----------------------------------------------------------------------
-- LEVEL UP! (top middle)
----------------------------------------------------------------------
local TA = Config.TrainerArt
-- S22: the Throw Power number counts up over the bar on every level-up
local powerLabel = label(bottom, "", UI.Green, UDim2.new(1, 40, 0, 40), UDim2.new(0, -20, 0, -Config.TrainingBar.PowerAbove), 3)
powerLabel.Name = "PowerCount"
powerLabel.TextXAlignment = Enum.TextXAlignment.Center
powerLabel.Visible = false
local powerToken = 0
local function showLevelUp(gained: number, power: number?, level: number?, milestone: boolean?)
 if milestone then
  -- S22: every MilestoneEvery levels: a bigger gold banner
  Popup.Push({title="LEVEL "..tostring(level or "").."!",sub="MILESTONE!  Throw Power +"..gained,color=UI.Gold,
   priority=Config.PopupArt.RewardPriority,training=true})
 else
  Popup.Push({title="LEVEL UP!",sub="Throw Power +"..gained,color=UI.Green,
   priority=Config.PopupArt.RewardPriority,training=true})
 end
 if power then
  powerToken += 1
  local token = powerToken
  powerLabel.Visible = true
  powerLabel.TextTransparency = 0
  local stroke = powerLabel:FindFirstChildOfClass("UIStroke")
  if stroke then stroke.Transparency = 0 end
  powerLabel.TextColor3 = if milestone then UI.Gold else UI.Green
  Hype.countUp(powerLabel, power - gained, power, TA.PowerCountSeconds or 0.6, function(n: number): string
   return "THROW POWER " .. Format.short(math.floor(n + 0.5))
  end)
  Juice.punch(powerLabel, 1.35, 0.25)
  task.delay((TA.PowerCountSeconds or 0.6) + (TA.PowerHoldSeconds or 0.9), function()
   if token ~= powerToken then return end
   TweenService:Create(powerLabel, TweenInfo.new(0.3), {TextTransparency = 1}):Play()
   if stroke then TweenService:Create(stroke, TweenInfo.new(0.3), {Transparency = 1}):Play() end
  end)
 end
end

----------------------------------------------------------------------
-- 2x boost bubbles
----------------------------------------------------------------------
local activeBubble: TextButton? = nil
local combo = 0 -- S22: 2x bubbles tapped in a row while 2x is still running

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
	local bubbleCorner = Instance.new("UICorner")
	bubbleCorner.CornerRadius = UDim.new(0.5, 0)
	bubbleCorner.Parent = b
	UiKit.stroke(b, 5).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    b.BackgroundColor3 = UI.Gold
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
		-- S22: a pop burst, and a combo count when you keep the 2x going
		local ends = (me:GetAttribute("BoostEnds") :: number?) or 0
		combo = if ends > now() then combo + 1 else 1
		local center = Vector2.new(b.AbsolutePosition.X + b.AbsoluteSize.X / 2, b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2)
		Hype.burst(center, { UI.Gold, Color3.new(1, 1, 1), UI.Green }, 14 + math.min(combo, 6) * 2, 1 + math.min(combo, 6) * 0.1)
		if combo >= 2 then
			Juice.floatText("COMBO x" .. combo, UI.Gold, center, 46 + math.min(combo, 8) * 4, 70)
		end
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
		boostTag.Text = "2x XP  " .. math.ceil(left) .. "s"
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

-- The training view owns presentation only; the server still owns Training and XP.
local view: any = nil
local exiting = false
-- S23: sits above the 2x XP timer (it used to cover it); bottom frame top is 14 + 132 px up
local exitHint = label(gui, "Jump to exit", Config.Colors.TextWhite, UDim2.fromOffset(230, 26), UDim2.new(0.5, -115, 1, -(14 + 132 + Config.TrainingBar.ExitHintAbove)), 2.5)
exitHint.Visible = false

-- S22: hide the trainer's own floating "name +XP / rep" label while you train at it,
-- so it never sits behind the STOP button and level bar
local hiddenLabels: { BillboardGui } = {}
local function showStationLabels(station: Instance?, on: boolean)
 if not on and station then
  for _, d in station:GetDescendants() do
   if d:IsA("BillboardGui") and d.Enabled then d.Enabled = false; table.insert(hiddenLabels, d) end
  end
 elseif on then
  for _, g in hiddenLabels do if g.Parent then g.Enabled = true end end
  table.clear(hiddenLabels)
 end
end
local function releaseView()
 if view then TrainingView.stop(view, me:GetAttribute("CameraBusy") ~= true); view = nil end
 showStationLabels(nil, true)
end
exitTraining = function()
 if me:GetAttribute("Training") ~= true or exiting then return end
 exiting = true
 releaseView()
 gameRemote:FireServer("StopTraining")
end
UserInputService.JumpRequest:Connect(function() exitTraining() end)

local function onTraining()
 local on = me:GetAttribute("Training") == true
 bottom.Visible = on
 exitHint.Visible = on
 if on then
  refreshBar()
  UiKit.popIn(bottom, 0.7)
 else
  exiting = false
  removeBubble(true)
  releaseView()
 end
end
me:GetAttributeChangedSignal("Training"):Connect(onTraining)
me.CharacterRemoving:Connect(function()
 exitTraining()
 releaseView()
end)
onTraining()

-- Retrying here also handles late replication and station upgrades during training.
RunService.PreSimulation:Connect(function()
 if me:GetAttribute("Training") ~= true or exiting then return end
 local station = myStation()
 local char = me.Character
 local hum = char and char:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health <= 0 then exitTraining(); return end
 if view and (view.station ~= station or view.character ~= char) then releaseView() end
 if not view and station and char then
  view = TrainingView.start(char, station, Workspace.CurrentCamera, A)
  showStationLabels(station, false)
 end
 if view then TrainingView.step(view) end
end)
RunService:BindToRenderStep("TrainingCamera", Enum.RenderPriority.Camera.Value + 1, function()
 if view and me:GetAttribute("CameraBusy") ~= true then TrainingView.camera(view) end
end)

----------------------------------------------------------------------
-- Rapid seed tosses. Owner cycles are restarted by authoritative Rep messages.
----------------------------------------------------------------------
local TrainerMotion = require(ReplicatedStorage:WaitForChild("TrainerMotion"))
local motions: {[Player]: any} = {}
local function stopMotion(p: Player)
 local state=motions[p]
 if state then
  TrainerMotion.stop(state.motion)
  if state.character then InteractionPose.stop(state.character) end
  motions[p]=nil
 end
end
RunService.PreSimulation:Connect(function(dt)
 for _,p in Players:GetPlayers() do
  local plotId=p:GetAttribute("PlotId")
  local plot=plotId and plotsFolder:FindFirstChild("Plot"..tostring(plotId))
  local station=plot and plot:FindFirstChild("CrankStation")
  local char=p.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local camera=Workspace.CurrentCamera
  local visible=root and root:IsA("BasePart") and camera and (root.Position-camera.CFrame.Position).Magnitude<Config.TrainerArt.CullDistance
  if p:GetAttribute("Training")~=true or not visible or not station or not char then stopMotion(p);continue end
  local state=motions[p]
  if state and (state.motion.station~=station or state.character~=char) then stopMotion(p);state=nil end
  if not state then
   local motion=TrainerMotion.start(station,Config.TrainerArt)
   if not motion then continue end
   state={motion=motion,character=char,elapsed=0}
   motions[p]=state
  end
  if Animation.IsEmoting(char) then
   if not state.emotePaused then TrainerMotion.stop(state.motion); state.emotePaused=true end
   continue
  elseif state.emotePaused then
   state.emotePaused=false
   state.elapsed=0
  end
  local period=GameMath.repSeconds(Config,(p:GetAttribute("CrankPower") :: number?) or Config.Crank.StartPower)
  state.elapsed+=dt
  -- Owners wait at recovery for the next Rep. Other players use a cosmetic loop.
  local phase=if p==me then math.min(state.elapsed/period,1) else (state.elapsed/period)%1
  local right,left=TrainerMotion.hands(root.CFrame,phase,Config.TrainerArt)
  local palmRight=InteractionPose.reach(char,"Right",right)
  local palmLeft=InteractionPose.reach(char,"Left",left)
  local center=if palmRight and palmLeft then (palmRight+palmLeft)/2 else nil
  TrainerMotion.step(state.motion,root.CFrame,phase,center)
 end
end)
Players.PlayerRemoving:Connect(stopMotion)

----------------------------------------------------------------------
-- Server messages
----------------------------------------------------------------------
gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Rep" then
		if motions[me] then motions[me].elapsed = 0 end
		xpPop(data.gain, if data.crit then 2 else data.boost)
		local mine = motions[me]
		if data.crit and mine then
			-- S22: crit rep (server-rolled): "x5 REP!", a gold burst and the dummy spins
			TrainerMotion.react(mine.motion, "Spin")
			local at = mine.motion.hit
			Hype.worldPop(at + Vector3.new(0, 3.5, 0), "x" .. tostring(data.critX or 5) .. " REP!", UI.Gold, TA.CritPopSize or 1.6)
			Juice.shock(at, UI.Gold, 1, 7)
			Juice.cubes(at, { UI.Gold, Color3.new(1, 1, 1) }, 14, 18, 0.35)
			Juice.sparkles(at, UI.Gold, 16, 5)
		end
		-- S13: every rep lands with a pop on the trainer
		local MJ = Config.MomentJuice
		local state = motions[me]
		local station = state and state.motion and state.motion.station
		if station and station:IsA("Model") then
			local at = station:GetPivot().Position + Vector3.new(0, 3, 0)
			local color = if data.boost then UI.Gold else Color3.new(1, 1, 1)
			Juice.shock(at, color, 1, MJ.TrainHitShock)
			Juice.cubes(at, { color, UI.Blue }, MJ.TrainHitCubes, 12, 0.3)
		end
	elseif action == "LevelUp" then
		showLevelUp(data.gained, data.power, data.level, data.milestone)
		if motions[me] then TrainerMotion.react(motions[me].motion, "Flat") end -- S22: knocked flat, pops back up
		-- S13: level up: ring, beam of light, glints and confetti
		local MJ = Config.MomentJuice
		local char = me.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local feet = root.Position - Vector3.new(0, 2.8, 0)
			Juice.ring(feet, UI.Green, 2, MJ.LevelUpRing)
			Juice.ring(feet, Color3.new(1, 1, 1), 1, MJ.LevelUpRing * 1.5, 0.8, 10)
			Juice.pillar(feet, UI.Green, MJ.LevelUpPillar, 3)
			Juice.sparkles(root.Position, UI.Green, 24, 8)
		end
		-- S22: the cheer is for milestone levels only (Config.Emotes.TrainingCheerMilestonesOnly)
		local cheer = data.milestone or not Config.Emotes.TrainingCheerMilestonesOnly
		if cheer and char and Config.Emotes.TrainingCheerSpeed > 0 and not Animation.IsThrowing(char) then
			InteractionPose.stop(char)
			Animation.Emote(char, "Cheer", Config.Emotes.TrainingCheerSpeed)
		end
		Juice.confetti({ UI.Green, UI.Gold, Color3.new(1, 1, 1) }, if data.milestone then MJ.LevelUpConfetti * 3 else MJ.LevelUpConfetti)
		if data.milestone and root and root:IsA("BasePart") then
			local feet = root.Position - Vector3.new(0, 2.8, 0)
			Juice.ring(feet, UI.Gold, 2, MJ.LevelUpRing * 2, 0.9, 6)
			Juice.pillar(feet, UI.Gold, MJ.LevelUpPillar * 1.6, 5)
		end
		Juice.flash(UI.Green, 0.22, 0.3)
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

----------------------------------------------------------------------
-- 2026-11-19 (Selim: AFK trainers must not get disconnected). Roblox kicks anyone
-- idle for 20 minutes and tells this phone (Player.Idled, about every 2 minutes).
-- While training, close to the kick (Config.Training.RejoinIdleMinutes) we ask the
-- server to move us to a fresh server, where we land back on the trainer.
-- (Roblox doesn't let game scripts reset the idle timer: VirtualUser was tested in
-- Studio and refused with "lacking capability LocalUser", so the move is the way.)
----------------------------------------------------------------------
if T.AntiIdle then
	me.Idled:Connect(function(idle: number)
		if me:GetAttribute("Training") ~= true then
			return
		end
		if GameMath.afkRejoinDue(Config, idle, true) then
			gameRemote:FireServer("AfkRejoin", idle)
		end
	end)
end
