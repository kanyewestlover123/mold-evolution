--!strict
-- Client theme. Since the UI remake (2026-12-02) every helper draws with the stud kit in
-- Shared/StudStyle, so old call sites that pass a flat colour get the matching stud plate.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudStyle = require(ReplicatedStorage:WaitForChild("Shared").StudStyle)

local Theme = {}

Theme.colors = {
	ink = Color3.fromHex("000000"),
	text = Color3.fromHex("FFFFFF"),
	muted = Color3.fromHex("BDBDBD"),
	panel = Color3.fromHex("2B2B2B"),
	well = Color3.fromHex("1C1C1C"),
	track = Color3.fromHex("151515"),
	green = Color3.fromHex("6BD12F"),
	blue = Color3.fromHex("2FB2FF"),
	yellow = Color3.fromHex("FFE27A"),
	orange = Color3.fromHex("FF8F1F"),
	red = Color3.fromHex("FF4D4D"),
	pink = Color3.fromHex("FF6CB5"),
	grey = Color3.fromHex("B9C4CC"),
	gold = Color3.fromHex("FFB21E"),
	purple = Color3.fromHex("C98BFF"),
	sky = Color3.fromHex("BDE7FF"),
}

local c = Theme.colors
Theme.rainbow = {
	Color3.fromHex("FF2828"),
	Color3.fromHex("FF9600"),
	Color3.fromHex("FFEB00"),
	Color3.fromHex("3CE63C"),
	Color3.fromHex("00DCFF"),
	Color3.fromHex("465AFF"),
	Color3.fromHex("FF28DC"),
}
local rarityColors = {
	Common = c.grey,
	Uncommon = c.green,
	Rare = c.blue,
	Epic = c.pink,
	Legendary = c.gold,
	Mythic = c.red,
	Secret = Color3.fromHex("FFEB00"),
}

function Theme.rarity(rarity: string): Color3
	return rarityColors[rarity] or c.grey
end

function Theme.rarityVariant(rarity: string): string
	return StudStyle.rarityVariant(rarity)
end

function Theme.variantFor(color: Color3): string
	return StudStyle.variantForColor(color)
end

function Theme.corner(parent: GuiObject, radius: number)
	StudStyle.corner(parent, radius)
end

function Theme.stroke(parent: GuiObject, color: Color3, thickness: number, contextual: boolean?)
	StudStyle.stroke(parent, color, thickness, contextual)
end

Theme.layer = StudStyle.layer

function Theme.studs(parent: GuiObject, quiet: boolean?)
	StudStyle.studs(parent, if quiet then 0.86 else nil)
end

-- A stud plate in the variant nearest to `color` (dark colours give a dark plate).
function Theme.block(parent: GuiObject, color: Color3, studs: boolean, radius: number?)
	local variant = StudStyle.variantForColor(color)
	StudStyle.plate(parent, variant, {
		radius = radius or 12,
		studs = studs,
		shine = variant ~= "Dark",
		stroke = if math.min(parent.Size.X.Offset, parent.Size.Y.Offset) > 0
				and math.min(parent.Size.X.Offset, parent.Size.Y.Offset) < 30
			then 3
			else 4,
		lip = if parent.Size.Y.Offset > 0 and parent.Size.Y.Offset < 24 then 3 else nil,
	})
end

-- A named stud plate (Lime, Magenta, Red, Blue, Gold, Purple, Disabled, Rainbow, Mold, Dark).
function Theme.plate(parent: GuiObject, variant: string, studs: boolean?, radius: number?)
	StudStyle.plate(parent, variant, { radius = radius, studs = studs })
end

Theme.setVariant = StudStyle.setVariant

function Theme.well(parent: GuiObject, radius: number)
	StudStyle.well(parent, radius)
end

function Theme.panel(parent: GuiObject, radius: number?, studs: boolean?)
	StudStyle.panel(parent, radius, studs)
end

-- Rainbow face (Secret rarity, VIP, headers).
function Theme.stripes(parent: GuiObject)
	parent:SetAttribute("Rainbow", true)
	if parent:FindFirstChild("Face") then
		StudStyle.setVariant(parent, "Rainbow")
	else
		StudStyle.plate(parent, "Rainbow")
	end
end

function Theme.type(text: TextLabel | TextButton, maxSize: number, outlined: boolean?)
	StudStyle.text(text, maxSize, if outlined == false then 0 else nil)
end

return Theme
