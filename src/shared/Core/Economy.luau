--!strict
-- Economy: mold prices, boosts, spore slots, XP per unit, payouts and teleports.

local Economy = {}

-- Coins are saved and compared as whole numbers. A Luau number (a double) holds
-- every whole number exactly only up to 2^53 - 1, so balances never go past it.
-- The sheet keeps every payout and price far below this (tests/Balance.spec.luau).
Economy.MAX_COINS = 2 ^ 53 - 1

--- A coin balance made safe to store: a finite whole number from 0 to MAX_COINS.
--- Anything else (NaN, infinity, a fraction, a string) becomes the nearest safe value.
function Economy.cleanCoins(coins: unknown): number
	if typeof(coins) ~= "number" or coins ~= coins then
		return 0
	end
	return math.clamp(math.floor(coins), 0, Economy.MAX_COINS)
end

--- Balance after earning `amount` coins: rounded down, never above MAX_COINS.
--- A negative or broken amount earns nothing.
function Economy.addCoins(coins: number, amount: number): number
	if amount ~= amount or amount <= 0 then
		return Economy.cleanCoins(coins)
	end
	return Economy.cleanCoins(
		Economy.cleanCoins(coins) + math.floor(math.min(amount, Economy.MAX_COINS))
	)
end

export type SlotRules = { start: number, vipBonus: number, cap: number }

--- Mold price after the VIP discount, rounded down to whole coins.
function Economy.moldPrice(price: number, isVip: boolean, vipDiscount: number): number
	if isVip then
		return math.floor(price * (1 - vipDiscount))
	end
	return price
end

--- Boosts stack additively: each step owned adds +1x (3 steps = 4x).
function Economy.boostMultiplier(stepsOwned: number): number
	return 1 + math.max(0, stepsOwned)
end

--- Can the player buy boost step `step` (1-based)? Steps are bought in order.
function Economy.canBuyBoostStep(stepsOwned: number, step: number, maxSteps: number): boolean
	return step == stepsOwned + 1 and step <= maxSteps
end

--- Steps owned after one more paid boost purchase. Every purchase adds +1x,
--- even if two prompts for the same step were open at once, so a second
--- payment is never swallowed. Capped at maxSteps.
function Economy.addBoostStep(stepsOwned: number, maxSteps: number): number
	return math.min(math.max(0, stepsOwned) + 1, maxSteps)
end

--- Equip slots: start + VIP bonus + purchased fill, never above the cap.
function Economy.slotCount(isVip: boolean, filledToCap: boolean, rules: SlotRules): number
	if filledToCap then
		return rules.cap
	end
	local slots = rules.start + (if isVip then rules.vipBonus else 0)
	return math.min(slots, rules.cap)
end

--- How many slots the fill product would add. 0 means do not sell it.
function Economy.missingSlots(isVip: boolean, filledToCap: boolean, rules: SlotRules): number
	return rules.cap - Economy.slotCount(isVip, filledToCap, rules)
end

export type XpParams = {
	xpPerSmallPerZone: number,
	xpMediumMult: number,
	xpBossMult: number,
}

export type UnitKind = "small" | "medium" | "boss"

--- XP for infecting one unit (granted at once). Units drop no coins: coins
--- come only from cashing out a cleared zone (zonePayout).
--- xp = xpPerSmall x zone # x kind multiplier x VIP XP multiplier
function Economy.unitXp(
	zoneIndex: number,
	kind: UnitKind,
	params: XpParams,
	vipXpMult: number
): number
	local kindMult = if kind == "boss"
		then params.xpBossMult
		elseif kind == "medium" then params.xpMediumMult
		else 1
	return params.xpPerSmallPerZone * zoneIndex * kindMult * vipXpMult
end

--- Coins offered at the end of a fully cleared zone.
function Economy.zonePayout(baseCoins: number, coinBoost: number, vipCoinMult: number): number
	return math.floor(baseCoins * coinBoost * vipCoinMult)
end

--- Coins to teleport straight to zone `zoneIndex` and start a run there,
--- skipping the zones before it. Zone 1 is never a teleport (walk in from the
--- hub), so it returns nil, as does a zone that does not exist.
--- price = factor x the base payout for clearing the zone before it.
function Economy.teleportPrice(
	zoneIndex: number,
	zones: { { coinsPerClear: number } },
	factor: number
): number?
	if zoneIndex < 2 or zoneIndex > #zones or zoneIndex % 1 ~= 0 then
		return nil
	end
	return math.floor(zones[zoneIndex - 1].coinsPerClear * factor)
end

--- Can a player teleport to `zoneIndex`? They must have cleared the zone
--- before it at least once and have the coins.
function Economy.canTeleport(
	zoneIndex: number,
	zonesCleared: number,
	coins: number,
	zones: { { coinsPerClear: number } },
	factor: number
): (boolean, string?)
	local price = Economy.teleportPrice(zoneIndex, zones, factor)
	if not price then
		return false, "unknown"
	end
	if zonesCleared < zoneIndex - 1 then
		return false, "locked"
	end
	if coins < price then
		return false, "coins"
	end
	return true, nil
end

return Economy
