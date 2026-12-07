--!strict
local Absorb = require("../src/shared/Core/Absorb")
local GameConfig = require("../src/shared/Config/GameConfig")
local Balance = require("../src/shared/Config/Balance")

local config = GameConfig.absorb

return {
	["absorb: every training tier has its orbs, and the counts match Lord's spec"] = function()
		assert(#config.orbs == #Balance.training and #config.orbSize == #Balance.training)
		for tier = 1, #config.orbs do
			local full = Absorb.orbCount(tier, 1, 0)
			assert(full == config.orbs[tier], `tier {tier}: {full}`)
			assert(tier == 1 or full >= config.orbs[tier - 1])
			if tier <= 3 then
				assert(full >= 2 and full <= 5)
			elseif tier >= 8 then
				assert(full >= 10 and full <= 14)
			end
			assert(Absorb.hasTrail(tier) == (tier >= 4))
			assert(Absorb.isBig(tier) == (tier >= 8))
		end
	end,

	["absorb: the VIP altar looks like tier 10, unknown pads like tier 1"] = function()
		assert(Absorb.tier("vip") == 10 and Absorb.tier("10") == 10)
		assert(Absorb.tier("4") == 4 and Absorb.tier("?") == 1)
	end,

	["absorb: fast training cuts the wave down but still shows an orb"] = function()
		assert(Absorb.orbCount(10, 3, 0) == 5)
		assert(Absorb.orbCount(1, 3, 0) == 1)
		assert(Absorb.orbCount(10, 50, 0) == 1)
		assert(Absorb.mergeSeconds(3) > Absorb.mergeSeconds(1))
	end,

	["absorb: the air never holds more than the cap"] = function()
		assert(Absorb.orbCount(10, 1, config.maxInFlight - 2) == 2)
		assert(Absorb.orbCount(10, 1, config.maxInFlight + 5) == 0)
	end,

	["absorb: standing still gets the full wave, landed before the next gain"] = function()
		assert(config.busySeconds < 1)
		for tier, orbs in config.orbs do
			local last = config.launchDelay
				+ (orbs - 1) * Absorb.stagger(orbs)
				+ config.flightSeconds
			assert(last < 1, `tier {tier} takes {last}s`)
		end
	end,

	["absorb: on tiers 1-3 every orb gets its own pulse"] = function()
		for tier = 1, 3 do
			assert(Absorb.stagger(config.orbs[tier]) > Absorb.mergeSeconds(1))
		end
	end,

	["absorb: restarted pulses never pass the peak and always return to 1"] = function()
		local peak = 1 + config.swell
		local scale, since = 1, 0
		for step = 1, 600 do
			since += 1 / 60
			scale = Absorb.swell(1, since)
			if step % 3 == 0 then
				scale, since = Absorb.swell(scale, 0), 0
			end
			assert(scale >= 1 and scale <= peak + 1e-9)
		end
		assert(math.abs(Absorb.swell(1, config.swellRise) - peak) < 1e-9)
		assert(Absorb.swell(peak, config.swellRise + config.swellFall) == 1)
		assert(Absorb.swell(1.03, 10) == 1)
	end,

	["absorb: the object goes down first, springs past full height, then settles"] = function()
		local s = config.squashSeconds
		assert(Absorb.squash(0) == 1 and Absorb.squash(s) == 1 and Absorb.squash(99) == 1)
		assert(Absorb.squash(s * 0.15) < 0.9)
		assert(Absorb.squash(s * 0.5) > 1)
	end,

	["absorb: the blip is higher at higher tiers"] = function()
		for tier = 2, #config.orbs do
			assert(Absorb.pitch(tier) > Absorb.pitch(tier - 1))
		end
	end,
}
