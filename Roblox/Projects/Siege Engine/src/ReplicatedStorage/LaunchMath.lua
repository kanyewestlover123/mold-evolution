--!strict
-- LaunchMath: the throw formulas, shared by the server and every phone so
-- both always agree (where the marker is, how far a throw goes, how long it
-- flies, how much LUCK each spot in the valley shows).
-- The server uses these to decide results; phones use them only to draw.
-- S1: the slingshot is gone (seeds are thrown by hand) and throws fly free,
-- straight to where the server says they land.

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

-- S10: the meter's number at a marker position: 0 at the bottom, climbing to
-- MeterValueMax - 1 just under the Perfect window, and exactly MeterValueMax
-- inside it (the same check zoneAt uses, so "+20" means PERFECT).
function LaunchMath.meterValue(launch: any, pos: number): number
	local top = launch.MeterValueMax or 20
	local _, perfect = LaunchMath.zoneAt(launch, pos)
	if perfect then
		return top
	end
	local below = math.max(1e-6, launch.Perfect.From)
	return math.clamp(math.floor(math.clamp(pos, 0, 1) / below * top), 0, top - 1)
end

function LaunchMath.maxRange(crank: any, power: number): number
	return crank.RangeBase + power * crank.RangePerPower
end

-- Which zone a distance is in (1 = the first zone; 0 only for negative distances).
function LaunchMath.bandAt(bands: { any }, distance: number): number
	local index = 0
	for i, b in bands do
		if distance >= b.Start then
			index = i
		end
	end
	return index
end

-- Where a zone ends (the next zone's start, or the end of the valley).
function LaunchMath.bandEnd(bands: { any }, band: number, valleyLength: number): number
	local nextBand = bands[band + 1]
	return if nextBand then nextBand.Start else valleyLength
end

-- S1: the LUCK number shown at a distance. It starts at LuckStart at each zone
-- line and climbs evenly to LuckEnd at the end of that zone.
function LaunchMath.zoneLuck(cfg: any, distance: number): number
	local band = math.max(1, LaunchMath.bandAt(cfg.Bands, distance))
	local start = cfg.Bands[band].Start
	local finish = LaunchMath.bandEnd(cfg.Bands, band, cfg.Map.ValleyLength)
	local k = math.clamp((distance - start) / math.max(1, finish - start), 0, 1)
	local step = cfg.Flight.LuckEnd - cfg.Flight.LuckStart
	local ends = cfg.Flight.ZoneLuckEnd
	if cfg.Flight.LuckCarries and ends and #ends > 0 then
		-- S21: each zone climbs from the end of the one before to its own end (big numbers late)
		local from = if band > 1 then (ends[band - 1] or ends[#ends]) else cfg.Flight.LuckStart
		local to = ends[band] or ends[#ends]
		return from + (to - from) * k
	end
	if cfg.Flight.LuckCarries then
		-- S10 feel fix: luck keeps climbing zone after zone instead of starting over
		return cfg.Flight.LuckStart + step * ((band - 1) + k)
	end
	return cfg.Flight.LuckStart + step * k
end

-- 2026-11-19: how far into its zone a spot is: 0 = the zone's first stud, 1 = its last
-- (Config.ZoneUnlock: deeper opens rarer plants).
function LaunchMath.zoneDepth(cfg: any, distance: number): number
	local band = math.max(1, LaunchMath.bandAt(cfg.Bands, distance))
	local start = cfg.Bands[band].Start
	local finish = LaunchMath.bandEnd(cfg.Bands, band, cfg.Map.ValleyLength)
	return math.clamp((distance - start) / math.max(1, finish - start), 0, 1)
end

-- S21: the LUCK at the very end of a zone (the best a throw into that zone can get).
function LaunchMath.zoneLuckEnd(cfg: any, band: number): number
	local ends = cfg.Flight.ZoneLuckEnd
	if cfg.Flight.LuckCarries and ends and #ends > 0 then
		return ends[math.clamp(band, 1, #ends)]
	end
	if cfg.Flight.LuckCarries then
		return cfg.Flight.LuckStart + (cfg.Flight.LuckEnd - cfg.Flight.LuckStart) * band
	end
	return cfg.Flight.LuckEnd
end

-- Seconds from the tap to the seed leaving the hand (the still beat + the snap).
function LaunchMath.releaseDelay(launch: any): number
	return (launch.ThrowPauseSeconds or 0) + launch.WindupSeconds
end

-- The longest a flight may take. S17: MaxFlightSeconds for throws that stay in the
-- first FlightCapFromZone zones; each zone further adds FlightCapPerZone seconds,
-- up to FlightCapMax (a throw to zone 20 is a longer ride, but never a long wait).
-- bands = Config.Bands (nil = the old fixed cap).
function LaunchMath.flightCap(launch: any, distance: number, bands: { any }?): number
	local cap = launch.MaxFlightSeconds or math.huge
	if bands and launch.FlightCapPerZone then
		local zone = math.max(1, LaunchMath.bandAt(bands, distance))
		local extra = math.max(0, zone - (launch.FlightCapFromZone or #bands)) * launch.FlightCapPerZone
		cap = math.min(cap + extra, launch.FlightCapMax or math.huge)
	end
	return cap
end

-- Seconds a flight takes for a distance (long throws are capped, see flightCap).
-- The server and phones must pass the same bands (Config.Bands).
function LaunchMath.flightDuration(launch: any, distance: number, bands: { any }?): number
	local t = launch.FlightBaseSeconds + math.max(0, distance) * launch.FlightSecondsPerStud
	return math.min(t, LaunchMath.flightCap(launch, distance, bands))
end

-- Progress along the arc (0..1) after `elapsed` seconds of flight.
-- S17: duration = the flight's length from the server's "Shot" (phones pass it so
-- they always agree with the server); nil = work it out with the old fixed cap.
-- S17: ff = { at, seconds } from the server's "FastForward": from `at` seconds into
-- the flight the rest of the ride takes only `seconds`.
function LaunchMath.progressAt(launch: any, distance: number, elapsed: number, duration: number?, ff: any?): number
	if elapsed <= 0 then
		return 0
	end
	local d = if duration and duration > 0 then duration else LaunchMath.flightDuration(launch, distance)
	if ff and typeof(ff.at) == "number" and typeof(ff.seconds) == "number" and elapsed > ff.at then
		local p0 = math.min(1, ff.at / d)
		return math.min(1, p0 + (1 - p0) * (elapsed - ff.at) / math.max(1e-3, ff.seconds))
	end
	return math.min(1, elapsed / d)
end

----------------------------------------------------------------------
-- S18: how the flight is SHOWN. These only re-time the picture: the seed still
-- leaves the hand at flyAt and touches down at flyAt + flight, at the same spot.
----------------------------------------------------------------------
-- Slow motion (a new zone, LaunchMath.slowMoFor; it was every Perfect before 2026-11-18): for SlowSeconds after release the seed moves at SlowRate
-- speed, then catches up over CatchSeconds. Off on flights too short to catch up.
function LaunchMath.slowMoElapsed(fx: any, elapsed: number, duration: number): number
	if not fx or not fx.SlowSeconds or fx.SlowSeconds <= 0 then
		return elapsed
	end
	local S, r, C = fx.SlowSeconds, fx.SlowRate, fx.CatchSeconds
	if duration < S + C + (fx.MinFlightLeft or 0.3) then
		return elapsed
	end
	if elapsed <= S then
		return elapsed * r
	elseif elapsed <= S + C then
		return S * r + (elapsed - S) * (S + C - S * r) / C
	end
	return elapsed
end

-- Zone Rush: u = the plain progress (0..1). The first `share` of the path (the
-- zones you've already found) is covered in timeShare of that time; the landing
-- zone gets the time saved. Returns the shown progress and whether it is rushing.
function LaunchMath.rushProgress(u: number, share: number?, timeShare: number): (number, boolean)
	if not share or share <= 0 or share >= 1 then
		return u, false
	end
	local b = share * timeShare
	if u <= b then
		return u / b * share, u < b
	end
	return share + (u - b) / (1 - b) * (1 - share), false
end

-- The share of the path (0..1) a throw rushes through, or nil for no rush.
-- Rushes up to the landing zone, or up to the first zone you haven't found yet.
-- discovered = profile.DiscoveredZones ({ ["2"] = true, ... }).
function LaunchMath.rushShare(cfg: any, fromZ: number, toZ: number, landBand: number, flight: number, discovered: { [string]: boolean }?): number?
	local ZR = cfg.ZoneRush
	if not ZR or not ZR.On or landBand < 2 or flight < ZR.MinFlight then
		return nil
	end
	local found = discovered or {}
	local rushTo = cfg.Bands[landBand].Start
	for b = 2, landBand do
		if found[tostring(b)] ~= true then
			rushTo = cfg.Bands[b].Start
			break
		end
	end
	if rushTo < ZR.MinStuds or toZ - fromZ <= 1 then
		return nil
	end
	local share = (rushTo - fromZ) / (toZ - fromZ)
	if share < ZR.MinShare then
		return nil
	end
	return math.min(share, ZR.MaxShare)
end

-- Playtest 2026-11-18 (Selim: "slomo still happens every time"): with a rush, the landing
-- zone flies at Config.ZoneRush.LandingSpeed (1 = its normal speed) instead of soaking up
-- all the time the rush saved, so the flight gets shorter. Returns the new flight length and
-- the rushed part's share of the PLAIN progress time (shot.rushTime, for shownProgress).
-- No rush, or LandingSpeed nil (the old crawl): the flight is unchanged.
function LaunchMath.rushFlight(cfg: any, flight: number, share: number?): (number, number?)
	local ZR = cfg.ZoneRush
	if not share or not ZR or not ZR.LandingSpeed or ZR.LandingSpeed <= 0 or flight <= 0 then
		return flight, nil
	end
	local rushT = share * ZR.TimeShare * flight
	local landT = (1 - share) * flight / ZR.LandingSpeed
	local total = rushT + landT
	if total <= 0 or total >= flight then
		return flight, nil
	end
	return total, ZR.TimeShare * flight / total
end

-- Playtest 2026-11-18: does a throw get the slow motion? Only when it lands in a zone this
-- player has never reached (band not in bandsCleared) and that zone is at least
-- Config.ThrowFlair.SlowNewZoneFrom. The server decides and sends it as shot.slowMo.
function LaunchMath.slowMoFor(cfg: any, band: number, bandsCleared: { [string]: boolean }?): boolean
	local TF = cfg.ThrowFlair
	if not TF or not TF.SlowSeconds or TF.SlowSeconds <= 0 then
		return false
	end
	if band < (TF.SlowNewZoneFrom or 1) then
		return false
	end
	return not (bandsCleared and bandsCleared[tostring(band)] == true)
end

-- What phones show: progress along the arc after `elapsed` seconds of flight,
-- with the new-zone slow motion and the Zone Rush. shot = the server's "Shot"
-- (flight, distance, slowMo, rush, rushTime, ff). Also returns whether it is rushing.
-- rushTime: from LaunchMath.rushFlight (the landing zone at normal speed); nil = the old timing.
function LaunchMath.shownProgress(cfg: any, shot: any, elapsed: number): (number, boolean)
	local d = shot.flight or LaunchMath.flightDuration(cfg.Launch, shot.distance)
	local e = if shot.slowMo then LaunchMath.slowMoElapsed(cfg.ThrowFlair, elapsed, d) else elapsed
	local u = LaunchMath.progressAt(cfg.Launch, shot.distance, e, d, shot.ff)
	local timeShare = shot.rushTime or (if cfg.ZoneRush then cfg.ZoneRush.TimeShare else 1)
	return LaunchMath.rushProgress(u, shot.rush, timeShare)
end

-- S17: the zones an old save has found, worked out from its best throw and the zones
-- it reached: { ["1"] = true, ["2"] = true, ... }. Added to `into` (kept) if given.
function LaunchMath.discoveredFrom(bands: { any }, bestThrow: number?, bandsCleared: { [string]: boolean }?, into: { [string]: boolean }?): { [string]: boolean }
	local zones = into or {}
	local top = math.max(1, LaunchMath.bandAt(bands, if typeof(bestThrow) == "number" then bestThrow else 0))
	for key, v in bandsCleared or {} do
		local b = tonumber(key)
		if v == true and b then
			top = math.max(top, b)
		end
	end
	for b = 1, math.min(top, #bands) do
		zones[tostring(b)] = true
	end
	return zones
end

-- Arc height for a distance.
function LaunchMath.apex(launch: any, distance: number): number
	return math.min(launch.ApexBase + distance * launch.ApexPerStud, launch.ApexMax or math.huge)
end

-- Height on the arc (0..1 of the apex) at progress u (0..1).
-- Playtest 2026-11-18 ("the seed looks too heavy"): float = Config.Launch.ArcFloat. Below 1 the
-- seed rises fast, peaks early (u = 0.5 ^ (1 / float)) and glides down at a shallow angle;
-- nil = the old even drop (4u(1-u)). Starts at 0, ends at 0, peaks at exactly 1 either way.
function LaunchMath.arcHeight(u: number, float: number?): number
	local v = math.clamp(u, 0, 1)
	if not float or float <= 0 then
		return 4 * v * (1 - v)
	end
	return math.max(0, math.sin(math.pi * v ^ float))
end

-- Point on the arc at progress u (0..1). float: see arcHeight.
function LaunchMath.arcPoint(from: Vector3, to: Vector3, apex: number, u: number, float: number?): Vector3
	local flat = from:Lerp(to, u)
	return flat + Vector3.new(0, apex * LaunchMath.arcHeight(u, float), 0)
end

----------------------------------------------------------------------
-- S2: the landing. The flight comes down `runLength` studs short of where the
-- seed stops; then it bounces twice, rolls and stops (Config.Landing).
----------------------------------------------------------------------
-- How many studs the bounces and the roll cover for a throw of this distance.
function LaunchMath.runLength(landing: any, distance: number): number
	local run = math.clamp(distance * landing.RunShare, landing.RunMin, landing.RunMax)
	return math.min(run, math.max(0, distance) * 0.5) -- a very short throw never bounces backwards
end

-- Seconds from the first touch to the seed lying still.
function LaunchMath.settleSeconds(landing: any): number
	return landing.Bounce1.Seconds + landing.Bounce2.Seconds + landing.Roll.Seconds
end

-- Where the seed is `elapsed` seconds after its first touch.
-- impact = where it first touched, rest = where it stops (both at ground height).
-- Also returns how many times it has touched the ground so far
-- (1 = the first touch, 2 and 3 = the bounces coming down, 4 = stopped).
function LaunchMath.settlePoint(landing: any, impact: Vector3, rest: Vector3, elapsed: number): (Vector3, number)
	local b1, b2, roll = landing.Bounce1, landing.Bounce2, landing.Roll
	local t = math.max(0, elapsed)
	if t < b1.Seconds then
		local u = t / b1.Seconds
		return impact:Lerp(rest, b1.Share * u) + Vector3.new(0, 4 * b1.Height * u * (1 - u), 0), 1
	end
	t -= b1.Seconds
	if t < b2.Seconds then
		local u = t / b2.Seconds
		return impact:Lerp(rest, b1.Share + b2.Share * u) + Vector3.new(0, 4 * b2.Height * u * (1 - u), 0), 2
	end
	t -= b2.Seconds
	if t < roll.Seconds then
		local u = t / roll.Seconds
		local eased = 1 - (1 - u) * (1 - u) -- slowing to a stop
		local done = b1.Share + b2.Share
		return impact:Lerp(rest, done + (1 - done) * eased), 3
	end
	return rest, 4
end

-- S19: the zones you've found as one whole number (bit 0 = zone 1 ... bit 19 = zone 20),
-- so the server can hand it to your phone as a player attribute ("ZonesFound").
function LaunchMath.zoneMask(discovered: { [string]: boolean }?, count: number): number
	local mask = 0
	for b = 1, math.min(count, 30) do
		if discovered and discovered[tostring(b)] == true then
			mask += 2 ^ (b - 1)
		end
	end
	return mask
end

-- ...and back: true if zone b is in the mask.
function LaunchMath.zoneFound(mask: number?, b: number): boolean
	if typeof(mask) ~= "number" or b < 1 or b > 30 then
		return false
	end
	return math.floor(mask / 2 ^ (b - 1)) % 2 == 1
end

return LaunchMath
