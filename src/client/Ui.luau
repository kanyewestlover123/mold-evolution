--!strict
-- Ui: builders for every screen (panels, menus, text, buttons, bars, lists)
-- and the box-free feedback text (announce, notice). Placeholder styling until
-- the friend's ui_* assets land.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Format = require(Shared.Format)
local Theme = require(script.Parent.Theme)
local colors = Theme.colors

local Ui = {}
Ui.colors = colors
Ui.card = Theme.card
Ui.block = Theme.block
Ui.rarity = Theme.rarity
Ui.short = Format.short

local canvas: Frame? = nil
local openScreens: { [Frame]: boolean } = {}
local screenShade: Frame? = nil
-- Panel face (Ui.panel) or menu title bar (Ui.screen) colour when the built-in
-- look is used. Keys are ui_* manifest IDs.
local palette: { [string]: Color3 } = {
	ui_xp_level = colors.navy,
	ui_vip_badge = colors.yellow,
	ui_health_bar = colors.navy,
	ui_enemy_bar = colors.red,
	ui_egg_hatch = colors.yellow,
	ui_inventory = colors.green,
	ui_store = colors.yellow,
	ui_fuse = colors.orange,
	ui_rebirth = colors.blue,
	ui_portal_recommended = colors.blue,
	ui_teleport = colors.pink,
}

function Ui.root(): Frame
	if canvas then
		return canvas
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoldUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local area = Instance.new("Frame")
	area.Name = "SafeArea"
	area.Size = UDim2.fromScale(1, 1)
	area.BackgroundTransparency = 1
	area.Parent = gui

	local frame = Instance.new("Frame")
	frame.Name = "Canvas"
	frame.BackgroundTransparency = 1
	frame.Parent = area
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local function layout()
		local size = area.AbsoluteSize
		local factor = math.clamp(math.min(size.X / 844, size.Y / 390), 0.25, 1.65)
		scale.Scale = factor
		frame.Size = UDim2.fromOffset(size.X / factor, size.Y / factor)
	end
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	canvas = frame
	return frame
end

-- The friend's designed shell for a ui_* ID (assets/ui), placed and sized by
-- the code, or nil while only the placeholder exists. A shell is a clear
-- Frame: its `Back` layer (ZIndex 0) draws behind the labels, bars and buttons
-- the code adds (ZIndex 1), its `Front` badges (ZIndex 2) sit on top, and its
-- `Juice` LocalScript animates it once it is in the PlayerGui.
local function shell(id: string, pos: UDim2, size: UDim2): Frame?
	if not Assets.isReal(id) then
		return nil
	end
	local inst = Assets.ui(id)
	if not inst:IsA("Frame") then
		warn(`[Ui] {id} is a {inst.ClassName}, expected a Frame shell; using the built-in look`)
		inst:Destroy()
		return nil
	end
	inst.Name = id
	inst.Position = pos
	inst.Size = size
	return inst
end

--- A HUD panel: the designed shell for `id` if it has landed, else a plain
--- block in the palette colour.
function Ui.panel(id: string, pos: UDim2, size: UDim2, parent: Instance?): Frame
	local frame = shell(id, pos, size)
	if not frame then
		local block = Instance.new("Frame")
		block.Name = id
		block.Position = pos
		block.Size = size
		Theme.block(block, palette[id] or colors.panel)
		frame = block
	end
	local out = frame :: Frame
	out.Parent = parent or Ui.root()
	return out
end

-- Native layout of the panel and phead components in design/Mold Evolution UI.html.
function Ui.screen(id: string, pos: UDim2, size: UDim2): Frame
	local block = Instance.new("Frame")
	block.Name = id
	block.Position = pos
	block.Size = size
	block.BackgroundColor3 = colors.body
	block.BorderSizePixel = 0
	Theme.corner(block, 16)
	Theme.stroke(block, colors.ink, 4)
	Theme.studs(block, 24, 0.94)

	local accent = palette[id] or colors.green
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, Theme.HEADER)
	header.BackgroundColor3 = accent
	header.BorderSizePixel = 0
	header.ZIndex = 0
	Theme.corner(header, 16)
	-- Square off the header's bottom corners where it meets the body.
	local base = Instance.new("Frame")
	base.Name = "Base"
	base.Position = UDim2.new(0, 0, 1, -18)
	base.Size = UDim2.new(1, 0, 0, 18)
	base.BackgroundColor3 = accent
	base.BorderSizePixel = 0
	base.ZIndex = 0
	base.Parent = header
	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.Position = UDim2.new(0, 0, 1, -6)
	lip.Size = UDim2.new(1, 0, 0, 6)
	lip.BackgroundColor3 = accent:Lerp(colors.ink, 0.35)
	lip.BorderSizePixel = 0
	lip.ZIndex = 0
	lip.Parent = header
	local line = Instance.new("Frame")
	line.Name = "Line"
	line.Position = UDim2.fromScale(0, 1)
	line.Size = UDim2.new(1, 0, 0, Theme.STROKE)
	line.BackgroundColor3 = colors.ink
	line.BorderSizePixel = 0
	line.ZIndex = 0
	line.Parent = header
	Theme.studs(header, 24, 0.72)
	Theme.shine(header, 16)
	header.Parent = block
	local root = Ui.root()
	local shade = screenShade
	if not shade then
		shade = Instance.new("Frame")
		shade.Name = "MenuShade"
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundColor3 = colors.ink
		shade.BackgroundTransparency = 0.46
		shade.BorderSizePixel = 0
		shade.ZIndex = 9
		shade.Active = true
		shade.Visible = false
		shade.Parent = root
		screenShade = shade
	end
	local backdrop = shade
	block.ZIndex = 10
	block.Active = true
	block.Visible = false
	block.Parent = root
	block:GetPropertyChangedSignal("Visible"):Connect(function()
		openScreens[block] = if block.Visible then true else nil
		backdrop.Visible = next(openScreens) ~= nil
	end)
	return block
end

function Ui.text(
	parent: Instance,
	name: string,
	text: string,
	pos: UDim2,
	size: UDim2,
	maxSize: number?
): TextLabel
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("TextLabel") then
		existing.Text = text
		return existing
	end
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = pos
	label.Size = size
	label.BackgroundTransparency = 1
	label.Text = text
	Theme.type(label, maxSize or 22)
	label.Parent = parent
	return label
end

--- A menu's title: big, left-aligned in the title bar, stopping short of the
--- X. `left` moves it right of anything else in the bar (inventory tabs).
--- Calling it again updates the text.
function Ui.title(panel: Instance, text: string, left: number?): TextLabel
	local x = left or 22
	local label = Ui.text(
		panel,
		"Title",
		text,
		UDim2.fromOffset(x, 9),
		UDim2.new(1, -x - 62, 0, Theme.HEADER - 20),
		32
	)
	label.TextXAlignment = Enum.TextXAlignment.Left
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 3
	end
	return label
end

--- An icon from Theme.icons by key: the friend's art for its manifest ID when
--- installed, else the built-in pixel art.
function Ui.icon(parent: Instance, key: string, pos: UDim2, size: UDim2): GuiObject
	local icon = Theme.icons[key]
	assert(icon, `Ui.icon: no Theme.icons entry {key}`)
	local out: GuiObject
	if Assets.isReal(icon.id) then
		out = Assets.ui(icon.id)
	else
		local pixels = Instance.new("Frame")
		pixels.BackgroundTransparency = 1
		local art = Instance.new("Frame")
		art.BackgroundTransparency = 1
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(0.85, 0.9)
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 9 / #icon.pixels
		aspect.Parent = art
		art.Parent = pixels
		for y, row in icon.pixels do
			for x = 1, #row do
				if string.sub(row, x, x) == "#" then
					local cell = Instance.new("Frame")
					cell.Position = UDim2.fromScale((x - 1) / 9, (y - 1) / #icon.pixels)
					cell.Size = UDim2.fromScale(1 / 9, 1 / #icon.pixels)
					cell.BorderSizePixel = 0
					cell.BackgroundColor3 = if icon.gold then colors.yellow else colors.text
					cell.Parent = art
				end
			end
		end
		out = pixels
	end
	out.Name = "Icon"
	out.Position = pos
	out.Size = size
	out.Parent = parent
	return out
end

function Ui.button(
	parent: Instance,
	name: string,
	text: string,
	pos: UDim2,
	size: UDim2,
	onClick: () -> (),
	color: Color3?
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = pos
	button.Size = size
	button.TextTransparency = 1
	button.Text = text
	button.AutoButtonColor = true
	Theme.block(button, color or colors.green)
	local label =
		Ui.text(button, "Caption", text, UDim2.fromOffset(5, 1), UDim2.new(1, -10, 1, -7), 22)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	Theme.press(button)
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
end

--- Every menu's red X: the same full touch target in the same corner,
--- centred in the title bar.
function Ui.close(panel: Instance, onClick: () -> ()): TextButton
	local button = Ui.button(
		panel,
		"Close",
		"X",
		UDim2.new(1, -48, 0, 5),
		UDim2.fromOffset(44, 44),
		onClick,
		colors.red
	)
	local caption = button:FindFirstChild("Caption")
	local constraint = caption and caption:FindFirstChildOfClass("UITextSizeConstraint")
	if constraint then
		constraint.MaxTextSize = 30
	end
	return button
end

--- A square HUD menu tile like the reference's left-side buttons: a big icon
--- (`icon` is a Theme.icons key) with its name across the bottom.
function Ui.tile(
	parent: Instance,
	name: string,
	text: string,
	icon: string,
	color: Color3,
	onClick: () -> ()
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = true
	Theme.block(button, color, 14)
	Ui.icon(button, icon, UDim2.fromScale(0.1, 0.06), UDim2.fromScale(0.8, 0.58))
	local caption =
		Ui.text(button, "Caption", text, UDim2.new(0, 2, 1, -27), UDim2.new(1, -4, 0, 22), 17)
	caption.ZIndex = 2
	Theme.press(button)
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
end

--- A red "!" alert that hangs off a button's top-right corner and bobs.
function Ui.badge(parent: GuiObject): Frame
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -4, 0, 4)
	badge.Size = UDim2.fromOffset(26, 26)
	badge.BackgroundColor3 = colors.red
	badge.ZIndex = 3
	Theme.corner(badge, 13)
	Theme.stroke(badge, colors.ink, 2.5)
	local mark = Ui.text(badge, "Alert", "!", UDim2.fromOffset(0, 1), UDim2.fromScale(1, 1), 20)
	mark.ZIndex = 3
	local scale = Instance.new("UIScale")
	scale.Parent = badge
	TweenService:Create(
		scale,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.18 }
	):Play()
	badge.Parent = parent
	return badge
end

local function floatingLabel(name: string, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.ZIndex = 30
	Theme.type(label, maxSize)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = if maxSize >= 30 then 3 else 2
	end
	label.Parent = Ui.root()
	return label
end

local announceTitle: TextLabel? = nil
local announceDetail: TextLabel? = nil
local announceVersion = 0

--- Moment-to-moment feedback: big outlined text, no box, so the world stays
--- visible. Pops in, holds, then rises and fades. A new one replaces the old.
function Ui.brickBurst(parent: GuiObject, position: UDim2, shades: { Color3 }, count: number)
	local random = Random.new()
	for i = 1, count do
		local bit = Instance.new("Frame")
		bit.Name = "SporeBit"
		local size = random:NextInteger(7, 13)
		bit.Size = UDim2.fromOffset(size, size)
		bit.AnchorPoint = Vector2.new(0.5, 0.5)
		bit.Position = position
		bit.BorderSizePixel = 0
		bit.BackgroundColor3 = shades[(i - 1) % #shades + 1]
		Theme.corner(bit, 2)
		local outline = Theme.stroke(bit, colors.ink, 1)
		bit.ZIndex = parent.ZIndex + 1
		bit.Parent = parent
		local angle = 2 * math.pi * i / count
		local travel = random:NextInteger(68, 130)
		local duration = TweenInfo.new(random:NextNumber(0.55, 0.85), Enum.EasingStyle.Quart)
		local tween = TweenService:Create(bit, duration, {
			Position = position
				+ UDim2.fromOffset(math.cos(angle) * travel, math.sin(angle) * travel - 48),
			BackgroundTransparency = 1,
			Rotation = random:NextInteger(-190, 190),
			Size = UDim2.fromOffset(3, 3),
		})
		TweenService:Create(outline, duration, { Transparency = 1 }):Play()
		tween.Completed:Once(function()
			bit:Destroy()
		end)
		tween:Play()
	end
end

function Ui.announce(title: string, detail: string?, color: Color3?, seconds: number?)
	local t = announceTitle or floatingLabel("Announce", 44)
	local d = announceDetail or floatingLabel("AnnounceDetail", 24)
	announceTitle, announceDetail = t, d
	announceVersion += 1
	local version = announceVersion
	t.Size = UDim2.fromOffset(620, 54)
	d.Size = UDim2.fromOffset(620, 30)
	-- Below the objective / guide line (y 92) and above the character.
	t.Position = UDim2.fromScale(0.5, 0.38)
	d.Position = UDim2.new(0.5, 0, 0.38, 40)
	t.Text = title
	t.TextColor3 = color or colors.text
	d.Text = detail or ""
	d.TextColor3 = colors.yellow
	for _, label in { t, d } do
		label.TextTransparency = 0
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 0
		end
	end
	local scale = t:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = 0.55
	scale.Parent = t
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Quart), { Scale = 1 }):Play()
	task.delay(seconds or 1.6, function()
		if version ~= announceVersion then
			return
		end
		local fade = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, label in { t, d } do
			TweenService:Create(label, fade, {
				TextTransparency = 1,
				Position = label.Position - UDim2.fromOffset(0, 14),
			}):Play()
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
			end
		end
	end)
end

local noticeLabel: TextLabel? = nil
local noticeVersion = 0

--- A short status line under the XP bar (server messages). No box.
function Ui.notice(text: string, color: Color3?, seconds: number?)
	local label = noticeLabel or floatingLabel("Notice", 21)
	noticeLabel = label
	noticeVersion += 1
	local version = noticeVersion
	label.Size = UDim2.fromOffset(560, 28)
	label.Position = UDim2.new(0.5, 0, 0, 148)
	label.Text = text
	label.TextColor3 = color or colors.text
	label.TextTransparency = 0
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 0
	end
	task.delay(seconds or 2.6, function()
		if version ~= noticeVersion then
			return
		end
		local fade = TweenInfo.new(0.35)
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		end
	end)
end

function Ui.pop(object: GuiObject)
	if object:GetAttribute("Pop") == true then
		return -- a designed shell that plays its own pop-in (Juice)
	end
	-- Roblox honours one UIScale per object, so reuse one the object already
	-- has (the hatch reveal's, or our own from a pop still playing).
	local scale = object:FindFirstChildOfClass("UIScale")
	local base = 1
	if not scale then
		local created = Instance.new("UIScale")
		created.Name = "Pop"
		created.Parent = object
		scale = created
	elseif scale.Name ~= "Pop" then
		base = scale.Scale
	end
	local pop = scale :: UIScale
	pop.Scale = base * 0.85
	local tween =
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Quart), { Scale = base })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and pop.Name == "Pop" then
			pop:Destroy()
		end
	end)
	tween:Play()
end

function Ui.bar(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3): Frame
	local bg = Instance.new("Frame")
	bg.Name = name
	bg.Position = pos
	bg.Size = size
	bg.BackgroundColor3 = colors.well
	bg.BorderSizePixel = 0
	Theme.corner(bg, 7)
	bg.Parent = parent

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	Theme.corner(fill, 7)
	fill.Parent = bg
	return fill
end

function Ui.list(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = pos
	list.Size = size
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = colors.muted
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	-- Room for the cards' outlines: a ScrollingFrame clips at its edge.
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = list
	list.Parent = parent
	return list
end

function Ui.clearList(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if not child:IsA("UIGridStyleLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

function Ui.preview(parent: Instance, id: string, position: UDim2, size: UDim2): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Preview"
	viewport.BackgroundTransparency = 1
	viewport.Position = position
	viewport.Size = size
	viewport.Ambient = Color3.fromRGB(175, 175, 175)
	viewport.LightColor = Color3.fromRGB(255, 248, 224)

	local model = Assets.get(id)
	for _, child in model:GetDescendants() do
		if child:IsA("BillboardGui") or child:IsA("ProximityPrompt") then
			child:Destroy()
		end
	end
	local center, bounds = model:GetBoundingBox()
	local distance = math.max(bounds.X, bounds.Y, bounds.Z, 0.1) * 1.65
	local camera = Instance.new("Camera")
	camera.FieldOfView = 43
	camera.CFrame = CFrame.lookAt(
		center.Position + Vector3.new(0.35, 0.23, -1).Unit * distance,
		center.Position
	)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	model.Parent = viewport
	viewport.Parent = parent
	return viewport
end

return Ui
