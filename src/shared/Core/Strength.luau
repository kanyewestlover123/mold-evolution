--!strict
-- Strength: the training multiplier formula from CLAUDE.md.
--
--   Strength (IS) = Trained                     (only training raises it)
--   Multiplier    = MoldMultiplier x (1 + SporePower) x (1 + 0.02 x Rebirths) x VIP
--   Gain per rep  = tier x base gain x training boost x Multiplier
--
-- The mold, spores, rebirths and VIP never add strength directly: they make
-- each training rep worth more. Level gives nothing (XP only gates rebirth).
-- Pure: numbers in, numbers out. The 0.02 is part of the design formula, not
-- a tunable.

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

local REBIRTH_BONUS = 0.02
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

--- The multiplier on every training rep. It never changes strength by itself.
function Strength.trainingMultiplier(
	moldMultiplier: number,
	sporePower: number,
	rebirths: number,
	vipMultiplier: number
): number
	return moldMultiplier * (1 + sporePower) * (1 + REBIRTH_BONUS * rebirths) * vipMultiplier
end

return Strength
