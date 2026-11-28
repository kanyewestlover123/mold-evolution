--!strict
-- Progression: XP -> level, rebirth, training gains and tier gates.
--
-- XP to reach Level 100 = xpToMaxLevel x (1 + xpGrowthPerRebirth x rebirths)
-- (the sheet's Rebirth tab). Levels are spread LINEARLY across that XP.
-- TODO(Lord): the level curve inside a rebirth is not specified anywhere;
-- linear is a placeholder.

local Progression = {}

Progression.MAX_LEVEL = 100

export type XpParams = {
	xpToMaxLevel: number,
	xpGrowthPerRebirth: number,
}

export type TrainingObject = {
	id: string,
	name: string,
	rebirthsNeeded: number,
	perRep: number,
	vipOnly: boolean,
}

function Progression.xpToMax(params: XpParams, rebirths: number): number
	return params.xpToMaxLevel * (1 + params.xpGrowthPerRebirth * rebirths)
end

--- Level for an XP total. 0 XP is level 0, the full amount is level 100.
function Progression.levelFromXp(xp: number, xpToMax: number): number
	if xpToMax <= 0 then
		return Progression.MAX_LEVEL
	end
	local level = math.floor(Progression.MAX_LEVEL * xp / xpToMax + 1e-9)
	return math.clamp(level, 0, Progression.MAX_LEVEL)
end

--- Add XP, never past the Level 100 amount (extra XP is wasted until rebirth).
function Progression.addXp(xp: number, gain: number, xpToMax: number): number
	if gain <= 0 then
		return xp
	end
	return math.min(xp + gain, xpToMax)
end

function Progression.canRebirth(level: number): boolean
	return level >= Progression.MAX_LEVEL
end

--- Training gain per rep = tier multiplier x base gain x training boost.
--- VIP is NOT applied here: it is already a factor of the IS formula.
function Progression.gainPerRep(perRep: number, baseGain: number, trainingBoost: number): number
	return perRep * baseGain * trainingBoost
end

--- Can this player use this training object?
function Progression.canUseTraining(obj: TrainingObject, rebirths: number, isVip: boolean): boolean
	if obj.vipOnly then
		return isVip
	end
	return rebirths >= obj.rebirthsNeeded
end

return Progression
