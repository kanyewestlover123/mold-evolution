--!strict
-- Follow: where equipped spores trail behind their owner. Pure maths, no
-- Instances, so the client controller only reads characters and moves models.
--
-- * Formation: up to 3 spores in a row behind the player, the rest in a second
--   row further back, staggered between the first row's gaps.
-- * Heading: the formation turns with the player's facing, but at a capped turn
--   rate, so a sharp turn swings the spores round behind you instead of
--   teleporting them to the other side.
-- * Each spore chases its slot with a critically damped spring. Back-row
--   spores use a longer smooth time, so the group stretches into a trail
--   when you run and bunches up when you stop.

local Follow = {}

export type Tuning = {
	rowBack: number, -- studs behind the player's centre to the first row
	rowGap: number, -- studs between rows
	spacing: number, -- studs between spores in a row
	perRow: number,
	smoothTime: number, -- seconds, first spore
	smoothPerSlot: number, -- extra seconds per later slot (the trail)
	turnRate: number, -- radians per second the formation can turn
	snapDistance: number, -- farther than this from its slot = teleport (respawn, zone entry)
}

--- Slot `i` of `n`: offset (right, back) in studs from the player.
function Follow.slot(i: number, n: number, tuning: Tuning): (number, number)
	local per = tuning.perRow
	local row = math.floor((i - 1) / per)
	local inRow = (i - 1) % per
	local rowCount = math.min(per, n - row * per)
	local right = (inRow - (rowCount - 1) / 2) * tuning.spacing
	return right, tuning.rowBack + row * tuning.rowGap
end

--- Smooth time for slot `i`: later slots lag more.
function Follow.smoothFor(i: number, tuning: Tuning): number
	return tuning.smoothTime + (i - 1) * tuning.smoothPerSlot
end

--- Critically damped spring toward `target` (one axis). Returns the new value
--- and velocity. Stable for any dt (Game Programming Gems 4, 1.10).
function Follow.damp(
	current: number,
	velocity: number,
	target: number,
	smoothTime: number,
	dt: number
): (number, number)
	local omega = 2 / math.max(smoothTime, 1e-4)
	local x = omega * dt
	local e = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
	local change = current - target
	local temp = (velocity + omega * change) * dt
	local newVelocity = (velocity - omega * temp) * e
	local value = target + (change + temp) * e
	return value, newVelocity
end

local TAU = 2 * math.pi

--- Signed shortest difference b - a between two angles, in (-pi, pi].
function Follow.angleDelta(a: number, b: number): number
	local d = (b - a) % TAU
	if d > math.pi then
		d -= TAU
	end
	return d
end

--- Turn `heading` toward `target` by at most turnRate x dt (radians).
function Follow.turn(heading: number, target: number, dt: number, tuning: Tuning): number
	local d = Follow.angleDelta(heading, target)
	local maxStep = tuning.turnRate * dt
	return heading + math.clamp(d, -maxStep, maxStep)
end

--- Heading (radians) of a flat look direction: 0 = +z, pi/2 = +x.
function Follow.heading(lookX: number, lookZ: number): number
	return math.atan2(lookX, lookZ)
end

--- World (x, z) of slot (right, back) for a player at (px, pz) facing `heading`.
function Follow.place(
	px: number,
	pz: number,
	heading: number,
	right: number,
	back: number
): (number, number)
	local fx, fz = math.sin(heading), math.cos(heading) -- forward
	local rx, rz = -fz, fx -- forward x up (Roblox's RightVector)
	return px + rx * right - fx * back, pz + rz * right - fz * back
end

--- Hover height above the ground: a hop while running, a slow float at rest.
function Follow.bob(t: number, i: number, speed: number): number
	if speed > 2 then
		return math.abs(math.sin(t * 9 + i * 1.3)) * 0.9
	end
	return 0.25 + 0.25 * math.sin(t * 2 + i)
end

return Follow
