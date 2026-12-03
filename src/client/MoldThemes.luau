--!strict
-- MoldThemes: how each mold's infection aura is shaded and what rises out of it.
-- Colours are picked from the mold art (assets/mold/previews/_all_molds.png):
--   main  = the aura fill, dark = the shaded side and outline, light = rim and glow.
-- `particles` names a recipe in MoldEffectsController (embers, snow, bubbles...).
-- Cosmetic only: nothing here changes the aura radius or damage (Core/Aura).

export type Theme = {
	main: Color3,
	dark: Color3,
	light: Color3,
	particles: string,
	rainbow: boolean?,
}

local function theme(
	main: string,
	dark: string,
	light: string,
	particles: string,
	rainbow: boolean?
): Theme
	return {
		main = Color3.fromHex(main),
		dark = Color3.fromHex(dark),
		light = Color3.fromHex(light),
		particles = particles,
		rainbow = rainbow,
	}
end

local MoldThemes: { [string]: Theme } = {
	mold_01_bread = theme("6CCB97", "2F7A55", "F2D49B", "spores"),
	mold_02_blue = theme("3D8BFF", "1D3F9E", "9FD0FF", "spores"),
	mold_03_green = theme("4CD964", "1F7A30", "C9FFB8", "bubbles"),
	mold_04_red = theme("D9343A", "6E1015", "FF9A5C", "sparks"),
	mold_05_black = theme("2E352E", "0C0E0C", "C6FF4D", "smoke"),
	mold_06_gray_fuzz = theme("B9BEC6", "5F656E", "FFFFFF", "fuzz"),
	mold_07_orange = theme("FF9A2E", "A8470F", "FFE14D", "sparks"),
	mold_08_gray_rot = theme("7C8A78", "3A4438", "B5FF8A", "toxic"),
	mold_09_water = theme("3FB8FF", "0E5E9E", "CFF4FF", "bubbles"),
	mold_10_pink = theme("FF8FCF", "B03C82", "FFE0F2", "hearts"),
	mold_11_purple = theme("9B4DFF", "45178F", "E2C2FF", "crystals"),
	mold_12_yellow = theme("FFD93D", "A67C00", "FFFBC2", "sparks"),
	mold_13_cheese_rind = theme("F4C542", "9A6A12", "8FC8FF", "spores"),
	mold_14_slime = theme("5CFF4D", "1E9E2A", "DFFF7A", "bubbles"),
	mold_15_zombie = theme("B98FC9", "4E3A5E", "FFE14D", "toxic"),
	mold_16_mycelium = theme("C9A27E", "5E4430", "2EF2C9", "spores"),
	mold_17_snow = theme("D8EEFF", "6F9FCB", "FFFFFF", "snow"),
	mold_18_lava = theme("FF6A00", "2A1208", "FFD23F", "embers"),
	mold_19_moon = theme("DDE6FF", "5E6898", "FFF6C8", "stardust"),
	mold_20_king_cosmic = theme("8A5BFF", "1C0E4D", "FFD86B", "cosmic", true),
}

local FALLBACK = theme("6CCB97", "2F7A55", "F2D49B", "spores")

return {
	get = function(moldId: string?): Theme
		return if moldId and MoldThemes[moldId] then MoldThemes[moldId] else FALLBACK
	end,
}
