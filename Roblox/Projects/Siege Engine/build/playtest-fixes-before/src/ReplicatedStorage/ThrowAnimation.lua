--!strict
-- ThrowAnimation: the spin throw, copied from the Throw Food For Animals videos
-- (S1 fix, 2026-11-14). It moves the character's joints directly, so it needs
-- no uploaded animation and works on R15 and R6 characters.
--
-- What the throw does (playtest 4 rebuild, posed in a 3D viewer against the reference):
--   0. a beat of stillness after the tap: the body braces (Config ThrowPauseSeconds)
--   1. a fast full spin, sinking into a deep crouch
--   2. the coil: crouched, bent forward, throwing arm stretched straight back
--   3. up and over: the arm comes over the top, big lunge, the seed leaves the
--      hand (Config WindupSeconds after the pause), with a white slash from the hand
--   4. follow-through, then settle back to the ready pose
--
-- Use (client only):
--   ThrowAnimation.SetAiming(char, true)     -- hold the seed ready
--   ThrowAnimation.Throw(char, releaseAt, pause, slash)
--                                            -- play the throw; the seed leaves
--                                            -- the hand releaseAt seconds after this call;
--                                            -- the first `pause` seconds of that are the brace
--   ThrowAnimation.SetAiming(char, false)    -- go back to standing normally
--   ThrowAnimation.Stop(char)                -- snap straight back to normal
-- Timing numbers live in Config.Launch. The poses below are art, like the seed models.

local RunService = game:GetService("RunService")

local ThrowAnimation = {}

----------------------------------------------------------------------
-- The poses. Each joint: { x, y, z } turn in degrees, plus a body shift
-- (oy = down/up, oz = forward(-)/back(+)) for the Root.
-- Directions (as the character sees them):
--   shoulders: x+ = arm forward/up, z+ = right arm out to the side
--              (z- for the left arm), y+ = swing a raised arm forward
--   (once an arm is raised high, z- tips it out to the right instead)
--   elbows: x+ = bend.  hips: x+ = leg forward.  knees: x- = bend.  ankles: x+ = toes up.
--   Root / Waist: y+ = turn left (the spin), x- = lean forward.  Neck: x+ = look up.
----------------------------------------------------------------------
type Joint = { x: number?, y: number?, z: number?, oy: number?, oz: number? }
type Pose = { [string]: Joint }

local JOINTS = { "Root", "Waist", "Neck", "RShoulder", "RElbow", "LShoulder", "LElbow", "RHip", "RKnee", "RAnkle", "LHip", "LKnee", "LAnkle" }
local FIELDS = { "x", "y", "z", "oy", "oz" }

-- Ready to throw: standing easy, the seed held in the right hand by your side
-- (like the reference: no stiff "arm up" pose while the meter runs).
local AIM: Pose = {
	Root = { oy = -0.05 },
	RShoulder = { x = 12, z = 6 },
	RElbow = { x = 38 },
	LShoulder = { x = 4 },
	LElbow = { x = 8 },
}

-- Playtest 4 (2026-11-14): rebuilt again, this time posed on a test character
-- I could see (a 3D viewer), side by side with the reference frames:
--   a beat of stillness after the tap (PERFECT shows, the body braces), then
--   1. a fast full spin, dropping into a deep crouch with the seed tucked in
--   2. the coil: crouched and bent forward, throwing arm stretched straight back
--   3. the throw: up out of the crouch, arm over the top, big lunge, release
--   4. follow-through, then back to ready
-- The camera cuts to the front during the spin, so the coil and the throw are
-- seen from the front (see LaunchClient).

-- Bracing during the pause after the tap: knees bent, a little coiled.
local BRACE: Pose = {
	Root = { oy = -0.22 },
	Waist = { x = -8, y = -12 },
	RShoulder = { x = -15, z = 12 },
	RElbow = { x = 40 },
	LShoulder = { x = 25, z = -10 },
	LElbow = { x = 45 },
	RHip = { x = 33 },
	RKnee = { x = -58 },
	RAnkle = { x = 25 },
	LHip = { x = 33 },
	LKnee = { x = -58 },
	LAnkle = { x = 25 },
}

-- The throw, as keyframes. Time is in seconds at normal speed, counted from the
-- end of the pause. The key marked Release is when the seed leaves the hand
-- (the whole throw is stretched so that key lands on Config.Launch.WindupSeconds).
local KEYS: { { t: number, release: boolean?, pose: Pose } } = {
	-- (key 1 is filled in with the brace pose, or whatever pose you're in)
	{ t = 0, pose = BRACE },
	-- 1. the spin: one full turn to the left, sinking, both hands tucking the seed in
	{ t = 0.10, pose = {
		Root = { y = 120, oy = -0.5 },
		Waist = { x = -15, y = 25 },
		Neck = { y = 20 },
		RShoulder = { x = 50, z = -25 },
		RElbow = { x = 110 },
		LShoulder = { x = 50, z = 25 },
		LElbow = { x = 110 },
		RHip = { x = 50 },
		RKnee = { x = -88 },
		RAnkle = { x = 38 },
		LHip = { x = 50 },
		LKnee = { x = -88 },
		LAnkle = { x = 38 },
	} },
	{ t = 0.20, pose = {
		Root = { y = 265, oy = -0.8 },
		Waist = { x = -25, y = 10 },
		RShoulder = { x = 50, z = -25 },
		RElbow = { x = 110 },
		LShoulder = { x = 50, z = 25 },
		LElbow = { x = 110 },
		RHip = { x = 65 },
		RKnee = { x = -112 },
		RAnkle = { x = 47 },
		LHip = { x = 65 },
		LKnee = { x = -112 },
		LAnkle = { x = 47 },
	} },
	-- 2. the coil: facing the valley again, deep crouch, bent forward and twisted
	--    right, throwing arm straight back, the other arm pointing down the valley
	{ t = 0.30, pose = {
		Root = { x = -10, y = 360, oy = -0.95 },
		Waist = { x = -30, y = -55 },
		Neck = { x = 5, y = 35 },
		RShoulder = { x = -20, z = 65 },
		RElbow = { x = 10 },
		LShoulder = { x = 80, z = -10 },
		LElbow = { x = 35 },
		RHip = { x = 72 },
		RKnee = { x = -126 },
		RAnkle = { x = 54 },
		LHip = { x = 72 },
		LKnee = { x = -126 },
		LAnkle = { x = 54 },
	} },
	{ t = 0.46, pose = {
		Root = { x = -12, y = 360, oy = -1.05 },
		Waist = { x = -34, y = -70 },
		Neck = { x = 8, y = 45 },
		RShoulder = { x = -30, z = 72 },
		RElbow = { x = 10 },
		LShoulder = { x = 85, z = -10 },
		LElbow = { x = 35 },
		RHip = { x = 76 },
		RKnee = { x = -133 },
		RAnkle = { x = 57 },
		LHip = { x = 76 },
		LKnee = { x = -133 },
		LAnkle = { x = 57 },
	} },
	-- 3. up out of the crouch: the arm cocks over the top, hand behind the head
	{ t = 0.54, pose = {
		Root = { x = -5, y = 372, oy = -0.2, oz = -0.2 },
		Waist = { x = -5, y = -30 },
		Neck = { x = 10 },
		RShoulder = { x = 165, z = 15 },
		RElbow = { x = 95 },
		LShoulder = { x = 95, z = -20 },
		LElbow = { x = 10 },
		LHip = { x = 45 },
		LKnee = { x = -50 },
		LAnkle = { x = 5 },
		RHip = { x = 10 },
		RKnee = { x = -45 },
		RAnkle = { x = 35 },
	} },
	--    the lunge: the arm whips straight through and the seed leaves the hand
	{ t = 0.60, release = true, pose = {
		Root = { x = -22, y = 385, oy = -0.27, oz = -0.6 },
		Waist = { x = -25, y = 30 },
		Neck = { x = 25, y = -25 },
		RShoulder = { x = 160, z = -5 },
		RElbow = { x = 5 },
		LShoulder = { x = -30, z = -30 },
		LElbow = { x = 70 },
		LHip = { x = 48 },
		LKnee = { x = -52 },
		LAnkle = { x = 4 },
		RHip = { x = -30 },
		RKnee = { x = -8 },
		RAnkle = { x = 38 },
	} },
	-- 4. follow-through: the arm carries on down across the body
	{ t = 0.70, pose = {
		Root = { x = -25, y = 400, oy = -0.42, oz = -0.9 },
		Waist = { x = -25, y = 45 },
		Neck = { x = 25, y = -35 },
		RShoulder = { x = 95, z = -45 },
		RElbow = { x = 25 },
		LShoulder = { x = -55, z = -35 },
		LElbow = { x = 60 },
		LHip = { x = 60 },
		LKnee = { x = -75 },
		LAnkle = { x = 15 },
		RHip = { x = -15 },
		RKnee = { x = -35 },
		RAnkle = { x = 50 },
	} },
	{ t = 0.95, pose = {
		Root = { x = -20, y = 392, oy = -0.38, oz = -0.7 },
		Waist = { x = -20, y = 35 },
		Neck = { x = 20, y = -25 },
		RShoulder = { x = 70, z = -35 },
		RElbow = { x = 30 },
		LShoulder = { x = -40, z = -30 },
		LElbow = { x = 50 },
		LHip = { x = 55 },
		LKnee = { x = -70 },
		LAnkle = { x = 15 },
		RHip = { x = -12 },
		RKnee = { x = -32 },
		RAnkle = { x = 44 },
	} },
	-- 5. settle back to ready (one full turn later, so it looks the same)
	{ t = 1.25, pose = {
		Root = { y = 360, oy = -0.05 },
		RShoulder = { x = 12, z = 6 },
		RElbow = { x = 38 },
		LShoulder = { x = 4 },
		LElbow = { x = 8 },
	} },
}

local RELEASE_T = 0.60
for _, k in KEYS do
	if k.release then
		RELEASE_T = k.t
	end
end

-- the white slash behind the hand shows between these key times (the arm
-- coming over the top, the release, and the follow-through)
local SWOOSH_FROM, SWOOSH_TO = 0.47, 0.74

-- the slash's look; Config.Launch.Slash overrides these (see Throw)
local DEFAULT_SLASH = { Width = 3, Lifetime = 0.25 }

----------------------------------------------------------------------
-- Smooth curve through keyframes (Catmull-Rom), so the spin never stops
-- and starts again at each key. Also used by the throw camera.
----------------------------------------------------------------------
local function cr(p0: number, p1: number, p2: number, p3: number, u: number): number
	local u2, u3 = u * u, u * u * u
	return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 + (-p0 + 3 * p1 - 3 * p2 + p3) * u3)
end

-- times: sorted key times; values: one number per key. Returns the value at t.
function ThrowAnimation.spline(times: { number }, values: { number }, t: number): number
	local n = #times
	if t <= times[1] then
		return values[1]
	end
	if t >= times[n] then
		return values[n]
	end
	local i = 1
	while i < n - 1 and t > times[i + 1] do
		i += 1
	end
	local u = (t - times[i]) / math.max(1e-6, times[i + 1] - times[i])
	local p0 = values[math.max(1, i - 1)]
	local p3 = values[math.min(n, i + 2)]
	return cr(p0, values[i], values[i + 1], p3, u)
end

----------------------------------------------------------------------
-- Finding the joints on R15 and R6 characters
----------------------------------------------------------------------
local R15 = {
	Root = { "LowerTorso", "Root" },
	Waist = { "UpperTorso", "Waist" },
	Neck = { "Head", "Neck" },
	RShoulder = { "RightUpperArm", "RightShoulder" },
	RElbow = { "RightLowerArm", "RightElbow" },
	LShoulder = { "LeftUpperArm", "LeftShoulder" },
	LElbow = { "LeftLowerArm", "LeftElbow" },
	RHip = { "RightUpperLeg", "RightHip" },
	RKnee = { "RightLowerLeg", "RightKnee" },
	LHip = { "LeftUpperLeg", "LeftHip" },
	LKnee = { "LeftLowerLeg", "LeftKnee" },
	RAnkle = { "RightFoot", "RightAnkle" }, -- ankles keep the feet flat in the deep crouch
	LAnkle = { "LeftFoot", "LeftAnkle" },
}
local R6 = {
	Root = { "HumanoidRootPart", "RootJoint" },
	Neck = { "Torso", "Neck" },
	RShoulder = { "Torso", "Right Shoulder" },
	LShoulder = { "Torso", "Left Shoulder" },
	RHip = { "Torso", "Right Hip" },
	LHip = { "Torso", "Left Hip" },
}

-- Both Motor6D and upgraded AnimationConstraint joints receive Transform
-- after Animator runs. Keep bind frames/rig attachments unchanged: editing
-- attachments disrupts retargeting on upgraded avatars.
-- Playtest fix 2026-11-14: before this only Motor6Ds were found, so with the new
-- joints the body never moved (the camera still swung, which is how it showed).
type Joint6 = { inst: Instance, base: CFrame, set: (CFrame) -> () }
type Rig = { [string]: Joint6 }

local function asJoint(inst: Instance?): Joint6?
	if not inst then
		return nil
	end
	if inst:IsA("Motor6D") then
		local m = inst :: Motor6D
		local base = m.C0
		return {
			inst = m,
			base = base,
			set = function(cf: CFrame)
				m.Transform = base:Inverse() * cf
			end,
		}
	end
	if inst.ClassName == "AnimationConstraint" then
		local a0 = (inst :: any).Attachment0 :: Attachment?
		if a0 then
			local constraint = inst :: any
			local base = a0.CFrame
			return {
				inst = inst,
				base = base,
				set = function(cf: CFrame)
					constraint.Transform = base:Inverse() * cf
				end,
			}
		end
	end
	return nil
end

local warned = false

local function findRig(char: Model): (Rig, boolean)
	local rig: Rig = {}
	local isR6 = char:FindFirstChild("Torso") ~= nil and char:FindFirstChild("UpperTorso") == nil
	for name, path in (if isR6 then R6 else R15) :: any do
		local part = char:FindFirstChild(path[1])
		local j = asJoint(part and part:FindFirstChild(path[2]))
		if not j then
			-- not where we expected: look anywhere in the character by name
			for _, d in char:GetDescendants() do
				if d.Name == path[2] then
					j = asJoint(d)
					if j then
						break
					end
				end
			end
		end
		if j then
			rig[name] = j
		end
	end
	if next(rig) == nil and not warned then
		warned = true
		warn("[ThrowAnimation] found no joints to move on " .. char.Name .. ", so the body won't do the throw")
	end
	return rig, isR6
end

----------------------------------------------------------------------
-- Per-character state
----------------------------------------------------------------------
type Values = { [string]: { [string]: number } }
type State = {
	char: Model,
	rig: Rig,
	r6: boolean,
	now: Values, -- the pose being shown
	mode: string, -- "Off", "Aim", "Throw"
	aimWanted: boolean,
	throwStart: number,
	pause: number, -- seconds of bracing before the snap
	pauseFrom: Values, -- the pose you were in when you tapped
	scale: number, -- throw time stretch
	curves: { [string]: { [string]: { number } } },
	trail: Trail?,
	emote: any?, -- { start, times, curves } while a one-shot emote plays
}

local states: { [Model]: State } = {}

local function blank(): Values
	local v: Values = {}
	for _, j in JOINTS do
		v[j] = { x = 0, y = 0, z = 0, oy = 0, oz = 0 }
	end
	return v
end

local function fromPose(p: Pose): Values
	local v = blank()
	for j, f in p do
		for _, k in FIELDS do
			v[j][k] = (f :: any)[k] or 0
		end
	end
	return v
end

local AIM_VALUES = fromPose(AIM)
local BRACE_VALUES = fromPose(BRACE)
local ZERO = blank()
local KEY_VALUES: { Values } = {}
local KEY_TIMES: { number } = {}
for i, k in KEYS do
	KEY_VALUES[i] = fromPose(k.pose)
	KEY_TIMES[i] = k.t
end

local function copy(v: Values): Values
	local out = blank()
	for j, f in v do
		for k, n in f do
			out[j][k] = n
		end
	end
	return out
end

-- Put the pose on the joints.
local function apply(s: State)
	local v = s.now
	local hum = s.char:FindFirstChildOfClass("Humanoid")
	local walking = hum and hum.MoveDirection.Magnitude > 0.1 and s.mode ~= "Throw"
	for name, j in s.rig do
		-- Walking around the pad is allowed. Only hold the arms ready while
		-- moving; let Animator keep the root, torso and legs walking normally.
		if walking and name ~= "RShoulder" and name ~= "RElbow" and name ~= "LShoulder" and name ~= "LElbow" then
			continue
		end
		local src = v[name]
		local x, y, z, oy, oz = src.x, src.y, src.z, src.oy, src.oz
		if s.r6 and name == "Root" then
			-- R6 has no waist: the root takes the waist's turn too
			local w = v.Waist
			x += w.x
			y += w.y
			z += w.z
			-- Keep the gentle R6 crouch, but preserve the full upward cheer hop.
			if s.mode ~= "Emote" or oy < 0 then oy *= 0.3 end
		elseif s.r6 and (name == "RHip" or name == "LHip") then
			x *= 0.35 -- ...and its straight legs swing less
		end
		if not j.inst.Parent then
			continue
		end
		local rot = CFrame.Angles(0, math.rad(y), 0) * CFrame.Angles(0, 0, math.rad(z)) * CFrame.Angles(math.rad(x), 0, 0)
		j.set(CFrame.new(j.base.Position + Vector3.new(0, oy, oz)) * rot * j.base.Rotation)
	end
end

local function restore(s: State)
	for _, j in s.rig do
		if j.inst.Parent then
			j.set(j.base)
		end
	end
	local trail = s.trail
	if trail then
		for _, a in { trail.Attachment0, trail.Attachment1 } do
			if a then
				a:Destroy()
			end
		end
		trail:Destroy()
		s.trail = nil
	end
end

-- The white slash: a wide ribbon that sticks out past the hand like a blade,
-- so the whip and the follow-through spin sweep a big white crescent.
local function makeTrail(char: Model, slash: any): Trail?
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not (hand and hand:IsA("BasePart")) then
		return nil
	end
	local h = hand.Size.Y
	local width = (slash and slash.Width) or DEFAULT_SLASH.Width
	local a0 = Instance.new("Attachment")
	a0.Name = "SwooshTop"
	a0.Position = Vector3.new(0, h * 0.3, 0)
	a0.Parent = hand
	local a1 = Instance.new("Attachment")
	a1.Name = "SwooshBottom"
	a1.Position = Vector3.new(0, -h / 2 - width, 0)
	a1.Parent = hand
	local trail = Instance.new("Trail")
	trail.Name = "ThrowSwoosh"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
	trail.Lifetime = (slash and slash.Lifetime) or DEFAULT_SLASH.Lifetime
	trail.MinLength = 0.05
	trail.LightEmission = 0
	trail.Enabled = false
	trail.Parent = hand
	return trail
end

local function getState(char: Model): State?
	local s = states[char]
	if s then
		return s
	end
	local rig, r6 = findRig(char)
	if next(rig) == nil then
		return nil
	end
	s = {
		char = char,
		rig = rig,
		r6 = r6,
		now = blank(),
		mode = "Off",
		aimWanted = false,
		throwStart = 0,
		pause = 0,
		pauseFrom = blank(),
		scale = 1,
		curves = {},
		trail = nil,
	}
	states[char] = s -- (a removed character is dropped in the next frame)
	return s
end

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
local function blendToward(s: State, target: Values, alpha: number): number
	local far = 0
	for j, f in s.now do
		local t = target[j]
		for k, n in f do
			local d = t[k] - n
			f[k] = n + d * alpha
			far = math.max(far, math.abs(d))
		end
	end
	return far
end

local function step(dt: number)
	for char, s in states do
		if not char.Parent then
			states[char] = nil
			continue
		end
		if s.mode == "Throw" then
			local e = os.clock() - s.throwStart
			local t = (e - s.pause) / s.scale
			local last = KEY_TIMES[#KEY_TIMES]
			if e < s.pause then
				-- the beat after the tap: settle into the brace and hold still
				local u = math.clamp(e / math.max(0.05, s.pause * 0.4), 0, 1)
				local k = 1 - (1 - u) * (1 - u)
				for j, f in s.now do
					local a, b = s.pauseFrom[j], BRACE_VALUES[j]
					for key in f do
						f[key] = a[key] + (b[key] - a[key]) * k
					end
				end
				if s.trail then
					s.trail.Enabled = false
				end
			elseif t >= last then
				-- done: back to ready (or to normal), one full turn later = same look
				s.now = copy(KEY_VALUES[#KEY_VALUES])
				s.now.Root.y -= 360 * math.floor(s.now.Root.y / 360 + 0.5)
				s.mode = if s.aimWanted then "Aim" else "Off"
				if s.trail then
					s.trail.Enabled = false
				end
			else
				for j, f in s.curves do
					local out = s.now[j]
					for k, values in f do
						out[k] = ThrowAnimation.spline(KEY_TIMES, values, t)
					end
				end
				if s.trail then
					s.trail.Enabled = t >= SWOOSH_FROM and t <= SWOOSH_TO
				end
			end
			apply(s)
		elseif s.mode == "Emote" and s.emote then
			local em = s.emote
			local t = os.clock() - em.start
			if t >= em.times[#em.times] then
				s.now = copy(if s.aimWanted then AIM_VALUES else ZERO)
				if char:GetAttribute("VisualEmoteToken") == em.token then char:SetAttribute("VisualEmoteToken", nil) end
				s.emote = nil
				s.mode = if s.aimWanted then "Aim" else "Off"
			else
				for j, f in em.curves do
					local out = s.now[j]
					for k, values in f do
						out[k] = ThrowAnimation.spline(em.times, values, t)
					end
				end
			end
			apply(s)
		elseif s.mode == "Aim" then
			blendToward(s, AIM_VALUES, 1 - math.exp(-dt * 12))
			apply(s)
		else -- "Off": ease back to normal, then let go of the joints
			local far = blendToward(s, ZERO, 1 - math.exp(-dt * 12))
			if far < 0.5 then
				restore(s)
				states[char] = nil
			else
				apply(s)
			end
		end
	end
end

local connected = false
local function ensureRunning()
	if connected or not RunService:IsClient() then
		return
	end
	connected = true
	-- Animator updates between PreAnimation and PreSimulation. Apply the
	-- procedural pose afterwards so the two animations cannot fight.
	RunService.PreSimulation:Connect(step)
end

----------------------------------------------------------------------
-- API
----------------------------------------------------------------------
function ThrowAnimation.SetAiming(char: Model?, on: boolean)
	if not char then
		return
	end
	local s = if on then getState(char) else states[char]
	if not s then
		return
	end
	ensureRunning()
	s.aimWanted = on
	if s.mode ~= "Throw" and s.mode ~= "Emote" then
		s.mode = if on then "Aim" else "Off"
	end
end

-- Play the throw. releaseAt = seconds from now until the seed leaves the hand.
-- pause = how much of that is the still beat at the start (the rest is the snap).
-- slash = { Width, Lifetime } for the white slash (optional).
function ThrowAnimation.Throw(char: Model?, releaseAt: number, pause: number?, slash: any?)
	if not char then
		return
	end
	local s = getState(char)
	if not s then
		return
	end
	ensureRunning()
	if s.mode == "Throw" then
		return -- already throwing
	end
	releaseAt = math.max(0.05, releaseAt)
	local p = math.clamp(pause or 0, 0, releaseAt - 0.05)
	s.mode = "Throw"
	char:SetAttribute("VisualEmoteToken", nil)
	s.emote = nil
	s.throwStart = os.clock()
	s.pause = p
	s.pauseFrom = copy(s.now)
	s.scale = (releaseAt - p) / RELEASE_T
	-- one curve per joint and direction, starting from the brace (or, with no
	-- pause, from the pose you're in now)
	local start = if p > 0 then BRACE_VALUES else s.now
	local curves: { [string]: { [string]: { number } } } = {}
	for _, j in JOINTS do
		curves[j] = {}
		for _, k in FIELDS do
			local values = table.create(#KEY_VALUES, 0)
			values[1] = start[j][k]
			for i = 2, #KEY_VALUES do
				values[i] = KEY_VALUES[i][j][k]
				-- S10 art overrides retain the exact server-synced release key/time.
				local poses = slash and slash.Poses
				local override = poses and poses[i] and poses[i][j]
				if override and override[k] ~= nil then
					values[i] = override[k]
				end
			end
			curves[j][k] = values
		end
	end
	s.curves = curves
	if not s.trail or not s.trail.Parent then
		s.trail = makeTrail(char, slash)
	end
end

----------------------------------------------------------------------
-- Emotes: short one-shot body animations for reward moments.
-- Times are seconds at normal speed. Poses are art, like the throw above.
-- Each emote starts from the pose you are in and ends standing normally.
----------------------------------------------------------------------
local EMOTES: { [string]: { { t: number, pose: Pose } } } = {
	-- Reveal payoff: small dip, jump with both arms thrown up, land, settle.
	Cheer = {
		{ t = 0.12, pose = { Root = { oy = -0.25 }, RShoulder = { x = -20 }, LShoulder = { x = -20 } } },
		{ t = 0.32, pose = {
			Root = { oy = 1.3 },
			Neck = { x = 10 },
			RShoulder = { x = 170, z = -18 },
			LShoulder = { x = 170, z = 18 },
		} },
		{ t = 0.50, pose = {
			Root = { oy = 0.9 },
			RShoulder = { x = 160, z = -28 },
			RElbow = { x = 20 },
			LShoulder = { x = 160, z = 28 },
			LElbow = { x = 20 },
		} },
		{ t = 0.68, pose = { Root = { oy = -0.2 }, RShoulder = { x = 150, z = -20 }, LShoulder = { x = 150, z = 20 } } },
		{ t = 0.95, pose = {} },
	},
	-- Putting a plant in the ground: dip, push both hands down and forward, pop back up.
	Plant = {
		{ t = 0.14, pose = {
			Root = { oy = -0.45 },
			Waist = { x = -12 },
			RShoulder = { x = 55 },
			RElbow = { x = 25 },
			LShoulder = { x = 55 },
			LElbow = { x = 25 },
		} },
		{ t = 0.30, pose = {
			Root = { oy = -0.55 },
			Waist = { x = -16 },
			RShoulder = { x = 40 },
			LShoulder = { x = 40 },
		} },
		{ t = 0.48, pose = { Root = { oy = 0.2 }, RShoulder = { x = 15 }, LShoulder = { x = 15 } } },
		{ t = 0.65, pose = {} },
	},
	-- Selling and buying: one quick fist pump with the right arm.
	Pump = {
		{ t = 0.10, pose = { Root = { oy = -0.15 }, RShoulder = { x = 30 }, RElbow = { x = 120 } } },
		{ t = 0.26, pose = { Root = { oy = 0.35 }, RShoulder = { x = 165, z = 10 }, RElbow = { x = 10 } } },
		{ t = 0.42, pose = { Root = { oy = 0 }, RShoulder = { x = 150, z = 10 }, RElbow = { x = 30 } } },
		{ t = 0.62, pose = {} },
	},
}

-- Play an emote ("Cheer", "Plant" or "Pump"). speed 1 = normal, 2 = twice as fast.
-- Never interrupts a throw. Returns true if it started.
function ThrowAnimation.Emote(char: Model?, name: string, speed: number?): boolean
	local keys = EMOTES[name]
	if not char or not keys or (speed ~= nil and (speed <= 0 or speed ~= speed or math.abs(speed) == math.huge)) then
		return false
	end
	local s = getState(char)
	if not s or s.mode == "Throw" then
		return false
	end
	ensureRunning()
	local rate = math.max(0.1, speed or 1)
	local times = table.create(#keys + 1, 0)
	local poses = table.create(#keys, ZERO)
	for i, k in keys do
		times[i + 1] = k.t / rate
		poses[i] = fromPose(k.pose)
	end
	local curves: { [string]: { [string]: { number } } } = {}
	for _, j in JOINTS do
		curves[j] = {}
		for _, f in FIELDS do
			local values = table.create(#keys + 1, 0)
			values[1] = s.now[j][f]
			for i = 1, #keys do
				values[i + 1] = poses[i][j][f]
			end
			curves[j][f] = values
		end
	end
	local token = os.clock()
	s.emote = { name = name, start = token, token = token, times = times, curves = curves }
	-- Local Instance state also coordinates callers in Studio's separate command context.
	char:SetAttribute("VisualEmoteToken", token)
	s.mode = "Emote"
	return true
end

-- Pose owners yield while an emote owns the arms. No replicated gameplay state.
function ThrowAnimation.IsEmoting(char: Model?): boolean
	return char ~= nil and char:GetAttribute("VisualEmoteToken") ~= nil
end

function ThrowAnimation.IsThrowing(char: Model?): boolean
	local s = char and states[char]
	return s ~= nil and s.mode == "Throw"
end

-- Snap straight back to normal (respawn, going home).
function ThrowAnimation.Stop(char: Model?)
	if char then char:SetAttribute("VisualEmoteToken", nil) end
	local s = char and states[char]
	if s then
		restore(s)
		states[char :: Model] = nil
	end
end

return ThrowAnimation
