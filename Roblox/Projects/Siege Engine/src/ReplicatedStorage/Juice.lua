--!strict
-- Juice: the shared effects kit (S13). Every "wow" moment in the game is
-- built from these few clean pieces, taken from the reference videos:
--   ring      a flat shockwave ring racing out across the ground
--   shock     a ring that faces the screen (throw release, zone gates)
--   pillar    a beam of light shooting up from a spot
--   lightning a jagged bolt striking a spot from the sky
--   cubes     a burst of spinning cubes that fly out, fall and shrink
--   sparkles  a burst of four-point glints
--   rays      a slowly spinning sunburst behind something
--   flash / starFlash / confetti / floatText / punch   screen effects
--   focus     the world dims and tints for suspense, then snaps back bright
-- Client only. Nothing here decides anything. Numbers are in Config.Juice.

local Juice = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

-- Removes an effect once it has played.
local Debris = {}
function Debris:AddItem(item: Instance, seconds: number)
	task.delay(seconds, function()
		item:Destroy()
	end)
end

local Config = require(script.Parent:WaitForChild("Config")) :: any
local J = Config.Juice

local UP = Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local rng = {}
function rng:NextNumber(a: number, b: number): number
	return a + (b - a) * math.random()
end
function rng:NextInteger(a: number, b: number): number
	return math.random(a, b)
end

local folder: Folder? = nil
local function world(): Folder
	local f = folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "Juice"
		f.Parent = Workspace
		folder = f
	end
	return f :: Folder
end

local screen: ScreenGui? = nil
local function overlay(): ScreenGui
	local s = screen
	if not s or not s.Parent then
		s = Instance.new("ScreenGui")
		s.Name = "JuiceScreen"
		s.ResetOnSpawn = false
		s.IgnoreGuiInset = true
		s.DisplayOrder = 60
		s.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		screen = s
	end
	return s :: ScreenGui
end

local function fxPart(name: string, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function tween(obj: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

----------------------------------------------------------------------
-- World effects
----------------------------------------------------------------------

-- A crisp ring drawn on the ground that races outward and thins away.
-- from / to are the ring's width across in studs.
function Juice.ring(at: Vector3, color: Color3, from: number, to: number, seconds: number?, thickness: number?)
	local life = seconds or J.RingSeconds
	local p = fxPart("Ring", color, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.Size = Vector3.new(from, 0.05, from)
	p.CFrame = CFrame.new(at + UP * J.RingLift)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.CanvasSize = Vector2.new(256, 256)
	g.LightInfluence = 0
	g.Brightness = J.RingBrightness
	g.Parent = p
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Position = UDim2.fromOffset(20, 20)
	f.Size = UDim2.new(1, -40, 1, -40)
	f.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or J.RingThickness
	s.Parent = f
	p.Parent = world()
	tween(p, life, { Size = Vector3.new(to, 0.05, to) }, Enum.EasingStyle.Quart)
	tween(s, life, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, life + 0.1)
end

-- A ring that always faces the screen (release pop, zone gates).
function Juice.shock(at: Vector3, color: Color3, from: number, to: number, seconds: number?)
	local life = seconds or J.ShockSeconds
	local p = fxPart("Shock", color, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.new(at)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(from, from)
	g.LightInfluence = 0
	g.Brightness = J.RingBrightness
	g.Parent = p
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(0.86, 0.86)
	f.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = J.ShockThickness
	s.Parent = f
	p.Parent = world()
	tween(g, life, { Size = UDim2.fromScale(to, to) }, Enum.EasingStyle.Quart)
	tween(s, life, { Transparency = 1, Thickness = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, life + 0.1)
end

-- A beam of light from the ground: bright core, soft wide shell, thins away.
function Juice.pillar(at: Vector3, color: Color3, height: number, width: number, seconds: number?)
	local life = seconds or J.PillarSeconds
	for i = 1, 2 do
		local w = if i == 1 then width * 0.45 else width
		local p = fxPart("Pillar", if i == 1 then color:Lerp(WHITE, 0.7) else color)
		p.Shape = Enum.PartType.Cylinder
		p.Transparency = if i == 1 then 0.05 else 0.6
		p.Size = Vector3.new(height, w, w)
		p.CFrame = CFrame.new(at + UP * height / 2) * CFrame.Angles(0, 0, math.pi / 2)
		p.Parent = world()
		tween(p, life, { Size = Vector3.new(height, 0.05, 0.05), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, life + 0.1)
	end
end

-- A jagged bolt from the sky down to a spot. Flickers once, then fades.
function Juice.lightning(at: Vector3, color: Color3, height: number?, width: number?)
	local h = height or J.BoltHeight
	local w = width or J.BoltWidth
	local holder = Instance.new("Folder")
	holder.Name = "Bolt"
	holder.Parent = world()
	local points = { at }
	local steps = J.BoltSteps
	local lean = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * h * 0.12
	for i = 1, steps do
		local u = i / steps
		local jag = if i == steps then Vector3.zero else Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * J.BoltJag * (0.4 + u)
		table.insert(points, at + UP * h * u + lean * u + jag)
	end
	local parts: { Part } = {}
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local len = (b - a).Magnitude
		for layer = 1, 2 do
			local k = if layer == 1 then 1 else 2.6
			local p = fxPart("BoltPiece", if layer == 1 then WHITE else color)
			p.Transparency = if layer == 1 then 0 else 0.45
			p.Size = Vector3.new(w * k, w * k, len + w)
			p.CFrame = CFrame.lookAt((a + b) / 2, b)
			p.Parent = holder
			table.insert(parts, p)
		end
	end
	task.spawn(function()
		task.wait(J.BoltFlicker)
		for _, p in parts do p.Transparency = 1 end
		task.wait(J.BoltFlicker * 0.6)
		for i, p in parts do
			p.Transparency = if i % 2 == 1 then 0 else 0.45
			tween(p, J.BoltFade, { Transparency = 1, Size = Vector3.new(0.02, 0.02, p.Size.Z) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Debris:AddItem(holder, J.BoltFlicker * 1.6 + J.BoltFade + 0.2)
end

-- Cubes: one shared loop moves every live cube (thrown out, falling, spinning, shrinking).
type Cube = { part: Part, vel: Vector3, spin: Vector3, born: number, life: number, size: number, gravity: number }
local cubes: { Cube } = {}
local cubeLoop: RBXScriptConnection? = nil
local function runCubes(dt: number)
	local now = os.clock()
	for i = #cubes, 1, -1 do
		local c = cubes[i]
		local u = (now - c.born) / c.life
		if u >= 1 or not c.part.Parent then
			c.part:Destroy()
			table.remove(cubes, i)
		else
			c.vel = c.vel * (1 - math.min(1, J.CubeDrag * dt)) - UP * c.gravity * dt
			local shrink = if u < 0.12 then u / 0.12 else 1 - ((u - 0.12) / 0.88) ^ 2
			local s = math.max(0.02, c.size * shrink)
			c.part.Size = Vector3.new(s, s, s)
			c.part.CFrame = (c.part.CFrame + c.vel * dt) * CFrame.Angles(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
		end
	end
	if #cubes == 0 and cubeLoop then
		cubeLoop:Disconnect()
		cubeLoop = nil
	end
end

-- count cubes burst from a point. colors = one colour or a list to mix.
-- speed = how hard they fly out (studs/second), size = cube edge (studs).
function Juice.cubes(at: Vector3, colors: Color3 | { Color3 }, count: number, speed: number, size: number, upward: number?, seconds: number?)
	local list: { Color3 } = if typeof(colors) == "Color3" then { colors } else colors :: { Color3 }
	local room = math.max(0, J.CubeMax - #cubes)
	local n = math.min(count, room)
	local lift = upward or 0.55
	for i = 1, n do
		local a = rng:NextNumber(0, math.pi * 2)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local dir = (out * (1 - lift) + UP * (lift * rng:NextNumber(0.5, 1.5))).Unit
		local s = size * rng:NextNumber(0.55, 1.35)
		local p = fxPart("Cube", list[(i - 1) % #list + 1], if i % 3 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic)
		p.Transparency = if i % 3 == 0 then 0.1 else 0
		p.Size = Vector3.new(0.02, 0.02, 0.02)
		p.CFrame = CFrame.new(at + out * size * 0.5) * CFrame.Angles(a, a * 2, a * 3)
		p.Parent = world()
		table.insert(cubes, {
			part = p, vel = dir * speed * rng:NextNumber(0.5, 1.2),
			spin = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
			born = os.clock(), life = (seconds or J.CubeSeconds) * rng:NextNumber(0.75, 1.2), size = s, gravity = J.CubeGravity,
		})
	end
	if not cubeLoop and #cubes > 0 then
		cubeLoop = RunService.RenderStepped:Connect(runCubes)
	end
end

-- A burst of four-point glints.
function Juice.sparkles(at: Vector3, color: Color3, count: number, spread: number, size: number?)
	local p = fxPart("Sparkles", color)
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.new(at)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color:Lerp(WHITE, 0.5), color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Brightness = 3
	local s = size or J.SparkleSize
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, s), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(J.SparkleSeconds * 0.6, J.SparkleSeconds)
	e.Speed = NumberRange.new(spread * 0.6, spread * 2.2)
	e.Drag = 4
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-180, 180)
	e.Rate = 0
	e.Parent = p
	p.Parent = world()
	e:Emit(count)
	Debris:AddItem(p, J.SparkleSeconds + 0.3)
end

-- A spinning sunburst. Call rays.update every frame with where it goes;
-- it always faces the screen. rays.destroy() removes it.
function Juice.rays(color: Color3, count: number?): { update: (at: Vector3, studs: number, strength: number) -> (), destroy: () -> () }
	local p = fxPart("Rays", color, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	local g = Instance.new("BillboardGui")
	g.LightInfluence = 0
	g.Brightness = 1.2
	g.Size = UDim2.fromScale(1, 1)
	g.ClipsDescendants = false
	g.Parent = p
	local spin = Instance.new("Frame")
	spin.BackgroundTransparency = 1
	spin.Size = UDim2.fromScale(1, 1)
	spin.Parent = g
	local n = count or J.RayCount
	local beams: { Frame } = {}
	for i = 1, n do
		local arm = Instance.new("Frame")
		arm.BackgroundTransparency = 1
		arm.Size = UDim2.fromScale(1, 1)
		arm.Rotation = (i - 1) / n * 360
		arm.Parent = spin
		local ray = Instance.new("Frame")
		ray.BorderSizePixel = 0
		ray.AnchorPoint = Vector2.new(0.5, 0)
		ray.Position = UDim2.fromScale(0.5, 0)
		ray.Size = UDim2.fromScale(if i % 2 == 0 then J.RayWidth else J.RayWidth * 0.5, 0.5)
		ray.BackgroundColor3 = if i % 2 == 0 then color else color:Lerp(WHITE, 0.45) -- S16: saturated, so it shows on bright ground
		ray.Parent = arm
		local fade = Instance.new("UIGradient") -- solid near the middle, gone at the tip
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
		fade.Parent = ray
		table.insert(beams, ray)
	end
	p.Parent = world()
	local born = os.clock()
	return {
		update = function(at: Vector3, studs: number, strength: number)
			p.CFrame = CFrame.new(at)
			g.Size = UDim2.fromScale(studs, studs)
			spin.Rotation = (os.clock() - born) * J.RaySpin
			local t = 1 - math.clamp(strength, 0, 1) * J.RayStrength
			for _, b in beams do b.BackgroundTransparency = t end
		end,
		destroy = function()
			p:Destroy()
		end,
	}
end

----------------------------------------------------------------------
-- Screen effects
----------------------------------------------------------------------

-- The whole screen flashes a colour and clears.
function Juice.flash(color: Color3, strength: number, seconds: number)
	local f = Instance.new("Frame")
	f.Name = "Flash"
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - strength
	f.Active = false
	f.ZIndex = 50
	f.Parent = overlay()
	tween(f, seconds, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Debris:AddItem(f, seconds + 0.05)
end

-- A white star bursts open from a point on screen (the reveal moment).
function Juice.starFlash(center: Vector2?, seconds: number?, color: Color3?)
	local s = overlay()
	local life = seconds or J.StarSeconds
	local size = s.AbsoluteSize
	local at = center or size / 2
	local star = Instance.new("Frame")
	star.Name = "StarFlash"
	star.BackgroundTransparency = 1
	star.AnchorPoint = Vector2.new(0.5, 0.5)
	star.Position = UDim2.fromOffset(at.X, at.Y)
	local edge = math.max(size.X, size.Y) * 0.2
	star.Size = UDim2.fromOffset(edge, edge)
	star.ZIndex = 51
	star.Parent = s
	local pieces: { Frame } = {}
	for i = 0, 2 do
		local d = Instance.new("Frame")
		d.BorderSizePixel = 0
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromScale(0.5, 0.5)
		d.Size = if i == 2 then UDim2.fromScale(0.62, 0.62) else UDim2.fromScale(1, 0.34)
		d.Rotation = if i == 2 then 45 else i * 90
		d.BackgroundColor3 = color or WHITE
		d.ZIndex = 51
		d.Parent = star
		table.insert(pieces, d)
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.15
	scale.Parent = star
	tween(scale, life, { Scale = J.StarGrow }, Enum.EasingStyle.Quart)
	tween(star, life, { Rotation = 40 }, Enum.EasingStyle.Quad)
	for _, d in pieces do
		tween(d, life, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	end
	Debris:AddItem(star, life + 0.05)
end

-- Squares of confetti tumble down the screen.
function Juice.confetti(colors: { Color3 }, count: number, seconds: number?)
	local s = overlay()
	local life = seconds or J.ConfettiSeconds
	local w, h = s.AbsoluteSize.X, s.AbsoluteSize.Y
	for i = 1, math.min(count, J.ConfettiMax) do
		local d = Instance.new("Frame")
		d.Name = "Confetti"
		d.BorderSizePixel = 0
		local edge = rng:NextInteger(J.ConfettiSize, J.ConfettiSize * 2)
		d.Size = UDim2.fromOffset(edge, edge)
		d.BackgroundColor3 = colors[(i - 1) % #colors + 1]
		d.Rotation = rng:NextNumber(0, 90)
		local x = rng:NextNumber(0, w)
		d.Position = UDim2.fromOffset(x, -edge - rng:NextNumber(0, h * 0.4))
		d.Active = false
		d.ZIndex = 49
		d.Parent = s
		local outline = Instance.new("UIStroke")
		outline.Thickness = 2
		outline.Color = Config.UI.Ink
		outline.Parent = d
		local t = life * rng:NextNumber(0.7, 1.15)
		tween(d, t, { Position = UDim2.fromOffset(x + rng:NextNumber(-60, 60), h + edge), Rotation = d.Rotation + rng:NextNumber(-360, 360) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		Debris:AddItem(d, t + 0.05)
	end
end

-- A chunky outlined word or number that pops up and floats away ("+$250").
function Juice.floatText(text: string, color: Color3, at: Vector2, height: number?, rise: number?)
	local s = overlay()
	local hgt = height or J.FloatHeight
	local l = Instance.new("TextLabel")
	l.Name = "Float"
	l.BackgroundTransparency = 1
	l.FontFace = Font.fromEnum(Enum.Font[Config.UI.TextFont])
	l.Text = text
	l.TextColor3 = color
	l.TextSize = hgt
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(at.X, at.Y)
	l.Rotation = rng:NextNumber(-7, 7)
	l.ZIndex = 48
	l.Active = false
	l.Parent = s
	local st = Instance.new("UIStroke")
	st.Thickness = math.max(2.5, hgt * 0.13)
	st.Color = Config.UI.Ink
	st.Parent = l
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = l
	tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(l, J.FloatSeconds, { Position = UDim2.fromOffset(at.X, at.Y - (rise or J.FloatRise)) }, Enum.EasingStyle.Quart)
	task.delay(J.FloatSeconds * 0.6, function()
		if l.Parent then
			tween(l, J.FloatSeconds * 0.4, { TextTransparency = 1 })
			tween(st, J.FloatSeconds * 0.4, { Transparency = 1 })
		end
	end)
	Debris:AddItem(l, J.FloatSeconds + 0.05)
end

-- Where a spot in the world is on the screen (nil when behind the camera).
function Juice.onScreen(at: Vector3): Vector2?
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local v, visible = cam:WorldToScreenPoint(at)
	if not visible then return nil end
	return Vector2.new(v.X, v.Y)
end

-- Anything on screen jumps bigger and springs back.
function Juice.punch(obj: GuiObject, amount: number?, seconds: number?)
	local sc = obj:FindFirstChild("JuicePunch") :: UIScale?
	if not sc then
		local made = Instance.new("UIScale")
		made.Name = "JuicePunch"
		made.Parent = obj
		sc = made
	end
	local scale = sc :: UIScale
	scale.Scale = amount or J.Punch
	tween(scale, seconds or J.PunchSeconds, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- A quick wobble (wrong / can't afford).
function Juice.wobble(obj: GuiObject)
	local base = obj.Rotation
	task.spawn(function()
		for _, turn in { -7, 6, -4, 3, 0 } do
			tween(obj, 0.05, { Rotation = base + turn })
			task.wait(0.05)
		end
	end)
end

-- Suspense: the world dims and takes a colour. level 0 = normal, 1 = full.
local focusFx: ColorCorrectionEffect? = nil
local function focusEffect(): ColorCorrectionEffect
	local f = focusFx
	if not f or not f.Parent then
		f = Instance.new("ColorCorrectionEffect")
		f.Name = "JuiceFocus"
		f.Parent = game:GetService("Lighting")
		focusFx = f
	end
	return f :: ColorCorrectionEffect
end

function Juice.focus(level: number, tint: Color3?, seconds: number?)
	local k = math.clamp(level, 0, 1)
	tween(focusEffect(), seconds or J.FocusSeconds, {
		Brightness = -J.FocusDim * k,
		Contrast = J.FocusContrast * k,
		Saturation = -J.FocusFade * k,
		TintColor = WHITE:Lerp(tint or WHITE, J.FocusTint * k),
	})
end

-- The payoff: everything snaps brighter and more colourful, then settles.
function Juice.release(seconds: number?)
	local f = focusEffect()
	f.Brightness = J.ReleaseBright
	f.Contrast = 0
	f.Saturation = J.ReleaseColor
	f.TintColor = WHITE
	tween(f, seconds or J.ReleaseSeconds, { Brightness = 0, Saturation = 0 })
end

-- Straight back to normal (a reveal was cut short).
function Juice.clearFocus()
	local f = focusFx
	if f then
		f.Brightness, f.Contrast, f.Saturation, f.TintColor = 0, 0, 0, WHITE
	end
end

-- The standard "something good happened here" pop: ring, cubes and glints.
function Juice.pop(at: Vector3, color: Color3, size: number)
	Juice.ring(at, color, size * 0.6, size * 4)
	Juice.cubes(at + UP * size * 0.3, { color, WHITE }, math.floor(6 + size * 3), 10 + size * 5, 0.3 + size * 0.12)
	Juice.sparkles(at + UP * size * 0.5, color, math.floor(6 + size * 3), 3 + size * 1.5)
end

return Juice
