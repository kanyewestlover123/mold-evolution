--!strict
local Theme = {}

Theme.colors = {
	ink = Color3.fromHex("14181B"),
	text = Color3.fromHex("F4F7F2"),
	muted = Color3.fromHex("BDC7C1"),
	panel = Color3.fromHex("3C4249"),
	well = Color3.fromHex("2E3338"),
	track = Color3.fromHex("22262A"),
	green = Color3.fromHex("6BD12F"),
	blue = Color3.fromHex("2FB2FF"),
	yellow = Color3.fromHex("FFD12E"),
	orange = Color3.fromHex("FF8F1F"),
	red = Color3.fromHex("FF4D4D"),
	pink = Color3.fromHex("FF6CB5"),
	grey = Color3.fromHex("B9C4CC"),
	gold = Color3.fromHex("FFB21E"),
}

local c = Theme.colors
Theme.rainbow = { c.red, c.orange, c.yellow, c.green, c.blue, c.pink }
local rarityColors = {
	Common = c.grey,
	Uncommon = c.green,
	Rare = c.blue,
	Epic = c.pink,
	Legendary = c.gold,
	Mythic = c.red,
	Secret = c.yellow,
}

function Theme.rarity(rarity: string): Color3
	return rarityColors[rarity] or c.grey
end

function Theme.corner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Theme.stroke(parent: GuiObject, color: Color3, thickness: number, contextual: boolean?)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = if contextual
		then Enum.ApplyStrokeMode.Contextual
		else Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

function Theme.layer(parent: Instance, name: string, pos: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = pos
	frame.Size = size
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

function Theme.studs(parent: GuiObject, quiet: boolean?)
	local pattern = Theme.layer(parent, "Studs", UDim2.new(), UDim2.fromScale(1, 1))
	pattern.ZIndex = 0
	local columns, rows = 0, 0
	local function layout()
		local bounds = parent.AbsoluteSize
		if bounds.X < 12 or bounds.Y < 12 then
			return
		end
		-- Use authored units so a phone and a monitor show the same grid.
		local canvas = parent:FindFirstAncestor("Canvas")
		local uiScale = canvas and canvas:FindFirstChildOfClass("UIScale")
		local factor = if uiScale then math.max(uiScale.Scale, 0.01) else 1
		local width = if parent.Size.X.Scale == 0 then parent.Size.X.Offset else bounds.X / factor
		local height = if parent.Size.Y.Scale == 0 then parent.Size.Y.Offset else bounds.Y / factor
		local x = math.clamp(math.floor((width + 4) / 24), 1, 34)
		local y = math.clamp(math.floor((height - 6) / 24), 1, 15)
		if x == columns and y == rows then
			return
		end
		columns, rows = x, y
		pattern:ClearAllChildren()
		for row = 1, rows do
			for col = 1, columns do
				local stud = Theme.layer(
					pattern,
					"Stud",
					UDim2.fromScale((col - 0.5) / columns, (row - 0.56) / rows),
					UDim2.fromOffset(11, 11)
				)
				stud.AnchorPoint = Vector2.new(0.5, 0.5)
				stud.BackgroundTransparency = if quiet then 0.94 else 0.55
				stud.BackgroundColor3 = c.text
				Theme.corner(stud, 3)
				local bevel = Instance.new("UIGradient")
				bevel.Rotation = 90
				bevel.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, c.text),
					ColorSequenceKeypoint.new(0.66, Color3.fromRGB(175, 187, 182)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(65, 74, 72)),
				})
				bevel.Parent = stud
			end
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

local white = Color3.new(1, 1, 1)
local function key(at: number, value: number): ColorSequenceKeypoint
	return ColorSequenceKeypoint.new(at, Color3.new(value, value, value))
end

function Theme.block(parent: GuiObject, color: Color3, studs: boolean, radius: number?)
	parent.BackgroundColor3 = color
	parent.BorderSizePixel = 0
	Theme.corner(parent, radius or 12)
	Theme.stroke(parent, c.ink, if studs then 3.5 else 2.5)

	local face = Instance.new("UIGradient")
	face.Name = "Face"
	face.Rotation = 90
	face.Color = ColorSequence.new({
		key(0, 1),
		key(0.09, 1),
		key(0.72, 0.94),
		key(0.8, 0.89),
		key(0.81, 0.68),
		key(1, 0.53),
	})
	face.Parent = parent
	if studs then
		Theme.studs(parent)
	end

	local highlight =
		Theme.layer(parent, "Highlight", UDim2.fromOffset(8, 3), UDim2.new(1, -16, 0, 2))
	highlight.ZIndex = 0
	highlight.BackgroundColor3 = c.text
	highlight.BackgroundTransparency = if studs then 0.37 else 0.72
	Theme.corner(highlight, 1)
end

function Theme.well(parent: GuiObject, radius: number)
	parent.BackgroundColor3 = c.well
	parent.BackgroundTransparency = 0
	Theme.corner(parent, radius)
	Theme.stroke(parent, c.ink, 3)
	local inset = Instance.new("UIGradient")
	inset.Rotation = 90
	inset.Color = ColorSequence.new({ key(0, 0.51), key(0.16, 0.82), key(1, 1) })
	inset.Parent = parent
end

function Theme.stripes(parent: GuiObject)
	local face = parent:FindFirstChild("Face")
	if face then
		face:Destroy()
	end
	parent:SetAttribute("Rainbow", true)
	parent.BackgroundColor3 = white
	local rainbow = Instance.new("UIGradient")
	rainbow.Name = "Face"
	local sequence = {}
	for i, color in Theme.rainbow do
		table.insert(sequence, ColorSequenceKeypoint.new((i - 1) / #Theme.rainbow, color))
		table.insert(
			sequence,
			ColorSequenceKeypoint.new(
				i / #Theme.rainbow - (if i == #Theme.rainbow then 0 else 0.001),
				color
			)
		)
	end
	rainbow.Color = ColorSequence.new(sequence)
	rainbow.Parent = parent
end

function Theme.type(text: TextLabel | TextButton, maxSize: number, outlined: boolean?)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = c.text
	local scale = Instance.new("UITextSizeConstraint")
	scale.MaxTextSize = maxSize
	scale.Parent = text
	if outlined ~= false then
		Theme.stroke(text, c.ink, if maxSize >= 38 then 4 elseif maxSize >= 24 then 3 else 2, true)
	end
end

return Theme
