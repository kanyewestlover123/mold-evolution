--!strict
-- SeedLooks (S23): voxel looks for the ten seeds added in S17, so every one of the
-- 15 seeds has its own model (the first five keep their S10 Blender looks in
-- Config.VisualFinish.Assets). Same piece format as those assets:
--   { Name, Size (x the seed's diameter), At (x diameter), Color, Tilt (radians round Z) }
-- The seed's tip points along +Z and its top is +Y. Pieces named "Orbit" circle the
-- seed (SeedModels.place). Colours come from Config.Seeds (Color) plus the picks
-- below, so changing a seed's Color in Config recolours its body.
-- Presentation only: nothing here changes a seed's price, luck or size.

local SeedLooks = {}

local V3 = Vector3.new
local RGB = Color3.fromRGB

local function lighter(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end
local function darker(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

-- the chunky seed every look starts from
local function body(list: { any }, color: Color3)
	table.insert(list, { Name = "Core", Size = V3(0.66, 0.62, 0.82), At = V3(0, 0, 0), Color = color, Tilt = 0 })
	table.insert(list, { Name = "Back", Size = V3(0.5, 0.48, 0.28), At = V3(0, 0, -0.51), Color = color, Tilt = 0 })
	table.insert(list, { Name = "Tip", Size = V3(0.48, 0.45, 0.32), At = V3(0, -0.02, 0.54), Color = darker(color, 0.12), Tilt = 0 })
	table.insert(list, { Name = "TipPoint", Size = V3(0.24, 0.24, 0.18), At = V3(0, -0.02, 0.78), Color = darker(color, 0.12), Tilt = 0 })
end

-- decorations are drawn this much bigger than their numbers below, so each seed's
-- signature part (flame, crescent, crystals...) reads at shop-card size
local DECOR = 1.4
local function add(list: { any }, name: string, size: Vector3, at: Vector3, color: Color3, tilt: number?)
	table.insert(list, { Name = name, Size = size * DECOR, At = at, Color = color, Tilt = tilt or 0 })
end

-- a ring of `n` Orbit bits round the seed's long axis
local function ring(list: { any }, n: number, radius: number, color: Color3, size: Vector3)
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		add(list, "Orbit", size, V3(math.cos(a) * radius, math.sin(a) * radius, -0.05), color, a - math.pi / 2)
	end
end

local BUILD: { [string]: (Color3) -> { any } } = {}

BUILD.Ember = function(c)
	local l = {}
	body(l, c)
	local coal = RGB(255, 226, 92)
	add(l, "Crack", V3(0.08, 0.05, 0.7), V3(-0.16, 0.315, 0.02), darker(c, 0.35), 0.1)
	add(l, "Crack", V3(0.08, 0.05, 0.5), V3(0.18, 0.315, -0.08), darker(c, 0.35), -0.1)
	add(l, "Flame", V3(0.34, 0.34, 0.34), V3(0, 0.42, -0.05), RGB(255, 150, 40), 0.785)
	add(l, "Flame", V3(0.24, 0.28, 0.24), V3(0.02, 0.62, -0.05), RGB(255, 205, 60), 0.6)
	add(l, "Flame", V3(0.14, 0.2, 0.14), V3(0.06, 0.78, -0.05), coal, 0.4)
	add(l, "SideFlame", V3(0.16, 0.2, 0.16), V3(-0.3, 0.36, 0.2), RGB(255, 170, 50), 0.5)
	add(l, "SideFlame", V3(0.16, 0.2, 0.16), V3(0.3, 0.36, -0.25), RGB(255, 170, 50), -0.5)
	add(l, "Coal", V3(0.1, 0.1, 0.1), V3(-0.34, 0.05, 0.25), coal, 0.785)
	add(l, "Coal", V3(0.1, 0.1, 0.1), V3(0.34, -0.08, -0.15), coal, 0.785)
	return l
end

BUILD.Frostbite = function(c)
	local l = {}
	body(l, c)
	local snow, ice = RGB(250, 253, 255), RGB(200, 240, 255)
	add(l, "SnowCap", V3(0.6, 0.12, 0.74), V3(0, 0.34, -0.02), snow)
	add(l, "SnowDrip", V3(0.12, 0.18, 0.12), V3(-0.28, 0.22, 0.2), snow)
	add(l, "SnowDrip", V3(0.12, 0.14, 0.12), V3(0.28, 0.24, -0.18), snow)
	add(l, "Spike", V3(0.14, 0.42, 0.14), V3(-0.12, 0.56, -0.12), ice, 0.25)
	add(l, "Spike", V3(0.12, 0.32, 0.12), V3(0.14, 0.52, 0.08), ice, -0.3)
	add(l, "Spike", V3(0.1, 0.26, 0.1), V3(0.02, 0.48, -0.36), lighter(ice, 0.4), 0.05)
	add(l, "Flake", V3(0.26, 0.05, 0.05), V3(0.34, 0, 0.18), snow, 0.785)
	add(l, "Flake", V3(0.26, 0.05, 0.05), V3(0.34, 0, 0.18), snow, -0.785)
	add(l, "Flake", V3(0.26, 0.05, 0.05), V3(-0.34, -0.04, -0.2), snow, 0.785)
	add(l, "Flake", V3(0.26, 0.05, 0.05), V3(-0.34, -0.04, -0.2), snow, -0.785)
	return l
end

BUILD.Harvest = function(c)
	local l = {}
	body(l, c)
	local rib, stem, leaf, wheat = darker(c, 0.2), RGB(120, 84, 46), RGB(110, 200, 70), RGB(245, 210, 110)
	add(l, "Rib", V3(0.07, 0.05, 0.84), V3(-0.2, 0.315, 0), rib)
	add(l, "Rib", V3(0.07, 0.05, 0.84), V3(0, 0.315, 0), rib)
	add(l, "Rib", V3(0.07, 0.05, 0.84), V3(0.2, 0.315, 0), rib)
	add(l, "Stem", V3(0.12, 0.26, 0.12), V3(0, 0.44, -0.4), stem, 0.25)
	add(l, "Leaf", V3(0.3, 0.06, 0.2), V3(0.16, 0.42, -0.36), leaf, -0.35)
	add(l, "Stalk", V3(0.04, 0.42, 0.04), V3(-0.22, 0.5, 0.1), wheat, 0.3)
	add(l, "Grain", V3(0.1, 0.18, 0.1), V3(-0.3, 0.74, 0.1), wheat, 0.3)
	add(l, "Stalk", V3(0.04, 0.34, 0.04), V3(-0.1, 0.46, 0.22), wheat, 0.1)
	add(l, "Grain", V3(0.1, 0.16, 0.1), V3(-0.12, 0.66, 0.22), wheat, 0.1)
	return l
end

BUILD.Pearl = function(c)
	local l = {}
	body(l, c)
	local shell, pink, pearl = RGB(255, 228, 214), RGB(255, 190, 200), RGB(255, 255, 255)
	add(l, "Shell", V3(0.08, 0.5, 0.74), V3(-0.37, 0.02, 0), shell, -0.12)
	add(l, "Shell", V3(0.08, 0.5, 0.74), V3(0.37, 0.02, 0), shell, 0.12)
	add(l, "ShellRim", V3(0.06, 0.06, 0.7), V3(-0.4, 0.28, 0), pink, -0.12)
	add(l, "ShellRim", V3(0.06, 0.06, 0.7), V3(0.4, 0.28, 0), pink, 0.12)
	add(l, "Pearl", V3(0.3, 0.3, 0.3), V3(0, 0.46, 0), pearl)
	add(l, "PearlShine", V3(0.1, 0.1, 0.06), V3(-0.07, 0.54, 0.15), RGB(220, 240, 255))
	add(l, "SmallPearl", V3(0.12, 0.12, 0.12), V3(0.18, 0.36, -0.3), pearl)
	add(l, "SmallPearl", V3(0.1, 0.1, 0.1), V3(-0.16, 0.36, 0.3), pearl)
	return l
end

BUILD.Candy = function(c)
	local l = {}
	body(l, c)
	local white, wrap = RGB(255, 255, 255), RGB(255, 225, 80)
	for i = -1, 1 do
		add(l, "Stripe", V3(0.08, 0.05, 0.9), V3(i * 0.2, 0.315, 0), white, 0)
	end
	add(l, "Band", V3(0.7, 0.66, 0.08), V3(0, 0, 0.2), white)
	add(l, "Band", V3(0.7, 0.66, 0.08), V3(0, 0, -0.22), white)
	add(l, "WrapFront", V3(0.5, 0.18, 0.18), V3(0, 0, 0.95), wrap, 0.4)
	add(l, "WrapFront", V3(0.5, 0.18, 0.18), V3(0, 0, 0.95), wrap, -0.4)
	add(l, "WrapBack", V3(0.5, 0.18, 0.18), V3(0, 0, -0.72), wrap, 0.4)
	add(l, "WrapBack", V3(0.5, 0.18, 0.18), V3(0, 0, -0.72), wrap, -0.4)
	add(l, "Sprinkle", V3(0.12, 0.05, 0.05), V3(-0.1, 0.35, 0.3), RGB(120, 220, 255), 0.5)
	add(l, "Sprinkle", V3(0.12, 0.05, 0.05), V3(0.12, 0.35, -0.3), RGB(140, 240, 110), -0.5)
	return l
end

BUILD.Geode = function(c)
	local l = {}
	local rock = RGB(170, 160, 182)
	body(l, rock)
	local crystal, light = c, lighter(c, 0.45)
	add(l, "Hollow", V3(0.46, 0.06, 0.6), V3(0, 0.3, 0), darker(c, 0.15))
	add(l, "Crystal", V3(0.16, 0.44, 0.16), V3(0, 0.5, 0), crystal, 0.1)
	add(l, "Crystal", V3(0.13, 0.34, 0.13), V3(-0.13, 0.44, 0.14), light, 0.45)
	add(l, "Crystal", V3(0.13, 0.3, 0.13), V3(0.14, 0.42, -0.12), light, -0.45)
	add(l, "Crystal", V3(0.11, 0.26, 0.11), V3(0.12, 0.4, 0.2), crystal, -0.6)
	add(l, "Crystal", V3(0.11, 0.24, 0.11), V3(-0.12, 0.38, -0.2), crystal, 0.6)
	add(l, "Chip", V3(0.12, 0.12, 0.12), V3(-0.34, -0.1, 0.18), darker(rock, 0.12), 0.785)
	add(l, "Chip", V3(0.1, 0.1, 0.1), V3(0.34, 0.1, -0.22), darker(rock, 0.12), 0.785)
	return l
end

BUILD.Thunder = function(c)
	local l = {}
	body(l, c)
	local cloud, bolt, blue = RGB(240, 246, 255), RGB(255, 255, 255), RGB(90, 180, 255)
	add(l, "Cloud", V3(0.5, 0.2, 0.42), V3(0, 0.4, -0.1), cloud)
	add(l, "Cloud", V3(0.3, 0.2, 0.3), V3(-0.18, 0.5, 0), cloud)
	add(l, "Cloud", V3(0.28, 0.18, 0.28), V3(0.17, 0.5, -0.18), cloud)
	-- a zigzag bolt down each side
	for _, side in { -1, 1 } do
		local x = side * 0.34
		add(l, "Bolt", V3(0.05, 0.24, 0.1), V3(x, 0.16, 0.1), blue, side * 0.5)
		add(l, "Bolt", V3(0.05, 0.08, 0.26), V3(x, 0.03, 0.02), blue, 0)
		add(l, "Bolt", V3(0.05, 0.24, 0.1), V3(x, -0.12, -0.08), blue, side * 0.5)
	end
	add(l, "Spark", V3(0.1, 0.1, 0.1), V3(0.06, 0.66, 0.16), bolt, 0.785)
	return l
end

BUILD.Moon = function(c)
	local l = {}
	body(l, c)
	local crater, gold, star = darker(c, 0.16), RGB(255, 215, 80), RGB(255, 245, 170)
	add(l, "Crater", V3(0.18, 0.04, 0.18), V3(-0.15, 0.315, 0.18), crater)
	add(l, "Crater", V3(0.12, 0.04, 0.12), V3(0.17, 0.315, -0.12), crater)
	add(l, "Crater", V3(0.1, 0.04, 0.1), V3(-0.06, 0.315, -0.3), crater)
	add(l, "Crater", V3(0.04, 0.14, 0.14), V3(0.335, 0.04, 0.12), crater)
	-- a gold crescent standing on top (five blocks bent round)
	for i = -2, 2 do
		local a = i * 0.42
		add(l, "Crescent", V3(0.08, 0.14, 0.12), V3(0, 0.62 + math.cos(a) * 0.2 - 0.2, math.sin(a) * 0.22), gold, 0)
	end
	add(l, "Star", V3(0.1, 0.1, 0.06), V3(0.3, 0.42, 0.3), star, 0.785)
	add(l, "Star", V3(0.08, 0.08, 0.06), V3(-0.3, 0.46, -0.24), star, 0.785)
	return l
end

BUILD.Dream = function(c)
	local l = {}
	body(l, c)
	local puff, star, blue = RGB(255, 255, 255), RGB(255, 236, 120), RGB(170, 215, 255)
	add(l, "Puff", V3(0.3, 0.24, 0.3), V3(-0.3, 0.26, 0.2), puff)
	add(l, "Puff", V3(0.26, 0.22, 0.26), V3(0.3, 0.24, -0.2), puff)
	add(l, "Puff", V3(0.24, 0.2, 0.24), V3(0.06, 0.38, -0.36), puff)
	add(l, "Nightcap", V3(0.3, 0.16, 0.3), V3(0, 0.4, 0.05), blue, 0.2)
	add(l, "Nightcap", V3(0.18, 0.14, 0.18), V3(0.08, 0.52, 0.05), blue, 0.5)
	add(l, "Pompom", V3(0.12, 0.12, 0.12), V3(0.16, 0.6, 0.05), puff)
	ring(l, 6, 0.62, star, V3(0.12, 0.12, 0.08))
	return l
end

BUILD.Genesis = function(c)
	local l = {}
	body(l, c)
	local trunk, leaf, leaf2, spark = RGB(150, 100, 55), RGB(100, 210, 70), RGB(150, 235, 90), RGB(255, 255, 230)
	add(l, "Trunk", V3(0.1, 0.3, 0.1), V3(0, 0.44, 0), trunk)
	add(l, "Leaves", V3(0.36, 0.2, 0.36), V3(0, 0.64, 0), leaf)
	add(l, "Leaves", V3(0.22, 0.16, 0.22), V3(0, 0.78, 0), leaf2)
	add(l, "Leaves", V3(0.16, 0.12, 0.16), V3(0.2, 0.6, 0.12), leaf2)
	add(l, "Shine", V3(0.06, 0.06, 0.6), V3(-0.2, 0.315, 0), lighter(c, 0.5))
	ring(l, 10, 0.68, RGB(255, 200, 40), V3(0.16, 0.26, 0.1))
	add(l, "Spark", V3(0.08, 0.08, 0.08), V3(0.28, 0.4, 0.34), spark, 0.785)
	return l
end

-- The pieces for `look` ("Ember", ...), or nil if it isn't one of these.
function SeedLooks.pieces(look: string, color: Color3): { any }?
	local build = BUILD[look]
	return if build then build(color) else nil
end

function SeedLooks.has(look: string): boolean
	return BUILD[look] ~= nil
end

return SeedLooks
