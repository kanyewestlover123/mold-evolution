--!strict
-- Absorb: the pure rules of the training animation (orbs fly from the training
-- object into the mold). Looks only: it never changes strength. Tuned in
-- GameConfig.absorb, drawn by the client's AbsorbController.

local GameConfig = if script
	then require(script.Parent.Parent.Config.GameConfig)
	else require("../Config/GameConfig")

local Absorb = {}
local config = GameConfig.absorb

--- The look of a pad: its tier, or the top tier for the VIP altar.
function Absorb.tier(pad: string): number
	local top = #config.orbs
	return if pad == "vip" then top else math.clamp(tonumber(pad) or 1, 1, top)
end

function Absorb.hasTrail(tier: number): boolean
	return tier >= config.trailTier
end

--- Tiers with the ring flash and the screen shake.
function Absorb.isBig(tier: number): boolean
	return tier >= config.bigTier
end

--- Orbs in one wave. `recentGains` counts the gains of the last busySeconds, this
--- one included: fast training splits one wave's orbs between them instead of
--- adding more. Every gain shows at least one orb while there is room in the air.
function Absorb.orbCount(tier: number, recentGains: number, inFlight: number): number
	local share = math.ceil(config.orbs[tier] / math.max(1, recentGains))
	return math.clamp(share, 0, math.max(0, config.maxInFlight - inFlight))
end

--- Seconds between two orbs of a wave.
function Absorb.stagger(count: number): number
	return math.min(config.stagger, config.streamSeconds / math.max(1, count))
end

--- Landings closer together than this share one pulse; longer while training fast.
function Absorb.mergeSeconds(recentGains: number): number
	return config.mergeSeconds * math.max(1, recentGains)
end

--- Mold scale `elapsed` seconds into a pulse that began at scale `from`. A new
--- pulse starts from the current scale, so restarts never pass 1 + swell.
function Absorb.swell(from: number, elapsed: number): number
	local peak = 1 + config.swell
	if elapsed < config.swellRise then
		return from + (peak - from) * math.max(0, elapsed) / config.swellRise
	end
	local fall = math.min(1, (elapsed - config.swellRise) / config.swellFall)
	return 1 + config.swell * (1 - fall) ^ 2
end

--- Height factor of the hit training object: down, past its full height, settled.
function Absorb.squash(elapsed: number): number
	local t = elapsed / config.squashSeconds
	if t <= 0 or t >= 1 then
		return 1
	end
	return 1 - config.squash * math.sin(t * math.pi * 3) * (1 - t) ^ 1.5
end

--- Blip playback speed: higher at higher tiers.
function Absorb.pitch(tier: number): number
	local fraction = (tier - 1) / (#config.orbs - 1)
	return config.pitchLow + (config.pitchHigh - config.pitchLow) * fraction
end

return Absorb
