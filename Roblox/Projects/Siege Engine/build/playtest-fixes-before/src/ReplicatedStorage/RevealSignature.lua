--!strict
-- S21: the signature effect each hidden top tier gets at its reveal payoff
-- (Config.RevealSignatures). Presentation only: it is played for the plant the
-- server already rolled, never as a tease.
--   Cosmic     StarSwirl    stars spiral up around the plant
--   Celestial  HaloRings    golden block halos rise and spin
--   Eternal    Petals       rose-gold petals drift down all around
--   Infinite   ColourAura   rings of blocks cycling through the rainbow
--   Secret     GoldShatter  gold shards burst out of the plant and across the screen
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
