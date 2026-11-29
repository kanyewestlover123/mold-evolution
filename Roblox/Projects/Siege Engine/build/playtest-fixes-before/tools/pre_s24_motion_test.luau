-- Pre-S24 fixes S20-2 (weather dance eases in and out) and S20-4 (plants turn at a
-- steady, limited speed). Plays the garden plant maths frame by frame outside
-- Studio, at 60 and at 15 frames a second, because Studio in the background only
-- ran at 15 and couldn't be filmed frame by frame.
-- Usage (from "Projects/Siege Engine"): lune run tools/pre_s24_motion_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local PM = load("src/ReplicatedStorage/PlantMotion.lua")
local pen = fs.readFile("src/StarterPlayerScripts/PenClient.client.lua")

local failures = 0
local function check(ok: any, text: string)
	if ok then
		print("  ok   " .. text)
	else
		failures += 1
		print("  FAIL " .. text)
	end
end

local A, I = Config.GardenArt, Config.PlantIdle
local D = I.Dance

print("Config")
check(
	type(I.DanceEase) == "number" and I.DanceEase > 0 and I.DanceEase < I.DanceSeconds / 2,
	"PlantIdle.DanceEase is set, and short next to the dance (" .. tostring(I.DanceEase) .. " s)"
)
check(
	type(A.TurnMaxDegrees) == "number" and A.TurnMaxDegrees > 0,
	"GardenArt.TurnMaxDegrees is set (" .. tostring(A.TurnMaxDegrees) .. " degrees a second)"
)

print("PenClient uses the new maths")
check(pen:find('require(ReplicatedStorage:WaitForChild("PlantMotion"))', 1, true) ~= nil, "PenClient loads PlantMotion")
check(
	pen:find("PlantMotion.ease(pet.dance", 1, true) and pen:find("I.DanceEase", 1, true),
	"the dance weight eases by Config.PlantIdle.DanceEase"
)
check(pen:find("A.TurnMaxDegrees", 1, true) ~= nil, "turning reads Config.GardenArt.TurnMaxDegrees")
check(pen:find("heading:Lerp", 1, true) == nil, "the old vector blend (which whipped round) is gone")
local _, faceCalls = pen:gsub("faceToward%(pet, ", "")
check(faceCalls == 2, "both turns (walking, and looking at someone) use the limited turn (" .. faceCalls .. " of 2)")

----------------------------------------------------------------------
-- S20-2: the dance, as PenClient draws it (idle values, then the dance mixed in)
----------------------------------------------------------------------
local function pose(clock: number, phase: number, weight: number)
	local bob = (1 + math.sin(clock * A.BobRate + phase)) * A.BobHeight / 2
	local leaf = math.sin(clock * A.BobRate + phase) * A.IdleLeaf
	local twist = 0
	if weight > 0 then
		local w = PM.smooth(weight)
		bob = PM.mix(bob, math.abs(math.sin(clock * D.Rate + phase)) * D.Hop, w)
		twist = math.sin(clock * D.Rate * 0.5 + phase) * D.Twist * w
		leaf = PM.mix(leaf, math.sin(clock * D.Rate + phase) * D.Arms, w)
	end
	return twist, leaf, bob
end

-- Biggest one-frame change of twist / arms / hop over 6 seconds. mode "switch":
-- the dance switches on at 1 s and off at 4 s; "dance": dancing all along;
-- "idle": never dancing.
local function run(fps: number, ease: number, phase: number, mode: string)
	local dt = 1 / fps
	local weight = if mode == "dance" then 1 else 0
	local last: { number }? = nil
	local most = { 0, 0, 0 }
	local t = 0
	while t < 6 do
		local on = mode == "dance" or (mode == "switch" and t >= 1 and t < 4)
		weight = PM.ease(weight, if on then 1 else 0, dt, ease)
		local now = { pose(t, phase, weight) }
		if last then
			for k = 1, 3 do
				most[k] = math.max(most[k], math.abs(now[k] - last[k]))
			end
		end
		last = now
		t += dt
	end
	return most
end

-- Mixing idle and dance can move a frame by no more than the faster of the two
-- on its own, plus the gap between them times the ease's steepest step
-- (smoothstep peaks at 1.5x, so 1.5 / (fps x DanceEase) per frame).
-- Anything above that is a snap.
local function danceLimits(fps: number, phase: number)
	local dance = run(fps, I.DanceEase, phase, "dance")
	local idle = run(fps, I.DanceEase, phase, "idle")
	local step = 1.5 / (fps * I.DanceEase)
	local gap = { D.Twist, D.Arms + A.IdleLeaf, math.max(D.Hop, A.BobHeight) }
	local limit = {}
	for k = 1, 3 do
		limit[k] = math.max(dance[k], idle[k]) + gap[k] * step
	end
	return limit
end

local names = { "twist (radians)", "arms (radians)", "hop (studs)" }
for _, fps in { 60, 15 } do
	print(("S20-2 dance start and end at %d frames a second"):format(fps))
	local worstNew, worstOld = { 0, 0, 0 }, { 0, 0, 0 }
	local over, oldOver = 0, 0
	for p = 0, 59 do
		local phase = p * 0.21
		local limit = danceLimits(fps, phase)
		local new = run(fps, I.DanceEase, phase, "switch")
		local old = run(fps, 0, phase, "switch")
		for k = 1, 3 do
			worstNew[k] = math.max(worstNew[k], new[k])
			worstOld[k] = math.max(worstOld[k], old[k])
			if new[k] > limit[k] + 1e-9 then
				over += 1
			end
			if old[k] > limit[k] + 1e-9 then
				oldOver += 1
			end
		end
	end
	check(
		over == 0,
		("no frame snaps at the start or end of the dance (60 timings x 3 movements, %d over the limit)"):format(over)
	)
	check(oldOver > 0, ("the same test catches the old snap (DanceEase = 0: %d of 180 over the limit)"):format(oldOver))
	for k = 1, 3 do
		print(("         biggest one-frame %s: old %.3f, now %.3f"):format(names[k], worstOld[k], worstNew[k]))
	end
	check(worstNew[1] < worstOld[1] / 2, "the biggest one-frame twist is less than half of before")
end

----------------------------------------------------------------------
-- S20-4: turning
----------------------------------------------------------------------
local function deg(r: number): number
	return math.deg(r)
end

-- The old turn: blend the facing vector toward the target, then make it length 1
local function oldTurn(hx: number, hz: number, tx: number, tz: number, dt: number)
	local b = 1 - math.exp(-A.TurnSpeed * dt)
	local x, z = hx + (tx - hx) * b, hz + (tz - hz) * b
	local m = math.sqrt(x * x + z * z)
	if m > 0.01 then
		return x / m, z / m
	end
	return hx, hz
end

for _, fps in { 60, 15 } do
	local dt = 1 / fps
	local cap = A.TurnMaxDegrees * dt
	print(("S20-4 turning at %d frames a second (limit %.1f degrees a frame)"):format(fps, cap))
	for _, offset in { 0, 0.5, 3 } do
		-- facing +Z, target almost straight behind
		local target = PM.yaw(math.sin(math.rad(180 - offset)), math.cos(math.rad(180 - offset)))
		local yaw, biggest, frames, reached = 0, 0, 0, nil
		local ox, oz, oldBiggest = 0, 1, 0
		local tx, tz = PM.direction(target)
		while frames < fps * 3 do
			local nyaw = PM.turn(yaw, target, dt, A.TurnSpeed, A.TurnMaxDegrees)
			biggest = math.max(biggest, math.abs(deg(PM.angleTo(yaw, nyaw))))
			yaw = nyaw
			local nx, nz = oldTurn(ox, oz, tx, tz, dt)
			oldBiggest = math.max(oldBiggest, math.abs(deg(PM.angleTo(PM.yaw(ox, oz), PM.yaw(nx, nz)))))
			ox, oz = nx, nz
			frames += 1
			if not reached and math.abs(deg(PM.angleTo(yaw, target))) < 2 then
				reached = frames * dt
			end
		end
		local expected = (180 - offset) / A.TurnMaxDegrees
		check(
			biggest <= cap + 1e-6,
			("target %.1f degrees off straight behind: biggest frame %.1f degrees (old %.1f)"):format(
				offset,
				biggest,
				oldBiggest
			)
		)
		check(
			reached ~= nil and reached < expected + 0.6,
			("  ...and it still turns round, in %.2f s"):format(reached or -1)
		)
	end
	-- the old way: from (almost) straight behind it hardly moves at first, then
	-- swings fast. Exactly behind, it never turns round at all.
	do
		local function profile(offset: number, old: boolean)
			local target = math.rad(180 - offset)
			local tx, tz = PM.direction(target)
			local hx, hz, yaw = 0, 1, 0
			local stall, peak, turning = 0, 0, false
			for f = 1, fps * 3 do
				local before = if old then PM.yaw(hx, hz) else yaw
				local after
				if old then
					hx, hz = oldTurn(hx, hz, tx, tz, dt)
					after = PM.yaw(hx, hz)
				else
					yaw = PM.turn(yaw, target, dt, A.TurnSpeed, A.TurnMaxDegrees)
					after = yaw
				end
				local step = math.abs(deg(PM.angleTo(before, after)))
				peak = math.max(peak, step)
				if not turning and step >= cap / 2 then
					turning = true
					stall = (f - 1) * dt
				end
			end
			return if turning then stall else math.huge, peak
		end
		local oldStall, oldPeak = profile(0.5, true)
		local newStall, newPeak = profile(0.5, false)
		local stuck = profile(0, true)
		check(
			oldStall >= 0.1 and oldPeak > cap,
			("the same check catches the old stall then swing (old: %.2f s barely moving, then up to %.1f degrees a frame)"):format(
				oldStall,
				oldPeak
			)
		)
		check(stuck == math.huge, "the old way never turned round from exactly behind (stuck facing away)")
		check(
			newStall == 0 and newPeak <= cap + 1e-6,
			("now it starts turning on the first frame, at a steady %.1f degrees a frame"):format(newPeak)
		)
	end
	-- the owner walks round the plant at full walk speed, 5 studs away
	do
		local yaw, biggest, lag = 0, 0, 0
		local speed = (Config.Player and Config.Player.WalkSpeed or 22) / 5 -- radians a second round the plant
		for f = 1, fps * 4 do
			local target = PM.angleTo(0, f * dt * speed)
			local nyaw = PM.turn(yaw, target, dt, A.TurnSpeed, A.TurnMaxDegrees)
			biggest = math.max(biggest, math.abs(deg(PM.angleTo(yaw, nyaw))))
			yaw = nyaw
			lag = math.max(lag, math.abs(deg(PM.angleTo(yaw, target))))
		end
		check(
			biggest <= cap + 1e-6,
			("owner circling at walk speed: never above the limit (biggest %.1f degrees a frame, trails by up to %.0f degrees)"):format(
				biggest,
				lag
			)
		)
	end
	-- small turns still ease in and settle (no overshoot, no jitter)
	do
		local yaw, target, last, overshoot = 0, math.rad(20), math.huge, false
		local shrinking = true
		for _ = 1, fps * 2 do
			yaw = PM.turn(yaw, target, dt, A.TurnSpeed, A.TurnMaxDegrees)
			local left = PM.angleTo(yaw, target)
			if left < -1e-9 then
				overshoot = true
			end
			if math.abs(left) > last + 1e-12 then
				shrinking = false
			end
			last = math.abs(left)
		end
		check(
			not overshoot and shrinking and last < math.rad(0.5),
			"a small turn eases in and settles without overshooting"
		)
	end
end

print("Shortest way round")
check(
	math.abs(deg(PM.angleTo(math.rad(170), math.rad(-170))) - 20) < 1e-6,
	"from 170 to -170 degrees turns 20 degrees, not 340"
)
check(PM.ease(0.5, 1, 1, 0) == 1, "DanceEase = 0 switches at once, like before")
check(
	PM.turn(0, math.rad(90), 1 / 60, A.TurnSpeed, 0) > math.rad(5),
	"TurnMaxDegrees = 0 turns without a limit, like before"
)

print()
if failures > 0 then
	print(failures .. " FAILED")
	error("pre_s24_motion_test failed")
end
print("pre_s24_motion_test: all passed")
