--!strict
-- CritterModels: builds a cute blocky voxel critter from its Config entry.
-- Shapes: Quad (4 legs), Bird, Biped, Bug, Lizard, plus extras (ears, horns,
-- antlers, hump, mane, tail, wings, fluffy wool, claws, stinger).
-- Mutations: Golden paints it gold, Giant makes it bigger, Rainbow parts are
-- tagged "Paint" so the pen script can cycle their colour.
--
-- The model: Root (invisible, anchored, at the critter's feet; move this to move
-- the critter) + parts welded to it. Local -Z = the way it faces.

local CritterModels = {}

local V3 = Vector3.new
local EYE = Color3.fromRGB(35, 30, 45)
local CREAM = Color3.fromRGB(250, 240, 210)

-- def: one Config.Critters entry. mutation: one Config.Mutations entry or nil.
function CritterModels.build(def: any, mutation: any?, weather: any?, extra: number?): Model
	if def.Shape == "Plant" then
		local storage = game:GetService("ReplicatedStorage")
		local plants = require(storage:WaitForChild("PlantModels"))
		local config = require(storage:WaitForChild("Config"))
		local model = plants.build(config, def, mutation, 3, weather, extra) -- S21: extra = garden size
		plants.setEyes(model, true)
		return model
	end
	local scale = def.Size * (if mutation and mutation.Scale then mutation.Scale else 1)
	local golden = mutation ~= nil and mutation.Id == "Golden"
	local rainbow = mutation ~= nil and mutation.Id == "Rainbow"

	local m = Instance.new("Model")
	m.Name = def.Id

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = V3(1, 1, 1)
	root.CFrame = CFrame.new()
	root.Parent = m
	m.PrimaryPart = root

	local body = def.Body
	local accent = def.Accent
	local belly = def.Belly or body:Lerp(Color3.new(1, 1, 1), 0.45)
	local dark = body:Lerp(Color3.new(0, 0, 0), 0.15)

	local function add(size: Vector3, pos: Vector3, color: Color3, opts: { eye: boolean?, studs: boolean?, rot: CFrame? }?)
		local o = opts or {}
		local p = Instance.new("Part")
		p.Name = if o.eye then "Eye" else "Bit"
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size * scale
		p.CFrame = CFrame.new(pos * scale) * (o.rot or CFrame.identity)
		p.Material = Enum.Material.Plastic
		p.TopSurface = if o.studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if o.eye then
			p.Color = EYE
		elseif golden then
			p.Color = mutation.Color:Lerp(color, 0.15)
			p.Reflectance = 0.15
		else
			p.Color = color
		end
		if rainbow and not o.eye then
			p:SetAttribute("Paint", true)
		end
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end

	local function eyes(y: number, z: number, spread: number)
		add(V3(0.32, 0.42, 0.1), V3(-spread, y, z), EYE, { eye = true })
		add(V3(0.32, 0.42, 0.1), V3(spread, y, z), EYE, { eye = true })
	end

	local shape = def.Shape
	if shape == "Quad" then
		local fluffy = def.Fluffy == true
		add(if fluffy then V3(2.8, 2, 3.4) else V3(2.4, 1.6, 3.2), V3(0, 1.9, 0), body, { studs = true })
		if fluffy then
			add(V3(2.2, 0.8, 2.6), V3(0, 3.1, 0.1), body, { studs = true })
		end
		add(V3(1.6, 1.5, 1.5), V3(0, 2.95, -1.95), body)
		eyes(3.1, -2.71, 0.4)
		add(V3(0.9, 0.6, 0.35), V3(0, 2.55, -2.8), def.Belly or accent)
		for _, x in { -0.8, 0.8 } do
			for _, z in { -1.1, 1.1 } do
				add(V3(0.6, 1.2, 0.6), V3(x, 0.6, z), dark)
			end
		end
		if def.Ears == "Up" then
			add(V3(0.4, 0.6, 0.25), V3(-0.55, 3.95, -1.75), body)
			add(V3(0.4, 0.6, 0.25), V3(0.55, 3.95, -1.75), body)
		elseif def.Ears == "Floppy" then
			add(V3(0.25, 0.7, 0.5), V3(-0.92, 3.0, -1.8), accent)
			add(V3(0.25, 0.7, 0.5), V3(0.92, 3.0, -1.8), accent)
		end
		if def.Horns then
			add(V3(0.25, 0.6, 0.25), V3(-0.45, 4.0, -2.05), CREAM)
			add(V3(0.25, 0.6, 0.25), V3(0.45, 4.0, -2.05), CREAM)
		end
		if def.Antlers then
			for _, x in { -0.5, 0.5 } do
				add(V3(0.25, 1.2, 0.25), V3(x, 4.25, -1.75), CREAM)
				add(V3(0.6, 0.25, 0.25), V3(x * 1.6, 4.55, -1.75), CREAM)
			end
		end
		if def.Hump then
			add(V3(1.6, 0.9, 1.4), V3(0, 3.1, 0.2), body, { studs = true })
		end
		if def.Mane then
			add(V3(0.6, 1.1, 2.6), V3(0, 3.0, -0.4), accent)
		end
		if def.Tail == "Short" then
			add(V3(0.5, 0.5, 0.5), V3(0, 2.3, 1.8), body)
		elseif def.Tail == "Bushy" then
			add(V3(0.8, 0.8, 1.3), V3(0, 2.4, 2.2), body)
			add(V3(0.8, 0.8, 0.5), V3(0, 2.4, 3.05), accent)
		elseif def.Tail == "Long" then
			add(V3(0.3, 0.3, 1.8), V3(0, 2.1, 2.4), body)
			add(V3(0.5, 0.5, 0.5), V3(0, 2.1, 3.4), accent)
		end
		if def.Wings then
			add(V3(2.4, 0.25, 1.6), V3(-2.2, 3.0, 0.1), accent, { rot = CFrame.Angles(0, 0, 0.4) })
			add(V3(2.4, 0.25, 1.6), V3(2.2, 3.0, 0.1), accent, { rot = CFrame.Angles(0, 0, -0.4) })
		end
	elseif shape == "Bird" then
		add(V3(2, 2, 2), V3(0, 1.7, 0), body, { studs = true })
		if def.Belly then
			add(V3(1.4, 1.4, 0.15), V3(0, 1.6, -1.05), def.Belly)
		end
		add(V3(1.6, 1.4, 1.4), V3(0, 3.3, -0.2), body)
		eyes(3.45, -0.93, 0.38)
		add(V3(0.5, 0.35, 0.5), V3(0, 3.15, -1.1), accent)
		for _, x in { -0.45, 0.45 } do
			add(V3(0.25, 0.7, 0.25), V3(x, 0.35, 0), accent)
			add(V3(0.5, 0.15, 0.6), V3(x, 0.08, -0.15), accent)
		end
		if def.Wings then
			add(V3(2.4, 0.25, 1.6), V3(-2.0, 2.4, 0.2), accent, { rot = CFrame.Angles(0, 0, 0.45) })
			add(V3(2.4, 0.25, 1.6), V3(2.0, 2.4, 0.2), accent, { rot = CFrame.Angles(0, 0, -0.45) })
		else
			add(V3(0.25, 1.2, 1.4), V3(-1.1, 1.9, 0.1), dark)
			add(V3(0.25, 1.2, 1.4), V3(1.1, 1.9, 0.1), dark)
		end
		if def.Ears == "Tufts" then
			add(V3(0.3, 0.5, 0.3), V3(-0.5, 4.2, -0.2), body)
			add(V3(0.3, 0.5, 0.3), V3(0.5, 4.2, -0.2), body)
		end
		if def.Tail == "Long" then
			add(V3(0.9, 0.2, 1.8), V3(0, 1.8, 1.8), accent, { rot = CFrame.Angles(0.35, 0, 0) })
		end
	elseif shape == "Biped" then
		local fluffy = def.Fluffy == true
		for _, x in { -0.55, 0.55 } do
			add(V3(0.8, 1.4, 0.8), V3(x, 0.7, 0), dark)
		end
		add(if fluffy then V3(2.6, 2.4, 1.9) else V3(2.2, 2.2, 1.6), V3(0, 2.5, 0), body, { studs = true })
		add(V3(1.4, 1.4, 0.15), V3(0, 2.4, if fluffy then -0.98 else -0.83), belly)
		local armX = if fluffy then 1.65 else 1.45
		add(V3(0.6, 1.6, 0.6), V3(-armX, 2.6, 0), body)
		add(V3(0.6, 1.6, 0.6), V3(armX, 2.6, 0), body)
		add(V3(1.7, 1.5, 1.5), V3(0, 4.35, 0), body)
		eyes(4.45, -0.77, 0.4)
		add(V3(0.7, 0.45, 0.3), V3(0, 4.1, -0.85), accent)
		if def.Ears == "Up" then
			add(V3(0.35, 0.5, 0.25), V3(-0.55, 5.35, 0), body)
			add(V3(0.35, 0.5, 0.25), V3(0.55, 5.35, 0), body)
		end
		if def.Horns then
			add(V3(0.3, 0.7, 0.3), V3(-0.6, 5.45, 0), accent)
			add(V3(0.3, 0.7, 0.3), V3(0.6, 5.45, 0), accent)
		end
	elseif shape == "Bug" then
		add(V3(2.4, 0.9, 2.6), V3(0, 1.0, 0.2), body, { studs = true })
		add(V3(1.4, 0.8, 1.0), V3(0, 1.1, -1.5), body)
		eyes(1.35, -2.02, 0.35)
		for _, z in { -0.6, 0.2, 1.0 } do
			add(V3(1.2, 0.25, 0.25), V3(-1.6, 0.5, z), dark)
			add(V3(1.2, 0.25, 0.25), V3(1.6, 0.5, z), dark)
		end
		if def.Claws then
			for _, x in { -1, 1 } do
				add(V3(0.35, 0.35, 1.0), V3(x * 0.9, 1.0, -2.1), dark)
				add(V3(0.8, 0.6, 0.7), V3(x * 1.0, 1.0, -2.8), accent)
			end
		end
		if def.Stinger then
			add(V3(0.6, 0.6, 0.6), V3(0, 1.5, 1.7), body)
			add(V3(0.6, 0.6, 0.6), V3(0, 2.2, 1.9), body)
			add(V3(0.6, 0.6, 0.6), V3(0, 2.9, 1.6), body)
			add(V3(0.4, 0.6, 0.4), V3(0, 3.1, 1.0), accent)
		end
	else -- Lizard
		add(V3(1.5, 1.0, 3.2), V3(0, 0.95, 0), body, { studs = true })
		add(V3(0.6, 0.15, 2.4), V3(0, 1.5, 0), accent)
		add(V3(1.3, 1.0, 1.4), V3(0, 1.2, -2.2), body)
		eyes(1.45, -2.92, 0.35)
		if def.Legs ~= false then
			for _, x in { -0.9, 0.9 } do
				for _, z in { -1.0, 1.0 } do
					add(V3(0.45, 0.55, 0.45), V3(x, 0.28, z), dark)
				end
			end
		end
		if def.Tail == "Long" then
			add(V3(0.8, 0.6, 2.4), V3(0, 0.75, 2.7), body)
			add(V3(0.5, 0.4, 1.2), V3(0, 0.65, 4.4), accent)
		else
			add(V3(0.8, 0.5, 0.8), V3(0, 0.8, 1.9), body)
		end
	end

	m:SetAttribute("Scale", scale)
	return m
end

-- Move a critter built above (cheap: only the Root moves, the rest is welded on)
function CritterModels.place(m: Model, cf: CFrame)
	local root = m.PrimaryPart
	if root then
		root.CFrame = cf
	end
end

return CritterModels
