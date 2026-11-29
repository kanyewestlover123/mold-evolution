--!strict
-- CastleModels: builds a blocky voxel castle (Hut, Keep or Fortress shape) in a band's look and size.
-- Every piece is its own chunk, so breaking a castle is just letting the chunks
-- fly apart (no real breakable walls, they lag on phones).
-- Used by CastleClient (each player only builds their own castles).
--
-- The model: Root (invisible, at the castle's feet) + parts named "Chunk".
-- Local -Z = the castle's front (the door faces the launch pad).

local CastleModels = {}

local V3 = Vector3.new

local CREAM = Color3.fromRGB(255, 250, 235)
local CLOUD = Color3.fromRGB(255, 255, 255)

type Ctx = { m: Model, s: number, lift: number, cf: CFrame }

local function chunk(ctx: Ctx, size: Vector3, pos: Vector3, color: Color3, studs: boolean?)
	local p = Instance.new("Part")
	p.Name = "Chunk"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size * ctx.s
	p.CFrame = ctx.cf * CFrame.new(pos * ctx.s + V3(0, ctx.lift, 0))
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ctx.m
end

-- Four walls with a barred door in the front. w = width, h = height, t = thickness.
local function walls(ctx: Ctx, look: any, w: number, h: number, door: number)
	local t = 1
	local half = w / 2 - t / 2
	chunk(ctx, V3(w, h, t), V3(0, h / 2, half), look.Wall, true)
	chunk(ctx, V3(t, h, w - 2 * t), V3(-half, h / 2, 0), look.Wall, true)
	chunk(ctx, V3(t, h, w - 2 * t), V3(half, h / 2, 0), look.Wall, true)
	local side = (w - door) / 2
	chunk(ctx, V3(side, h, t), V3(-(door + side) / 2, h / 2, -half), look.Wall, true)
	chunk(ctx, V3(side, h, t), V3((door + side) / 2, h / 2, -half), look.Wall, true)
	local doorH = math.min(h - 1, door * 1.4)
	chunk(ctx, V3(door, h - doorH, t), V3(0, doorH + (h - doorH) / 2, -half), look.Wall, true)
	-- cage bars in the doorway (the critter is locked inside)
	for i = -1, 1 do
		chunk(ctx, V3(0.35, doorH, 0.35), V3(i * door / 3.2, doorH / 2, -half), look.Trim)
	end
end

local function flag(ctx: Ctx, look: any, pos: Vector3, pole: number)
	chunk(ctx, V3(0.3, pole, 0.3), pos + V3(0, pole / 2, 0), look.Trim)
	chunk(ctx, V3(1.7, 1.1, 0.15), pos + V3(0.95, pole - 0.6, 0), look.Flag)
end

-- Stacked slabs that get smaller toward the top (blocky pointed roof)
local function stackRoof(ctx: Ctx, look: any, pos: Vector3, widths: { number }, slab: number)
	for i, w in widths do
		chunk(ctx, V3(w, slab, w), pos + V3(0, slab * (i - 0.5), 0), look.Roof, true)
	end
end

local function merlons(ctx: Ctx, look: any, spots: { Vector3 })
	for _, p in spots do
		chunk(ctx, V3(1.4, 1.2, 1.4), p, look.Trim, true)
	end
end

local function cloudBase(ctx: Ctx, w: number)
	-- the castle floats on a blocky cloud (drawn below the lifted castle)
	local function puff(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Name = "Chunk"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size * ctx.s
		p.CFrame = ctx.cf * CFrame.new(pos * ctx.s)
		p.Color = CLOUD
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = ctx.m
	end
	puff(V3(w + 3, 2.2, w + 3), V3(0, 1.6, 0))
	puff(V3(w * 0.55, 2, w * 0.7), V3(-(w + 3) / 2, 1.2, 0.5))
	puff(V3(w * 0.55, 2, w * 0.7), V3((w + 3) / 2, 1.4, -0.5))
	puff(V3(w * 0.7, 1.6, w * 0.45), V3(0.5, 0.9, -(w + 3) / 2))
end

-- band: 1..6 (its look, Style and Scale come from Config.BandCastleLooks). at: where its feet go.
function CastleModels.build(cfg: any, band: number, at: CFrame): Model
	local look = cfg.BandCastleLooks[band] or cfg.BandCastleLooks[1]
	local sizeIndex = if look.Style == "Hut" then 1 elseif look.Style == "Keep" then 2 else 3
	local m = Instance.new("Model")
	m.Name = "Castle_" .. band
	local s = look.Scale
	local lift = if look.OnCloud then 3 * s else 0
	local ctx: Ctx = { m = m, s = s, lift = lift, cf = at }

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = V3(1, 1, 1)
	root.CFrame = at
	root.Parent = m
	m.PrimaryPart = root

	local footprint: number
	local top: number
	if sizeIndex == 1 then
		-- Hut: little square house with a stepped roof
		footprint = 8
		walls(ctx, look, 8, 5, 2.4)
		stackRoof(ctx, look, V3(0, 5, 0), { 10, 7.6, 5.2, 2.8 }, 1.2)
		flag(ctx, look, V3(0, 9.8, 0), 2.6)
		top = 12.4
	elseif sizeIndex == 2 then
		-- Keep: taller walls, battlements, two front towers
		footprint = 10
		walls(ctx, look, 10, 7, 3)
		chunk(ctx, V3(9, 0.6, 9), V3(0, 7.3, 0), look.Wall, true)
		merlons(ctx, look, {
			V3(-4.5, 7.9, -4.5), V3(0, 7.9, -4.5), V3(4.5, 7.9, -4.5),
			V3(-4.5, 7.9, 4.5), V3(0, 7.9, 4.5), V3(4.5, 7.9, 4.5),
			V3(-4.5, 7.9, 0), V3(4.5, 7.9, 0),
		})
		for _, x in { -5, 5 } do
			chunk(ctx, V3(3, 9, 3), V3(x, 4.5, -5), look.Trim, true)
			stackRoof(ctx, look, V3(x, 9, -5), { 3.8, 2.4, 1.2 }, 1)
		end
		flag(ctx, look, V3(0, 7.6, 2), 3.5)
		top = 11.1
	else
		-- Fortress: big walls, four corner towers and a keep on top
		footprint = 12
		walls(ctx, look, 12, 8, 3.4)
		chunk(ctx, V3(11, 0.6, 11), V3(0, 8.3, 0), look.Wall, true)
		merlons(ctx, look, {
			V3(-2, 8.9, -5.5), V3(2, 8.9, -5.5), V3(-2, 8.9, 5.5), V3(2, 8.9, 5.5),
			V3(-5.5, 8.9, -2), V3(-5.5, 8.9, 2), V3(5.5, 8.9, -2), V3(5.5, 8.9, 2),
		})
		for _, x in { -6, 6 } do
			for _, z in { -6, 6 } do
				chunk(ctx, V3(3.6, 11, 3.6), V3(x, 5.5, z), look.Trim, true)
				stackRoof(ctx, look, V3(x, 11, z), { 4.4, 3, 1.6 }, 1)
			end
		end
		chunk(ctx, V3(5, 4, 5), V3(0, 10.6, 1), look.Wall, true)
		stackRoof(ctx, look, V3(0, 12.6, 1), { 6, 3.6, 1.6 }, 1)
		flag(ctx, look, V3(0, 15.6, 1), 3.2)
		top = 18.8
	end

	-- a few cream highlights so it doesn't look flat (window slits)
	chunk(ctx, V3(0.9, 0.9, 0.2), V3(-footprint / 4, footprint * 0.45, -footprint / 2 - 0.05), CREAM)
	chunk(ctx, V3(0.9, 0.9, 0.2), V3(footprint / 4, footprint * 0.45, -footprint / 2 - 0.05), CREAM)

	if look.OnCloud then
		cloudBase(ctx, footprint)
	end

	m:SetAttribute("Top", top * s + lift) -- height of the highest point
	m:SetAttribute("Width", (footprint + 4) * s)
	return m
end

return CastleModels
