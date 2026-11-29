--!strict
-- Pre-S24 fixes S20-2 and S20-4: pure maths for how garden plants move.
-- Plain numbers only (no Vector3 or CFrame), so tools/pre_s24_motion_test.luau
-- can play it frame by frame outside Studio. PenClient builds the vectors.
local PlantMotion = {}

-- S20-2: move a 0-1 weight toward 0 or 1 so a full change takes `seconds`.
-- 0 seconds (or less) means switch at once, the old behaviour.
function PlantMotion.ease(weight: number, target: number, dt: number, seconds: number): number
	if seconds <= 0 then
		return target
	end
	local step = dt / seconds
	if weight < target then
		return math.min(target, weight + step)
	end
	return math.max(target, weight - step)
end

-- Smooth start and finish (smoothstep): no sudden speed change at either end.
function PlantMotion.smooth(weight: number): number
	local w = math.clamp(weight, 0, 1)
	return w * w * (3 - 2 * w)
end

function PlantMotion.mix(a: number, b: number, weight: number): number
	return a + (b - a) * weight
end

-- Facing as one angle (radians) from a flat x/z direction, and back.
function PlantMotion.yaw(x: number, z: number): number
	return math.atan2(x, z)
end

function PlantMotion.direction(yaw: number): (number, number)
	return math.sin(yaw), math.cos(yaw)
end

-- The shortest signed turn from one angle to another, between -pi and pi.
function PlantMotion.angleTo(from: number, to: number): number
	local d = (to - from) % (2 * math.pi)
	if d > math.pi then
		d -= 2 * math.pi
	end
	return d
end

-- S20-4: turn toward a target angle. Small turns ease in (follow = how quickly,
-- the old TurnSpeed), and no turn is ever faster than maxDegrees per second,
-- so a plant facing away turns round steadily instead of whipping in a frame.
-- maxDegrees <= 0 means no limit.
function PlantMotion.turn(yaw: number, target: number, dt: number, follow: number, maxDegrees: number): number
	local d = PlantMotion.angleTo(yaw, target)
	local step = d * (1 - math.exp(-follow * dt))
	if maxDegrees > 0 then
		local cap = math.rad(maxDegrees) * dt
		step = math.clamp(step, -cap, cap)
	end
	return yaw + step
end

-- S24: each weather event has its own dance (Config.PlantIdle.EventDance). A style is
-- { Rate, Hop, Twist, Arms }. Move the current style toward the target so a full change
-- takes `seconds`, so switching dances never jumps.
function PlantMotion.styleToward(cur: any, target: any, dt: number, seconds: number): any
	local k = if seconds <= 0 then 1 else math.min(1, dt / seconds)
	local out = {}
	for _, key in { "Rate", "Hop", "Twist", "Arms" } do
		local a = (cur and cur[key]) or target[key] or 0
		out[key] = a + ((target[key] or 0) - a) * k
	end
	return out
end

-- S24: the dance pose at dance phase `p` (radians, grows by Rate each second, so a
-- change of Rate never jumps). Returns the hop (studs at scale 1), the twist and the
-- arm swing, before the 0-1 dance weight is applied.
function PlantMotion.dance(p: number, style: any, petPhase: number): (number, number, number)
	local hop = math.abs(math.sin(p + petPhase)) * style.Hop
	local twist = math.sin(p * 0.5 + petPhase) * style.Twist
	local arms = math.sin(p + petPhase) * style.Arms
	return hop, twist, arms
end

return PlantMotion
