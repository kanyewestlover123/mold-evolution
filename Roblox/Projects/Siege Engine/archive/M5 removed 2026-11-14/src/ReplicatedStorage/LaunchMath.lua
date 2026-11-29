--!strict
-- LaunchMath: the launch formulas, shared by the server and every phone so
-- both always agree (where the marker is, how far a shot goes, how long it flies).
-- The server uses these to decide results; phones use them only to draw.

local LaunchMath = {}

-- Marker position (0 = bottom, 1 = top) after `elapsed` seconds of aiming.
-- Starts at the bottom, slides up, then down, at a constant speed.
function LaunchMath.markerAt(launch: any, elapsed: number): number
	local phase = (math.max(0, elapsed) / launch.MeterCycleSeconds) % 1
	if phase < 0.5 then
		return phase * 2
	end
	return 2 - phase * 2
end

-- Which zone a marker position falls in. Returns the zone table and whether it's Perfect.
function LaunchMath.zoneAt(launch: any, pos: number): (any, boolean)
	local p = launch.Perfect
	if pos >= p.From and pos <= p.To then
		return p, true
	end
	for _, z in launch.Zones do
		if pos >= z.From and pos <= z.To then
			return z, false
		end
	end
	return launch.Zones[1], false
end

function LaunchMath.maxRange(crank: any, power: number): number
	return crank.RangeBase + power * crank.RangePerPower
end

-- How far back the band is pulled (studs) for a given Crank Power.
function LaunchMath.pullDistance(crank: any, power: number): number
	local t = math.clamp((power - crank.StartPower) / math.max(1, crank.PullMaxAtPower - crank.StartPower), 0, 1)
	return crank.PullMin + (crank.PullMax - crank.PullMin) * t
end

-- Which band a landing distance is in. 0 = short of the first band.
function LaunchMath.bandAt(bands: { any }, distance: number): number
	local index = 0
	for i, b in bands do
		if distance >= b.Start then
			index = i
		end
	end
	return index
end

-- Seconds a flight takes for a distance.
function LaunchMath.flightDuration(launch: any, distance: number): number
	return launch.FlightBaseSeconds + distance * launch.FlightSecondsPerStud
end

-- Progress along the arc (0..1) after `elapsed` seconds of flight.
function LaunchMath.progressAt(launch: any, distance: number, elapsed: number): number
	if elapsed <= 0 then
		return 0
	end
	return math.min(1, elapsed / LaunchMath.flightDuration(launch, distance))
end

-- Arc height for a distance.
function LaunchMath.apex(launch: any, distance: number): number
	return launch.ApexBase + distance * launch.ApexPerStud
end

-- Point on the arc at progress u (0..1).
function LaunchMath.arcPoint(from: Vector3, to: Vector3, apex: number, u: number): Vector3
	local flat = from:Lerp(to, u)
	return flat + Vector3.new(0, 4 * apex * u * (1 - u), 0)
end

-- M3: a shot that curves into a castle. It flies the normal arc toward `aim`
-- (where it would have landed), and bends more and more toward `to` (the
-- castle) as it goes, arriving exactly at `to`. With no aim it's the plain arc.
function LaunchMath.shotPoint(from: Vector3, to: Vector3, apex: number, u: number, aim: Vector3?): Vector3
	if not aim then
		return LaunchMath.arcPoint(from, to, apex, u)
	end
	local base = LaunchMath.arcPoint(from, aim, apex, u)
	return base + (to - aim) * (u * u)
end

return LaunchMath
