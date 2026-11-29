--!strict
-- MapBuilder: builds the whole of World 1 (Green Valley) from Config.
-- Runs on every server start (see Main), and from the "Rebuild Map" button
-- in the Siege Engine Studio toolbar so you can look around without pressing Play.
--
-- Everything goes into Workspace.Map:
--   Map.Ridge        ground, ridge edge fence, invisible edge barrier
--   Map.Launch       the ONE shared launch pad + slingshot, and the shared Sell stall
--   Map.Plots        Plot1..Plot8 (crank station + UPGRADE banner, Ball Shop, pedestal, pen)
--   Map.Spawn        spawn point at the back of the walkway
--   Map.Leaderboards three boards on the back cliff (empty until M5)
--   Map.Valley       checker ground, band lines, band labels, props
--   Map.Cliffs       dirt cliffs with grass tops, trees
--   Map.Sky          blocky clouds

local MapBuilder = {}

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
local propsPerSide = 2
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

-- A stick from point a to point b
local function beam(parent: Instance, name: string, a: Vector3, b: Vector3, thick: number, color: Color3): Part
	local len = (b - a).Magnitude
	return block(parent, name, V3(thick, thick, len), CFrame.lookAt((a + b) / 2, b), color)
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
		block(parent, "Post", V3(1.4, 5.5, 1.4), CFrame.new(p + V3(0, 2.75, 0)), C.WoodDark, { studs = true })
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

local function hay(parent: Instance, ground: Vector3)
	local m = model(parent, "Hay")
	local yellow = Color3.fromRGB(245, 205, 80)
	block(m, "Bale", V3(7, 4, 5), CFrame.new(ground + V3(0, 2, 0)), yellow, { studs = true })
	block(m, "Bale2", V3(7, 4, 5), CFrame.new(ground + V3(0.5, 2, 5.2)), yellow, { studs = true })
	block(m, "BaleTop", V3(7, 4, 5), CFrame.new(ground + V3(0, 6, 2.6)), Color3.fromRGB(235, 190, 60), { studs = true })
end

local function rock(parent: Instance, ground: Vector3)
	local m = model(parent, "LavaRock")
	local c1 = Color3.fromRGB(200, 95, 65)
	local c2 = Color3.fromRGB(175, 80, 60)
	block(m, "Rock", V3(9, 6, 8), CFrame.new(ground + V3(0, 3, 0)) * CFrame.Angles(0, math.rad(randRange(0, 40)), 0), c1, { studs = true })
	block(m, "RockTop", V3(5, 5, 5), CFrame.new(ground + V3(1, 7.5, 0)) * CFrame.Angles(0, math.rad(randRange(0, 40)), 0), c2, { studs = true })
	block(m, "Glow", V3(2, 1, 2), CFrame.new(ground + V3(-1, 10.5, 0)), Color3.fromRGB(255, 190, 60), {})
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

local PROPS: { [string]: (Instance, Vector3) -> () } = {
	Hay = hay,
	Tree = function(p, g)
		tree(p, g, 1)
	end,
	Cactus = cactus,
	Pine = pine,
	Rock = rock,
	CloudPuff = function(p, g)
		cloudCluster(p, g + V3(0, 3, 0), 0.4, true)
	end,
}

----------------------------------------------------------------------
-- Cliffs
----------------------------------------------------------------------
-- One block of cliff. inward = which way the play area is (unit X or Z).
local function cliffColumn(parent: Instance, x0: number, x1: number, z0: number, z1: number, height: number, inward: Vector3, allowLedge: boolean, allowTree: boolean)
	local cap = M.GrassCapThickness
	boxAt(parent, "Dirt", V3(x0, -1, z0), V3(x1, height - cap, z1), C.Dirt, { studs = true })
	boxAt(parent, "Grass", V3(x0, height - cap, z0), V3(x1, height, z1), C.CliffGrass, { studs = true })

	-- grass drips hanging over the inner face
	for _ = 1, randInt(1, 2) do
		local w = randInt(2, 4) * 4
		local dripH = cap + randInt(1, 3) * 3
		local along = randRange(0.2, 0.8)
		local y = height - dripH / 2
		if inward.X ~= 0 then
			local faceX = if inward.X > 0 then x1 else x0
			block(parent, "GrassDrip", V3(1, dripH, w), CFrame.new(faceX + inward.X * 0.5, y, z0 + (z1 - z0) * along), C.CliffGrass, { studs = true, shadow = false })
		else
			local faceZ = if inward.Z > 0 then z1 else z0
			block(parent, "GrassDrip", V3(w, dripH, 1), CFrame.new(x0 + (x1 - x0) * along, y, faceZ + inward.Z * 0.5), C.CliffGrass, { studs = true, shadow = false })
		end
	end

	-- lower stepped ledge sticking out into the valley
	if allowLedge and rand() < M.LedgeChance then
		local lh = height * randRange(0.35, 0.55)
		local d = 8
		if inward.X > 0 then
			cliffColumn(parent, x1, x1 + d, z0, z1, lh, inward, false, false)
		elseif inward.X < 0 then
			cliffColumn(parent, x0 - d, x0, z0, z1, lh, inward, false, false)
		elseif inward.Z > 0 then
			cliffColumn(parent, x0, x1, z1, z1 + d, lh, inward, false, false)
		else
			cliffColumn(parent, x0, x1, z0 - d, z0, lh, inward, false, false)
		end
	end

	if allowTree and rand() < M.TreeOnCliffChance then
		local g = V3(randRange(x0 + 8, x1 - 8), height, randRange(z0 + 8, z1 - 8))
		tree(parent, g, randRange(0.9, 1.3))
	end
end

local function buildCliffs(map: Instance, halfW: number)
	local cliffs = folder(map, "Cliffs")
	local depth = M.CliffDepth
	local col = M.CliffColumnWidth
	local zStart = -ridgeDepth - depth
	local zEnd = M.ValleyLength + depth

	-- left and right walls
	for _, side in { -1, 1 } do
		local x0 = if side < 0 then -halfW - depth else halfW
		local x1 = x0 + depth
		local inward = V3(-side, 0, 0)
		local z = zStart
		while z < zEnd do
			local z1 = math.min(z + col, zEnd)
			local h = randRange(M.SideCliffHeight[1], M.SideCliffHeight[2])
			local inValley = z >= 0 and z1 <= M.ValleyLength
			cliffColumn(cliffs, x0, x1, z, z1, h, inward, inValley, true)
			z = z1
		end
	end

	-- back wall (behind the plots) and end wall (far end of the valley)
	local x = -halfW
	while x < halfW do
		local x1 = math.min(x + col, halfW)
		local hb = randRange(M.BackCliffHeight[1], M.BackCliffHeight[2])
		cliffColumn(cliffs, x, x1, zStart, -ridgeDepth, hb, V3(0, 0, 1), false, true)
		local he = randRange(M.EndCliffHeight[1], M.EndCliffHeight[2])
		cliffColumn(cliffs, x, x1, M.ValleyLength, zEnd, he, V3(0, 0, -1), true, true)
		x = x1
	end
end

----------------------------------------------------------------------
-- Plot pieces
----------------------------------------------------------------------
local function slingshot(parent: Instance, ground: Vector3): Model
	local m = model(parent, "Slingshot")
	local sc = M.SlingshotScale
	local root = CFrame.new(ground)
	local function at(x: number, y: number, z: number): CFrame
		return root * CFrame.new(x * sc, y * sc, z * sc)
	end

	local base = block(m, "Base", V3(10, 2, 7) * sc, at(0, 1, 0), C.WoodDark, { studs = true })
	block(m, "Trunk", V3(3.5, 11, 3.5) * sc, at(0, 7.5, 0), C.Wood, { studs = true })
	local forkY = 13
	block(m, "Fork", V3(6, 3, 4) * sc, at(0, forkY, 0), C.Wood, { studs = true })

	local armLen = 12
	local tipL: Vector3 = Vector3.zero
	local tipR: Vector3 = Vector3.zero
	for _, side in { -1, 1 } do
		-- tilt each arm outward
		local pivot = at(side * 1.6, forkY, 0) * CFrame.Angles(0, 0, math.rad(-22 * side))
		local sideName = if side < 0 then "Left" else "Right"
		block(m, "Arm" .. sideName, V3(3, armLen, 3) * sc, pivot * CFrame.new(0, armLen / 2 * sc, 0), C.Wood, { studs = true })
		local tipCf = pivot * CFrame.new(0, armLen * sc, 0)
		block(m, "Cap" .. sideName, V3(4, 2.5, 4) * sc, tipCf, C.WoodDark, { studs = true })
		if side < 0 then
			tipL = tipCf.Position
		else
			tipR = tipCf.Position
		end
	end

	-- stretchy band with a leather pouch in the middle (at rest)
	local pouchPos = (tipL + tipR) / 2 + V3(0, -0.6, -1.2) * sc
	beam(m, "BandLeft", tipL, pouchPos, 1.2 * sc, C.Band)
	beam(m, "BandRight", tipR, pouchPos, 1.2 * sc, C.Band)
	block(m, "Pouch", V3(3.6, 3.6, 1.2) * sc, CFrame.new(pouchPos), C.Pouch, {})

	-- attachment points for the launch (M2)
	for name, pos in { TipLeft = tipL, TipRight = tipR, PouchRest = pouchPos } do
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = base.CFrame:PointToObjectSpace(pos)
		a.Parent = base
	end

	m.PrimaryPart = base
	return m
end

-- Market stall. facing = direction the counter faces. awning = stripe colour (white is the other stripe).
local function stall(parent: Instance, name: string, title: string, ground: Vector3, facing: Vector3, s: number, awning: Color3): Model
	local m = model(parent, name)
	local h = s / 2
	local root = CFrame.lookAt(ground, ground + facing) -- local -Z = front
	local function at(x: number, y: number, z: number): CFrame
		return root * CFrame.new(x, y, z)
	end

	block(m, "Floor", V3(s, 0.6, s), at(0, 0.3, 0), C.WoodDark, { studs = "top" })
	for _, px in { -h + 0.75, h - 0.75 } do
		block(m, "PostFront", V3(1.5, 9, 1.5), at(px, 4.5, -h + 0.75), C.Wood, { studs = true })
		block(m, "PostBack", V3(1.5, 11.5, 1.5), at(px, 5.75, h - 0.75), C.Wood, { studs = true })
	end
	block(m, "Counter", V3(s - 3, 3.5, 2), at(0, 2.35, -h + 1.6), C.Wood, { studs = true })
	block(m, "CounterTop", V3(s - 2, 0.6, 3), at(0, 4.4, -h + 1.6), C.WoodDark, { studs = "top" })
	block(m, "BackWall", V3(s - 3, 8, 1), at(0, 4.6, h - 0.75), C.Wood, { studs = true })

	-- blue and white striped awning, sloping down to the front
	local slats = 8
	local width = s + 2
	local slatW = width / slats
	for i = 0, slats - 1 do
		local x = -width / 2 + slatW * (i + 0.5)
		local color = if i % 2 == 0 then awning else C.AwningB
		block(m, "Awning", V3(slatW, 0.6, s + 3), at(x, 10.5, -0.5) * CFrame.Angles(math.rad(-12), 0, 0), color, { shadow = true })
	end

	local sign = block(m, "Sign", V3(s - 1, 2.8, 0.6), at(0, 11.2 + (s - 12) * 0.2, -h - 0.4), C.Wood, { studs = false })
	surfaceText(sign, Enum.NormalId.Front, title, C.TextWhite)

	m.PrimaryPart = m:FindFirstChild("Floor") :: BasePart
	return m
end

-- ballIndex past the last ball = the owner has every ball: an empty pedestal saying so (M4)
local function nextBallPedestal(parent: Instance, ground: Vector3, ballIndex: number): Model
	local ball = balls[ballIndex]
	local m = model(parent, "NextBallPedestal")
	m:SetAttribute("BallIndex", ballIndex)
	disc(m, "Base", ground + V3(0, 1.5, 0), 7, 3, C.Pedestal, {})
	disc(m, "Rim", ground + V3(0, 3.1, 0), 7.6, 0.4, C.WoodDark, {})
	if not ball then
		local top = marker(m, "Ball", CFrame.new(ground + V3(0, 5, 0)))
		billboard(top, "NameLabel", "ALL BALLS!", 9, 2.6, 1.5, C.PriceGreen, 120)
		m.PrimaryPart = top
		return m
	end
	local d = math.min(M.BallBaseDiameter * ball.Size, M.PedestalBallMax)
	local orb = block(m, "Ball", V3(d, d, d), CFrame.new(ground + V3(0, 3.3 + d / 2, 0)), ball.Color, {
		shape = Enum.PartType.Ball,
		transparency = 0.45,
		collide = false,
	})
	billboard(orb, "PriceLabel", Fmt.money(ball.Price), 8, 3, d / 2 + 2.6, C.PriceGreen, 150)
	billboard(orb, "NameLabel", ball.Name, 9, 2, d / 2 + 0.9, C.TextWhite, 90)
	m.PrimaryPart = orb
	return m
end

----------------------------------------------------------------------
-- Crank station (one per plot; M4 swaps it for the next one on upgrade)
----------------------------------------------------------------------
-- facing = which way the wheel, handle and stand spot face (toward the walkway).
local function crankStation(parent: Instance, index: number, def: any, ground: Vector3, facing: Vector3): Model
	local m = model(parent, "CrankStation")
	m:SetAttribute("StationIndex", index)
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
	local wheelR = 3.5 * s
	local cy = 1 + wheelR + 0.8
	block(m, "Platform", V3(7, 1, 7) * s, at(0, 0.5, 0), def.Frame, { studs = true })
	for _, side in { -1, 1 } do
		block(m, "Post", V3(1, cy, 1.4 * s), at(side * 1.6 * s, cy / 2 + 0.5, 0), def.Frame, { studs = true })
	end
	block(m, "Axle", V3(4 * s, 0.8, 0.8), at(0, cy, 0), def.Frame, {})
	block(m, "Wheel", V3(1, wheelR * 2, wheelR * 2), at(0, cy, 0), def.Wheel, { shape = Enum.PartType.Cylinder })
	block(m, "Spoke1", V3(1.2, 0.7, wheelR * 1.9), at(0, cy, 0) * CFrame.Angles(math.rad(45), 0, 0), def.Frame, {})
	block(m, "Spoke2", V3(1.2, 0.7, wheelR * 1.9), at(0, cy, 0) * CFrame.Angles(math.rad(-45), 0, 0), def.Frame, {})
	block(m, "Handle", V3(3 * s, 0.6, 0.6), at(1.5 * s, cy + wheelR * 0.75, 0), def.Frame, {})
	block(m, "Grip", V3(1.4, 1.4, 1.4), at(3 * s, cy + wheelR * 0.75, 0), def.Wheel, { studs = true })

	if index >= 4 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "Sparkle"
		sparkle.Rate = 3
		sparkle.Lifetime = NumberRange.new(0.8, 1.4)
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new(0.6, 0)
		sparkle.Color = ColorSequence.new(def.Ring)
		sparkle.LightEmission = 0.3
		sparkle.Parent = m:FindFirstChild("Wheel")
	end

	-- where the player stands to train (M4)
	local spot = marker(m, "StandSpot", at(4.2 * s, 3, 0), V3(4, 6, 4))
	spot.CanTouch = true

	-- small label on the ring: this station's name and XP per rep
	local labelAnchor = marker(m, "LabelAnchor", CFrame.new(ground + facing * (r + 0.5) + V3(0, 1, 0)))
	billboard(labelAnchor, "NameLabel", def.Name .. "  +" .. def.XpPerRep .. " XP / rep", 11, 2, 0.6, C.TextWhite, 90)

	m.PrimaryPart = m:FindFirstChild("Platform") :: BasePart
	return m
end

-- The UPGRADE banner over a plot's crank station: two posts with a red cloth
-- banner reading "UPGRADE", the next station's name, price and XP per rep.
-- M4 makes it work and updates the text as the owner upgrades.
local function upgradeBanner(parent: Instance, ground: Vector3, facing: Vector3, nextIndex: number): Model
	local m = model(parent, "UpgradeBanner")
	m:SetAttribute("NextIndex", nextIndex)
	local root = CFrame.lookAt(ground, ground + facing) -- local -Z = toward the walkway
	local width = M.CrankRingRadius * 2 + 1
	local top = M.UpgradeBannerHeight
	for _, side in { -1, 1 } do
		block(m, "Post", V3(1.2, top + 2.4, 1.2), root * CFrame.new(side * width / 2, (top + 2.4) / 2, 0), C.WoodDark, { studs = true })
		block(m, "PostCap", V3(1.8, 1, 1.8), root * CFrame.new(side * width / 2, top + 2.9, 0), C.PadYellow, { studs = "top" })
	end
	block(m, "Rod", V3(width, 0.6, 0.6), root * CFrame.new(0, top + 1.8, 0), C.WoodDark, {})
	local cloth = block(m, "Cloth", V3(width - 1.6, 4.4, 0.3), root * CFrame.new(0, top - 0.6, 0), C.UpgradeBanner, { shadow = false })

	local gui = Instance.new("SurfaceGui")
	gui.Name = "BannerGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local function line(name: string, text: string, y: number, h: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.92, h)
		t.Position = UDim2.fromScale(0.04, y)
		t.FontFace = chunkyFont()
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		local st = Instance.new("UIStroke")
		st.Color = C.TextOutline
		st.Thickness = 4
		st.Parent = t
		t.Parent = gui
	end
	local nextDef = stations[nextIndex]
	if nextDef then
		line("Title", "UPGRADE", 0.04, 0.46, C.TextWhite)
		line("NextName", nextDef.Name .. "  " .. Fmt.money(nextDef.Price), 0.5, 0.26, C.PriceGreen)
		line("NextXp", "+" .. nextDef.XpPerRep .. " XP / rep", 0.76, 0.2, C.TextWhite)
	else
		line("Title", "MAXED!", 0.15, 0.6, C.TextWhite)
	end
	gui.Parent = cloth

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
		for _, row in { { "Title", "EXPAND PEN", 0.06, 0.5, C.TextWhite }, { "Price", "", 0.56, 0.38, C.PriceGreen } } do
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
	crankStation(plot, index, def, pos(M.CrankAcross, M.CrankIn), toWalkway)
	upgradeBanner(plot, pos(M.CrankAcross, M.CrankIn + M.UpgradeBannerBehind * def.Scale), toWalkway, index + 1)
end

-- M4: show a different ball on a plot's pedestal (past the last ball = "ALL BALLS!")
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
	local plot = model(parent, "Plot" .. i)
	plot:SetAttribute("PlotId", i)
	plot:SetAttribute("OwnerUserId", 0)
	local root, toWalkway = plotRoot(i)
	local function pos(across: number, inDepth: number, y: number?): Vector3
		return (root * CFrame.new(across, y or 0, inDepth)).Position
	end

	-- the player's own crank station, with the UPGRADE banner over it
	local station = stations[1]
	assert(station, "Config.CrankStations is empty")
	crankStation(plot, 1, station, pos(M.CrankAcross, M.CrankIn), toWalkway)
	upgradeBanner(plot, pos(M.CrankAcross, M.CrankIn + M.UpgradeBannerBehind), toWalkway, 2)

	-- the player's own Ball Shop + the next ball on its pedestal
	stall(plot, "BallShop", "BALL SHOP", pos(M.BallShopAcross, M.BallShopIn), toWalkway, M.StallSize, C.AwningA)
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
	surfaceText(sign, Enum.NormalId.Back, "Empty Plot", C.TextWhite)
	surfaceText(sign, Enum.NormalId.Front, "Empty Plot", C.TextWhite)

	-- M3: "Pen full!" over the gate (shown while a critter waits outside),
	-- the spot critters run in through, and the Expand Pen sign on the fence
	local full = billboard(sign, "PenFullSign", "Pen full!", 12, 3.4, 4.2, C.UpgradeBanner, 160)
	full.Enabled = false
	marker(pen, "GateSpot", root * CFrame.new(0, 0, zf))
	expandSign(pen, root * CFrame.new(M.ExpandSignAcross, 0, zf - 0.9))

	plot.PrimaryPart = sign
end

----------------------------------------------------------------------
-- The shared launch area: one launch pad and slingshot, one Sell stall
----------------------------------------------------------------------
local function buildLaunch(map: Instance)
	local rh = M.RidgeHeight
	local launch = folder(map, "Launch")

	-- launch pad (orange and yellow checker) in the middle of the valley edge
	local pad = model(launch, "LaunchPad")
	local ps = M.LaunchPadSize
	local pz = M.LaunchPadCenterZ
	checker(pad, -ps / 2, ps / 2, pz - ps / 2, pz + ps / 2, rh + 1, M.LaunchPadTile, function(ix, iz)
		return if (ix + iz) % 2 == 0 then C.PadOrange else C.PadYellow
	end)
	local zone = marker(launch, "PadZone", CFrame.new(0, rh + 5, pz), V3(ps, 8, ps))
	zone.CanTouch = true

	slingshot(launch, V3(0, rh + 1, M.SlingshotZ))

	-- the shared Sell stall, facing the walkway
	local sx = M.SellStallX
	stall(launch, "SellStall", "SELL", V3(sx, rh, M.SellStallZ), V3(if sx < 0 then 1 else -1, 0, 0), M.SellStallSize, C.SellAwning)
end

local function buildSpawn(map: Instance)
	local spawnFolder = folder(map, "Spawn")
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
		cell("Value", "", 0.66, 0.31, C.PriceGreen, Enum.TextXAlignment.Right)
		row.Parent = list
	end

	gui.Parent = screen
	m.PrimaryPart = screen
end

local function buildLeaderboards(map: Instance, boards: { any }, rows: number)
	local f = folder(map, "Leaderboards")
	local count = #boards
	local y = M.RidgeHeight + M.LeaderboardBottom + M.LeaderboardHeight / 2
	local z = -ridgeDepth + 0.5
	for i, def in boards do
		local x = (i - (count + 1) / 2) * M.LeaderboardSpacing
		leaderboard(f, def, rows, V3(x, y, z))
	end
end

----------------------------------------------------------------------
-- Ridge and valley
----------------------------------------------------------------------
local function buildRidge(map: Instance, halfW: number, padXs: { number })
	local rh = M.RidgeHeight
	local ridge = folder(map, "Ridge")
	boxAt(ridge, "RidgeBody", V3(-halfW, -1, -ridgeDepth), V3(halfW, rh - 1, 0), C.Dirt, { studs = true })
	local tiles = folder(ridge, "Ground")
	checker(tiles, -halfW, halfW, -ridgeDepth, 0, rh, M.RidgeTileSize, function(ix, iz)
		return if (ix + iz) % 2 == 0 then C.Grass else C.GrassAlt
	end)

	-- grass drips over the ridge's front face
	local x = -halfW
	while x < halfW do
		if rand() < 0.6 then
			local w = randInt(2, 5) * 4
			local dh = randInt(1, 3) * 3
			block(ridge, "GrassDrip", V3(w, dh, 1), CFrame.new(math.min(x + w / 2, halfW - w / 2), rh - dh / 2, 0.5), C.CliffGrass, { studs = true, shadow = false })
		end
		x += 32
	end

	-- fence along the ridge edge with a gap for the launch pad
	local edge = folder(ridge, "EdgeFence")
	local gap = M.LaunchPadSize / 2 + 1
	table.sort(padXs)
	local start = -halfW
	for _, px in padXs do
		fence(edge, V3(start, rh, -1), V3(px - gap, rh, -1))
		start = px + gap
	end
	fence(edge, V3(start, rh, -1), V3(halfW, rh, -1))

	-- invisible wall so nobody walks off the edge
	local barrier = boxAt(ridge, "EdgeBarrier", V3(-halfW, rh, 0), V3(halfW, rh + M.EdgeBarrierHeight, 1), Color3.new(1, 1, 1), { transparency = 1, shadow = false })
	barrier.CanQuery = false
	barrier.CanTouch = false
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

local function buildValley(map: Instance, halfW: number, bands: { any })
	local valley = folder(map, "Valley")
	local ground = folder(valley, "Ground")
	checker(ground, -halfW, halfW, 0, M.ValleyLength, 0, M.ValleyTileSize, function(ix, iz, cz)
		local b = bandAt(bands, cz)
		return if (ix + iz) % 2 == 0 then b.GroundA else b.GroundB
	end)
	-- solid base under the tiles
	boxAt(valley, "Underground", V3(-halfW, -20, 0), V3(halfW, -1, M.ValleyLength), C.Dirt, {})

	local bandsFolder = folder(valley, "Bands")
	local propsFolder = folder(valley, "Props")
	for i, b in bands do
		local f = folder(bandsFolder, b.Name)
		f:SetAttribute("BandIndex", i)
		f:SetAttribute("Start", b.Start)
		local nextStart = if bands[i + 1] then bands[i + 1].Start else M.ValleyLength
		f:SetAttribute("End", nextStart)

		block(f, "Line", V3(halfW * 2, 0.2, 2), CFrame.new(0, 0.1, b.Start), C.Line, { collide = false, shadow = false })
		for _, lx in M.BandLabelXs do
			local anchor = marker(f, "LabelAnchor", CFrame.new(lx, M.BandLabelHeight, b.Start))
			billboard(anchor, "BandLabel", b.Name, 40, 10, 0, C.TextWhite, 2500)
		end

		local build = PROPS[b.Prop]
		if build then
			for _, side in { -1, 1 } do
				for _ = 1, propsPerSide do
					local px = side * (halfW - randRange(6, 14))
					local pz = randRange(b.Start + 10, math.max(b.Start + 11, nextStart - 10))
					build(propsFolder, V3(px, 0, pz))
				end
			end
		end
	end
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
	balls = config.WreckingBalls
	stations = config.CrankStations
	propsPerSide = config.PropsPerBandSide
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

	buildRidge(map, halfW, { 0 })
	buildLaunch(map)
	local plots = folder(map, "Plots")
	for i = 1, M.PlotCount do
		buildPlot(plots, i)
	end
	buildSpawn(map)
	buildLeaderboards(map, config.Leaderboards, config.LeaderboardRows)
	buildValley(map, halfW, config.Bands)
	buildCliffs(map, halfW)
	buildSky(map, halfW)
	setupLighting(lightingRef, config.Lighting)

	map.Parent = workspaceRef
	return map
end

return MapBuilder
