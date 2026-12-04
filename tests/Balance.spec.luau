--!strict
-- The exported config honours the design contracts and the sheet's own maths.
local Aura = require("../src/shared/Core/Aura")
local Molds = require("../src/shared/Core/Molds")
local Balance = require("../src/shared/Config/Balance")
local Manifest = require("../src/shared/Config/Manifest")
local GameConfig = require("../src/shared/Config/GameConfig")
local Patterns = require("../src/shared/Core/Patterns")

local function near(a: number, b: number): boolean
	return math.abs(a - b) <= 1e-6 * math.max(1, math.abs(b))
end

return {
	["contract counts: 20 zones per world (40), 20 molds, 23 spores, 10+1 training, 3 eggs"] = function()
		assert(#Balance.zones == 40)
		assert(#Balance.molds == 20)
		assert(#Balance.spores == 23)
		assert(#Balance.training == 10 and Balance.vipTraining.vipOnly)
		assert(#Balance.eggs == 3)
	end,

	["Bread mold is free and multiplier x1"] = function()
		assert(Balance.molds[1].price == 0 and Balance.molds[1].multiplier == 1)
	end,

	["recommended IS is zone total health / target clear time"] = function()
		for _, z in Balance.zones do
			assert(near(z.recommendedIS, z.totalHealth / Balance.params.targetClearSeconds), z.name)
		end
	end,

	["gate recommendations cover clear and boss pacing at the suggested mold tier"] = function()
		local config = GameConfig.fight
		local previous = 0
		for zone, definition in Balance.zones do
			local strength = Aura.recommendedStrength(zone)
			local dps = Aura.damage(strength, Aura.recommendedTier(zone), zone)
			assert(strength > previous and strength > definition.recommendedIS, definition.name)
			assert(
				definition.bossHealth / dps <= config.recommendedBossContactSeconds,
				definition.name
			)
			assert(
				definition.totalHealth / dps
					<= Balance.params.targetClearSeconds * config.recommendedContactFraction,
				definition.name
			)
			previous = strength
		end
	end,
	["boss hit is a bigger share of the bar than small and medium"] = function()
		for _, z in Balance.zones do
			assert(z.bossHit > z.mediumHit and z.mediumHit > z.smallHit, z.name)
		end
	end,

	["every egg's odds add up to 1"] = function()
		for _, e in Balance.eggs do
			local total = 0
			for _, p in e.odds do
				total += p
			end
			assert(near(total, 1), `egg {e.index} sums to {total}`)
		end
	end,

	["every zone has a pattern that exists"] = function()
		assert(#GameConfig.zonePatterns == #Balance.zones)
		for i, zp in GameConfig.zonePatterns do
			assert(Patterns.exists(zp.pattern), `zone {i}: {zp.pattern}`)
		end
	end,

	["every ID the game asks for is in the manifest"] = function()
		local known: { [string]: boolean } = {}
		for _, a in Manifest do
			known[a.id] = true
		end
		local function check(id: string)
			assert(known[id], `{id} is not in design/asset_manifest.csv`)
		end
		for _, z in Balance.zones do
			check(z.id)
			check(z.portalId)
			check(z.attackFxId)
			check(z.unitIds.small)
			check(z.unitIds.medium)
			check(z.unitIds.boss)
		end
		for _, m in Balance.molds do
			check(m.id)
		end
		for _, s in Balance.spores do
			check(s.id)
			check(s.goldId)
			check(s.rainbowId)
		end
		for _, e in Balance.eggs do
			check(e.id)
		end
		for _, t in Balance.training do
			check(t.id)
		end
		check(Balance.vipTraining.id)
	end,

	["the arena entrance is out of aura and collision range of every unit"] = function()
		local W = GameConfig.world
		local P = GameConfig.player
		local half = W.arenaSize / 2
		local entrance = half - W.entranceInset
		local unitMax = (half - W.unitMargin) * Patterns.LIMIT
		local gap = entrance - unitMax
		assert(
			gap > P.auraRadius,
			`a unit gets within {gap} studs of the entrance, aura is {P.auraRadius}`
		)
		local biggest = math.max(
			GameConfig.units.radius.small,
			GameConfig.units.radius.medium,
			GameConfig.units.radius.boss
		)
		assert(gap > P.bodyRadius + biggest, "a unit can touch a player at the entrance")
	end,

	["active molds grow the aura, and boosted early molds still face zone resistance"] = function()
		for i, mold in Molds.list do
			assert(Aura.tier(mold.id) == i)
			if i > 1 then
				assert(Aura.radius(i) > Aura.radius(i - 1))
			end
		end
		-- The last active mold reaches the full aura; parked molds count as tier 1.
		assert(Aura.radius(Molds.count) == GameConfig.player.auraRadius)
		for i = Molds.count + 1, #Balance.molds do
			assert(Aura.tier(Balance.molds[i].id) == 1)
		end
		-- Every zone's recommended tier is a mold that exists.
		assert(Aura.recommendedTier(#Balance.zones) <= Molds.count)
		-- Under tier: less damage per point of strength, but never a cap.
		local factor = GameConfig.fight.underTierDamageFactor
		local low = Aura.damage(1e6, 2, 15)
		assert(math.abs(low - Aura.damage(1e6, 8, 15) * factor ^ 6) < 1e-6)
		assert(Aura.damage(2e6, 2, 15) == 2 * low)
		assert(Aura.damage(1e6, 20, 15) == Aura.damage(1e6, 8, 15))
	end,

	["training tiers unlock in rising rebirth order"] = function()
		for i = 2, #Balance.training do
			assert(Balance.training[i].rebirthsNeeded > Balance.training[i - 1].rebirthsNeeded)
		end
	end,
}
