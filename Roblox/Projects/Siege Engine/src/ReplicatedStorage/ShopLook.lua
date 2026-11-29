--!strict
-- ShopLook (2026-11-18): the Store and luck popups, drawn like TFFA's Shop.
-- Selim: "the store should be exactly like TFFA's ... the stud style shouldn't be
-- on the store". So no studs here, unlike UiKit. Dark charcoal panel with a thick
-- dark frame, an orange title bar, a red X, dark section pills with lines either
-- side, bright gradient cards with a diagonal shine, and green Robux buttons.
-- No purple (Selim's rule): TFFA's purple cards are pink or orange here.
-- Every colour and size is in Config.ShopLook. Presentation only.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(script.Parent:WaitForChild("Config")) :: any
local SoundCues = require(script.Parent:WaitForChild("SoundCues"))

local ShopLook = {}
local L = Config.ShopLook
ShopLook.FONT = Font.fromEnum(Enum.Font[L.Font])
ShopLook.ROBUX = utf8.char(0xE002) -- Roblox draws this as the Robux icon in any font

function ShopLook.corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

function ShopLook.stroke(parent: Instance, thickness: number, color: Color3?, border: boolean?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or L.Ink
	if border then
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	s.Parent = parent
	return s
end

-- top -> bottom colour (Rotation 90 = down the frame)
function ShopLook.gradient(parent: Instance, colors: { Color3 }, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(colors[1], colors[2] or colors[1])
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- Diagonal light stripes over a card, like TFFA's glossy tiles. Drawn as hard
-- transparency steps in a gradient on an unrotated frame (a rotated child would
-- not be clipped by the card: roblox-ui trap 3).
function ShopLook.shine(parent: GuiObject, radius: number)
	local f = Instance.new("Frame")
	f.Name = "Shine"
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = parent.ZIndex
	f.Parent = parent
	ShopLook.corner(f, radius)
	local g = Instance.new("UIGradient")
	g.Rotation = 35
	local a = L.Shine
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.34, 1),
		NumberSequenceKeypoint.new(0.341, a),
		NumberSequenceKeypoint.new(0.44, a),
		NumberSequenceKeypoint.new(0.441, 1),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(0.501, a + (1 - a) * 0.4),
		NumberSequenceKeypoint.new(0.54, a + (1 - a) * 0.4),
		NumberSequenceKeypoint.new(0.541, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
end

-- Outlined white text that fills its box (shrinks to fit, never below MinTextSize)
function ShopLook.text(
	parent: Instance,
	name: string,
	value: string,
	size: UDim2,
	pos: UDim2?,
	color: Color3?,
	outline: number?
): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.FontFace = ShopLook.FONT
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = value
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Size = size
	t.Position = pos or UDim2.new()
	if outline ~= 0 then
		ShopLook.stroke(t, outline or 2.5)
	end
	local bounds = Instance.new("UITextSizeConstraint")
	bounds.MinTextSize = Config.UI.TextMinSize
	bounds.MaxTextSize = 40
	bounds.Parent = t
	if parent:IsA("GuiObject") then
		t.ZIndex = (parent :: GuiObject).ZIndex + 2
	end
	t.Parent = parent
	return t
end

-- Press: squash and spring back (no hover glow)
local function press(b: GuiButton)
	local motion = Config.VisualFinish
	local scale = Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = b
	local function go(value: number, bounce: boolean?)
		local info = if bounce
			then TweenInfo.new(motion.ReleaseSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			else TweenInfo.new(motion.PressSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(scale, info, { Scale = value }):Play()
	end
	b.MouseButton1Down:Connect(function()
		go(motion.PressScale)
	end)
	b.MouseButton1Up:Connect(function()
		go(1, true)
	end)
	b.MouseLeave:Connect(function()
		go(1)
	end)
end

-- A rounded gradient button with a dark outline and outlined white label
function ShopLook.button(
	parent: Instance,
	name: string,
	value: string,
	colors: { Color3 },
	size: UDim2,
	pos: UDim2?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = false
	b.Text = ""
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.Size = size
	b.Position = pos or UDim2.new()
	if parent:IsA("GuiObject") then
		b.ZIndex = (parent :: GuiObject).ZIndex + 2
	end
	b.Parent = parent
	ShopLook.corner(b, 12)
	ShopLook.stroke(b, 3, L.Ink, true)
	ShopLook.gradient(b, colors)
	ShopLook.shine(b, 12)
	local t =
		ShopLook.text(b, "Label", value, UDim2.new(1, -16, 1, -12), UDim2.fromOffset(8, 6), Color3.new(1, 1, 1), 3)
	t.ZIndex = b.ZIndex + 2
	b.Activated:Connect(function()
		SoundCues.Play("Click")
	end)
	press(b)
	return b
end

-- Green Robux price button ("Buy" + "Label", the names the tests and scripts use)
function ShopLook.buy(parent: Instance, robux: number, size: UDim2, pos: UDim2?): TextButton
	return ShopLook.button(parent, "Buy", ShopLook.ROBUX .. " " .. tostring(robux), L.Buy, size, pos)
end

function ShopLook.setPrice(b: GuiObject, robux: number?, owned: boolean?)
	local label = b:FindFirstChild("Label") :: TextLabel?
	local grad = b:FindFirstChildOfClass("UIGradient")
	local colors = if owned then L.Owned else L.Buy
	if label then
		label.Text = if owned then "OWNED" else ShopLook.ROBUX .. " " .. tostring(robux)
	end
	if grad then
		grad.Color = ColorSequence.new(colors[1], colors[2])
	end
	(b :: any).Active = not owned
end

-- Small dark rounded pill ("ODDS", "x2", section names)
function ShopLook.pill(
	parent: Instance,
	name: string,
	value: string,
	color: Color3,
	size: UDim2,
	pos: UDim2?,
	button: boolean?
): GuiObject
	local p: GuiObject
	if button then
		local b = Instance.new("TextButton")
		b.AutoButtonColor = false
		b.Text = ""
		b.Activated:Connect(function()
			SoundCues.Play("Click")
		end)
		press(b)
		p = b
	else
		p = Instance.new("Frame")
	end
	p.Name = name
	p.BackgroundColor3 = color
	p.Size = size
	p.Position = pos or UDim2.new()
	if parent:IsA("GuiObject") then
		p.ZIndex = (parent :: GuiObject).ZIndex + 2
	end
	p.Parent = parent
	ShopLook.corner(p, 10)
	ShopLook.stroke(p, 2.5, L.Ink, true)
	local t = ShopLook.text(p, "Label", value, UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), Color3.new(1, 1, 1), 2)
	t.ZIndex = p.ZIndex + 2
	return p
end

-- A card: bright two-colour gradient, rounded, thick dark outline, diagonal shine
function ShopLook.card(parent: Instance, name: string, colors: { Color3 }, size: UDim2, pos: UDim2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.Size = size
	f.Position = pos or UDim2.new()
	f.ZIndex = 12
	f.Parent = parent
	ShopLook.corner(f, L.CardRadius)
	ShopLook.stroke(f, 3.5, L.Ink, true)
	ShopLook.gradient(f, colors, 120)
	ShopLook.shine(f, L.CardRadius)
	return f
end

-- Light round backdrop with a big emoji picture, like TFFA's icon circles
function ShopLook.icon(parent: Instance, emoji: string, size: number, pos: UDim2): Frame
	local c = Instance.new("Frame")
	c.Name = "Icon"
	c.BackgroundColor3 = Color3.new(1, 1, 1)
	c.BackgroundTransparency = 0.72
	c.Size = UDim2.fromOffset(size, size)
	c.Position = pos
	if parent:IsA("GuiObject") then
		c.ZIndex = (parent :: GuiObject).ZIndex + 1
	end
	c.Parent = parent
	ShopLook.corner(c, math.floor(size / 2))
	local t = ShopLook.text(c, "Emoji", emoji, UDim2.fromScale(0.72, 0.72), UDim2.fromScale(0.14, 0.14), nil, 0)
	t.ZIndex = c.ZIndex + 1
	(t:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 100
	return c
end

-- "Featured" style section heading: dark pill in the middle, thin lines either side
function ShopLook.section(parent: Instance, title: string, y: number): number
	local h = L.SectionHeight
	local holder = Instance.new("Frame")
	holder.Name = "Section"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, h)
	holder.Position = UDim2.fromOffset(0, y)
	holder.ZIndex = 11
	holder.Parent = parent
	for side = 0, 1 do
		local line = Instance.new("Frame")
		line.Name = "Line"
		line.BorderSizePixel = 0
		line.BackgroundColor3 = L.SectionLine
		line.AnchorPoint = Vector2.new(side, 0.5)
		line.Position = UDim2.fromScale(side, 0.5)
		line.Size = UDim2.new(0.25, -8, 0, 2)
		line.ZIndex = 11
		line.Parent = holder
	end
	local p = ShopLook.pill(holder, "Pill", title, L.SectionPill, UDim2.new(0.5, 0, 1, -4), UDim2.new(0.25, 0, 0, 2))
	p.ZIndex = 12
	(p:FindFirstChild("Label") :: TextLabel).ZIndex = 14
	ShopLook.corner(p, math.floor(h / 2))
	return y + h + L.Gap
end

-- The window: charcoal body, thick dark frame, orange title bar, red X inside it.
-- Returns the panel, its body (below the bar) and the X.
function ShopLook.window(
	gui: Instance,
	name: string,
	title: string,
	maxSize: Vector2,
	scale: Vector2
): (Frame, Frame, TextButton)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.53)
	panel.Size = UDim2.fromScale(scale.X, scale.Y)
	panel.BackgroundColor3 = L.Panel
	panel.Visible = false
	panel.ZIndex = 10
	panel.Parent = gui
	ShopLook.corner(panel, L.Radius)
	ShopLook.stroke(panel, L.Stroke + 1, L.PanelEdge, true)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = panel
	local bar = Instance.new("Frame")
	bar.Name = "Header"
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.BorderSizePixel = 0
	bar.Size = UDim2.new(1, 0, 0, L.TitleHeight)
	bar.ZIndex = 20
	bar.Parent = panel
	ShopLook.corner(bar, L.Radius)
	ShopLook.gradient(bar, L.Title, 0)
	ShopLook.shine(bar, L.Radius)
	local foot = Instance.new("Frame") -- squares the bar's bottom corners
	foot.Name = "HeaderFoot"
	foot.BorderSizePixel = 0
	foot.BackgroundColor3 = Color3.new(1, 1, 1)
	foot.Position = UDim2.new(0, 0, 1, -L.Radius)
	foot.Size = UDim2.new(1, 0, 0, L.Radius)
	foot.ZIndex = 20
	foot.Parent = bar
	ShopLook.gradient(foot, L.Title, 0)
	local edge = Instance.new("Frame")
	edge.Name = "HeaderEdge"
	edge.BorderSizePixel = 0
	edge.BackgroundColor3 = L.PanelEdge
	edge.Position = UDim2.fromScale(0, 1)
	edge.Size = UDim2.new(1, 0, 0, 3)
	edge.ZIndex = 21
	edge.Parent = bar
	local t = ShopLook.text(
		bar,
		"Title",
		title,
		UDim2.new(0.6, 0, 0, L.TitleHeight - 16),
		UDim2.fromOffset(18, 8),
		Color3.new(1, 1, 1),
		3.5
	)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 23
	local s = L.TitleHeight - 12
	local close = ShopLook.button(panel, "Close", "X", L.Close, UDim2.fromOffset(s, s), UDim2.new(1, -s - 8, 0, 6))
	close.ZIndex = 24
	(close:FindFirstChild("Label") :: TextLabel).ZIndex = 26
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, L.TitleHeight + 3)
	body.Size = UDim2.new(1, 0, 1, -L.TitleHeight - 3)
	body.ZIndex = 10
	body.Parent = panel
	return panel, body, close
end

----------------------------------------------------------------------
-- Sparkles (roblox-vfx rules, in 2D): each star peaks in the first quarter of
-- its life, eases in and out (never a linear fade), turns a little, and the
-- stars start at different times so they never pulse together. One Heartbeat
-- drives them all, and only while their card is on screen.
----------------------------------------------------------------------
type Sparkle = {
	label: Frame,
	parts: { Frame },
	holder: GuiObject,
	born: number,
	life: number,
	size: number,
	spin: number,
}
local sparkles: { Sparkle } = {}
local rng = Random.new()
local running = false

local function place(s: Sparkle, t: number)
	s.born = t
	s.life = rng:NextNumber(L.SparkleSeconds[1], L.SparkleSeconds[2])
	s.size = rng:NextNumber(L.SparkleSize[1], L.SparkleSize[2])
	s.spin = rng:NextNumber(-40, 40)
	s.label.Position = UDim2.fromScale(rng:NextNumber(0.05, 0.95), rng:NextNumber(0.08, 0.92))
end

local function shown(g: GuiObject): boolean
	local o: Instance? = g
	while o and o:IsA("GuiObject") do
		if not (o :: GuiObject).Visible then
			return false
		end
		o = o.Parent
	end
	return o ~= nil
end

local function step()
	local t = os.clock()
	for i = #sparkles, 1, -1 do
		local s = sparkles[i]
		if not s.label.Parent then
			table.remove(sparkles, i)
		elseif shown(s.holder) then
			local u = (t - s.born) / s.life
			if u >= 1 then
				place(s, t)
				u = 0
			end
			-- peak at u = 0.25: quick ease-out up, slow ease-in down
			local k = if u < 0.25 then 1 - (1 - u / 0.25) ^ 2 else 1 - ((u - 0.25) / 0.75) ^ 2
			local px = s.size * (0.3 + 0.7 * k)
			s.label.Size = UDim2.fromOffset(px, px)
			s.label.Rotation = s.spin * u
			for _, part in s.parts do
				part.BackgroundTransparency = 1 - k
			end
		end
	end
end

function ShopLook.sparkles(holder: GuiObject, count: number?)
	local t = os.clock()
	for i = 1, count or L.Sparkles do
		-- a four-point star drawn from shapes (no font has a reliable star glyph):
		-- two bars that fade to their tips, crossed, with a small diamond core
		local label = Instance.new("Frame")
		label.Name = "Sparkle"
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = UDim2.fromOffset(1, 1)
		label.ZIndex = holder.ZIndex + 1
		local parts: { Frame } = {}
		for _, shape in { { "Long", 1, 0.18, 0 }, { "Tall", 0.18, 1, 90 }, { "Core", 0.34, 0.34, 0 } } do
			local part = Instance.new("Frame")
			part.Name = shape[1]
			part.BorderSizePixel = 0
			part.BackgroundColor3 = L.SparkleColor
			part.BackgroundTransparency = 1
			part.AnchorPoint = Vector2.new(0.5, 0.5)
			part.Position = UDim2.fromScale(0.5, 0.5)
			part.Size = UDim2.fromScale(shape[2], shape[3])
			part.ZIndex = label.ZIndex
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = part
			if shape[1] == "Core" then
				part.Rotation = 45
				round.CornerRadius = UDim.new(0.2, 0)
			else
				local fade = Instance.new("UIGradient")
				fade.Rotation = shape[4]
				fade.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 1),
				})
				fade.Parent = part
			end
			part.Parent = label
			table.insert(parts, part)
		end
		label.Parent = holder
		local s: Sparkle = { label = label, parts = parts, holder = holder, born = 0, life = 1, size = 1, spin = 0 }
		place(s, t)
		s.born = t - s.life * (i - 1) / (count or L.Sparkles) -- staggered starts
		table.insert(sparkles, s)
	end
	if not running then
		running = true
		RunService.Heartbeat:Connect(step)
	end
end

-- A live 3D seed picture (used for the lucky throw offers)
function ShopLook.seedPicture(parent: Instance, seeds: any, seedIndex: number, size: UDim2, pos: UDim2): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.Name = "SeedPreview"
	vp.BackgroundTransparency = 1
	vp.Size = size
	vp.Position = pos
	vp.Ambient = Color3.new(1, 1, 1)
	vp.LightColor = Color3.new(1, 1, 1)
	if parent:IsA("GuiObject") then
		vp.ZIndex = (parent :: GuiObject).ZIndex + 1
	end
	vp.Parent = parent
	local model = seeds.build(Config, seedIndex)
	seeds.place(model, CFrame.Angles(0, math.rad(135), math.rad(-20)))
	model.Parent = vp
	local d = model:GetAttribute("Diameter") or 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = Config.ProgressArt.PreviewFov
	camera.CFrame = CFrame.lookAt(Vector3.new(0, d * 0.4, -d * 2.4), Vector3.zero)
	camera.Parent = vp
	vp.CurrentCamera = camera
	return vp
end

return ShopLook
