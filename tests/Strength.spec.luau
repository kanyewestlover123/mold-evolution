--!strict
local Strength = require("../src/shared/Core/Strength")
local Progression = require("../src/shared/Core/Progression")
local Balance = require("../src/shared/Config/Balance")

local params = Balance.params

return {
	["mold 5 (x100), spore power 20, 10 rebirths, no VIP = training multiplier 2,520"] = function()
		local m = Strength.trainingMultiplier(Balance.molds[5].multiplier, 20, 10, 1)
		assert(math.abs(m - 2520) < 1e-6, `got {m}`)
	end,

	["VIP multiplies the training multiplier by 1.25"] = function()
		local base = Strength.trainingMultiplier(1, 0, 0, 1)
		local vip = Strength.trainingMultiplier(1, 0, 0, params.vipMultiplier)
		assert(math.abs(vip / base - 1.25) < 1e-9)
	end,

	["strength only grows by training: the multiplier scales a rep, not strength"] = function()
		local m = Strength.trainingMultiplier(Balance.molds[2].multiplier, 0, 0, 1)
		assert(Progression.gainPerRep(1, 1, 1, m) == 10)
		assert(Progression.gainPerRep(1, 1, 1, 1) == 1)
	end,

	["gold is x2 and rainbow is x4 of the spore's base power"] = function()
		local rp = { Rare = 8 }
		assert(Strength.sporePower({ { rarity = "Rare", variant = "normal" } }, rp, params) == 8)
		assert(Strength.sporePower({ { rarity = "Rare", variant = "gold" } }, rp, params) == 16)
		assert(Strength.sporePower({ { rarity = "Rare", variant = "rainbow" } }, rp, params) == 32)
	end,

	["spore power is the sum of equipped spores"] = function()
		local rp = { Common = 1, Epic = 20 }
		local p = Strength.sporePower({
			{ rarity = "Common", variant = "normal" },
			{ rarity = "Epic", variant = "gold" },
		}, rp, params)
		assert(p == 41)
	end,

	["rebirth targets and XP stay in sync across the first four cycles"] = function()
		assert(Progression.xpToMax(params, 0) == 850)
		for rebirths, target in { 100, 125, 175, 225 } do
			local count = rebirths - 1
			local maximum = Progression.xpToMax(params, count)
			assert(Progression.rebirthLevel(count) == target)
			assert(Progression.levelFromXp(maximum, maximum, count) == target)
			assert(not Progression.canRebirth(target - 1, count))
			assert(Progression.canRebirth(target, count))
		end
	end,

	["level is 0 at 0 XP, 100 at full XP, never above"] = function()
		assert(Progression.levelFromXp(0, 850) == 0)
		assert(Progression.levelFromXp(850, 850) == 100)
		assert(Progression.levelFromXp(5000, 850) == 100)
		assert(Progression.levelFromXp(425, 850) == 50)
	end,

	["XP stops at the level 100 amount"] = function()
		assert(Progression.addXp(800, 100, 850) == 850)
	end,

	["rebirth needs exactly level 100"] = function()
		assert(not Progression.canRebirth(99))
		assert(Progression.canRebirth(100))
	end,

	["training boost and the multiplier both scale a rep"] = function()
		assert(Progression.gainPerRep(4, 1, 3, 1) == 12)
		assert(Progression.gainPerRep(4, 1, 3, 2.5) == 30)
	end,

	["Wet Sponge needs 2 rebirths; VIP altar needs VIP, not rebirths"] = function()
		local sponge = Balance.training[2]
		assert(not Progression.canUseTraining(sponge, 1, true))
		assert(Progression.canUseTraining(sponge, 2, false))
		assert(Progression.canUseTraining(Balance.vipTraining, 0, true))
		assert(not Progression.canUseTraining(Balance.vipTraining, 999, false))
	end,
}
