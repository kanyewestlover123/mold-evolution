--!strict
-- Theme: colours, outlines and text style shared by every screen.
--
-- The look follows the vault's stud-UI notes and the reference recordings:
-- one flat bright colour per button, embossed studs, a thick ink outline, a
-- lit strip along the top and a darker lip along the bottom. No smooth
-- colour gradients. Placeholder styling until the friend's ui_* art lands.
local TweenService = game:GetService("TweenService")

local Theme = {}

Theme.colors = {
	ink = Color3.fromHex("14181B"),
	text = Color3.fromHex("F4F7F2"),
	muted = Color3.fromHex("A9B3AE"),
	panel = Color3.fromHex("3C4249"),
	well = Color3.fromHex("2E3338"),
	green = Color3.fromHex("6BD12F"),
	lime = Color3.fromHex("8BE62B"),
	blue = Color3.fromHex("2FB2FF"),
	cyan = Color3.fromHex("32D6E6"),
	yellow = Color3.fromHex("FFD12E"),
	orange = Color3.fromHex("FF8F1F"),
	red = Color3.fromHex("FF4D4D"),
	pink = Color3.fromHex("FF6CB5"),
	purple = Color3.fromHex("A368FF"),
	grey = Color3.fromHex("B9C4CC"),
	gold = Color3.fromHex("FFB21E"),
	navy = Color3.fromHex("2E3338"), -- HUD panels without a designed shell
	card = Color3.fromHex("2E3338"), -- cards inside a menu
	body = Color3.fromHex("3C4249"), -- menu body under the title bar
}

export type Icon = { id: string, pixels: { string }, gold: boolean }
Theme.icons = {
	store = {
		id = "ui_icon_store",
		pixels = { "##.......", ".#.......", ".#######.", "..######.", "..#####..", "...#.#..." },
		gold = false,
	},
	spores = {
		id = "ui_icon_spores",
		pixels = { "..####...", "########.", "##.##.##.", "########.", "...##....", "..####..." },
		gold = false,
	},
	rebirth = {
		id = "ui_icon_rebirth",
		pixels = {
			"..#####..",
			".##....#.",
			"##....###",
			"##......#",
			"###....##",
			".#....##.",
			"..#####..",
		},
		gold = false,
	},
	teleport = {
		id = "ui_icon_teleport",
		pixels = {
			"..#####..",
			".##...##.",
			"##.##..##",
			"##.#.#.##",
			"##..##.##",
			".##...##.",
			"..#####..",
		},
		gold = false,
	},
	trainingBoost = {
		id = "ui_icon_training_boost",
		pixels = {
			"....###..",
			"...###...",
			"..###....",
			".#######.",
			"....###..",
			"...###...",
			"..##.....",
		},
		gold = true,
	},
	coinBoost = {
		id = "ui_icon_coin_boost",
		pixels = {
			"..#####..",
			".##...##.",
			"##..#..##",
			"##..#..##",
			"##..#..##",
			".##...##.",
			"..#####..",
		},
		gold = true,
	},
	slotFill = {
		id = "ui_icon_slot_fill",
		pixels = { "...###...", "...###...", "#########", "#########", "...###...", "...###..." },
		gold = false,
	},
	vip = {
		id = "ui_icon_vip",
		pixels = { "#...#...#", "##.###.##", "#########", ".#######.", ".#######.", "..#####.." },
		gold = true,
	},
	hatch3x = {
		id = "ui_icon_hatch3x",
		pixels = { "...###...", "..#####..", ".###.###.", ".##..###.", ".###.###.", "..#####.." },
		gold = false,
	},
	autoHatch = {
		id = "ui_icon_auto_hatch",
		pixels = { "..######.", "..#....#.", "###....#.", ".#....###", ".#.....#.", ".######.." },
		gold = false,
	},
} :: { [string]: Icon }

-- One outline weight for every panel, card and button on the screen.
Theme.STROKE = 3
-- Height of a menu's coloured title bar (titles and the X sit inside it).
Theme.HEADER = 56

local colors = Theme.colors
local rarityColors = {
	Common = colors.grey,
	Uncommon = colors.green,
	Rare = colors.blue,
	Epic = colors.pink,
	Legendary = colors.gold,
	Mythic = colors.red,
	Secret = colors.purple,
}

function Theme.rarity(rarity: string): Color3
	return rarityColors[rarity] or colors.grey
end

function Theme.corner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Theme.stroke(parent: GuiObject, color: Color3?, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or colors.ink
	stroke.Thickness = thickness or Theme.STROKE
	stroke.Parent = parent
	return stroke
end

-- Product of every UIScale above `inst` (the canvas scale, a pop-in), so
-- studs can be counted in the frame's own units.
local function scaleOf(inst: Instance): number
	local s = 1
	local node: Instance? = inst
	while node do
		local scale = node:FindFirstChildOfClass("UIScale")
		if scale then
			s *= scale.Scale
		end
		node = node.Parent
	end
	return s
end

--- Embossed studs tiled over a face, drawn from small frames (no image
--- upload). They sit behind the content (ZIndex 0) and never take input.
function Theme.studs(parent: GuiObject, pitch: number?, transparency: number?)
	local p = pitch or 24
	local holder = Instance.new("Frame")
	holder.Name = "Studs"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(4, 4)
	holder.Size = UDim2.new(1, -8, 1, -8)
	holder.ClipsDescendants = true
	holder.ZIndex = 0
	local grid = Instance.new("UIGridLayout")
	local dot = math.max(math.floor(p * 0.48), 3)
	grid.CellSize = UDim2.fromOffset(dot, dot)
	grid.CellPadding = UDim2.fromOffset(p - dot, p - dot)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = holder
	local built = 0
	local function fill()
		local abs = holder.AbsoluteSize
		local s = scaleOf(holder)
		if abs.X <= 0 or s <= 0 then
			return
		end
		local cols = math.ceil(abs.X / s / p)
		local rows = math.ceil(abs.Y / s / p)
		local need = math.min(cols * rows, 600)
		for i = built + 1, need do
			local stud = Instance.new("Frame")
			stud.BorderSizePixel = 0
			stud.BackgroundColor3 = Color3.new(1, 1, 1)
			stud.BackgroundTransparency = transparency or 0.77
			Theme.corner(stud, 2)
			stud.ZIndex = 0
			stud.LayoutOrder = i
			stud.Parent = holder
		end
		built = math.max(built, need)
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fill)
	holder.Parent = parent
	fill()
end

--- A lit strip across the top of a face.
function Theme.shine(parent: GuiObject, radius: number)
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.72
	shine.Position = UDim2.fromOffset(5, 4)
	shine.Size = UDim2.new(1, -10, 0, 3)
	shine.ZIndex = 0
	Theme.corner(shine, math.max(radius - 4, 2))
	shine.Parent = parent
end

export type BlockOptions = { studs: boolean?, shine: boolean? }

-- The depth stack: an ink outline, a flat face and a darker lip along the
-- bottom edge (a hard step, so the face itself stays one flat colour), plus
-- studs and a lit strip on top.
function Theme.block(parent: GuiObject, color: Color3, radius: number?, options: BlockOptions?)
	local r = radius or 10
	parent.BackgroundColor3 = color
	parent.BorderSizePixel = 0
	Theme.corner(parent, r)
	Theme.stroke(parent)

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.84, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.85, Color3.fromRGB(165, 165, 165)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 165, 165)),
	})
	gradient.Parent = parent

	local o = options or {}
	if o.studs ~= false then
		Theme.studs(parent, nil, if color == colors.body or color == colors.well then 0.94 else nil)
	end
	if o.shine ~= false then
		Theme.shine(parent, r)
	end
end

-- A card inside a menu: dark face, outlined in its accent colour (rarity,
-- product colour), like the reference's reward cells.
function Theme.card(parent: GuiObject, accent: Color3, radius: number?)
	parent.BackgroundColor3 = colors.card
	parent.BorderSizePixel = 0
	Theme.corner(parent, radius or 10)
	Theme.stroke(parent, accent)
end

--- Squash on press, bounce back on release (the reference buttons' feel).
function Theme.press(button: GuiButton)
	local scale = Instance.new("UIScale")
	scale.Name = "Press"
	scale.Parent = button
	local down = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local up = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	button.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			TweenService:Create(scale, down, { Scale = 0.9 }):Play()
		end
	end)
	button.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			TweenService:Create(scale, up, { Scale = 1 }):Play()
		end
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, up, { Scale = 1 }):Play()
	end)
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
	outline.Thickness = if maxSize >= 24 then 2.6 elseif maxSize >= 18 then 2 else 1.25
	outline.Parent = text
end

return Theme
