--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aura = require(Shared.Core.Aura)
local Molds = require(Shared.Core.Molds)
local GameConfig = require(Shared.Config.GameConfig)
local Effects = require(script.Parent.Parent.MoldEffects)
local MoldThemes = require(script.Parent.Parent.MoldThemes)

local MoldEffectsController = {}
local STRAND_COUNT = 5
local STRAND_LINKS = 6
local MOTE_COUNT = 12
local WHITE = Color3.fromHex("FFF6E1")
local FLOOR = GameConfig.world.groundY
-- The shaded disc sits on the floor, under the wind-up strips (groundY + 0.16).
local DISC_TOP = FLOOR + 0.13
-- In the hub it rides over the decks, paths and training pads (top at groundY + 0.33).
local HUB_DISC_TOP = FLOOR + 0.37
local DISC_PIXELS_PER_STUD = 14
-- Terraces of the shaded disc: outer (dark edge), middle, inner (bright).
local STEP_SCALES = { 1, 0.74, 0.46 }

local PARTICLES = "rbxasset://textures/particles/"
local PARTICLE_SCALE = 1.4
local function seq(a: Color3, b: Color3?): ColorSequence
	return if b then ColorSequence.new(a, b) else ColorSequence.new(a)
end
local function fade(points: { number }): NumberSequence
	local keys = {}
	for i, value in points do
		table.insert(keys, NumberSequenceKeypoint.new((i - 1) / (#points - 1), value))
	end
	return NumberSequence.new(keys)
end

type Recipe = {
	name: string,
	texture: string,
	rate: number, -- per 100 square studs of aura
	life: NumberRange,
	speed: NumberRange,
	size: NumberSequence,
	transparency: NumberSequence,
	color: (MoldThemes.Theme) -> ColorSequence,
	emission: number,
	accel: Vector3?,
	drag: number?,
	spin: NumberRange?,
	rotation: NumberRange?,
	spread: number?,
}

-- What rises out of each mold's aura. Built-in particle textures only, so
-- nothing has to be uploaded. Rates are per 100 square studs, so a bigger aura
-- is just as dense, never sparser.
local RECIPES: { [string]: { Recipe } } = {
	embers = {
		{
			name = "Embers",
			texture = PARTICLES .. "fire_sparks_main.dds",
			rate = 7,
			life = NumberRange.new(0.9, 1.7),
			speed = NumberRange.new(3, 7),
			size = fade({ 0.7, 0.55, 0 }),
			transparency = fade({ 0, 0.1, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 1,
			accel = Vector3.new(0, 2, 0),
			spread = 25,
		},
		{
			name = "Flames",
			texture = PARTICLES .. "fire_main.dds",
			rate = 3,
			life = NumberRange.new(0.4, 0.8),
			speed = NumberRange.new(2, 4),
			size = fade({ 1.6, 2.4, 0 }),
			transparency = fade({ 0.15, 0.05, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 0.9,
			spread = 10,
		},
		{
			name = "Smoke",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 1.2,
			life = NumberRange.new(1.4, 2.2),
			speed = NumberRange.new(1, 2),
			size = fade({ 1, 2.4 }),
			transparency = fade({ 0.75, 0.85, 1 }),
			color = function(t)
				return seq(t.dark)
			end,
			emission = 0,
			rotation = NumberRange.new(0, 360),
			spin = NumberRange.new(-30, 30),
		},
	},
	snow = {
		{
			name = "Snowflakes",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 7,
			life = NumberRange.new(1.6, 2.6),
			speed = NumberRange.new(1, 2.5),
			size = fade({ 0.3, 0.4, 0 }),
			transparency = fade({ 0.1, 0, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 0.6,
			accel = Vector3.new(0, -0.6, 0),
			drag = 1,
			spin = NumberRange.new(-90, 90),
			spread = 40,
		},
		{
			name = "FrostMist",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 1.5,
			life = NumberRange.new(1.2, 2),
			speed = NumberRange.new(0.3, 0.8),
			size = fade({ 1.4, 2.6 }),
			transparency = fade({ 0.7, 0.8, 1 }),
			color = function(t)
				return seq(t.main)
			end,
			emission = 0.2,
		},
	},
	bubbles = {
		{
			name = "Bubbles",
			texture = PARTICLES .. "forcefield_vortex_main.dds",
			rate = 6,
			life = NumberRange.new(1.2, 2.2),
			speed = NumberRange.new(1.5, 3.5),
			size = fade({ 0.25, 0.55, 0.7 }),
			transparency = fade({ 0.2, 0.25, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 0.5,
			drag = 0.5,
			spread = 20,
		},
		{
			name = "Glints",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 2,
			life = NumberRange.new(0.4, 0.8),
			speed = NumberRange.new(0.5, 1.5),
			size = fade({ 0.25, 0 }),
			transparency = fade({ 0, 1 }),
			color = function(t)
				return seq(t.light)
			end,
			emission = 1,
		},
	},
	sparks = {
		{
			name = "Sparks",
			texture = PARTICLES .. "fire_sparks_main.dds",
			rate = 7,
			life = NumberRange.new(0.6, 1.2),
			speed = NumberRange.new(3, 6),
			size = fade({ 0.3, 0.2, 0 }),
			transparency = fade({ 0, 0.1, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 1,
			accel = Vector3.new(0, -3, 0),
			spread = 35,
		},
		{
			name = "Twinkle",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 3,
			life = NumberRange.new(0.5, 0.9),
			speed = NumberRange.new(0.5, 1.5),
			size = fade({ 0.35, 0 }),
			transparency = fade({ 0, 1 }),
			color = function(t)
				return seq(t.main)
			end,
			emission = 1,
		},
	},
	spores = {
		{
			name = "Spores",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 6,
			life = NumberRange.new(1.4, 2.4),
			speed = NumberRange.new(1, 2.5),
			size = fade({ 0.2, 0.35, 0 }),
			transparency = fade({ 0.1, 0, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 0.8,
			drag = 0.6,
			spread = 30,
		},
		{
			name = "Puffs",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 1.5,
			life = NumberRange.new(1, 1.6),
			speed = NumberRange.new(0.5, 1),
			size = fade({ 0.8, 1.6 }),
			transparency = fade({ 0.6, 0.75, 1 }),
			color = function(t)
				return seq(t.main)
			end,
			emission = 0.3,
		},
	},
	smoke = {
		{
			name = "DarkSmoke",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 3,
			life = NumberRange.new(1.2, 2),
			speed = NumberRange.new(1, 2),
			size = fade({ 1, 2.2 }),
			transparency = fade({ 0.45, 0.6, 1 }),
			color = function(t)
				return seq(t.dark)
			end,
			emission = 0,
			rotation = NumberRange.new(0, 360),
			spin = NumberRange.new(-40, 40),
		},
		{
			name = "ToxicMotes",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 4,
			life = NumberRange.new(0.8, 1.6),
			speed = NumberRange.new(1.5, 3),
			size = fade({ 0.3, 0 }),
			transparency = fade({ 0, 1 }),
			color = function(t)
				return seq(t.light)
			end,
			emission = 1,
			spread = 25,
		},
	},
	toxic = {
		{
			name = "ToxicGas",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 3,
			life = NumberRange.new(1.4, 2.2),
			speed = NumberRange.new(0.5, 1.2),
			size = fade({ 1.2, 2.6 }),
			transparency = fade({ 0.55, 0.7, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 0.4,
			rotation = NumberRange.new(0, 360),
			spin = NumberRange.new(-25, 25),
		},
		{
			name = "Drips",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 3,
			life = NumberRange.new(0.7, 1.2),
			speed = NumberRange.new(2, 4),
			size = fade({ 0.25, 0 }),
			transparency = fade({ 0, 1 }),
			color = function(t)
				return seq(t.light)
			end,
			emission = 1,
			accel = Vector3.new(0, -4, 0),
			spread = 30,
		},
	},
	fuzz = {
		{
			name = "Wisps",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 3,
			life = NumberRange.new(1, 1.8),
			speed = NumberRange.new(1, 2),
			size = fade({ 0.6, 1.4 }),
			transparency = fade({ 0.5, 0.65, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 0.3,
			rotation = NumberRange.new(0, 360),
			spin = NumberRange.new(-60, 60),
		},
		{
			name = "Lint",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 4,
			life = NumberRange.new(1, 1.8),
			speed = NumberRange.new(0.8, 1.8),
			size = fade({ 0.2, 0 }),
			transparency = fade({ 0, 1 }),
			color = function(t)
				return seq(t.light)
			end,
			emission = 0.8,
			drag = 0.8,
			spread = 45,
		},
	},
	hearts = {
		{
			name = "PinkSparkles",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 7,
			life = NumberRange.new(0.9, 1.6),
			speed = NumberRange.new(1.5, 3),
			size = fade({ 0.35, 0.45, 0 }),
			transparency = fade({ 0, 0, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 1,
			spin = NumberRange.new(-60, 60),
			spread = 25,
		},
		{
			name = "Blush",
			texture = PARTICLES .. "forcefield_glow_main.dds",
			rate = 1.5,
			life = NumberRange.new(0.8, 1.2),
			speed = NumberRange.new(0.5, 1),
			size = fade({ 0.6, 1.2 }),
			transparency = fade({ 0.5, 1 }),
			color = function(t)
				return seq(t.main)
			end,
			emission = 0.7,
		},
	},
	crystals = {
		{
			name = "Shards",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 6,
			life = NumberRange.new(0.8, 1.4),
			speed = NumberRange.new(2, 4),
			size = fade({ 0.45, 0.3, 0 }),
			transparency = fade({ 0, 0.1, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 1,
			rotation = NumberRange.new(0, 360),
			spin = NumberRange.new(-180, 180),
			spread = 20,
		},
		{
			name = "Glow",
			texture = PARTICLES .. "forcefield_glow_main.dds",
			rate = 1.5,
			life = NumberRange.new(0.8, 1.3),
			speed = NumberRange.new(0.3, 0.8),
			size = fade({ 0.8, 1.6 }),
			transparency = fade({ 0.5, 1 }),
			color = function(t)
				return seq(t.main)
			end,
			emission = 0.8,
		},
	},
	stardust = {
		{
			name = "Stardust",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 6,
			life = NumberRange.new(1.4, 2.4),
			speed = NumberRange.new(0.6, 1.6),
			size = fade({ 0.3, 0.4, 0 }),
			transparency = fade({ 0, 0, 1 }),
			color = function(t)
				return seq(t.light, t.main)
			end,
			emission = 1,
			drag = 0.4,
			spin = NumberRange.new(-45, 45),
			spread = 50,
		},
		{
			name = "MoonDust",
			texture = PARTICLES .. "smoke_main.dds",
			rate = 1.5,
			life = NumberRange.new(1.2, 2),
			speed = NumberRange.new(0.3, 0.8),
			size = fade({ 1, 2 }),
			transparency = fade({ 0.65, 0.8, 1 }),
			color = function(t)
				return seq(t.main)
			end,
			emission = 0.3,
		},
	},
	cosmic = {
		{
			name = "Stars",
			texture = PARTICLES .. "sparkles_main.dds",
			rate = 9,
			life = NumberRange.new(1, 2),
			speed = NumberRange.new(1.5, 3.5),
			size = fade({ 0.4, 0.5, 0 }),
			transparency = fade({ 0, 0, 1 }),
			color = function()
				return ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHex("FF5FD2")),
					ColorSequenceKeypoint.new(0.25, Color3.fromHex("FFD86B")),
					ColorSequenceKeypoint.new(0.5, Color3.fromHex("7CFF6B")),
					ColorSequenceKeypoint.new(0.75, Color3.fromHex("3FE0FF")),
					ColorSequenceKeypoint.new(1, Color3.fromHex("8A5BFF")),
				})
			end,
			emission = 1,
			spin = NumberRange.new(-90, 90),
			spread = 30,
		},
		{
			name = "Nebula",
			texture = PARTICLES .. "forcefield_glow_main.dds",
			rate = 2,
			life = NumberRange.new(1, 1.6),
			speed = NumberRange.new(0.4, 1),
			size = fade({ 1, 2.2 }),
			transparency = fade({ 0.45, 1 }),
			color = function(t)
				return seq(t.main, t.dark)
			end,
			emission = 0.8,
		},
	},
}

local function circle(name: string, parent: Instance, scale: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(scale, scale)
	f.BorderSizePixel = 0
	f.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	f.Parent = parent
	return f
end

local function stroke(parent: GuiObject, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Thickness = thickness
	s.Parent = parent
	return s
end

local function gradient(parent: GuiObject): UIGradient
	local g = Instance.new("UIGradient")
	g.Parent = parent
	return g
end

type Disc = {
	part: Part,
	gui: SurfaceGui,
	steps: { { frame: Frame, gradient: UIGradient } },
	rim: UIStroke,
	ink: UIStroke,
	bands: { { frame: Frame, stroke: UIStroke } },
	core: Frame,
	pulse: Frame,
	pulseStroke: UIStroke,
	emitters: { { emitter: ParticleEmitter, rate: number } },
}

-- The infection aura: a shaded disc in the worn mold's colours (MoldThemes),
-- lit from one side and slowly turning, with a bright rim, two inner bands, a
-- glowing core and a ring that keeps pulsing outward. Drawn as a SurfaceGui on
-- an invisible floor plate, so the circles are perfectly round at any radius.
local function makeDisc(parent: Instance): Disc
	local part = Effects.part("AuraDisc", WHITE, parent)
	part.Transparency = 1
	part.Material = Enum.Material.SmoothPlastic
	part.Size = Vector3.new(10, 0.05, 10)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Shade"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = DISC_PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 1.15
	gui.ZOffset = 0
	gui.Adornee = part
	gui.Parent = part

	-- Strokes draw outside a frame, so the circles leave a margin inside the plate.
	-- Three filled terraces, darkest outside, give the disc a rounded, shaded look;
	-- each also has a slow linear sheen so the light seems to move across it.
	local steps = {}
	local bands = {}
	local ink: UIStroke? = nil
	for i, scale in STEP_SCALES do
		local step = circle("Step" .. i, gui, 0.94 * scale, i)
		step.BackgroundColor3 = Color3.new(1, 1, 1)
		table.insert(steps, { frame = step, gradient = gradient(step) })
		if i == 1 then
			ink = stroke(step, 6)
		else
			local band = circle("Band" .. i, gui, 0.94 * scale, 4)
			band.BackgroundTransparency = 1
			table.insert(bands, { frame = band, stroke = stroke(band, 3) })
		end
	end
	local rimFrame = circle("Rim", gui, 0.94, 4)
	rimFrame.BackgroundTransparency = 1
	local rim = stroke(rimFrame, 4)
	local core = circle("Core", gui, 0.26, 5)
	local coreGradient = gradient(core)
	coreGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	local pulse = circle("Pulse", gui, 0.3, 6)
	pulse.BackgroundTransparency = 1
	local pulseStroke = stroke(pulse, 3)
	return {
		part = part,
		gui = gui,
		steps = steps,
		rim = rim,
		ink = ink :: UIStroke,
		bands = bands,
		core = core,
		pulse = pulse,
		pulseStroke = pulseStroke,
		emitters = {},
	}
end

local function applyTheme(disc: Disc, t: MoldThemes.Theme)
	-- Shaded like a lit cushion: the outer terrace is darkest, the inner one
	-- brightest, and each has a sheen from its lit side to its shaded side.
	local tones = {
		t.main:Lerp(t.dark, 0.62),
		t.main:Lerp(t.dark, 0.2),
		t.main:Lerp(t.light, 0.28),
	}
	for i, step in disc.steps do
		local tone = tones[i]
		step.gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tone:Lerp(t.light, 0.3)),
			ColorSequenceKeypoint.new(0.5, tone),
			ColorSequenceKeypoint.new(1, tone:Lerp(t.dark, 0.45)),
		})
	end
	disc.ink.Color = t.dark:Lerp(Color3.new(0, 0, 0), 0.35)
	disc.rim.Color = t.light
	for _, band in disc.bands do
		band.stroke.Color = t.light:Lerp(t.main, 0.35)
	end
	disc.core.BackgroundColor3 = t.light
	disc.pulseStroke.Color = t.light

	for _, item in disc.emitters do
		item.emitter:Destroy()
	end
	table.clear(disc.emitters)
	for _, recipe in RECIPES[t.particles] or RECIPES.spores do
		local e = Instance.new("ParticleEmitter")
		e.Name = recipe.name
		e.Texture = recipe.texture
		e.Lifetime = recipe.life
		e.Speed = recipe.speed
		-- Read from the default camera distance: everything a little larger.
		local scaled = {}
		for _, key in recipe.size.Keypoints do
			table.insert(scaled, NumberSequenceKeypoint.new(key.Time, key.Value * PARTICLE_SCALE))
		end
		e.Size = NumberSequence.new(scaled)
		e.Transparency = recipe.transparency
		e.Color = recipe.color(t)
		e.LightEmission = recipe.emission
		e.LightInfluence = 1 - recipe.emission
		e.Acceleration = recipe.accel or Vector3.zero
		e.Drag = recipe.drag or 0
		e.RotSpeed = recipe.spin or NumberRange.new(0)
		e.Rotation = recipe.rotation or NumberRange.new(0)
		e.SpreadAngle = Vector2.new(recipe.spread or 15, recipe.spread or 15)
		e.EmissionDirection = Enum.NormalId.Top
		-- A flat disc across the whole aura, emitting straight up.
		e.Shape = Enum.ParticleEmitterShape.Disc
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		e.Orientation = Enum.ParticleOrientation.FacingCamera
		e.Rate = 0
		e.Parent = disc.part
		table.insert(disc.emitters, { emitter = e, rate = recipe.rate })
	end
end

function MoldEffectsController.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "MoldEffects"
	folder.Parent = workspace

	-- Pool the pieces once. The disc shows range, the growth stays inside it.
	local aura = Instance.new("Folder")
	aura.Name = "InfectionAura"
	aura.Parent = folder
	local function pieces(name: string, count: number): { Part }
		local list = table.create(count)
		for i = 1, count do
			local part = Effects.part(name, Effects.color(1), aura)
			part.Transparency = 1
			list[i] = part
		end
		return list
	end
	local disc = makeDisc(aura)
	local strands = pieces("Mycelium", STRAND_COUNT * STRAND_LINKS)
	local motes = pieces("FloatingSpore", MOTE_COUNT)
	local lightAnchor = Effects.part("LightAnchor", WHITE, aura)
	lightAnchor.Size = Vector3.one * 0.05
	lightAnchor.Transparency = 1
	local crestLight = Instance.new("PointLight")
	crestLight.Name = "SporeLight"
	crestLight.Shadows = false
	crestLight.Parent = lightAnchor

	local tier = 0
	local themed: MoldThemes.Theme? = nil
	local discRadius = 0
	local contact = 0
	local lastCharacter: Model? = nil
	local motionByPlayer: { [Player]: { stride: number, speed: number } } = {}
	Players.PlayerRemoving:Connect(function(leaving)
		motionByPlayer[leaving] = nil
	end)

	local function poseMold(
		visiblePlayer: Player,
		root: BasePart,
		joint: Motor6D,
		dt: number,
		now: number
	)
		local motion = motionByPlayer[visiblePlayer]
		if not motion then
			motion = { stride = 0, speed = 0 }
			motionByPlayer[visiblePlayer] = motion
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		motion.speed += (math.clamp(speed / GameConfig.player.walkSpeed, 0, 1) - motion.speed) * (1 - math.exp(
			-11 * dt
		))
		motion.stride += dt * (2.6 + motion.speed * 9.8)
		local elapsed = math.max(0, now - (visiblePlayer:GetAttribute("TrainingPulse") or 0))
		local compression = if elapsed < 0.17
			then math.sin(elapsed / 0.17 * math.pi / 2)
			elseif elapsed < 0.32 then 1 - (elapsed - 0.17) / 0.15
			else 0
		local launch = if elapsed >= 0.17 and elapsed < 0.57
			then math.sin((elapsed - 0.17) / 0.4 * math.pi) * math.exp(-(elapsed - 0.17) * 3)
			else 0
		local cycle = math.sin(motion.stride)
		local hop = math.abs(cycle) * motion.speed * 0.33
		joint.Transform = CFrame.new(0, hop - compression * 0.29 + launch * 0.81, 0)
			* CFrame.Angles(
				-0.11 * motion.speed + compression * 0.2 - launch * 0.24,
				0,
				cycle * motion.speed * 0.13
			)
	end

	-- Each worn mold's body joint, found once instead of a deep search every frame.
	-- Weak keys: a swapped or removed mold body drops out on its own.
	local joints: { [Instance]: Motor6D } = setmetatable({}, { __mode = "k" }) :: any
	local function jointOf(body: Instance): Motor6D?
		local joint = joints[body]
		if joint and joint.Parent then
			return joint
		end
		local found = body:FindFirstChild("MoldBodyJoint", true)
		if found and found:IsA("Motor6D") then
			joints[body] = found
			return found
		end
		return nil
	end

	RunService.PreSimulation:Connect(function(dt)
		local localRoot = player.Character and player.Character.PrimaryPart
		if not localRoot then
			return
		end
		local now = workspace:GetServerTimeNow()
		for _, visiblePlayer in Players:GetPlayers() do
			local character = visiblePlayer.Character
			local root = character and character.PrimaryPart
			if
				not character
				or not root
				or (root.Position - localRoot.Position).Magnitude > 110
			then
				continue
			end
			local body = character:FindFirstChild("MoldBody")
			local joint = body and jointOf(body)
			if joint then
				poseMold(visiblePlayer, root, joint, dt, now)
			end
		end
	end)

	player:GetAttributeChangedSignal("TrainingPulse"):Connect(function()
		local character = player.Character
		if not character or not character.PrimaryPart then
			return
		end
		local tint = Effects.tint(character)
		local firstRoot = character.PrimaryPart
		local gather = Vector3.new(firstRoot.Position.X, FLOOR + 0.16, firstRoot.Position.Z)
		Effects.wave(gather, tint, 3.1, folder, true)
		task.delay(0.17, function()
			local root = character.PrimaryPart
			if player.Character ~= character or not root then
				return
			end
			local center = Vector3.new(root.Position.X, FLOOR + 0.22, root.Position.Z)
			for _, side in { -1, 1 } do
				local outward = root.CFrame.RightVector * side
				Effects.burst(
					center + outward * 0.8 + Vector3.yAxis * 0.55,
					tint,
					8,
					5,
					folder,
					outward
				)
			end
			Effects.wave(center, tint, 5.6, folder)
		end)
	end)

	local function strandPoint(
		center: Vector3,
		radius: number,
		angle: number,
		reach: number,
		tip: number,
		energy: number
	): Vector3
		local curl = angle + tip * 1.08
		local distance = radius * (0.22 + tip * reach)
		local lift = math.sin(tip * math.pi) ^ 2
		return center
			+ Vector3.new(
				math.cos(curl) * distance,
				lift * energy + tip * 0.05,
				math.sin(curl) * distance
			)
	end

	RunService.RenderStepped:Connect(function(dt)
		local character = player.Character
		local root = character and character.PrimaryPart
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not root or not humanoid or humanoid.Health <= 0 then
			-- Unparent the pool while dead so there is no lingering aura or light.
			aura.Parent = nil
			contact = 0
			return
		end
		if aura.Parent == nil then
			aura.Parent = folder
		end
		local nextTier = character:GetAttribute("MoldTier") or 1
		local t = Effects.theme(character)
		local tint = t.main
		local luminous = t.light
		local radius = Aura.radius(nextTier)
		local now = os.clock()
		local center = Vector3.new(root.Position.X, FLOOR + 0.21, root.Position.Z)
		if nextTier ~= tier or lastCharacter ~= character then
			if lastCharacter == character then
				Effects.wave(center, tint, radius, folder)
				Effects.burst(center + Vector3.yAxis, luminous, 16, 4 + radius * 0.35, folder)
			end
			tier, lastCharacter = nextTier, character
		end
		if themed ~= t then
			themed = t
			applyTheme(disc, t)
		end
		if discRadius ~= radius then
			discRadius = radius
			-- The circles fill 94% of the plate, so the plate is a little wider than the aura.
			local span = radius * 2 / 0.94
			disc.part.Size = Vector3.new(span, 0.05, span)
			local area = math.pi * radius * radius / 100
			for _, item in disc.emitters do
				item.emitter.Rate = math.min(item.rate * area, item.rate * 9)
			end
		end

		local inCombat = player:GetAttribute("ActiveZone") ~= nil
			and not player:GetAttribute("ZoneExitOpen")
		local target = if inCombat and Effects.auraContact then 1 else 0
		contact += (target - contact) * (1 - math.exp(-8 * dt))
		local rank = (tier - 1) / math.max(1, Molds.count - 1)
		local spin = now * (0.52 + rank * 0.37)

		-- Shaded disc: the light side turns slowly, the rim brightens on contact.
		local top = if player:GetAttribute("ActiveZone") ~= nil then DISC_TOP else HUB_DISC_TOP
		disc.part.CFrame = CFrame.new(center.X, top - 0.025, center.Z)
		for i, step in disc.steps do
			step.gradient.Rotation = (math.deg(spin) * 0.5 * (if i == 2 then -1 else 1) + i * 40)
				% 360
			step.frame.BackgroundTransparency = math.max(0, 0.06 - contact * 0.06)
		end
		local pixels = DISC_PIXELS_PER_STUD
		disc.rim.Thickness = pixels * (0.32 + 0.18 * contact)
		disc.rim.Transparency = 0.05 - contact * 0.05
		disc.ink.Thickness = pixels * 0.22
		for i, band in disc.bands do
			local wave = 0.5 + 0.5 * math.sin(now * 2.4 - i * 1.3)
			band.stroke.Thickness = pixels * (0.12 + 0.05 * wave)
			band.stroke.Transparency = 0.45 - wave * 0.25 - contact * 0.15
		end
		local corePulse = 0.5 + 0.5 * math.sin(now * 3.1)
		disc.core.Size = UDim2.fromScale(0.22 + corePulse * 0.06, 0.22 + corePulse * 0.06)
		disc.core.BackgroundTransparency = 0.25 - contact * 0.2
		local pulseLife = (now * (0.55 + contact * 0.6)) % 1
		local pulseScale = 0.2 + pulseLife * 0.74
		disc.pulse.Size = UDim2.fromScale(pulseScale, pulseScale)
		disc.pulseStroke.Thickness = pixels * (0.22 - pulseLife * 0.12)
		disc.pulseStroke.Transparency = 0.15 + pulseLife * 0.85
		if t.rainbow then
			local hue = (now * 0.12) % 1
			disc.rim.Color = Color3.fromHSV(hue, 0.55, 1)
			disc.pulseStroke.Color = Color3.fromHSV((hue + 0.5) % 1, 0.55, 1)
		end

		-- Raised curls fan out like fungal growth and surge on enemy contact.
		local visibleStrands = 2 + math.floor(rank * 3)
		for i = 1, STRAND_COUNT do
			local angle = i * math.pi * 2 / visibleStrands + spin
			local phase = 0.5 + 0.5 * math.sin(now * 2.3 - i * 1.8)
			local reach = 0.35 + rank * 0.17 + phase * 0.12 + contact * 0.10
			local lift = 0.10 + rank * 0.94 + phase * 0.26 + contact * 0.6
			local previous = strandPoint(center, radius, angle, reach, 0, lift)
			for j = 1, STRAND_LINKS do
				local link = strands[(i - 1) * STRAND_LINKS + j]
				if i > visibleStrands then
					link.Transparency = 1
					continue
				end
				local progress = j / STRAND_LINKS
				local point = strandPoint(center, radius, angle, reach, progress, lift)
				local width = (0.32 - progress * 0.19) * (1 + rank + contact * 0.3)
				link.Size = Vector3.new(width, width * 0.56, (point - previous).Magnitude + 0.06)
				link.CFrame = CFrame.lookAt((previous + point) / 2, point)
				link.Color = if t.rainbow
					then Color3.fromHSV((i / STRAND_COUNT + spin * 0.04) % 1, 0.52, 1)
					elseif j % 3 == 0 then luminous
					else tint
				link.Transparency = 0.1 + progress * 0.3 - contact * 0.1
				previous = point
			end
		end

		crestLight.Enabled = inCombat or rank > 0.35
		lightAnchor.Position = center + Vector3.yAxis * 1.1
		crestLight.Color = tint
		crestLight.Brightness = 0.3 + rank * 0.7 + contact * 0.65
		crestLight.Range = 5 + rank * 7
		for i, mote in motes do
			if i > 4 + math.floor(rank * 8) then
				mote.Transparency = 1
				continue
			end
			local life = (now * (0.41 + rank * 0.16) + i * 0.618) % 1
			local angle = i * 2.39996 - spin + life * 1.1
			local orbit = radius * (0.19 + life * (0.54 + contact * 0.12))
			local rise = life * (1.65 + rank * 3.1 + contact * 1.35)
			mote.CFrame = CFrame.new(
				center + Vector3.new(math.cos(angle) * orbit, rise, math.sin(angle) * orbit)
			) * CFrame.Angles(spin + i, angle, now)
			local scale = (0.17 + rank * 0.17) * (1 - life * 0.58)
			mote.Size = Vector3.new(scale, scale * 1.52, scale)
			mote.Color = if i % 3 == 0 then tint else luminous
			mote.Transparency = 1 - math.sin(life * math.pi) * (0.68 + contact * 0.24)
		end
	end)
end

return MoldEffectsController
