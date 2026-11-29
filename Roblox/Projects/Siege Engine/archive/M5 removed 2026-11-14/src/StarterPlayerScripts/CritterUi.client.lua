--!strict
-- CritterUi: everything on screen about critters.
--   * the critter reveal, like Throw Food For Animals: it pops out where the
--     castle stood, the camera pulls back, its name types in with sparkles,
--     tap -> white flash -> you're at your pen carrying it
--   * carrying: "Place your critter", a yellow marker over your pen, and once
--     you're inside it "TAP TO PLACE!": tap a spot in the pen to put it there
--   * the Animals button (paw, right side) and the My Critters panel:
--     slot count, Equip Best, and Pick Up / Place / Sell on each critter
--   * the Sell stall opens My Critters
--   * "Welcome back" card with offline earnings, server-wide rare catch banner,
--     and short notices ("Pen full!")
-- The server decides everything; buttons only ask.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local CritterModels = require(ReplicatedStorage:WaitForChild("CritterModels"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent

local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local OUTLINE = Config.Colors.TextOutline
local UI = Config.UI
local R = Config.CritterRelease

local function now(): number
	return Workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- Small UI helpers
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "CritterGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
gui.Parent = me:WaitForChild("PlayerGui")

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or OUTLINE
	s.Parent = parent
	return s
end

local function label(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, outline: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Size = size
	t.Position = pos or UDim2.new()
	if outline ~= 0 then
		stroke(t, outline or 3)
	end
	t.Parent = parent
	return t
end

local function button(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, radius: number?): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = color
	b.Size = size
	b.Position = pos or UDim2.new()
	b.Text = ""
	b.Parent = parent
	corner(b, radius or 12)
	stroke(b, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local t = label(b, text, Color3.new(1, 1, 1), UDim2.new(1, -12, 1, -10), UDim2.fromOffset(6, 5))
	t.Name = "Label"
	return b
end

local function headerBar(parent: Instance, title: string, height: number): Frame
	local h = Instance.new("Frame")
	h.Name = "Header"
	h.Size = UDim2.new(1, 0, 0, height)
	h.BackgroundColor3 = Color3.new(1, 1, 1)
	h.BorderSizePixel = 0
	h.Parent = parent
	corner(h, 20)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(UI.HeaderA, UI.HeaderB)
	g.Parent = h
	-- square off the bottom corners of the header
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Position = UDim2.new(0, 0, 1, -18)
	fill.Size = UDim2.new(1, 0, 0, 18)
	fill.Parent = h
	local g2 = g:Clone()
	g2.Parent = fill
	local t = label(h, title, Color3.new(1, 1, 1), UDim2.new(0.6, 0, 0, height - 16), UDim2.fromOffset(18, 8), 3.5)
	t.Name = "Title"
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 2
	return h
end

local function closeButton(parent: Instance, height: number): TextButton
	local x = button(parent, "X", UI.Close, UDim2.fromOffset(height - 14, height - 14), UDim2.new(1, -(height - 6), 0, 7), 14)
	x.ZIndex = 3;
	(x:FindFirstChild("Label") :: TextLabel).ZIndex = 4
	return x
end

-- Things that should pause the slingshot (cards, the panel)
local busy: { [string]: boolean } = {}
local function setBusy(key: string, on: boolean)
	busy[key] = if on then true else nil
	me:SetAttribute("UiBusy", next(busy) ~= nil)
end

----------------------------------------------------------------------
-- Notices and banners
----------------------------------------------------------------------
local notice = label(gui, "", Color3.new(1, 1, 1), UDim2.fromScale(0.6, 0.06), UDim2.fromScale(0.2, 0.3))
notice.Visible = false
notice.ZIndex = 20
local noticeToken = 0
local function showNotice(text: string)
	noticeToken += 1
	local token = noticeToken
	notice.Text = text
	notice.Visible = true
	task.delay(2.5, function()
		if noticeToken == token then
			notice.Visible = false
		end
	end)
end

local announce = Instance.new("Frame")
announce.Name = "Announce"
announce.AnchorPoint = Vector2.new(0.5, 0)
announce.Position = UDim2.new(0.5, 0, 0, -90)
announce.Size = UDim2.new(0.7, 0, 0, 64)
announce.BackgroundColor3 = Color3.new(1, 1, 1)
announce.Parent = gui
announce.ZIndex = 20
corner(announce, 18)
stroke(announce, 4)
local announceGrad = Instance.new("UIGradient")
announceGrad.Parent = announce
local announceText = label(announce, "", Color3.new(1, 1, 1), UDim2.new(1, -24, 1, -14), UDim2.fromOffset(12, 7), 3)
announceText.ZIndex = 21
local announceQueue: { any } = {}
local announcing = false
local function runAnnounce()
	if announcing then
		return
	end
	announcing = true
	while #announceQueue > 0 do
		local a = table.remove(announceQueue, 1)
		local color = GameMath.rarityColor(Config, a.rarity)
		announceGrad.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.35))
		local mut = if a.mutation ~= "" then a.mutation .. " " else ""
		announceText.Text = a.player .. " caught a " .. string.upper(a.rarity) .. " " .. mut .. a.name .. "!"
		TweenService:Create(announce, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 70) }):Play()
		task.wait(4)
		TweenService:Create(announce, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -90) }):Play()
		task.wait(0.4)
	end
	announcing = false
end

----------------------------------------------------------------------
-- Modal card (critter card, welcome back)
----------------------------------------------------------------------
local cardQueue: { () -> () } = {}
local cardOpen = false

local function nextCard()
	if cardOpen then
		return
	end
	local show = table.remove(cardQueue, 1)
	if show then
		cardOpen = true
		setBusy("Card", true)
		show()
	else
		setBusy("Card", false)
	end
end

local function queueCard(show: () -> ())
	table.insert(cardQueue, show)
	nextCard()
end

-- A bright full-screen overlay with a card in the middle. Returns the card
-- frame and a function that closes it.
local function modal(title: string, headerColor: Color3?): (Frame, (() -> ()) -> ())
	local overlay = Instance.new("TextButton")
	overlay.Name = "Overlay"
	overlay.AutoButtonColor = false
	overlay.Text = ""
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(150, 210, 255)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 30
	overlay.Parent = gui

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.5, 0.78)
	card.BackgroundColor3 = UI.Panel
	card.ZIndex = 31
	card.Parent = overlay
	corner(card, 26)
	stroke(card, 5)
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(280, 320)
	limit.MaxSize = Vector2.new(440, 520)
	limit.Parent = card
	local h = headerBar(card, title, 58)
	for _, d in h:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 33
		end
	end
	h.ZIndex = 32
	if headerColor then
		local g = h:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = ColorSequence.new(headerColor, headerColor:Lerp(UI.HeaderB, 0.5))
		end
		local fill = h:FindFirstChildOfClass("Frame")
		local g2 = fill and fill:FindFirstChildOfClass("UIGradient")
		if g2 then
			g2.Color = ColorSequence.new(headerColor, headerColor:Lerp(UI.HeaderB, 0.5))
		end
	end
	local titleLabel = h:FindFirstChild("Title") :: TextLabel
	titleLabel.Size = UDim2.new(1, -36, 0, 42)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = card
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local opened = os.clock()
	local closed = false
	local function close(after: () -> ())
		if closed then
			return
		end
		closed = true
		local tw = TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 0.7 })
		tw:Play()
		task.delay(0.15, function()
			overlay:Destroy()
			after()
		end)
	end
	-- tap anywhere (after a short moment, so a fire tap doesn't close it by accident)
	overlay.Activated:Connect(function()
		if os.clock() - opened > 0.45 then
			overlay:SetAttribute("Tapped", true)
		end
	end)
	return card, close
end
----------------------------------------------------------------------
-- Your pen
----------------------------------------------------------------------
local function myPen(): Instance?
	local id = me:GetAttribute("PlotId")
	if typeof(id) ~= "number" then
		return nil
	end
	local plot = map:WaitForChild("Plots"):FindFirstChild("Plot" .. id)
	return plot and plot:FindFirstChild("Pen")
end

-- Is this spot inside your pen? (same slack as the server uses)
local function inMyPen(pos: Vector3): boolean
	local pen = myPen()
	local area = pen and pen:FindFirstChild("PenArea")
	if not (area and area:IsA("BasePart")) then
		return false
	end
	local rel = area.CFrame:PointToObjectSpace(pos)
	local half = area.Size / 2
	local slack = Config.Pen.PlaceSlack
	return math.abs(rel.X) <= half.X + slack and math.abs(rel.Z) <= half.Z + slack and math.abs(rel.Y) <= half.Y + 6
end

----------------------------------------------------------------------
-- White flash (between the critter card and arriving at your pen)
----------------------------------------------------------------------
local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 60
flash.Parent = gui

local function flashTo(transparency: number, seconds: number)
	TweenService:Create(flash, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { BackgroundTransparency = transparency }):Play()
	task.wait(seconds)
end

----------------------------------------------------------------------
-- Sparkles
----------------------------------------------------------------------
local revealFx = Instance.new("Folder")
revealFx.Name = "CritterReveal"
revealFx.Parent = Workspace

local function sparkle(at: Vector3, color: Color3, amount: number, size: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(at)
	p.Parent = revealFx
	local e = Instance.new("ParticleEmitter") -- the default texture is a sparkle
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(size * 6, size * 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.LightEmission = 0.3
	e.Rate = 0
	e.Parent = p
	e:Emit(amount)
	task.delay(1.5, function()
		p:Destroy()
	end)
end

----------------------------------------------------------------------
-- The critter reveal, copied from Throw Food For Animals:
--   the critter pops out where the castle stood, the camera sits low and
--   close and slowly pulls back, then the name types in at the bottom with a
--   sparkle burst ("FROG", "$2/s", "NEW!", "tap to continue").
--   Tap: white flash, and you're at your pen holding it.
----------------------------------------------------------------------
local function easeOutBack(u: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

local function goHome()
	-- the slingshot lets go first (LaunchClient listens for this)
	me:SetAttribute("GoHome", os.clock())
	local pen = myPen()
	local gate = pen and pen:FindFirstChild("GateSpot") :: BasePart?
	local area = pen and pen:FindFirstChild("PenArea") :: BasePart?
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (gate and area and char and root) then
		return
	end
	-- Remove the slingshot's hold right now, so it can't pull you back to the
	-- pad before LaunchClient hears about it (playtest 2 bug: you landed back
	-- on the pad still carrying the critter).
	for _, name in { "SlingHoldPos", "SlingHoldRot", "SlingHold" } do
		local c = root:FindFirstChild(name)
		if c then
			c:Destroy()
		end
	end
	if hum then
		hum.AutoRotate = true
	end
	local inward = Vector3.new(area.Position.X - gate.Position.X, 0, area.Position.Z - gate.Position.Z)
	inward = if inward.Magnitude > 0.01 then inward.Unit else Vector3.new(1, 0, 0)
	local pos = gate.Position - inward * 6 + Vector3.new(0, 3.2, 0)
	local target = CFrame.lookAt(pos, pos + inward)
	-- teleport, and again for a moment if anything pulled you away
	for _ = 1, 10 do
		if (root.Position - pos).Magnitude > 6 then
			root.AssemblyLinearVelocity = Vector3.zero
			char:PivotTo(target)
		end
		task.wait()
	end
end

local function giveCameraBack()
	local cam = Workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum then
		cam.CameraSubject = hum
	end
	if root then
		-- start behind the player, looking the way they face
		local back = root.CFrame * CFrame.new(0, 6, 14)
		cam.CFrame = CFrame.lookAt(back.Position, root.Position + Vector3.new(0, 2, 0))
	end
	me:SetAttribute("CameraBusy", false)
end

local function showReveal(data: any)
	local def = GameMath.critter(Config, data.species)
	if not def then
		cardOpen = false
		nextCard()
		return
	end
	local mutation = GameMath.mutation(Config, data.mutation)
	local rarityColor = GameMath.rarityColor(Config, def.Rarity)

	me:SetAttribute("CameraBusy", true)
	local cam = Workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable

	-- the critter, standing where the castle was, facing back toward you
	local m = CritterModels.build(def, mutation)
	local s = (m:GetAttribute("Scale") :: number?) or 1
	local feet = Vector3.new(data.from.X, GameMath.castleLift(Config, data.band or 1), data.from.Z)
	local face = CFrame.lookAt(feet, feet - Vector3.new(0, 0, 1))
	CritterModels.place(m, face)
	m.Parent = revealFx
	local center = feet + Vector3.new(0, 2 * s, 0)
	local paint: { BasePart } = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Paint") then
			table.insert(paint, p)
		end
	end
	sparkle(center, rarityColor, 18, 1.2 * s)

	local t0 = os.clock()
	local scaled = 0.25
	pcall(function()
		(m :: any):ScaleTo(scaled)
	end)
	local conn = RunService.RenderStepped:Connect(function()
		local age = os.clock() - t0
		-- pop in: grow from small with a little overshoot
		local want = if age < R.PopSeconds then 0.25 + 0.75 * easeOutBack(age / R.PopSeconds) else 1
		if math.abs(want - scaled) > 0.001 then
			scaled = want
			pcall(function()
				(m :: any):ScaleTo(math.max(0.05, scaled))
			end)
		end
		-- sits there breathing, a small happy bounce now and then
		local bounce = math.max(0, math.sin(age * 4.5)) ^ 3 * 0.5 * s
		CritterModels.place(m, face + Vector3.new(0, bounce, 0))
		-- camera low and close in front, slowly pulling back
		local u = math.clamp(age / R.CameraPullSeconds, 0, 1)
		u = 1 - (1 - u) * (1 - u)
		local dist = (R.CameraStart + (R.CameraEnd - R.CameraStart) * u) * s
		local eye = center + Vector3.new(dist * 0.28, dist * 0.22, -dist)
		cam.CFrame = CFrame.lookAt(eye, center + Vector3.new(0, -0.3 * s, 0))
		if mutation and mutation.Id == "Rainbow" then
			local c = Color3.fromHSV((os.clock() * 0.35) % 1, 0.65, 1)
			for _, p in paint do
				p.Color = c
			end
		end
	end)

	task.wait(R.TextDelay)

	-- the text over the scene (tap anywhere to continue)
	local overlay = Instance.new("TextButton")
	overlay.Name = "Reveal"
	overlay.AutoButtonColor = false
	overlay.Text = ""
	overlay.BackgroundTransparency = 1
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 40
	overlay.Parent = gui

	local top = label(overlay, string.upper(def.Rarity) .. "!", rarityColor, UDim2.fromScale(0.6, 0.09), UDim2.fromScale(0.2, 0.08), 4)
	top.ZIndex = 41
	if R.ShowOdds and data.oneIn and data.oneIn > 1 then
		local odds = label(overlay, "1 in " .. Format.short(data.oneIn), Color3.new(1, 1, 1), UDim2.fromScale(0.4, 0.06), UDim2.fromScale(0.3, 0.165), 3)
		odds.ZIndex = 41
	end
	if mutation then
		local mut = label(overlay, string.upper(mutation.Id), mutation.Color, UDim2.fromScale(0.4, 0.06), UDim2.fromScale(0.3, 0.6), 3)
		mut.ZIndex = 41
	end
	local nameLabel = label(overlay, "", Color3.new(1, 1, 1), UDim2.fromScale(0.6, 0.11), UDim2.fromScale(0.2, 0.66), 4.5)
	nameLabel.ZIndex = 41
	local incomeLabel = label(overlay, Format.money(data.income) .. "/s", Color3.fromRGB(110, 235, 80), UDim2.fromScale(0.3, 0.06), UDim2.fromScale(0.35, 0.775), 3)
	incomeLabel.ZIndex = 41
	incomeLabel.Visible = false
	local bottomText = if data.autoSold then "No room! Sold for " .. Format.money(data.sellPrice) else "tap to continue"
	local tapLabel = label(overlay, bottomText, if data.autoSold then Color3.fromRGB(255, 140, 110) else Color3.new(1, 1, 1), UDim2.fromScale(0.4, 0.04), UDim2.fromScale(0.3, 0.85), 2)
	tapLabel.ZIndex = 41
	tapLabel.Visible = false

	local full = string.upper(def.Name)
	sparkle(center, rarityColor, 34, 1.6 * s)
	task.spawn(function()
		for i = 1, #full do
			if not overlay.Parent then
				return
			end
			nameLabel.Text = string.sub(full, 1, i)
			task.wait(R.TypeSeconds)
		end
		incomeLabel.Visible = true
		tapLabel.Visible = true
		if data.isNew and overlay.Parent then
			local newTag = Instance.new("Frame")
			newTag.AnchorPoint = Vector2.new(0.5, 0.5)
			newTag.Position = UDim2.fromScale(0.72, 0.74)
			newTag.Size = UDim2.fromOffset(110, 46)
			newTag.BackgroundColor3 = Color3.fromRGB(255, 160, 40)
			newTag.ZIndex = 42
			newTag.Parent = overlay
			corner(newTag, 12)
			stroke(newTag, 3.5).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			local nt = label(newTag, "NEW!", Color3.new(1, 1, 1), UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), 3)
			nt.ZIndex = 43
			local sc = Instance.new("UIScale")
			sc.Scale = 1.6
			sc.Parent = newTag
			TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			task.spawn(function()
				while newTag.Parent do
					newTag.Rotation = -10 + math.sin(os.clock() * 5) * 5
					task.wait()
				end
			end)
		end
	end)

	-- wait for a tap (not too soon, so a fire tap doesn't skip it)
	local shownAt = os.clock()
	local tapped = false
	overlay.Activated:Connect(function()
		if os.clock() - shownAt >= R.TapAfter then
			tapped = true
		end
	end)
	while not tapped do
		task.wait()
	end

	-- white flash, then you're at your pen holding it
	flashTo(0, R.FlashSeconds)
	overlay:Destroy()
	conn:Disconnect()
	m:Destroy()
	if not data.autoSold then
		goHome()
	end
	giveCameraBack()
	cardOpen = false
	nextCard()
	flashTo(1, R.FlashSeconds * 2)
end

----------------------------------------------------------------------
-- Carrying: "Place your critter", a marker over your pen, "TAP TO PLACE!" inside it
----------------------------------------------------------------------
local quest = label(gui, "Place your critter", Color3.new(1, 1, 1), UDim2.fromScale(0.5, 0.055), UDim2.fromScale(0.25, 0.085), 3)
quest.Name = "Quest"
quest.Visible = false

-- After M4 (owner's request): no PLACE button. Once you're inside your own pen,
-- "TAP TO PLACE!" shows under the character (like "TAP TO THROW!") and you tap a
-- spot on the pen floor to put the critter there (tap anywhere else: where you stand).
local place = label(gui, Config.Pen.TapText, Color3.new(1, 1, 1), UDim2.fromScale(0.42, 0.075), UDim2.fromScale(Config.Launch.TapTextX, Config.Launch.TapTextY), 3.5)
place.Name = "TapToPlace"
place.AnchorPoint = Vector2.new(0.5, 0.5)
place.Visible = false
local placeScale = Instance.new("UIScale")
placeScale.Parent = place
local lastPlace = 0
local tapParams = RaycastParams.new()
tapParams.FilterType = Enum.RaycastFilterType.Exclude
tapParams.RespectCanCollide = true -- go through the invisible pen box down to the floor

local function tapToPlace(screenPos: Vector2)
	if not place.Visible or me:GetAttribute("UiBusy") or me:GetAttribute("CameraBusy") then
		return
	end
	if os.clock() - lastPlace < UI.ActionCooldown then
		return
	end
	lastPlace = os.clock()
	-- where on the ground did the tap land? (the server checks it's inside your pen)
	local cam = Workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screenPos.X, screenPos.Y)
	local ignore: { Instance } = { revealFx }
	if me.Character then
		table.insert(ignore, me.Character)
	end
	tapParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, tapParams)
	gameRemote:FireServer("PlaceHeld", if hit then hit.Position else nil)
end

-- phones: a tap (not a camera drag) in the world
UserInputService.TouchTapInWorld:Connect(function(pos: Vector2, processedByUI: boolean)
	if not processedByUI then
		tapToPlace(pos)
	end
end)
-- computers: a left click
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		tapToPlace(Vector2.new(input.Position.X, input.Position.Y))
	end
end)

-- yellow floating marker over your pen (like the reference)
local markerAnchor = Instance.new("Part")
markerAnchor.Name = "PenMarker"
markerAnchor.Anchored = true
markerAnchor.CanCollide = false
markerAnchor.CanQuery = false
markerAnchor.CanTouch = false
markerAnchor.Transparency = 1
markerAnchor.Size = Vector3.new(1, 1, 1)
local markerGui = Instance.new("BillboardGui")
markerGui.Size = UDim2.fromOffset(64, 64)
markerGui.AlwaysOnTop = true
markerGui.LightInfluence = 0
markerGui.Enabled = false
markerGui.Parent = markerAnchor
local diamond = Instance.new("Frame")
diamond.AnchorPoint = Vector2.new(0.5, 0.5)
diamond.Position = UDim2.fromScale(0.5, 0.5)
diamond.Size = UDim2.fromScale(0.62, 0.62)
diamond.Rotation = 45
diamond.BackgroundColor3 = Color3.fromRGB(255, 215, 40)
diamond.Parent = markerGui
corner(diamond, 6)
stroke(diamond, 4)
markerAnchor.Parent = revealFx

RunService.Heartbeat:Connect(function()
	local carrying = ((me:GetAttribute("Carrying") :: string?) or "") ~= ""
	local busyNow = me:GetAttribute("CameraBusy") == true
	local show = carrying and not busyNow
	quest.Visible = show
	local pen = myPen()
	local area = pen and pen:FindFirstChild("PenArea") :: BasePart?
	markerGui.Enabled = show and area ~= nil
	if area then
		markerAnchor.CFrame = CFrame.new(area.Position + Vector3.new(0, 9 + math.sin(os.clock() * 3) * 1, 0))
	end
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local inside = show and root ~= nil and inMyPen((root :: BasePart).Position)
	place.Visible = inside and not me:GetAttribute("UiBusy")
	if inside then
		placeScale.Scale = 1 + math.sin(os.clock() * 6) * 0.05
	end
	-- the pen marker hides once you're inside
	if inside then
		markerGui.Enabled = false
	end
end)

-- Placed: sparkles and a "+$2/s" rising from where it landed
local function onPlaced(data: any)
	local def = GameMath.critter(Config, data.species)
	local color = if def then GameMath.rarityColor(Config, def.Rarity) else Color3.new(1, 1, 1)
	sparkle(data.at + Vector3.new(0, 1.5, 0), color, 20, 1)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(data.at + Vector3.new(0, 5, 0))
	a.Parent = revealFx
	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.fromOffset(160, 50)
	bg.AlwaysOnTop = true
	bg.LightInfluence = 0
	bg.Parent = a
	label(bg, "+" .. Format.money(data.income) .. "/s", Color3.fromRGB(110, 235, 80), UDim2.fromScale(1, 1), nil, 3)
	TweenService:Create(a, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { CFrame = a.CFrame + Vector3.new(0, 6, 0) }):Play()
	task.delay(1.5, function()
		a:Destroy()
	end)
end


----------------------------------------------------------------------
-- Animals button (paw icon, right side)
----------------------------------------------------------------------
local animals = Instance.new("TextButton")
animals.Name = "AnimalsButton"
animals.AnchorPoint = Vector2.new(1, 0.5)
animals.Position = UDim2.new(1, -16, 0.45, 0)
animals.Size = UDim2.fromOffset(86, 92)
animals.BackgroundColor3 = Color3.fromRGB(255, 165, 50)
animals.AutoButtonColor = true
animals.Text = ""
animals.Parent = gui
corner(animals, 18)
stroke(animals, 4).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
local animalsGrad = Instance.new("UIGradient")
animalsGrad.Color = ColorSequence.new(Color3.fromRGB(255, 205, 80), Color3.fromRGB(255, 140, 40))
animalsGrad.Rotation = 90
animalsGrad.Parent = animals
-- paw: one big pad and four toes, drawn with rounded frames
local paw = Instance.new("Frame")
paw.BackgroundTransparency = 1
paw.Size = UDim2.fromOffset(56, 52)
paw.Position = UDim2.new(0.5, -28, 0, 6)
paw.Parent = animals
local function pad(x: number, y: number, w: number, h: number)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = Color3.fromRGB(150, 85, 45)
	f.Parent = paw
	corner(f, math.floor(math.min(w, h) / 2))
	stroke(f, 2.5)
end
pad(14, 22, 28, 24)
pad(4, 10, 11, 14)
pad(16, 1, 11, 14)
pad(30, 1, 11, 14)
pad(42, 10, 11, 14)
local animalsText = label(animals, "Animals", Color3.new(1, 1, 1), UDim2.new(1, -8, 0, 24), UDim2.new(0, 4, 1, -30), 2.5)
animalsText.Name = "Label"

----------------------------------------------------------------------
-- My Critters panel
----------------------------------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "MyCritters"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.52)
panel.Size = UDim2.fromScale(0.9, 0.84)
panel.BackgroundColor3 = UI.Panel
panel.Visible = false
panel.ZIndex = 10
panel.Parent = gui
corner(panel, 24)
stroke(panel, 5)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(640, 560)
panelLimit.Parent = panel
local HEADER = 64
local header = headerBar(panel, "My Critters", HEADER)
local close = closeButton(header, HEADER)

local toolbar = Instance.new("Frame")
toolbar.BackgroundTransparency = 1
toolbar.Position = UDim2.new(0, 14, 0, HEADER + 8)
toolbar.Size = UDim2.new(1, -28, 0, 50)
toolbar.Parent = panel
local slots = label(toolbar, "0/10", Color3.new(1, 1, 1), UDim2.new(0.3, 0, 1, -6), UDim2.fromOffset(0, 3), 3)
slots.TextXAlignment = Enum.TextXAlignment.Left
local incomeLine = label(toolbar, "$0/s", Color3.fromRGB(110, 235, 80), UDim2.new(0.3, 0, 0.8, -4), UDim2.new(0.3, 0, 0.1, 2), 3)
local equipBest = button(toolbar, "Equip Best", UI.Green, UDim2.new(0.36, 0, 1, 0), UDim2.new(0.64, 0, 0, 0), 14)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 12, 0, HEADER + 66)
list.Size = UDim2.new(1, -24, 1, -(HEADER + 78))
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local empty = label(list, "No critters yet! Smash a castle to catch one.", Color3.new(1, 1, 1), UDim2.new(1, 0, 0, 40), nil, 2.5)
empty.LayoutOrder = 0

local lastPress = 0
local function canPress(): boolean
	local t = os.clock()
	if t - lastPress < UI.ActionCooldown then
		return false
	end
	lastPress = t
	return true
end

local STATE_ORDER = { Held = 0, Pen = 1, Stored = 3 }
local STATE_TEXT = { Held = "In your hands", Pen = "In pen", Stored = "Picked up" }

local function critterIcon(parent: Instance, def: any, mutation: any)
	-- a tiny drawn critter face: body colour square with eyes and a snout
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(56, 56)
	box.Position = UDim2.fromOffset(12, 8)
	box.BackgroundColor3 = if mutation and mutation.Id == "Golden" then mutation.Color else def.Body
	box.Parent = parent
	corner(box, 12)
	stroke(box, 3)
	if mutation and mutation.Id == "Rainbow" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 120)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 100)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 130, 255)),
		})
		g.Rotation = 45
		g.Parent = box
		box.BackgroundColor3 = Color3.new(1, 1, 1)
	end
	for _, x in { 14, 34 } do
		local e = Instance.new("Frame")
		e.Size = UDim2.fromOffset(8, 11)
		e.Position = UDim2.fromOffset(x, 16)
		e.BackgroundColor3 = Color3.fromRGB(35, 30, 45)
		e.BorderSizePixel = 0
		e.Parent = box
		corner(e, 3)
	end
	local s = Instance.new("Frame")
	s.Size = UDim2.fromOffset(20, 10)
	s.Position = UDim2.fromOffset(18, 34)
	s.BackgroundColor3 = def.Belly or def.Accent
	s.BorderSizePixel = 0
	s.Parent = box
	corner(s, 4)
	if mutation and mutation.Id == "Giant" then
		local g = label(box, "XL", Color3.new(1, 1, 1), UDim2.fromOffset(26, 18), UDim2.fromOffset(32, -6), 2)
		g.Rotation = 10
	end
end

local function myFolder(): Instance?
	return me:FindFirstChild("Critters")
end

local function buildRows()
	for _, c in list:GetChildren() do
		if c:IsA("Frame") and c.Name == "Row" then
			c:Destroy()
		end
	end
	local folder = myFolder()
	local entries = if folder then folder:GetChildren() else {}
	table.sort(entries, function(a, b)
		local sa = STATE_ORDER[(a:GetAttribute("State") :: string?) or "Stored"] or 3
		local sb = STATE_ORDER[(b:GetAttribute("State") :: string?) or "Stored"] or 3
		if sa ~= sb then
			return sa < sb
		end
		local ia = (a:GetAttribute("Income") :: number?) or 0
		local ib = (b:GetAttribute("Income") :: number?) or 0
		if ia ~= ib then
			return ia > ib
		end
		return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
	end)
	empty.Visible = #entries == 0

	for order, e in entries do
		local def = GameMath.critter(Config, e:GetAttribute("Species") :: string)
		if def then
			local mutationId = e:GetAttribute("Mutation") :: string?
			local mutation = GameMath.mutation(Config, mutationId)
			local state = (e:GetAttribute("State") :: string?) or "Stored"
			local income = (e:GetAttribute("Income") :: number?) or 0
			local id = tonumber(e.Name) or 0

			local row = Instance.new("Frame")
			row.Name = "Row"
			row.LayoutOrder = order
			row.Size = UDim2.new(1, -10, 0, 72)
			row.BackgroundColor3 = UI.Row
			row.Parent = list
			corner(row, 14 + (order % 3) * 2)
			local rarityColor = GameMath.rarityColor(Config, def.Rarity)
			stroke(row, 3, rarityColor)

			critterIcon(row, def, mutation)
			local name = (if mutation then mutation.Id .. " " else "") .. def.Name
			local n = label(row, name, if mutation then mutation.Color else Color3.new(1, 1, 1), UDim2.new(0.42, -80, 0, 30), UDim2.fromOffset(78, 8), 2.5)
			n.TextXAlignment = Enum.TextXAlignment.Left
			local info = label(row, def.Rarity .. "  " .. Format.money(income) .. "/s", rarityColor, UDim2.new(0.42, -80, 0, 18), UDim2.fromOffset(78, 38), 2)
			info.TextXAlignment = Enum.TextXAlignment.Left
			local where = label(row, STATE_TEXT[state] or "", if state == "Pen" then Color3.fromRGB(110, 220, 80) else Color3.fromRGB(255, 140, 90), UDim2.new(0.42, -80, 0, 14), UDim2.fromOffset(78, 56), 1.5)
			where.TextXAlignment = Enum.TextXAlignment.Left

			-- the critter in your hands has no Pick Up / Place: walk into your pen and tap to place it
			if state ~= "Held" then
				local move = button(row, if state == "Pen" then "Pick Up" else "Place", UI.Blue, UDim2.new(0.27, -8, 0, 52), UDim2.new(0.44, 0, 0, 10), 12)
				move.Activated:Connect(function()
					if canPress() then
						gameRemote:FireServer(if state == "Pen" then "PickUp" else "Place", id)
					end
				end)
			end
			local price = GameMath.sellPrice(Config, def.Id, mutationId)
			local sell = button(row, "Sell " .. Format.money(price), UI.Red, UDim2.new(0.29, -8, 0, 52), UDim2.new(0.71, 0, 0, 10), 12)
			local armed = 0
			sell.Activated:Connect(function()
				if not canPress() then
					return
				end
				-- two taps to sell, so nobody sells a critter by accident
				if os.clock() - armed < 2.5 then
					gameRemote:FireServer("Sell", id)
					armed = 0
				else
					armed = os.clock();
					(sell:FindFirstChild("Label") :: TextLabel).Text = "Sure?"
					task.delay(2.5, function()
						if sell.Parent and os.clock() - armed >= 2.4 then
							(sell:FindFirstChild("Label") :: TextLabel).Text = "Sell " .. Format.money(price)
						end
					end)
				end
			end)
		end
	end
end

local function refreshTop()
	local count = (me:GetAttribute("PenCount") :: number?) or 0
	local slotsN = (me:GetAttribute("PenSlots") :: number?) or Config.Pen.StartSlots
	slots.Text = "Pen " .. count .. "/" .. slotsN
	incomeLine.Text = Format.money((me:GetAttribute("Income") :: number?) or 0) .. "/s"
end

local rebuildQueued = false
local function queueRebuild()
	if not panel.Visible or rebuildQueued then
		return
	end
	rebuildQueued = true
	task.delay(0.1, function()
		rebuildQueued = false
		if panel.Visible then
			buildRows()
			refreshTop()
		end
	end)
end

local function hookFolder(f: Instance)
	f.ChildAdded:Connect(function(e)
		queueRebuild()
		e.AttributeChanged:Connect(queueRebuild)
	end)
	f.ChildRemoved:Connect(queueRebuild)
	for _, e in f:GetChildren() do
		e.AttributeChanged:Connect(queueRebuild)
	end
end
if me:FindFirstChild("Critters") then
	hookFolder(me:FindFirstChild("Critters") :: Instance)
end
me.ChildAdded:Connect(function(c)
	if c.Name == "Critters" then
		hookFolder(c)
	end
end)
for _, attr in { "PenCount", "PenSlots", "Income" } do
	me:GetAttributeChangedSignal(attr):Connect(function()
		if panel.Visible then
			refreshTop()
		end
	end)
end

local function openPanel(on: boolean)
	panel.Visible = on
	setBusy("Panel", on)
	if on then
		buildRows()
		refreshTop()
		local s = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		s.Parent = panel
		s.Scale = 0.85
		TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

animals.Activated:Connect(function()
	openPanel(not panel.Visible)
end)
close.Activated:Connect(function()
	openPanel(false)
end)
equipBest.Activated:Connect(function()
	if canPress() then
		gameRemote:FireServer("EquipBest")
	end
end)

-- the shared Sell stall opens My Critters
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == me and prompt.Name == "SellPrompt" then
		openPanel(true)
	end
end)

----------------------------------------------------------------------
-- Server messages
----------------------------------------------------------------------
gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Caught" then
		local wait = math.max(0, data.releasedAt + R.RevealDelay - now())
		task.delay(wait, function()
			queueCard(function()
				task.spawn(showReveal, data)
			end)
		end)
	elseif action == "Placed" then
		onPlaced(data)
	elseif action == "Offline" then
		queueCard(function()
			showWelcomeBack(data)
		end)
	elseif action == "Announce" then
		table.insert(announceQueue, data)
		task.spawn(runAnnounce)
	elseif action == "Notice" then
		showNotice(data)
	end
end)
