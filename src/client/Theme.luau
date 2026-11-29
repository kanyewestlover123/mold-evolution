--!strict
-- Native Roblox styling for the stud-block UI mockup.
local Theme = {}

Theme.colors = {
	ink = Color3.fromHex("14181B"),
	text = Color3.fromHex("F4F7F2"),
	muted = Color3.fromHex("A9B3AE"),
	panel = Color3.fromHex("3C4249"),
	well = Color3.fromHex("2E3338"),
	green = Color3.fromHex("6BD12F"),
	blue = Color3.fromHex("2FB2FF"),
	yellow = Color3.fromHex("FFD12E"),
	orange = Color3.fromHex("FF8F1F"),
	red = Color3.fromHex("FF4D4D"),
	pink = Color3.fromHex("FF6CB5"),
	grey = Color3.fromHex("B9C4CC"),
	gold = Color3.fromHex("FFB21E"),
}

local colors = Theme.colors
local rarityColors = {
	Common = colors.grey,
	Uncommon = colors.green,
	Rare = colors.blue,
	Epic = colors.pink,
	Legendary = colors.gold,
	Mythic = colors.red,
	Secret = Color3.fromHex("A378FF"),
}

function Theme.rarity(rarity: string): Color3
	return rarityColors[rarity] or colors.grey
end

function Theme.corner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Theme.block(parent: GuiObject, color: Color3, studs: boolean, radius: number?)
	parent.BackgroundColor3 = color
	parent.BorderSizePixel = 0
	Theme.corner(parent, radius or 11)

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = colors.ink
	stroke.Thickness = 2.5
	stroke.Parent = parent

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.83, Color3.fromRGB(229, 229, 229)),
		ColorSequenceKeypoint.new(0.84, Color3.fromRGB(176, 176, 176)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(166, 166, 166)),
	})
	gradient.Parent = parent

	if studs then
		local pattern = Instance.new("Frame")
		pattern.Name = "Studs"
		pattern.BackgroundTransparency = 1
		pattern.Size = UDim2.fromScale(1, 1)
		pattern.ZIndex = 0
		pattern.Parent = parent
		local function layout()
			local size = parent.AbsoluteSize
			local columns = math.clamp(math.floor(size.X / 24), 1, 16)
			local rows = math.clamp(math.floor(size.Y / 24), 1, 6)
			if
				#pattern:GetChildren() == columns * rows
				and pattern:GetAttribute("Columns") == columns
			then
				return
			end
			pattern:ClearAllChildren()
			pattern:SetAttribute("Columns", columns)
			for row = 1, rows do
				for col = 1, columns do
					local stud = Instance.new("Frame")
					stud.AnchorPoint = Vector2.new(0.5, 0.5)
					stud.Position = UDim2.fromScale((col - 0.5) / columns, (row - 0.55) / rows)
					stud.Size = UDim2.fromOffset(9, 9)
					stud.BackgroundColor3 = colors.text
					stud.BackgroundTransparency = 0.78
					stud.BorderSizePixel = 0
					Theme.corner(stud, 3)
					stud.Parent = pattern
				end
			end
		end
		parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
		layout()
	end
end

function Theme.type(text: TextLabel | TextButton, maxSize: number)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = colors.text
	local scale = Instance.new("UITextSizeConstraint")
	scale.MaxTextSize = maxSize
	scale.Parent = text
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.Color = colors.ink
	outline.Thickness = if maxSize >= 24 then 2.5 else 1.6
	outline.Parent = text
end

return Theme
