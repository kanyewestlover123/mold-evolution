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
Ui.rarity = Theme.rarity
Ui.short = Format.short

local canvas: Frame? = nil
-- Panel face (Ui.panel) or menu accent bar (Ui.screen) when the ID has no
-- designed shell yet. Keys are ui_* manifest IDs, plus ReadyBadge (not art).
local palette: { [string]: Color3 } = {
	ReadyBadge = colors.red,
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

--- A menu that opens above the HUD. The designed shell for `id` if it has
--- landed; otherwise a navy face with one outline and a thin bar in the menu's
--- accent colour under the title (the caller adds the title at the top).
function Ui.screen(id: string, pos: UDim2, size: UDim2): Frame
	local frame = shell(id, pos, size)
	if not frame then
		local block = Instance.new("Frame")
		block.Name = id
		block.Position = pos
		block.Size = size
		Theme.block(block, colors.navy, 16)
		local accent = Instance.new("Frame")
		accent.Name = "Accent"
		accent.Position = UDim2.fromOffset(20, 54)
		accent.Size = UDim2.new(1, -40, 0, 4)
		accent.BackgroundColor3 = palette[id] or colors.green
		accent.BorderSizePixel = 0
		Theme.corner(accent, 2)
		accent.Parent = block
		frame = block
	end
	local out = frame :: Frame
	out.ZIndex = 10
	out.Active = true
	out.Parent = Ui.root()
	return out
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
	local tint = color or (if name == "Close" or name == "Leave" then colors.red else colors.green)
	Theme.block(button, tint)
	local label =
		Ui.text(button, "Caption", text, UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, -5), 20)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	if name == "Close" then
		-- Every menu's close button: same size (a full touch target), same corner.
		button.Size = UDim2.fromOffset(44, 44)
		button.Position = UDim2.new(1, -54, 0, 8)
	end
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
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
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
	label.Position = UDim2.new(0.5, 0, 0, 66)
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
	local scale = Instance.new("UIScale")
	scale.Scale = 0.85
	scale.Parent = object
	local tween =
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 })
	tween.Completed:Once(function()
		scale:Destroy()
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
