--!strict
-- UiKit: small helpers for drawing screen UI in the game's style.
-- S13: chunky stud blocks from the GUI references. Every button, header and
-- tile is one flat bright colour covered in embossed studs, with a thick ink
-- outline and a darker lip along the bottom. No gradients anywhere.
-- Every colour and size comes from Config.UI / Config.ProgressArt.

local UiKit = {}
local SoundCues = require(script.Parent:WaitForChild("SoundCues"))

local Config = require(script.Parent:WaitForChild("Config")) :: any

UiKit.FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])
UiKit.OUTLINE = Config.Colors.TextOutline

function UiKit.corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

-- STUDS. The embossed square bumps from the GUI references: every button,
-- header and tile gets them. One small picture is drawn once in code and
-- tiled; if the device cannot do that, the same bumps are drawn from frames.
local studContent: any = nil
local studTried = false
local function studPicture(): any
	if studTried then return studContent end
	studTried = true
	pcall(function()
		local N = 64
		local img = (game:GetService("AssetService") :: any):CreateEditableImage({ Size = Vector2.new(N, N) })
		if not img then return end
		local buf = buffer.create(N * N * 4)
		local function px(x: number, y: number, r: number, g: number, b: number, a: number)
			local o = (y * N + x) * 4
			buffer.writeu8(buf, o, r); buffer.writeu8(buf, o + 1, g); buffer.writeu8(buf, o + 2, b); buffer.writeu8(buf, o + 3, a)
		end
		local lo, hi, w = 16, 47, 5 -- the bump's square and its edge width
		for y = lo, hi do
			for x = lo, hi do
				local fromTopLeft = math.min(x - lo, y - lo)
				local fromBottomRight = math.min(hi - x, hi - y)
				if fromTopLeft < w and fromTopLeft <= fromBottomRight then
					px(x, y, 255, 255, 255, 120) -- lit top and left edge
				elseif fromBottomRight < w then
					px(x, y, 0, 0, 0, 78) -- shaded bottom and right edge
				else
					px(x, y, 255, 255, 255, 22) -- the raised face
				end
			end
		end
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), buf)
		studContent = (Content :: any).fromObject(img)
	end)
	return studContent
end

-- Covers a button, header or tile in studs. pitch = pixels between bumps.
function UiKit.studs(parent: GuiObject, pitch: number?, strength: number?)
	local UI = Config.UI
	if (UI.StudTransparency or 0) >= 1 or parent:FindFirstChild("StudPattern") then
		return
	end
	local step = pitch or UI.StudSpacing
	local pattern = Instance.new("Frame")
	pattern.Name = "StudPattern"
	pattern.BackgroundTransparency = 1
	pattern.Position = UDim2.fromOffset(3, 3)
	pattern.Size = UDim2.new(1, -6, 1, -6)
	pattern.ClipsDescendants = true
	pattern.Active = false
	pattern.ZIndex = parent.ZIndex
	pattern.Parent = parent
	local picture = studPicture()
	if picture then
		local img = Instance.new("ImageLabel")
		img.Name = "Studs"
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.ScaleType = Enum.ScaleType.Tile
		img.TileSize = UDim2.fromOffset(step, step)
		img.ImageTransparency = 1 - (strength or UI.StudStrength)
		img.Active = false
		img.ZIndex = parent.ZIndex;
		(img :: any).ImageContent = picture
		img.Parent = pattern
		parent:GetPropertyChangedSignal("ZIndex"):Connect(function()
			pattern.ZIndex = parent.ZIndex
			img.ZIndex = parent.ZIndex
		end)
		return
	end
	-- no picture support: draw the bumps from frames (capped so phones stay smooth)
	local lastColumns, lastRows, lastZ = -1, -1, -1
	local function draw()
		local w, h = pattern.AbsoluteSize.X, pattern.AbsoluteSize.Y
		local s = step
		while (w / s) * (h / s) > UI.StudMax do s *= 1.25 end
		local columns, rows = math.floor(w / s), math.floor(h / s)
		if columns == lastColumns and rows == lastRows and parent.ZIndex == lastZ then return end
		lastColumns, lastRows, lastZ = columns, rows, parent.ZIndex
		pattern:ClearAllChildren()
		pattern.ZIndex = parent.ZIndex
		local size = math.floor(s * 0.5)
		for cx = 0, columns - 1 do
			for cy = 0, rows - 1 do
				local stud = Instance.new("Frame")
				stud.BorderSizePixel = 0
				stud.Size = UDim2.fromOffset(size, size)
				stud.Position = UDim2.fromOffset(cx * s + (s - size) / 2, cy * s + (s - size) / 2)
				stud.BackgroundColor3 = Color3.new(1, 1, 1)
				stud.BackgroundTransparency = 0.9
				stud.ZIndex = pattern.ZIndex
				stud.Parent = pattern
				local edge = Instance.new("UIStroke")
				edge.Thickness = 2
				edge.Color = Color3.new(1, 1, 1)
				edge.Transparency = 0.45
				edge.LineJoinMode = Enum.LineJoinMode.Miter
				edge.Parent = stud
				local shade = Instance.new("UIGradient") -- lit top-left, shaded bottom-right
				shade.Rotation = 45
				shade.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.51, Color3.new(0, 0, 0)), ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)) })
				shade.Parent = edge
			end
		end
	end
	pattern:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw)
	parent:GetPropertyChangedSignal("ZIndex"):Connect(draw)
	draw()
end

-- The thick darker lip along the bottom of a button or tile (GUI reference 3).
function UiKit.bevel(b: GuiObject)
	if b:FindFirstChild("LowerEdge") then return end
	local radius = Config.UI.ButtonRadius
	local own = b:FindFirstChildOfClass("UICorner")
	if own then radius = own.CornerRadius.Offset end
	local edge = Instance.new("Frame")
	edge.Name = "LowerEdge"
	edge.BorderSizePixel = 0
	edge.AnchorPoint = Vector2.new(0, 1)
	edge.Position = UDim2.fromScale(0, 1)
	edge.Size = UDim2.new(1, 0, 0, Config.UI.ButtonDepth + radius)
	edge.Active = false
	edge.Parent = b
	UiKit.corner(edge, radius)
	-- squares off the top of the lip so it reads as one band
	local top = Instance.new("Frame")
	top.Name = "EdgeTop"
	top.BorderSizePixel = 0
	top.Size = UDim2.new(1, 0, 0, radius)
	top.Active = false
	top.Parent = edge
	-- a thin bright line where the face meets the lip (GUI reference 2)
	local line = Instance.new("Frame")
	line.Name = "EdgeLine"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BackgroundTransparency = 0.62
	line.Position = UDim2.new(0, 0, 0, radius - 3)
	line.Size = UDim2.new(1, 0, 0, 3)
	line.Active = false
	line.Parent = edge
	local function refresh()
		edge.BackgroundColor3 = b.BackgroundColor3:Lerp(Config.UI.Ink, Config.UI.ButtonShade)
		top.BackgroundColor3 = b.BackgroundColor3
		edge.ZIndex = b.ZIndex
		top.ZIndex = b.ZIndex
		line.ZIndex = b.ZIndex
	end
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(refresh)
	b:GetPropertyChangedSignal("ZIndex"):Connect(refresh)
	refresh()
end

-- The lit top edge of a button or tile: one flat bright line, no gloss blob.
function UiKit.gloss(b: GuiObject, inset: number?)
	if b:FindFirstChild("Gloss") then return end
	local pad = inset or 5
	local g = Instance.new("Frame")
	g.Name = "Gloss"
	g.BorderSizePixel = 0
	g.BackgroundColor3 = Color3.new(1, 1, 1)
	g.BackgroundTransparency = Config.UI.GlossTransparency
	g.Position = UDim2.fromOffset(pad, 3)
	g.Size = UDim2.new(1, -pad * 2, 0, 4)
	g.Active = false
	g.Parent = b
	UiKit.corner(g, 2)
	local function z() g.ZIndex = b.ZIndex + 1 end
	b:GetPropertyChangedSignal("ZIndex"):Connect(z)
	z()
end

-- Turns any plain frame into a chunky stud block: studs, lit top, dark lip.
function UiKit.block(f: GuiObject, pitch: number?)
	UiKit.bevel(f)
	UiKit.studs(f, pitch)
	UiKit.gloss(f)
end

function UiKit.stroke(parent: Instance, thickness: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or UiKit.OUTLINE
	s.Parent = parent
	return s
end

-- A thin coloured ring just inside a tile's dark outline (pre-S24 fix S20-3: the
-- aura colour of a rare plant in the Index and My Plants). Sizes: Config.PlantAuras.TileRing.
function UiKit.ring(parent: GuiObject, color: Color3, thickness: number, inset: number, radius: number): Frame
	local f = Instance.new("Frame")
	f.Name = "AuraRing"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(inset, inset)
	f.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	f.ZIndex = parent.ZIndex + 1
	UiKit.corner(f, math.max(0, radius - inset))
	local s = UiKit.stroke(f, thickness, color)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	f.Parent = parent
	return f
end

function UiKit.label(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, outline: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = UiKit.FONT
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Size = size
	t.Position = pos or UDim2.new()
	if outline ~= 0 and color ~= Config.UI.Ink then
		UiKit.stroke(t, outline or Config.UI.TextOutline)
	end
	local bounds = Instance.new("UITextSizeConstraint")
	bounds.MinTextSize = Config.UI.TextMinSize
	bounds.MaxTextSize = Config.UI.TextMaxSize
	bounds.Parent = t
	t.Parent = parent
	return t
end

-- Buttons squash when pressed and spring back with a bounce.
local function pressMotion(b: GuiButton)
	local motion = Config.VisualFinish
	if not motion then return end
	local scale = Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = b
	local TweenService = game:GetService("TweenService")
	local down = false
	-- Roblox uses only one UIScale per object, so a phone size (UiKit.fitScale)
	-- is kept as the FitScale attribute and every press value is multiplied by it.
	local function fit(): number
		return (b:GetAttribute("FitScale") :: number?) or 1
	end
	local function animate(value: number, bounce: boolean?)
		local info = if bounce
			then TweenInfo.new(motion.ReleaseSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			else TweenInfo.new(motion.PressSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(scale, info, { Scale = value * fit() }):Play()
	end
	b.MouseEnter:Connect(function() if not down then animate(motion.HoverScale) end end)
	b.MouseLeave:Connect(function() down = false; animate(1) end)
	b.MouseButton1Down:Connect(function() down = true; animate(motion.PressScale) end)
	b.MouseButton1Up:Connect(function()
		down = false
		scale.Scale = motion.PressScale * fit()
		animate(1, true)
	end)
end

-- Chunky stud button: bright face covered in studs, thick ink outline,
-- a dark lip along the bottom and a fat outlined white label.
function UiKit.button(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, radius: number?): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = color
	b.Size = size
	b.Position = pos or UDim2.new()
	b.Text = ""
	b.Parent = parent
	b.Activated:Connect(function() SoundCues.Play("Click") end)
	UiKit.corner(b, math.min(radius or Config.UI.ButtonRadius, Config.UI.ButtonRadius))
	UiKit.stroke(b, Config.UI.ButtonStroke or 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	UiKit.bevel(b)
	UiKit.studs(b, Config.UI.ButtonStudSpacing)
	UiKit.gloss(b)
	pressMotion(b)
	local depth = Config.UI.ButtonDepth
	local t = UiKit.label(b, text, Color3.new(1, 1, 1), UDim2.new(1, -14, 1, -10 - depth), UDim2.fromOffset(7, 5), Config.UI.ButtonTextOutline)
	t.Name = "Label"
	t.ZIndex = b.ZIndex + 2
	b:GetPropertyChangedSignal("ZIndex"):Connect(function() t.ZIndex = b.ZIndex + 2 end)
	return b
end

function UiKit.setButtonText(b: GuiObject, text: string)
	local t = b:FindFirstChild("Label")
	if t and t:IsA("TextLabel") then
		t.Text = text
	end
end

-- Flat stud header in one bright colour (no gradients), ink line underneath.
function UiKit.header(parent: GuiObject, title: string, height: number, color: Color3?): Frame
	local UI = Config.UI
	local fillColor = color or UI.Header
	local h = Instance.new("Frame")
	h.Name = "Header"
	h.Size = UDim2.new(1, 0, 0, height)
	h.BackgroundColor3 = fillColor
	h.BorderSizePixel = 0
	h.ZIndex = parent.ZIndex
	h.Parent = parent
	UiKit.corner(h, Config.VisualFinish.HeaderRadius)
	local fill = Instance.new("Frame") -- squares off the header's bottom corners
	fill.Name = "HeaderFoot"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = fillColor
	fill.Position = UDim2.new(0, 0, 1, -20)
	fill.Size = UDim2.new(1, 0, 0, 20)
	fill.ZIndex = h.ZIndex
	fill.Parent = h
	UiKit.studs(h, UI.StudSpacing)
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.55
	shine.Position = UDim2.fromOffset(12, 4)
	shine.Size = UDim2.new(1, -24, 0, 4)
	shine.ZIndex = h.ZIndex + 1
	shine.Parent = h
	UiKit.corner(shine, 2)
	local lip = Instance.new("Frame") -- darker band along the bottom, like the buttons
	lip.Name = "HeaderLip"
	lip.BorderSizePixel = 0
	lip.BackgroundColor3 = fillColor:Lerp(UI.Ink, UI.ButtonShade)
	lip.Position = UDim2.new(0, 0, 1, -9)
	lip.Size = UDim2.new(1, 0, 0, 7)
	lip.ZIndex = h.ZIndex + 1
	lip.Parent = h
	local line = Instance.new("Frame")
	line.Name = "HeaderEdge"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = UI.Ink
	line.Position = UDim2.new(0, 0, 1, -2)
	line.Size = UDim2.new(1, 0, 0, 5)
	line.ZIndex = h.ZIndex + 1
	line.Parent = h
	local t = UiKit.label(h, title, Color3.new(1, 1, 1), UDim2.new(0.5, 0, 0, height - 20), UDim2.fromOffset(20, 7), 4.5)
	t.Name = "Title"
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = h.ZIndex + 2
	return h
end

-- Red X that pokes out of the panel's top-right corner.
function UiKit.closeButton(panel: GuiObject): TextButton
	local s = Config.UI.CloseSize
	local x = UiKit.button(panel, "X", Config.UI.Close, UDim2.fromOffset(s, s), UDim2.new(1, -s + 12, 0, -14), Config.UI.ButtonRadius)
	x.Name = "Close"
	x.ZIndex = panel.ZIndex + 10;
	(x:FindFirstChild("Label") :: TextLabel).ZIndex = x.ZIndex + 2
	return x
end

-- A panel in the middle of the screen with the header, title and red X.
-- Returns the panel, its header and the X button.
function UiKit.panel(parent: Instance, name: string, title: string, headerHeight: number, maxSize: Vector2, headerColor: Color3?): (Frame, Frame, TextButton)
	local UI = Config.UI
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.53)
	panel.Size = UDim2.fromScale(0.9, 0.82)
	panel.BackgroundColor3 = UI.Panel
	panel.Visible = false
	panel.ZIndex = 10
	panel.Parent = parent
	UiKit.corner(panel, Config.VisualFinish.PanelRadius)
	UiKit.stroke(panel, Config.VisualFinish.PanelStroke, UI.Ink)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = panel
	local h = UiKit.header(panel, title, headerHeight, headerColor)
	local x = UiKit.closeButton(panel)
	return panel, h, x
end

-- A small mutation name pill (fill = the mutation's colour). Never a rarity.
function UiKit.chip(parent: Instance, text: string, color: Color3, height: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Chip"
	f.BackgroundColor3 = color
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Size = UDim2.fromOffset(0, height)
	f.Parent = parent
	UiKit.corner(f, math.floor(height / 2))
	UiKit.stroke(f, 2.5)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
	pad.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = UiKit.FONT
	t.Text = text
	t.TextSize = height - 6
	t.TextColor3 = Color3.new(1, 1, 1)
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, height)
	t.Parent = f
	UiKit.stroke(t, 2)
	return f
end

-- Quick ease-out scale entry
function UiKit.popIn(frame: GuiObject, from: number?)
	local TweenService = game:GetService("TweenService")
	local s = frame:FindFirstChild("PopScale") or Instance.new("UIScale")
	s.Name = "PopScale"
	s.Parent = frame
	;(s :: UIScale).Scale = from or 0.85
	TweenService:Create(s, TweenInfo.new(Config.UI.MotionSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- A press is ignored if it comes too soon after the last one (no tap spamming)
function UiKit.cooldown(): () -> boolean
	local last = 0
	return function(): boolean
		local t = os.clock()
		if t - last < Config.UI.ActionCooldown then
			return false
		end
		last = t
		return true
	end
end

----------------------------------------------------------------------
-- Menu tile icons, drawn from frames (white shapes with ink outlines)
----------------------------------------------------------------------
local function shape(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, r: number, turn: number?, outline: number?): Frame
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = turn or 0
	f.Parent = parent
	if r > 0 then UiKit.corner(f, r) end
	if outline ~= 0 then UiKit.stroke(f, outline or 2.5) end
	return f
end

function UiKit.navIcon(parent: GuiObject, row: number): Frame
	local W = Color3.new(1, 1, 1)
	local ink = Config.UI.Ink
	local icon = Instance.new("Frame")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 7)
	icon.Size = UDim2.fromOffset(40, 40)
	icon.Parent = parent
	if row == 1 then -- sprout
		shape(icon, 17, 17, 6, 20, W, 3)
		shape(icon, 2, 9, 18, 11, W, 6, 28)
		shape(icon, 20, 5, 18, 11, W, 6, -28)
	elseif row == 2 then -- book
		shape(icon, 7, 4, 27, 32, W, 4)
		shape(icon, 7, 4, 8, 32, Color3.fromRGB(191, 230, 255), 3)
		for i = 0, 2 do shape(icon, 19, 12 + i * 7, if i == 2 then 8 else 11, 3, ink, 1, 0, 0) end
	elseif row == 3 then -- pot with two leaves
		shape(icon, 18, 12, 4, 12, W, 2)
		shape(icon, 5, 3, 14, 14, W, 7)
		shape(icon, 21, 3, 14, 14, W, 7)
		shape(icon, 10, 24, 20, 13, W, 3)
		shape(icon, 7, 21, 26, 6, W, 3)
	else -- gem
		shape(icon, 8, 8, 24, 24, W, 4, 45)
		shape(icon, 15, 15, 10, 10, ink, 2, 45, 0)
	end
	for _, d in icon:GetDescendants() do
		if d:IsA("GuiObject") then d.ZIndex = parent.ZIndex + 3 end
	end
	return icon
end

-- Playtest 2026-11-18 (Selim joined on a PC and got the phone layout): the phone layout
-- is for touch screens only. A PC (it has a keyboard) always gets the PC layout, however
-- small its window. Phones, tablets and Studio's phone emulator have touch and no keyboard.
-- Config.UI.PhoneLayout: "Auto" (this rule), "Always" or "Never" (for testing).
function UiKit.touchScreen(): boolean
	local mode = Config.UI and Config.UI.PhoneLayout or "Auto"
	if mode == "Always" then
		return true
	elseif mode == "Never" then
		return false
	end
	local ok, uis = pcall(function()
		return game:GetService("UserInputService")
	end)
	if not ok or not uis then
		return false
	end
	return uis.TouchEnabled == true and uis.KeyboardEnabled ~= true
end

-- The phone layout? A touch screen shorter than Config.PopupArt.ShortHeight.
function UiKit.shortScreen(screenY: number): boolean
	return screenY < Config.PopupArt.ShortHeight and UiKit.touchScreen()
end

-- Phone layout fix (2026-11-18). Where the menu tiles go on a screen this tall:
-- (short screen?, tile scale, top of the first tile). On a short screen the two
-- tiles in a column must end above the money/zone lines, which sit just above
-- the thumbstick (Config.HotbarArt.ShortHudBottom).
function UiKit.navLayout(screenY: number): (boolean, number, number)
	local P = Config.ProgressArt
	if not UiKit.shortScreen(screenY) then
		return false, 1, P.NavTop
	end
	local room = screenY - P.NavShortTop - Config.HotbarArt.ShortHudBottom - P.PhoneStatsHeight - P.PhoneStatsGap
	local k = math.clamp(room / (2 * P.NavHeight + P.NavGap), P.NavMinScale, P.NavShortScale)
	return true, k, P.NavShortTop
end

-- Shrink a button for a phone. Roblox uses only ONE UIScale per object, so a
-- second one fights the press bounce and is ignored at random (that left most
-- tiles full size on phones). This reuses the press UIScale when there is one.
function UiKit.fitScale(b: GuiObject, k: number)
	b:SetAttribute("FitScale", k)
	local s = b:FindFirstChild("PressScale") or b:FindFirstChild("FitScale")
	if not s then
		s = Instance.new("UIScale")
		;(s :: UIScale).Name = "FitScale"
		;(s :: UIScale).Parent = b
	end
	;(s :: UIScale).Scale = k
end

-- One of the four glossy menu tiles: big icon, one short word under it.
-- Rows 1-2 sit on the left edge, rows 3-4 on the right edge.
function UiKit.navigation(button: GuiObject, row: number)
	local P = Config.ProgressArt
	local gui = button.Parent :: ScreenGui
	button.Size = UDim2.fromOffset(P.NavWidth, P.NavHeight)
	if P.NavColors and P.NavColors[row] then
		button.BackgroundColor3 = P.NavColors[row]
	end
	UiKit.studs(button, Config.UI.ButtonStudSpacing)
	for _, d in button:GetChildren() do
		if d:IsA("UICorner") then d.CornerRadius = UDim.new(0, P.NavRadius) end
		-- an older drawn icon (e.g. the sprout frame) gives way to the new one
		if d:IsA("Frame") and d.Name ~= "LowerEdge" and d.Name ~= "Gloss" and d.Name ~= "StudPattern" then d.Visible = false end
	end
	local edge = button:FindFirstChild("LowerEdge")
	if edge then
		for _, c in edge:GetDescendants() do if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, P.NavRadius) end end
		local ec = edge:FindFirstChildOfClass("UICorner")
		if ec then ec.CornerRadius = UDim.new(0, P.NavRadius) end
	end
	local caption: TextLabel? = button:FindFirstChild("Label") :: TextLabel?
	if not caption then
		for _, d in button:GetChildren() do
			if d:IsA("TextLabel") then caption = d break end
		end
	end
	if caption then
		caption.Text = if P.NavNames then P.NavNames[row] else caption.Text
		caption.AnchorPoint = Vector2.new(0.5, 1)
		caption.Position = UDim2.new(0.5, 0, 1, -Config.UI.ButtonDepth - 3)
		caption.Size = UDim2.new(1, -6, 0, 20)
		local s = caption:FindFirstChildOfClass("UIStroke")
		if s then s.Thickness = 2.5 end
	end
	if not button:FindFirstChild("Icon") then
		UiKit.navIcon(button, row)
	end
	local function layout()
		local _, k, top0 = UiKit.navLayout(gui.AbsoluteSize.Y)
		UiKit.fitScale(button, k)
		local right = row >= 3
		local slot = (row - 1) % 2
		local top = top0 + slot * (P.NavHeight + P.NavGap) * k
		button.AnchorPoint = Vector2.new(if right then 1 else 0, 0)
		button.Position = UDim2.new(if right then 1 else 0, if right then -P.NavMargin else P.NavMargin, 0, top)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

return UiKit
