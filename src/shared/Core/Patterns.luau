--!strict
-- Patterns: where each unit is at time t, per zone attack pattern.
--
-- Positions depend ONLY on (pattern, unit slot, time, speed), never on the
-- player. That is deliberate: the server and the owning client compute the same
-- positions from the shared server clock, so units move smoothly on the client
-- with no position traffic, and the server checks collisions against the exact
-- same path the player sees.
--
-- Output is in arena units: x and z in [-LIMIT, LIMIT], where 1 is the arena
-- edge. The caller scales by half the arena size and offsets by its centre.
--
-- `speed` is in arena widths per second (GameConfig.units.speed x zone speed).
--
-- TODO(Lord): "Powder clouds drift toward you" (zone 5) is approximated by a
-- wandering drift, because homing would make positions depend on the player.

local Patterns = {}

local LIMIT = 0.92
local TAU = 2 * math.pi
local COMBINED_SECONDS = 12

-- Deterministic pseudo-random in [0, 1) from two integers.
local function hash(a: number, b: number): number
	local s = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return s - math.floor(s)
end

-- Triangle wave: period 2, range [-1, 1].
local function tri(u: number): number
	local p = u % 2
	return if p < 1 then p * 2 - 1 else 3 - p * 2
end

local function smooth(f: number): number
	f = math.clamp(f, 0, 1)
	return f * f * (3 - 2 * f)
end

local function clampPos(x: number, z: number): (number, number)
	return math.clamp(x, -LIMIT, LIMIT), math.clamp(z, -LIMIT, LIMIT)
end

-- Unit slot i of n spread evenly in [-0.8, 0.8].
local function spread(i: number, n: number): number
	if n <= 1 then
		return 0
	end
	return -0.8 + 1.6 * (i - 1) / (n - 1)
end

-- A random point inside the arena for hop k of unit i.
local function hopPoint(i: number, k: number): (number, number)
	return hash(i, k) * 1.7 - 0.85, hash(i + 31, k) * 1.7 - 0.85
end

type PatternFn = (i: number, n: number, t: number, speed: number) -> (number, number)

local fns: { [string]: PatternFn } = {}

-- Back and forth along straight lines. Odd units run across, even units run down.
fns.lines = function(i, n, t, speed)
	local u = t * speed * 2 + hash(i, 1) * 2
	local lane = spread(i, n)
	if i % 2 == 1 then
		return tri(u) * LIMIT, lane
	end
	return lane, tri(u) * LIMIT
end

-- Swing through an arc around the centre, like a spray cone.
fns.sweep = function(i, n, t, speed)
	local r = 0.3 + 0.6 * ((i - 1) % 3) / 2
	local base = TAU * (i - 1) / n
	local a = base + 1.1 * math.sin(t * speed * TAU * 0.6 + i)
	return r * math.cos(a), r * math.sin(a)
end

-- Hop from point to point (splash arcs, vents on timers).
fns.lob = function(i, _n, t, speed)
	local u = t * speed * 1.2 + hash(i, 2)
	local k = math.floor(u)
	local f = smooth((u - k) * 1.4)
	local x0, z0 = hopPoint(i, k)
	local x1, z1 = hopPoint(i, k + 1)
	return x0 + (x1 - x0) * f, z0 + (z1 - z0) * f
end

-- Out from the centre and back on a rhythm.
fns.pulse = function(i, n, t, speed)
	local a = TAU * (i - 1) / n + 0.3
	local r = 0.1 + 0.85 * (0.5 - 0.5 * math.cos(t * speed * TAU * 0.7 + i * 0.9))
	return r * math.cos(a), r * math.sin(a)
end

-- Slow wandering drift (Lissajous curves).
fns.drift = function(i, _n, t, speed)
	local w = t * speed * TAU * 0.35
	local a = 0.7 + 0.5 * hash(i, 3)
	local b = 0.9 + 0.6 * hash(i, 4)
	return 0.85 * math.sin(a * w + i), 0.85 * math.sin(b * w + i * 2.1)
end

-- Orbit the centre while the ring grows and shrinks.
fns.rings = function(i, n, t, speed)
	local w = t * speed * TAU * 0.5
	local a = w + TAU * (i - 1) / n
	local r = 0.25 + 0.6 * (0.5 + 0.5 * math.sin(w * 0.5))
	return r * math.cos(a), r * math.sin(a)
end

-- Fixed-radius spokes rotating around the centre (sprinklers, light beams).
fns.rotate = function(i, n, t, speed)
	local dir = if i % 2 == 0 then -1 else 1
	local a = dir * t * speed * TAU * 0.45 + TAU * (i - 1) / n
	local r = 0.25 + 0.65 * ((i - 1) % 3) / 2
	return r * math.cos(a), r * math.sin(a)
end

-- Wait, then drop fast to a new point (falling crystals, ice volleys).
fns.volley = function(i, _n, t, speed)
	local u = t * speed * 1.1 + hash(i, 5)
	local k = math.floor(u)
	local f = smooth(((u - k) - 0.55) / 0.3)
	local x0, z0 = hopPoint(i + 7, k)
	local x1, z1 = hopPoint(i + 7, k + 1)
	return x0 + (x1 - x0) * f, z0 + (z1 - z0) * f
end

-- Cross the arena in lanes, alternating direction, wrapping at the edge.
fns.lanes = function(i, n, t, speed)
	local u = (t * speed * 0.9 + hash(i, 6)) % 1
	local x = (u * 2 - 1) * LIMIT
	if i % 2 == 0 then
		x = -x
	end
	return x, spread(i, n)
end

-- Two belts moving the same way, units evenly spaced along them.
fns.conveyor = function(i, n, t, speed)
	local belt = if i % 2 == 1 then -0.45 else 0.45
	local perBelt = math.ceil(n / 2)
	local slot = math.floor((i - 1) / 2)
	local u = (t * speed * 0.8 + slot / perBelt) % 1
	return (u * 2 - 1) * LIMIT, belt + 0.25 * math.sin(u * TAU * 2)
end

local COMBINED_ORDER =
	{ "lines", "sweep", "lob", "pulse", "drift", "rings", "rotate", "volley", "lanes", "conveyor" }

-- Zone 20: every earlier pattern, a few seconds each.
fns.combined = function(i, n, t, speed)
	local idx = math.floor(t / COMBINED_SECONDS) % #COMBINED_ORDER + 1
	return fns[COMBINED_ORDER[idx]](i, n, t, speed)
end

Patterns.names = {
	"lines",
	"sweep",
	"lob",
	"pulse",
	"drift",
	"rings",
	"rotate",
	"volley",
	"lanes",
	"conveyor",
	"combined",
}
Patterns.LIMIT = LIMIT

function Patterns.exists(name: string): boolean
	return fns[name] ~= nil
end

--- Position of unit slot `i` of `n` at time `t`, in arena units.
function Patterns.position(
	name: string,
	i: number,
	n: number,
	t: number,
	speed: number
): (number, number)
	local fn = fns[name]
	assert(fn, `unknown pattern {name}`)
	local x, z = fn(i, n, t, speed)
	return clampPos(x, z)
end

return Patterns
