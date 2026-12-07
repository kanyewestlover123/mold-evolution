--!strict
local Balance = require("../src/shared/Config/Balance")
local Format = require("../src/shared/Format")
local Profile = require("../src/shared/Core/Profile")
local Rewards = require("../src/shared/Core/Rewards")
local Strength = require("../src/shared/Core/Strength")

local gifts = Balance.rewards :: { Rewards.Gift }

local power: { [string]: number } = {}
for _, rarity in Balance.rarities do
	power[rarity.name] = rarity.power
end

-- Spore power a gift is worth on average.
local function expectedPower(gift: Rewards.Gift): number
	if gift.kind == "spore" then
		local variant = gift.variant :: Strength.Variant
		return gift.amount
			* power[gift.rarity :: string]
			* Strength.variantMultiplier(variant, Balance.params)
	end
	local total = 0
	for rarity, chance in Balance.eggs[gift.egg :: number].odds :: { [string]: number } do
		total += chance * power[rarity]
	end
	return total * gift.amount
end

return {
	["the gifts run from 5 minutes to 3.5 hours"] = function()
		assert(gifts[1].minutes == 5)
		assert(gifts[#gifts].minutes == 210)
	end,

	["every gift beats the one before it of its kind"] = function()
		local coins, spores = 0, 0
		local boosts: { [string]: number } = {}
		for _, gift in gifts do
			if gift.kind == "coins" then
				assert(gift.amount > coins, `gift {gift.index} is not better`)
				coins = gift.amount
			elseif gift.kind == "boost" then
				local kind = gift.boost :: string
				local worth = (gift.amount - 1) * gift.boostMinutes :: number
				assert(worth > (boosts[kind] or 0), `gift {gift.index} is not better`)
				boosts[kind] = worth
			else
				local worth = expectedPower(gift)
				assert(worth > spores, `gift {gift.index} is not better`)
				spores = worth
			end
		end
	end,

	["a gift opens exactly on its minute, and only once"] = function()
		local state = Rewards.newState()
		Rewards.restart(state, 1000)
		state.playSeconds = 299.9
		assert(not Rewards.claim(state, gifts[1]))
		state.playSeconds = 300
		assert(Rewards.claim(state, gifts[1]))
		assert(not Rewards.claim(state, gifts[1]))
		assert(Rewards.status(gifts[1], state.playSeconds, state.claimed) == "claimed")
	end,

	["gifts can be opened late and in any order"] = function()
		local state = Rewards.newState()
		state.playSeconds = 20 * 60
		assert(#Rewards.ready(gifts, state.playSeconds, state.claimed) == 3)
		assert(Rewards.claim(state, gifts[3]))
		local left = Rewards.ready(gifts, state.playSeconds, state.claimed)
		assert(#left == 2 and left[1].index == 1 and left[2].index == 2)
	end,

	["the next gift is the one being counted down to, none after the last"] = function()
		local nextGift = assert(Rewards.next(gifts, 300))
		assert(nextGift.index == 2)
		assert(Rewards.next(gifts, 210 * 60) == nil)
	end,

	["a set expires on its reset time, and a new player has none yet"] = function()
		local state = Rewards.newState()
		assert(Rewards.isExpired(state, 5000, 100))
		Rewards.restart(state, 5000)
		assert(not Rewards.isExpired(state, 5099, 100))
		assert(Rewards.isExpired(state, 5100, 100))
	end,

	["a new set forgets play time and opened gifts"] = function()
		local state = Rewards.newState()
		state.playSeconds = 300
		Rewards.claim(state, gifts[1])
		Rewards.restart(state, 9000)
		assert(state.playSeconds == 0 and next(state.claimed) == nil and state.startedAt == 9000)
	end,

	["coin gifts follow the best zone, and new players get Zone 1's"] = function()
		local zones = { { coinsPerClear = 170 }, { coinsPerClear = 467.5 } }
		local gift: Rewards.Gift = { index = 1, minutes = 5, kind = "coins", amount = 2 }
		assert(Rewards.coins(gift, 0, zones, 1, 1) == 340)
		assert(Rewards.coins(gift, 2, zones, 1, 1) == 934)
		assert(Rewards.coins(gift, 0, zones, 3, 1) == 1020)
		assert(Rewards.coins(gift, 99, zones, 1, 1) == 934)
	end,

	["saves from before the gifts load with an empty set, newer ones keep it"] = function()
		local old = assert(Profile.load({ schemaVersion = 1, coins = 5 }, 10, "m1"))
		assert(old.coins == 5 and old.rewards.playSeconds == 0)
		local saved = { playSeconds = 900, startedAt = 50, claimed = { ["1"] = true } }
		local kept = assert(Profile.load({ schemaVersion = 1, rewards = saved }, 10, "m1"))
		assert(kept.rewards.playSeconds == 900 and kept.rewards.claimed["1"])
		local broken = assert(Profile.load({ schemaVersion = 1, rewards = {} }, 10, "m1"))
		assert(broken.rewards.startedAt == 0 and broken.rewards.claimed)
	end,

	["countdown text"] = function()
		assert(Format.clock(0) == "0:00")
		assert(Format.clock(0.2) == "0:01")
		assert(Format.clock(300) == "5:00")
		assert(Format.clock(12599) == "3:29:59")
	end,
}
