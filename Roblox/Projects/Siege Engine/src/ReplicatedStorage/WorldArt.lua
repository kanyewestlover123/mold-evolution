--!strict
-- WorldArt: builds the S11 Blender-authored world models (stalls, trees, zone props,
-- trainers, fence posts) as native studded Parts. Geometry lives in WorldArtData
-- (generated from assets/s11/S11 world models.blend); placement and scale stay in
-- the callers and Config.WorldArt.
--
--   WorldArt.add(parent, "Tree", CFrame.new(pos), 1.2, palette)  -- adds parts to parent
--   WorldArt.model(parent, "Pine", cf, 1, palette)              -- wraps them in a Model
--
-- palette maps colour roles ("Wood", "Awning", "Frame"...) to Color3; missing roles
-- fall back to Config.Colors, then to a neutral wood colour.

local Data = require(script.Parent:WaitForChild("WorldArtData"))

local WorldArt = {}
WorldArt.Data = Data

local FALLBACK = Color3.fromRGB(196, 140, 78)

local function colorOf(c: any, palette: { [string]: Color3 }?, colors: { [string]: Color3 }?): Color3
	if type(c) == "string" then
		return (palette and palette[c]) or (colors and colors[c]) or FALLBACK
	end
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Adds every piece of `name` to `parent`. Returns the list of parts (first piece first).
-- scale: a number, or a Vector3 to stretch (X across, Y up, Z depth).
function WorldArt.add(parent: Instance, name: string, cf: CFrame, scale: number | Vector3, palette: { [string]: Color3 }?, colors: { [string]: Color3 }?, opts: { anchored: boolean?, shadow: boolean? }?): { BasePart }
	local pieces = Data[name]
	assert(pieces, "WorldArt: no model named " .. name)
	local o = opts or {}
	local made: { BasePart } = {}
	local k: Vector3 = if typeof(scale) == "Vector3" then scale :: Vector3 else Vector3.one * (scale :: number)
	for _, piece in pieces do
		local p = Instance.new("Part")
		p.Name = piece.n
		p.Size = Vector3.new(piece.s[1], piece.s[2], piece.s[3]) * k
		p.CFrame = cf * CFrame.new(piece.p[1] * k.X, piece.p[2] * k.Y, piece.p[3] * k.Z) * CFrame.Angles(piece.r[1], piece.r[2], piece.r[3])
		p.Color = colorOf(piece.c, palette, colors)
		local flags: string = piece.f
		p.Material = if flags:find("i") then Enum.Material.Ice else Enum.Material.Plastic
		local smooth = flags:find("s") ~= nil
		p.TopSurface = if smooth then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
		p.BottomSurface = if smooth then Enum.SurfaceType.Smooth else Enum.SurfaceType.Inlet
		local collide = flags:find("c") ~= nil
		p.Anchored = if o.anchored == nil then true else o.anchored
		p.CanCollide = collide
		p.CanTouch = collide
		p.CanQuery = collide
		p.CastShadow = if o.shadow == nil then true else o.shadow
		p.Parent = parent
		table.insert(made, p)
	end
	return made
end

function WorldArt.model(parent: Instance, name: string, cf: CFrame, scale: number | Vector3, palette: { [string]: Color3 }?, colors: { [string]: Color3 }?): Model
	local m = Instance.new("Model")
	m.Name = name
	local parts = WorldArt.add(m, name, cf, scale, palette, colors)
	m.PrimaryPart = parts[1]
	m:SetAttribute("Authored", true)
	m.Parent = parent
	return m
end

return WorldArt
