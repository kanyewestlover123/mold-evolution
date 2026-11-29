--!strict
-- S21: the signature effect each hidden top tier gets at its reveal payoff
-- (Config.RevealSignatures). Presentation only: it is played for the plant the
-- server already rolled, never as a tease.
--   Cosmic     StarSwirl    stars spiral up around the plant
--   Celestial  HaloRings    golden block halos rise and spin
--   Eternal    Petals       rose-gold petals drift down all around
--   Infinite   ColourAura   rings of blocks cycling through the rainbow
--   Secret     GoldShatter  gold shards burst out of the plant and across the screen
--   2026-11-18 more plants, the eight new top tiers:
--   Luminous   SunRays       a turning sunburst behind the plant
--   Stellar    Constellation stars pop in, then lines join them
--   Ethereal   Wisps         see-through spirit wisps rise on wavy paths
--   Primordial Vines         vines grow out of the ground and sprout leaves
--   Supreme    Crown         a ruby crown drops onto the plant
--   Transcendent Ascend      a column of light with rings climbing it
--   Godly      Wings         two great wings unfold and beat
--   Omega      Nova          rings in every rarity colour burst out
-- Everything is a handful of client parts that clean themselves up; any error is
-- caught and the effect simply stops (cosmetics never break the reveal).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RevealSignature = {}

local UP = Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)

local function block(parent: Instance, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.Parent = parent
	return p
end

local function pick(list: { Color3 }?, i: number, fallback: Color3): Color3
	if list and #list > 0 then
		return list[(i - 1) % #list + 1]
	end
	return fallback
end

-- Runs `step(u, t, dt)` every frame for `seconds` (u = 0..1), then removes `folder`.
local function run(folder: Folder, seconds: number, step: (number, number, number) -> ()): () -> ()
	local start = os.clock()
	local conn: RBXScriptConnection? = nil
	local function stop()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		folder:Destroy()
	end
	conn = RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock() - start
		local u = t / math.max(0.05, seconds)
		if u >= 1 then
			stop()
			return
		end
		local ok, err = pcall(step, u, t, dt)
		if not ok then
			warn("[RevealSignature] stopped: " .. tostring(err))
			stop()
		end
	end)
	return stop
end

-- A ring of `n` blocks around the up axis (blocky halo, stud style)
local function blockRing(folder: Instance, n: number, color: Color3, size: number): { Part }
	local parts = {}
	for _ = 1, n do
		table.insert(parts, block(folder, Vector3.new(size, size * 0.5, size), color))
	end
	return parts
end

local function placeRing(parts: { Part }, center: Vector3, radius: number, spin: number, tilt: number?)
	local tiltCF = CFrame.Angles(tilt or 0, 0, 0)
	for i, p in parts do
		local a = i / #parts * math.pi * 2 + spin
		local offset = tiltCF:VectorToWorldSpace(Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius))
		p.CFrame = CFrame.lookAt(center + offset, center + offset + UP:Cross(offset.Unit)) -- blocks follow the ring
	end
end

local players: { [string]: (any, Folder, Vector3, number, number) -> (() -> ()) } = {}

players.StarSwirl = function(e, folder, base, scale, height)
	local stars = {}
	for i = 1, e.Count do
		local s = block(folder, Vector3.one * 0.45 * scale, pick(e.Colors, i, WHITE))
		s.Shape = Enum.PartType.Ball
		s.Material = Enum.Material.Neon
		table.insert(stars, s)
	end
	return run(folder, e.Seconds, function(u, t)
		for i, s in stars do
			local k = ((i / #stars) + t * 0.45) % 1 -- each star climbs, then starts again at the bottom
			local a = i * 2.39996 + t * 3.2
			local r = e.Radius * scale * (1 - 0.55 * k)
			s.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, k * e.Height * scale, math.sin(a) * r))
			s.Transparency = math.clamp(0.1 + k * 0.6 + math.max(0, u - 0.75) * 4, 0, 1)
		end
	end)
end

players.HaloRings = function(e, folder, base, scale, height)
	local rings = {}
	for i = 1, e.Count do
		table.insert(rings, blockRing(folder, 14, pick(e.Colors, i, WHITE), 0.42 * scale))
	end
	return run(folder, e.Seconds, function(u, t)
		for i, ring in rings do
			local k = math.clamp(u * 1.6 - (i - 1) * 0.18, 0, 1) -- one after another
			local y = height * 0.9 + k * e.Rise * scale
			local r = e.Radius * scale * (0.6 + 0.6 * k)
			placeRing(ring, base + UP * y, r, t * (1.2 + i * 0.3) * (if i % 2 == 0 then -1 else 1), 0)
			for _, p in ring do
				p.Transparency = if k <= 0 then 1 else math.clamp(k * k, 0, 1)
			end
		end
	end)
end

players.Petals = function(e, folder, base, scale, height)
	local rng = Random.new()
	local petals = {}
	for i = 1, e.Count do
		local p = block(folder, Vector3.new(0.55, 0.1, 0.38) * scale, pick(e.Colors, i, WHITE))
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.3, 1) * e.Radius * scale
		table.insert(petals, { part = p, x = math.cos(a) * r, z = math.sin(a) * r, y = rng:NextNumber(0.5, 1) * e.Height * scale, delay = rng:NextNumber(0, 0.4), spin = rng:NextNumber(2, 5), sway = rng:NextNumber(0, 6) })
	end
	return run(folder, e.Seconds, function(u, t)
		for _, d in petals do
			local k = math.clamp((u - d.delay) / 0.6, 0, 1)
			local y = d.y * (1 - k)
			local sway = math.sin(t * 2 + d.sway) * 0.8 * scale
			d.part.CFrame = CFrame.new(base + Vector3.new(d.x + sway, y + 0.2, d.z)) * CFrame.Angles(t * d.spin, t * d.spin * 0.7, math.sin(t * 3 + d.sway) * 0.6)
			d.part.Transparency = if u < d.delay then 1 else math.clamp((u - 0.8) * 5, 0, 1)
		end
	end)
end

players.ColourAura = function(e, folder, base, scale, height)
	local rings = {}
	for _ = 1, e.Count do
		table.insert(rings, blockRing(folder, 16, WHITE, 0.38 * scale))
	end
	return run(folder, e.Seconds, function(u, t)
		local grow = math.clamp(u * 5, 0, 1)
		for i, ring in rings do
			local y = (i / (#rings + 1)) * e.Height * scale * 0.9
			placeRing(ring, base + UP * y, e.Radius * scale * grow * (1 + 0.1 * math.sin(t * 3 + i)), t * (1.5 + i * 0.4), math.sin(t + i) * 0.25)
			for j, p in ring do
				-- the whole rainbow runs round each ring
				p.Color = Color3.fromHSV((t * e.Speed + j / #ring + i * 0.13) % 1, 0.7, 1)
				p.Transparency = math.clamp((u - 0.8) * 5, 0, 1)
			end
		end
	end)
end

-- Gold shards fly out of the plant; the screen "breaks" into gold pieces that fall away.
players.GoldShatter = function(e, folder, base, scale, height)
	local rng = Random.new()
	local shards = {}
	local mid = base + UP * height * 0.5
	for i = 1, e.Count do
		local p = block(folder, Vector3.new(rng:NextNumber(0.3, 0.9), rng:NextNumber(0.6, 1.5), 0.15) * scale, pick(e.Colors, i, WHITE))
		p.Material = if i % 3 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Reflectance = 0.15
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.2, 1.2), rng:NextNumber(-1, 1))
		dir = if dir.Magnitude > 0.01 then dir.Unit else UP
		table.insert(shards, { part = p, dir = dir, speed = rng:NextNumber(0.6, 1) * e.Radius * scale, spin = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8)) })
	end
	-- screen shards (a thin gold crack pattern that breaks and falls away)
	local gui: ScreenGui? = nil
	local frames = {}
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg and (e.ScreenShards or 0) > 0 then
		local g = Instance.new("ScreenGui")
		g.Name = "SecretShatter"
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.DisplayOrder = 30
		g.Parent = pg
		gui = g
		for i = 1, e.ScreenShards do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.BorderSizePixel = 0
			f.BackgroundColor3 = pick(e.Colors, i, WHITE)
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(0.05, 0.25)
			f.Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r * 1.6)
			f.Size = UDim2.fromOffset(rng:NextInteger(14, 40), rng:NextInteger(30, 90))
			f.Rotation = math.deg(a) + 90
			f.Parent = g
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 3
			stroke.Color = Color3.fromRGB(150, 100, 20)
			stroke.Parent = f
			table.insert(frames, { frame = f, vx = math.cos(a) * rng:NextNumber(300, 900), vy = math.sin(a) * rng:NextNumber(200, 600) - 400, spin = rng:NextNumber(-360, 360) })
		end
	end
	local stopParts = run(folder, e.Seconds, function(u, t, dt)
		for _, s in shards do
			local k = 1 - (1 - math.clamp(u * 2.2, 0, 1)) ^ 3 -- fast out, then hang
			local drop = math.max(0, u - 0.45) ^ 2 * 18 * scale
			s.part.CFrame = CFrame.new(mid + s.dir * s.speed * k - UP * drop) * CFrame.Angles(s.spin.X * t, s.spin.Y * t, s.spin.Z * t)
			s.part.Transparency = math.clamp((u - 0.7) * 3.3, 0, 1)
		end
		for _, d in frames do
			local f = d.frame
			if t > 0.25 then -- the crack holds for a beat, then breaks
				d.vy += 1600 * dt
				f.Position += UDim2.fromOffset(d.vx * dt, d.vy * dt)
				f.Rotation += d.spin * dt
			end
			f.BackgroundTransparency = math.clamp((u - 0.5) * 2.5, 0, 1)
		end
	end)
	return function()
		stopParts()
		if gui then
			gui:Destroy()
		end
	end
end

----------------------------------------------------------------------
-- 2026-11-18 more plants: the eight new top tiers (roblox-vfx rules: each look is the
-- real thing, saturated colour, an early peak, layers that end at different times,
-- eased fades only).
----------------------------------------------------------------------

local function easeOut(x: number): number
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) ^ 3
end

local function fadeLate(u: number, from: number): number
	return math.clamp(((u - from) / (1 - from)) ^ 2, 0, 1)
end

-- Luminous: a sunburst. Blocky rays shoot out from behind the plant and turn slowly.
players.SunRays = function(e, folder, base, scale, height)
	local mid = base + UP * height * 0.6
	local rays = {}
	for i = 1, e.Count do
		local long = i % 2 == 0
		local p = block(folder, Vector3.new(0.35, 1, 0.2) * scale, pick(e.Colors, i, WHITE))
		p.Material = Enum.Material.Neon
		table.insert(rays, { part = p, long = long, a = i / e.Count * math.pi * 2 })
	end
	local core = block(folder, Vector3.one * 1.2 * scale, pick(e.Colors, 1, WHITE))
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	return run(folder, e.Seconds, function(u, t)
		local grow = easeOut(u * 3)
		local cam = Workspace.CurrentCamera
		local face = if cam then CFrame.lookAt(mid, mid + (cam.CFrame.Position - mid) * Vector3.new(1, 0, 1)) else CFrame.new(mid)
		for _, r in rays do
			local len = (if r.long then e.Radius else e.Radius * 0.6) * scale * grow
			local a = r.a + t * 0.5
			local dir = Vector3.new(math.cos(a), math.sin(a), 0)
			r.part.Size = Vector3.new(if r.long then 0.45 * scale else 0.3 * scale, math.max(0.1, len), 0.2 * scale)
			r.part.CFrame = face * CFrame.new(dir * (height * 0.35 + len * 0.5)) * CFrame.Angles(0, 0, a - math.pi / 2) * CFrame.new(0, 0, 0.6 * scale)
			r.part.Transparency = fadeLate(u, if r.long then 0.7 else 0.55)
		end
		core.CFrame = face * CFrame.new(0, 0, 0.8 * scale)
		core.Size = Vector3.one * scale * (0.6 + 1.6 * math.max(0, 1 - u * 4)) -- a flash, then gone first
		core.Transparency = math.clamp(u * 4, 0, 1)
	end)
end

-- Stellar: stars pop in one by one around the plant, then lines join them into a constellation.
players.Constellation = function(e, folder, base, scale, height)
	local rng = Random.new()
	local stars, lines = {}, {}
	for i = 1, e.Count do
		local a = (i / e.Count) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = rng:NextNumber(0.6, 1) * e.Radius * scale
		local pos = base + Vector3.new(math.cos(a) * r, height * 0.6 + rng:NextNumber(0.2, 1) * e.Height * scale, math.sin(a) * r)
		local s = block(folder, Vector3.new(0.7, 0.7, 0.25) * scale, pick(e.Colors, i, WHITE))
		s.Material = Enum.Material.Neon
		local s2 = block(folder, Vector3.new(0.7, 0.7, 0.25) * scale, pick(e.Colors, i, WHITE))
		s2.Material = Enum.Material.Neon
		table.insert(stars, { a = s, b = s2, pos = pos, at = (i - 1) / e.Count * 0.35 })
	end
	for i = 1, #stars do
		local l = block(folder, Vector3.new(0.12, 0.12, 1) * scale, pick(e.Colors, 2, WHITE))
		l.Material = Enum.Material.Neon
		table.insert(lines, { part = l, from = stars[i], to = stars[i % #stars + 1], at = 0.4 + i / #stars * 0.25 })
	end
	return run(folder, e.Seconds, function(u, t)
		for _, s in stars do
			local k = easeOut((u - s.at) * 8)
			local twinkle = 1 + 0.15 * math.sin(t * 9 + s.at * 40)
			local size = Vector3.new(0.7, 0.7, 0.25) * scale * k * twinkle
			s.a.Size, s.b.Size = size, size
			s.a.CFrame = CFrame.new(s.pos) * CFrame.Angles(0, t * 2, 0)
			s.b.CFrame = CFrame.new(s.pos) * CFrame.Angles(0, t * 2, math.pi / 4)
			local tr = if u < s.at then 1 else fadeLate(u, 0.78)
			s.a.Transparency, s.b.Transparency = tr, tr
		end
		for _, l in lines do
			local k = easeOut((u - l.at) * 6)
			local p0, p1 = l.from.pos, l.to.pos
			local len = (p1 - p0).Magnitude * k
			l.part.Size = Vector3.new(0.12 * scale, 0.12 * scale, math.max(0.05, len))
			l.part.CFrame = CFrame.lookAt(p0, p1) * CFrame.new(0, 0, -len / 2)
			l.part.Transparency = if u < l.at then 1 else 0.25 + fadeLate(u, 0.7) * 0.75
		end
	end)
end

-- Ethereal: see-through spirit wisps rise round the plant on wavy paths, each with a tail.
players.Wisps = function(e, folder, base, scale, height)
	local rng = Random.new()
	local wisps = {}
	for i = 1, e.Count do
		local bits = {}
		for j = 1, 3 do
			local p = block(folder, Vector3.one * (0.9 - j * 0.22) * scale, pick(e.Colors, i + j, WHITE))
			p.Shape = Enum.PartType.Ball
			p.Material = Enum.Material.Neon
			table.insert(bits, p)
		end
		table.insert(wisps, { bits = bits, a = rng:NextNumber(0, math.pi * 2), r = rng:NextNumber(0.5, 1) * e.Radius * scale, speed = rng:NextNumber(0.8, 1.3), delay = rng:NextNumber(0, 0.25), wob = rng:NextNumber(0, 6) })
	end
	return run(folder, e.Seconds, function(u, t)
		for _, w in wisps do
			for j, p in w.bits do
				local tt = math.max(0, t - w.delay * e.Seconds - j * 0.08)
				local k = math.clamp(tt / e.Seconds * w.speed * 1.3, 0, 1)
				local a = w.a + tt * 1.6
				local r = w.r * (1 - 0.4 * k)
				p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r + math.sin(tt * 4 + w.wob) * 0.5 * scale, height * 0.2 + easeOut(k) * e.Height * scale, math.sin(a) * r))
				p.Transparency = if tt <= 0 then 1 else math.clamp(0.35 + j * 0.15 + fadeLate(u, 0.6) * 0.6, 0, 1)
			end
		end
	end)
end

-- Primordial: vines grow up out of the ground round the plant, curl inwards and sprout leaves.
players.Vines = function(e, folder, base, scale, _height)
	local vines = {}
	local segs = 9
	for i = 1, e.Count do
		local parts, leaves = {}, {}
		for s = 1, segs do
			table.insert(parts, block(folder, Vector3.new(0.45, 0.8, 0.45) * scale, pick(e.Colors, 1, WHITE)))
			if s % 3 == 0 then
				local leaf = block(folder, Vector3.new(0.8, 0.15, 0.5) * scale, pick(e.Colors, 2, WHITE))
				table.insert(leaves, { part = leaf, seg = s })
			end
		end
		table.insert(vines, { parts = parts, leaves = leaves, a = i / e.Count * math.pi * 2 })
	end
	local bloom = block(folder, Vector3.one * 0.6 * scale, pick(e.Colors, 3, WHITE))
	bloom.Material = Enum.Material.Neon
	return run(folder, e.Seconds, function(u, t)
		local grow = easeOut(u * 2.2)
		for _, v in vines do
			local function at(s: number): Vector3
				local k = s / segs
				local r = e.Radius * scale * (1 - 0.55 * k)
				local a = v.a + k * 1.8 + math.sin(t * 2 + v.a) * 0.08
				return base + Vector3.new(math.cos(a) * r, k * e.Height * scale, math.sin(a) * r)
			end
			for s, p in v.parts do
				local shown = (s / segs) <= grow
				local p0, p1 = at(s - 1), at(s)
				p.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.Angles(math.pi / 2, 0, 0)
				p.Size = Vector3.new(0.45 * scale, (p1 - p0).Magnitude + 0.1, 0.45 * scale)
				p.Transparency = if shown then fadeLate(u, 0.8) else 1
			end
			for _, l in v.leaves do
				local k = easeOut((grow - l.seg / segs) * 6)
				l.part.Size = Vector3.new(0.8, 0.15, 0.5) * scale * math.max(0.05, k)
				l.part.CFrame = CFrame.new(at(l.seg)) * CFrame.Angles(0, v.a + l.seg, 0.5) * CFrame.new(0.5 * scale, 0, 0)
				l.part.Transparency = if k <= 0 then 1 else fadeLate(u, 0.75)
			end
		end
		bloom.CFrame = CFrame.new(base + UP * (e.Height * scale + 0.3)) * CFrame.Angles(0, t * 2, 0)
		bloom.Transparency = if grow < 0.98 then 1 else fadeLate(u, 0.82)
	end)
end

-- Supreme: a great blocky crown with ruby gems drops from the sky onto the plant's head,
-- lands with a ring burst, then rises away.
players.Crown = function(e, folder, base, scale, height)
	local gold, gem = pick(e.Colors, 1, WHITE), pick(e.Colors, 2, WHITE)
	local pieces = {}
	local R = e.Radius * scale
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		table.insert(pieces, { part = block(folder, Vector3.new(R * 0.7, 0.6 * scale, 0.3 * scale), gold), off = CFrame.Angles(0, a, 0) * CFrame.new(0, 0, R) })
		if i % 2 == 0 then
			table.insert(pieces, { part = block(folder, Vector3.new(0.4, 0.9, 0.3) * scale, gold), off = CFrame.Angles(0, a, 0) * CFrame.new(0, 0.7 * scale, R) })
			local g = block(folder, Vector3.new(0.35, 0.35, 0.2) * scale, gem)
			g.Material = Enum.Material.Neon
			table.insert(pieces, { part = g, off = CFrame.Angles(0, a, 0) * CFrame.new(0, 0, R + 0.18 * scale) })
		end
	end
	for _, p in pieces do
		p.part.Material = if p.part.Material == Enum.Material.Neon then Enum.Material.Neon else Enum.Material.Metal
		p.part.Reflectance = 0.2
	end
	local burst = blockRing(folder, 18, gem, 0.4 * scale)
	local headY = height + 0.4 * scale
	return run(folder, e.Seconds, function(u, t)
		local fall = easeOut(u * 3.2) -- lands at about 0.3
		local lift = math.max(0, u - 0.75) ^ 2 * 30 * scale
		local y = headY + (1 - fall) * e.Height * scale + lift
		local cf = CFrame.new(base + UP * y) * CFrame.Angles(0, t * 0.8, 0)
		for _, p in pieces do
			p.part.CFrame = cf * p.off
			p.part.Transparency = fadeLate(u, 0.85)
		end
		local k = math.clamp((u - 0.3) * 4, 0, 1)
		placeRing(burst, base + UP * headY, R * (1 + k * 3), t, 0)
		for _, p in burst do
			p.Transparency = if k <= 0 then 1 else math.clamp(k * k, 0, 1)
		end
	end)
end

-- Transcendent: a column of light from the sky, rings climbing it, the plant lifted by light.
players.Ascend = function(e, folder, base, scale, _height)
	local col = pick(e.Colors, 1, WHITE)
	local pillar = block(folder, Vector3.new(1, 1, 1), col)
	pillar.Material = Enum.Material.Neon
	local rings = {}
	for i = 1, e.Count do
		table.insert(rings, blockRing(folder, 12, pick(e.Colors, i, WHITE), 0.35 * scale))
	end
	return run(folder, e.Seconds, function(u, t)
		local open = easeOut(u * 4)
		local w = e.Radius * scale * 0.8 * open * (1 - fadeLate(u, 0.6))
		pillar.Size = Vector3.new(math.max(0.05, w), e.Height * scale, math.max(0.05, w))
		pillar.CFrame = CFrame.new(base + UP * e.Height * scale * 0.5)
		pillar.Transparency = 0.55 + fadeLate(u, 0.5) * 0.45
		for i, ring in rings do
			local k = ((t * 0.5 + i / #rings) % 1)
			placeRing(ring, base + UP * (k * e.Height * scale), e.Radius * scale * (1.2 - 0.6 * k), t * 2 * (if i % 2 == 0 then 1 else -1), 0)
			for _, p in ring do
				p.Transparency = math.clamp(k * 0.8 + fadeLate(u, 0.75), 0, 1)
			end
		end
	end)
end

-- Godly: two huge feathered wings unfold behind the plant and beat twice.
players.Wings = function(e, folder, base, scale, height)
	local feathers = {}
	local rows = 3
	for side = -1, 1, 2 do
		for row = 1, rows do
			for f = 1, e.Count do
				local p = block(folder, Vector3.new(0.5, 1.6 - row * 0.3, 0.2) * scale, pick(e.Colors, row, WHITE))
				if row == 1 then
					p.Material = Enum.Material.Neon
				end
				table.insert(feathers, { part = p, side = side, row = row, f = f })
			end
		end
	end
	local mid = base + UP * height * 0.65
	return run(folder, e.Seconds, function(u, _t)
		local cam = Workspace.CurrentCamera
		local face = if cam then CFrame.lookAt(mid, mid - (cam.CFrame.Position - mid) * Vector3.new(1, 0, 1)) else CFrame.new(mid)
		local open = easeOut(u * 3)
		local beat = math.sin(math.clamp(u - 0.25, 0, 0.5) * math.pi * 4) * 0.35 -- two beats after unfolding
		for _, d in feathers do
			local k = d.f / e.Count
			local spread = (0.25 + 1.1 * k) * open + beat * k
			local r = (0.8 + k * e.Radius) * scale * (1 - (d.row - 1) * 0.12)
			local a = spread
			local x = d.side * math.cos(math.pi / 2 - a) * r
			local y = math.sin(math.pi / 2 - a) * r * 0.6 - (d.row - 1) * 0.5 * scale
			d.part.CFrame = face * CFrame.new(x, y, 0.8 * scale + d.row * 0.05) * CFrame.Angles(0, 0, -d.side * (a + 0.2))
			d.part.Transparency = if open <= 0.02 then 1 else fadeLate(u, 0.78 + d.row * 0.04)
		end
	end)
end

-- Omega: every tier at once. Rings in every rarity colour burst out one after another, the
-- colours cycle, and a white core flashes first.
players.Nova = function(e, folder, base, scale, height)
	local cols = {}
	for _, r in e.Tiers or {} do
		table.insert(cols, r)
	end
	local rings = {}
	for _ = 1, e.Count do
		table.insert(rings, blockRing(folder, 20, WHITE, 0.4 * scale))
	end
	local core = block(folder, Vector3.one * scale, WHITE)
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	local mid = base + UP * height * 0.5
	return run(folder, e.Seconds, function(u, t)
		core.CFrame = CFrame.new(mid)
		core.Size = Vector3.one * scale * (0.5 + 3 * math.max(0, 1 - u * 5))
		core.Transparency = math.clamp(u * 5, 0, 1)
		for i, ring in rings do
			local k = easeOut((u - (i - 1) * 0.07) * 2.4)
			local tilt = (i % 3 - 1) * 0.5
			placeRing(ring, mid, e.Radius * scale * (0.2 + k), t * (1 + i * 0.2), tilt)
			for j, p in ring do
				if #cols > 0 then
					p.Color = cols[(i + j + math.floor(t * 6)) % #cols + 1]
				else
					p.Color = Color3.fromHSV((t * 0.5 + j / #ring) % 1, 0.7, 1)
				end
				p.Material = Enum.Material.Neon
				p.Transparency = if k <= 0 then 1 else math.clamp(k * k * 0.6 + fadeLate(u, 0.7), 0, 1)
			end
		end
	end)
end

-- Plays the signature effect for a rarity (no-op for rarities without one).
-- base = the ground under the plant, scale = the plant's size, height = its height.
-- Returns a function that stops it early.
function RevealSignature.play(cfg: any, rarity: string, base: Vector3, scale: number, height: number, parent: Instance?): () -> ()
	local e = cfg.RevealSignatures and cfg.RevealSignatures[rarity]
	local fn = e and players[e.Kind]
	if not fn then
		return function() end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Signature" .. rarity
	folder.Parent = parent or Workspace
	local ok, stop = pcall(fn, e, folder, base, math.max(0.3, scale), math.max(1, height))
	if not ok then
		warn("[RevealSignature] " .. tostring(stop))
		folder:Destroy()
		return function() end
	end
	return stop
end

-- Which rarities have a signature (for tests and the Index)
function RevealSignature.kinds(): { string }
	local list = {}
	for k in players do
		table.insert(list, k)
	end
	table.sort(list)
	return list
end

return RevealSignature
