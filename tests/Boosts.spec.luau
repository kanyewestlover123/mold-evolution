--!strict
local Boosts = require("../src/shared/Core/Boosts")
local Profile = require("../src/shared/Core/Profile")

return {
	["a boost runs for exactly its time, then everything is back to x1"] = function()
		local state: Boosts.State = {}
		assert(Boosts.multiplier(state, "training") == 1)
		Boosts.add(state, "training", 2, 300)
		assert(not Boosts.tick(state, 299))
		assert(Boosts.multiplier(state, "training") == 2)
		assert(Boosts.multiplier(state, "coins") == 1)
		assert(Boosts.tick(state, 1))
		assert(Boosts.multiplier(state, "training") == 1)
		assert(not Boosts.tick(state, 1))
	end,

	["the same boost again adds its minutes, it does not multiply"] = function()
		local state: Boosts.State = {}
		Boosts.add(state, "xp", 2, 300)
		Boosts.add(state, "xp", 2, 300)
		local multiplier, left = Boosts.active(state, "xp")
		assert(multiplier == 2 and left == 600)
	end,

	["a weaker boost waits for the stronger one"] = function()
		local state: Boosts.State = {}
		Boosts.add(state, "training", 2, 300)
		Boosts.add(state, "training", 3, 60)
		assert(Boosts.multiplier(state, "training") == 3)
		assert(Boosts.tick(state, 60))
		local multiplier, left = Boosts.active(state, "training")
		assert(multiplier == 2 and left == 300)
	end,

	["old saves load with no boosts, newer ones keep theirs"] = function()
		local old = assert(Profile.load({ schemaVersion = 1 }, 10, "m1"))
		assert(Boosts.multiplier(old.boosts, "coins") == 1)
		local saved = { coins = { ["2"] = 120 } }
		local kept = assert(Profile.load({ schemaVersion = 1, boosts = saved }, 10, "m1"))
		assert(Boosts.multiplier(kept.boosts, "coins") == 2)
	end,
}
