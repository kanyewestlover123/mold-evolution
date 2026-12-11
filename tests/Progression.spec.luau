--!strict
-- Balance gates on a simulated free player (tests/ProgressionSim.luau).
-- If one fails after a sheet change, run `lune run sim` to see the whole curve.
local Sim = require("./ProgressionSim")
local Economy = require("../src/shared/Core/Economy")
local Balance = require("../src/shared/Config/Balance")
local GameConfig = require("../src/shared/Config/GameConfig")

local run = Sim.run(24)
local zones = Balance.zones
local molds = Balance.molds

-- The most one cash-out can pay: every paid coin boost, VIP and the strongest
-- timed coin boost from playtime gifts.
local function maxCoinMultiplier(): number
	local timed = 1
	for _, gift in Balance.rewards do
		if gift.kind == "boost" and gift.boost == "coins" then
			timed = math.max(timed, gift.amount)
		end
	end
	return Economy.boostMultiplier(GameConfig.boosts.maxSteps)
		* Balance.params.vipMultiplier
		* timed
end

return {
	["a free player clears all 40 zones in under 12 simulated hours"] = function()
		assert(run.zonesCleared == #zones, `stuck at zone {run.zonesCleared + 1}`)
		assert(run.seconds < 12 * 3600, `took {run.seconds / 3600} h`)
	end,

	["World 1 takes 40 minutes to 3 hours, and World 2 takes longer than World 1"] = function()
		local w1 = run.firstClear[20]
		local w2 = run.firstClear[40] - w1
		assert(w1 > 40 * 60 and w1 < 3 * 3600, `World 1 took {w1 / 60} min`)
		assert(w2 > w1, `World 2 took {w2 / 60} min, World 1 {w1 / 60} min`)
	end,

	["no training wall over an hour, and walls over 20 minutes only near the end"] = function()
		for _, w in run.walls do
			assert(w.minutes <= 60, `zone {w.zone}: {w.minutes} min of training`)
			assert(w.zone >= 35, `zone {w.zone}: {w.minutes} min of training`)
		end
	end,

	["early rebirths come every 3 to 12 minutes"] = function()
		assert(#run.rebirthAt >= 5)
		local prev = 0
		for i = 1, 5 do
			local gap = (run.rebirthAt[i] - prev) / 60
			assert(gap >= 3 and gap <= 12, `rebirth {i} came {gap} min after the last`)
			prev = run.rebirthAt[i]
		end
	end,

	["every mold is bought on the way, in order"] = function()
		local last = 0
		for k = 2, #molds do
			local at = run.moldAt[k]
			assert(at, `mold {k} was never bought`)
			assert(at >= last, `mold {k} was bought before mold {k - 1}`)
			last = at
		end
	end,

	["World 2's shop is not bought with one Zone 21 clear"] = function()
		local clear = zones[21].coinsPerClear
		assert(clear < molds[11].price, "one plain Zone 21 clear buys mold 11")
		local shop = 0
		for k = 11, 20 do
			shop += molds[k].price
		end
		assert(shop > 1000 * clear * maxCoinMultiplier(), "World 2 shop is too cheap")
	end,

	["mold prices: each costs 2 to 10 clears of the zone before its first zone"] = function()
		for k = 3, #molds do
			assert(molds[k].price > molds[k - 1].price, `mold {k} is not dearer than mold {k - 1}`)
			-- Mold k is first recommended at zone 2k-1 (World 2 is the same, 20 zones on).
			local clears = molds[k].price / zones[2 * k - 3].coinsPerClear
			assert(
				clears >= 2 and clears <= 10,
				`mold {k} costs {clears} clears of zone {2 * k - 3}`
			)
		end
	end,

	["eggs get dearer, and teleports cost less than the zone before pays"] = function()
		for e = 2, #Balance.eggs do
			assert(Balance.eggs[e].price > Balance.eggs[e - 1].price)
		end
		for zone = 2, #zones do
			local price =
				Economy.teleportPrice(zone, zones, GameConfig.teleport.priceFactor) :: number
			assert(
				price < zones[zone - 1].coinsPerClear,
				`zone {zone} teleport costs a full payout`
			)
		end
	end,

	["coins never get near 2^53: payouts with every boost, prices and balances"] = function()
		local safe = Economy.MAX_COINS / 1000 -- room for a long hoard
		local most = 0
		for _, gift in Balance.rewards do
			if gift.kind == "coins" then
				most = math.max(most, gift.amount)
			end
		end
		for i, z in zones do
			local payout = Economy.zonePayout(z.coinsPerClear, maxCoinMultiplier(), 1)
			assert(payout * math.max(1, most) < safe, `zone {i} pays {payout}`)
			assert(z.coinsPerClear % 1 == 0, `zone {i} pays a fraction of a coin`)
		end
		for _, m in molds do
			assert(m.price < safe and m.price % 1 == 0, m.name)
		end
		for _, e in Balance.eggs do
			assert(e.price < safe and e.price % 1 == 0, `egg {e.index}`)
		end
		assert(run.maxCoins < safe)
	end,

	["strength and unit health stay in exact-number range"] = function()
		for i, z in zones do
			assert(z.totalHealth < 2 ^ 53 and z.totalHealth == z.totalHealth, `zone {i} health`)
		end
		assert(run.maxStrength < 2 ^ 53)
	end,
}
