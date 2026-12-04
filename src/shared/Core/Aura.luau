--!strict
local Balance = if script
	then require(script.Parent.Parent.Config.Balance)
	else require("../Config/Balance")
local GameConfig = if script
	then require(script.Parent.Parent.Config.GameConfig)
	else require("../Config/GameConfig")
local Molds = if script then require(script.Parent.Molds) else require("./Molds")

local Aura = {}
-- Aura size runs over the active molds only (Core/Molds): mold 1 is the
-- smallest, the last active mold the largest.
function Aura.tier(moldId: string): number
	return Molds.tier(moldId) or 1
end

function Aura.radius(tier: number): number
	local player = GameConfig.player
	return player.minAuraRadius
		+ (player.auraRadius - player.minAuraRadius)
			* (math.clamp(tier, 1, Molds.count) - 1)
			/ math.max(1, Molds.count - 1)
end

-- The aura reaches the enemy's body as soon as their ground footprints touch.
function Aura.overlaps(dx: number, dz: number, auraRadius: number, unitRadius: number): boolean
	local reach = auraRadius + unitRadius
	return dx * dx + dz * dz <= reach * reach
end

function Aura.recommendedTier(zone: number): number
	return math.ceil(zone / GameConfig.fight.zonesPerMoldStep)
end

-- Estimate a full clear and a boss kill using the same DPS conversion as combat.
function Aura.recommendedStrength(zone: number): number
	local definition = Balance.zones[zone]
	local config = GameConfig.fight
	local clearDps = definition.totalHealth
		/ (Balance.params.targetClearSeconds * config.recommendedContactFraction)
	local bossDps = definition.bossHealth / config.recommendedBossContactSeconds
	local strength = math.max(clearDps, bossDps) / config.auraDamageMultiplier
	local step = 10 ^ math.max(0, math.floor(math.log10(strength)) - 1)
	return math.ceil(strength / step) * step
end

-- Higher zones resist undersized molds: each missing mold tier multiplies the
-- aura damage by underTierDamageFactor. It is a penalty, never a cap, so more
-- strength always clears faster.
function Aura.damage(strength: number, tier: number, zone: number): number
	local config = GameConfig.fight
	local missing = math.max(0, Aura.recommendedTier(zone) - tier)
	return strength * config.auraDamageMultiplier * config.underTierDamageFactor ^ missing
end

return Aura
