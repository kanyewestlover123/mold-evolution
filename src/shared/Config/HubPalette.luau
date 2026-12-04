--!strict
-- HubPalette: the hub's colours (Lord, 4 December 2026).
--
-- The rules behind them are in the vault: Roblox/Design/Mold Evolution color
-- theory.md. In short: bright and sunny, 60 / 30 / 10 (grass and sky / cream
-- paths and cool cliffs / saturated accents on things you can use), cool colours
-- for the frame so it recedes, warm and saturated colours for interactive spots,
-- shading by shifting hue toward blue and dropping value, never by mixing in
-- brown or black. Every area gets one accent family so it reads from spawn:
-- molds pink and violet, training aqua with the tier rainbow, eggs sunny yellow.
--
-- Art direction belongs to Selim: change colours here, not in WorldService.
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local HubPalette = {
	-- 60%: the ground and sky
	grass = hex("5FCB3E"),
	grassLight = hex("74D853"),
	-- 30%: walkways and the frame
	path = hex("FFE6AE"),
	cliff = hex("A3B4F7"), -- soft cool periwinkle: the walls recede behind the play spaces
	cliffCap = hex("82E25E"),
	gateTrim = hex("4FA3FF"),
	chevron = hex("FFC83D"),
	-- 10%: one accent family per area
	shopDeck = hex("C7A4FF"),
	shopPlinth = hex("FF4FA8"),
	shopRiser = hex("8E5CF5"),
	trainDeck = hex("6FDDEB"),
	trainBorder = hex("FFFFFF"),
	vipGold = hex("FFC83D"),
	hatchDeck = hex("FFD147"),
	hatchEdging = hex("FF8A3D"),
	flowerStem = hex("3FCB4A"),
	flowerCaps = { hex("FF5FB3"), hex("FFFFFF"), hex("FF9A3D") },
}

--- A darker, richer version of `color` for the side of a plinth or a trim: value
--- drops, saturation rises and the hue leans toward blue, like a real shadow on
--- a sunny day. Never mixes toward brown or grey.
function HubPalette.shade(color: Color3, amount: number): Color3
	local h, s, v = color:ToHSV()
	local towardBlue = 0.66 - h
	if towardBlue > 0.5 then
		towardBlue -= 1
	elseif towardBlue < -0.5 then
		towardBlue += 1
	end
	return Color3.fromHSV(
		(h + towardBlue * 0.08 * amount) % 1,
		math.min(1, s + 0.25 * amount),
		v * (1 - 0.3 * amount)
	)
end

--- The same hue, punchier: more saturation, value kept high. The bright hub
--- lighting washes pastels out to white, so floor colours go through this.
function HubPalette.vivid(color: Color3): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.45 + 0.08), math.min(1, v * 0.97))
end

--- A lighter, warmer tint for highlights (studs, lamp caps).
function HubPalette.tint(color: Color3, amount: number): Color3
	return color:Lerp(Color3.fromHex("FFF8E1"), amount)
end

return HubPalette
