--!strict
-- LaunchVisuals: draws the shared slingshot on this screen (M2).
--   * the band stretching back to YOUR hands and snapping forward
--     (everyone uses the same slingshot, so you only ever see your own pull)
--   * the wrecking ball sitting in the pouch, then flying down the valley
--   * the crater, dust, coins and floating cash number when it lands
--   * hides other players while they stand on the launch pad
--   * M4: each ball has its own look and its own landing effect (dust, crack, fire, frost, shockwave)
-- Nothing here decides anything. The server sends "Shot" and "Landed".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local BallModels = require(ReplicatedStorage:WaitForChild("BallModels"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Launch") :: RemoteEvent

local L = Config.Launch
local M = Config.Map
local C = Config.Colors

local map = Workspace:WaitForChild("Map")
local launchArea = map:WaitForChild("Launch")
local me = Players.LocalPlayer

local fx = Instance.new("Folder")
fx.Name = "LaunchFX"
fx.Parent = Workspace

local function now(): number
	return Workspace:GetServerTimeNow()
end

local FONT = Font.fromEnum(Enum.Font.FredokaOne)

----------------------------------------------------------------------
-- Wrecking ball look (client-only model)
----------------------------------------------------------------------
local function smooth(p: BasePart)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

-- M4: each ball's look (spikes, fire, ice, gold bands) comes from BallModels
local function makeBall(index: number): Model
	return BallModels.build(Config, index)
end

local function placeBall(m: Model, pos: Vector3, spin: number)
	BallModels.place(m, CFrame.new(pos) * CFrame.Angles(spin, 0, 0))
end

local function addTrail(m: Model)
	local core = m:FindFirstChild("Core") :: BasePart
	local d = m:GetAttribute("Diameter") :: number
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, d * 0.3, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -d * 0.3, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.35
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.LightEmission = 0
	trail.FaceCamera = true
	trail.Parent = core
end

----------------------------------------------------------------------
-- Slingshot band animation (driven by your own SlingState)
----------------------------------------------------------------------
type Sling = {
	bandL: BasePart,
	bandR: BasePart,
	pouch: BasePart,
	pouchRot: CFrame,
	tipL: Vector3,
	tipR: Vector3,
	rest: Vector3,
	thick: number,
	pos: Vector3,
	vel: Vector3,
	lastState: string,
	loaded: Model?,
	loadedIndex: number,
}

local mySling: Sling? = nil

local function setupSling()
	local sling = launchArea:WaitForChild("Slingshot")
	local base = sling:WaitForChild("Base") :: BasePart
	local bandL = sling:WaitForChild("BandLeft") :: BasePart
	local bandR = sling:WaitForChild("BandRight") :: BasePart
	local pouch = sling:WaitForChild("Pouch") :: BasePart
	local tipL = (base:WaitForChild("TipLeft") :: Attachment).WorldPosition
	local tipR = (base:WaitForChild("TipRight") :: Attachment).WorldPosition
	local rest = (base:WaitForChild("PouchRest") :: Attachment).WorldPosition
	mySling = {
		bandL = bandL,
		bandR = bandR,
		pouch = pouch,
		pouchRot = pouch.CFrame.Rotation,
		tipL = tipL,
		tipR = tipR,
		rest = rest,
		thick = bandL.Size.X,
		pos = rest,
		vel = Vector3.zero,
		lastState = "Idle",
		loaded = nil,
		loadedIndex = 0,
	}
end

task.spawn(setupSling)

local function handsOf(userId: number): Vector3?
	local p = Players:GetPlayerByUserId(userId)
	local char = p and p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return (root.CFrame * CFrame.new(0, 0.6, -1.9)).Position
	end
	return nil
end

local function drawBand(part: BasePart, a: Vector3, b: Vector3, restLen: number, thick: number)
	local len = math.max(0.1, (b - a).Magnitude)
	local t = thick * math.clamp(math.sqrt(restLen / len), 0.5, 1)
	part.Size = Vector3.new(t, t, len)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

local SPRING = 520
local DAMPING = 9

local function updateSling(s: Sling, dt: number, t: number)
	local state = (me:GetAttribute("SlingState") :: string?) or "Idle"
	local userId = me.UserId

	if state == "Pulling" then
		local hands = handsOf(userId)
		if hands then
			-- creak: a tiny tremble while the band is held back
			local tremble = Vector3.new(math.sin(t * 47) * 0.06, math.sin(t * 61) * 0.06, 0)
			s.pos = hands + tremble
			s.vel = Vector3.zero
		end
	else
		-- spring back to rest (overshoots forward on release, then wobbles)
		local steps = math.max(1, math.ceil(dt / (1 / 240)))
		local h = dt / steps
		for _ = 1, steps do
			local acc = (s.rest - s.pos) * SPRING - s.vel * DAMPING
			s.vel += acc * h
			s.pos += s.vel * h
		end
	end
	s.lastState = state

	-- ball sitting in the pouch while pulling back
	if state == "Pulling" then
		local p = Players:GetPlayerByUserId(userId)
		local index = (p and (p:GetAttribute("BallIndex") :: number?)) or 1
		if not s.loaded or s.loadedIndex ~= index then
			if s.loaded then
				s.loaded:Destroy()
			end
			s.loaded = makeBall(index)
			s.loadedIndex = index
			s.loaded.Parent = fx
		end
		local loaded = s.loaded :: Model
		local d = loaded:GetAttribute("Diameter") :: number
		placeBall(loaded, s.pos + Vector3.new(0, d * 0.15, d * 0.5 + 0.3), 0) -- M4: big balls sit just in front of the hands
	elseif s.loaded then
		s.loaded:Destroy()
		s.loaded = nil
		s.loadedIndex = 0
	end

	local restL = (s.rest - s.tipL).Magnitude
	drawBand(s.bandL, s.tipL, s.pos, restL, s.thick)
	drawBand(s.bandR, s.tipR, s.pos, restL, s.thick)
	s.pouch.CFrame = CFrame.new(s.pos) * s.pouchRot
end

----------------------------------------------------------------------
-- Flying balls
----------------------------------------------------------------------
type Flight = { data: any, ball: Model, landed: boolean }
local flights: { [number]: Flight } = {} -- by userId

local function flightPos(data: any, t: number, sling: Sling?): Vector3
	if t < data.flyAt then
		-- band snapping forward: ball rides the pouch
		return if sling then sling.pos else data.from
	end
	local u = LaunchMath.progressAt(L, data.distance, t - data.flyAt)
	return LaunchMath.shotPoint(data.from, data.to, data.apex, u, data.aim)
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

local function crater(pos: Vector3, size: number, band: number)
	local ground = Vector3.new(pos.X, 0, pos.Z)
	local dirt = C.Dirt
	local parts: { BasePart } = {}

	local hole = Instance.new("Part")
	hole.Shape = Enum.PartType.Cylinder
	hole.Size = Vector3.new(0.3, size, size)
	hole.CFrame = CFrame.new(ground + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	hole.Color = dirt:Lerp(Color3.new(1, 1, 1), 0.08)
	smooth(hole)
	hole.Anchored = true
	hole.CanCollide = false
	hole.CanQuery = false
	hole.CanTouch = false
	hole.CastShadow = false
	hole.Parent = fx
	table.insert(parts, hole)

	-- blocky rim of turned-up earth
	local rimCount = 9
	for i = 1, rimCount do
		local a = (i / rimCount) * math.pi * 2 + math.random() * 0.3
		local r = size / 2
		local s = size * (0.14 + math.random() * 0.08)
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(s, s * 0.7, s)
		chunk.CFrame = CFrame.new(ground + Vector3.new(math.cos(a) * r, s * 0.25, math.sin(a) * r)) * CFrame.Angles(0, a, math.rad(math.random(-15, 15)))
		chunk.Color = if i % 2 == 0 then dirt else bandColor(band)
		chunk.TopSurface = Enum.SurfaceType.Studs
		chunk.Anchored = true
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.Parent = fx
		table.insert(parts, chunk)
	end
	fadeAndDestroy(parts, math.max(0, L.CraterSeconds - 1), 1)

	-- flying clods of dirt
	for _ = 1, 6 do
		local s = size * 0.1 + math.random() * 0.6
		local clod = Instance.new("Part")
		clod.Size = Vector3.new(s, s, s)
		clod.CFrame = CFrame.new(ground + Vector3.new(0, s, 0))
		clod.Color = if math.random() < 0.5 then dirt else bandColor(band)
		clod.TopSurface = Enum.SurfaceType.Studs
		clod.CanQuery = false
		clod.CanTouch = false
		clod.Parent = fx
		local a = math.random() * math.pi * 2
		clod.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 22, 35 + math.random() * 15, math.sin(a) * 22)
		clod.AssemblyAngularVelocity = Vector3.new(math.random() * 10, math.random() * 10, math.random() * 10)
		fadeAndDestroy({ clod }, 1.4, 0.6)
	end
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

local function shockRing(pos: Vector3, size: number, color: Color3)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, size * 0.5, size * 0.5)
	ring.CFrame = CFrame.new(pos.X, 0.4, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Transparency = 0.2
	smooth(ring)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = fx
	local tween = TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, size * 3, size * 3),
		Transparency = 1,
	})
	tween:Play()
	task.delay(0.55, function()
		ring:Destroy()
	end)
end

local function coinsPop(pos: Vector3, count: number)
	for _ = 1, count do
		local coin = Instance.new("Part")
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.5, 2.4, 2.4)
		coin.CFrame = CFrame.new(pos.X, 2, pos.Z) * CFrame.Angles(0, math.random() * 6, math.rad(90))
		coin.Color = Color3.fromRGB(255, 205, 50)
		coin.Material = Enum.Material.SmoothPlastic
		coin.CanQuery = false
		coin.CanTouch = false
		coin.Parent = fx
		local a = math.random() * math.pi * 2
		coin.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 12, 45 + math.random() * 15, math.sin(a) * 12)
		coin.AssemblyAngularVelocity = Vector3.new(0, 15, 0)
		fadeAndDestroy({ coin }, 1.3, 0.4)
	end
end

local function cashText(pos: Vector3, text: string, big: boolean)
	local anchor = Instance.new("Part")
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(pos.X, 6, pos.Z)
	anchor.Parent = fx

	local gui = Instance.new("BillboardGui")
	local w = if big then 20 else 14
	gui.Size = UDim2.fromScale(w, w * 0.4)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 2000
	gui.Adornee = anchor
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = Color3.fromRGB(235, 40, 40)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 4
	stroke.Parent = label
	label.Parent = gui

	TweenService:Create(anchor, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = anchor.CFrame + Vector3.new(0, 14, 0) }):Play()
	task.delay(1.1, function()
		local info = TweenInfo.new(0.5)
		TweenService:Create(label, info, { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	end)
	task.delay(1.7, function()
		anchor:Destroy()
	end)
end

-- M4: chunks that fly out and bounce (fire embers, ice shards)
local function fling(pos: Vector3, count: number, size: number, colors: { Color3 }, material: Enum.Material)
	local parts = {}
	for i = 1, count do
		local s = size * (0.08 + math.random() * 0.08)
		local p = Instance.new("Part")
		p.Size = Vector3.new(s, s * (1 + math.random()), s)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.Color = colors[(i % #colors) + 1]
		p.Material = material
		smooth(p)
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = fx
		local a = math.random() * math.pi * 2
		local out = size * (1.2 + math.random() * 1.6)
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * out, size * 2.5 + math.random() * size * 2, math.sin(a) * out)
		p.AssemblyAngularVelocity = Vector3.new(math.random() * 10, math.random() * 10, 0)
		table.insert(parts, p)
	end
	fadeAndDestroy(parts, 1.4, 0.5)
end

-- M4: dark cracks spreading over the ground (Spiked Ball)
local function cracks(ground: Vector3, size: number)
	local parts = {}
	for k = 1, 7 do
		local a = (k / 7) * math.pi * 2 + math.random() * 0.4
		local len = size * (0.6 + math.random() * 0.6)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = Instance.new("Part")
		p.Size = Vector3.new(size * 0.09, 0.2, len)
		p.CFrame = CFrame.lookAt(ground + dir * len / 2 + Vector3.new(0, 0.12, 0), ground + dir * len + Vector3.new(0, 0.12, 0))
		p.Color = Color3.fromRGB(70, 50, 35)
		smooth(p)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = fx
		table.insert(parts, p)
	end
	fadeAndDestroy(parts, 2.5, 0.8)
end

-- M4: each ball's own landing effect (Config.WreckingBalls Impact), on top of the dust
local function ballImpact(def: any, pos: Vector3, size: number, perfect: boolean)
	local ground = Vector3.new(pos.X, 0, pos.Z)
	local kind = def.Impact or "Dust"
	if kind == "BigDust" then
		puff(ground, size * 1.3, Color3.fromRGB(240, 240, 235), 14)
	elseif kind == "Crack" then
		cracks(ground, size)
		puff(ground, size * 1.2, Color3.fromRGB(200, 170, 130), 14)
	elseif kind == "FireBurst" then
		puff(pos, size * 1.2, Color3.fromRGB(255, 140, 40), 22)
		puff(pos, size * 0.8, Color3.fromRGB(255, 225, 80), 14)
		fling(pos, 12, size, { Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 210, 60), Color3.fromRGB(255, 80, 40) }, Enum.Material.SmoothPlastic)
	elseif kind == "FrostShatter" then
		puff(pos, size * 1.3, Color3.fromRGB(225, 245, 255), 22)
		fling(pos, 16, size, { Color3.fromRGB(170, 230, 255), Color3.fromRGB(230, 250, 255), Color3.fromRGB(120, 200, 255) }, Enum.Material.Ice)
	elseif kind == "Shockwave" then
		shockRing(ground, size * 2, Color3.fromRGB(255, 215, 80))
		task.delay(0.15, function()
			shockRing(ground, size * 3, Color3.fromRGB(255, 245, 190))
		end)
		puff(ground, size * 1.5, Color3.fromRGB(255, 230, 160), 26)
	end
end

local function impact(data: any)
	local def = Config.WreckingBalls[data.ball] or Config.WreckingBalls[1]
	local size = L.CraterSize * def.Size * (if data.perfect then 1.4 else 1)
	local pos = data.position
	if data.userId == me.UserId then
		ballImpact(def, pos, size, data.perfect)
	end
	if data.castle then
		-- M3: hit a castle. CastleClient draws the smash or the bounce.
		puff(pos - Vector3.new(0, pos.Y, 0), size, Color3.fromRGB(235, 215, 175), if data.perfect then 24 else 12)
		if data.castle.broken then
			shockRing(pos, size, if data.perfect then L.Perfect.Color else Color3.new(1, 1, 1))
		end
		return
	end
	crater(pos, size, data.band)
	puff(pos, size, Color3.fromRGB(235, 215, 175), if data.perfect then 30 else 16)
	shockRing(pos, size, if data.perfect then L.Perfect.Color else Color3.new(1, 1, 1))
	coinsPop(pos, L.CoinPieces)
	cashText(pos, "+" .. Format.money(data.coins), data.perfect)
end

----------------------------------------------------------------------
-- Events from the server
----------------------------------------------------------------------
remote.OnClientEvent:Connect(function(action: string, data: any)
	if data.userId ~= me.UserId and not L.ShowOtherPlayersShots then
		return
	end
	if action == "Shot" then
		local old = flights[data.userId]
		if old then
			old.ball:Destroy()
		end
		local ball = makeBall(data.ball)
		addTrail(ball)
		ball.Parent = fx
		flights[data.userId] = { data = data, ball = ball, landed = false }
	elseif action == "Landed" then
		local f = flights[data.userId]
		if f then
			f.ball:Destroy()
			flights[data.userId] = nil
		end
		impact(data)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local t = now()
	if mySling then
		updateSling(mySling, dt, t)
	end
	for userId, f in flights do
		local pos = flightPos(f.data, t, if userId == me.UserId then mySling else nil)
		local spin = (t - f.data.flyAt) * 8
		placeBall(f.ball, pos, spin)
	end
end)

----------------------------------------------------------------------
-- Other players on the launch pad are hidden on your screen, so a busy
-- slingshot never looks crowded. They reappear when they step off.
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
		for _, p in Players:GetPlayers() do
			if p ~= me then
				local char = p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local onPad = false
				if root and root:IsA("BasePart") then
					local rel = zone.CFrame:PointToObjectSpace(root.Position)
					local half = zone.Size / 2 + Vector3.new(2, 4, 2)
					onPad = math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
				end
				if onPad then
					setHidden(p, true) -- re-applied each tick so accessories added later are hidden too
				elseif hidden[p] then
					setHidden(p, false)
				end
			end
		end
		task.wait(0.15)
	end
end)
