--!strict
local Profile = require("../src/shared/Core/Profile")

return {
	["a new player gets defaults with the free Bread mold equipped"] = function()
		local d = assert(Profile.load(nil, 10, "mold_01_bread"))
		assert(d.ownedMolds.mold_01_bread and d.equippedMold == "mold_01_bread")
		assert(d.trainedIS == 10 and d.coins == 0 and d.schemaVersion == Profile.SCHEMA_VERSION)
	end,

	["missing and wrongly typed fields are repaired, good ones kept"] = function()
		local d = assert(
			Profile.load(
				{ schemaVersion = 1, coins = 500, xp = "lots", purchases = { vip = true } },
				10,
				"m1"
			)
		)
		assert(d.coins == 500)
		assert(d.xp == 0)
		assert(d.purchases.vip == true and d.purchases.trainingBoostSteps == 0)
	end,

	["equipped mold that is not owned falls back to the free one"] = function()
		local d = assert(
			Profile.load(
				{ schemaVersion = 1, ownedMolds = { m1 = true }, equippedMold = "m9" },
				10,
				"m1"
			)
		)
		assert(d.equippedMold == "m1")
	end,

	["data from a newer schema is refused, never overwritten"] = function()
		local d, err = Profile.load({ schemaVersion = Profile.SCHEMA_VERSION + 1 }, 10, "m1")
		assert(d == nil and err ~= nil)
	end,

	["receipts are remembered and capped"] = function()
		local d = assert(Profile.load(nil, 10, "m1"))
		for i = 1, Profile.MAX_RECEIPTS + 10 do
			Profile.rememberReceipt(d, tostring(i))
		end
		assert(#d.purchases.receipts == Profile.MAX_RECEIPTS)
		assert(Profile.hasReceipt(d, tostring(Profile.MAX_RECEIPTS + 10)))
		assert(not Profile.hasReceipt(d, "1"))
	end,

	["broken saved numbers are repaired on load"] = function()
		local d =
			assert(Profile.load({ schemaVersion = 1, coins = 1e300, trainedIS = 0 / 0 }, 10, "m1"))
		assert(d.coins == 2 ^ 53 - 1, "coins are capped at 2^53 - 1")
		assert(d.trainedIS == 10, "NaN strength resets to the starting strength")
		d = assert(
			Profile.load({ schemaVersion = 1, coins = 12.7, trainedIS = math.huge }, 10, "m1")
		)
		assert(d.coins == 12 and d.trainedIS == 10)
	end,
}
