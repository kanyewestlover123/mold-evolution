--!strict
-- FlightFlair (S18): the world-side extras for the throw and the flight.
-- Everything here is drawn on this phone only and never changes a result.
--
--   FlightFlair.trail(Config, seed, index)        -- the seed's own trail (one per seed, Config.SeedTrails)
--   FlightFlair.tintTrail(Config, h, streak, t)   -- Perfect streak colours / rainbow trails, every frame
--   FlightFlair.aura(Config, parent)              -- the charge glow round your throwing hand
--   FlightFlair.crack(Config, ground, parent)     -- the cracked ground under a Perfect throw
--   FlightFlair.buildGates(Config, parent)        -- the zone gates (arches over every zone line)
--   FlightFlair.punchGate(Config, gate, at)       -- the seed punches through a gate
--   FlightFlair.spinFlag(Config, flag)            -- the best flag snaps and spins (NEW BEST)
--   FlightFlair.raiseFlag(Config, flag)           -- the new best flag pops up out of the ground

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Juice = require(script.Parent:WaitForChild("Juice"))

local FlightFlair = {}

local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function piece(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function sequence(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(keys)
end

-- A rainbow that never passes through purple (Selim's rule): it swings
-- red -> yellow -> green -> blue and back, instead of wrapping round magenta.
function FlightFlair.rainbowHue(t: number, speed: number): number
	local f = (t * speed) % 1
	return 0.62 * (1 - math.abs(2 * f - 1))
end

local function rainbow(t: number, speed: number, sat: number?): Color3
	return Color3.fromHSV(FlightFlair.rainbowHue(t, speed), sat or 0.5, 1)
end

-- The colour a Perfect streak gives (nil = no streak colour).
function FlightFlair.streakColor(cfg: any, streak: number, t: number): Color3?
	local A = cfg.ThrowFlair.Aura
	if streak >= A.RainbowFrom then
		return rainbow(t, A.RainbowSpeed, 0.55)
	end
	return A.StreakColors[streak]
end

----------------------------------------------------------------------
-- Trails
----------------------------------------------------------------------
export type TrailHandle = { trail: Trail, emitter: ParticleEmitter?, def: any }

function FlightFlair.trail(cfg: any, seed: Model, index: number): TrailHandle?
	local defs = cfg.SeedTrails
	local def = defs and (defs[index] or defs[#defs])
	local core = seed:FindFirstChild("Core")
	if not def or not (core and core:IsA("BasePart")) then
		return nil
	end
	local d = (seed:GetAttribute("Diameter") :: number?) or 1
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailTop"
	a0.Position = V3(0, d * def.Width * 0.5, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailBottom"
	a1.Position = V3(0, -d * def.Width * 0.5, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Name = "SeedTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = def.Life
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Color = sequence(def.Colors)
	local X = cfg.SeedTrailExtras
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, X.StartTransparency or 0.15), NumberSequenceKeypoint.new(1, 1) })
	trail.MaxLength = X.MaxLength or 0
	trail.LightEmission = 0.3
	trail.FaceCamera = true
	trail.Parent = core
	local emitter: ParticleEmitter? = nil
	if (def.Sparkle or 0) > 0 then
		local e = Instance.new("ParticleEmitter")
		e.Name = "TrailSparkles"
		e.Texture = SPARKLE
		e.Color = ColorSequence.new(def.Colors[#def.Colors]:Lerp(WHITE, 0.4))
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, X.SparkleSize * d), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(def.Life, def.Life * 1.6)
		e.Speed = NumberRange.new(0, X.SparkleSpread)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Rate = def.Sparkle
		e.Parent = core
		emitter = e
	end
	return { trail = trail, emitter = emitter, def = def }
end

-- Every frame for your own seed: Perfect streak colours, and rainbow trails cycle.
function FlightFlair.tintTrail(cfg: any, h: TrailHandle, streak: number, t: number)
	local streakColor = if cfg.ThrowFlair.StreakTrail then FlightFlair.streakColor(cfg, streak, t) else nil
	local X = cfg.SeedTrailExtras
	if streakColor then
		h.trail.Color = ColorSequence.new(WHITE:Lerp(streakColor, 0.4), streakColor)
	elseif h.def.Rainbow then
		h.trail.Color = sequence({ h.def.Colors[1], rainbow(t, X.RainbowSpeed), rainbow(t + 0.35 / X.RainbowSpeed, X.RainbowSpeed) })
	end
end

function FlightFlair.stopTrail(h: TrailHandle?)
	if h then
		h.trail.Enabled = false
		if h.emitter then
			h.emitter.Enabled = false
		end
	end
end

----------------------------------------------------------------------
-- The charge glow round your throwing hand
----------------------------------------------------------------------
export type Aura = { update: (at: Vector3, tier: number, streak: number) -> (), destroy: () -> () }

function FlightFlair.aura(cfg: any, parent: Instance): Aura
	local A = cfg.ThrowFlair.Aura
	local m = Instance.new("Model")
	m.Name = "HandAura"
	m.Parent = parent
	local glow = piece(m, "Glow", V3(1, 1, 1), CFrame.new(), A.Color, Enum.Material.Neon)
	glow.Shape = Enum.PartType.Ball
	glow.Transparency = A.GlowTransparency
	local bits: { Part } = {}
	for i = 1, A.MaxBits do
		local b = piece(m, "Bit", V3(A.BitSize, A.BitSize, A.BitSize), CFrame.new(), A.Color, Enum.Material.Neon)
		b.Transparency = 1
		bits[i] = b
	end
	local born = os.clock()
	local handle = {}
	function handle.update(at: Vector3, tier: number, streak: number)
		local t = os.clock() - born
		local color = FlightFlair.streakColor(cfg, streak, os.clock()) or A.Color
		local size = (A.Size + A.PerTier * (tier - 1)) * (1 + math.sin(t * A.PulseRate) * A.Pulse)
		glow.Size = V3(size, size, size)
		glow.CFrame = CFrame.new(at)
		glow.Color = color
		local count = math.min(A.MaxBits, math.floor(A.Bits + A.BitsPerTier * (tier - 1)))
		local orbit = A.Orbit + A.OrbitPerTier * (tier - 1)
		for i, b in bits do
			if i > count then
				b.Transparency = 1
				continue
			end
			local a = t * A.Spin + i / count * math.pi * 2
			local tilt = math.sin(a * 0.5 + i) * 0.6
			b.Transparency = 0.1
			b.Color = if i % 2 == 0 then WHITE else color
			b.CFrame = CFrame.new(at + V3(math.cos(a) * orbit, tilt * orbit, math.sin(a) * orbit)) * CFrame.Angles(a, a * 0.7, 0)
		end
	end
	function handle.destroy()
		m:Destroy()
	end
	return handle
end

----------------------------------------------------------------------
-- The cracked ground under a Perfect throw
----------------------------------------------------------------------
function FlightFlair.crack(cfg: any, ground: Vector3, parent: Instance)
	local TF = cfg.ThrowFlair
	local m = Instance.new("Model")
	m.Name = "PerfectCrack"
	m.Parent = parent
	local rng = Random.new()
	local parts: { Part } = {}
	for i = 1, TF.CrackRays do
		local angle = (i / TF.CrackRays) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local length = rng:NextNumber(TF.CrackLength[1], TF.CrackLength[2])
		local at = ground
		local step = length / TF.CrackSegments
		for k = 1, TF.CrackSegments do
			local a = angle + rng:NextNumber(-0.45, 0.45)
			local nextAt = at + V3(math.cos(a) * step, 0, math.sin(a) * step)
			local w = TF.CrackWidth * (1 - (k - 1) / TF.CrackSegments * 0.6)
			local mid = (at + nextAt) / 2
			local cf = CFrame.lookAt(mid, nextAt)
			table.insert(parts, piece(m, "Crack", V3(w, 0.12, step + w), cf + V3(0, 0.06, 0), TF.CrackColor))
			local glow = piece(m, "CrackGlow", V3(w * 0.45, 0.14, step), cf + V3(0, 0.1, 0), TF.CrackGlow, Enum.Material.Neon)
			table.insert(parts, glow)
			at = nextAt
		end
	end
	Juice.ring(ground + V3(0, 0.2, 0), TF.CrackGlow, 2, TF.Shockwave, 0.6, 16)
	Juice.ring(ground + V3(0, 0.25, 0), WHITE, 1, TF.Shockwave * 0.6, 0.45, 10)
	task.delay(TF.CrackSeconds * 0.6, function()
		local info = TweenInfo.new(TF.CrackSeconds * 0.4)
		for _, p in parts do
			if p.Parent then
				TweenService:Create(p, info, { Transparency = 1 }):Play()
			end
		end
		task.wait(TF.CrackSeconds * 0.4 + 0.05)
		m:Destroy()
	end)
end

----------------------------------------------------------------------
-- Zone gates
----------------------------------------------------------------------
export type Gate = { band: number, z: number, header: Model, rest: CFrame, color: Color3 }

local function gateSign(board: BasePart, face: Enum.NormalId, title: string, sub: string, cfg: any, maxDistance: number)
	local g = Instance.new("SurfaceGui")
	g.Name = "GateSign"
	g.Face = face
	g.LightInfluence = 0
	g.MaxDistance = maxDistance
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 12
	g.Parent = board
	local font = Font.fromEnum(Enum.Font[cfg.UI.TextFont])
	local function label(name: string, text: string, y: number, h: number)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.fromScale(0.5, y)
		l.Size = UDim2.fromScale(0.94, h)
		l.FontFace = font
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = cfg.ZoneGates.TextColor
		local s = Instance.new("UIStroke")
		s.Thickness = 6
		s.Color = cfg.Colors.TextOutline
		s.Parent = l
		l.Parent = g
	end
	label("Title", title, 0.08, 0.6)
	label("Sub", sub, 0.68, 0.26)
end

function FlightFlair.buildGates(cfg: any, parent: Instance): { Gate }
	local ZG = cfg.ZoneGates
	local M = cfg.Map
	local gates: { Gate } = {}
	if not ZG or not ZG.On then
		return gates
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZoneGates"
	for i = 2, #cfg.Bands do
		local b = cfg.Bands[i]
		local color: Color3 = b.Label or WHITE
		local px = (b.ChannelHalf or M.ChannelHalf) + ZG.PillarSize * 0.5 + 2
		local z = b.Start + ZG.Depth * 0.5
		local top = ZG.HeaderBottom
		local m = Instance.new("Model")
		m.Name = "Gate" .. i
		m:SetAttribute("Band", i)
		for _, side in { -1, 1 } do
			local x = side * px
			piece(m, "Pillar", V3(ZG.PillarSize, top + 4, ZG.PillarSize), CFrame.new(x, top / 2 - 2, z), cfg.Colors.TextWhite or WHITE)
			piece(m, "Foot", V3(ZG.CapSize, 6, ZG.CapSize), CFrame.new(x, b.LedgeHeight or M.LedgeHeight, z), color)
			local y = ZG.PillarStripe
			while y < top - ZG.PillarStripe * 0.5 do
				piece(m, "Stripe", V3(ZG.PillarSize + 0.8, 2.4, ZG.PillarSize + 0.8), CFrame.new(x, y, z), color)
				y += ZG.PillarStripe
			end
		end
		local header = Instance.new("Model")
		header.Name = "Header"
		local w = px * 2 + ZG.CapSize
		local beam = piece(header, "Beam", V3(w, ZG.HeaderHeight, ZG.Depth), CFrame.new(0, top + ZG.HeaderHeight / 2, z), color)
		piece(header, "Lip", V3(w + 1, 2, ZG.Depth + 1), CFrame.new(0, top + 1, z), color:Lerp(Color3.new(0, 0, 0), 0.25))
		for _, side in { -1, 1 } do
			piece(header, "Cap", V3(ZG.CapSize, ZG.CapSize, ZG.CapSize), CFrame.new(side * px, top + ZG.HeaderHeight + ZG.CapSize / 2, z), WHITE)
		end
		local board = piece(header, "Board", V3(w * ZG.SignWidth, ZG.HeaderHeight * 0.82, ZG.Depth + 0.4), beam.CFrame, color:Lerp(Color3.new(0, 0, 0), 0.12))
		local name = string.upper(b.Name)
		gateSign(board, Enum.NormalId.Back, name, "ZONE " .. i, cfg, ZG.MaxDistance)
		gateSign(board, Enum.NormalId.Front, name, "ZONE " .. i, cfg, ZG.MaxDistance)
		header.PrimaryPart = beam
		header.Parent = m
		m.Parent = folder
		table.insert(gates, { band = i, z = b.Start, header = header, rest = header:GetPivot(), color = color })
	end
	folder.Parent = parent
	return gates
end

-- The seed punches through: a burst round the seed, cubes in the zone's colour,
-- and the top beam jumps and settles.
function FlightFlair.punchGate(cfg: any, gate: Gate, at: Vector3)
	local ZG = cfg.ZoneGates
	Juice.shock(at, WHITE, 2, ZG.Burst)
	Juice.shock(at, gate.color, 1, ZG.Burst * 0.75, 0.5)
	Juice.cubes(at, { gate.color, WHITE }, ZG.BurstCubes, 26, 0.6, 0.4)
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - start) / ZG.BounceSeconds, 0, 1)
		-- jump up, then a damped bounce back to rest
		local lift = ZG.Bounce * math.exp(-5 * u) * math.sin(u * math.pi * 3)
		if gate.header.Parent then
			gate.header:PivotTo(gate.rest + V3(0, lift * 3, 0))
		end
		if u >= 1 then
			conn:Disconnect()
			if gate.header.Parent then
				gate.header:PivotTo(gate.rest)
			end
		end
	end)
end

----------------------------------------------------------------------
-- The best flag
----------------------------------------------------------------------
-- NEW BEST: the flag spins round and hops, with a burst at its foot.
function FlightFlair.spinFlag(cfg: any, flag: Model)
	local BF = cfg.BestFlagMoment
	local rest = flag:GetPivot()
	local foot = rest.Position
	local base = flag:FindFirstChild("Base")
	if base and base:IsA("BasePart") then
		foot = base.Position
	end
	Juice.ring(foot + V3(0, 0.3, 0), cfg.Flight.BestFlagColor, 2, BF.Ring, 0.6, 14)
	Juice.cubes(foot + V3(0, 3, 0), { cfg.Flight.BestFlagColor, WHITE }, BF.Cubes, 22, 0.5, 0.5)
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - start) / BF.SpinSeconds, 0, 1)
		local ease = 1 - (1 - u) ^ 3
		local hop = math.sin(u * math.pi) * BF.Jump
		if flag.Parent then
			-- turn round the pole (the pole stands at the model's foot)
			local pivot = CFrame.new(foot)
			flag:PivotTo(pivot * CFrame.Angles(0, ease * BF.SpinTurns * math.pi * 2, 0) * pivot:ToObjectSpace(rest) + V3(0, hop, 0))
		end
		if u >= 1 then
			conn:Disconnect()
			if flag.Parent then
				flag:PivotTo(rest)
			end
		end
	end)
end

-- The new best flag pops up out of the ground.
function FlightFlair.raiseFlag(cfg: any, flag: Model)
	local BF = cfg.BestFlagMoment
	local rest = flag:GetPivot()
	local height = flag:GetExtentsSize().Y
	flag:PivotTo(rest - V3(0, height, 0))
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - start) / BF.PlantSeconds, 0, 1)
		-- back-out ease: overshoots a little, then settles
		local s = 1.70158
		local k = 1 + (s + 1) * (u - 1) ^ 3 + s * (u - 1) ^ 2
		if flag.Parent then
			flag:PivotTo(rest - V3(0, height * (1 - k), 0))
		end
		if u >= 1 then
			conn:Disconnect()
			if flag.Parent then
				flag:PivotTo(rest)
			end
		end
	end)
	Juice.pop(rest.Position, cfg.Flight.BestFlagColor, 1.5)
end

return FlightFlair
