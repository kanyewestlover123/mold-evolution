--!strict
-- MapBuilder: builds the whole valley from Config.
-- Runs on every server start (see Main), and from the "Rebuild Map" button
-- in the Siege Engine Studio toolbar so you can look around without pressing Play.
-- S1 (Throw Seeds for Plants): no slingshot, the six zones repainted with their
-- own ground, cliff colours and props (sunflowers, berry trees, mesas, palms
-- and waterfalls, snowy pines and ice, lava pools and rivers).
-- Playtest 4 (2026-11-14): the ground rebuilt to match the reference videos.
-- The valley is a stepped canyon (a narrow channel, a middle ledge, a top level),
-- every level checkered, cliff faces with two-tone dirt blocks and stepped grass
-- teeth, props on all three levels, and the hub opened up with low steps.
--
-- Everything goes into Workspace.Map:
--   Map.Ridge        the hub's ground and the low grassy steps around it, invisible edge barriers
--   Map.HubDecor     trees, bushes, flowers and crates around the hub
--   Map.Launch       the ONE shared throw spot (pad + throw line), and the shared Sell stall
--   Map.Plots        Plot1..Plot4 (crank station + UPGRADE banner, Seed Shop, pedestal, pen)
--   Map.Spawn        spawn point at the back of the walkway
--   Map.Leaderboards three boards on the back cliff (empty until M5)
--   Map.Valley       the stepped canyon (channel, middle ledge, top level), lines, zone names, distance signs, props
--   Map.Cliffs       the back cliff, the far end, and the cliff faces between zones
--   Map.Sky          blocky clouds
-- Addendum 1: with streaming on, the hub (Ridge, Launch, Plots, Spawn,
-- Leaderboards) and the zone lines and names are Persistent models, always
-- loaded on every phone. The rest of the valley streams in near the player.

local MapBuilder = {}

-- S11: Blender-authored models (stalls, trees, zone props, trainers, fence posts).
-- Offline test runners have no `game`; they keep the old blocks (worldArt off).
local WorldArt = if game ~= nil then require(game:GetService("ReplicatedStorage"):WaitForChild("WorldArt")) else nil
local worldArt: any -- Config.WorldArt, set in Build(); nil/Enabled=false keeps the old blocks

type Opts = {
	studs: (boolean | string)?,
	material: Enum.Material?,
	transparency: number?,
	collide: boolean?,
	shadow: boolean?,
	shape: Enum.PartType?,
}

-- Filled in by Build()
local M: any
local C: any
local Fmt: any
local balls: { any } = {}
local stations: { any } = {}
local seedStandCfg: any -- Config.SeedStands (S5)
local configArt: any -- visual tuning only
local boardNameSize: number

local ridgeDepth = 0 -- worked out in Build() from the plot layout

local V3 = Vector3.new

----------------------------------------------------------------------
-- Small deterministic random number generator (same Seed = same map)
----------------------------------------------------------------------
local rngState = 1
local function seed(n: number)
	rngState = (math.floor(math.abs(n)) % 2147483646) + 1
end
local function rand(): number
	rngState = (rngState * 16807) % 2147483647
	return rngState / 2147483647
end
local function randRange(a: number, b: number): number
	return a + (b - a) * rand()
end
local function randInt(a: number, b: number): number
	return math.min(b, a + math.floor(rand() * (b - a + 1)))
end

----------------------------------------------------------------------
-- Part helpers
----------------------------------------------------------------------
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

-- S11: a stable 0..1 number from a position, so authored props turn and vary
-- without changing the map's random sequence.
local function hash01(v: Vector3, salt: number): number
	local x = math.sin(v.X * 12.9898 + v.Z * 78.233 + salt * 37.719) * 43758.5453
	return x - math.floor(x)
end

local function authored(parent: Instance, name: string, ground: Vector3, scale: number): Model?
	if not (worldArt and worldArt.Enabled) then
		return nil
	end
	local jitter = worldArt.ScaleJitter
	local k = scale * (1 - jitter + 2 * jitter * hash01(ground, 1))
	local yaw = if worldArt.TurnProps then hash01(ground, 2) * math.pi * 2 else 0
	return WorldArt.model(parent, name, CFrame.new(ground) * CFrame.Angles(0, yaw, 0), k, nil, C)
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, opts: Opts?): Part
	local o: Opts = opts or {}
	local p = Instance.new("Part")
	local anyP: any = p
	p.Name = name
	p.Anchored = true
	if o.shape then
		p.Shape = o.shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = o.material or Enum.Material.Plastic
	for _, face in FACES do
		anyP[face] = Enum.SurfaceType.Smooth
	end
	if o.studs == "top" then
		p.TopSurface = Enum.SurfaceType.Studs
	elseif o.studs then
		for _, face in FACES do
			anyP[face] = Enum.SurfaceType.Studs
		end
	end
	if o.transparency then
		p.Transparency = o.transparency
	end
	if o.collide == false then
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
	end
	if o.shadow == false then
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

-- Axis-aligned box between two corners
local function boxAt(parent: Instance, name: string, a: Vector3, b: Vector3, color: Color3, opts: Opts?): Part
	local lo = V3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
	local hi = V3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
	return block(parent, name, hi - lo, CFrame.new((lo + hi) / 2), color, opts)
end


-- Flat disc lying on the ground (cylinder turned upright)
local function disc(parent: Instance, name: string, center: Vector3, diameter: number, height: number, color: Color3, opts: Opts?): Part
	local o: Opts = opts or {}
	o.shape = Enum.PartType.Cylinder
	return block(parent, name, V3(height, diameter, diameter), CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)), color, o)
end

-- Invisible, non-colliding marker part (for labels and for later milestones)
local function marker(parent: Instance, name: string, cf: CFrame, size: Vector3?): Part
	return block(parent, name, size or V3(1, 1, 1), cf, Color3.new(1, 1, 1), { transparency = 1, collide = false, shadow = false })
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Addendum 1: a model that streaming always keeps loaded on every phone
-- (the hub, the zone lines and names). Everything else streams in near the player.
local function persistentModel(parent: Instance, name: string): Model
	local m = model(parent, name)
	local anyM: any = m
	anyM.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return m
end

local function chunkyFont(): Font
	return Font.fromEnum(Enum.Font.FredokaOne)
end

-- Floating text that always faces the camera. Size is in studs.
local function billboard(adornee: BasePart, name: string, text: string, w: number, h: number, offsetY: number, color: Color3, maxDistance: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromScale(w, h)
	gui.StudsOffsetWorldSpace = V3(0, offsetY, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance
	gui.Adornee = adornee

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = chunkyFont()
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.TextOutline
	stroke.Thickness = 3
	stroke.Parent = label

	label.Parent = gui
	gui.Parent = adornee
	return gui
end

-- Text painted on one face of a part
local function surfaceText(part: BasePart, face: Enum.NormalId, text: string, color: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, 0.8)
	label.Position = UDim2.fromScale(0.04, 0.1)
	label.FontFace = chunkyFont()
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.TextOutline
	stroke.Thickness = 4
	stroke.Parent = label

	label.Parent = gui
	gui.Parent = part
	return label
end

-- Checkerboard of tiles. colorAt(ix, iz, centerZ) picks each tile's colour.
local function checker(parent: Instance, x0: number, x1: number, z0: number, z1: number, yTop: number, tile: number, colorAt: (number, number, number) -> Color3)
	local nx = math.ceil((x1 - x0) / tile - 1e-6)
	local nz = math.ceil((z1 - z0) / tile - 1e-6)
	for ix = 0, nx - 1 do
		local ax = x0 + ix * tile
		local bx = math.min(ax + tile, x1)
		for iz = 0, nz - 1 do
			local az = z0 + iz * tile
			local bz = math.min(az + tile, z1)
			boxAt(parent, "Tile", V3(ax, yTop - 1, az), V3(bx, yTop, bz), colorAt(ix, iz, (az + bz) / 2), { studs = "top" })
		end
	end
end

-- Wooden fence from a to b (both at ground height)
local function fence(parent: Instance, a: Vector3, b: Vector3)
	local dir = b - a
	local len = dir.Magnitude
	if len < 1 then
		return
	end
	local posts = math.max(1, math.floor(len / 8 + 0.5))
	for i = 0, posts do
		local p = a + dir * (i / posts)
		if worldArt and worldArt.Enabled then
			WorldArt.add(parent, "FencePost", CFrame.lookAt(p, p + dir), 1, nil, C)
		else
			block(parent, "Post", V3(1.4, 5.5, 1.4), CFrame.new(p + V3(0, 2.75, 0)), C.WoodDark, { studs = true })
		end
	end
	local cf = CFrame.lookAt((a + b) / 2, b)
	for _, h in { 1.8, 3.8 } do
		block(parent, "Rail", V3(0.7, 1, len), cf + V3(0, h, 0), C.FenceWood, { studs = true, shadow = false })
	end
end

----------------------------------------------------------------------
-- Decorations
----------------------------------------------------------------------
local function tree(parent: Instance, ground: Vector3, scale: number)
	if authored(parent, "Tree", ground, scale) then
		return
	end
	local m = model(parent, "Tree")
	local s = scale
	block(m, "Trunk", V3(3, 10, 3) * s, CFrame.new(ground + V3(0, 5, 0) * s), C.Trunk, { studs = true })
	block(m, "Leaves", V3(12, 7, 12) * s, CFrame.new(ground + V3(0, 12.5, 0) * s), C.Leaves, { studs = true })
	block(m, "LeavesTop", V3(7, 5, 7) * s, CFrame.new(ground + V3(1, 18, -1) * s), C.LeavesDark, { studs = true })
end

local function pine(parent: Instance, ground: Vector3)
	local m = model(parent, "Pine")
	block(m, "Trunk", V3(3, 5, 3), CFrame.new(ground + V3(0, 2.5, 0)), C.Trunk, { studs = true })
	local widths = { 13, 10, 7, 4 }
	for i, w in widths do
		local y = 5 + (i - 1) * 4
		block(m, "Layer", V3(w, 4, w), CFrame.new(ground + V3(0, y + 2, 0)), Color3.fromRGB(60, 170, 90), { studs = true })
		block(m, "Snow", V3(w - 1, 1, w - 1), CFrame.new(ground + V3(0, y + 4.5, 0)), Color3.fromRGB(250, 252, 255), { studs = "top" })
	end
end

local function cactus(parent: Instance, ground: Vector3)
	local m = model(parent, "Cactus")
	local green = Color3.fromRGB(70, 185, 80)
	block(m, "Body", V3(3, 13, 3), CFrame.new(ground + V3(0, 6.5, 0)), green, { studs = true })
	block(m, "ArmL", V3(3, 2, 2), CFrame.new(ground + V3(-2.5, 6, 0)), green, { studs = true })
	block(m, "ArmLUp", V3(2, 5, 2), CFrame.new(ground + V3(-4, 8.5, 0)), green, { studs = true })
	block(m, "ArmR", V3(3, 2, 2), CFrame.new(ground + V3(2.5, 8, 0)), green, { studs = true })
	block(m, "ArmRUp", V3(2, 4, 2), CFrame.new(ground + V3(4, 10, 0)), green, { studs = true })
end

local function rock(parent: Instance, ground: Vector3)
	local m = model(parent, "LavaRock")
	local c1 = Color3.fromRGB(150, 125, 140)
	local c2 = Color3.fromRGB(130, 108, 122)
	block(m, "Rock", V3(9, 6, 8), CFrame.new(ground + V3(0, 3, 0)) * CFrame.Angles(0, math.rad(randRange(0, 40)), 0), c1, { studs = true })
	block(m, "RockTop", V3(5, 5, 5), CFrame.new(ground + V3(1, 7.5, 0)) * CFrame.Angles(0, math.rad(randRange(0, 40)), 0), c2, { studs = true })
	block(m, "Lava", V3(2.4, 1, 2.4), CFrame.new(ground + V3(1, 10.5, 0)), Color3.fromRGB(255, 160, 40), {})
	block(m, "LavaDrip", V3(1.2, 6, 1.2), CFrame.new(ground + V3(3.6, 6, 0)), Color3.fromRGB(255, 120, 40), {})
end

----------------------------------------------------------------------
-- S1: zone props for Throw Seeds for Plants
----------------------------------------------------------------------
local function sunflower(parent: Instance, ground: Vector3)
	local m = model(parent, "Sunflowers")
	for k = 1, 3 do
		local g = ground + V3((k - 2) * 3.4, 0, randRange(-1.5, 1.5))
		local h = randRange(8, 12)
		block(m, "Stem", V3(1, h, 1), CFrame.new(g + V3(0, h / 2, 0)), Color3.fromRGB(80, 180, 50), { studs = true })
		block(m, "Leaf", V3(3, 0.6, 1.4), CFrame.new(g + V3(1.4, h * 0.45, 0)) * CFrame.Angles(0, 0, math.rad(-20)), Color3.fromRGB(95, 200, 60), { studs = "top" })
		-- the head faces back toward the throw spot (-Z)
		local head = CFrame.new(g + V3(0, h + 1.6, 0))
		block(m, "Petals", V3(5.2, 5.2, 0.8), head, Color3.fromRGB(255, 215, 40), { studs = true })
		block(m, "PetalsX", V3(6.6, 2.6, 0.7), head * CFrame.new(0, 0, 0.1), Color3.fromRGB(255, 195, 30), { studs = true })
		block(m, "PetalsY", V3(2.6, 6.6, 0.7), head * CFrame.new(0, 0, 0.1), Color3.fromRGB(255, 195, 30), { studs = true })
		block(m, "Seeds", V3(2.8, 2.8, 1), head * CFrame.new(0, 0, -0.3), Color3.fromRGB(120, 75, 40), { studs = true })
	end
end

local function flowerBed(parent: Instance, ground: Vector3)
	local m = model(parent, "FlowerBed")
	block(m, "Bed", V3(10, 1, 7), CFrame.new(ground + V3(0, 0.5, 0)), Color3.fromRGB(120, 210, 60), { studs = "top" })
	local colors = { Color3.fromRGB(255, 110, 170), Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 220, 60) }
	for k = 1, 9 do
		local at = ground + V3(randRange(-4, 4), 0, randRange(-2.8, 2.8))
		block(m, "Stalk", V3(0.4, 1.6, 0.4), CFrame.new(at + V3(0, 1.8, 0)), Color3.fromRGB(80, 170, 50), {})
		block(m, "Flower", V3(1.4, 1, 1.4), CFrame.new(at + V3(0, 3, 0)), colors[(k % #colors) + 1], { studs = "top" })
	end
end

local function fenceBit(parent: Instance, ground: Vector3)
	local m = model(parent, "FenceBit")
	fence(m, ground + V3(0, 0, -8), ground + V3(0, 0, 8))
end

local function tallTree(parent: Instance, ground: Vector3)
	local m = model(parent, "TallTree")
	local s = randRange(0.95, 1.25)
	block(m, "Trunk", V3(3, 18, 3) * s, CFrame.new(ground + V3(0, 9, 0) * s), C.Trunk, { studs = true })
	block(m, "Leaves", V3(13, 9, 13) * s, CFrame.new(ground + V3(0, 21, 0) * s), Color3.fromRGB(75, 190, 60), { studs = true })
	block(m, "LeavesMid", V3(10, 6, 10) * s, CFrame.new(ground + V3(-1, 28, 1) * s), Color3.fromRGB(60, 175, 55), { studs = true })
	block(m, "LeavesTop", V3(6, 4, 6) * s, CFrame.new(ground + V3(0.5, 33, -0.5) * s), Color3.fromRGB(90, 205, 70), { studs = true })
	-- a few berries hanging in the leaves
	for _, at in { V3(-5, 18, -6.6), V3(4, 22, -6.6), V3(6.6, 19, 2), V3(-2, 25, -5.1) } do
		block(m, "Berry", V3(1.6, 1.6, 1.6), CFrame.new(ground + at * s), Color3.fromRGB(90, 120, 255), { studs = "top" })
	end
end

local function berryBush(parent: Instance, ground: Vector3)
	local m = model(parent, "BerryBush")
	block(m, "Bush", V3(8, 5, 7), CFrame.new(ground + V3(0, 2.5, 0)), Color3.fromRGB(70, 185, 60), { studs = true })
	block(m, "BushTop", V3(5, 3, 5), CFrame.new(ground + V3(0.5, 6.5, 0)), Color3.fromRGB(85, 200, 70), { studs = true })
	local berry = if rand() < 0.5 then Color3.fromRGB(235, 50, 80) else Color3.fromRGB(80, 110, 255)
	for _, at in { V3(-2.5, 3, -3.6), V3(1.5, 4, -3.6), V3(3.6, 2.5, 1), V3(-3.6, 3.5, 0.5), V3(0, 8.1, -1) } do
		block(m, "Berry", V3(1.2, 1.2, 1.2), CFrame.new(ground + at), berry, { studs = "top" })
	end
end

local function mesa(parent: Instance, ground: Vector3)
	local m = model(parent, "Mesa")
	local s = randRange(0.8, 1.2)
	local colors = { Color3.fromRGB(230, 125, 70), Color3.fromRGB(250, 165, 95), Color3.fromRGB(215, 105, 60), Color3.fromRGB(245, 150, 80) }
	local layers = { V3(18, 6, 14), V3(16, 6, 12), V3(14, 6, 11), V3(14, 3, 11) }
	local y = 0
	for i, size in layers do
		local sz = size * s
		block(m, "Layer", sz, CFrame.new(ground + V3(0, y + sz.Y / 2, 0)), colors[i], { studs = true })
		y += sz.Y
	end
end

local function palm(parent: Instance, ground: Vector3)
	local m = model(parent, "Palm")
	local lean = if rand() < 0.5 then -1 else 1
	local trunk = Color3.fromRGB(190, 140, 80)
	local top = ground
	for k = 0, 5 do
		local at = ground + V3(lean * k * k * 0.18, 1.6 + k * 3, 0)
		block(m, "Trunk", V3(2.2, 3.2, 2.2), CFrame.new(at), if k % 2 == 0 then trunk else trunk:Lerp(Color3.new(0, 0, 0), 0.12), { studs = true })
		top = at
	end
	top += V3(0, 2, 0)
	local leaf = Color3.fromRGB(70, 200, 80)
	for k = 0, 4 do
		local a = math.rad(k * 72 + randRange(-10, 10))
		local cf = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -4.5) * CFrame.Angles(math.rad(-18), 0, 0)
		block(m, "Leaf", V3(2.6, 0.8, 9), cf, if k % 2 == 0 then leaf else leaf:Lerp(Color3.new(1, 1, 1), 0.12), { studs = "top" })
	end
	for _, off in { V3(1, -1.4, 0.6), V3(-0.8, -1.4, -0.8), V3(0.2, -1.6, 1.1) } do
		block(m, "Coconut", V3(1.4, 1.4, 1.4), CFrame.new(top + off), Color3.fromRGB(140, 95, 55), { studs = true })
	end
end

local function jungleTree(parent: Instance, ground: Vector3)
	local m = model(parent, "JungleTree")
	block(m, "Trunk", V3(4, 16, 4), CFrame.new(ground + V3(0, 8, 0)), C.Trunk, { studs = true })
	block(m, "Leaves", V3(15, 6, 15), CFrame.new(ground + V3(0, 18, 0)), Color3.fromRGB(40, 175, 85), { studs = true })
	block(m, "LeavesTop", V3(9, 4, 9), CFrame.new(ground + V3(1, 23, -1)), Color3.fromRGB(60, 200, 100), { studs = true })
	-- vines hanging from the leaves, with a flower here and there
	for _, at in { V3(-6, 0, -6), V3(5, 0, -6.5), V3(6.5, 0, 3), V3(-6.5, 0, 4) } do
		local len = randRange(5, 9)
		block(m, "Vine", V3(0.6, len, 0.6), CFrame.new(ground + at + V3(0, 15 - len / 2, 0)), Color3.fromRGB(70, 160, 60), {})
		if rand() < 0.6 then
			block(m, "Bloom", V3(1.4, 1.4, 1.4), CFrame.new(ground + at + V3(0, 15 - len, 0)), Color3.fromRGB(255, 90, 160), { studs = "top" })
		end
	end
end

local function iceSpike(parent: Instance, ground: Vector3)
	local m = model(parent, "IceSpikes")
	local colors = { Color3.fromRGB(170, 225, 255), Color3.fromRGB(210, 240, 255), Color3.fromRGB(140, 205, 250) }
	for k = 1, 3 do
		local h = randRange(7, 15)
		local at = ground + V3((k - 2) * 3, h / 2 - 0.5, randRange(-2, 2))
		block(m, "Spike", V3(2.4, h, 2.4), CFrame.new(at) * CFrame.Angles(math.rad(randRange(-10, 10)), math.rad(45), math.rad(randRange(-12, 12))), colors[k], { material = Enum.Material.Ice })
	end
	block(m, "Snow", V3(9, 1, 6), CFrame.new(ground + V3(0, 0.5, 0)), Color3.fromRGB(250, 252, 255), { studs = "top" })
end

local function lavaPool(parent: Instance, ground: Vector3)
	local m = model(parent, "LavaPool")
	disc(m, "Lava", ground + V3(0, 0.25, 0), 12, 0.5, Color3.fromRGB(255, 130, 40), { material = Enum.Material.SmoothPlastic, collide = false, shadow = false })
	disc(m, "LavaHot", ground + V3(0, 0.35, 0), 6, 0.5, Color3.fromRGB(255, 205, 60), { material = Enum.Material.SmoothPlastic, collide = false, shadow = false })
	for k = 1, 7 do
		local a = k / 7 * math.pi * 2 + randRange(0, 0.4)
		local s = randRange(2, 3.4)
		block(m, "Rim", V3(s, s * 0.8, s), CFrame.new(ground + V3(math.cos(a) * 6.6, s * 0.4, math.sin(a) * 6.6)) * CFrame.Angles(0, a, 0), Color3.fromRGB(150, 125, 140), { studs = true })
	end
	block(m, "Bubble", V3(1.4, 1.4, 1.4), CFrame.new(ground + V3(1.5, 0.9, -1)), Color3.fromRGB(255, 230, 120), {})
end

-- (parent, ground spot) -> builds one prop
local PROPS: { [string]: (Instance, Vector3) -> () } = {
	Sunflower = sunflower,
	FlowerBed = flowerBed,
	FenceBit = fenceBit,
	TallTree = tallTree,
	BerryBush = berryBush,
	Cactus = cactus,
	Mesa = mesa,
	Palm = palm,
	JungleTree = jungleTree,
	Pine = pine,
	IceSpike = iceSpike,
	LavaRock = rock,
	LavaPool = lavaPool,
	Tree = function(p, g)
		tree(p, g, 1)
	end,
}

-- S11: zone props come from the Blender models when Config.WorldArt is on.
do
	local AUTHORED = {
		Sunflower = "Sunflowers", FlowerBed = "FlowerBed", TallTree = "TallTree", BerryBush = "BerryBush",
		Cactus = "Cactus", Mesa = "Mesa", Palm = "Palm", JungleTree = "JungleTree", Pine = "Pine",
		IceSpike = "IceSpikes", LavaRock = "LavaRock", Tree = "Tree",
	}
	for key, art in AUTHORED do
		local old = PROPS[key]
		PROPS[key] = function(parent: Instance, ground: Vector3)
			if not authored(parent, art, ground, 1) then
				old(parent, ground)
			end
		end
	end
end

local function cloudCluster(parent: Instance, center: Vector3, scale: number, collide: boolean)
	local m = model(parent, "Cloud")
	local opts: Opts = { shadow = false }
	if not collide then
		opts.collide = false
	end
	block(m, "Puff", V3(24, 7, 14) * scale, CFrame.new(center), C.Cloud, opts)
	local extra = randInt(2, 4)
	for _ = 1, extra do
		local off = V3(randRange(-9, 9), randRange(1, 5), randRange(-4, 4)) * scale
		local size = V3(randRange(8, 14), randRange(4, 7), randRange(8, 12)) * scale
		block(m, "Puff", size, CFrame.new(center + off), C.Cloud, opts)
	end
end


----------------------------------------------------------------------
-- Terrain kit (playtest 4, 2026-11-14): stepped terraces like the reference.
-- Every piece of ground is a "level": a dirt body with a checkered grass top.
-- Where one level is higher than the next, the cliff face between them gets
-- two-tone dirt blocks and stepped grass teeth hanging over the edge.
----------------------------------------------------------------------
type Look = { top: Color3, topAlt: Color3, dirt: Color3, dirtAlt: Color3 }
-- x = how far out from the middle this level reaches, y = its height
type Level = { x: number, y: number, a: Color3, b: Color3, tile: number, look: Look }
type Section = { z0: number, z1: number, levels: { Level }, chunk: number?, plain: boolean? } -- S17: plain = placeholder zone (big pieces, no cliff detail)

local BODY_BOTTOM = -4

local function darker(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

local function makeLook(top: Color3, dirt: Color3): Look
	return { top = top, topAlt = darker(top, M.CheckerShade), dirt = dirt, dirtAlt = darker(dirt, M.DirtShade) }
end

-- Checkered ground: one slab in colour a, with thin tiles of colour b laid on
-- every other square (half the parts of a tile-by-tile checker). The tiles
-- can't be bumped into, so nothing trips on them.
local function checkerGround(parent: Instance, x0: number, x1: number, z0: number, z1: number, yTop: number, tile: number, a: Color3, b: Color3)
	boxAt(parent, "Ground", V3(x0, yTop - 2, z0), V3(x1, yTop, z1), a, { studs = "top" })
	for ix = math.floor(x0 / tile + 1e-6), math.ceil(x1 / tile - 1e-6) - 1 do
		local ax, bx = math.max(x0, ix * tile), math.min(x1, (ix + 1) * tile)
		if bx - ax >= 0.5 then
			for iz = math.floor(z0 / tile + 1e-6), math.ceil(z1 / tile - 1e-6) - 1 do
				if (ix + iz) % 2 == 0 then
					local az, bz = math.max(z0, iz * tile), math.min(z1, (iz + 1) * tile)
					if bz - az >= 0.5 then
						boxAt(parent, "Tile", V3(ax, yTop - 0.1, az), V3(bx, yTop + 0.06, bz), b, { studs = "top", collide = false, shadow = false })
					end
				end
			end
		end
	end
end

-- One cliff face. axis "X": the face is the wall at x = at, running a0..a1 along Z.
-- axis "Z": the wall at z = at, running a0..a1 along X. y0..y1 = bottom and top.
-- dir = which way it faces (+1 or -1 along the axis).
local function cliffFace(parent: Instance, axis: string, at: number, a0: number, a1: number, y0: number, y1: number, dir: number, look: Look)
	if y1 - y0 < 1 or a1 - a0 < 1 then
		return
	end
	local function slab(name: string, lo: number, hi: number, yl: number, yh: number, proud: number, color: Color3)
		local p0, p1 = at - dir * 0.2, at + dir * proud
		if axis == "X" then
			boxAt(parent, name, V3(p0, yl, lo), V3(p1, yh, hi), color, { studs = true, collide = false, shadow = false })
		else
			boxAt(parent, name, V3(lo, yl, p0), V3(hi, yh, p1), color, { studs = true, collide = false, shadow = false })
		end
	end
	-- two-tone dirt blocks (every other block is a shade darker)
	local dirtTop = y1 - 2
	local size = M.DirtBlock
	if dirtTop - y0 >= 2 then
		local rows = math.max(1, math.floor((dirtTop - y0) / size + 0.5))
		local rowH = (dirtTop - y0) / rows
		for i = math.floor(a0 / size + 1e-6), math.ceil(a1 / size - 1e-6) - 1 do
			local lo, hi = math.max(a0, i * size), math.min(a1, (i + 1) * size)
			if hi - lo >= 0.5 then
				for j = 0, rows - 1 do
					if (i + j) % 2 == 0 then
						slab("DirtBlock", lo, hi, y0 + j * rowH, y0 + (j + 1) * rowH, 0.2, look.dirtAlt)
					end
				end
			end
		end
	end
	-- stepped grass teeth hanging down from the top edge
	local u = M.ToothUnit
	local maxSteps = math.min(M.ToothMaxSteps, math.floor((y1 - y0 - 3) / u))
	if maxSteps < 1 then
		return
	end
	local a = a0
	local n = 0
	while a < a1 - u * 0.5 do
		local steps = randInt(1, maxSteps)
		local len = (2 * steps - 1 + randInt(0, 2)) * u
		for k = 1, steps do
			local lo = a + (k - 1) * u
			local hi = math.min(a + len - (k - 1) * u, a1)
			if hi - lo >= 1 then
				slab("GrassTooth", lo, hi, y1 - 2 - k * u, y1 - 2 - (k - 1) * u, 0.5, if (n + k) % 2 == 0 then look.top else look.topAlt)
			end
		end
		n += 1
		a += len + randInt(0, 1) * u
	end
end

-- Builds a stretch of terraces (cut into chunks so streaming can load it bit by bit).
local function buildSection(parent: Instance, s: Section)
	local chunk = s.chunk or M.TerrainChunk
	local z = s.z0
	while z < s.z1 - 0.01 do
		local zn = math.min(z + chunk, s.z1)
		if s.z1 - zn < chunk * 0.3 then
			zn = s.z1
		end
		local prevX, prevY = 0, 0
		for k, lv in s.levels do
			if k == 1 then
				boxAt(parent, "Dirt", V3(-lv.x, BODY_BOTTOM, z), V3(lv.x, lv.y - 2, zn), lv.look.dirt, { studs = true })
				checkerGround(parent, -lv.x, lv.x, z, zn, lv.y, lv.tile, lv.a, lv.b)
			elseif lv.x - prevX >= 1 then
				for _, side in { -1, 1 } do
					local xa, xb = side * prevX, side * lv.x
					boxAt(parent, "Dirt", V3(xa, BODY_BOTTOM, z), V3(xb, lv.y - 2, zn), lv.look.dirt, { studs = true })
					checkerGround(parent, math.min(xa, xb), math.max(xa, xb), z, zn, lv.y, lv.tile, lv.a, lv.b)
					if not s.plain then
						cliffFace(parent, "X", xa, z, zn, prevY, lv.y, -side, lv.look)
					end
				end
			end
			prevX, prevY = lv.x, lv.y
		end
		z = zn
	end
end

local function levelAt(s: Section, x: number): Level
	for _, lv in s.levels do
		if x < lv.x then
			return lv
		end
	end
	return s.levels[#s.levels]
end

-- The cliff faces where section A (before z) meets section B (after z).
local function buildTransition(parent: Instance, z: number, A: Section, B: Section)
	local cuts = { 0 }
	for _, s in { A, B } do
		for _, lv in s.levels do
			table.insert(cuts, lv.x)
		end
	end
	table.sort(cuts)
	for i = 1, #cuts - 1 do
		local xa, xb = cuts[i], cuts[i + 1]
		if xb - xa > 0.5 then
			local la, lb = levelAt(A, (xa + xb) / 2), levelAt(B, (xa + xb) / 2)
			for _, side in { -1, 1 } do
				local lo, hi = math.min(side * xa, side * xb), math.max(side * xa, side * xb)
				if la.y > lb.y + 0.5 then
					cliffFace(parent, "Z", z, lo, hi, lb.y, la.y, 1, la.look)
				elseif lb.y > la.y + 0.5 then
					cliffFace(parent, "Z", z, lo, hi, la.y, lb.y, -1, lb.look)
				end
			end
		end
	end
end

local function bandAt(bands: { any }, z: number): any
	local current = bands[1]
	for _, b in bands do
		if z >= b.Start then
			current = b
		end
	end
	return current
end

-- How wide a zone's bottom channel and middle ledge are (each zone can override the usual sizes).
local function channelHalf(band: any): number
	return band.ChannelHalf or M.ChannelHalf
end
local function ledgeOuter(band: any): number
	return channelHalf(band) + (band.LedgeWidth or M.LedgeWidth)
end

----------------------------------------------------------------------
-- Plot pieces
----------------------------------------------------------------------
-- Market stall. facing = direction the counter faces. awning = stripe colour (white is the other stripe).
local function stall(parent: Instance, name: string, title: string, ground: Vector3, facing: Vector3, s: number, awning: Color3): Model
	local m = model(parent, name)
	local h = s / 2
	local root = CFrame.lookAt(ground, ground + facing) -- local -Z = front
	if worldArt and worldArt.Enabled then
		-- S11: Blender stall (authored at 12 studs). Keeps Floor, CounterTop and Sign.
		local across = s / 12
		local up = math.max(across, worldArt.StallMinHeight)
		local art = if name == "SellStall" then "SellStall" else "SeedShopStall"
		WorldArt.add(m, art, root, V3(across, up, across), { Awning = awning, AwningB = C.AwningB }, C)
		surfaceText(m:FindFirstChild("Sign") :: BasePart, Enum.NormalId.Front, title, C.TextWhite)
		m.PrimaryPart = m:FindFirstChild("Floor") :: BasePart
		return m
	end
	local function at(x: number, y: number, z: number): CFrame
		return root * CFrame.new(x, y, z)
	end

	-- playtest 4: a smaller stall is lower too (k = 1 at the old size 12), but
	-- never so low that you bump your head on the awning
	local k = math.clamp(s / 12, 0.72, 1)
	block(m, "Floor", V3(s, 0.6, s), at(0, 0.3, 0), C.WoodDark, { studs = "top" })
	for _, px in { -h + 0.6, h - 0.6 } do
		block(m, "PostFront", V3(1.2, 9 * k, 1.2), at(px, 4.5 * k, -h + 0.6), C.Wood, { studs = true })
		block(m, "PostBack", V3(1.2, 11.5 * k, 1.2), at(px, 5.75 * k, h - 0.6), C.Wood, { studs = true })
	end
	block(m, "Counter", V3(s - 2.4, 3 * k, 1.6), at(0, 0.6 + 1.5 * k, -h + 1.4), C.Wood, { studs = true })
	block(m, "CounterTop", V3(s - 1.6, 0.5, 2.4), at(0, 0.85 + 3 * k, -h + 1.4), C.WoodDark, { studs = "top" })
	block(m, "BackWall", V3(s - 2.4, 8 * k, 1), at(0, 0.6 + 4 * k, h - 0.6), C.Wood, { studs = true })

	-- blue and white striped awning, sloping down to the front
	local slats = 8
	local width = s + 2
	local slatW = width / slats
	for i = 0, slats - 1 do
		local x = -width / 2 + slatW * (i + 0.5)
		local color = if i % 2 == 0 then awning else C.AwningB
		block(m, "Awning", V3(slatW, 0.6, s + 3), at(x, 10.5 * k, -0.5) * CFrame.Angles(math.rad(-12), 0, 0), color, { shadow = true })
	end

	local sign = block(m, "Sign", V3(s - 1, 2.8 * k, 0.6), at(0, 11.4 * k, -h - 0.4), C.Wood, { studs = false })
	surfaceText(sign, Enum.NormalId.Front, title, C.TextWhite)

	m.PrimaryPart = m:FindFirstChild("Floor") :: BasePart
	return m
end

-- seedIndex past the last seed = the owner has every seed: an empty pedestal saying so (M4)
-- (Its parts keep their old "Ball" names so ShopServer and the saves keep working.)
local function nextBallPedestal(parent: Instance, ground: Vector3, ballIndex: number): Model
	local ball = balls[ballIndex]
	local m = model(parent, "NextBallPedestal")
	m:SetAttribute("BallIndex", ballIndex)
	disc(m, "Base", ground + V3(0, 1.5, 0), 7, 3, C.Pedestal, {})
	disc(m, "Rim", ground + V3(0, 3.1, 0), 7.6, 0.4, C.WoodDark, {})
	if not ball then
		local top = marker(m, "Ball", CFrame.new(ground + V3(0, 5, 0)))
		billboard(top, "NameLabel", "ALL SEEDS!", 9, 2.6, 1.5, C.PriceGreen, 120)
		m.PrimaryPart = top
		return m
	end
	-- an invisible box where the seed sits; ShopServer puts the real seed model there
	local d = math.min(M.BallBaseDiameter * ball.Size * 1.6, M.PedestalBallMax)
	local orb = block(m, "Ball", V3(d, d, d), CFrame.new(ground + V3(0, 3.3 + d / 2, 0)), ball.Color, {
		transparency = 1,
		collide = false,
	})
	billboard(orb, "PriceLabel", Fmt.money(ball.Price), 8, 3, d / 2 + 2.6, C.PriceGreen, M.PedestalLabelDistance or 150)
	billboard(orb, "NameLabel", ball.Name, 9, 2, d / 2 + 0.9, C.TextWhite, M.PedestalLabelDistance or 90)
	m.PrimaryPart = orb
	return m
end

----------------------------------------------------------------------
-- Crank station (one per plot; M4 swaps it for the next one on upgrade)
----------------------------------------------------------------------
-- facing = which way the wheel, handle and stand spot face (toward the walkway).
local trainerArt: any
local function crankStation(parent: Instance, index: number, def: any, ground: Vector3, facing: Vector3, toWalkway: Vector3?): Model
	local m = model(parent, "CrankStation")
	m:SetAttribute("StationIndex", index)
	m:SetAttribute("CameraToward", toWalkway or facing) -- S22: the training camera sits on this side (the open walkway)
	local s = def.Scale

	-- glowing ring on the ground
	local r = M.CrankRingRadius * s
	disc(m, "Ring", ground + V3(0, 0.15, 0), r * 2, 0.3, def.Ring, { material = Enum.Material.Neon, collide = false, shadow = false })
	disc(m, "RingInner", ground + V3(0, 0.2, 0), r * 2 - 2.4, 0.4, C.Grass, { collide = false, shadow = false })

	-- station body: local +X points toward `facing`
	local root = CFrame.lookAt(ground, ground + facing) * CFrame.Angles(0, math.rad(90), 0)
	local function at(x: number, y: number, z: number): CFrame
		return root * CFrame.new(x, y, z)
	end
 local art = trainerArt
 local focus: BasePart
 local seedCF = at(4.2*s, 3.4, 0)
 local z = art.SeedSize * s
 local tint = art.SeedColors[index]
 if worldArt and worldArt.Enabled then
  -- S11: Blender trainer. Target* parts move together when hit; Seed* parts are the thrown seed.
  local palette = { Frame = def.Frame, Ring = def.Ring, Tint = tint }
  WorldArt.add(m, "TrainerPlatform", at(0, 0, 0), s, palette, C)
  focus = marker(m, "Axle", at(-art.TargetBack, art.DummySize * s, 0))
  WorldArt.add(m, "TrainerDummy", at(-art.TargetBack, 0, 0), art.DummySize / 3.4 * s, palette, C)
  local seedArt = "TrainerSeed" .. math.clamp(index, 1, 15) -- S22: one per trainer (was 1-5 repeating)
  WorldArt.add(m, seedArt, seedCF, art.SeedSize / 2.3 * s, palette, C)
 else
 block(m, "Platform", V3(7, 1, 7) * s, at(0, 0.5, 0), def.Frame, { studs = true })
 -- Axle remains the camera focus anchor; the visible crank is replaced completely.
  focus = marker(m, "Axle", at(-art.TargetBack, art.DummySize * s, 0))
 local d = art.DummySize * s
 local targetCF = at(-art.TargetBack, d + 1, 0)
 block(m, "DummyPost", V3(0.8, d + 1, 0.8), at(-art.TargetBack, (d + 1) / 2, 0), art.Wood, {studs=true, collide=false})
 block(m, "TargetBody", V3(d * 0.65, d, d), targetCF, art.Straw, {studs=true, collide=false})
 block(m, "TargetHead", V3(d * 0.6, d * 0.6, d * 0.65), targetCF * CFrame.new(0, d * 0.8, 0), art.Straw, {studs=true, collide=false})
 for _,side in {-1,1} do
  block(m, "TargetArm", V3(d * 0.4, d * 0.35, d * 0.7), targetCF * CFrame.new(0, d * 0.2, side*d*0.72), art.Wood, {studs=true,collide=false})
  block(m, "TargetEye", V3(0.08, d*0.08, d*0.08), targetCF * CFrame.new(d*0.31, d*0.85, side*d*0.17), C.TextOutline, {collide=false})
 end
  block(m, "TargetBrow", V3(0.09,d*0.05,d*0.48), targetCF * CFrame.new(d*0.32,d*0.96,0)*CFrame.Angles(math.rad(-8),0,0), art.Wood, {collide=false})
 block(m, "TargetMouth", V3(0.09,d*0.05,d*0.2), targetCF * CFrame.new(d*0.32,d*0.65,0), art.Wood, {collide=false})
 block(m, "TargetHeadband", V3(d*0.63,d*0.12,d*0.68), targetCF*CFrame.new(0,d*1.04,0),def.Frame,{studs=true,collide=false})
 block(m, "TargetLeaf",V3(d*0.12,d*0.33,d*0.3),targetCF*CFrame.new(0,d*1.24,0)*CFrame.Angles(0,0,-0.3),art.Leaf,{studs=true,collide=false})
 block(m, "TargetOuter", V3(0.13,d*0.76,d*0.76), targetCF*CFrame.new(d*0.34,0,0), art.Target, {collide=false})
 block(m, "TargetMiddle", V3(0.15,d*0.49,d*0.49), targetCF*CFrame.new(d*0.37,0,0), art.Cream, {collide=false})
 block(m, "TargetCenter", V3(0.17,d*0.23,d*0.23), targetCF*CFrame.new(d*0.4,0,0), art.Target, {collide=false})
 block(m, "SeedCore", V3(z,z,z), seedCF, tint, {studs=true,collide=false})
 if index == 1 then
  block(m,"SeedCap", V3(z*1.12,z*0.35,z*1.12),seedCF*CFrame.new(0,z*0.48,0),art.Wood,{studs=true,collide=false})
 elseif index == 2 then
  for row=1,3 do
   for _,side in {-1,1} do
    block(m,"SeedScale",V3(z*0.8,z*0.28,z*0.55),seedCF*CFrame.new(side*z*0.25,(row-2)*z*0.31,0)*CFrame.Angles(0,row*0.5,side*0.2),art.Wood,{studs=true,collide=false})
   end
  end
 elseif index == 3 then
  for _,side in {-1,1} do block(m,"SeedHusk",V3(z*0.18,z*0.85,z*0.8),seedCF*CFrame.new(side*z*0.48,0,0),art.Cream,{studs=true,collide=false}) end
  for i=1,3 do block(m,"SeedPore",V3(z*0.13,z*0.1,z*0.13),seedCF*CFrame.new((i-2)*z*0.23,z*0.53,0),art.Wood,{collide=false}) end
 else
  for _,side in {-1,1} do
   block(m,"SeedRib",V3(z*0.27,z*0.9,z*1.1),seedCF*CFrame.new(side*z*0.48,0,0),if index==5 then art.Leaf else tint,{studs=true,collide=false})
   block(m,"SeedRib",V3(z*0.2,z*1.05,z*1.05),seedCF*CFrame.new(side*z*0.25,0,0),if index==5 then art.Leaf else tint,{studs=true,collide=false})
  end
 end
 if index ~= 3 then block(m,"SeedStem",V3(z*0.2,z*0.42,z*0.2),seedCF*CFrame.new(0,z*0.72,0)*CFrame.Angles(0,0,0.3),art.Leaf,{studs=true,collide=false}) end
 end
 for i=1,art.TrailCount do
  local streak=block(m,"FlightStreak",V3(art.TrailWidth,art.TrailWidth,art.TrailLength),focus.CFrame,art.Cream,{collide=false,shadow=false})
  streak.Transparency=1
 end
 for i=1,art.ChipCount do
  local chip=block(m,"ImpactChip",V3(1,1,1)*art.ChipSize,focus.CFrame,if i%2==0 then art.Gold else tint,{collide=false,shadow=false})
  chip.Transparency=1
 end

	-- where the player stands to train (M4)
	local spot = marker(m, "StandSpot", at(4.2 * s, 3, 0), V3(4, 6, 4))
	spot.CanTouch = true

	-- small label on the ring: this station's name and XP per rep
	local labelAnchor = marker(m, "LabelAnchor", CFrame.new(ground + facing * (r + 0.5) + V3(0, 1, 0)))
	billboard(labelAnchor, "NameLabel", def.Name .. "  +" .. def.XpPerRep .. " XP / rep", 11, 2, 0.6, C.TextWhite, M.TrainerLabelDistance or 90)

	m.PrimaryPart = m:FindFirstChild("Platform") :: BasePart
	return m
end

-- The UPGRADE banner over a plot's crank station: two posts with a red cloth
-- banner reading "UPGRADE", the next station's name, price and XP per rep.
-- M4 makes it work and updates the text as the owner upgrades.
local function upgradeBanner(parent: Instance, ground: Vector3, facing: Vector3, nextIndex: number): Model
	local m = model(parent, "UpgradeBanner")
	m:SetAttribute("NextIndex", nextIndex)
 local art = trainerArt
 -- The original banner position is moved beside the ring, away from the toss lane.
 local side = facing:Cross(V3(0,1,0))
 -- S15: callers pass the ring's own spot (Map.UpgradeAcross/UpgradeIn); the old
 -- sideways nudge put it right in front of the Expand Garden sign
 local center = if M.UpgradeAcross then ground else ground + side * art.UpgradeSide
 disc(m,"UpgradeRing",center+V3(0,0.12,0),art.UpgradeRing*2,0.22,art.Gold,{collide=false,shadow=false})
 disc(m,"UpgradeRingInner",center+V3(0,0.25,0),art.UpgradeRing*2-0.65,0.25,C.Grass,{collide=false,shadow=false})
 local cloth = marker(m,"Cloth",CFrame.new(center+V3(0,art.UpgradeHeight,0)),V3(1,1,1))
 local nextDef = stations[nextIndex]
 local text = if nextDef then Fmt.money(nextDef.Price) .. "\n+" .. nextDef.XpPerRep .. " XP / rep\n" .. nextDef.Name else "MAX TRAINER!"
 billboard(cloth,"BannerGui",text,8,3.5,0,art.Gold,90)

	m.PrimaryPart = cloth
	return m
end

-- M3: the "Expand Pen" sign on the pen's front fence. CritterServer fills in
-- the price (the "Price" label) and adds the button prompt.
-- at: its foot on the ground, local -Z facing the walkway.
local function expandSign(parent: Instance, at: CFrame)
	local m = model(parent, "ExpandSign")
	block(m, "Post", V3(1, 6, 1), at * CFrame.new(0, 3, 0.6), C.WoodDark, { studs = true })
	local board = block(m, "Board", V3(7, 3.6, 0.6), at * CFrame.new(0, 6.2, 0), C.PadYellow, {})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "SignGui"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		for _, row in { { "Title", "EXPAND GARDEN", 0.06, 0.5, C.TextWhite }, { "Price", "", 0.56, 0.38, C.PriceGreen } } do
			local t = Instance.new("TextLabel")
			t.Name = row[1]
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(0.92, row[4])
			t.Position = UDim2.fromScale(0.04, row[3])
			t.FontFace = chunkyFont()
			t.TextScaled = true
			t.Text = row[2]
			t.TextColor3 = row[5]
			local st = Instance.new("UIStroke")
			st.Color = C.TextOutline
			st.Thickness = 4
			st.Parent = t
			t.Parent = gui
		end
		gui.Parent = board
	end
	m.PrimaryPart = board
	return m
end

----------------------------------------------------------------------
-- Plots: both sides of the walkway, facing it
----------------------------------------------------------------------
-- The plot's frame: origin on the walkway edge at the plot's middle,
-- local -Z = toward the walkway, local +Z = into the plot, local X = across.
local function plotRoot(i: number): (CFrame, Vector3)
	local half = M.PlotCount / 2
	local side = if i <= half then -1 else 1 -- -1 = left of the walkway
	local row = (i - 1) % half -- 0 = nearest the valley
	local z = -(M.FrontAreaDepth + M.PlotWidth * (row + 0.5))
	local edge = V3(side * M.WalkwayWidth / 2, M.RidgeHeight, z)
	local toWalkway = V3(-side, 0, 0)
	return CFrame.lookAt(edge, edge + toWalkway), toWalkway
end

-- S22 (Selim: the training throw needed work): which way the trainer faces. The
-- dummy stands on the other side, so with ThrowAlongWalkway you throw along the
-- walkway toward the UPGRADE ring, not into your garden (S6: toward the garden fence).
local function trainerFacing(root: CFrame, toWalkway: Vector3): Vector3
	if trainerArt and trainerArt.ThrowAlongWalkway then
		return root.RightVector
	end
	return toWalkway
end

-- M4: swap a plot's crank station (and its UPGRADE banner) for another one, in place
function MapBuilder.SetStation(plot: Model, index: number)
	local i = plot:GetAttribute("PlotId") :: number
	local root, toWalkway = plotRoot(i)
	local function pos(across: number, inDepth: number): Vector3
		return (root * CFrame.new(across, 0, inDepth)).Position
	end
	for _, name in { "CrankStation", "UpgradeBanner" } do
		local old = plot:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local def = stations[index] or stations[1]
	crankStation(plot, index, def, pos(M.CrankAcross, M.CrankIn), trainerFacing(root, toWalkway), toWalkway)
	upgradeBanner(plot, if M.UpgradeAcross then pos(M.UpgradeAcross, M.UpgradeIn) else pos(M.CrankAcross, M.CrankIn + M.UpgradeBannerBehind * def.Scale), toWalkway, index + 1)
end

-- M4: show a different seed on a plot's pedestal (past the last seed = "ALL SEEDS!")
function MapBuilder.SetPedestal(plot: Model, ballIndex: number)
	local i = plot:GetAttribute("PlotId") :: number
	local root = plotRoot(i)
	local old = plot:FindFirstChild("NextBallPedestal")
	if old then
		old:Destroy()
	end
	nextBallPedestal(plot, (root * CFrame.new(M.PedestalAcross, 0, M.PedestalIn)).Position, ballIndex)
end

local function buildPlot(parent: Instance, i: number)
	local plot = persistentModel(parent, "Plot" .. i)
	plot:SetAttribute("PlotId", i)
	plot:SetAttribute("OwnerUserId", 0)
	local root, toWalkway = plotRoot(i)
	local function pos(across: number, inDepth: number, y: number?): Vector3
		return (root * CFrame.new(across, y or 0, inDepth)).Position
	end

	-- the player's own crank station, with the UPGRADE banner over it
	local station = stations[1]
	assert(station, "Config.CrankStations is empty")
	crankStation(plot, 1, station, pos(M.CrankAcross, M.CrankIn), trainerFacing(root, toWalkway), toWalkway)
	upgradeBanner(plot, if M.UpgradeAcross then pos(M.UpgradeAcross, M.UpgradeIn) else pos(M.CrankAcross, M.CrankIn + M.UpgradeBannerBehind), toWalkway, 2)

	-- the player's own Seed Shop + the next seed on its pedestal
	stall(plot, "BallShop", "SEED SHOP", pos(M.BallShopAcross, M.BallShopIn), toWalkway, M.StallSize, C.AwningA)
	nextBallPedestal(plot, pos(M.PedestalAcross, M.PedestalIn), 2)

	-- pen behind the yard
	local pen = model(plot, "Pen")
	local h = M.PenSize / 2
	local zf = M.PlotYardDepth
	local zb = zf + M.PenSize
	local g = M.PenGateWidth / 2
	fence(pen, pos(-h, zb), pos(h, zb))
	fence(pen, pos(-h, zf), pos(-h, zb))
	fence(pen, pos(h, zf), pos(h, zb))
	fence(pen, pos(-h, zf), pos(-g, zf))
	fence(pen, pos(g, zf), pos(h, zf))
	marker(pen, "PenArea", root * CFrame.new(0, 3, (zf + zb) / 2), V3(M.PenSize - 2, 6, M.PenSize - 2))

	-- gate arch with the owner sign (faces the walkway)
	block(pen, "GatePostL", V3(1.6, 10, 1.6), root * CFrame.new(-g - 0.8, 5, zf), C.WoodDark, { studs = true })
	block(pen, "GatePostR", V3(1.6, 10, 1.6), root * CFrame.new(g + 0.8, 5, zf), C.WoodDark, { studs = true })
	local sign = block(pen, "OwnerSign", V3(M.PenGateWidth + 8, 3.4, 0.8), root * CFrame.new(0, 10.5, zf), C.Wood, {})
	surfaceText(sign, Enum.NormalId.Back, "Empty Garden", C.TextWhite)
	surfaceText(sign, Enum.NormalId.Front, "Empty Garden", C.TextWhite)

	-- M3: "Garden full!" over the gate (shown while a critter waits outside),
	-- the spot critters run in through, and the Expand Pen sign on the fence
	local full = billboard(sign, "PenFullSign", "Garden full!", 12, 3.4, 4.2, C.UpgradeBanner, 160)
	full.Enabled = false
	marker(pen, "GateSpot", root * CFrame.new(0, 0, zf))
	-- S10 fix: where the owner appears when they join or respawn (just inside the
	-- gate, facing out toward the walkway, under their name sign)
	local spawnAt = pos(0, zf + M.GardenSpawnIn, 3)
	marker(plot, "GardenSpawn", CFrame.lookAt(spawnAt, spawnAt + toWalkway))
	expandSign(pen, root * CFrame.new(M.ExpandSignAcross, 0, zf - 0.9))

	plot.PrimaryPart = sign
end

----------------------------------------------------------------------
-- The shared throw area: one throw pad, one Sell stall
----------------------------------------------------------------------
-- S1: a burlap seed sack (decoration on the pad corners)
local function seedSack(parent: Instance, ground: Vector3)
	if authored(parent, "SeedSack", ground, 1) then
		return
	end
	local m = model(parent, "SeedSack")
	local burlap = Color3.fromRGB(215, 175, 115)
	block(m, "Sack", V3(4, 4.4, 3.4), CFrame.new(ground + V3(0, 2.2, 0)), burlap, { studs = true, collide = false })
	block(m, "Neck", V3(2.6, 1.2, 2.2), CFrame.new(ground + V3(0, 5, 0)), burlap:Lerp(Color3.new(0, 0, 0), 0.12), { studs = true, collide = false })
	block(m, "Tie", V3(2.8, 0.5, 2.4), CFrame.new(ground + V3(0, 4.55, 0)), Color3.fromRGB(235, 60, 60), { collide = false })
	-- seeds spilling out on top
	for _, off in { V3(-0.5, 5.8, 0.3), V3(0.6, 5.7, -0.4), V3(0, 6.1, 0) } do
		block(m, "Seed", V3(0.7, 0.5, 1), CFrame.new(ground + off), Color3.fromRGB(150, 100, 60), { collide = false })
	end
	-- a big green sprout painted on the front
	block(m, "Leaf", V3(1.6, 1.2, 0.2), CFrame.new(ground + V3(0, 2.6, -1.75)), Color3.fromRGB(90, 200, 60), { collide = false })
end
local function buildLaunch(map: Instance, halfW: number)
	local rh = M.RidgeHeight
	local launch = persistentModel(map, "Launch")

	-- S1 fix: the throw strip (orange and yellow checker) runs along the WHOLE
	-- valley edge, where the fence used to be. Step on it anywhere to throw.
	-- (The model keeps its old name "LaunchPad" so nothing else breaks.)
	local pad = model(launch, "LaunchPad")
	local depth = M.ThrowStripDepth
	checker(pad, -halfW, halfW, -depth, 0, rh + 1, M.LaunchPadTile, function(ix, iz)
		return if (ix + iz) % 2 == 0 then C.PadOrange else C.PadYellow
	end)
	local zone = marker(launch, "PadZone", CFrame.new(0, rh + 5, -depth / 2), V3(halfW * 2, 8, depth))
	zone.CanTouch = true

	-- a white throw line along the front of the strip, the middle throw spot
	-- (where the THROW sign floats), and seed sacks at both ends
	block(pad, "ThrowLine", V3(halfW * 2 - 2, 0.2, 1.2), CFrame.new(0, rh + 1.1, M.ThrowLineZ), C.Line, { collide = false, shadow = false })
	marker(launch, "ThrowSpot", CFrame.new(0, rh + 3, M.ThrowSpotZ))
	for _, side in { -1, 1 } do
		seedSack(pad, V3(side * (halfW - 3), rh + 1, -depth / 2))
	end

	-- the shared Sell stall, facing the walkway
	local sx = M.SellStallX
	local sell = stall(launch, "SellStall", "SELL", V3(sx, rh, M.SellStallZ), V3(if sx < 0 then 1 else -1, 0, 0), M.SellStallSize, C.SellAwning)
	-- S10: the ONE Sell shop is a landmark: a big floating SELL sign you can read
	-- from your garden gate, so nobody has to hunt for it
	local sellSign = sell:FindFirstChild("Sign") :: BasePart
	if sellSign then
		billboard(sellSign, "SellLabel", M.SellSignText, M.SellSignWidth, M.SellSignHeight, M.SellSignAbove, C.PriceGreen, M.SellSignDistance)
	end

	-- Seeds are bought from the plot shop; no hub displays.
end

local function buildSpawn(map: Instance)
	local spawnFolder = persistentModel(map, "Spawn")
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = V3(12, 1, 12)
	spawn.CFrame = CFrame.new(0, M.RidgeHeight + 0.5, -ridgeDepth + M.SpawnFromBack) * CFrame.Angles(0, math.pi, 0)
	spawn.Color = C.Spawn
	spawn.Material = Enum.Material.Plastic
	spawn.TopSurface = Enum.SurfaceType.Studs
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = spawnFolder
end

----------------------------------------------------------------------
-- Leaderboards (empty until M5)
----------------------------------------------------------------------
local function leaderboard(parent: Instance, def: any, rows: number, center: Vector3)
	local w, h = M.LeaderboardWidth, M.LeaderboardHeight
	-- turned so the front face looks out toward the valley (+Z)
	local cf = CFrame.new(center) * CFrame.Angles(0, math.pi, 0)
	local m = model(parent, "Leaderboard_" .. def.Id)
	block(m, "Frame", V3(w + 2, h + 2, 1), cf * CFrame.new(0, 0, 0.6), C.WoodDark, { studs = true })
	local screen = block(m, "Screen", V3(w, h, 1), cf, C.BoardBody, {})

	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.fromScale(0.94, 0.13)
	header.Position = UDim2.fromScale(0.03, 0.02)
	header.BackgroundColor3 = def.Header
	header.BorderSizePixel = 0
	local hc = Instance.new("UICorner")
	hc.CornerRadius = UDim.new(0, 22)
	hc.Parent = header
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(0.9, 0.8)
	title.Position = UDim2.fromScale(0.05, 0.1)
	title.FontFace = chunkyFont()
	title.TextScaled = true
	title.Text = def.Title
	title.TextColor3 = C.TextWhite
	local ts = Instance.new("UIStroke")
	ts.Color = C.TextOutline
	ts.Thickness = 4
	ts.Parent = title
	title.Parent = header
	header.Parent = gui

	local rankColors = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(215, 220, 235), Color3.fromRGB(225, 150, 90) }
	local list = Instance.new("Frame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.Size = UDim2.fromScale(0.94, 0.8)
	list.Position = UDim2.fromScale(0.03, 0.17)
	list.Parent = gui
	local rowH = 1 / rows
	for r = 1, rows do
		local row = Instance.new("Frame")
		row.Name = "Row" .. r
		row.Size = UDim2.new(1, 0, rowH, -8)
		row.Position = UDim2.fromScale(0, (r - 1) * rowH)
		row.BackgroundColor3 = C.BoardRow
		row.BorderSizePixel = 0
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 10 + (r % 3) * 2)
		rc.Parent = row

		local function cell(name: string, text: string, x: number, width: number, color: Color3, align: Enum.TextXAlignment)
			local t = Instance.new("TextLabel")
			t.Name = name
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(width, 0.8)
			t.Position = UDim2.fromScale(x, 0.1)
			t.FontFace = chunkyFont()
			t.TextScaled = true
			t.TextXAlignment = align
			t.Text = text
			t.TextColor3 = color
			local st = Instance.new("UIStroke")
			st.Color = C.TextOutline
			st.Thickness = 2
			st.Parent = t
			t.Parent = row
		end
		cell("Rank", tostring(r), 0.02, 0.1, rankColors[r] or C.TextWhite, Enum.TextXAlignment.Center)
		cell("Name", "---", 0.15, 0.5, C.TextWhite, Enum.TextXAlignment.Left)
		local nameLabel = row:FindFirstChild("Name") :: TextLabel
		nameLabel.TextScaled = false
		nameLabel.TextSize = boardNameSize
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		cell("Value", "", 0.66, 0.31, C.PriceGreen, Enum.TextXAlignment.Right)
		row.Parent = list
	end

	gui.Parent = screen
	m.PrimaryPart = screen
end

local function buildLeaderboards(map: Instance, boards: { any }, rows: number)
	local f = persistentModel(map, "Leaderboards")
	local count = #boards
	local y = M.RidgeHeight + M.LeaderboardBottom + M.LeaderboardHeight / 2
	local z = -ridgeDepth + 0.5
	for i, def in boards do
		local x = (i - (count + 1) / 2) * M.LeaderboardSpacing
		leaderboard(f, def, rows, V3(x, y, z))
	end
end

----------------------------------------------------------------------
-- Small props (playtest 4): little things scattered over the ground so no
-- stretch looks empty. None of them can be bumped into.
----------------------------------------------------------------------
local SOFT: Opts = { collide = false, shadow = false }
local SOFT_STUDS: Opts = { collide = false, shadow = false, studs = true }

local function turned(ground: Vector3, y: number): CFrame
	return CFrame.new(ground + V3(0, y, 0)) * CFrame.Angles(0, math.rad(randRange(0, 90)), 0)
end

PROPS.GrassTuft = function(parent, ground)
	local m = model(parent, "GrassTuft")
	local green = Color3.fromRGB(60, 185, 50)
	for k = 1, 3 do
		local h = randRange(1.4, 2.8)
		block(m, "Blade", V3(0.7, h, 0.7), CFrame.new(ground + V3((k - 2) * 0.9, h / 2, randRange(-0.5, 0.5))) * CFrame.Angles(0, 0, math.rad((k - 2) * 14)), if k == 2 then green else darker(green, 0.12), SOFT)
	end
end

local FLOWER_COLORS = { Color3.fromRGB(255, 110, 170), Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 220, 60) }
PROPS.Flower = function(parent, ground)
	local m = model(parent, "Flower")
	local h = randRange(1.6, 2.6)
	block(m, "Stalk", V3(0.5, h, 0.5), CFrame.new(ground + V3(0, h / 2, 0)), Color3.fromRGB(70, 170, 50), SOFT)
	block(m, "Petals", V3(1.8, 0.8, 1.8), turned(ground, h + 0.3), FLOWER_COLORS[randInt(1, #FLOWER_COLORS)], SOFT_STUDS)
	block(m, "Middle", V3(0.8, 1, 0.8), CFrame.new(ground + V3(0, h + 0.4, 0)), Color3.fromRGB(255, 200, 50), SOFT)
end

PROPS.Pebble = function(parent, ground)
	local m = model(parent, "Pebble")
	local grey = Color3.fromRGB(165, 170, 180)
	local s = randRange(1.4, 2.6)
	block(m, "Rock", V3(s * 1.3, s * 0.7, s), turned(ground, s * 0.3), grey, SOFT_STUDS)
	if rand() < 0.5 then
		block(m, "Rock", V3(s * 0.7, s * 0.6, s * 0.7), turned(ground + V3(s, 0, s * 0.4), s * 0.25), darker(grey, 0.12), SOFT_STUDS)
	end
end

PROPS.Mushroom = function(parent, ground)
	local m = model(parent, "Mushroom")
	local s = randRange(0.8, 1.5)
	block(m, "Stem", V3(1, 1.6, 1) * s, CFrame.new(ground + V3(0, 0.8, 0) * s), Color3.fromRGB(250, 240, 225), SOFT)
	block(m, "Cap", V3(3, 1.2, 3) * s, CFrame.new(ground + V3(0, 2.1, 0) * s), if rand() < 0.5 then Color3.fromRGB(235, 60, 60) else Color3.fromRGB(190, 110, 255), SOFT_STUDS)
	block(m, "CapTop", V3(1.8, 0.7, 1.8) * s, CFrame.new(ground + V3(0, 3, 0) * s), Color3.fromRGB(250, 240, 225), SOFT_STUDS)
end

PROPS.Bush = function(parent, ground)
	local m = model(parent, "Bush")
	local green = Color3.fromRGB(70, 195, 60)
	local s = randRange(0.8, 1.3)
	block(m, "Bush", V3(5, 3, 4.4) * s, turned(ground, 1.5 * s), green, { studs = true, shadow = false })
	block(m, "BushTop", V3(3, 1.8, 2.8) * s, turned(ground, 3.8 * s), darker(green, 0.1), SOFT_STUDS)
end

PROPS.Fern = function(parent, ground)
	local m = model(parent, "Fern")
	local green = Color3.fromRGB(40, 180, 90)
	for k = 0, 3 do
		local cf = CFrame.new(ground + V3(0, 0.6, 0)) * CFrame.Angles(0, math.rad(k * 90 + 20), 0) * CFrame.Angles(math.rad(28), 0, 0) * CFrame.new(0, 0, -2)
		block(m, "Leaf", V3(1.3, 0.5, 4), cf, if k % 2 == 0 then green else darker(green, 0.14), SOFT_STUDS)
	end
end

PROPS.Stump = function(parent, ground)
	local m = model(parent, "Stump")
	block(m, "Stump", V3(3.4, 2.2, 3.4), turned(ground, 1.1), C.Trunk, { studs = true, shadow = false })
	block(m, "Rings", V3(2.6, 0.3, 2.6), CFrame.new(ground + V3(0, 2.3, 0)), Color3.fromRGB(215, 170, 110), SOFT)
end

PROPS.DesertRock = function(parent, ground)
	local m = model(parent, "DesertRock")
	local c = Color3.fromRGB(225, 130, 75)
	local s = randRange(0.8, 1.4)
	block(m, "Rock", V3(5, 3, 4) * s, turned(ground, 1.5 * s), c, { studs = true, shadow = false })
	block(m, "RockTop", V3(3, 2, 2.6) * s, turned(ground, 3.8 * s), Color3.fromRGB(245, 160, 95), SOFT_STUDS)
end

PROPS.DryBush = function(parent, ground)
	local m = model(parent, "DryBush")
	local c = Color3.fromRGB(190, 150, 80)
	for k = 1, 3 do
		block(m, "Twig", V3(0.5, 2.6, 0.5), CFrame.new(ground + V3(0, 1, 0)) * CFrame.Angles(math.rad(randRange(-35, 35)), math.rad(k * 120), math.rad(randRange(-35, 35))), c, SOFT)
	end
end

PROPS.SmallCactus = function(parent, ground)
	local m = model(parent, "SmallCactus")
	local green = Color3.fromRGB(70, 185, 80)
	local h = randRange(3, 5)
	block(m, "Body", V3(1.6, h, 1.6), CFrame.new(ground + V3(0, h / 2, 0)), green, SOFT_STUDS)
	block(m, "Arm", V3(1.4, 1, 1), CFrame.new(ground + V3(1.3, h * 0.55, 0)), green, SOFT_STUDS)
	block(m, "Bloom", V3(1, 0.6, 1), CFrame.new(ground + V3(0, h + 0.3, 0)), Color3.fromRGB(255, 110, 170), SOFT)
end

PROPS.SnowPile = function(parent, ground)
	local m = model(parent, "SnowPile")
	local s = randRange(0.8, 1.4)
	block(m, "Snow", V3(5, 1.6, 4) * s, turned(ground, 0.8 * s), Color3.fromRGB(250, 252, 255), SOFT_STUDS)
	block(m, "SnowTop", V3(2.6, 1.2, 2.4) * s, turned(ground, 2.1 * s), Color3.fromRGB(225, 240, 252), SOFT_STUDS)
end

PROPS.IceChunk = function(parent, ground)
	local m = model(parent, "IceChunk")
	local s = randRange(1.6, 3)
	block(m, "Ice", V3(s, s * 1.3, s), CFrame.new(ground + V3(0, s * 0.5, 0)) * CFrame.Angles(math.rad(randRange(-14, 14)), math.rad(randRange(0, 90)), math.rad(randRange(-14, 14))), Color3.fromRGB(170, 225, 255), { collide = false, shadow = false, material = Enum.Material.Ice })
end

PROPS.EmberRock = function(parent, ground)
	local m = model(parent, "EmberRock")
	local s = randRange(0.8, 1.4)
	block(m, "Rock", V3(4, 2.6, 3.4) * s, turned(ground, 1.3 * s), Color3.fromRGB(150, 125, 140), { studs = true, shadow = false })
	block(m, "Ember", V3(1.6, 0.6, 1.6) * s, CFrame.new(ground + V3(0, 2.8, 0) * s), Color3.fromRGB(255, 150, 40), SOFT)
end

-- Jungle waterfall: pours off the middle ledge into the channel.
-- (curChannel / curLedgeY are set by buildValley for the zone being built.)
local curChannel, curLedgeY = 28, 18
PROPS.Waterfall = function(parent, ground)
	local m = model(parent, "Waterfall")
	local side = if ground.X < 0 then -1 else 1
	local face = side * curChannel
	local h = curLedgeY
	local z = ground.Z
	local water = Color3.fromRGB(110, 200, 255)
	local wet: Opts = { material = Enum.Material.SmoothPlastic, transparency = 0.15, collide = false, shadow = false }
	-- a stream on the ledge, the falling sheet, white streaks, and a pool with foam
	boxAt(m, "Stream", V3(face - side * 1.2, h + 0.1, z - 4.5), V3(face + side * 9, h + 0.5, z + 4.5), water, wet)
	boxAt(m, "Water", V3(face - side * 0.7, 0.3, z - 4.5), V3(face - side * 1.5, h + 0.5, z + 4.5), water, wet)
	for _, dz in { -2.5, 0.5, 3 } do
		boxAt(m, "Streak", V3(face - side * 1.45, 3, z + dz - 0.4), V3(face - side * 1.75, h - 2, z + dz + 0.4), Color3.fromRGB(235, 250, 255), SOFT)
	end
	disc(m, "Pool", V3(face - side * 6, 0.2, z), 15, 0.4, water, wet)
	for k = 1, 5 do
		local a = k / 5 * math.pi * 2
		block(m, "Foam", V3(2, 0.8, 2), CFrame.new(V3(face - side * 3, 0.6, z) + V3(math.cos(a) * 2.6, 0, math.sin(a) * 3.4)), Color3.fromRGB(245, 252, 255), SOFT)
	end
end

PROPS.Tree = function(parent, ground)
	tree(parent, ground, randRange(0.85, 1.3))
end

----------------------------------------------------------------------
-- The ground everywhere: hub, valley, and the terraces around them
----------------------------------------------------------------------
local outerX = 0 -- how far out the top level reaches (set in buildTerrain)

local function buildTerrain(map: Instance, halfW: number, bands: { any })
	local rh = M.RidgeHeight
	outerX = halfW + M.OuterDepth
	local hubLook = makeLook(C.CliffGrass, C.Dirt)
	local sections: { Section } = {}

	-- behind the hub: a tall back cliff (the leaderboards hang on it), in two steps
	local backY = rh + M.BackCliffHeight
	table.insert(sections, { z0 = -ridgeDepth - M.OuterDepth, z1 = -ridgeDepth - M.BackStepDepth, levels = {
		{ x = outerX, y = backY + M.BackStepHeight, a = hubLook.top, b = hubLook.topAlt, tile = M.TopTile, look = hubLook },
	} })
	table.insert(sections, { z0 = -ridgeDepth - M.BackStepDepth, z1 = -ridgeDepth, levels = {
		{ x = outerX, y = backY, a = hubLook.top, b = hubLook.topAlt, tile = M.LedgeTile, look = hubLook },
	} })
	-- the hub: the flat field you walk on, with two low grassy steps up each side
	table.insert(sections, { z0 = -ridgeDepth, z1 = 0, levels = {
		{ x = halfW, y = rh, a = C.Grass, b = C.GrassAlt, tile = M.RidgeTileSize, look = hubLook },
		{ x = halfW + M.HubStepWidth, y = rh + M.HubStepHeight, a = hubLook.top, b = hubLook.topAlt, tile = M.LedgeTile, look = hubLook },
		{ x = outerX, y = M.TopHeight, a = hubLook.top, b = hubLook.topAlt, tile = M.TopTile, look = hubLook },
	} })
	-- the valley: each zone is a stepped canyon (channel, middle ledge, top level)
	for i, b in bands do
		local look = makeLook(b.CliffTop or C.CliffGrass, b.CliffDirt or C.Dirt)
		local z1 = if bands[i + 1] then bands[i + 1].Start else M.ValleyLength
		-- S17: placeholder zones (7-20 until S19) get the same canyon in their colours, in big plain pieces
		local plain = b.PlainGround == true
		local big = M.PlaceholderTile
		table.insert(sections, { z0 = b.Start, z1 = z1, plain = plain, chunk = if plain then M.PlaceholderChunk else nil, levels = {
			{ x = channelHalf(b), y = 0, a = b.GroundA, b = b.GroundB, tile = if plain then big else M.ValleyTileSize, look = look },
			{ x = ledgeOuter(b), y = M.LedgeHeight, a = look.top, b = look.topAlt, tile = if plain then big else M.LedgeTile, look = look },
			{ x = outerX, y = M.TopHeight, a = look.top, b = look.topAlt, tile = if plain then big else M.TopTile, look = look },
		} })
	end
	-- the far end of the valley
	local last = bands[#bands]
	local endLook = makeLook(last.CliffTop or C.CliffGrass, last.CliffDirt or C.Dirt)
	table.insert(sections, { z0 = M.ValleyLength, z1 = M.ValleyLength + M.OuterDepth, levels = {
		{ x = outerX, y = M.TopHeight + M.EndCliffExtra, a = endLook.top, b = endLook.topAlt, tile = M.TopTile, look = endLook },
	} })

	-- the hub stays loaded on every phone (Persistent); the rest streams in
	local ridge = persistentModel(map, "Ridge")
	local valleyGround = folder(map:FindFirstChild("Valley") :: Instance, "Ground")
	local cliffs = folder(map, "Cliffs")
	for i, s in sections do
		local parent: Instance = if s.z1 <= 0 then (if s.z0 >= -ridgeDepth then ridge else cliffs) else valleyGround
		buildSection(parent, s)
		if sections[i + 1] then
			buildTransition(if s.z1 <= 0 then ridge else cliffs, s.z1, s, sections[i + 1])
		end
	end

	-- S18: a few big always-loaded blocks under every zone (about 10 per zone), so
	-- the whole valley reads as one connected canyon from far away and during a
	-- fast flight, before streaming brings in the detailed ground. They sit just
	-- inside the real ground, so once that loads they are hidden in it.
	if M.FarGround ~= false then
		local far = persistentModel(map:FindFirstChild("Valley") :: Instance, "FarGround")
		local inset = M.FarGroundInset or 0.3
		local function slab(x0: number, x1: number, z0: number, z1: number, y: number, lv: Level)
			local a, b = math.min(x0, x1) + inset, math.max(x0, x1) - inset
			if b - a < 1 then
				return
			end
			-- a part can't be longer than 2,048 studs, so long zones get a few pieces
			local pieces = math.ceil((z1 - z0) / (M.FarGroundPiece or 2000))
			for i = 0, pieces - 1 do
				local za, zb = z0 + (z1 - z0) * i / pieces, z0 + (z1 - z0) * (i + 1) / pieces
				local body = boxAt(far, "FarDirt", V3(a, BODY_BOTTOM + inset, za), V3(b, y - 2 - inset, zb), lv.look.dirt, { collide = false, shadow = false })
				body.CanQuery = false
				body.CanTouch = false
				local top = boxAt(far, "FarTop", V3(a, y - 2 - inset, za), V3(b, y - inset, zb), lv.a, { collide = false, shadow = false })
				top.CanQuery = false
				top.CanTouch = false
			end
		end
		for _, s in sections do
			if s.z0 >= 0 then
				local prevX = 0
				for k, lv in s.levels do
					if k == 1 then
						slab(-lv.x, lv.x, s.z0, s.z1, lv.y, lv)
					elseif lv.x - prevX >= 1 then
						slab(-lv.x, -prevX, s.z0, s.z1, lv.y, lv)
						slab(prevX, lv.x, s.z0, s.z1, lv.y, lv)
					end
					prevX = lv.x
				end
			end
		end
	end

	-- invisible wall so nobody walks off the valley edge
	local barrier = boxAt(ridge, "EdgeBarrier", V3(-halfW, rh, 0), V3(halfW, rh + M.EdgeBarrierHeight, 1), Color3.new(1, 1, 1), { transparency = 1, shadow = false })
	barrier.CanQuery = false
	barrier.CanTouch = false
	-- ...and nobody climbs the hub's side steps and wanders off
	for _, side in { -1, 1 } do
		local wall = boxAt(ridge, "SideBarrier", V3(side * halfW, rh, -ridgeDepth), V3(side * (halfW + 1), rh + M.EdgeBarrierHeight, 0), Color3.new(1, 1, 1), { transparency = 1, shadow = false })
		wall.CanQuery = false
		wall.CanTouch = false
	end
end

----------------------------------------------------------------------
-- Hub decorations (playtest 4): trees and bushes on the steps around the
-- hub, flowers and hedges between the plots, crates by the throw strip
----------------------------------------------------------------------
local function crate(parent: Instance, ground: Vector3, s: number)
	if authored(parent, "Crate", ground, s / 4) then
		return
	end
	block(parent, "Crate", V3(s, s, s), turned(ground, s / 2), C.Wood, { studs = true })
	block(parent, "CrateLid", V3(s + 0.4, 0.5, s + 0.4), CFrame.new(ground + V3(0, s + 0.25, 0)), C.WoodDark, { studs = "top" })
end

local function buildHubDecor(map: Instance, halfW: number)
	local rh = M.RidgeHeight
	local decor = persistentModel(map, "HubDecor")
	-- trees and bushes on the two side steps and on top of the back cliff
	for _, side in { -1, 1 } do
		local z = -ridgeDepth + randRange(6, 16)
		while z < -8 do
			local g = V3(side * (halfW + M.HubStepWidth * randRange(0.35, 0.65)), rh + M.HubStepHeight, z)
			if rand() < 0.55 then
				PROPS.Bush(decor, g)
			else
				tree(decor, g, randRange(0.7, 0.95))
			end
			z += randRange(16, 26)
		end
		z = -ridgeDepth + randRange(4, 20)
		while z < -6 do
			tree(decor, V3(side * (halfW + M.HubStepWidth + randRange(8, M.OuterDepth - M.HubStepWidth - 8)), M.TopHeight, z), randRange(1, 1.5))
			z += randRange(20, 34)
		end
	end
	local x = -outerX + randRange(8, 20)
	while x < outerX - 8 do
		tree(decor, V3(x, rh + M.BackCliffHeight, -ridgeDepth - randRange(6, M.BackStepDepth - 6)), randRange(0.9, 1.3))
		x += randRange(22, 36)
	end

	-- hedges and flowers in the gaps between the pens
	-- (S10 calm hub: Config.Map.CalmHub keeps only one bush per gap, open grass like TFFA)
	local half = M.PlotCount / 2
	local penMid = M.WalkwayWidth / 2 + M.PlotYardDepth + M.PenSize / 2
	for _, side in { -1, 1 } do
		for row = 0, half do
			local z = -(M.FrontAreaDepth + M.PlotWidth * row)
			PROPS.Bush(decor, V3(side * (penMid + 9), rh, z))
			if not M.CalmHub then
				PROPS.Bush(decor, V3(side * (penMid - 9), rh, z))
				PROPS.Flower(decor, V3(side * penMid, rh, z + 1.5))
				PROPS.Flower(decor, V3(side * (penMid + 3), rh, z - 1.5))
				PROPS.Flower(decor, V3(side * (penMid - 3), rh, z - 1))
				PROPS.GrassTuft(decor, V3(side * (penMid + 14), rh, z))
			end
		end
	end

	-- the front area: crates and sunflowers beside the throw strip (the Sell stall is on the other side)
	local sellSide = if M.SellStallX < 0 then -1 else 1
	local fx = -sellSide * 38
	local fz = -M.ThrowStripDepth - 9
	-- S5: the seed stands now stand on this side, so these sit behind their row
	local cz = math.min(fz, seedStandCfg.Z - seedStandCfg.BaseSize - 5)
	crate(decor, V3(fx, rh, cz), 4)
	crate(decor, V3(fx + 4.6, rh, cz + 1), 3)
	crate(decor, V3(fx + 0.5, rh + 4.5, cz), 2.6)
	if not M.CalmHub then
		sunflower(decor, V3(fx - sellSide * 14, rh, cz - 2))
		flowerBed(decor, V3(fx + sellSide * 12, rh, cz - 3))
		sunflower(decor, V3(sellSide * 58, rh, fz - 2))
		flowerBed(decor, V3(sellSide * 22, rh, fz - 6))
	end
	for _, side in { -1, 1 } do
		PROPS.Bush(decor, V3(side * (halfW - 4), rh, -M.ThrowStripDepth - 4))
	end

	-- the back area: trees in the corners, flower beds under the leaderboards
	for _, side in { -1, 1 } do
		tree(decor, V3(side * (halfW - 9), rh, -ridgeDepth + 10), 1.1)
		PROPS.Bush(decor, V3(side * (halfW - 20), rh, -ridgeDepth + 6))
		flowerBed(decor, V3(side * M.LeaderboardSpacing / 2, rh, -ridgeDepth + 5))
		flowerBed(decor, V3(side * M.LeaderboardSpacing * 1.5, rh, -ridgeDepth + 5))
	end
	decor.PrimaryPart = decor:FindFirstChildWhichIsA("BasePart", true)
end

----------------------------------------------------------------------
-- The valley: lines, zone names, distance signs, lava rivers and props
----------------------------------------------------------------------
local function buildValley(map: Instance, bands: { any })
	local valley = map:FindFirstChild("Valley") :: Instance

	-- the thin white line down the middle of the channel
	local lines = folder(valley, "Lines")
	local z = 0
	while z < M.ValleyLength do
		local zn = math.min(z + M.TerrainChunk, M.ValleyLength)
		boxAt(lines, "MidLine", V3(-M.MidLineWidth / 2, 0.05, z + 1), V3(M.MidLineWidth / 2, 0.14, zn), C.Line, { collide = false, shadow = false })
		z = zn
	end

	-- bright lava rivers across zones that have them (Lava Gardens)
	local rivers = folder(valley, "LavaRivers")
	for i, b in bands do
		local count = b.LavaRivers or 0
		if count > 0 then
			local z0 = b.Start
			local z1 = if bands[i + 1] then bands[i + 1].Start else M.ValleyLength
			local c = channelHalf(b)
			for k = 1, count do
				local rz = z0 + (z1 - z0) * (k - 0.5) / count + randRange(-30, 30)
				local m = model(rivers, "LavaRiver")
				boxAt(m, "Lava", V3(-c, 0.1, rz - 5), V3(c, 0.3, rz + 5), Color3.fromRGB(255, 130, 40), { material = Enum.Material.SmoothPlastic, collide = false, shadow = false })
				boxAt(m, "Hot", V3(-c, 0.12, rz - 1.75), V3(c, 0.34, rz + 1.75), Color3.fromRGB(255, 205, 60), { material = Enum.Material.SmoothPlastic, collide = false, shadow = false })
			end
		end
	end

	-- Zone lines and names. Each zone is a Persistent model, so every phone
	-- always has every line and name loaded (Addendum 1: streaming).
	local bandsFolder = folder(valley, "Bands")
	for i, b in bands do
		local f = persistentModel(bandsFolder, b.Name)
		f:SetAttribute("BandIndex", i)
		f:SetAttribute("Start", b.Start)
		local nextStart = if bands[i + 1] then bands[i + 1].Start else M.ValleyLength
		f:SetAttribute("End", nextStart)

		-- a zone that starts at the ridge edge gets no line (the ridge is its edge),
		-- and its name floats a little way out so it doesn't sit on the throw spot
		local labelZ = b.Start
		local line = block(f, "Line", V3(channelHalf(b) * 2, 0.2, 2), CFrame.new(0, 0.1, math.max(b.Start, 1)), C.Line, { collide = false, shadow = false })
		if b.Start <= 0 then
			line.Transparency = 1
			labelZ = M.FirstBandLabelOut
		end
		local anchor: BasePart? = nil
		for _, lx in M.BandLabelXs do
			local a = marker(f, "LabelAnchor", CFrame.new(lx, M.BandLabelHeight, labelZ))
			billboard(a, "BandLabel", (if b.Emoji then b.Emoji .. " " else "") .. b.Name, M.BandLabelWidth or 40, M.BandLabelTall or 10, 0, b.Label or C.TextWhite, 2500)
			anchor = anchor or a
		end
		f.PrimaryPart = anchor or line
	end

	-- Distance signs every 100 studs on both sides of the channel ("100", "200" ...),
	-- with a thin white cross line on the ground between them
	local signs = folder(valley, "DistanceSigns")
	local every = M.DistanceSignEvery
	local w = M.DistanceSignSize
	local turn = math.rad(M.DistanceSignTurn)
	local d = every
	while d < M.ValleyLength - 1 do
		-- S17: past FarSignsFrom the signs are DistanceSignEveryFar apart
		if d > (M.FarSignsFrom or math.huge) and d % (M.DistanceSignEveryFar or every) ~= 0 then
			d += every
			continue
		end
		local c = channelHalf(bandAt(bands, d))
		boxAt(lines, "CrossLine", V3(-c, 0.05, d - 0.4), V3(c, 0.13, d + 0.4), C.Line, { collide = false, shadow = false })
		for _, side in { -1, 1 } do
			local m = model(signs, "Sign" .. d)
			local foot = V3(side * (c - M.DistanceSignInset), 0, d)
			-- the board faces back toward the throw spot, turned toward the middle of the valley
			local facing = V3(-side * math.sin(turn), 0, -math.cos(turn))
			local root = CFrame.lookAt(foot, foot + facing)
			local boardH = w * 0.55
			local postH = M.DistanceSignHeight + boardH / 2
			block(m, "Post", V3(1.2, postH, 1.2), root * CFrame.new(0, postH / 2, 0.5), C.WoodDark, { studs = true })
			local board = block(m, "Board", V3(w, boardH, 0.8), root * CFrame.new(0, M.DistanceSignHeight + boardH / 2, 0), C.Wood, { studs = true })
			block(m, "Trim", V3(w + 0.8, 0.6, 1), root * CFrame.new(0, M.DistanceSignHeight + boardH + 0.3, 0), C.PadYellow, { studs = "top" })
			surfaceText(board, Enum.NormalId.Front, tostring(d), C.TextWhite)
			m.PrimaryPart = board
		end
		d += every
	end

	-- Props, in four lanes down each side (each zone's lists are used in turn):
	--   Scatter: tiny things all over the channel floor (never in the middle strip)
	--   Props:   along the channel's edges
	--   Ledge:   on the middle ledge
	--   Top:     big things on the top level
	local propsFolder = folder(valley, "Props")
	local function lane(key: string, spacing: number, place: (band: any, side: number, z: number) -> Vector3?, clearOfSigns: boolean)
		for _, side in { -1, 1 } do
			local pz = randRange(6, spacing)
			local turnIn: { [any]: number } = {}
			while pz < M.ValleyLength - 8 do
				local fromSign = pz % every
				local clear = not clearOfSigns or math.min(fromSign, every - fromSign) >= M.PropClearOfSigns
				local band = bandAt(bands, pz)
				local list = band[key] or {}
				if clear and #list > 0 then
					local n = (turnIn[band] or (if side < 0 then 0 else 1)) % #list + 1
					turnIn[band] = n
					local build = PROPS[list[n]]
					local at = place(band, side, pz)
					if build and at then
						curChannel, curLedgeY = channelHalf(band), M.LedgeHeight
						build(propsFolder, at)
					end
				end
				pz += spacing * randRange(0.6, 1.4)
			end
		end
	end
	lane("Scatter", M.ScatterSpacing, function(band, side, pz)
		local c = channelHalf(band)
		return V3(side * randRange(M.ScatterClearOfMiddle, c - 8), 0, pz)
	end, false)
	lane("Props", M.PropSpacing, function(band, side, pz)
		return V3(side * (channelHalf(band) - randRange(4, 7)), 0, pz)
	end, true)
	lane("Ledge", M.LedgePropSpacing, function(band, side, pz)
		local c, o = channelHalf(band), ledgeOuter(band)
		if o - c < 8 then
			return nil
		end
		return V3(side * (c + (o - c) * randRange(0.4, 0.7)), M.LedgeHeight, pz)
	end, false)
	lane("Top", M.TopPropSpacing, function(band, side, pz)
		local o = ledgeOuter(band)
		return V3(side * (o + randRange(8, math.max(10, outerX - o - 10))), M.TopHeight, pz)
	end, false)
end

local function buildSky(map: Instance, halfW: number)
	local sky = folder(map, "Sky")
	for _ = 1, M.CloudCount do
		local pos = V3(
			randRange(-halfW - 250, halfW + 250),
			randRange(M.CloudHeight[1], M.CloudHeight[2]),
			randRange(-250, M.ValleyLength + 150)
		)
		cloudCluster(sky, pos, randRange(1.2, 2.2), false)
	end
end

local function setupLighting(lighting: Instance, L: any)
	local lit: any = lighting
	lit.ClockTime = L.ClockTime
	lit.Brightness = L.Brightness
	lit.Ambient = L.Ambient
	lit.OutdoorAmbient = L.OutdoorAmbient
	lit.EnvironmentDiffuseScale = L.EnvironmentDiffuseScale
	lit.EnvironmentSpecularScale = L.EnvironmentSpecularScale
	lit.GlobalShadows = true
	lit.ShadowSoftness = L.ShadowSoftness
	lit.FogEnd = 100000

	local atm = lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = L.AtmosphereDensity
	atm.Offset = 0
	atm.Color = L.AtmosphereColor
	atm.Decay = L.AtmosphereColor
	atm.Glare = 0
	atm.Haze = 0
	atm.Parent = lighting

	local cc = lighting:FindFirstChild("SiegeColor") or Instance.new("ColorCorrectionEffect")
	local ccAny: any = cc
	cc.Name = "SiegeColor"
	ccAny.Saturation = L.Saturation
	ccAny.Contrast = L.Contrast
	ccAny.Brightness = L.ColorBrightness or 0
	cc.Parent = lighting
end

----------------------------------------------------------------------
-- Entry point
----------------------------------------------------------------------
-- config: the Config module. format: the Format module.
-- services (optional, for testing outside Studio): { Workspace = ..., Lighting = ... }
function MapBuilder.Build(config: any, format: any, services: any?): Model
	M = config.Map
	C = config.Colors
	Fmt = format
	balls = config.Seeds
	seedStandCfg = config.SeedStands
	configArt = config.SeedShopArt
	-- Board typography is presentation tuning; stores and row names stay intact.
	boardNameSize = config.ProgressArt.BoardNameSize
	stations = config.CrankStations
 trainerArt = config.TrainerArt
	worldArt = if WorldArt ~= nil then config.WorldArt else nil

	ridgeDepth = M.FrontAreaDepth + (M.PlotCount / 2) * M.PlotWidth + M.BackAreaDepth
	seed(M.Seed)

	local workspaceRef: Instance = if services then services.Workspace else game:GetService("Workspace")
	local lightingRef: Instance = if services then services.Lighting else game:GetService("Lighting")

	assert(M.PlotCount % 2 == 0, "Config.Map.PlotCount must be even")

	-- clear the old map, and the default baseplate / spawn from a new place
	for _, name in { "Map", "Baseplate", "SpawnLocation" } do
		local old = workspaceRef:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local map = Instance.new("Model")
	map.Name = "Map"

	-- the hub is as wide as two plots plus the walkway; the valley matches it
	local plotDepth = M.PlotYardDepth + M.PenSize + 2
	local halfW = M.WalkwayWidth / 2 + plotDepth

	folder(map, "Valley")
	buildTerrain(map, halfW, config.Bands)
	buildLaunch(map, halfW)
	local plots = folder(map, "Plots")
	for i = 1, M.PlotCount do
		buildPlot(plots, i)
	end
	buildSpawn(map)
	buildLeaderboards(map, config.Leaderboards, config.LeaderboardRows)
	buildHubDecor(map, halfW)
	buildValley(map, config.Bands)
	buildSky(map, halfW)
	setupLighting(lightingRef, config.Lighting)
 MapBuilder.Polish(config,map)

	map.Parent = workspaceRef
	return map
end


-- S10 presentation-only finish, also applied to the normal saved place.
-- Idempotent. Never moves a gameplay marker, spawn, fence, pad or garden.
function MapBuilder.Polish(config: any,map: Model)
 local A=config.VisualFinish
 if not A or map:FindFirstChild("S10AuthoredScenery") then return end
 local decor=Instance.new("Folder");decor.Name="S10AuthoredScenery";decor.Parent=map
 local M=config.Map
 local depth=M.FrontAreaDepth+(M.PlotCount/2)*M.PlotWidth+M.BackAreaDepth
 local half=M.WalkwayWidth/2+M.PlotYardDepth+M.PenSize+2
 local art=A.Map
 local function asset(name: string,at: Vector3,scale: number)
  local model=Instance.new("Model");model.Name=name;model.Parent=decor
  for _,piece in A.Assets[name] do
   local p=Instance.new("Part");p.Name=piece.Name;p.Size=piece.Size*scale
   p.CFrame=CFrame.new(at+piece.At*scale)*CFrame.Angles(0,0,piece.Tilt)
   p.Color=piece.Color;p.Material=Enum.Material.Plastic;p.TopSurface=Enum.SurfaceType.Studs;p.BottomSurface=Enum.SurfaceType.Smooth
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=model
  end
 end
 for _,side in (if M.CalmHub then {} else {-1,1}) do
  asset("SeedMonument",Vector3.new(side*(half-art.SeedInset),M.RidgeHeight,art.SeedZ),art.SeedScale)
  asset("BlossomTree",Vector3.new(side*(half-art.TreeInset),M.RidgeHeight,-depth+art.TreeBack),art.TreeScale)
  asset("FlowerBox",Vector3.new(side*(M.WalkwayWidth/2+art.FlowersInset),M.RidgeHeight,-depth+art.FlowersBack),art.FlowerScale)
 end
 -- Planned first-zone rhythm: raised blossom accents outside the flight corridor.
 local band=config.Bands[1]
 for z=art.ValleySpacing/2,config.Bands[2].Start-art.ValleySpacing/2,art.ValleySpacing do
  for _,side in {-1,1} do
   asset("BlossomTree",Vector3.new(side*((band.ChannelHalf or M.ChannelHalf)+art.ValleyOffset),M.LedgeHeight,z),art.ValleyScale)
  end
 end
 -- Existing tree volumes gain tiered canopy edges rather than stacked cubes.
 local originals=map:GetDescendants()
 for _,tree in originals do
  if tree:IsA("Model") and tree.Name=="Tree" and not tree:GetAttribute("Authored") then
   local leaves=tree:FindFirstChild("Leaves")
   if leaves and leaves:IsA("BasePart") then
    local size=leaves.Size;local cf=leaves.CFrame
    for _,side in {-1,1} do
     local p=leaves:Clone();p.Name="CanopyLobe";p.Size=Vector3.new(size.X*.5,size.Y*.6,size.Z*.8)
     p.CFrame=cf*CFrame.new(side*size.X*.35,size.Y*.22,side*size.Z*.12)
     p.Color=leaves.Color:Lerp(config.Colors.AwningB,.1);p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=tree
    end
    leaves.Size=Vector3.new(size.X*art.CanopyWidth,size.Y*.8,size.Z)
   end
  end
 end
end

return MapBuilder
