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
	navy = Color3.fromHex("222A3A"), -- menu faces
	card = Color3.fromHex("2F384B"), -- cards inside a menu
}

-- One outline weight for every panel, card and button on the screen.
Theme.STROKE = 3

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

-- The depth stack: a dark outline, a top-lit face and a darker lip along the
-- bottom edge (the hard step in the gradient). `studs` is kept for callers
-- but no longer draws the stud dots: they made every surface busy.
function Theme.block(parent: GuiObject, color: Color3, _studs: boolean?, radius: number?)
	parent.BackgroundColor3 = color
	parent.BorderSizePixel = 0
	Theme.corner(parent, radius or 10)

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = colors.ink
	stroke.Thickness = Theme.STROKE
	stroke.Parent = parent

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.86, Color3.fromRGB(222, 222, 222)),
		ColorSequenceKeypoint.new(0.87, Color3.fromRGB(168, 168, 168)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(158, 158, 158)),
	})
	gradient.Parent = parent
end

-- A card inside a menu: dark face, outlined in its accent colour (rarity,
-- product colour), like the reference's reward cells.
function Theme.card(parent: GuiObject, accent: Color3, radius: number?)
	parent.BackgroundColor3 = colors.card
	parent.BorderSizePixel = 0
	Theme.corner(parent, radius or 10)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = accent
	stroke.Thickness = Theme.STROKE
	stroke.Parent = parent
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 196, 196))
	gradient.Parent = parent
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
