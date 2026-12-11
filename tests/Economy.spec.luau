--!strict
local Economy = require("../src/shared/Core/Economy")
local Balance = require("../src/shared/Config/Balance")
local GameConfig = require("../src/shared/Config/GameConfig")

local slots = GameConfig.slots

return {
	["teleport price is factor x the previous zone's clear payout; zone 1 has none"] = function()
		local zones = Balance.zones
		assert(Economy.teleportPrice(1, zones, 1) == nil, "zone 1 is walked into, not teleported")
		assert(Economy.teleportPrice(#zones + 1, zones, 1) == nil)
		assert(Economy.teleportPrice(2.5, zones, 1) == nil)
		assert(Economy.teleportPrice(2, zones, 1) == math.floor(zones[1].coinsPerClear))
		assert(Economy.teleportPrice(5, zones, 2) == math.floor(zones[4].coinsPerClear * 2))
		local last = 0
		for i = 2, #zones do
			local price = Economy.teleportPrice(i, zones, GameConfig.teleport.priceFactor)
			assert(price and price > last, `teleport prices rise zone by zone (zone {i})`)
			last = price
		end
	end,

	["teleport needs the previous zone cleared and enough coins"] = function()
		local zones = Balance.zones
		local price = Economy.teleportPrice(4, zones, 1) :: number
		assert(Economy.canTeleport(4, 3, price, zones, 1))
		local ok, why = Economy.canTeleport(4, 2, price, zones, 1)
		assert(not ok and why == "locked", "zone 3 not cleared yet")
		ok, why = Economy.canTeleport(4, 3, price - 1, zones, 1)
		assert(not ok and why == "coins")
		ok, why = Economy.canTeleport(1, 20, 1e12, zones, 1)
		assert(not ok and why == "unknown")
	end,

	["zone payouts apply coin boost and VIP once, then round down"] = function()
		assert(Economy.zonePayout(170, 1, 1) == 170)
		assert(Economy.zonePayout(170, 1, 1.25) == 212)
		assert(Economy.zonePayout(170, 2, 1.25) == 425)
	end,

	["VIP gets 10% off molds, rounded down"] = function()
		assert(Economy.moldPrice(350, true, 0.1) == 315)
		assert(Economy.moldPrice(350, false, 0.1) == 350)
	end,

	["boosts stack additively: 3 purchases = 4x"] = function()
		assert(Economy.boostMultiplier(0) == 1)
		assert(Economy.boostMultiplier(3) == 4)
		assert(Economy.boostMultiplier(5) == 6)
	end,

	["boost steps are bought in order and stop at 6x"] = function()
		assert(Economy.canBuyBoostStep(0, 1, 5))
		assert(not Economy.canBuyBoostStep(0, 2, 5), "cannot skip a step")
		assert(not Economy.canBuyBoostStep(1, 1, 5), "cannot rebuy a step")
		assert(not Economy.canBuyBoostStep(5, 6, 5), "no step past 6x")
	end,

	["each boost purchase adds one step, never past the cap"] = function()
		assert(Economy.addBoostStep(0, 5) == 1)
		assert(Economy.addBoostStep(1, 5) == 2, "a duplicate step-1 payment still counts")
		assert(Economy.addBoostStep(5, 5) == 5)
	end,

	["slots: 3 to start, VIP 4, filled 6, never above 6"] = function()
		assert(Economy.slotCount(false, false, slots) == 3)
		assert(Economy.slotCount(true, false, slots) == 4)
		assert(Economy.slotCount(false, true, slots) == 6)
		assert(Economy.slotCount(true, true, slots) == 6)
	end,

	["fill product price tier follows missing slots; 0 missing = do not sell"] = function()
		assert(Economy.missingSlots(false, false, slots) == 3)
		assert(Economy.missingSlots(true, false, slots) == 2)
		assert(Economy.missingSlots(true, true, slots) == 0)
	end,

	["zone 1 unit XP follows the sheet"] = function()
		assert(Economy.unitXp(1, "small", Balance.params, 1) == 5)
		assert(Economy.unitXp(1, "boss", Balance.params, 1) == 40)
		assert(Economy.unitXp(1, "small", Balance.params, 1.25) == 6.25, "VIP XP multiplier")
	end,

	["every zone: unit XP adds up to the sheet's XP per clear, coins follow their own curve"] = function()
		local p = Balance.params
		local function near(a: number, b: number): boolean
			return math.abs(a - b) <= 1e-9 * math.max(1, math.abs(b))
		end
		for i, z in Balance.zones do
			local xp = Economy.unitXp(i, "small", p, 1) * p.smallPerZone
				+ Economy.unitXp(i, "medium", p, 1) * p.mediumPerZone
				+ Economy.unitXp(i, "boss", p, 1) * p.bossPerZone
			assert(near(xp, z.xpPerClear), `zone {i}: xp {xp} vs {z.xpPerClear}`)
			local coins = math.floor(p.coinsZone1 * p.coinGrowthPerZone ^ (i - 1) + 0.5)
			assert(near(coins, z.coinsPerClear), `zone {i}: coins {coins} vs {z.coinsPerClear}`)
		end
	end,

	["coins stay a safe whole number: rounded down, never negative or past 2^53"] = function()
		assert(Economy.addCoins(10, 2.9) == 12)
		assert(Economy.addCoins(10, -5) == 10)
		assert(Economy.addCoins(10, 0 / 0) == 10)
		assert(Economy.addCoins(Economy.MAX_COINS - 1, 1e30) == Economy.MAX_COINS)
		assert(Economy.cleanCoins(0 / 0) == 0)
		assert(Economy.cleanCoins(math.huge) == Economy.MAX_COINS)
		assert(Economy.cleanCoins(-3) == 0)
		assert(Economy.cleanCoins("12") == 0)
		assert(Economy.cleanCoins(7.5) == 7)
	end,
}
