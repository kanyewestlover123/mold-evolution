--!strict
-- HUD helpers. Since the UI remake (2026-12-02): dark studded plates with a black outline,
-- Press Start 2P labels, stud buttons in the variant nearest to their tint, studded bars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudStyle = require(ReplicatedStorage:WaitForChild("Shared").StudStyle)
local StudMotion = require(script.Parent.StudMotion)
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local HudView = {}
local size = UDim2.fromOffset
local color = Ui.colors

function HudView.surface(object: GuiObject)
	object.BackgroundColor3 = Color3.fromHex("2B2B2B")
	object.BackgroundTransparency = 0.04
	object.BorderSizePixel = 0
	Theme.corner(object, 8)
	local outline = object:FindFirstChild("Outline")
	if not outline then
		StudStyle.stroke(object, color.ink, 3).Name = "Outline"
	end
end

function HudView.panel(parent: Instance, name: string, position: UDim2, dimensions: UDim2): Frame
	local panel = Ui.layer(parent, name, position, dimensions)
	HudView.surface(panel)
	StudStyle.studs(panel, 0.88)
	return panel
end

-- A coloured HUD plate (strength Mold plate, coins Gold plate, objective Purple plate).
function HudView.plate(
	parent: Instance,
	name: string,
	variant: string,
	position: UDim2,
	dimensions: UDim2
): Frame
	local plate = Ui.layer(parent, name, position, dimensions)
	StudStyle.plate(plate, variant, { radius = 10 })
	return plate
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
	local label = Ui.text(parent, name, value, position, dimensions, maxSize)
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
	button.AutoButtonColor = false
	button.Selectable = true
	local variant = StudStyle.variantForColor(tint)
	StudStyle.plate(button, variant, { radius = 10 })
	button.Parent = parent
	local label = HudView.label(button, "Caption", value, size(4, 0), UDim2.new(1, -8, 1, -5), 16)
	StudMotion.smooth(button)
	button.Activated:Connect(function()
		if button.Interactable then
			StudMotion.burst(button)
		end
		action()
	end)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	button:GetPropertyChangedSignal("Interactable"):Connect(function()
		StudStyle.setVariant(button, if button.Interactable then variant else "Disabled")
		label.TextColor3 = if button.Interactable then color.text else Color3.fromHex("D0D0D0")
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
	return StudStyle.bar(parent, name, position, dimensions, StudStyle.variantForColor(tint))
end

return HudView
