--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)
local colors = Theme.colors

local Ui = {}
Ui.colors = colors
Ui.block = Theme.block
Ui.well = Theme.well
Ui.rarity = Theme.rarity
Ui.stripes = Theme.stripes
Ui.layer = Theme.layer
Ui.rainbow = Theme.rainbow

local canvas: Frame? = nil
local shade: Frame
local screens: { Frame } = {}
local cinematic = false
local previousTouchControls: boolean?
local palette: { [string]: Color3 } = {
	ui_is_display = colors.green,
	ui_coins = colors.yellow,
	ui_xp_level = colors.blue,
	ui_boosts = colors.blue,
	ui_vip_badge = colors.yellow,
	ui_health_bar = colors.red,
	ui_enemy_bar = colors.red,
	ui_disinfected = colors.red,
	ui_zone_cleared = colors.green,
	ui_reveal_legendary = colors.orange,
	ui_reveal_secret = Theme.rarity("Secret"),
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
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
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
		local factor = math.min(size.X / 844, size.Y / 390, 1.65)
		if factor <= 0 then
			return
		end
		scale.Scale = factor
		frame.Size = UDim2.fromOffset(size.X / factor, size.Y / factor)
	end
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	canvas = frame
	shade = Theme.layer(frame, "MenuShade", UDim2.new(), UDim2.fromScale(1, 1))
	shade.BackgroundColor3 = colors.ink
	shade.BackgroundTransparency = 0.55
	shade.ZIndex = 8
	shade.Visible = false
	return frame
end

function Ui.panel(id: string, pos: UDim2, size: UDim2, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.Name = id
	frame.Position = pos
	frame.Size = size
	Theme.block(frame, palette[id] or colors.panel, id ~= "ui_enemy_bar")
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

function Ui.screen(id: string, pos: UDim2, size: UDim2, defaultStyle: boolean?): Frame
	local frame = Theme.layer(Ui.root(), id, pos, size)
	frame.Visible = false
	frame.BackgroundColor3 = colors.panel
	frame.BackgroundTransparency = 0
	frame.ZIndex = 10
	frame.Active = true
	if defaultStyle ~= false then
		Theme.block(frame, colors.panel, false, 19)
		Theme.studs(frame, true)
		local header = Ui.panel(id, UDim2.new(), UDim2.new(1, 0, 0, 57), frame)
		header.Name = "Header"
		header.ZIndex = 0
	end
	table.insert(screens, frame)
	frame:GetPropertyChangedSignal("Visible"):Connect(syncShade)
	return frame
end

function Ui.heading(parent: Frame, text: string, close: () -> ()): TextLabel
	local title =
		Ui.text(parent, "Title", text, UDim2.fromOffset(22, 4), UDim2.new(1, -97, 0, 45), 34)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local button = Ui.button(
		parent,
		"Close",
		"×",
		UDim2.new(1, -50, 0, -8),
		UDim2.fromOffset(52, 50),
		close,
		colors.red,
		31
	)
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
	local label = Ui.text(
		button,
		"Caption",
		text,
		UDim2.fromOffset(4, 0),
		UDim2.new(1, -8, 1, -5),
		maxSize or 21
	)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local hovered, selected, pressed = false, false, false
	local motion: Tween?
	local function refresh()
		local enabled = button.Interactable
		local base = if button:GetAttribute("Rainbow") then Color3.new(1, 1, 1) else tint
		button.BackgroundColor3 = if not enabled
			then base:Lerp(colors.well, 0.72)
			elseif pressed then base:Lerp(colors.ink, 0.11)
			elseif hovered or selected then base:Lerp(colors.text, 0.14)
			else base
		label.TextColor3 = if enabled then colors.text else colors.muted
		if motion then
			motion:Cancel()
		end
		motion = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			Scale = if enabled and pressed
				then 0.94
				elseif enabled and (hovered or selected) then 1.025
				else 1,
		})
		motion:Play()
	end
	button.MouseEnter:Connect(function()
		hovered = true
		refresh()
	end)
	button.MouseLeave:Connect(function()
		hovered, pressed = false, false
		refresh()
	end)
	button.SelectionGained:Connect(function()
		selected = true
		refresh()
	end)
	button.SelectionLost:Connect(function()
		selected, pressed = false, false
		refresh()
	end)
	button.MouseButton1Down:Connect(function()
		pressed = true
		refresh()
	end)
	button.MouseButton1Up:Connect(function()
		pressed = false
		refresh()
	end)
	button:GetPropertyChangedSignal("Interactable"):Connect(refresh)
	button.Parent = parent
	button.Activated:Connect(onClick)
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

local brickIcons: { [string]: boolean } = {
	store = true,
	spores = true,
	infection = true,
	coin = true,
	coinBoost = true,
	rebirth = true,
	autoHatch = true,
	teleport = true,
	vip = true,
	trainingBoost = true,
	slotFill = true,
	hatch3x = true,
}

local function blockIcon(
	parent: Instance,
	name: string,
	pos: UDim2,
	size: UDim2,
	tint: Color3
): Frame?
	if not brickIcons[name] then
		return nil
	end
	local icon = Theme.layer(parent, name, pos, size)
	local function piece(
		label: string,
		x: number,
		y: number,
		w: number,
		h: number,
		fill: Color3,
		radius: number,
		outline: boolean?
	)
		local part = Theme.layer(icon, label, UDim2.fromScale(x, y), UDim2.fromScale(w, h))
		part.BackgroundTransparency = 0
		part.BackgroundColor3 = fill
		Theme.corner(part, radius)
		if outline ~= false then
			Theme.stroke(part, colors.ink, 2)
		end
		return part
	end
	if name == "store" then
		local terracotta = Color3.fromHex("D95849")
		local cream = Color3.fromHex("FFF0BE")
		piece("Shop", 0.15, 0.30, 0.7, 0.57, cream, 3)
		piece("Door", 0.58, 0.52, 0.17, 0.35, Color3.fromHex("633947"), 1)
		piece("Window", 0.26, 0.55, 0.22, 0.19, Color3.fromHex("65C6CE"), 1)
		piece("Awning", 0.06, 0.17, 0.88, 0.27, terracotta, 3)
		for i = 0, 1 do
			piece("AwningStripe", 0.248 + i * 0.345, 0.18, 0.15, 0.25, cream, 1, false)
		end
		piece("Sill", 0.09, 0.85, 0.82, 0.08, Color3.fromHex("E69453"), 1)
	elseif name == "spores" then
		local cream = Color3.fromHex("FFF0BE")
		piece("SmallStem", 0.69, 0.58, 0.13, 0.27, cream, 2)
		piece("SmallCap", 0.58, 0.43, 0.36, 0.22, Color3.fromHex("C17AFF"), 4)
		piece("Stem", 0.27, 0.44, 0.21, 0.44, cream, 3)
		piece("Cap", 0.08, 0.25, 0.62, 0.29, Color3.fromHex("37A679"), 5)
		piece("Crest", 0.17, 0.17, 0.43, 0.23, Color3.fromHex("37A679"), 4)
		piece("Spore", 0.30, 0.26, 0.13, 0.11, Color3.fromHex("E7F78A"), 1, false)
	elseif name == "infection" then
		piece("Cluster", 0.14, 0.28, 0.65, 0.59, tint, 7)
		piece("Stud", 0.27, 0.22, 0.19, 0.19, tint:Lerp(colors.text, 0.35), 4)
		piece("Stud", 0.58, 0.49, 0.28, 0.25, tint:Lerp(colors.text, 0.19), 4)
	elseif name == "vip" then
		piece("Base", 0.14, 0.45, 0.72, 0.32, colors.gold, 5)
		for i = 0, 2 do
			local height = if i == 1 then 0.56 else 0.4
			piece("Point", 0.15 + i * 0.25, 0.69 - height, 0.2, height, colors.yellow, 4)
		end
		piece("Gem", 0.43, 0.5, 0.14, 0.16, colors.blue, 3)
	elseif name == "rebirth" then
		local ice = Color3.fromHex("D7FFFC")
		piece("Ring", 0.12, 0.15, 0.73, 0.72, Color3.fromHex("2369A7"), 99)
		piece("Core", 0.29, 0.31, 0.41, 0.40, Color3.fromHex("214B78"), 99)
		piece("ArrowStem", 0.43, 0.35, 0.14, 0.44, ice, 2, false)
		piece("ArrowLeft", 0.33, 0.29, 0.13, 0.29, ice, 2, false).Rotation = 45
		piece("ArrowRight", 0.54, 0.29, 0.13, 0.29, ice, 2, false).Rotation = -45
		piece("Spark", 0.78, 0.15, 0.14, 0.13, colors.yellow, 1).Rotation = 45
	elseif name == "teleport" then
		piece("Arch", 0.20, 0.12, 0.62, 0.71, Color3.fromHex("633F90"), 10)
		piece("Gate", 0.33, 0.24, 0.36, 0.53, Color3.fromHex("C38BFF"), 6)
		piece("Step", 0.12, 0.75, 0.76, 0.13, Color3.fromHex("FFE3F3"), 2)
	elseif name == "autoHatch" then
		piece("Egg", 0.18, 0.12, 0.49, 0.73, Color3.fromHex("F6BBFF"), 15)
		piece("Crack", 0.22, 0.45, 0.26, 0.06, colors.ink, 1, false).Rotation = 22
		piece("Loop", 0.49, 0.50, 0.39, 0.36, colors.blue, 10)
		piece("LoopCore", 0.59, 0.57, 0.17, 0.17, colors.ink, 10)
		piece("Pointer", 0.67, 0.43, 0.19, 0.18, colors.yellow, 2).Rotation = 35
	elseif name == "trainingBoost" then
		piece("Bolt", 0.45, 0.11, 0.23, 0.54, colors.yellow, 4).Rotation = 31
		piece("Bolt", 0.32, 0.45, 0.23, 0.44, colors.yellow, 4).Rotation = 31
	elseif name == "slotFill" then
		piece("Slot", 0.14, 0.16, 0.72, 0.67, colors.text, 8)
		piece("Cross", 0.42, 0.29, 0.16, 0.4, colors.pink, 4)
		piece("Cross", 0.28, 0.42, 0.44, 0.14, colors.pink, 4)
	elseif name == "hatch3x" then
		piece("Egg", 0.06, 0.32, 0.34, 0.42, colors.yellow, 14).Rotation = -11
		piece("Egg", 0.6, 0.32, 0.34, 0.42, colors.pink, 14).Rotation = 11
		piece("Egg", 0.29, 0.13, 0.42, 0.66, colors.text, 14)
	else
		piece("Rim", 0.15, 0.1, 0.7, 0.8, colors.gold, 20)
		piece("Face", 0.25, 0.19, 0.5, 0.57, colors.yellow, 20)
		piece("Mark", 0.45, 0.34, 0.1, 0.27, colors.yellow:Lerp(colors.text, 0.6), 2)
	end
	return icon
end

-- A shipped icon can replace each prototype glyph under the same name.
function Ui.icon(
	parent: Instance,
	name: string,
	glyph: string,
	pos: UDim2,
	size: UDim2,
	tint: Color3?,
	maxSize: number?
): GuiObject
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local category = assets and assets:FindFirstChild("ui")
	local art = category and category:FindFirstChild("ui_icon_" .. name)
	if art and art:IsA("ImageLabel") and art.Image ~= "" then
		local icon = art:Clone()
		icon.Name = name
		icon.Position = pos
		icon.Size = size
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = parent
		return icon
	end
	local geometry = blockIcon(parent, name, pos, size, tint or colors.text)
	if geometry then
		return geometry
	end
	local label = Ui.text(parent, name, glyph, pos, size, maxSize or 32)
	label.TextColor3 = tint or colors.text
	return label
end

function Ui.bar(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3): Frame
	local bg = Instance.new("Frame")
	bg.Name = name
	bg.Position = pos
	bg.Size = size
	bg.BackgroundColor3 = colors.track
	bg.BorderSizePixel = 0
	Theme.corner(bg, 8)
	Theme.stroke(bg, colors.ink, 2.5)
	bg.ClipsDescendants = true
	bg.Parent = parent

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	Theme.corner(fill, 7)
	local bevel = Instance.new("UIGradient")
	bevel.Rotation = 90
	bevel.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.74, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.76, Color3.fromRGB(178, 178, 178)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(178, 178, 178)),
	})
	bevel.Parent = fill
	fill.Parent = bg
	if name ~= "Bar" or size.Y.Offset >= 24 then
		Theme.studs(fill)
	end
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

function Ui.short(n: number): string
	local units = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while math.abs(n) >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	return (
		if i == 1 and n % 1 == 0
			then string.format("%d", n)
			else string.format("%.1f", n):gsub("%.0$", "")
	) .. units[i]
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
