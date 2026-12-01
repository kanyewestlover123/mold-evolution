--!strict
-- Progression: XP -> level, rebirth, training gains and tier gates.
--
local Progression = {}

local FIRST_REBIRTH_LEVEL = 100

function Progression.rebirthLevel(rebirths: number): number
	if rebirths == 0 then
		return FIRST_REBIRTH_LEVEL
	end
	return 125 + (rebirths - 1) * 50
end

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
	return params.xpToMaxLevel
		* (1 + params.xpGrowthPerRebirth * rebirths)
		* Progression.rebirthLevel(rebirths)
		/ FIRST_REBIRTH_LEVEL
end

--- Level for an XP total. 0 XP is level 0, the full amount reaches the current rebirth target.
function Progression.levelFromXp(xp: number, xpToMax: number, rebirths: number?): number
	local maxLevel = Progression.rebirthLevel(rebirths or 0)
	if xpToMax <= 0 then
		return maxLevel
	end
	local level = math.floor(maxLevel * xp / xpToMax + 1e-9)
	return math.clamp(level, 0, maxLevel)
end

--- Add XP, never past the current rebirth XP target (extra XP is wasted until rebirth).
function Progression.addXp(xp: number, gain: number, xpToMax: number): number
	if gain <= 0 then
		return xp
	end
	return math.min(xp + gain, xpToMax)
end

function Progression.canRebirth(level: number, rebirths: number?): boolean
	return level >= Progression.rebirthLevel(rebirths or 0)
end

--- Training gain per rep = tier multiplier x base gain x training boost
--- x the player's multiplier (mold, spores, rebirths, VIP; Strength.trainingMultiplier).
function Progression.gainPerRep(
	perRep: number,
	baseGain: number,
	trainingBoost: number,
	multiplier: number
): number
	return perRep * baseGain * trainingBoost * multiplier
end

--- Can this player use this training object?
function Progression.canUseTraining(obj: TrainingObject, rebirths: number, isVip: boolean): boolean
	if obj.vipOnly then
		return isVip
	end
	return rebirths >= obj.rebirthsNeeded
end

return Progression
