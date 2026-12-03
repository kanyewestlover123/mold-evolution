--!strict
-- Stud UI look, shared by client screens and server world signs.
-- Recipe: Roblox/Design/Stud Shop Button tutorial.md and Animated Shop UI tutorial.md.
-- A plate is a back frame (lip colour, black outside stroke) with a "Face" frame inset on top:
-- vertical gradient, gradient edge stroke, a stud texture and two soft shine strips.
-- The stud texture can be replaced by the designer: an ImageLabel named ui_tex_studs in
-- ReplicatedStorage/Assets/ui is tiled if present, otherwise studs are drawn from frames.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StudUi = require(script.Parent.Config.StudUi)

local StudStyle = {}

type Variant = StudUi.Variant

StudStyle.font = Font.new(StudUi.font)
StudStyle.variants = StudUi.variants
local black = Color3.new(0, 0, 0)
local white = Color3.new(1, 1, 1)
local P = StudUi.plate

function StudStyle.variant(name: string): Variant
	return StudUi.variants[name] or StudUi.variants.Dark
end

function StudStyle.rarityVariant(rarity: string): string
	return StudUi.rarity[rarity] or "Disabled"
end

-- Picks the plate variant closest to an old flat colour, so every call site that still passes
-- a Color3 gets a matching plate.
local samples: { { name: string, color: Color3 } } = {
	{ name = "Lime", color = Color3.fromHex("6BD12F") },
	{ name = "Lime", color = Color3.fromHex("70C355") },
	{ name = "Blue", color = Color3.fromHex("2FB2FF") },
	{ name = "Blue", color = Color3.fromHex("52AFEC") },
	{ name = "Gold", color = Color3.fromHex("FFD12E") },
	{ name = "Gold", color = Color3.fromHex("FFB21E") },
	{ name = "Gold", color = Color3.fromHex("FF8F1F") },
	{ name = "Gold", color = Color3.fromHex("F5AA56") },
	{ name = "Red", color = Color3.fromHex("FF4D4D") },
	{ name = "Magenta", color = Color3.fromHex("FF6CB5") },
	{ name = "Purple", color = Color3.fromHex("C98BFF") },
	{ name = "Disabled", color = Color3.fromHex("B9C4CC") },
}

function StudStyle.variantForColor(color: Color3): string
	local _, saturation, value = color:ToHSV()
	if value < 0.42 or (saturation < 0.12 and value < 0.6) then
		return "Dark"
	end
	local best, bestDistance = "Disabled", math.huge
	for _, sample in samples do
		local s = sample.color
		local d = (s.R - color.R) ^ 2 + (s.G - color.G) ^ 2 + (s.B - color.B) ^ 2
		if d < bestDistance then
			best, bestDistance = sample.name, d
		end
	end
	return best
end

function StudStyle.corner(parent: Instance, radius: number): UICorner
	local corner = parent:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function StudStyle.stroke(
	parent: Instance,
	color: Color3,
	thickness: number,
	contextual: boolean?
): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = if contextual
		then Enum.ApplyStrokeMode.Contextual
		else Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = parent
	return stroke
end

function StudStyle.layer(parent: Instance, name: string, pos: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = pos
	frame.Size = size
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local function gradient(parent: Instance, top: Color3, bottom: Color3, name: string?): UIGradient
	local g = Instance.new("UIGradient")
	g.Name = name or "Gradient"
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end

function StudStyle.rainbowSequence(): ColorSequence
	local keys = {}
	local colors = StudUi.rainbow
	for i, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(keys)
end

-- Authored-pixel size of a GuiObject (undoes the Canvas UIScale on the client).
local function authoredSize(object: GuiObject): Vector2
	local bounds = object.AbsoluteSize
	local canvas = object:FindFirstAncestor("Canvas")
	local uiScale = canvas and canvas:FindFirstChildOfClass("UIScale")
	local factor = if uiScale then math.max(uiScale.Scale, 0.01) else 1
	local w = if object.Size.X.Scale == 0 then object.Size.X.Offset else bounds.X / factor
	local h = if object.Size.Y.Scale == 0 then object.Size.Y.Offset else bounds.Y / factor
	return Vector2.new(w, h)
end

-- The designer's ui_tex_studs ImageLabel wins; otherwise the FigCraft tile from config.
local function studTexture(): string?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local ui = assets and assets:FindFirstChild("ui")
	local tex = ui and ui:FindFirstChild("ui_tex_studs")
	if tex and tex:IsA("ImageLabel") and tex.Image ~= "" then
		return tex.Image
	end
	return if P.studTexture ~= "" then P.studTexture else nil
end

-- Stud overlay. transparency 0.5 on plates, about 0.82 on dark panels.
function StudStyle.studs(parent: GuiObject, transparency: number?, cell: number?): GuiObject
	local alpha = transparency or P.studTransparency
	local step = cell or P.studCell
	local texture = studTexture()
	if texture then
		local image = Instance.new("ImageLabel")
		image.Name = "Studs"
		image.Image = texture
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Position = UDim2.new()
		image.ScaleType = Enum.ScaleType.Tile
		local tile = if cell then cell * P.studTile / P.studCell else P.studTile
		image.TileSize = UDim2.fromOffset(tile, tile)
		image.ImageTransparency =
			math.clamp(P.studTextureTransparency + (alpha - P.studTransparency) * 1.75, 0, 1)
		image.ZIndex = 0
		image.Parent = parent
		return image
	end
	local pattern = StudStyle.layer(parent, "Studs", UDim2.new(), UDim2.fromScale(1, 1))
	pattern.ZIndex = 0
	local columns, rows = 0, 0
	local function layout()
		local size = authoredSize(parent)
		if size.X < 12 or size.Y < 12 then
			return
		end
		local x = math.clamp(math.floor((size.X + 4) / step), 1, 40)
		local y = math.clamp(math.floor((size.Y + 2) / step), 1, 20)
		if x == columns and y == rows then
			return
		end
		columns, rows = x, y
		pattern:ClearAllChildren()
		local stud = math.max(4, math.floor(step * 0.46))
		for row = 1, rows do
			for col = 1, columns do
				local s = StudStyle.layer(
					pattern,
					"Stud",
					UDim2.fromScale((col - 0.5) / columns, (row - 0.5) / rows),
					UDim2.fromOffset(stud, stud)
				)
				s.AnchorPoint = Vector2.new(0.5, 0.5)
				s.BackgroundColor3 = white
				s.BackgroundTransparency = alpha
				StudStyle.corner(s, 2)
				-- Light top-left, dark bottom-right: reads as a raised stud on any colour.
				local bevel = Instance.new("UIGradient")
				bevel.Rotation = 45
				bevel.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, white),
					ColorSequenceKeypoint.new(0.55, Color3.fromRGB(200, 200, 200)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 60, 60)),
				})
				bevel.Parent = s
			end
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	return pattern
end

-- Two soft white strips tilted -20 degrees across the face.
function StudStyle.shine(face: GuiObject)
	local strips = { { 0.24, 24, P.shineTransparency[1] }, { 0.42, 60, P.shineTransparency[2] } }
	for i, s in strips do
		local strip = StudStyle.layer(
			face,
			"Shine" .. i,
			UDim2.fromScale(s[1], 0.5),
			UDim2.new(0, s[2], 2.4, 0)
		)
		strip.AnchorPoint = Vector2.new(0.5, 0.5)
		strip.Rotation = P.shineRotation
		strip.BackgroundColor3 = white
		strip.BackgroundTransparency = 0
		strip.ZIndex = 0
		local soft = Instance.new("UIGradient")
		soft.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, s[3]),
			NumberSequenceKeypoint.new(1, 1),
		})
		soft.Parent = strip
	end
end

local function paintFace(face: Frame, v: Variant)
	local fill = face:FindFirstChild("Fill")
	if fill and fill:IsA("UIGradient") then
		if v.rainbow then
			fill.Rotation = 0
			fill.Color = StudStyle.rainbowSequence()
		else
			fill.Rotation = 90
			fill.Color = ColorSequence.new(v.top, v.bottom)
		end
	end
	local rim = face:FindFirstChild("Rim")
	local rimGradient = rim and rim:FindFirstChildOfClass("UIGradient")
	if rimGradient then
		rimGradient.Color = ColorSequence.new(v.rimTop, v.rimBottom)
	end
end

export type PlateOptions = {
	radius: number?,
	studs: boolean?,
	shine: boolean?,
	stroke: number?,
	lip: number?,
}

-- Turns a Frame or button into a stud plate. Returns the Face frame (content can go on top of
-- the plate itself: the face sits at ZIndex 0 behind it).
function StudStyle.plate(target: GuiObject, variantName: string, options: PlateOptions?): Frame
	local opts: PlateOptions = options or {}
	local v = StudStyle.variant(variantName)
	local radius = opts.radius or P.radius
	local lip = opts.lip or P.lip
	target:SetAttribute("StudVariant", variantName)
	target.BackgroundColor3 = v.lip
	target.BackgroundTransparency = 0
	target.BorderSizePixel = 0
	StudStyle.corner(target, radius)
	local outline = target:FindFirstChild("Outline")
	if not (outline and outline:IsA("UIStroke")) then
		outline = StudStyle.stroke(target, black, opts.stroke or P.stroke)
		outline.Name = "Outline"
	end

	local old = target:FindFirstChild("Face")
	if old then
		old:Destroy()
	end
	local face = StudStyle.layer(
		target,
		"Face",
		UDim2.fromOffset(P.rim - 1, P.rim - 1),
		UDim2.new(1, -2 * (P.rim - 1), 1, -lip - (P.rim - 1))
	)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = white
	face.ZIndex = 0
	face.ClipsDescendants = true
	StudStyle.corner(face, math.max(radius - 2, 2))
	gradient(face, v.top, v.bottom, "Fill")
	local rim = StudStyle.stroke(face, white, P.rim)
	rim.Name = "Rim"
	gradient(rim, v.rimTop, v.rimBottom)
	paintFace(face, v)
	if opts.studs ~= false then
		StudStyle.studs(face)
	end
	if opts.shine ~= false then
		StudStyle.shine(face)
	end
	return face
end

function StudStyle.setVariant(target: GuiObject, variantName: string)
	if target:GetAttribute("StudVariant") == variantName then
		return
	end
	local v = StudStyle.variant(variantName)
	target:SetAttribute("StudVariant", variantName)
	target.BackgroundColor3 = v.lip
	local face = target:FindFirstChild("Face")
	if face and face:IsA("Frame") then
		paintFace(face, v)
	end
end

-- Dark menu panel: #2B2B2B, thick black outside stroke, faint studs.
function StudStyle.panel(target: GuiObject, radius: number?, studs: boolean?)
	target.BackgroundColor3 = StudUi.panel.fill
	target.BackgroundTransparency = 0
	target.BorderSizePixel = 0
	StudStyle.corner(target, radius or StudUi.panel.radius)
	StudStyle.stroke(target, black, StudUi.panel.stroke).Name = "Outline"
	if studs ~= false then
		StudStyle.studs(target, 0.86)
	end
end

-- Sunken well inside a panel.
function StudStyle.well(target: GuiObject, radius: number?)
	target.BackgroundColor3 = StudUi.panel.well
	target.BackgroundTransparency = 0
	target.BorderSizePixel = 0
	StudStyle.corner(target, radius or 8)
	StudStyle.stroke(target, black, 3).Name = "Outline"
	local inset = Instance.new("UIGradient")
	inset.Rotation = 90
	inset.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(0.55, 0.55, 0.55)),
		ColorSequenceKeypoint.new(0.18, white),
		ColorSequenceKeypoint.new(1, white),
	})
	inset.Parent = target
end

local function outline(text: TextLabel | TextButton | TextBox, size: number, weight: number?)
	if weight == 0 then
		return
	end
	local thickness = weight
		or (if size >= 38 then 4 elseif size >= 24 then 3 elseif size >= 14 then 2.5 else 2)
	local stroke = text:FindFirstChild("TextOutline")
	if not (stroke and stroke:IsA("UIStroke")) then
		stroke = StudStyle.stroke(text, black, thickness, true)
		stroke.Name = "TextOutline"
	end
	(stroke :: UIStroke).Thickness = thickness
end

local function designSize(maxSize: number): number
	return math.max(StudUi.text.minSize, math.floor(maxSize * StudUi.text.scale + 0.5))
end

local function sizeLimit(text: TextLabel | TextButton | TextBox, size: number?)
	local limit = text:FindFirstChildOfClass("UITextSizeConstraint")
	if size == nil then
		if limit then
			limit:Destroy()
		end
		return
	end
	if not limit then
		limit = Instance.new("UITextSizeConstraint")
		limit.Parent = text
	end
	(limit :: UITextSizeConstraint).MaxTextSize = size
end

-- Press Start 2P, white, thick black outline, scaled to fit its box. For world signs
-- (BillboardGui / SurfaceGui sized in studs), whose pixel size changes with distance.
function StudStyle.scaledText(
	text: TextLabel | TextButton | TextBox,
	maxSize: number,
	weight: number?
)
	text.FontFace = StudStyle.font
	text.TextScaled = true
	text.TextWrapped = true
	text.TextColor3 = white
	local size = designSize(maxSize)
	sizeLimit(text, size)
	outline(text, size, weight)
end

-- Screen text: Press Start 2P, white, thick black outline.
-- maxSize is the design font size (FigCraft fontSize = Roblox TextSize for this font),
-- times StudUi.text.scale. Text is drawn at that size and may stand taller than a tight
-- box, as in the FigCraft frames; it only shrinks when it would not fit the width
-- (or the box, for labels set to TextWrapped). Inside a BillboardGui or SurfaceGui it
-- scales to its box instead, like scaledText.
local fitting: { [Instance]: boolean } = {}

local function fit(text: TextLabel | TextButton | TextBox)
	local target = text:GetAttribute("DesignTextSize")
	if fitting[text] or typeof(target) ~= "number" then
		return
	end
	fitting[text] = true
	local world = text:FindFirstAncestorWhichIsA("BillboardGui")
		or text:FindFirstAncestorWhichIsA("SurfaceGui")
	if world then
		text.TextScaled = true
		sizeLimit(text, target)
	else
		text.TextScaled = false
		sizeLimit(text, nil)
		text.TextSize = target
		if text.AbsoluteSize.X > 1 and not text.TextFits then
			local low, high = StudUi.text.minSize, target - 1
			while low < high do
				local mid = math.ceil((low + high) / 2)
				text.TextSize = mid
				if text.TextFits then
					low = mid
				else
					high = mid - 1
				end
			end
			text.TextSize = low
		end
	end
	fitting[text] = nil
end

function StudStyle.text(text: TextLabel | TextButton | TextBox, maxSize: number, weight: number?)
	text.FontFace = StudStyle.font
	text.TextColor3 = white
	text.TextWrapped = false
	local size = designSize(maxSize)
	local first = text:GetAttribute("DesignTextSize") == nil
	text:SetAttribute("DesignTextSize", size)
	if first then
		local function refit()
			fit(text)
		end
		text:GetPropertyChangedSignal("Text"):Connect(refit)
		text:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
		text:GetPropertyChangedSignal("TextWrapped"):Connect(refit)
		text:GetAttributeChangedSignal("DesignTextSize"):Connect(refit)
		text.AncestryChanged:Connect(refit)
	end
	fit(text)
	outline(text, size, weight)
end

-- Studded progress bar: dark track, gradient fill with studs. Returns the fill (size it by scale).
function StudStyle.bar(
	parent: Instance,
	name: string,
	pos: UDim2,
	size: UDim2,
	variantName: string
): Frame
	local track = StudStyle.layer(parent, name, pos, size)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = StudUi.panel.track
	track.ClipsDescendants = true
	local radius = math.clamp(math.floor(size.Y.Offset / 3), 3, 8)
	StudStyle.corner(track, radius)
	StudStyle.stroke(track, black, if size.Y.Offset >= 20 then 4 else 3).Name = "Outline"
	local fill = StudStyle.layer(track, "Fill", UDim2.new(), UDim2.fromScale(1, 1))
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = white
	fill.ClipsDescendants = true
	StudStyle.corner(fill, radius)
	local v = StudStyle.variant(variantName)
	local g = gradient(fill, v.top, v.bottom, "Fill")
	if v.rainbow then
		g.Rotation = 0
		g.Color = StudStyle.rainbowSequence()
	end
	fill:SetAttribute("StudVariant", variantName)
	if size.Y.Offset >= 14 or size.Y.Scale > 0 then
		StudStyle.studs(fill, 0.55, math.max(10, math.min(24, size.Y.Offset)))
	end
	return fill
end

-- Recolours a bar fill made by StudStyle.bar.
function StudStyle.setBarVariant(fill: Frame, variantName: string)
	if fill:GetAttribute("StudVariant") == variantName then
		return
	end
	fill:SetAttribute("StudVariant", variantName)
	local v = StudStyle.variant(variantName)
	local g = fill:FindFirstChild("Fill")
	if g and g:IsA("UIGradient") then
		g.Rotation = if v.rainbow then 0 else 90
		g.Color = if v.rainbow
			then StudStyle.rainbowSequence()
			else ColorSequence.new(v.top, v.bottom)
	end
end

-- Rainbow gradient over any object (title strips, chips).
function StudStyle.rainbow(target: GuiObject, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Name = "Rainbow"
	g.Rotation = rotation or 0
	g.Color = StudStyle.rainbowSequence()
	target.BackgroundColor3 = white
	g.Parent = target
	return g
end

return StudStyle
