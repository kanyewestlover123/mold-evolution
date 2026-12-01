--!strict
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local HudView = {}
local size = UDim2.fromOffset
local color = Ui.colors
local shell = Color3.fromHex("26332D")
local edge = Color3.fromHex("53665A")
local track = Color3.fromHex("15251E")

function HudView.surface(object: GuiObject)
	object.BackgroundColor3 = shell
	object.BackgroundTransparency = 0.06
	object.BorderSizePixel = 0
	Theme.corner(object, 10)
	Theme.stroke(object, edge, 1)
end

function HudView.panel(parent: Instance, name: string, position: UDim2, dimensions: UDim2): Frame
	local panel = Ui.layer(parent, name, position, dimensions)
	HudView.surface(panel)
	return panel
end

function HudView.label(
	parent: Instance,
	name: string,
	value: string,
	position: UDim2,
	dimensions: UDim2,
	maxSize: number,
	tint: Color3?,
	alignment: Enum.TextXAlignment?
): TextLabel
	local label = Ui.text(parent, name, value, position, dimensions, maxSize, true)
	label.TextColor3 = tint or color.text
	label.TextXAlignment = alignment or Enum.TextXAlignment.Center
	return label
end

function HudView.button(
	parent: Instance,
	name: string,
	value: string,
	position: UDim2,
	dimensions: UDim2,
	action: () -> (),
	tint: Color3
): (TextButton, TextLabel)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = dimensions
	button.Text = value
	button.TextTransparency = 1
	button.Selectable = true
	HudView.surface(button)
	button.Parent = parent
	local label =
		HudView.label(button, "Caption", value, size(4, 0), UDim2.new(1, -8, 1, 0), 16, tint)
	button.Activated:Connect(action)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	button:GetPropertyChangedSignal("Interactable"):Connect(function()
		label.TextColor3 = if button.Interactable then tint else color.muted
		button.BackgroundTransparency = if button.Interactable then 0.06 else 0.28
	end)
	return button, label
end

function HudView.bar(
	parent: Instance,
	name: string,
	position: UDim2,
	dimensions: UDim2,
	tint: Color3
): Frame
	local background = Ui.layer(parent, name, position, dimensions)
	background.BackgroundTransparency = 0
	background.BackgroundColor3 = track
	background.ClipsDescendants = true
	Theme.corner(background, 3)
	local fill = Ui.layer(background, "Fill", UDim2.new(), UDim2.fromScale(0, 1))
	fill.BackgroundColor3 = tint
	fill.BackgroundTransparency = 0
	Theme.corner(fill, 3)
	return fill
end

return HudView
