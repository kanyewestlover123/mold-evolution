--!strict
-- Look and motion values for the stud UI kit (Mold Evolution UI remake, 2026-12-02).
-- Designed in design/figcraft/Mold Evolution UI remake.figcraft (Kit page, Plate component).
-- These are UI tuning values, not balance numbers. Prices and odds never live here.

export type Variant = {
	lip: Color3, -- the back plate that shows as the bottom lip
	top: Color3, -- face gradient, top (darker)
	bottom: Color3, -- face gradient, bottom (lighter)
	rimTop: Color3, -- face edge stroke gradient
	rimBottom: Color3,
	label: Color3,
	rainbow: boolean?,
}

local hex = Color3.fromHex
local white = Color3.new(1, 1, 1)

local function variant(
	lip: string,
	top: string,
	bottom: string,
	rimTop: string,
	rimBottom: string,
	label: Color3?
): Variant
	return {
		lip = hex(lip),
		top = hex(top),
		bottom = hex(bottom),
		rimTop = hex(rimTop),
		rimBottom = hex(rimBottom),
		label = label or white,
	}
end

local StudUi = {}

StudUi.font = "rbxasset://fonts/families/PressStart2P.json"

StudUi.variants = {
	Lime = variant("1F5A04", "3FD10F", "B6FF6E", "E6FFCC", "22A300"),
	Magenta = variant("4A004A", "C400C4", "FF8CF7", "FFD3FB", "B000B0"),
	Red = variant("5A0408", "FF1414", "FF9393", "FFC9C9", "FF0000"),
	Blue = variant("062A66", "1A6BFF", "8FC8FF", "D6ECFF", "0050E6"),
	Gold = variant("6A3C00", "FF9F00", "FFE27A", "FFF4CC", "F08A00"),
	Purple = variant("2E0866", "7A22F0", "CFA6FF", "EEDDFF", "6010D0"),
	Disabled = variant("262626", "5E5E5E", "A9A9A9", "C8C8C8", "4A4A4A", hex("D0D0D0")),
	Mold = variant("0B3D12", "169A3A", "7BEA8E", "CFFFD8", "0E7A2C"),
	Dark = variant("151515", "262626", "3A3A3A", "4A4A4A", "1E1E1E"),
	-- VIP card in the FigCraft Store frame: gold at the top fading to magenta.
	Sunset = variant("5A0A4A", "FFC21A", "E83CD0", "FFF0B0", "C81CB0"),
	Rainbow = {
		lip = hex("2A0A3A"),
		top = white,
		bottom = white,
		rimTop = white,
		rimBottom = hex("FFD3FB"),
		label = white,
		rainbow = true,
	} :: Variant,
}

StudUi.rainbow = {
	hex("FF2828"),
	hex("FF9600"),
	hex("FFEB00"),
	hex("3CE63C"),
	hex("00DCFF"),
	hex("465AFF"),
	hex("FF28DC"),
}

-- Rarity to plate variant (Common grey, Uncommon lime, Rare blue, Epic magenta,
-- Legendary gold, Mythic red, Secret rainbow).
StudUi.rarity = {
	Common = "Disabled",
	Uncommon = "Lime",
	Rare = "Blue",
	Epic = "Magenta",
	Legendary = "Gold",
	Mythic = "Red",
	Secret = "Rainbow",
}

-- Text: design sizes come from FigCraft (fontSize there = TextSize here for Press Start 2P).
-- scale nudges every label at once; text only shrinks below its size to fit the width.
StudUi.text = {
	scale = 1.1,
	minSize = 7,
}

-- The HUD (everything on screen before a menu is opened) is drawn this much smaller than the
-- design frame. Menus and full-screen overlays keep their full size.
StudUi.hudScale = 0.92

StudUi.panel = {
	fill = hex("2B2B2B"),
	stroke = 6,
	radius = 6,
	well = hex("1C1C1C"),
	track = hex("151515"),
}

StudUi.plate = {
	stroke = 4, -- black outside stroke on the back plate
	lip = 5, -- face is this much shorter than the back
	rim = 3, -- face edge stroke
	radius = 12,
	studTransparency = 0.5,
	studCell = 24, -- authored pixels per stud (drawn-frame fallback)
	-- The FigCraft stud tile (design/figcraft/assets/stud_tile.png, overlay at 50%), converted to
	-- white highlights and black shadows with alpha (design/figcraft/icons/png/ui_tex_studs.png).
	studTexture = "rbxassetid://82678555770030",
	studTile = 32, -- FigCraft tiles it at 32 px
	studTextureTransparency = 0.3, -- on plates; much quieter on dark panels (frame-stud alpha 0.86 -> 0.93)
	shineTransparency = { 0.45, 0.78 },
	shineRotation = -20,
}

StudUi.motion = {
	smoothHover = 1.08,
	smoothPress = 0.9,
	burstCount = 12,
	burstTime = 0.6,
	burstReach = 0.6, -- button heights
	burstMin = 40,
	burstMax = 66,
	gleamSweepButton = 1.8,
	gleamSweepTitle = 3,
	gleamPause = 2,
	gleamWidth = 0.22,
	gleamColor = hex("FFEC78"),
	jumpHeight = 8,
	spinDegPerSec = 50,
	springTilt = 10,
	springHover = 1.05,
	springRate = 12,
	wiggleAngle = 12,
	wiggleRest = 2,
	fallCount = 12,
	fallTime = 6,
	fallTransparency = 0.75,
	popOvershoot = 1.15,
	popTime = 0.35,
	floatRise = 40,
	floatTime = 0.9,
	countUpTime = 0.6,
	shakeAmount = 6,
	shakeTime = 0.35,
	blinkPeriod = 1.2,
	bobHeight = 0.35, -- studs, world signs
	bobPeriod = 2.4,
}

return StudUi
