--!strict
-- Boosts: timed boosts from playtime gifts ("2x training speed for 5 minutes").
--
-- They count down only while the player is in the game, and multiply on top of the
-- paid boosts and VIP. Time left is saved per kind and multiplier: opening the same
-- boost again adds its minutes, and a weaker one waits until the stronger one ends,
-- so no minute is ever lost. Pure.

local Boosts = {}

export type Kind = "training" | "coins" | "xp"
-- Seconds left by kind, then by multiplier as a string (safe to save).
export type State = { [string]: { [string]: number } }

Boosts.kinds = { "training", "coins", "xp" } :: { Kind }

function Boosts.add(state: State, kind: string, multiplier: number, seconds: number)
	local timers = state[kind]
	if not timers then
		timers = {}
		state[kind] = timers
	end
	local key = tostring(multiplier)
	timers[key] = (timers[key] or 0) + seconds
end

--- The boost running now and its seconds left: (1, 0) when there is none.
function Boosts.active(state: State, kind: string): (number, number)
	local best, left = 1, 0
	for key, seconds in state[kind] or {} do
		local multiplier = tonumber(key) or 1
		if multiplier > best and seconds > 0 then
			best, left = multiplier, seconds
		end
	end
	return best, left
end

function Boosts.multiplier(state: State, kind: string): number
	return (Boosts.active(state, kind))
end

--- Run every kind's active boost down. True if one ended.
function Boosts.tick(state: State, seconds: number): boolean
	local ended = false
	for _, kind in Boosts.kinds do
		local multiplier, left = Boosts.active(state, kind)
		if left > seconds then
			state[kind][tostring(multiplier)] = left - seconds
		elseif left > 0 then
			state[kind][tostring(multiplier)] = nil
			ended = true
		end
	end
	return ended
end

return Boosts
