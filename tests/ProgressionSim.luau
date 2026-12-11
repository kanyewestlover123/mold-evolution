--!strict
-- ProgressionSim: plays one free (no Robux, no VIP) player through all 40 zones
-- with the real config and Core rules, so balance can be re-checked after any
-- change to balance.xlsx or GameConfig. Deterministic: hatches use expected
-- counts instead of random rolls.
--
-- The player is efficient but not perfect:
--   1. Train at the best unlocked pad until strong enough for the next zone.
--   2. Run: teleport to just behind the frontier if it is affordable (otherwise
--      walk in at Zone 1), clear zones while strength allows, cash out at the last.
--   3. Buy the best mold they can afford in an open world, then spend a share of
--      the rest on the best egg they can afford, and fuse.
--   4. Rebirth as soon as the level allows.
--
-- Used by tests/Progression.spec.luau (the gates) and lune/sim.luau (a report).

local Aura = require("../src/shared/Core/Aura")
local Economy = require("../src/shared/Core/Economy")
local Progression = require("../src/shared/Core/Progression")
local Strength = require("../src/shared/Core/Strength")
local Balance = require("../src/shared/Config/Balance")
local GameConfig = require("../src/shared/Config/GameConfig")

local Sim = {}

-- Player behaviour (assumptions, not game rules).
Sim.REPS_PER_SECOND = GameConfig.training.passiveRepsPerSecond + 1 -- standing + some taps
Sim.MIN_CLEAR_SECONDS = 20 -- walking the arena even when far stronger
Sim.EGG_SHARE = 0.3 -- of coins left after buying molds
Sim.WALL_SECONDS = 20 * 60 -- training longer than this for one zone is a wall

export type Wall = { zone: number, minutes: number, mold: number, rebirths: number }

export type Result = {
	seconds: number,
	zonesCleared: number,
	firstClear: { [number]: number }, -- zone -> seconds played when first cleared
	rebirthAt: { number }, -- seconds played at each rebirth
	moldAt: { [number]: number }, -- mold tier -> seconds played when bought
	walls: { Wall },
	rebirths: number,
	mold: number,
	sporePower: number,
	maxCoins: number, -- highest balance ever held
	maxStrength: number,
}

local powerParams = {
	goldPowerMult = Balance.params.goldPowerMult,
	rainbowPowerMult = Balance.params.rainbowPowerMult,
}
local VARIANTS: { Strength.Variant } = { "normal", "gold", "rainbow" }

local rarityPower: { [string]: number } = {}
local raritySpores: { [string]: number } = {}
for _, r in Balance.rarities do
	rarityPower[r.name] = r.power
	raritySpores[r.name] = r.count
end

local function bestPadMult(rebirths: number): number
	local best = 0
	for _, t in Balance.training do
		if Progression.canUseTraining(t :: any, rebirths, false) then
			best = math.max(best, t.perRep)
		end
	end
	return best
end

function Sim.run(maxHours: number?): Result
	local limit = (maxHours or 24) * 3600
	local zones = Balance.zones
	local molds = Balance.molds
	local p = Balance.params
	local xpParams = { xpToMaxLevel = p.xpToMaxLevel, xpGrowthPerRebirth = p.xpGrowthPerRebirth }

	local t = 0
	local coins = 0
	local mold = 1
	local trained = GameConfig.player.startingTrained
	local rebirths = 0
	local xp = 0
	local cleared = 0
	-- Expected copies of ONE spore of each rarity and variant (all spores of a
	-- rarity are equally likely, so they all have the same count).
	local copies: { [string]: { [string]: number } } = {}
	for name in rarityPower do
		copies[name] = { normal = 0, gold = 0, rainbow = 0 }
	end

	local result: Result = {
		seconds = 0,
		zonesCleared = 0,
		firstClear = {},
		rebirthAt = {},
		moldAt = { [1] = 0 },
		walls = {},
		rebirths = 0,
		mold = 1,
		sporePower = 0,
		maxCoins = 0,
		maxStrength = trained,
	}

	local function slots(): number
		return Economy.slotCount(false, false, GameConfig.slots)
	end

	local function sporePower(): number
		local equipped: { Strength.EquippedSpore } = {}
		for name, byVariant in copies do
			for _, v in VARIANTS do
				-- Whole copies only, of every spore of the rarity.
				for _ = 1, math.floor(byVariant[v] + 1e-9) * raritySpores[name] do
					table.insert(equipped, { rarity = name, variant = v })
					if #equipped > 64 then
						break
					end
				end
			end
		end
		local function power(s: Strength.EquippedSpore): number
			return rarityPower[s.rarity] * Strength.variantMultiplier(s.variant, powerParams)
		end
		table.sort(equipped, function(a, b)
			return power(a) > power(b)
		end)
		return Strength.sporePower(
			table.move(equipped, 1, slots(), 1, {}),
			rarityPower,
			powerParams
		)
	end

	local function damage(zone: number): number
		return Aura.damage(trained, mold, zone)
	end
	local function needed(zone: number): number
		-- Strength at which this mold deals the recommended damage.
		return Aura.recommendedStrength(zone)
			* Aura.damage(1, Aura.recommendedTier(zone), zone)
			/ Aura.damage(1, mold, zone)
	end

	while t < limit and cleared < #zones do
		-- 1. Train
		local target = cleared + 1
		local need = needed(target)
		if trained < need then
			local mult =
				Strength.trainingMultiplier(molds[mold].multiplier, sporePower(), rebirths, 1)
			local rate = Sim.REPS_PER_SECOND
				* Progression.gainPerRep(bestPadMult(rebirths), p.baseGainPerRep, 1, mult)
			local dt = (need - trained) / rate
			if dt > Sim.WALL_SECONDS then
				table.insert(
					result.walls,
					{ zone = target, minutes = dt / 60, mold = mold, rebirths = rebirths }
				)
			end
			t += dt
			trained = need
			result.maxStrength = math.max(result.maxStrength, trained)
		end

		-- 2. Run
		local start = 1
		if cleared >= 3 then
			local k = math.max(2, cleared - 1)
			local ok =
				Economy.canTeleport(k, cleared, coins, zones, GameConfig.teleport.priceFactor)
			if ok then
				coins -= Economy.teleportPrice(k, zones, GameConfig.teleport.priceFactor) :: number
				start = k
			end
		end
		local last = 0
		local xpToMax = Progression.xpToMax(xpParams, rebirths)
		local zone = start
		while
			zone <= #zones
			and damage(zone)
				>= Aura.damage(Aura.recommendedStrength(zone), Aura.recommendedTier(zone), zone) * 0.999
		do
			local ratio = damage(zone)
				/ Aura.damage(Aura.recommendedStrength(zone), Aura.recommendedTier(zone), zone)
			t += math.max(Sim.MIN_CLEAR_SECONDS, p.targetClearSeconds / ratio)
			local gain = Economy.unitXp(zone, "small", p, 1) * p.smallPerZone
				+ Economy.unitXp(zone, "medium", p, 1) * p.mediumPerZone
				+ Economy.unitXp(zone, "boss", p, 1) * p.bossPerZone
			xp = Progression.addXp(xp, gain, xpToMax)
			last = zone
			if zone > cleared then
				cleared = zone
				result.firstClear[zone] = t
			end
			zone += 1
		end
		if last > 0 then
			coins = Economy.addCoins(coins, Economy.zonePayout(zones[last].coinsPerClear, 1, 1))
		end
		result.maxCoins = math.max(result.maxCoins, coins)

		-- 3. Spend: the best affordable mold in an open world (World 2 opens at Zone 20)
		local lastMold = 10
		for _, w in GameConfig.worlds do
			if cleared >= w.firstZone - 1 then
				lastMold = math.max(lastMold, w.lastMold)
			end
		end
		for k = math.min(lastMold, #molds), mold + 1, -1 do
			if coins >= molds[k].price then
				coins -= molds[k].price
				mold = k
				result.moldAt[k] = t
				break
			end
		end
		local budget = coins * Sim.EGG_SHARE
		for e = #Balance.eggs, 1, -1 do
			local egg = Balance.eggs[e]
			if egg.price <= budget then
				local count = math.floor(budget / egg.price)
				coins -= count * egg.price
				for rarity, chance in egg.odds do
					copies[rarity].normal += count * chance / raritySpores[rarity]
				end
				break
			end
		end
		-- Fuse 5 -> 1, keeping a few normals to wear
		for _, byVariant in copies do
			for i = 1, 2 do
				local from, to = VARIANTS[i], VARIANTS[i + 1]
				local fuse = math.floor(byVariant[from] / GameConfig.hatch.fuseCost) - 1
				if fuse > 0 then
					byVariant[from] -= fuse * GameConfig.hatch.fuseCost
					byVariant[to] += fuse
				end
			end
		end

		-- 4. Rebirth
		local level = Progression.levelFromXp(xp, xpToMax, rebirths)
		if Progression.canRebirth(level, rebirths) then
			rebirths += 1
			xp = 0
			trained = GameConfig.player.startingTrained
			table.insert(result.rebirthAt, t)
		end
	end

	result.seconds = t
	result.zonesCleared = cleared
	result.rebirths = rebirths
	result.mold = mold
	result.sporePower = sporePower()
	return result
end

return Sim
