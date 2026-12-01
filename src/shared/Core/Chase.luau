--!strict
-- Chase: how one player's units move. Pure state machine, no Instances.
--
-- Each unit has a small brain:
--
--   patrol  -> follows its zone's attack pattern (the `patrol` function the
--              caller passes, normally Core/Patterns), so every
--              zone keeps its own look while nobody is close.
--   chase   -> walks at the player. Slower than the player, so you can
--              always back off and keep it inside your aura (weaving).
--   windup  -> stops and telegraphs an attack, aiming at you. The aim locks
--              for the last `aimLock` seconds, so a sidestep at the end dodges.
--   lunge   -> dashes along the locked aim for `lungeDistance` studs.
--   recover -> stands still for a moment, then chases again (or patrols).
--
-- Only `maxEngaged` units chase at once (nearest first), so a fight reads as a
-- few attackers plus the zone's pattern, not a blob. A unit that cannot reach
-- you (pinned at its boundary) gives up and goes back to its pattern for a
-- while, so standing just outside the unit area is not a free drain.
--
-- Units stay inside `bounds`. The entrance side (+z) stays out of aura range of
-- the entrance strip (tests/Balance.spec checks it), and units do not engage
-- a player who is outside `bounds` grown by `engagePad`.
--
-- Positions are flat studs relative to the arena centre (x, z), the same frame
-- as Core/Fight. The server owns the brains and streams positions to the
-- owning client, which only draws them.

local Chase = {}

export type Mode = "patrol" | "chase" | "windup" | "lunge" | "recover"

export type KindTuning = {
	chaseSpeed: number, -- studs per second
	lungeRange: number, -- start a wind-up when the player is this close (centre to centre)
	windup: number, -- seconds
	lungeSpeed: number, -- studs per second
	lungeDistance: number, -- studs
	recover: number, -- seconds
}

export type Tuning = {
	small: KindTuning,
	medium: KindTuning,
	boss: KindTuning,
	returnSpeed: number, -- studs per second while walking back to the pattern
	aggroRadius: number, -- studs; units farther than this never engage
	maxEngaged: number, -- units that may chase at once
	aimLock: number, -- seconds at the end of a wind-up when the aim stops tracking
	engagePad: number, -- studs around `bounds` where the player can still be chased
	giveUpSeconds: number, -- pinned this long while chasing = go back to the pattern
	retreatSeconds: number, -- how long a unit that gave up stays on its pattern
	separation: number, -- studs of extra space kept between units
}

export type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }

export type Brain = {
	kind: "small" | "medium" | "boss",
	radius: number,
	x: number,
	z: number,
	mode: Mode,
	modeAt: number, -- time the current mode started
	aimX: number, -- unit vector of the wind-up / lunge direction
	aimZ: number,
	travelled: number, -- studs travelled this lunge
	pinned: number, -- seconds spent pinned while chasing
	calmUntil: number, -- will not engage before this time
	onPattern: boolean,
	tuning: KindTuning,
}

-- Where unit i would be on its pattern at time t, in studs from the centre.
export type Patrol = (i: number, t: number) -> (number, number)

export type Field = {
	patrol: Patrol,
	bounds: Bounds,
	lungeBounds: Bounds, -- `bounds` grown by engagePad: a lunge reaches anyone who can be chased
	tuning: Tuning,
	brains: { Brain },
}

Chase.MODES = { "patrol", "chase", "windup", "lunge", "recover" } :: { Mode }
local MODE_INDEX: { [Mode]: number } = {}
for i, m in Chase.MODES do
	MODE_INDEX[m] = i
end

--- The unit area of an arena, in studs from its centre. Sides and the far
--- wall leave `wallMargin`; the entrance side (+z) keeps enough clearance
--- for the largest aura, the widest unit and the lunge allowance.
function Chase.arenaBounds(
	arenaSize: number,
	unitMargin: number,
	wallMargin: number,
	patternLimit: number,
	entranceClearance: number
): Bounds
	local half = arenaSize / 2
	local side = half - wallMargin
	return {
		minX = -side,
		maxX = side,
		minZ = -side,
		-- Keep the enemy body out of reach even with the largest aura.
		maxZ = math.min((half - unitMargin) * patternLimit, half - entranceClearance - 1),
	}
end

local function clampToBounds(b: Bounds, x: number, z: number): (number, number)
	return math.clamp(x, b.minX, b.maxX), math.clamp(z, b.minZ, b.maxZ)
end

--- One brain per unit. `speedScale` is the zone's speed factor.
function Chase.new(
	patrol: Patrol,
	bounds: Bounds,
	tuning: Tuning,
	units: { { kind: "small" | "medium" | "boss", radius: number } },
	speedScale: number,
	now: number
): Field
	local brains: { Brain } = {}
	for i, u in units do
		local base = tuning[u.kind]
		-- Faster zones chase faster and wind up a little quicker. Lunge speed
		-- stays fixed so a lunge never skips past the player between two ticks.
		local soft = math.sqrt(speedScale)
		local t: KindTuning = {
			chaseSpeed = base.chaseSpeed * speedScale,
			lungeRange = base.lungeRange,
			windup = base.windup / soft,
			lungeSpeed = base.lungeSpeed,
			lungeDistance = base.lungeDistance,
			recover = base.recover / soft,
		}
		local x, z = clampToBounds(bounds, patrol(i, now))
		brains[i] = {
			kind = u.kind,
			radius = u.radius,
			x = x,
			z = z,
			mode = "patrol",
			modeAt = now,
			aimX = 0,
			aimZ = 1,
			travelled = 0,
			pinned = 0,
			calmUntil = 0,
			onPattern = true,
			tuning = t,
		}
	end
	local pad = tuning.engagePad
	return {
		patrol = patrol,
		bounds = bounds,
		lungeBounds = {
			minX = bounds.minX - pad,
			maxX = bounds.maxX + pad,
			minZ = bounds.minZ - pad,
			maxZ = bounds.maxZ + pad,
		},
		tuning = tuning,
		brains = brains,
	}
end

-- Studs a unit on its pattern may move in one step before it counts as a jump.
-- Far above any pattern's speed per tick, far below a jump across the arena.
local PATTERN_JUMP = 10

local function setMode(b: Brain, mode: Mode, now: number)
	b.mode = mode
	b.modeAt = now
	b.pinned = 0
	if mode == "lunge" then
		b.travelled = 0
	end
	if mode ~= "patrol" then
		b.onPattern = false
	end
end

--- Everyone back to their pattern (after the player is disinfected).
function Chase.calm(field: Field, now: number, seconds: number)
	for _, b in field.brains do
		setMode(b, "patrol", now)
		b.calmUntil = now + seconds
	end
end

local function engaged(b: Brain): boolean
	return b.mode ~= "patrol"
end

-- Move toward (tx, tz), kept inside `bounds`, by at most `step` studs.
-- A unit outside `bounds` (after a lunge) walks back in instead of snapping.
-- Returns studs actually moved.
local function moveToward(bounds: Bounds, b: Brain, tx: number, tz: number, step: number): number
	tx, tz = clampToBounds(bounds, tx, tz)
	local dx, dz = tx - b.x, tz - b.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 1e-6 then
		return 0
	end
	local f = math.min(1, step / d)
	b.x, b.z = b.x + dx * f, b.z + dz * f
	return d * f
end

local function aimAt(b: Brain, px: number, pz: number)
	local dx, dz = px - b.x, pz - b.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d > 1e-3 then
		b.aimX, b.aimZ = dx / d, dz / d
	end
end

--- Is the player somewhere units may chase them?
function Chase.inEngageArea(field: Field, px: number, pz: number): boolean
	local b = field.bounds
	local pad = field.tuning.engagePad
	return px >= b.minX - pad and px <= b.maxX + pad and pz >= b.minZ - pad and pz <= b.maxZ + pad
end

--- Advance every non-infected unit by dt at time `now`.
--- `alive[i]` false means unit i is infected (it no longer moves).
--- `canEngage` false keeps everyone on patrol (spawn protection, cleared zone).
function Chase.step(
	field: Field,
	now: number,
	dt: number,
	px: number,
	pz: number,
	alive: { boolean },
	canEngage: boolean
)
	if dt <= 0 then
		return
	end
	local tuning = field.tuning
	local brains = field.brains
	local n = #brains
	local playerIn = canEngage and Chase.inEngageArea(field, px, pz)

	-- 1. Who may engage: units already mid-attack keep their slot; free slots go
	-- to the nearest calm units in aggro range.
	local busy = 0
	for i, b in brains do
		if alive[i] and engaged(b) then
			if not playerIn and (b.mode == "chase" or b.mode == "recover") then
				setMode(b, "patrol", now)
			else
				busy += 1
			end
		end
	end
	if playerIn and busy < tuning.maxEngaged then
		local candidates: { number } = {}
		local dist: { [number]: number } = {}
		local aggro2 = tuning.aggroRadius * tuning.aggroRadius
		for i, b in brains do
			if alive[i] and b.mode == "patrol" and now >= b.calmUntil then
				local d2 = (px - b.x) ^ 2 + (pz - b.z) ^ 2
				if d2 <= aggro2 then
					table.insert(candidates, i)
					dist[i] = d2
				end
			end
		end
		table.sort(candidates, function(a, c)
			return dist[a] < dist[c]
		end)
		for k = 1, math.min(#candidates, tuning.maxEngaged - busy) do
			setMode(brains[candidates[k]], "chase", now)
		end
	end

	-- 2. Move
	for i, b in brains do
		if not alive[i] then
			continue
		end
		local kt = b.tuning
		local mode = b.mode
		if mode == "patrol" then
			local tx, tz = clampToBounds(field.bounds, field.patrol(i, now))
			-- Some patterns jump (lanes wrap at the edge, zone 20 switches
			-- pattern). Walk there instead of teleporting: a teleport would sweep
			-- through the player in the lag-compensated history and hit them.
			if b.onPattern and (tx - b.x) ^ 2 + (tz - b.z) ^ 2 > PATTERN_JUMP * PATTERN_JUMP then
				b.onPattern = false
			end
			if b.onPattern then
				b.x, b.z = tx, tz
			else
				moveToward(field.bounds, b, tx, tz, tuning.returnSpeed * dt)
				if (tx - b.x) ^ 2 + (tz - b.z) ^ 2 < 0.25 then
					b.onPattern = true
				end
			end
		elseif mode == "chase" then
			aimAt(b, px, pz)
			local d = math.sqrt((px - b.x) ^ 2 + (pz - b.z) ^ 2)
			if d <= kt.lungeRange then
				setMode(b, "windup", now)
			else
				local want = math.min(kt.chaseSpeed * dt, d)
				local moved = moveToward(field.bounds, b, px, pz, want)
				if moved < want * 0.3 then
					b.pinned += dt
					if b.pinned >= tuning.giveUpSeconds then
						setMode(b, "patrol", now)
						b.calmUntil = now + tuning.retreatSeconds
					end
				else
					b.pinned = 0
				end
			end
		elseif mode == "windup" then
			if now - b.modeAt < kt.windup - tuning.aimLock then
				aimAt(b, px, pz)
			end
			if now - b.modeAt >= kt.windup then
				setMode(b, "lunge", now)
			end
		elseif mode == "lunge" then
			local step = math.min(kt.lungeSpeed * dt, kt.lungeDistance - b.travelled)
			local moved =
				moveToward(field.lungeBounds, b, b.x + b.aimX * step, b.z + b.aimZ * step, step)
			b.travelled += step
			if b.travelled >= kt.lungeDistance - 1e-6 or moved < step * 0.5 then
				setMode(b, "recover", now)
			end
		elseif mode == "recover" then
			if now - b.modeAt >= kt.recover then
				setMode(b, if playerIn then "chase" else "patrol", now)
			end
		end
	end

	-- 3. Keep units from stacking. Winding-up and lunging units hold their line
	-- (they are the attack being read), so only the others are pushed.
	local gap = tuning.separation
	for i = 1, n do
		local a = brains[i]
		if not alive[i] then
			continue
		end
		for j = i + 1, n do
			local c = brains[j]
			if not alive[j] then
				continue
			end
			local dx, dz = c.x - a.x, c.z - a.z
			local want = a.radius + c.radius + gap
			local d2 = dx * dx + dz * dz
			if d2 < want * want then
				local d = math.sqrt(d2)
				if d < 1e-4 then
					dx, dz, d = 1, 0, 1
				end
				local push = (want - d) / 2
				local ox, oz = dx / d * push, dz / d * push
				local aFixed = a.mode == "lunge"
					or a.mode == "windup"
					or (a.mode == "patrol" and a.onPattern)
				local cFixed = c.mode == "lunge"
					or c.mode == "windup"
					or (c.mode == "patrol" and c.onPattern)
				if aFixed and cFixed then
					continue
				end
				if aFixed or cFixed then
					ox, oz = ox * 2, oz * 2 -- the free one takes the whole push
				end
				if not aFixed then
					a.x, a.z = clampToBounds(field.lungeBounds, a.x - ox, a.z - oz)
				end
				if not cFixed then
					c.x, c.z = clampToBounds(field.lungeBounds, c.x + ox, c.z + oz)
				end
			end
		end
	end
end

-- Snapshot wire format (one buffer per tick, owner only):
--   f64 server time, u8 count, then per unit:
--   i16 x (centistuds), i16 z (centistuds), u8 mode, u8 aim angle (256 steps)
local HEADER = 9
local PER_UNIT = 6

--- Pack positions, modes and aim for the owning client.
function Chase.encode(field: Field, now: number): buffer
	local n = #field.brains
	local buf = buffer.create(HEADER + n * PER_UNIT)
	buffer.writef64(buf, 0, now)
	buffer.writeu8(buf, 8, n)
	for i, b in field.brains do
		local o = HEADER + (i - 1) * PER_UNIT
		buffer.writei16(buf, o, math.clamp(math.round(b.x * 100), -32768, 32767))
		buffer.writei16(buf, o + 2, math.clamp(math.round(b.z * 100), -32768, 32767))
		buffer.writeu8(buf, o + 4, MODE_INDEX[b.mode])
		local a = math.atan2(b.aimZ, b.aimX)
		buffer.writeu8(buf, o + 5, math.round(a / (2 * math.pi) * 256) % 256)
	end
	return buf
end

export type UnitSnap = { x: number, z: number, mode: Mode, aimX: number, aimZ: number }
export type Snapshot = { t: number, units: { UnitSnap } }

--- Unpack a snapshot. Returns nil for a malformed buffer.
function Chase.decode(buf: buffer): Snapshot?
	local len = buffer.len(buf)
	if len < HEADER then
		return nil
	end
	local n = buffer.readu8(buf, 8)
	if len < HEADER + n * PER_UNIT then
		return nil
	end
	local units: { UnitSnap } = {}
	for i = 1, n do
		local o = HEADER + (i - 1) * PER_UNIT
		local a = buffer.readu8(buf, o + 5) / 256 * 2 * math.pi
		units[i] = {
			x = buffer.readi16(buf, o) / 100,
			z = buffer.readi16(buf, o + 2) / 100,
			mode = Chase.MODES[buffer.readu8(buf, o + 4)] or "patrol",
			aimX = math.cos(a),
			aimZ = math.sin(a),
		}
	end
	return { t = buffer.readf64(buf, 0), units = units }
end

-- History for lag compensation: the server checks the aura and collisions
-- against where the client was SHOWING the units, not where they are now.

export type History = {
	size: number,
	head: number,
	count: number,
	t: { number },
	xs: { { number } },
	zs: { { number } },
}

function Chase.newHistory(size: number): History
	return { size = size, head = 0, count = 0, t = {}, xs = {}, zs = {} }
end

function Chase.record(h: History, field: Field, now: number)
	h.head = h.head % h.size + 1
	h.count = math.min(h.count + 1, h.size)
	h.t[h.head] = now
	local xs = h.xs[h.head] or {}
	local zs = h.zs[h.head] or {}
	for i, b in field.brains do
		xs[i] = b.x
		zs[i] = b.z
	end
	h.xs[h.head] = xs
	h.zs[h.head] = zs
end

--- Unit positions at time `at`, interpolated between recorded ticks, written
--- into outX / outZ. Clamps to the oldest / newest record.
function Chase.sample(h: History, at: number, outX: { number }, outZ: { number })
	if h.count == 0 then
		return
	end
	-- newest first
	local newer = h.head
	for _ = 1, h.count - 1 do
		local older = (newer - 2) % h.size + 1
		if h.t[older] <= at then
			local t0, t1 = h.t[older], h.t[newer]
			local f = if t1 > t0 then math.clamp((at - t0) / (t1 - t0), 0, 1) else 1
			local x0, x1, z0, z1 = h.xs[older], h.xs[newer], h.zs[older], h.zs[newer]
			for i = 1, #x1 do
				outX[i] = x0[i] + (x1[i] - x0[i]) * f
				outZ[i] = z0[i] + (z1[i] - z0[i]) * f
			end
			return
		end
		newer = older
	end
	-- older than everything recorded: use the oldest
	local xs, zs = h.xs[newer], h.zs[newer]
	for i = 1, #xs do
		outX[i] = xs[i]
		outZ[i] = zs[i]
	end
end

return Chase
