--!strict
-- HubLife (S22): makes the hub feel alive. Everything here is drawn and moved on
-- this phone only (the server never sees it), and it changes no game result.
--   * windmills on the side terraces, sails turning
--   * two waterfalls off the back cliff, falling white foam blocks and a pool
--   * butterflies over the hub and birds circling high above it
--   * the hub's flower beds bob in the breeze
--   * chevrons on the ground that light up toward the throw spot
--   * the seed monument beside the throw spot: a gold statue of the commonest
--     plant of your best zone (it changes when you reach a new zone)
--   * first join: a 3 second camera swoop from over the valley down to you
-- Numbers: Config.HubLife.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local PlantModels = require(ReplicatedStorage:WaitForChild("PlantModels"))

local H = Config.HubLife
if not (H and H.Enabled) then
	return
end

local me = Players.LocalPlayer
local V3 = Vector3.new
local TAU = math.pi * 2
local FLOOR = 20

local folder = Instance.new("Folder")
folder.Name = "HubLife"
folder.Parent = Workspace

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Plastic
	for _, face in { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do
		(p :: any)[face] = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	end
	p.Parent = parent
	return p
end

-- A group of parts that moves together: each part keeps its offset from `origin`.
type Rig = { parts: { [BasePart]: CFrame } }
local function rig(): Rig
	return { parts = {} }
end
local function add(r: Rig, p: BasePart, origin: CFrame)
	r.parts[p] = origin:ToObjectSpace(p.CFrame)
end
local function move(r: Rig, cf: CFrame)
	for p, rel in r.parts do
		p.CFrame = cf * rel
	end
end

----------------------------------------------------------------------
-- Windmills
----------------------------------------------------------------------
type Mill = { sails: Rig, hub: CFrame, phase: number }
local mills: { Mill } = {}
local function buildWindmill(x: number, z: number, i: number)
	local m = Instance.new("Model")
	m.Name = "Windmill"
	m.Parent = folder
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local hit = Workspace:Raycast(V3(x, 250, z), V3(0, -300, 0), params)
	local ground = if hit then hit.Position.Y else FLOOR
	local h = H.WindmillHeight
	-- face the middle of the hub
	local base = CFrame.lookAt(V3(x, ground, z), V3(0, ground, z))
	local w = 7
	for k = 0, 3 do
		local seg = h / 4
		local width = w - k * 1.1
		part(m, "Tower", V3(width, seg, width), base * CFrame.new(0, seg * (k + 0.5), 0), H.WindmillBody, true)
	end
	part(m, "Door", V3(2.2, 3.4, 0.4), base * CFrame.new(0, 1.7, -w / 2), H.WindmillWood, true)
	for k = 1, 2 do
		part(m, "Window", V3(1.4, 1.4, 0.3), base * CFrame.new(0, h * (0.3 + k * 0.2), -(w - k * 1.1) / 2), Color3.fromRGB(120, 200, 255), false)
	end
	part(m, "Roof", V3(w - 2.6, 2.4, w - 2.6), base * CFrame.new(0, h + 1.2, 0), H.WindmillRoof, true)
	part(m, "RoofTop", V3(w - 4.4, 1.6, w - 4.4), base * CFrame.new(0, h + 3.2, 0), H.WindmillRoof, true)
	local hub = base * CFrame.new(0, h - 1.5, -(w - 3.3) / 2 - 1.2)
	local sails = rig()
	local center = part(m, "SailHub", V3(1.6, 1.6, 1.6), hub, H.WindmillWood, true)
	add(sails, center, hub)
	local L = H.WindmillBlade
	for k = 0, 3 do
		local arm = hub * CFrame.Angles(0, 0, k * math.pi / 2)
		add(sails, part(m, "Arm", V3(0.6, L, 0.5), arm * CFrame.new(0, L / 2, -0.4), H.WindmillWood, false), hub)
		add(sails, part(m, "Sail", V3(2.6, L * 0.72, 0.25), arm * CFrame.new(1.5, L * 0.58, -0.5), H.WindmillSail, true), hub)
	end
	table.insert(mills, { sails = sails, hub = hub, phase = i * 0.7 })
end

----------------------------------------------------------------------
-- Waterfalls
----------------------------------------------------------------------
type Fall = { foam: { { p: BasePart, t: number, x: number } }, top: number, x: number, face: number, bottom: number }
local falls: { Fall } = {}
local function buildWaterfall(x: number)
	local m = Instance.new("Model")
	m.Name = "Waterfall"
	m.Parent = folder
	local face = H.WaterfallFace
	local top = H.WaterfallTop
	local W = H.WaterfallWidth
	local height = top - FLOOR
	-- the water sheet, a little in front of the cliff face
	local sheet = part(m, "Sheet", V3(W, height, 1), CFrame.new(x, FLOOR + height / 2, face + 0.7), H.Water, false)
	sheet.Material = Enum.Material.SmoothPlastic
	sheet.Transparency = 0.1
	part(m, "SheetLight", V3(W * 0.5, height, 0.4), CFrame.new(x - W * 0.15, FLOOR + height / 2, face + 1.3), H.WaterLight, false).Transparency = 0.35
	-- the lip where it pours over the top
	part(m, "Lip", V3(W + 2, 1.2, 6), CFrame.new(x, top + 0.2, face - 2), H.Water, true)
	part(m, "LipFoam", V3(W + 1, 0.8, 1.6), CFrame.new(x, top + 0.6, face + 0.6), Color3.new(1, 1, 1), true)
	-- the pool at the bottom, with a white rim
	local P = H.PoolSize
	part(m, "Pool", V3(P.X, P.Y, P.Z), CFrame.new(x, FLOOR + 0.3, face + P.Z / 2), H.Water, true).Material = Enum.Material.SmoothPlastic
	for _, side in { -1, 1 } do
		part(m, "Rim", V3(1.2, 1.6, P.Z + 1.2), CFrame.new(x + side * (P.X / 2 + 0.6), FLOOR + 0.8, face + P.Z / 2), Color3.fromRGB(205, 200, 190), true)
	end
	part(m, "Rim", V3(P.X + 2.4, 1.6, 1.2), CFrame.new(x, FLOOR + 0.8, face + P.Z + 0.6), Color3.fromRGB(205, 200, 190), true)
	-- splash: soft white squares puffing up where it lands
	local splashAt = part(m, "Splash", V3(W, 0.2, 2), CFrame.new(x, FLOOR + 1, face + 2), Color3.new(1, 1, 1), false)
	splashAt.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = Config.Tex.Square
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), H.WaterLight)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(5, 10)
	e.SpreadAngle = Vector2.new(35, 35)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = V3(0, -14, 0)
	e.Rate = 26
	e.Rotation = NumberRange.new(0, 90)
	e.LightInfluence = 0
	e.Parent = splashAt
	-- falling foam blocks
	local foam = {}
	for k = 1, H.WaterfallFoam do
		local s = 0.9 + (k % 3) * 0.35
		local f = part(m, "Foam", V3(s, s, s), CFrame.new(x, top, face + 1.4), if k % 2 == 0 then Color3.new(1, 1, 1) else H.WaterLight, false)
		table.insert(foam, { p = f, t = k / H.WaterfallFoam, x = (math.random() - 0.5) * (W - 2) })
	end
	table.insert(falls, { foam = foam, top = top, x = x, face = face, bottom = FLOOR + 1 })
end

----------------------------------------------------------------------
-- Butterflies and birds
----------------------------------------------------------------------
type Flyer = { body: BasePart, left: BasePart, right: BasePart, pos: Vector3, target: Vector3, speed: number, flap: number, phase: number, bird: boolean, radius: number, height: number, angle: number }
local flyers: { Flyer } = {}
local function wing(parent: Instance, size: Vector3, color: Color3): Part
	local w = part(parent, "Wing", size, CFrame.new(), color, false)
	w.Material = Enum.Material.SmoothPlastic
	return w
end
local function newButterfly(i: number)
	local A = H.ButterflyArea
	local color = H.ButterflyColors[(i - 1) % #H.ButterflyColors + 1]
	local m = Instance.new("Model")
	m.Name = "Butterfly"
	m.Parent = folder
	local body = part(m, "Body", V3(0.25, 0.25, 0.8), CFrame.new(), Color3.fromRGB(60, 45, 40), false)
	local pos = V3(A[1] + math.random() * (A[2] - A[1]), FLOOR + 3 + math.random() * 4, A[3] + math.random() * (A[4] - A[3]))
	table.insert(flyers, {
		body = body, left = wing(m, V3(0.9, 0.08, 0.8), color), right = wing(m, V3(0.9, 0.08, 0.8), color),
		pos = pos, target = pos, speed = 3 + math.random() * 2, flap = 14, phase = math.random() * 10, bird = false,
		radius = 0, height = 0, angle = 0,
	})
end
local function newBird(i: number)
	local m = Instance.new("Model")
	m.Name = "Bird"
	m.Parent = folder
	local white = Color3.fromRGB(250, 250, 250)
	local body = part(m, "Body", V3(0.9, 0.8, 2), CFrame.new(), white, false)
	table.insert(flyers, {
		body = body, left = wing(m, V3(2.2, 0.15, 0.9), white), right = wing(m, V3(2.2, 0.15, 0.9), white),
		pos = Vector3.zero, target = Vector3.zero, speed = 0.12 + math.random() * 0.08, flap = 5, phase = math.random() * 10, bird = true,
		radius = H.BirdRadius[1] + math.random() * (H.BirdRadius[2] - H.BirdRadius[1]),
		height = H.BirdHeight[1] + math.random() * (H.BirdHeight[2] - H.BirdHeight[1]),
		angle = i / H.Birds * TAU,
	})
end

----------------------------------------------------------------------
-- Chevrons toward the throw spot
----------------------------------------------------------------------
local chevrons: { { BasePart } } = {}
local function buildChevrons()
	local C = H.Chevrons
	for k = 1, C.Count do
		local z = C.StartZ - (k - 1) * C.Gap
		local tip = CFrame.new(C.X, FLOOR + 0.12, z) -- points +Z, toward the throw spot and the valley
		local bars = {}
		for _, side in { -1, 1 } do
			local bar = part(folder, "Chevron", V3(C.Size * 0.32, 0.12, C.Size), tip * CFrame.Angles(0, side * math.rad(45), 0) * CFrame.new(0, 0, C.Size / 2), H.ChevronColor, false)
			bar.Material = Enum.Material.SmoothPlastic
			table.insert(bars, bar)
		end
		table.insert(chevrons, bars)
	end
end

----------------------------------------------------------------------
-- Flower beds bob
----------------------------------------------------------------------
local blooms: { { p: BasePart, rest: CFrame, phase: number } } = {}
local function findBlooms()
	local decor = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("HubDecor")
	if not decor then
		return
	end
	for _, bed in decor:GetChildren() do
		if bed.Name == "FlowerBed" then
			for _, p in bed:GetDescendants() do
				if p:IsA("BasePart") and p.Position.Y > FLOOR + 1.6 and #blooms < 160 then
					table.insert(blooms, { p = p, rest = p.CFrame, phase = p.Position.X * 0.37 + p.Position.Z * 0.21 })
				end
			end
		end
	end
end

----------------------------------------------------------------------
-- The seed monument (your best zone)
----------------------------------------------------------------------
local monument: Model? = nil
local statue: Model? = nil
local statueBand = 0
local plaque: TextLabel? = nil
local function buildPedestal()
	local M = H.Monument
	local m = Instance.new("Model")
	m.Name = "SeedMonument"
	m.Parent = folder
	local at = CFrame.new(M.X, FLOOR, M.Z)
	part(m, "Step", V3(9, 1.2, 9), at * CFrame.new(0, 0.6, 0), M.Stone, true)
	part(m, "Block", V3(6.5, 3, 6.5), at * CFrame.new(0, 2.7, 0), M.Stone, true)
	part(m, "Trim", V3(7, 0.6, 7), at * CFrame.new(0, 4.5, 0), M.Gold, true)
	local sign = part(m, "Plaque", V3(5.6, 1.8, 0.3), at * CFrame.new(0, 2.7, -3.35), Color3.fromRGB(120, 85, 50), false)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.9)
	t.Position = UDim2.fromScale(0.03, 0.05)
	t.TextScaled = true
	t.FontFace = Font.fromEnum(Enum.Font[Config.UI.TextFont])
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = ""
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Config.Colors.TextOutline
	st.Parent = t
	t.Parent = gui
	gui.Parent = sign
	plaque = t
	monument = m
end
local function refreshStatue()
	local best = (me:GetAttribute("BestThrow") :: number?) or 0
	local band = math.max(1, LaunchMath.bandAt(Config.Bands, best))
	if band == statueBand and statue then
		return
	end
	statueBand = band
	if statue then
		statue:Destroy()
		statue = nil
	end
	local def = GameMath.commonestPlant(Config, band)
	local zone = Config.Bands[band]
	if plaque and zone then
		plaque.Text = "BEST ZONE: " .. GameMath.zoneTitle(Config, band)
	end
	if not (def and monument) then
		return
	end
	local ok, m = pcall(PlantModels.build, Config, def, nil, 3, nil, H.Monument.PlantSize)
	if not ok or not m then
		return
	end
	-- a gold statue, with the zone's own colour as a trim
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			p.Color = H.Monument.Gold:Lerp(zone.Label or H.Monument.Gold, if p.Size.Magnitude < 0.8 then 0.55 else 0.12)
			p.Material = Enum.Material.SmoothPlastic
			p.Reflectance = 0.12
			p.CastShadow = true
		elseif p:IsA("Decal") then
			p.Transparency = 0.2
		elseif p:IsA("ParticleEmitter") or p:IsA("Highlight") then
			p:Destroy()
		end
	end
	PlantModels.setEyes(m, true)
	m.Parent = monument
	statue = m
end

----------------------------------------------------------------------
-- First join: camera swoop
----------------------------------------------------------------------
local swooped = false
local function swoop()
	local S = H.Swoop
	if swooped or not S.Enabled or me:GetAttribute("FirstVisit") ~= true then
		return
	end
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not (root and root:IsA("BasePart") and cam) then
		return
	end
	swooped = true
	cam.CameraType = Enum.CameraType.Scriptable
	local start = os.clock()
	local skipped = false
	local tap = UserInputService.InputBegan:Connect(function(input)
		if os.clock() - start < S.SkipAfter then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Keyboard then
			skipped = true
		end
	end)
	local function bezier(a: Vector3, b: Vector3, c: Vector3, k: number): Vector3
		return a:Lerp(b, k):Lerp(b:Lerp(c, k), k)
	end
	while true do
		local k = (os.clock() - start) / S.Seconds
		if k >= 1 or skipped or not root.Parent then
			break
		end
		local e = 1 - (1 - k) ^ 3
		local finish = (root.CFrame * CFrame.new(0, 7, 15)).Position
		local pos = bezier(S.From, S.Over, finish, e)
		local look = bezier(V3(0, FLOOR, -120), V3(0, FLOOR + 4, -40), root.Position + V3(0, 2, 0), e)
		cam.CFrame = CFrame.lookAt(pos, look)
		RunService.RenderStepped:Wait()
	end
	tap:Disconnect()
	cam.CameraType = Enum.CameraType.Custom
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	if root.Parent then
		cam.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0, 7, 15)).Position, root.Position + V3(0, 2, 0))
	end
end
me:GetAttributeChangedSignal("HomeArrival"):Connect(function()
	task.defer(swoop)
end)
me:GetAttributeChangedSignal("FirstVisit"):Connect(function()
	if me:GetAttribute("FirstVisit") == true and (me:GetAttribute("HomeArrival") :: number? or 0) > 0 then
		task.defer(swoop)
	end
end)

----------------------------------------------------------------------
-- Build and animate
----------------------------------------------------------------------
for i, w in H.Windmills do
	buildWindmill(w.X, w.Z, i)
end
for _, f in H.Waterfalls do
	buildWaterfall(f.X)
end
for i = 1, H.Butterflies do
	newButterfly(i)
end
for i = 1, H.Birds do
	newBird(i)
end
buildChevrons()
buildPedestal()
refreshStatue()
me:GetAttributeChangedSignal("BestThrow"):Connect(refreshStatue)
task.delay(3, findBlooms) -- the server's hub decor may still be streaming in

local hubCenter = V3(0, FLOOR, -130)
RunService.Heartbeat:Connect(function(dt)
	local cam = Workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - hubCenter).Magnitude > H.Distance then
		return
	end
	local t = os.clock()
	for _, m in mills do
		move(m.sails, m.hub * CFrame.Angles(0, 0, t * H.WindmillTurn + m.phase))
	end
	for _, f in falls do
		local span = f.top - f.bottom
		for _, b in f.foam do
			b.t = (b.t + dt * H.WaterfallSpeed / span) % 1
			local y = f.top - b.t * span
			b.p.CFrame = CFrame.new(f.x + b.x, y, f.face + 1.5 + b.t * 0.8) * CFrame.Angles(b.t * 3, b.t * 2, 0)
		end
	end
	local A = H.ButterflyArea
	for _, fl in flyers do
		local cf: CFrame
		if fl.bird then
			fl.angle += dt * fl.speed
			local c = H.BirdCenter
			local pos = V3(c.X + math.cos(fl.angle) * fl.radius, fl.height + math.sin(t * 0.5 + fl.phase) * 3, c.Z + math.sin(fl.angle) * fl.radius)
			local ahead = V3(c.X + math.cos(fl.angle + 0.05) * fl.radius, pos.Y, c.Z + math.sin(fl.angle + 0.05) * fl.radius)
			cf = CFrame.lookAt(pos, ahead) * CFrame.Angles(0, 0, -0.25)
		else
			local to = fl.target - fl.pos
			if to.Magnitude < 1 then
				fl.target = V3(math.clamp(fl.pos.X + (math.random() - 0.5) * 30, A[1], A[2]), FLOOR + 2.5 + math.random() * 5, math.clamp(fl.pos.Z + (math.random() - 0.5) * 30, A[3], A[4]))
			else
				fl.pos += to.Unit * math.min(to.Magnitude, fl.speed * dt)
			end
			local bob = math.sin(t * 6 + fl.phase) * 0.35
			local p = fl.pos + V3(0, bob, 0)
			cf = if to.Magnitude > 0.05 then CFrame.lookAt(p, p + V3(to.X, 0, to.Z)) else CFrame.new(p)
		end
		fl.body.CFrame = cf
		local a = math.sin(t * fl.flap + fl.phase) * (if fl.bird then 0.55 else 1.05)
		local half = fl.left.Size.X / 2
		fl.left.CFrame = cf * CFrame.Angles(0, 0, a) * CFrame.new(-half - 0.1, 0, 0)
		fl.right.CFrame = cf * CFrame.Angles(0, 0, -a) * CFrame.new(half + 0.1, 0, 0)
	end
	local C = H.Chevrons
	local lit = math.floor((t / C.Seconds) * C.Count) % C.Count -- runs from the back toward the throw spot
	for k, bars in chevrons do
		local on = (C.Count - k) == lit
		for _, b in bars do
			b.Color = if on then H.ChevronLit else H.ChevronColor
			b.Transparency = if on then 0 else 0.35
		end
	end
	for _, b in blooms do
		if b.p.Parent then
			b.p.CFrame = b.rest * CFrame.new(0, (math.sin(t * 2.2 + b.phase) + 1) * 0.5 * H.FlowerBob, 0) * CFrame.Angles(0, 0, math.sin(t * 1.7 + b.phase) * 0.06)
		end
	end
	if statue then
		local M = H.Monument
		PlantModels.place(statue, CFrame.new(M.X, FLOOR + 4.8, M.Z) * CFrame.Angles(0, t * M.Turn, 0))
	end
end)
