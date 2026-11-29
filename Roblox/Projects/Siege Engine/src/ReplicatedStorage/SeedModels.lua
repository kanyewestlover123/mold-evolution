--!strict
-- SeedModels (S1, replaced BallModels): builds the look of each seed, so the
-- seed in your hand, the flight, the Seed Shop cards and the pedestal all
-- draw it the same way. Blocky voxel seeds with studs, flat bright colours.
-- Each seed's Look comes from Config.Seeds:
--   Plain    brown seed with light stripes (Basic)
--   Sprout   green seed with a little leaf sprout on top (Sprouty)
--   Golden   shiny gold with sparkles (Golden)
--   Crystal  pale ice-blue with crystal points (Crystal)
--   Cosmic   purple with yellow star dots and pink sparkles (Cosmic)
--
--   local m = SeedModels.build(Config, index)   -- a Model with a "Core" part
--   SeedModels.place(m, cframe)                  -- move it (all parts follow)
--   SeedModels.setTransparency(m, 0.5)           -- dim it (the pedestal)

local SeedModels = {}
SeedModels.Looks = nil :: any -- S23: the SeedLooks module (found on first use; tests set it)

local V3 = Vector3.new

local function part(m: Model, name: string, size: Vector3, color: Color3, offset: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p:SetAttribute("Offset", offset)
	p.Parent = m
	return p
end

local function darker(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

local function lighter(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end



-- maxDiameter (optional): draw it no bigger than this. scale (optional): draw it
-- this many times bigger first (the pedestal shows seeds a bit larger).
-- The seed's long side points along local Z (its tip is at +Z).
function SeedModels.build(cfg: any, index: number, maxDiameter: number?, scale: number?): Model
	local def = cfg.Seeds[index] or cfg.Seeds[1]
	local d = math.min(cfg.Map.BallBaseDiameter * def.Size * (scale or 1), maxDiameter or math.huge)
	local look = def.Look or "Plain"
	local m = Instance.new("Model")
	m.Name = "Seed"
	m:SetAttribute("Diameter", d)
	m:SetAttribute("BallIndex", index)

	local body = def.Color
	local stripe = lighter(body, 0.45)
	local tipColor = darker(body, 0.18)

	-- the seed shape: a chunky middle, a narrower tip and a rounded back
	local core = part(m, "Core", V3(d * 0.7, d * 0.62, d * 0.85), body, CFrame.new())
	part(m, "Tip", V3(d * 0.46, d * 0.42, d * 0.32), tipColor, CFrame.new(0, -d * 0.03, d * 0.56))
	part(m, "TipPoint", V3(d * 0.22, d * 0.22, d * 0.2), tipColor, CFrame.new(0, -d * 0.05, d * 0.8))
	part(m, "Back", V3(d * 0.56, d * 0.5, d * 0.22), body, CFrame.new(0, 0, -d * 0.52))
	m.PrimaryPart = core

	local authored = cfg.VisualFinish and cfg.VisualFinish.Assets["Seed" .. look]
	if not authored then
		-- S23: the ten later seeds each have their own look (SeedLooks)
		local looks = SeedModels.Looks
		if not looks then
			local ok, found = pcall(function()
				return require(script.Parent:WaitForChild("SeedLooks", 2) :: ModuleScript) :: any
			end)
			if ok and found then
				looks = found
				SeedModels.Looks = found
			end
		end
		if looks then
			authored = looks.pieces(look, def.Color)
		end
	end
 if authored then
  for _, old in m:GetChildren() do if old:IsA("BasePart") then old:Destroy() end end
  for _, piece in authored do
   local p = part(m, piece.Name, piece.Size*d, piece.Color, CFrame.new(piece.At*d)*CFrame.Angles(0,0,piece.Tilt))
   if piece.Name == "Core" then m.PrimaryPart = p end
   if piece.Name == "Orbit" then p:SetAttribute("OrbitSpeed",cfg.VisualFinish.OrbitSpeed) end
  end
 end

	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p:SetAttribute("BaseTransparency", p.Transparency)
		end
	end
	return m
end

-- Move the whole seed so its middle is at `cf`
function SeedModels.place(m: Model, cf: CFrame)
	-- S2 fix: a seed drawn smaller (the one in your hand is scaled down) keeps its
	-- pieces together. Before, the pieces shrank but stayed spaced for a full-size seed.
	local k = 1
	pcall(function()
		k = m:GetScale()
	end)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			local offset = p:GetAttribute("Offset")
			if typeof(offset) == "CFrame" then
				local speed = p:GetAttribute("OrbitSpeed")
    local orbit = if typeof(speed) == "number" then CFrame.Angles(0,0,os.clock()*speed) else CFrame.identity
    p.CFrame = cf * orbit * (offset.Rotation + offset.Position * k)
			else
				p.CFrame = cf
			end
		end
	end
end

-- 0 = normal, 1 = invisible. Sparkles show only when it's mostly solid.
function SeedModels.setTransparency(m: Model, t: number)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local base = (p:GetAttribute("BaseTransparency") :: number?) or 0
			p.Transparency = 1 - (1 - base) * (1 - t)
		elseif p:IsA("ParticleEmitter") then
			p.Enabled = t < 0.3
		end
	end
end

return SeedModels
