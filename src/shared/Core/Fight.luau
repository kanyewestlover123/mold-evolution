--!strict
-- Fight: one player's attempt at one zone. Pure state machine, no Instances.
--
-- Rules (CLAUDE.md, Core fight rules):
-- * 7 units: 4 small, 2 medium, 1 boss (counts come from the sheet).
-- * A unit inside the aura loses aura damage per second. Empty = infected.
-- * Touching a non-infected unit costs a share of the player's bar, then a
--   short invulnerability window. Boss share is bigger.
-- * No regeneration during an attempt; units never heal.
-- * Health at 0 = disinfected: full bar again, infected units STAY infected,
--   partially drained units go back to full.
-- * Infecting every unit clears the zone.
--
-- Positions are flat studs relative to the arena centre (x, z). The caller
-- gets unit positions from the movement simulation and the player position from the
-- character, so this module never sees a Vector3.

local Aura = if script then require(script.Parent.Aura) else require("./Aura")

local Fight = {}

export type UnitKind = "small" | "medium" | "boss"

export type Unit = {
	kind: UnitKind,
	maxHealth: number,
	health: number,
	infected: boolean,
	hitShare: number, -- share of the player's bar per touch (0.08 = 8%)
	radius: number,
}

export type State = {
	zoneIndex: number,
	units: { Unit },
	health: number,
	maxHealth: number,
	invulnerableUntil: number,
	cleared: boolean,
}

export type Event =
	{ kind: "infected", unit: number }
	| { kind: "hit", unit: number, damage: number }
	| { kind: "disinfected" }
	| { kind: "cleared" }

export type ZoneDef = {
	index: number,
	smallHealth: number,
	mediumHealth: number,
	bossHealth: number,
	smallHit: number,
	mediumHit: number,
	bossHit: number,
}

export type Counts = { small: number, medium: number, boss: number }
export type Radii = { small: number, medium: number, boss: number }

export type Rules = {
	auraRadius: number,
	bodyRadius: number,
	invulnerableSeconds: number,
	spawnProtectSeconds: number, -- no hits right after being disinfected
}

local function makeUnit(kind: UnitKind, zone: ZoneDef, radii: Radii): Unit
	local health = if kind == "boss"
		then zone.bossHealth
		elseif kind == "medium" then zone.mediumHealth
		else zone.smallHealth
	local hit = if kind == "boss"
		then zone.bossHit
		elseif kind == "medium" then zone.mediumHit
		else zone.smallHit
	return {
		kind = kind,
		maxHealth = health,
		health = health,
		infected = false,
		hitShare = hit,
		radius = radii[kind],
	}
end

--- New attempt. Units are ordered small, then medium, then boss.
function Fight.new(zone: ZoneDef, counts: Counts, radii: Radii, maxHealth: number): State
	local units: { Unit } = {}
	for _ = 1, counts.small do
		table.insert(units, makeUnit("small", zone, radii))
	end
	for _ = 1, counts.medium do
		table.insert(units, makeUnit("medium", zone, radii))
	end
	for _ = 1, counts.boss do
		table.insert(units, makeUnit("boss", zone, radii))
	end
	return {
		zoneIndex = zone.index,
		units = units,
		health = maxHealth,
		maxHealth = maxHealth,
		invulnerableUntil = 0,
		cleared = false,
	}
end

--- Disinfected: full bar, partial progress lost, infected units stay infected.
function Fight.disinfect(state: State)
	state.health = state.maxHealth
	state.invulnerableUntil = 0
	for _, u in state.units do
		if not u.infected then
			u.health = u.maxHealth
		end
	end
end

local function dist2(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = ax - bx, az - bz
	return dx * dx + dz * dz
end

--- Advance the attempt by dt seconds at time `now`.
--- xs/zs: unit positions (same order as state.units). px/pz: the player.
--- damagePerSecond: aura drain per unit.
function Fight.step(
	state: State,
	now: number,
	dt: number,
	px: number,
	pz: number,
	xs: { number },
	zs: { number },
	damagePerSecond: number,
	rules: Rules
): { Event }
	local events: { Event } = {}
	if state.cleared or dt <= 0 then
		return events
	end

	-- 1. Aura drain
	for i, u in state.units do
		if not u.infected and Aura.overlaps(px - xs[i], pz - zs[i], rules.auraRadius, u.radius) then
			u.health = math.max(0, u.health - damagePerSecond * dt)
			if u.health <= 0 then
				u.infected = true
				table.insert(events, { kind = "infected", unit = i })
			end
		end
	end
	if #events > 0 then
		local remaining = false
		for _, u in state.units do
			if not u.infected then
				remaining = true
				break
			end
		end
		if not remaining then
			state.cleared = true
			state.health = state.maxHealth
			table.insert(events, { kind = "cleared" })
			return events
		end
	end

	-- 2. Collision: one hit per invulnerability window, the biggest overlapping unit
	if now >= state.invulnerableUntil then
		local worst: number? = nil
		for i, u in state.units do
			if not u.infected then
				local reach = rules.bodyRadius + u.radius
				if dist2(px, pz, xs[i], zs[i]) <= reach * reach then
					if worst == nil or u.hitShare > state.units[worst].hitShare then
						worst = i
					end
				end
			end
		end
		if worst then
			local damage = state.maxHealth * state.units[worst].hitShare
			state.health = math.max(0, state.health - damage)
			state.invulnerableUntil = now + rules.invulnerableSeconds
			table.insert(events, { kind = "hit", unit = worst, damage = damage })
			if state.health <= 0 then
				Fight.disinfect(state)
				state.invulnerableUntil = now + rules.spawnProtectSeconds
				table.insert(events, { kind = "disinfected" })
			end
		end
	end

	return events
end

return Fight
