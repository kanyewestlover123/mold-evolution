--!strict
-- Economy: mold prices, boosts, spore slots and kill rewards.

local Economy = {}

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

export type RewardParams = {
	coinsPerHealth: number,
	xpPerSmallPerZone: number,
	xpMediumMult: number,
	xpBossMult: number,
}

export type UnitKind = "small" | "medium" | "boss"

--- Coins and XP for infecting one unit.
--- coins = unit health x coinsPerHealth x coin boost x VIP coin multiplier
--- xp    = xpPerSmall x zone # x kind multiplier x VIP XP multiplier
function Economy.unitReward(
	zoneIndex: number,
	kind: UnitKind,
	unitHealth: number,
	params: RewardParams,
	coinBoost: number,
	vipCoinMult: number,
	vipXpMult: number
): (number, number)
	local coins = unitHealth * params.coinsPerHealth * coinBoost * vipCoinMult
	local kindMult = if kind == "boss"
		then params.xpBossMult
		elseif kind == "medium" then params.xpMediumMult
		else 1
	local xp = params.xpPerSmallPerZone * zoneIndex * kindMult * vipXpMult
	return math.floor(coins), xp
end

--- Coins offered at the end of a fully cleared zone.
function Economy.zonePayout(baseCoins: number, coinBoost: number, vipCoinMult: number): number
	return math.floor(baseCoins * coinBoost * vipCoinMult)
end

--- Is zone `zoneIndex` open to a player who has cleared up to `zonesCleared`?
function Economy.zoneUnlocked(zoneIndex: number, zonesCleared: number): boolean
	return zoneIndex >= 1 and zoneIndex <= zonesCleared + 1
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
