--!strict
-- S24: the permanent plant effects of the six new mutations (Config.MutationLooks).
--   Diamond  - shiny ice-blue crystal, a voxel diamond floating over its head, glints
--   Galaxy   - cobalt blue with pink pieces, a planet ring round its middle, two orbiting stars
--   Blooming - little blocky flowers growing on it, petals drifting off
--   Sugared  - a sugar glaze and candy sprinkles on top, white sparkles
--   Aurora   - a ribbon of pastel light looping over its head
--   Radiant  - warm gold, a slowly turning sunburst behind it, golden motes
-- Looks only: the server already rolled the mutation. Every piece is welded to the
-- plant's Root (so it works anchored in a garden or carried in your hands), never
-- collides, and counts against Config.PlantArt.MaxParts (tools/s24_test.luau).
-- Particle emitters are named "MutFx..." so PlantModels.setLively turns them off far away.
local MutationLooks = {}

-- The Blender prop data (src/ReplicatedStorage/MutationArtData.lua). Tests set this directly.
MutationLooks.ArtData = if script ~= nil
		and script.Parent
		and script.Parent:FindFirstChild("MutationArtData")
	then require(script.Parent:FindFirstChild("MutationArtData") :: any)
	else nil

-- per model: the moving pieces (welds whose C0 animate() rewrites) and the waving beams
local moving: { [Model]: { any } } = setmetatable({} :: any, { __mode = "k" })

local function seed(text: string): number
	local h = 7
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 2147483647
	end
	return h
end

local function bits(m: Model): { BasePart }
	local out = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Bit" then
			table.insert(out, p)
		end
	end
	-- a stable order (GetChildren order is creation order, but sort anyway for the tests)
	table.sort(out, function(a, b)
		local pa, pb = a.CFrame.Position, b.CFrame.Position
		if pa.Y ~= pb.Y then
			return pa.Y < pb.Y
		end
		if pa.X ~= pb.X then
			return pa.X < pb.X
		end
		return pa.Z < pb.Z
	end)
	return out
end

local function tint(m: Model, color: Color3, amount: number, reflectance: number?)
	for _, p in bits(m) do
		p.Color = p.Color:Lerp(color, amount)
		if reflectance then
			p.Reflectance = math.max(p.Reflectance, reflectance)
		end
	end
end

-- one welded, non-colliding block
local function block(
	m: Model,
	root: BasePart,
	name: string,
	size: Vector3,
	local_: CFrame,
	color: Color3,
	parent: Instance?
): (BasePart, Weld)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = false
	p.Massless = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.CFrame = root.CFrame * local_
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = root, p
	w.C0 = local_
	w.Parent = p
	p.Parent = parent or m
	return p, w
end

-- a Blender prop (MutationArtData) at `at` (plant-local), `size` studs across, colours by slot
local function prop(
	m: Model,
	root: BasePart,
	kind: string,
	at: CFrame,
	size: number,
	colors: { Color3 },
	folder: Instance
): { any }
	local data = MutationLooks.ArtData and MutationLooks.ArtData[kind]
	local out = {}
	if not data then
		return out
	end
	for _, piece in data do
		local s = piece.size
		local pos = piece.pos
		local offset = CFrame.new(pos[1] * size, pos[2] * size, pos[3] * size)
			* CFrame.Angles(0, math.rad(piece.yaw or 0), 0)
		local color = colors[math.clamp(piece.slot or 1, 1, #colors)]
		local p, w = block(m, root, "Mut" .. kind, Vector3.new(s[1], s[2], s[3]) * size, at * offset, color, folder)
		table.insert(out, { part = p, weld = w, offset = offset })
	end
	return out
end

local function seq(...: number): NumberSequence
	local v = { ... }
	local keys = {}
	for i = 1, #v, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(v[i], v[i + 1]))
	end
	return NumberSequence.new(keys)
end

local function colors(list: { Color3 }): ColorSequence
	if #list == 1 then
		return ColorSequence.new(list[1])
	end
	local keys = {}
	for i, c in list do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#list - 1), c))
	end
	return ColorSequence.new(keys)
end

-- small sparkles, motes or drifting petals from an attachment on the root
local function emitter(root: BasePart, name: string, at: Vector3, opts: any): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Name = "MutFxAt"
	a.Position = at
	a.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Name = "MutFx" .. name
	e.Texture = opts.texture
	e.Color = opts.color
	e.Rate = opts.rate
	e.Lifetime = NumberRange.new(opts.life[1], opts.life[2])
	e.Speed = NumberRange.new(opts.speed[1], opts.speed[2])
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = opts.accel or Vector3.zero
	e.Size = opts.size
	e.Transparency = opts.transparency or seq(0, 0.1, 1, 1)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-(opts.spin or 0), opts.spin or 0)
	e.LightEmission = opts.glow or 0
	e.LightInfluence = opts.lit or 0
	e.Drag = opts.drag or 0
	e.ZOffset = opts.zoffset or 0
	e.LockedToPart = opts.locked == true
	e.Parent = a
	return e
end

-- a closed loop of light out of two curved beams (each one a half circle).
-- centre: plant-local CFrame of the loop (its up vector = the loop's axis)
local CIRCLE = 4 / 3
local function loop(root: BasePart, name: string, centre: CFrame, radius: number, width: number, look: any): { any }
	local a0 = Instance.new("Attachment")
	a0.Name = "MutLoopA"
	-- the attachment's X axis (Axis) points along the curve
	a0.CFrame = centre * CFrame.fromMatrix(Vector3.new(radius, 0, 0), Vector3.new(0, 0, 1), Vector3.yAxis)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "MutLoopB"
	a1.CFrame = centre * CFrame.fromMatrix(Vector3.new(-radius, 0, 0), Vector3.new(0, 0, -1), Vector3.yAxis)
	a1.Parent = root
	local beams = {}
	for i, pair in { { a0, a1 }, { a1, a0 } } do
		local b = Instance.new("Beam")
		b.Name = name .. i
		b.Attachment0, b.Attachment1 = pair[1], pair[2]
		b.CurveSize0, b.CurveSize1 = radius * CIRCLE, radius * CIRCLE
		b.Width0, b.Width1 = width, width
		b.Segments = 18
		b.FaceCamera = true
		b.Color = look.color
		b.Transparency = NumberSequence.new(look.transparency or 0.2)
		b.LightEmission = look.glow or 0.3
		b.LightInfluence = 0
		if look.texture and look.texture ~= "" then
			b.Texture = look.texture
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = look.textureLength or radius * 2
			b.TextureSpeed = look.scroll or 0
		end
		b.Parent = root
		table.insert(beams, b)
	end
	return { beams = beams, radius = radius }
end

local builders: { [string]: (cfg: any, m: Model, root: BasePart, folder: Folder, look: any) -> { any } } = {}

builders.Diamond = function(cfg, m, root, folder, L)
	tint(m, L.Color, L.Tint, L.Reflectance)
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	local G = L.Gem
	local y = h + G.Height * scale
	local gem = prop(m, root, "Gem", CFrame.new(0, y, 0), G.Size * scale, L.GemColors, folder)
	emitter(root, "Glints", Vector3.new(0, h * 0.55, 0), {
		texture = cfg.Tex.Glint,
		color = ColorSequence.new(L.GlintColor),
		rate = L.Glints,
		life = { 0.5, 0.9 },
		speed = { 0.6, 1.6 },
		size = seq(0, 0, 0.4, L.GlintSize * scale, 1, 0),
		glow = 0.4,
	})
	return { { kind = "gem", pieces = gem, y = y, G = G, scale = scale } }
end

builders.Galaxy = function(cfg, m, root, folder, L)
	local list = bits(m)
	for i, p in list do
		if L.AccentEvery > 0 and i % L.AccentEvery == 0 then
			p.Color = p.Color:Lerp(L.Accent, L.Tint)
		else
			p.Color = p.Color:Lerp(L.Color, L.Tint)
		end
	end
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	local w = math.max((m:GetAttribute("Width") :: number?) or h * 0.6, h * 0.4)
	local R = L.Ring
	local centre = CFrame.new(0, h * R.Height, 0) * CFrame.Angles(math.rad(R.Tilt), 0, math.rad(R.Tilt * 0.4))
	local radius = w * 0.5 * R.Radius
	local ring = loop(root, "MutRing", centre, radius, R.Width * scale, {
		color = colors(L.RingColors),
		transparency = 0.15,
		glow = 0.35,
		texture = L.RingTexture,
		textureLength = math.pi * radius / math.max(1, R.Tiles or 1),
		scroll = R.Spin,
	})
	local stars = {}
	for i = 1, L.Stars do
		local s = prop(m, root, "Star", centre, L.StarSize * scale, { L.StarColor }, folder)
		table.insert(stars, { pieces = s, i = i })
	end
	emitter(root, "Twinkles", Vector3.new(0, h * 0.5, 0), {
		texture = cfg.Tex.Glint,
		color = ColorSequence.new(L.TwinkleColor, L.Accent),
		rate = L.Twinkles,
		life = { 0.6, 1.1 },
		speed = { 0.8, 2 },
		size = seq(0, 0, 0.4, 0.45 * scale, 1, 0),
		glow = 0.45,
	})
	return {
		{ kind = "orbit", stars = stars, centre = centre, radius = radius, speed = L.StarSpeed, n = L.Stars },
		{ kind = "ring", ring = ring },
	}
end

builders.Blooming = function(cfg, m, root, folder, L)
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	local list = bits(m)
	local rng = Random.new(seed(m.Name .. "Blooming"))
	-- flowers on the upper half, spread round the plant
	local upper = {}
	for i = math.max(1, math.floor(#list * 0.45)), #list do
		table.insert(upper, list[i])
	end
	local n = math.min(L.Flowers, #upper)
	for i = 1, n do
		local p = upper[math.clamp(math.floor((i - 0.5) / n * #upper) + 1, 1, #upper)]
		local rel = root.CFrame:PointToObjectSpace(p.CFrame.Position)
		local out = Vector3.new(rel.X, 0, rel.Z)
		if out.Magnitude < 0.05 then
			local a = (i / n) * math.pi * 2 + rng:NextNumber()
			out = Vector3.new(math.cos(a), 0, math.sin(a))
		end
		out = out.Unit
		local reach = math.max(p.Size.X, p.Size.Z) * 0.5
		local at = rel + out * reach
		-- the flower plate faces outward and a little up
		local facing = (out + Vector3.new(0, 0.8, 0)).Unit
		local side = facing:Cross(Vector3.yAxis)
		if side.Magnitude < 1e-3 then
			side = Vector3.xAxis
		end
		local cf = CFrame.fromMatrix(at, side.Unit, facing)
		prop(m, root, "Flower", cf, L.FlowerSize * scale, { L.Petals[(i - 1) % #L.Petals + 1], L.Centre }, folder)
	end
	emitter(root, "Petals", Vector3.new(0, h * 0.7, 0), {
		texture = cfg.Tex.Square,
		color = colors(L.DriftColors),
		rate = L.Drift,
		life = { 1.6, 2.4 },
		speed = { 0.5, 1.2 },
		accel = Vector3.new(0.6, -1.2, 0.3),
		spin = 160,
		size = seq(0, 0.16 * scale, 1, 0.1 * scale),
		transparency = seq(0, 0, 0.8, 0.2, 1, 1),
		lit = 0.6,
	})
	return {}
end

builders.Sugared = function(cfg, m, root, folder, L)
	tint(m, L.Color, L.Tint, L.Reflectance)
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	local list = bits(m)
	local rng = Random.new(seed(m.Name .. "Sugared"))
	-- sprinkles on the highest pieces' tops
	local n = math.min(L.Sprinkles, #list * 2)
	for i = 1, n do
		local p = list[#list - ((i - 1) % math.max(1, math.min(#list, 4)))]
		if not p then
			break
		end
		local s = p.Size
		local top = p.CFrame
			* CFrame.new(
				(rng:NextNumber() - 0.5) * s.X * 0.75,
				s.Y * 0.5 + L.SprinkleSize.Y * scale * 0.5,
				(rng:NextNumber() - 0.5) * s.Z * 0.75
			)
			* CFrame.Angles(0, rng:NextNumber() * math.pi, 0)
		local cf = root.CFrame:ToObjectSpace(top)
		block(
			m,
			root,
			"MutSprinkle",
			L.SprinkleSize * scale,
			cf,
			L.SprinkleColors[(i - 1) % #L.SprinkleColors + 1],
			folder
		)
	end
	emitter(root, "Sugar", Vector3.new(0, h * 0.6, 0), {
		texture = cfg.Tex.Glint,
		color = ColorSequence.new(L.SparkleColor),
		rate = L.Sparkle,
		life = { 0.4, 0.8 },
		speed = { 0.5, 1.4 },
		size = seq(0, 0, 0.4, 0.4 * scale, 1, 0),
		glow = 0.3,
	})
	return {}
end

builders.Aurora = function(cfg, m, root, _folder, L)
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	local w = math.max((m:GetAttribute("Width") :: number?) or h * 0.6, h * 0.4)
	local centre = CFrame.new(0, h * L.Height, 0)
	local radius = w * 0.5 * L.Radius
	local ring = loop(root, "MutAurora", centre, radius, L.Width * scale, {
		color = colors(L.Colors),
		transparency = L.Transparency,
		glow = L.Glow or 0.4,
		texture = L.Texture,
		scroll = L.Scroll,
	})
	emitter(root, "AuroraMotes", Vector3.new(0, h * L.Height, 0), {
		texture = cfg.Tex.Glint,
		color = colors(L.Colors),
		rate = L.Motes,
		life = { 0.8, 1.4 },
		speed = { 0.4, 1 },
		size = seq(0, 0, 0.4, 0.35 * scale, 1, 0),
		glow = 0.4,
	})
	return { { kind = "wave", ring = ring, L = L } }
end

builders.Radiant = function(cfg, m, root, _folder, L)
	tint(m, L.Color, L.Tint)
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	-- the sunburst: two long-lived sprites crossfading, turning slowly, pushed behind the plant
	emitter(root, "Halo", Vector3.new(0, h * 0.55, 0), {
		texture = cfg.Tex.Sunburst,
		color = ColorSequence.new(L.HaloColor),
		rate = 1,
		life = { 3, 3 },
		speed = { 0, 0 },
		size = NumberSequence.new(h * L.Halo * 0.5),
		transparency = seq(0, 1, 0.25, L.HaloTransparency, 0.75, L.HaloTransparency, 1, 1),
		spin = L.HaloRate * 360,
		glow = 0.25,
		zoffset = -h * 0.6,
		locked = true,
	})
	emitter(root, "GoldMotes", Vector3.new(0, h * 0.4, 0), {
		texture = cfg.Tex.Glint,
		color = ColorSequence.new(L.MoteColor),
		rate = L.Motes,
		life = { 1, 1.6 },
		speed = { 0.4, 1 },
		accel = Vector3.new(0, 1.2, 0),
		size = seq(0, 0, 0.3, 0.35 * scale, 1, 0),
		glow = 0.35,
	})
	return {}
end

-- Add the permanent look of mutation `mutation` (a Config.Mutations entry) to plant `m`.
-- Safe to call twice (the second call does nothing). Returns true if a look was added.
function MutationLooks.apply(cfg: any, m: Model, mutation: any?): boolean
	if not mutation or not mutation.Look or not cfg.MutationLooks then
		return false
	end
	local look = cfg.MutationLooks[mutation.Look]
	local build = builders[mutation.Look]
	local root = m.PrimaryPart
	if not look or not build or not root or m:FindFirstChild("MutLook" .. mutation.Look) then
		return false
	end
	local folder = Instance.new("Folder")
	folder.Name = "MutLook" .. mutation.Look
	folder.Parent = m
	local list = build(cfg, m, root, folder, look)
	if #list > 0 then
		local all = moving[m] or {}
		for _, item in list do
			table.insert(all, item)
		end
		moving[m] = all
	end
	return true
end

-- Move the moving pieces (the floating diamond, orbiting stars, the waving aurora).
-- shown: how big the plant is drawn right now (the reveal grows it), 1 = full size.
function MutationLooks.animate(_cfg: any, m: Model, clock: number, phase: number?, shown: number?)
	local list = moving[m]
	if not list then
		return
	end
	local ph = phase or 0
	local k = shown or 1
	for _, item in list do
		if item.kind == "gem" then
			local G = item.G
			local hub = CFrame.new(0, (item.y + math.sin(clock * G.BobRate + ph) * G.Bob * item.scale) * k, 0)
				* CFrame.Angles(0, (clock * G.Spin + ph) * math.pi * 2, 0)
			for _, p in item.pieces do
				p.weld.C0 = hub * CFrame.new(p.offset.Position * k) * p.offset.Rotation
			end
		elseif item.kind == "orbit" then
			for _, s in item.stars do
				local a = clock * item.speed + ph + s.i / item.n * math.pi * 2
				local hub = CFrame.new(item.centre.Position * k)
					* item.centre.Rotation
					* CFrame.new(math.cos(a) * item.radius * k, 0, math.sin(a) * item.radius * k)
					* CFrame.Angles(a, a * 1.3, 0)
				for _, p in s.pieces do
					p.weld.C0 = hub * CFrame.new(p.offset.Position * k) * p.offset.Rotation
				end
			end
		elseif item.kind == "wave" then
			local L = item.L
			local c = item.ring.radius * CIRCLE * (1 + math.sin(clock * L.WaveRate + ph) * L.Wave * 0.5)
			for i, b in item.ring.beams do
				local off = if i == 1 then 1 else -1
				b.CurveSize0 = c * (1 + off * 0.15 * math.sin(clock * L.WaveRate * 1.7 + ph))
				b.CurveSize1 = c
			end
		end
	end
end

return MutationLooks
