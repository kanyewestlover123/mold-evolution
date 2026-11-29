--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)
local colors = Theme.colors

local Ui = {}
Ui.colors = colors
Ui.block = Theme.block
Ui.rarity = Theme.rarity

local canvas: Frame? = nil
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

function Ui.panel(id: string, pos: UDim2, size: UDim2, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.Name = id
	frame.Position = pos
	frame.Size = size
	Theme.block(frame, palette[id] or colors.panel, id ~= "ui_enemy_bar")
	frame.Parent = parent or Ui.root()
	return frame
end

function Ui.screen(id: string, pos: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = id
	frame.Position = pos
	frame.Size = size
	frame.ZIndex = 10
	frame.Active = true
	Theme.block(frame, colors.panel, false, 16)
	local header = Ui.panel(id, UDim2.fromOffset(12, 10), UDim2.new(1, -62, 0, 43), frame)
	header.Name = "Header"
	header.ZIndex = 0
	frame.Parent = Ui.root()
	return frame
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
	Theme.block(button, tint, true)
	local label =
		Ui.text(button, "Caption", text, UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, -5), 20)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
end

function Ui.pop(object: GuiObject)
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
	return (if i == 1 then string.format("%d", math.floor(n)) else string.format("%.1f", n))
		.. units[i]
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
