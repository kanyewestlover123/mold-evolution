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

	["zone 1 unit rewards follow the sheet"] = function()
		local z = Balance.zones[1]
		local coins, xp = Economy.unitReward(1, "small", z.smallHealth, Balance.params, 1, 1, 1)
		assert(coins == 10 and xp == 5, `got {coins} coins {xp} xp`)
		local _, bossXp = Economy.unitReward(1, "boss", z.bossHealth, Balance.params, 1, 1, 1)
		assert(bossXp == 40)
	end,

	["a full zone 1 clear pays the sheet's coins and XP per clear"] = function()
		local z = Balance.zones[1]
		local p = Balance.params
		local coins, xp = 0, 0
		local function add(kind: any, hp: number, n: number)
			local c, x = Economy.unitReward(1, kind, hp, p, 1, 1, 1)
			coins += c * n
			xp += x * n
		end
		add("small", z.smallHealth, p.smallPerZone)
		add("medium", z.mediumHealth, p.mediumPerZone)
		add("boss", z.bossHealth, p.bossPerZone)
		assert(coins == z.coinsPerClear, `coins {coins} vs {z.coinsPerClear}`)
		assert(xp == z.xpPerClear, `xp {xp} vs {z.xpPerClear}`)
	end,

	["coin boost and VIP stack multiplicatively on coins"] = function()
		local coins = Economy.unitReward(1, "small", 100, Balance.params, 4, 1.25, 1)
		assert(coins == 50)
	end,

	["any mold can enter zone n once zone n-1 is cleared"] = function()
		assert(Economy.zoneUnlocked(1, 0))
		assert(not Economy.zoneUnlocked(2, 0))
		assert(Economy.zoneUnlocked(2, 1))
		assert(Economy.zoneUnlocked(1, 5), "earlier zones stay open")
	end,
}
