--!strict
-- LaunchVisuals: draws the throw on this screen (M2, reworked in S1).
--   * the seed in your throwing hand while you aim
--   * the seed flying down the valley with a coloured streak behind it
--   * a puff of dirt and a little dirt patch where it first touches
--   * S2: the seed bounces twice, rolls and stops (Config.Landing), then sinks
--     into the ground during the growth reveal's pause (GrowthReveal grows the plant)
--   * S1: the "Best: 2,140" flag at your longest throw (only you see it)
--   * hides other players standing right next to you on the throw strip
--   * S1 fix: plays the spin throw on other players when they throw, so you see them throw too
-- Nothing here decides anything. The server sends "Shot" and "Landed".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local SeedModels = require(ReplicatedStorage:WaitForChild("SeedModels"))
local SeedEffects = require(ReplicatedStorage:WaitForChild("SeedEffects"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local ThrowAnimation = require(ReplicatedStorage:WaitForChild("ThrowAnimation"))
local FlightFlair = require(ReplicatedStorage:WaitForChild("FlightFlair")) -- S18
local Hype = require(ReplicatedStorage:WaitForChild("Hype"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Launch") :: RemoteEvent

local L = Config.Launch
local F = Config.Flight
local C = Config.Colors
local LD = Config.Landing
local G = Config.Growth

local map = Workspace:WaitForChild("Map")
local launchArea = map:WaitForChild("Launch")
local me = Players.LocalPlayer

local fx = Instance.new("Folder")
fx.Name = "LaunchFX"
fx.Parent = Workspace

local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Addendum 1: with streaming on, this phone only has the map near the player.
-- During a throw, ask for the map around where the seed is going.
local lastStream = 0
local function streamAround(pos: Vector3)
	if not Workspace.StreamingEnabled then
		return
	end
	task.spawn(function()
		pcall(function()
			me:RequestStreamAroundAsync(Vector3.new(pos.X, 0, pos.Z), 2)
		end)
	end)
end

local function makeSeed(index: number): Model
	return SeedModels.build(Config, index)
end

-- S18: every seed has its own trail now (Config.SeedTrails); this older one is
-- only used if that list is missing.
local function addTrail(m: Model, index: number): any
	if Config.SeedTrails then
		return FlightFlair.trail(Config, m, index)
	end
 if index >= 3 then return nil end -- higher tiers use authored geometric comet wakes
	local def = Config.Seeds[index] or Config.Seeds[1]
	local core = m:FindFirstChild("Core") :: BasePart
	local d = m:GetAttribute("Diameter") :: number
	local a0 = Instance.new("Attachment")
	local tw = Config.Launch.SeedTrailWidth or 0.3
	a0.Position = Vector3.new(0, d * tw, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -d * tw, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = Config.Launch.SeedTrailSeconds or 0.35
	trail.WidthScale = NumberSequence.new(1, 0) -- S15: tapers to a point, so it never fans out at the camera
	trail.Color = ColorSequence.new(def.Trail or Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.FaceCamera = true
	trail.Parent = core
	return nil
end

----------------------------------------------------------------------
-- The seed in your hand
----------------------------------------------------------------------
local held: Model? = nil
local heldIndex = 0

local function handPoint(): Vector3?
	local char = me.Character
	if not char then
		return nil
	end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if hand and hand:IsA("BasePart") then
		return (hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - 0.25, 0)).Position -- tucked into the hand (the held seed is small now)
	end
	return nil
end

local function rootFacing(): CFrame
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.CFrame.Rotation
	end
	return CFrame.new()
end

local function dropHeld()
	if held then
		held:Destroy()
		held = nil
		heldIndex = 0
	end
end

----------------------------------------------------------------------
-- Flying seeds
----------------------------------------------------------------------
-- touchAt / stopAt: when it first touches the ground and when it lies still
-- (predicted from "Shot", then corrected by "Landed", e.g. after a skip).
-- touches: how many times it has touched the ground so far (for the puffs).
type Flight = { data: any, seed: Model, extra: Model?, releaseFrom: Vector3?, touchAt: number, stopAt: number, touches: number, landed: boolean, art: any?, trail: any?, extraTrail: any?, lastZ: number?, nextGate: number?, ringAt: number?, bestPassed: boolean? }
local perfectStreak = 0 -- S18: your Perfect throws in a row (the aura and trail colours)
local flights: { [number]: Flight } = {} -- by userId

local function flightPos(f: Flight, t: number): (Vector3, number)
	local data = f.data
	if t < data.flyAt then
		-- still in the hand during the arm swing
		return handPoint() or data.from, 0
	end
	if t >= f.touchAt and data.rest then
		-- S2: bouncing, rolling, then lying still (and sinking in during the pause)
		local p, touches = LaunchMath.settlePoint(LD, data.to, data.rest, t - f.touchAt)
		if t > f.stopAt then
			local u = math.clamp((t - f.stopAt) / math.max(1e-3, G.PauseSeconds), 0, 1)
			local d = (f.seed:GetAttribute("Diameter") :: number?) or L.CraterSize
			p -= Vector3.new(0, d * G.SeedSink * u * u, 0)
		end
		return p, touches
	end
	local u = LaunchMath.shownProgress(Config, data, t - data.flyAt) -- S18: + Perfect slow motion and Zone Rush (same landing time)
	local p = LaunchMath.arcPoint(data.from, data.to, data.apex, u, L.ArcFloat) -- playtest 2026-11-18: floatier arc
	-- start exactly where the hand let go, blending onto the server's arc
	if f.releaseFrom then
		p += (f.releaseFrom - data.from) * (1 - u) ^ 3
	end
	return p, 0
end

----------------------------------------------------------------------
-- Landing effects
----------------------------------------------------------------------
local function fadeAndDestroy(parts: { BasePart }, delaySeconds: number, fadeSeconds: number)
	task.delay(delaySeconds, function()
		local info = TweenInfo.new(fadeSeconds)
		for _, p in parts do
			if p.Parent then
				TweenService:Create(p, info, { Transparency = 1 }):Play()
			end
		end
		task.wait(fadeSeconds)
		for _, p in parts do
			p:Destroy()
		end
	end)
end

local function bandColor(band: number): Color3
	local b = Config.Bands[math.max(1, band)]
	return b and b.GroundB or C.Grass
end

local function dirtPatch(pos: Vector3, size: number, band: number)
	local ground = Vector3.new(pos.X, 0, pos.Z)
	local parts: { BasePart } = {}
	local patch = Instance.new("Part")
	patch.Size = Vector3.new(size, 0.3, size)
	patch.CFrame = CFrame.new(ground + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, math.rad(math.random(0, 90)), 0)
	patch.Color = C.Dirt
	patch.TopSurface = Enum.SurfaceType.Studs
	patch.Anchored = true
	patch.CanCollide = false
	patch.CanQuery = false
	patch.CanTouch = false
	patch.CastShadow = false
	patch.Parent = fx
	table.insert(parts, patch)
	-- clods of dirt and grass hopping out
	for i = 1, 6 do
		local s = 0.5 + math.random() * 0.5
		local clod = Instance.new("Part")
		clod.Size = Vector3.new(s, s, s)
		clod.CFrame = CFrame.new(ground + Vector3.new(0, s, 0))
		clod.Color = if i % 2 == 0 then C.Dirt else bandColor(band)
		clod.TopSurface = Enum.SurfaceType.Studs
		clod.CanQuery = false
		clod.CanTouch = false
		clod.Parent = fx
		local a = math.random() * math.pi * 2
		clod.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 12, 22 + math.random() * 10, math.sin(a) * 12)
		fadeAndDestroy({ clod }, 1, 0.4)
	end
	fadeAndDestroy(parts, math.max(0, L.CraterSeconds - 0.8), 0.8)
end

local function puff(pos: Vector3, size: number, color: Color3, count: number)
	local holder = Instance.new("Part")
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Size = Vector3.new(1, 1, 1)
	holder.CFrame = CFrame.new(pos.X, 1, pos.Z)
	holder.Parent = fx
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size * 0.9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(size * 1.2, size * 2.2)
	e.SpreadAngle = Vector2.new(70, 70)
	e.EmissionDirection = Enum.NormalId.Top
	e.Drag = 4
	e.Rate = 0
	e.Parent = holder
	e:Emit(count)
	task.delay(1.5, function()
		holder:Destroy()
	end)
end

local function ring(pos: Vector3, size: number, color: Color3)
	-- S13: a crisp shockwave ring racing out across the ground
	Juice.ring(Vector3.new(pos.X, 0.3, pos.Z), color, size * 0.5, size * 3)
end

-- S21: which Config.LandingImpact tier a seed hits with (the last one whose From it reaches)
local function landingTier(ball: number?): any
	local found = nil
	for _, t in Config.LandingImpact.Tiers do
		if (ball or 1) >= t.From then
			found = t
		end
	end
	return found
end

-- S21: a blocky crater: a dark sunk disc with a ring of dirt and grass blocks thrown up
-- round its rim, which sink back and fade
local function crater(ground: Vector3, size: number, seconds: number, rim: Color3)
	local parts: { BasePart } = {}
	local hole = Instance.new("Part")
	hole.Shape = Enum.PartType.Cylinder
	hole.Size = Vector3.new(0.25, size, size)
	hole.CFrame = CFrame.new(ground + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	hole.Color = Config.LandingImpact.CraterColor
	hole.Material = Enum.Material.SmoothPlastic
	hole.Anchored, hole.CanCollide, hole.CanQuery, hole.CanTouch, hole.CastShadow = true, false, false, false, false
	hole.Parent = fx
	table.insert(parts, hole)
	local n = 12
	for i = 1, n do
		local a = i / n * math.pi * 2
		local b = Instance.new("Part")
		local s = size * 0.16 * (0.8 + math.random() * 0.4)
		b.Size = Vector3.new(s, s * 0.7, s)
		b.CFrame = CFrame.new(ground + Vector3.new(math.cos(a) * size * 0.5, s * 0.2, math.sin(a) * size * 0.5)) * CFrame.Angles(math.random() * 0.6, a, math.random() * 0.6)
		b.Color = if i % 3 == 0 then C.Dirt else rim
		b.TopSurface = Enum.SurfaceType.Studs
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch = true, false, false, false
		b.Parent = fx
		table.insert(parts, b)
	end
	fadeAndDestroy(parts, math.max(0, seconds - 0.8), 0.8)
end

local function impact(data: any)
	local def = Config.Seeds[data.ball] or Config.Seeds[1]
	local size = L.CraterSize * def.Size * (if data.perfect then 1.3 else 1)
	local pos = data.position
	if L.DirtPatch ~= false then -- S15: off by default (TFFA leaves clean grass; the reveal brings its own mound)
		dirtPatch(pos, size, data.band)
	end
	puff(pos, size, Color3.fromRGB(235, 215, 175), if data.perfect then 24 else 14)
	ring(pos, size, if data.perfect then L.Perfect.Color else Color3.new(1, 1, 1))
	-- S13: the landing hits harder: a wide second ring, cubes in the zone's
	-- colour and glints; a perfect throw adds a beam of light
	local TJ = Config.ThrowJuice
	local ground = Vector3.new(pos.X, 0.3, pos.Z)
	local tint = bandColor(data.band)
	Juice.ring(ground, tint, size, TJ.LandRing * (if data.perfect then 1.4 else 1), 0.7, 14)
	Juice.cubes(ground + Vector3.new(0, 0.6, 0), { tint, C.Dirt, Color3.new(1, 1, 1) }, TJ.LandCubes, 20, 0.5)
	Juice.sparkles(ground + Vector3.new(0, 1.5, 0), Color3.new(1, 1, 1), TJ.LandGlints, 7)
	if data.perfect then
		Juice.pillar(ground, L.Perfect.Color, 40, 2.2)
	end
	-- S21: the bigger the seed, the bigger the hit (Config.LandingImpact): a puff for the
	-- first seeds, then a crater, then a shockwave racing out (and a beam for the best)
	local tier = landingTier(data.ball)
	if tier then
		for i = 2, tier.Rings or 1 do
			task.delay((i - 1) * 0.09, function()
				Juice.ring(ground, if i % 2 == 0 then Color3.new(1, 1, 1) else tint, size * 0.5, TJ.LandRing * (1 + i * 0.35), 0.6 + i * 0.1, 12)
			end)
		end
		if (tier.Cubes or 0) > 0 then
			Juice.cubes(ground + Vector3.new(0, 0.6, 0), { tint, C.Dirt, def.Color or Color3.new(1, 1, 1) }, tier.Cubes, 22 + tier.Cubes * 0.4, 0.55)
		end
		if tier.CraterSize then
			crater(ground, tier.CraterSize * def.Size, tier.CraterSeconds or 2.5, tint)
		end
		if tier.Shock then
			Juice.shock(ground, def.Trail or Color3.new(1, 1, 1), size * 0.5, tier.Shock, 0.75)
		end
		if tier.Pillar then
			Juice.pillar(ground, def.Trail or def.Color, 50, 3, 0.8)
		end
		if (tier.Shake or 0) > 0 and data.userId == me.UserId then
			Hype.fovPunch(tier.Shake * 20, 0.35)
		end
	end
end

----------------------------------------------------------------------
-- S1: the "Best" flag at your longest throw (only on your screen)
----------------------------------------------------------------------
local bestFlag: Model? = nil

local function placeBestFlag(distance: number)
	if bestFlag then
		bestFlag:Destroy()
		bestFlag = nil
	end
	if distance <= 0 then
		return
	end
	local m = Instance.new("Model")
	m.Name = "BestFlag"
	local h = F.BestFlagHeight
	local foot = Vector3.new(F.BestFlagSide, 0, distance)
	local function piece(name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.TopSurface = Enum.SurfaceType.Studs
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = m
		return p
	end
	piece("Base", Vector3.new(3, 1, 3), CFrame.new(foot + Vector3.new(0, 0.5, 0)), C.WoodDark)
	piece("Pole", Vector3.new(0.8, h, 0.8), CFrame.new(foot + Vector3.new(0, h / 2, 0)), Color3.fromRGB(245, 245, 250))
	local cloth = piece("Cloth", Vector3.new(6, 3.6, 0.4), CFrame.new(foot + Vector3.new(-3.4, h - 2, 0)), F.BestFlagColor)
	piece("Top", Vector3.new(1.4, 1.4, 1.4), CFrame.new(foot + Vector3.new(0, h + 0.6, 0)), F.BestFlagColor)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 3)
	gui.StudsOffsetWorldSpace = Vector3.new(3.4, 3.4, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 3000
	gui.Adornee = cloth
	gui.Parent = cloth
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.TextScaled = true
	label.Text = "Best: " .. Format.commas(distance)
	label.TextColor3 = F.BestFlagColor
	local s = Instance.new("UIStroke")
	s.Color = C.TextOutline
	s.Thickness = 3
	s.Parent = label
	label.Parent = gui

	m.Parent = fx
	bestFlag = m
end

me:GetAttributeChangedSignal("BestThrow"):Connect(function()
	-- wait until the throw lands before moving the flag (the server sets it then)
	placeBestFlag((me:GetAttribute("BestThrow") :: number?) or 0)
	-- S18: the new flag pops up out of the ground
	if bestFlag and Config.BestFlagMoment then
		FlightFlair.raiseFlag(Config, bestFlag)
	end
end)
placeBestFlag((me:GetAttribute("BestThrow") :: number?) or 0)

----------------------------------------------------------------------
-- Events from the server
----------------------------------------------------------------------
remote.OnClientEvent:Connect(function(action: string, data: any)
	if typeof(data) ~= "table" or data.userId == nil then
		return
	end
	-- someone else threw: play the spin throw on them (your own starts on your tap)
	if action == "Shot" and data.userId ~= me.UserId then
		local other = Players:GetPlayerByUserId(data.userId)
		if other and other.Character and typeof(data.flyAt) == "number" then
			local left = math.max(0.05, data.flyAt - now())
			ThrowAnimation.Throw(other.Character, left, math.max(0, left - L.WindupSeconds), L.Slash)
		end
	end
	if data.userId ~= me.UserId and not L.ShowOtherPlayersShots then
		return
	end
	if action == "Shot" then
		local old = flights[data.userId]
		if old then
			old.seed:Destroy()
            if old.extra then old.extra:Destroy() end
		end
		if data.userId == me.UserId then
			dropHeld()
		end
		local seed = makeSeed(data.ball)
		local trail = addTrail(seed, data.ball)
		seed.Parent = fx
		local extra = nil
		local extraTrail = nil
        if (data.extra or 0) > 0 then
            extra = makeSeed(data.ball); extra.Name = "ExtraSeed"
            extraTrail = addTrail(extra, data.ball); extra.Parent = fx
        end
		if data.userId == me.UserId then
			perfectStreak = if data.perfect then perfectStreak + 1 else 0
		end
        local touchAt = data.flyAt + data.flight
		flights[data.userId] = {
			data = data,
			seed = seed,
            art = SeedEffects.flight(Config,seed,data.ball),
            extra = extra,
			releaseFrom = nil,
			touchAt = touchAt,
			stopAt = touchAt + LaunchMath.settleSeconds(LD),
			touches = 0,
			landed = false,
			trail = trail,
			extraTrail = extraTrail,
			nextGate = 2,
			ringAt = -math.huge,
		}
		-- S13: the pop at the hand the moment the seed leaves it
		do
			local who, shot = data.userId, data
			task.delay(math.max(0, data.flyAt - now()) + 0.03, function()
				local f = flights[who]
				if not f or f.data ~= shot then return end
				local TJ = Config.ThrowJuice
				local at = f.seed:GetPivot().Position
				local white = Color3.new(1, 1, 1)
				local color = if shot.perfect then TJ.PerfectColor else white
				Juice.shock(at, white, 1, TJ.ReleaseShock)
				if shot.perfect then
					Juice.shock(at, color, 2, TJ.ReleaseShock * 1.7, 0.55)
				end
				Juice.sparkles(at, color, TJ.ReleaseGlints, 6)
				Juice.cubes(at, { white, color }, TJ.ReleaseCubes, 14, 0.3, 0.3)
				-- S18: a Perfect cracks the ground under the thrower, with a shockwave
				if shot.perfect and Config.ThrowFlair then
					local thrower = Players:GetPlayerByUserId(who)
					local skip: { Instance } = { fx }
					if thrower and thrower.Character then
						table.insert(skip, thrower.Character)
					end
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = skip
					local hit = Workspace:Raycast(shot.from, Vector3.new(0, -40, 0), params)
					if hit then
						FlightFlair.crack(Config, hit.Position, fx)
					end
				end
			end)
		end
		if data.userId == me.UserId then
			streamAround(data.rest or data.to) -- where it stops first, so the plant has ground under it
			lastStream = now()
		end
	elseif action == "FastForward" then
		-- S17: the rest of this flight takes data.seconds (same landing spot)
		local f = flights[data.userId]
		if f and not f.landed and typeof(data.at) == "number" and typeof(data.seconds) == "number" then
			f.data.ff = { at = data.at, seconds = data.seconds }
			f.touchAt = f.data.flyAt + data.at + data.seconds
			f.stopAt = f.touchAt + LaunchMath.settleSeconds(LD)
		end
	elseif action == "Landed" then
		local f = flights[data.userId]
		if f then
			-- the server's real times (a skipped flight touches down early)
			if typeof(data.touchAt) == "number" and typeof(data.stopAt) == "number" then
				f.touchAt = data.touchAt
				f.stopAt = data.stopAt
			end
			f.landed = true
			f.touches = math.max(f.touches, 1)
			local trail = f.seed:FindFirstChildWhichIsA("Trail", true)
			if trail then
				trail.Enabled = false
			end
			FlightFlair.stopTrail(f.trail)
			FlightFlair.stopTrail(f.extraTrail)
		end
		impact(data)
	end
end)

-- S2: a smaller puff where the seed comes down on each bounce
local function bouncePuff(f: Flight, pos: Vector3)
	local def = Config.Seeds[f.data.ball] or Config.Seeds[1]
	local size = L.CraterSize * def.Size * LD.BouncePuff
	puff(pos, size, Color3.fromRGB(235, 215, 175), 8)
	ring(pos, size, Color3.new(1, 1, 1))
	Juice.cubes(Vector3.new(pos.X, 0.8, pos.Z), { bandColor(f.data.band or 1), Color3.new(1, 1, 1) }, Config.ThrowJuice.BounceCubes, 12, 0.35)
	-- S21: each bounce leaves a flat dirt scuff that fades
	local LI = Config.LandingImpact
	if (LI.BounceMark or 0) > 0 then
		local mark = Instance.new("Part")
		mark.Shape = Enum.PartType.Cylinder
		local d = size * LI.BounceMark
		mark.Size = Vector3.new(0.12, d, d * 1.4)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { fx }
		local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), params)
		local y = if hit then hit.Position.Y else pos.Y
		mark.CFrame = CFrame.new(Vector3.new(pos.X, y + 0.06, pos.Z)) * CFrame.Angles(0, 0, math.pi / 2)
		mark.Color = LI.CraterColor
		mark.Material = Enum.Material.SmoothPlastic
		mark.Transparency = 0.15
		mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = true, false, false, false, false
		mark.Parent = fx
		fadeAndDestroy({ mark }, math.max(0, LI.BounceMarkSeconds - 0.8), 0.8)
	end
end

local function removeFlight(userId: number)
	local f = flights[userId]
	if f then
		f.seed:Destroy()
        if f.extra then f.extra:Destroy() end
		flights[userId] = nil
	end
end

-- a new body: drop any seed still lying around (the reveal is cancelled too)
me.CharacterAdded:Connect(function()
	removeFlight(me.UserId)
end)
Players.PlayerRemoving:Connect(function(p)
	removeFlight(p.UserId)
end)

----------------------------------------------------------------------
-- S18: zone gates over every zone line, the charge glow round your hand,
-- rings every 1,000 studs and the NEW BEST flag moment
----------------------------------------------------------------------
local gates = FlightFlair.buildGates(Config, fx)
local aura: any = nil
local FM = Config.FlightMilestones

local function ownFlightExtras(f: Flight, pos: Vector3, t: number)
	if t < f.data.flyAt or t >= f.touchAt then
		return
	end
	local lastZ = f.lastZ or pos.Z
	f.lastZ = pos.Z
	-- through a gate
	local nextGate = f.nextGate or 2
	for _, g in gates do
		if g.band >= nextGate and lastZ < g.z and pos.Z >= g.z then
			FlightFlair.punchGate(Config, g, pos)
			f.nextGate = g.band + 1
		end
	end
	-- a ring every FM.Every studs
	if FM and FM.Every > 0 then
		local k = math.floor(pos.Z / FM.Every)
		if k >= 1 and k > math.floor(lastZ / FM.Every) and os.clock() - (f.ringAt or -math.huge) >= FM.MinGap then
			f.ringAt = os.clock()
			local studs = k * FM.Every
			local big = FM.BigEvery and studs % FM.BigEvery == 0
			local color = if big then FM.BigColor else FM.Color
			Juice.shock(pos, color, 2, FM.Ring * (if big then 1.6 else 1), 0.45)
			Hype.worldPop(pos + Vector3.new(0, 4, 0), Format.commas(studs), color, if big then 1.3 else 1)
		end
	end
	-- passing your best flag
	local best = f.data.best or 0
	if not f.bestPassed and bestFlag and best > 0 and f.data.distance > best + 0.5 and pos.Z >= best then
		f.bestPassed = true
		FlightFlair.spinFlag(Config, bestFlag)
	end
end

RunService.RenderStepped:Connect(function()
	local t = now()

	-- S18: the charge glow round your throwing hand while you aim
	local aiming = (me:GetAttribute("ThrowState") :: string?) == "Aiming" and Config.ThrowFlair ~= nil
	if aiming then
		local p = handPoint()
		if p then
			if not aura then
				aura = FlightFlair.aura(Config, fx)
			end
			aura.update(p, (me:GetAttribute("StationIndex") :: number?) or 1, perfectStreak)
		end
	elseif aura then
		aura.destroy()
		aura = nil
	end

	-- the seed in your hand while you aim
	local state = (me:GetAttribute("ThrowState") :: string?) or "Idle"
	if state == "Aiming" then
		local index = (me:GetAttribute("BallIndex") :: number?) or 1
		if not held or heldIndex ~= index then
			dropHeld()
			held = makeSeed(index)
			held:ScaleTo(L.HeldSeedScale)
			heldIndex = index
			held.Parent = fx
		end
		local p = handPoint()
		if p and held then
			SeedModels.place(held, CFrame.new(p) * rootFacing() * CFrame.Angles(math.rad(-60), 0, 0))
		end
	elseif held and state ~= "Thrown" then
		dropHeld()
	end

	for userId, f in flights do
		-- S2: gone once it has sunk into the ground (the plant grows from there).
		-- If "Landed" never arrives, it still goes after the reveal's safety time.
		local goneAt = f.stopAt + G.PauseSeconds + (if f.landed then 0 else G.SafetySeconds)
		if t >= goneAt then
			removeFlight(userId)
			continue
		end
		if t >= f.data.flyAt and not f.releaseFrom then
			f.releaseFrom = if userId == me.UserId then handPoint() or f.data.from else f.data.from
		end
		local pos, touches = flightPos(f, t)
		-- the 2nd and 3rd touches (the 1st is the big impact when "Landed" arrives)
		if f.landed and touches > f.touches then
			if touches == 2 or touches == 3 then
				bouncePuff(f, pos)
			end
			f.touches = touches
		end
		-- small in the hand, then grows to flying size just after it leaves
		local grow = if t < f.data.flyAt then 0 else math.clamp((t - f.data.flyAt) / math.max(1e-3, L.SeedGrowSeconds), 0, 1)
		local size = L.HeldSeedScale + ((L.FlightSeedScale or 1) - L.HeldSeedScale) * grow -- playtest 2026-11-18: smaller in the air (FlightSeedScale)
		if math.abs(f.seed:GetScale() - size) > 1e-3 then
			f.seed:ScaleTo(size)
		end
		local airSpin = math.max(0, math.min(t, f.touchAt) - f.data.flyAt) * Config.VisualFinish.FlightSpin[f.data.ball]
		local spin = airSpin
		if t >= f.touchAt then
			-- tumbling along the ground: turns by how far it has travelled, so it stops when it stops
			local d = (f.seed:GetAttribute("Diameter") :: number?) or 1
			local along = (pos - f.data.to) * Vector3.new(1, 0, 1)
			spin += along.Magnitude / math.max(0.1, d * 0.5) * LD.RollSpin
		end
        if f.art then
         local cam=Workspace.CurrentCamera
         local visible=t>=f.data.flyAt and t<f.touchAt and (not cam or (cam.CFrame.Position-pos).Magnitude<Config.VisualFinish.SeedFx.MaxVisibleDistance)
         SeedEffects.updateFlight(Config,f.art,pos,t,visible,function(at)
          local sample=flightPos(f,math.max(f.data.flyAt,at));return sample
         end)
        end
		SeedModels.place(f.seed, CFrame.new(pos) * CFrame.Angles(spin, airSpin * 0.3, 0))
		if userId == me.UserId then
			if f.trail and not f.landed then
				FlightFlair.tintTrail(Config, f.trail, perfectStreak, os.clock())
			end
			ownFlightExtras(f, pos, t)
		end
        if f.extra then
            f.extra:ScaleTo(size)
            local offset = Config.StoreArt.ExtraSeedOffset * grow
            SeedModels.place(f.extra, CFrame.new(pos + offset) * CFrame.Angles(spin, airSpin * 0.3, 0))
        end
		if userId == me.UserId and t - lastStream >= Config.Streaming.RequestEvery and t < f.touchAt then
			lastStream = t
			local to: Vector3 = f.data.rest or f.data.to
			-- S18: on fast long flights look further ahead (the seed covers ~4,000 studs a second)
			local S = Config.Streaming
			local speed = (f.data.distance or 0) / math.max(0.5, f.data.flight or 1)
			local ahead = math.max(S.AheadOfBall, speed * (S.AheadSeconds or 0))
			streamAround(Vector3.new(pos.X, 0, math.min(pos.Z + ahead, to.Z)))
			if ahead > S.AheadOfBall * 2 then
				streamAround(Vector3.new(pos.X, 0, math.min(pos.Z + ahead * 0.5, to.Z)))
			end
		end
	end
end)

----------------------------------------------------------------------
-- Other players on the throw strip are hidden on your screen while they stand
-- right next to you (Config.Launch.HideOthersWithin), so nobody blocks your
-- throw. S1 fix: the strip is the whole valley edge now, so players further
-- along it stay visible. They reappear when they move away or step off.
----------------------------------------------------------------------
local hidden: { [Player]: boolean } = {}

local function setHidden(p: Player, hide: boolean)
	local char = p.Character
	if not char then
		hidden[p] = nil
		return
	end
	local k = if hide then 1 else 0
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = k
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = if hide then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
	end
	hidden[p] = if hide then true else nil
end

Players.PlayerRemoving:Connect(function(p)
	hidden[p] = nil
end)

task.spawn(function()
	local zone = launchArea:WaitForChild("PadZone") :: BasePart
	while true do
		local myChar = me.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		for _, p in Players:GetPlayers() do
			if p ~= me then
				local char = p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local onPad = false
				if root and root:IsA("BasePart") then
					local rel = zone.CFrame:PointToObjectSpace(root.Position)
					local half = zone.Size / 2 + Vector3.new(2, 4, 2)
					onPad = math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
					if onPad and myRoot and myRoot:IsA("BasePart") then
						local flat = (root.Position - myRoot.Position) * Vector3.new(1, 0, 1)
						onPad = flat.Magnitude <= L.HideOthersWithin
					else
						onPad = false
					end
				end
				if onPad then
					setHidden(p, true)
				elseif hidden[p] then
					setHidden(p, false)
				end
			end
		end
		task.wait(0.15)
	end
end)
