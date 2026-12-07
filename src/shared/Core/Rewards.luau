--!strict
-- Rewards: the playtime gifts (balance.xlsx "Rewards" tab, 5 minutes to 3.5 hours).
--
-- A player works through one set of gifts at a time. Play time is saved, so leaving
-- or crashing never loses progress. The set is replaced `rewardResetHours` after it
-- started, whether or not it was finished. Gifts that were ready but not opened are
-- handed over first (RewardService), so a reset never takes anything away.
-- Pure: the clock is passed in.

local Economy = if script then require(script.Parent.Economy) else require("./Economy")

local Rewards = {}

export type Gift = {
	index: number,
	minutes: number,
	kind: string, -- "coins" | "boost" | "egg" | "spore"
	amount: number,
	egg: number?,
	rarity: string?,
	variant: string?,
	boost: string?, -- Boosts.Kind; `amount` is the multiplier
	boostMinutes: number?,
}

export type State = {
	playSeconds: number, -- played in this set
	startedAt: number, -- os.time() when the set started, 0 = never
	claimed: { [string]: boolean }, -- by gift index as a string (safe to save)
}

export type Status = "claimed" | "ready" | "waiting"

function Rewards.newState(): State
	return { playSeconds = 0, startedAt = 0, claimed = {} }
end

function Rewards.isExpired(state: State, now: number, resetSeconds: number): boolean
	return state.startedAt <= 0 or now - state.startedAt >= resetSeconds
end

--- Start a fresh set.
function Rewards.restart(state: State, now: number)
	state.playSeconds = 0
	state.startedAt = now
	state.claimed = {}
end

--- Seconds of play left until the gift opens, never below 0.
function Rewards.remaining(gift: Gift, playSeconds: number): number
	return math.max(0, gift.minutes * 60 - playSeconds)
end

function Rewards.status(gift: Gift, playSeconds: number, claimed: { [string]: boolean }): Status
	if claimed[tostring(gift.index)] then
		return "claimed"
	end
	return if Rewards.remaining(gift, playSeconds) <= 0 then "ready" else "waiting"
end

--- Every gift that can be opened now, earliest first.
function Rewards.ready(
	gifts: { Gift },
	playSeconds: number,
	claimed: { [string]: boolean }
): { Gift }
	local list = {}
	for _, gift in gifts do
		if Rewards.status(gift, playSeconds, claimed) == "ready" then
			table.insert(list, gift)
		end
	end
	return list
end

--- The gift the player is counting down to, or nil once all are ready or opened.
function Rewards.next(gifts: { Gift }, playSeconds: number): Gift?
	for _, gift in gifts do
		if Rewards.remaining(gift, playSeconds) > 0 then
			return gift
		end
	end
	return nil
end

--- Mark a ready gift as opened. False (and no change) if it is not ready, so a
--- gift can never pay out twice.
function Rewards.claim(state: State, gift: Gift): boolean
	if Rewards.status(gift, state.playSeconds, state.claimed) ~= "ready" then
		return false
	end
	state.claimed[tostring(gift.index)] = true
	return true
end

--- Coins in a coin gift: `amount` cash-outs of the player's best cleared zone
--- (Zone 1 for new players), with the same coin boost and VIP bonus.
function Rewards.coins(
	gift: Gift,
	zonesCleared: number,
	zones: { { coinsPerClear: number } },
	coinBoost: number,
	vipCoinMult: number
): number
	local zone = zones[math.clamp(zonesCleared, 1, #zones)]
	return gift.amount * Economy.zonePayout(zone.coinsPerClear, coinBoost, vipCoinMult)
end

return Rewards
