--!strict
-- S16 weather scene. Client only: no collision, no gameplay.
-- Rain is particles falling from invisible boxes that follow the camera every
-- frame, so it is smooth at any frame rate. Splashes and ripples come off a flat
-- box placed on the ground under the camera. Clouds use Roblox's own sky clouds.
-- Thunderstorm adds real lightning bolts; Meteor Shower adds falling stars.
-- When rain stops a blocky rainbow fades in across the sky for a while.
-- S24: Bloom Festival (a petal storm and flowers popping up), Candy Rain (sugar
-- sprinkles that bounce), Aurora Day (pastel ribbons waving across the sky) and
-- Golden Hour (golden motes floating up; the gold light itself is WeatherClient's).
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Scene = {}
Scene.__index = Scene

local function holder(name: string, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.Parent = parent
	return p
end

local function seq(...: number): NumberSequence
	local v = { ... }
	local keys = {}
	for i = 1, #v, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(v[i], v[i + 1]))
	end
	return NumberSequence.new(keys)
end

local function lowGraphics(): boolean
	local ok, level = pcall(function()
		return UserSettings().GameSettings.SavedQualityLevel.Value
	end)
	-- 0 = automatic; 1..10 = manual. Phones under automatic usually run low.
	local touch = game:GetService("UserInputService").TouchEnabled
	return (ok and level > 0 and level <= 4) or (touch and not (ok and level >= 7))
end

function Scene.new(cfg: any, parent: Instance): any
	local folder = Instance.new("Folder")
	folder.Name = "WeatherScene"
	folder.Parent = parent
	local self = setmetatable({
		cfg = cfg,
		folder = folder,
		id = "",
		parts = {} :: { [string]: Part },
		emitters = {} :: { ParticleEmitter },
		groundY = nil :: number?,
		groundAt = 0,
		nextBolt = 0,
		low = lowGraphics(),
		rainbow = nil :: Model?,
		rainbowYaw = 0,
		clouds = nil :: Clouds?,
		cloudOriginal = nil :: any,
		nextMeteor = 0,
		meteorList = {} :: { any },
		ribbons = {} :: { Beam }, -- S24 Aurora Day
	}, Scene)
	return self
end

-- falling streaks from a box above the camera
function Scene:_rain(name: string, box: number, rate: number, size: number, transparency: number)
	local F = self.cfg.WeatherFx
	local p = holder(name, Vector3.new(box, 1, box), self.folder)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Drops"
	e.Texture = self.cfg.Tex.RainStreak
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Speed = NumberRange.new(F.RainSpeed * 0.9, F.RainSpeed * 1.1)
	e.Acceleration = F.Wind
	e.Lifetime = NumberRange.new((F.RainHeight + 8) / F.RainSpeed)
	e.Rate = rate
	e.Size = NumberSequence.new(size)
	e.Squash = NumberSequence.new(-F.RainLength) -- negative = long and thin along the fall (checked live)
	e.Transparency = NumberSequence.new(transparency)
	e.Color = ColorSequence.new(F.RainColor)
	e.LightEmission = 0
	e.LightInfluence = 0.4
	e.SpreadAngle = Vector2.new(0, 0)
	e.Parent = p
	self.parts[name] = p
	table.insert(self.emitters, e)
end

function Scene:_ground()
	local F = self.cfg.WeatherFx
	local p = holder("RainGround", Vector3.new(F.SplashBox, 0.2, F.SplashBox), self.folder)
	local splash = Instance.new("ParticleEmitter")
	splash.Name = "Splash"
	splash.Texture = self.cfg.Tex.Dot
	splash.Shape = Enum.ParticleEmitterShape.Box
	splash.EmissionDirection = Enum.NormalId.Top
	splash.Speed = NumberRange.new(5, 9)
	splash.SpreadAngle = Vector2.new(35, 35)
	splash.Acceleration = Vector3.new(0, -70, 0)
	splash.Lifetime = NumberRange.new(0.18, 0.3)
	splash.Rate = if self.low then F.SplashLowRate else F.SplashRate
	splash.Size = seq(0, 0.1, 1, 0.05)
	splash.Transparency = seq(0, 0.15, 1, 0.8)
	splash.Color = ColorSequence.new(F.RainColor)
	splash.LightEmission = 0.3
	splash.Parent = p
	table.insert(self.emitters, splash)
	local ripple = Instance.new("ParticleEmitter")
	ripple.Name = "Ripples"
	ripple.Texture = self.cfg.Tex.Ripple
	ripple.Shape = Enum.ParticleEmitterShape.Box
	ripple.EmissionDirection = Enum.NormalId.Top
	ripple.Orientation = Enum.ParticleOrientation.VelocityPerpendicular -- lies flat on the ground
	ripple.Speed = NumberRange.new(0.01)
	ripple.Lifetime = NumberRange.new(0.35, 0.5)
	ripple.Rate = if self.low then F.RippleLowRate else F.RippleRate
	ripple.Size = seq(0, 0.1, 1, F.RippleSize)
	ripple.Transparency = seq(0, 0.2, 1, 1)
	ripple.Color = ColorSequence.new(Color3.new(1, 1, 1))
	ripple.LightEmission = 0.2
	ripple.Parent = p
	table.insert(self.emitters, ripple)
	self.parts.RainGround = p
end

-- S24: a box that follows the camera and lets things fall (or float) out of it.
-- One emitter per colour (a particle's colour follows its age, so one emitter can't
-- give each particle its own colour), each at its share of the rate.
function Scene:_falling(name: string, o: any): Part
	local p = holder(name, Vector3.new(o.box, 1, o.box), self.folder)
	for _, color in o.colors do
		local e = Instance.new("ParticleEmitter")
		e.Name = "Fall"
		e.Texture = o.texture or self.cfg.Tex.Square
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = o.dir or Enum.NormalId.Bottom
		e.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
		e.Speed = NumberRange.new(o.speed * 0.8, o.speed * 1.2)
		e.Acceleration = o.accel or Vector3.zero
		e.Lifetime = NumberRange.new(o.life[1], o.life[2])
		e.Rate = o.rate / #o.colors
		e.Size = if typeof(o.size) == "number" then NumberSequence.new(o.size) else o.size
		if o.squash then
			e.Squash = NumberSequence.new(o.squash)
		end
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-(o.spin or 0), o.spin or 0)
		e.Transparency = o.transparency or NumberSequence.new(0)
		e.Color = ColorSequence.new(color)
		e.LightEmission = o.light or 0
		e.LightInfluence = o.lit or 0.6
		e.SpreadAngle = Vector2.new(o.spread or 15, o.spread or 15)
		e.Parent = p
		table.insert(self.emitters, e)
	end
	self.parts[name] = p
	return p
end

-- S24: little bursts from the ground round you (flowers popping up, sprinkles bouncing)
function Scene:_groundPops(name: string, rate: number, colors: { Color3 }, size: number, up: number)
	local F = self.cfg.WeatherFx
	local p = holder(name, Vector3.new(F.SplashBox, 0.2, F.SplashBox), self.folder)
	for _, c in colors do
		local e = Instance.new("ParticleEmitter")
		e.Name = "Pop"
		e.Texture = self.cfg.Tex.Square
		e.Shape = Enum.ParticleEmitterShape.Box
		e.EmissionDirection = Enum.NormalId.Top
		e.Speed = NumberRange.new(up * 0.6, up)
		e.SpreadAngle = Vector2.new(30, 30)
		e.Acceleration = Vector3.new(0, -up * 4, 0)
		e.Lifetime = NumberRange.new(0.3, 0.5)
		e.Rate = rate / #colors
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 0.4) })
		e.Rotation = NumberRange.new(0, 90)
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Color = ColorSequence.new(c)
		e.LightInfluence = 0.6
		e.Parent = p
		table.insert(self.emitters, e)
	end
	self.parts[name] = p
end

-- S24 Bloom Festival: blocky petals tumbling round you, and flowers popping out of the ground
function Scene:_petals()
	local F = self.cfg.WeatherFx
	local life = (F.PetalHeight + 10) / F.PetalSpeed
	self:_falling("PetalBox", {
		box = F.PetalBox, rate = if self.low then F.PetalLowRate else F.PetalRate, speed = F.PetalSpeed,
		size = F.PetalSize, life = { life * 0.8, life * 1.2 },
		colors = F.PetalColors, accel = F.PetalWind, spin = F.PetalSpin, spread = 35,
	})
	self:_groundPops("BloomGround", if self.low then F.FlowerPopLowRate else F.FlowerPopRate, F.PetalColors, 0.5, 9)
end

-- S24 Candy Rain: sprinkles fall like rain (long thin streaks in candy colours) and bounce
function Scene:_sprinkles()
	local F = self.cfg.WeatherFx
	local life = (F.SprinkleDrop or F.SprinkleHeight + 8) / F.SprinkleSpeed
	self:_falling("SprinkleBox", {
		box = F.SprinkleBox, rate = if self.low then F.SprinkleLowRate else F.SprinkleRate, speed = F.SprinkleSpeed,
		size = F.SprinkleSize, squash = -F.SprinkleLength, orient = Enum.ParticleOrientation.VelocityParallel,
		life = { life, life }, colors = F.SprinkleColors, accel = F.Wind, spread = 4,
	})
	self:_groundPops("CandyGround", if self.low then F.SplashLowRate else F.SplashRate, F.SprinkleColors, 0.22, 8)
end

-- S24 Aurora Day: wide pastel ribbons across the sky ahead of you, slowly waving
function Scene:_aurora()
	local F = self.cfg.WeatherFx
	local p = holder("RibbonHolder", Vector3.one, self.folder)
	table.clear(self.ribbons)
	for i = 1, F.Ribbons do
		local k = (i - 1) / math.max(1, F.Ribbons - 1)
		local y = (k - 0.5) * F.RibbonSpread
		local z = -(k - 0.5) * F.RibbonDistance * 0.35
		local span = F.RibbonSpan * (0.75 + 0.25 * math.sin(i * 1.7))
		-- the attachments' X axis points up, so the curve sizes bend each ribbon up and down
		local a0 = Instance.new("Attachment")
		a0.CFrame = CFrame.fromMatrix(Vector3.new(-span / 2, y, z), Vector3.yAxis, Vector3.xAxis)
		a0.Parent = p
		local a1 = Instance.new("Attachment")
		a1.CFrame = CFrame.fromMatrix(Vector3.new(span / 2, y + (i % 2 - 0.5) * 30, z), Vector3.yAxis, Vector3.xAxis)
		a1.Parent = p
		local b = Instance.new("Beam")
		b.Name = "Ribbon"
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.Segments = 30
		b.Width0, b.Width1 = F.RibbonWidth * (0.7 + 0.3 * k), F.RibbonWidth * (1 - 0.3 * k)
		local c1 = F.RibbonColors[(i - 1) % #F.RibbonColors + 1]
		local c2 = F.RibbonColors[i % #F.RibbonColors + 1]
		b.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(0.5, c2), ColorSequenceKeypoint.new(1, c1) })
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, F.RibbonTransparency),
			NumberSequenceKeypoint.new(0.85, F.RibbonTransparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		b.LightEmission = F.RibbonGlow or 0.35
		b.LightInfluence = 0
		if F.RibbonTexture ~= "" then
			b.Texture = F.RibbonTexture
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = F.RibbonWidth * 3
			b.TextureSpeed = F.RibbonScroll
		end
		b:SetAttribute("Phase", i * 1.3)
		b.Parent = p
		table.insert(self.ribbons, b)
	end
	self.parts.RibbonHolder = p
	-- a few soft sparkles drifting round you
	self:_falling("AuroraSparks", {
		box = 60, rate = if self.low then F.AuroraSparkLowRate else F.AuroraSparkRate, speed = 1.5,
		texture = self.cfg.Tex.Glint, size = 0.4, life = { 2, 3 }, colors = F.RibbonColors, dir = Enum.NormalId.Top,
		spread = 90, light = 0.4, lit = 0,
		transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	})
end

-- S24 Golden Hour: golden motes floating up round you
function Scene:_motes()
	local F = self.cfg.WeatherFx
	self:_falling("MoteBox", {
		box = F.MoteBox, rate = if self.low then F.MoteLowRate else F.MoteRate, speed = 1.2, dir = Enum.NormalId.Top,
		texture = self.cfg.Tex.Glint, size = F.MoteSize, life = { 2.5, 4 }, colors = { F.MoteColor }, spread = 60,
		accel = Vector3.new(0.5, 0.6, 0.2), light = 0.35, lit = 0,
		transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	})
end

function Scene:_meteors()
	-- shooting stars are spawned one by one in Step (see _spawnMeteor); this part only
	-- marks that a shower is on, so Set/_clear tidy up the same way as the rain boxes
	self.parts.Meteors = holder("Meteors", Vector3.one, self.folder)
	self.nextMeteor = os.clock() + 0.3
end

-- one shooting star: a glowing block head with a tapering gold-to-pink trail that
-- crosses the sky left to right in front of the camera and burns out up high
function Scene:_spawnMeteor(pos: Vector3, ahead: Vector3)
	local F = self.cfg.WeatherFx
	local cb = (self :: any).onMeteor -- sound pass: WeatherClient plays the whoosh
	if cb then
		pcall(cb)
	end
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local depth = F.MeteorAhead * (0.75 + math.random() * 0.5)
	local from = pos + ahead * depth - right * (F.MeteorSpan * (0.6 + math.random() * 0.4))
		+ Vector3.new(0, F.MeteorHeight + (math.random() - 0.3) * 30, 0)
	local travel = right * F.MeteorSpan * (1.1 + math.random() * 0.5) - Vector3.new(0, F.MeteorDrop, 0)
	local head = Instance.new("Part")
	head.Name = "Meteor"
	head.Anchored, head.CanCollide, head.CanTouch, head.CanQuery, head.CastShadow = true, false, false, false, false
	head.Material = Enum.Material.Neon
	head.Color = F.MeteorColor
	head.Size = Vector3.one * F.MeteorSize
	head.CFrame = CFrame.lookAt(from, from + travel)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, F.MeteorSize * 0.5, 0)
	a0.Parent = head
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -F.MeteorSize * 0.5, 0)
	a1.Parent = head
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.FaceCamera = true
	trail.Lifetime = F.MeteorTrailSeconds
	trail.WidthScale = seq(0, 1, 1, 0)
	trail.Transparency = seq(0, 0, 0.6, 0.35, 1, 1)
	trail.Color = ColorSequence.new(F.MeteorColor, F.MeteorTrail)
	trail.LightEmission = F.MeteorGlow
	trail.LightInfluence = 0
	trail.Parent = head
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = self.cfg.Tex.Glint
	sparks.Rate = 22
	sparks.Lifetime = NumberRange.new(0.4, 0.8)
	sparks.Speed = NumberRange.new(2, 6)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = seq(0, F.MeteorSize * 0.9, 1, 0)
	sparks.Color = ColorSequence.new(F.MeteorColor, F.MeteorTrail)
	sparks.LightEmission = F.MeteorGlow
	sparks.LightInfluence = 0
	sparks.Parent = head
	head.Parent = self.folder
	table.insert(self.meteorList, { part = head, from = from, travel = travel, t0 = os.clock(), life = F.MeteorLife })
end

function Scene:_setClouds(on: boolean, storm: boolean, color: Color3?, cover: number?, density: number?)
	local F = self.cfg.WeatherFx
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		return
	end
	local c = terrain:FindFirstChildOfClass("Clouds")
	if not c then
		c = Instance.new("Clouds")
		c.Cover, c.Density = 0, 0
		c.Parent = terrain
	end
	if not self.cloudOriginal then
		self.cloudOriginal = { Cover = c.Cover, Density = c.Density, Color = c.Color }
	end
	self.clouds = c
	local goal = if on
		then { Cover = cover or F.CloudCover, Density = density or F.CloudDensity, Color = color or (if storm then F.StormCloudColor else F.CloudColor) }
		else self.cloudOriginal
	TweenService:Create(c, TweenInfo.new(self.cfg.WeatherArt.TransitionSeconds * 2), goal):Play()
end

function Scene:_clear()
	for _, p in self.parts do
		p:Destroy()
	end
	table.clear(self.parts)
	table.clear(self.emitters)
end

function Scene:Set(id: string)
	if id == self.id then
		return
	end
	local F = self.cfg.WeatherFx
	local wasRain = self.id == "Rain" or self.id == "Thunderstorm"
	-- let the rain stop gracefully: emitters off, live drops finish falling
	local old = self.parts
	for _, e in self.emitters do
		e.Enabled = false
	end
	task.delay(1.2, function()
		for _, p in old do
			p:Destroy()
		end
	end)
	self.parts = {}
	self.emitters = {}
	self.id = id
	local style = self.cfg.WeatherArt[id]
	if not style then
		self:_setClouds(false, false)
		if wasRain and F.Rainbow then
			self:ShowRainbow()
		end
		return
	end
	self:HideRainbow()
	if id == "MeteorShower" then
		self:_meteors()
		self:_setClouds(false, false)
	elseif id == "BloomFestival" then
		self:_petals()
		self:_setClouds(false, false)
	elseif id == "CandyRain" then
		self:_sprinkles()
		self:_setClouds(true, false, F.CandyCloudColor, F.CandyCloudCover, F.CandyCloudDensity)
	elseif id == "AuroraDay" then
		self:_aurora()
		self:_setClouds(false, false)
	elseif id == "GoldenHour" then
		self:_motes()
		self:_setClouds(false, false)
	else
		self:_rain("RainFar", F.RainBox, if self.low then F.RainLowRate else F.RainRate, F.RainSize, F.RainTransparency)
		self:_rain("RainNear", F.NearBox, if self.low then F.NearLowRate else F.NearRate, F.NearSize, F.NearTransparency)
		self:_ground()
		self:_setClouds(true, id == "Thunderstorm")
		self.nextBolt = os.clock() + 1.5
	end
end

-- Called every frame. Cheap: moves a few invisible boxes.
function Scene:Step(_t: number, camera: CFrame, fov: number?)
	local F = self.cfg.WeatherFx
	local pos = camera.Position
	local ahead = camera.LookVector * Vector3.new(1, 0, 1)
	if ahead.Magnitude > 1e-3 then
		ahead = ahead.Unit
	end
	local far = self.parts.RainFar
	if far then
		far.CFrame = CFrame.new(pos + ahead * F.RainAhead + Vector3.new(0, F.RainHeight, 0))
	end
	local near = self.parts.RainNear
	if near then
		near.CFrame = CFrame.new(pos + ahead * F.NearAhead + Vector3.new(0, F.RainHeight * 0.45, 0))
	end
	-- S24: the new events' boxes follow the camera too
	local petals = self.parts.PetalBox
	if petals then
		petals.CFrame = CFrame.new(pos + ahead * F.PetalAhead + Vector3.new(0, F.PetalHeight, 0))
	end
	local sprinkles = self.parts.SprinkleBox
	if sprinkles then
		sprinkles.CFrame = CFrame.new(pos + ahead * F.SprinkleAhead + Vector3.new(0, F.SprinkleHeight, 0))
	end
	for _, key in { "MoteBox", "AuroraSparks" } do
		local box = self.parts[key]
		if box then
			box.CFrame = CFrame.new(pos + ahead * 18 - Vector3.new(0, 8, 0))
		end
	end
	local ribbons = self.parts.RibbonHolder
	if ribbons then
		-- far ahead, facing you, raised with the camera's tilt so they sit in the sky you can see
		local pitch = math.asin(math.clamp(camera.LookVector.Y, -1, 1))
		local angle = pitch + math.rad((fov or 70) / 2) * F.RibbonViewY
		angle = math.clamp(angle, math.rad(F.RibbonMinAngle), math.rad(F.RibbonMaxAngle))
		local at = pos + ahead * F.RibbonDistance + Vector3.new(0, F.RibbonDistance * math.tan(angle), 0)
		ribbons.CFrame = CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z))
		local t = os.clock() * F.RibbonWaveRate * math.pi * 2
		for _, b in self.ribbons do
			local ph = (b:GetAttribute("Phase") :: number?) or 0
			b.CurveSize0 = math.sin(t + ph) * F.RibbonWave
			b.CurveSize1 = math.sin(t * 0.8 + ph + 1.4) * F.RibbonWave
		end
	end
	local ground = self.parts.RainGround or self.parts.BloomGround or self.parts.CandyGround
	if ground then
		local now = os.clock()
		if now - self.groundAt > F.GroundRefresh or not self.groundY then
			self.groundAt = now
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ignore: { Instance } = { self.folder }
			local char = game:GetService("Players").LocalPlayer.Character
			if char then
				table.insert(ignore, char)
			end
			params.FilterDescendantsInstances = ignore
			local hit = Workspace:Raycast(pos + ahead * 12 + Vector3.new(0, 4, 0), Vector3.new(0, -300, 0), params)
			self.groundY = if hit then hit.Position.Y else nil
		end
		local gy = self.groundY
		if gy then
			ground.CFrame = CFrame.new(Vector3.new(pos.X, gy + 0.15, pos.Z) + ahead * (F.SplashBox * 0.3))
		else
			ground.CFrame = CFrame.new(0, -1e4, 0)
		end
	end
	if self.parts.Meteors and os.clock() >= self.nextMeteor then
		self.nextMeteor = os.clock() + (0.5 + math.random()) / F.MeteorRate
		self:_spawnMeteor(pos, ahead)
	end
	-- fly the live shooting stars (fixed in the world once spawned)
	local nowM = os.clock()
	for i = #self.meteorList, 1, -1 do
		local m = self.meteorList[i]
		local k = (nowM - m.t0) / m.life
		if k >= 1 then
			table.remove(self.meteorList, i)
			local part = m.part
			part.Transparency = 1
			for _, d in part:GetDescendants() do
				if d:IsA("ParticleEmitter") then
					d.Enabled = false
				end
			end
			task.delay(self.cfg.WeatherFx.MeteorTrailSeconds + 0.1, function()
				part:Destroy()
			end)
		else
			-- gentle curve: speeds up and dips a little as it falls
			local p = m.from + m.travel * Vector3.new(k, k * k, k)
			m.part.CFrame = CFrame.lookAt(p, p + m.travel)
		end
	end
	if self.id == "Thunderstorm" and os.clock() >= self.nextBolt then
		self.nextBolt = os.clock() + F.BoltEveryMin + math.random() * (F.BoltEveryMax - F.BoltEveryMin)
		self:Bolt(pos + ahead * F.BoltDistance + Vector3.new((math.random() - 0.5) * F.BoltDistance, 0, (math.random() - 0.5) * F.BoltDistance * 0.5))
	end
	local rb = self.rainbow
	if rb and rb.PrimaryPart then
		-- hangs in the sky the way you were looking when the rain stopped, and
		-- keeps the same distance as you move (like the real thing)
		local yaw = self.rainbowYaw or 0
		rb:PivotTo(CFrame.new(pos.X, pos.Y - F.RainbowDrop, pos.Z) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -F.RainbowDistance))
	end
end

-- a jagged bright bolt from the sky to the ground, with a soft flash
function Scene:Bolt(at: Vector3)
	local F = self.cfg.WeatherFx
	local ok, Juice = pcall(function()
		return require(script.Parent:WaitForChild("Juice")) :: any
	end)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { self.folder }
	local hit = Workspace:Raycast(at + Vector3.new(0, 200, 0), Vector3.new(0, -400, 0), params)
	local spot = if hit then hit.Position else at
	if ok and Juice then
		local color = self.cfg.WeatherArt.Thunderstorm.Color
		Juice.lightning(spot, color, 120, 1.4)
		Juice.ring(spot, color, 2, 26, 0.5, 6)
		Juice.sparkles(spot + Vector3.new(0, 2, 0), color, 14, 6, 1.6)
		Juice.flash(Color3.fromRGB(255, 252, 230), F.BoltFlash, 0.25)
	end
	local cb = (self :: any).onBolt -- sound pass: WeatherClient plays the thunder
	if cb then
		pcall(cb, spot)
	end
end

-- a blocky rainbow far away in the sky, made of stud blocks
function Scene:ShowRainbow()
	local F = self.cfg.WeatherFx
	self:HideRainbow()
	local m = Instance.new("Model")
	m.Name = "Rainbow"
	local center = holder("Center", Vector3.one, m)
	m.PrimaryPart = center
	local blocks: { Part } = {}
	for band, color in F.RainbowColors do
		local r = F.RainbowRadius - (band - 1) * F.RainbowBand
		for i = 0, F.RainbowBlocks do
			local a = math.pi * (i / F.RainbowBlocks)
			local p = Instance.new("Part")
			p.Name = "Band" .. band
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Studs
			p.Color = color
			local seg = 2 * r * math.sin(math.pi / F.RainbowBlocks / 2) + 1.5
			p.Size = Vector3.new(seg, F.RainbowBand, 4)
			p.CFrame = CFrame.new(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.Angles(0, 0, a + math.pi / 2)
			p.Transparency = 1
			p.Parent = m
			table.insert(blocks, p)
		end
	end
	m.Parent = self.folder
	self.rainbow = m
	local cam = Workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else Vector3.new(0, 0, 1)
	self.rainbowYaw = math.atan2(-look.X, -look.Z)
	-- sweep in from the left, hold, then fade away
	for k, p in blocks do
		task.delay((k % (F.RainbowBlocks + 1)) * 0.03, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 0.15 }):Play()
			end
		end)
	end
	task.delay(F.RainbowSeconds, function()
		if self.rainbow == m then
			for _, p in blocks do
				TweenService:Create(p, TweenInfo.new(2.5), { Transparency = 1 }):Play()
			end
			task.delay(2.6, function()
				if self.rainbow == m then
					self.rainbow = nil
				end
				m:Destroy()
			end)
		end
	end)
end

function Scene:HideRainbow()
	if self.rainbow then
		self.rainbow:Destroy()
		self.rainbow = nil
	end
end

function Scene:Destroy()
	self:_setClouds(false, false)
	self:HideRainbow()
	self.folder:Destroy()
	table.clear(self.parts)
	table.clear(self.emitters)
end

return Scene
