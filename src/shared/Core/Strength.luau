--!strict
-- Strength: the Infection Strength (IS) formula from CLAUDE.md.
--
--   IS = Trained x MoldMultiplier x (1 + SporePower) x (1 + 0.01 x Level)
--        x (1 + 0.02 x Rebirths) x VIP
--
-- Pure: numbers in, numbers out. The 0.01 and 0.02 are part of the design
-- formula (and of the sheet's Simulator tab), not tunables.

local Strength = {}

export type Variant = "normal" | "gold" | "rainbow"

export type EquippedSpore = {
	rarity: string,
	variant: Variant,
}

export type PowerParams = {
	goldPowerMult: number,
	rainbowPowerMult: number,
}

local LEVEL_BONUS = 0.01
local REBIRTH_BONUS = 0.02
Strength.LEVEL_BONUS = LEVEL_BONUS
Strength.REBIRTH_BONUS = REBIRTH_BONUS -- shown to players on the rebirth screen

function Strength.variantMultiplier(variant: Variant, params: PowerParams): number
	if variant == "gold" then
		return params.goldPowerMult
	elseif variant == "rainbow" then
		return params.rainbowPowerMult
	end
	return 1
end

--- Sum of equipped spores' power. `rarityPower` maps rarity name -> base power.
function Strength.sporePower(
	equipped: { EquippedSpore },
	rarityPower: { [string]: number },
	params: PowerParams
): number
	local total = 0
	for _, spore in equipped do
		local base = rarityPower[spore.rarity] or 0
		total += base * Strength.variantMultiplier(spore.variant, params)
	end
	return total
end

function Strength.infectionStrength(
	trained: number,
	moldMultiplier: number,
	sporePower: number,
	level: number,
	rebirths: number,
	vipMultiplier: number
): number
	return trained
		* moldMultiplier
		* (1 + sporePower)
		* (1 + LEVEL_BONUS * level)
		* (1 + REBIRTH_BONUS * rebirths)
		* vipMultiplier
end

return Strength
