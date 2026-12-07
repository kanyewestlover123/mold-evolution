--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)
local Format = require(ReplicatedStorage:WaitForChild("Shared").Format)

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)
local StudMotion = require(script.Parent.StudMotion)
local StudUi = require(ReplicatedStorage:WaitForChild("Shared").Config.StudUi)
local StudStyle = require(ReplicatedStorage:WaitForChild("Shared").StudStyle)
local UiIcons = require(ReplicatedStorage:WaitForChild("Shared").Config.UiIcons)
local colors = Theme.colors

local Ui = {}
Ui.colors = colors
Ui.block = Theme.block
Ui.well = Theme.well
Ui.rarity = Theme.rarity
Ui.stripes = Theme.stripes
Ui.layer = Theme.layer
Ui.rainbow = Theme.rainbow
Ui.plate = Theme.plate
Ui.setVariant = Theme.setVariant
Ui.rarityVariant = Theme.rarityVariant
Ui.motion = StudMotion

local canvas: Frame? = nil
local menuCanvas: Frame? = nil
local shade: Frame
local screens: { Frame } = {}
local cinematic = false
local previousTouchControls: boolean?
-- Plate variant per manifest UI id (header and HUD plates).
local palette: { [string]: string } = {
	ui_is_display = "Mold",
	ui_coins = "Gold",
	ui_xp_level = "Blue",
	ui_boosts = "Blue",
	ui_vip_badge = "Rainbow",
	ui_health_bar = "Red",
	ui_enemy_bar = "Red",
	ui_disinfected = "Red",
	ui_zone_cleared = "Rainbow",
	ui_reveal_legendary = "Gold",
	ui_reveal_secret = "Rainbow",
	ui_egg_hatch = "Rainbow",
	ui_inventory = "Rainbow",
	ui_store = "Rainbow",
	ui_fuse = "Rainbow",
	ui_rebirth = "Rainbow",
	ui_portal_recommended = "Purple",
	ui_teleport = "Rainbow",
	ui_rewards = "Rainbow",
}

-- One canvas per layer, both laid out on the 844 x 390 design frame. The HUD canvas (what shows
-- before any menu is opened) is drawn StudUi.hudScale smaller; the menu canvas (menus, shade and
-- full-screen overlays) keeps the full design size and draws above the HUD.
local function makeCanvas(area: Frame, name: string, shrink: number, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.ZIndex = order
	frame.Parent = area
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local function layout()
		local size = area.AbsoluteSize
		local factor = math.min(size.X / 844, size.Y / 390, 1.65) * shrink
		if factor <= 0 then
			return
		end
		scale.Scale = factor
		frame.Size = UDim2.fromOffset(size.X / factor, size.Y / factor)
	end
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	return frame
end

local function build()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	local gui = Instance.new("ScreenGui")
	gui.Name = "MoldUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = playerGui

	local area = Instance.new("Frame")
	area.Name = "SafeArea"
	area.Size = UDim2.fromScale(1, 1)
	area.BackgroundTransparency = 1
	area.Parent = gui

	canvas = makeCanvas(area, "Canvas", StudUi.hudScale, 1)
	local menus = makeCanvas(area, "Menus", 1, 2)
	menuCanvas = menus
	-- The canvases sit inside the safe area, so a shade sized to the canvas left
	-- the topbar strip (and any notch margin) undimmed. Overhang every edge.
	shade = Theme.layer(menus, "MenuShade", UDim2.fromScale(-1, -1), UDim2.fromScale(3, 3))
	shade.BackgroundColor3 = colors.ink
	shade.BackgroundTransparency = 0.55
	shade.ZIndex = 8
	shade.Visible = false
end

-- HUD layer: plates, buttons, popups that show before a menu is opened.
function Ui.root(): Frame
	if not canvas then
		build()
	end
	return canvas :: Frame
end

-- Menu layer: menus, the shade behind them and full-screen overlays.
function Ui.menuRoot(): Frame
	if not menuCanvas then
		build()
	end
	return menuCanvas :: Frame
end

function Ui.panel(id: string, pos: UDim2, size: UDim2, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.Name = id
	frame.Position = pos
	frame.Size = size
	local variant = palette[id]
	if variant then
		Theme.plate(frame, variant, id ~= "ui_enemy_bar")
	else
		Theme.block(frame, colors.panel, false)
	end
	frame.Parent = parent or Ui.root()
	return frame
end

local function syncShade()
	local open = false
	local touchModal = cinematic
	for _, screen in screens do
		if screen.Visible then
			open = true
			touchModal = touchModal or screen.Name ~= "ui_portal_recommended"
		end
	end
	shade.Visible = open
	if touchModal and previousTouchControls == nil then
		previousTouchControls = GuiService.TouchControlsEnabled
		GuiService.TouchControlsEnabled = false
	elseif not touchModal and previousTouchControls ~= nil then
		GuiService.TouchControlsEnabled = previousTouchControls
		previousTouchControls = nil
	end
end

function Ui.setCinematic(active: boolean)
	cinematic = active
	syncShade()
end

-- Menu shell from the shop template: dark studded panel, rainbow studded header with a shine,
-- gleaming Press Start 2P title, magenta X plate (Ui.heading).
function Ui.screen(id: string, pos: UDim2, size: UDim2, defaultStyle: boolean?): Frame
	local frame = Theme.layer(Ui.menuRoot(), id, pos, size)
	frame.Visible = false
	frame.ZIndex = 10
	frame.Active = true
	if defaultStyle ~= false then
		Theme.panel(frame, StudUi.panel.radius)
		local header = Ui.layer(frame, "Header", UDim2.new(), UDim2.new(1, -72, 0, 66))
		Theme.plate(header, palette[id] or "Rainbow", true, 6)
		header.ZIndex = 0
	end
	table.insert(screens, frame)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		syncShade()
		if frame.Visible then
			StudMotion.pop(frame, 0.85)
		end
	end)
	return frame
end

-- Title centred on the 66 px header at FigCraft's 46 px (menus with header tabs move it left).
function Ui.heading(parent: Frame, text: string, close: () -> ()): TextLabel
	local title =
		Ui.text(parent, "Title", text, UDim2.fromOffset(12, 20), UDim2.new(1, -96, 0, 26), 46)
	StudMotion.gleam(title, StudUi.motion.gleamSweepTitle)
	local button = Ui.button(
		parent,
		"Close",
		"X",
		UDim2.new(1, -72, 0, 0),
		UDim2.fromOffset(72, 66),
		close,
		colors.pink,
		39
	)
	Theme.setVariant(button, "Magenta")
	button:SetAttribute("BaseVariant", "Magenta")
	button.ZIndex = 3
	return title
end

function Ui.text(
	parent: Instance,
	name: string,
	text: string,
	pos: UDim2,
	size: UDim2,
	maxSize: number?,
	plain: boolean?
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
	Theme.type(label, maxSize or 22, not plain)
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
	color: Color3?,
	maxSize: number?,
	studs: boolean?
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = pos
	button.Size = size
	button.TextTransparency = 1
	button.Text = text
	button.AutoButtonColor = false
	button.Selectable = true
	local tint = color or (if name == "Close" or name == "Leave" then colors.red else colors.green)
	Theme.block(button, tint, studs ~= false)
	button:SetAttribute("BaseVariant", button:GetAttribute("StudVariant"))
	local label = Ui.text(
		button,
		"Caption",
		text,
		UDim2.fromOffset(6, 0),
		UDim2.new(1, -12, 1, -5),
		maxSize or 21
	)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	local function refresh()
		local enabled = button.Interactable
		local base = button:GetAttribute("BaseVariant")
		if button:GetAttribute("Rainbow") then
			base = "Rainbow"
		end
		Theme.setVariant(
			button,
			if enabled then (if typeof(base) == "string" then base else "Lime") else "Disabled"
		)
		label.TextColor3 = if enabled then colors.text else Color3.fromHex("D0D0D0")
	end
	StudMotion.smooth(button)
	button:GetPropertyChangedSignal("Interactable"):Connect(refresh)
	button:GetAttributeChangedSignal("BaseVariant"):Connect(refresh)
	button.Parent = parent
	button.Activated:Connect(function()
		if button.Interactable then
			StudMotion.burst(button)
		end
		onClick()
	end)
	return button
end

function Ui.pop(object: GuiObject)
	local scale = object:FindFirstChild("PopScale")
	if scale then
		return
	end
	local bump = Instance.new("UIScale")
	bump.Name = "PopScale"
	bump.Scale = 0.91
	bump.Parent = object
	local tween =
		TweenService:Create(bump, TweenInfo.new(0.2, Enum.EasingStyle.Quart), { Scale = 1 })
	tween.Completed:Once(function()
		bump:Destroy()
	end)
	tween:Play()
end

-- Icons are images (Config/UiIcons, designed in FigCraft). A designer ImageLabel
-- named ui_icon_<name> in ReplicatedStorage/Assets/ui wins over the config.
local function iconImage(name: string): string?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local category = assets and assets:FindFirstChild("ui")
	local art = category and category:FindFirstChild("ui_icon_" .. name)
	if art and art:IsA("ImageLabel") and art.Image ~= "" then
		return art.Image
	end
	return UiIcons[name]
end

function Ui.icon(
	parent: Instance,
	name: string,
	glyph: string,
	pos: UDim2,
	size: UDim2,
	tint: Color3?,
	maxSize: number?
): GuiObject
	local image = iconImage(name)
	if image then
		local icon = Instance.new("ImageLabel")
		icon.Name = name
		icon.Position = pos
		icon.Size = size
		icon.BackgroundTransparency = 1
		icon.Image = image
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ZIndex = 2
		icon.Parent = parent
		return icon
	end
	local label = Ui.text(parent, name, glyph, pos, size, maxSize or 32)
	label.TextColor3 = tint or colors.text
	return label
end

function Ui.bar(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3): Frame
	return StudStyle.bar(parent, name, pos, size, Theme.variantFor(color))
end

function Ui.list(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = pos
	list.Size = size
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.muted
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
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

-- One number style everywhere (Shared/Format), server signs included.
Ui.short = Format.short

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
	local distance = math.max(bounds.Magnitude, 0.1) * 1.45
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
