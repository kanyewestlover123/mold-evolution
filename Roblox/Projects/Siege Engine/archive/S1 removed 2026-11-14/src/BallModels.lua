--!strict
-- BallModels (M4): builds the look of each wrecking ball, so the slingshot,
-- the flight, the Ball Shop cards and the pedestal all draw it the same way.
-- Each ball's Look comes from Config.WreckingBalls:
--   Plain  dull ball (Rusty)          Shiny  polished steel (Iron)
--   Spikes spikes all over (Spiked)   Fire   burning (Fire)
--   Frost  ice with crystals (Frost)  Titan  gold with bands (Titan)
-- Every ball also has a chunky band round the middle and a hook on top,
-- so it reads as a wrecking ball.
--
--   local m = BallModels.build(Config, index)   -- a Model with a "Core" part
--   BallModels.place(m, cframe)                  -- move it (all parts follow)
--   BallModels.setTransparency(m, 0.5)           -- dim it (the pedestal)

local BallModels = {}

local V3 = Vector3.new

local function part(m: Model, name: string, size: Vector3, color: Color3, offset: CFrame, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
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

-- maxDiameter (optional): draw it no wider than this (the pedestal)
function BallModels.build(cfg: any, index: number, maxDiameter: number?): Model
	local def = cfg.WreckingBalls[index] or cfg.WreckingBalls[1]
	local d = math.min(cfg.Map.BallBaseDiameter * def.Size, maxDiameter or math.huge)
	local look = def.Look or "Plain"
	local m = Instance.new("Model")
	m.Name = "WreckingBall"
	m:SetAttribute("Diameter", d)
	m:SetAttribute("BallIndex", index)

	local core = part(m, "Core", V3(d, d, d), def.Color, CFrame.new(), Enum.PartType.Ball)
	m.PrimaryPart = core

	local ringColor = darker(def.Color, 0.25)
	local hookColor = darker(def.Color, 0.35)

	if look == "Shiny" then
		core.Material = Enum.Material.SmoothPlastic
		core.Reflectance = 0.3
		ringColor = darker(def.Color, 0.4)
	elseif look == "Spikes" then
		-- diamond spikes all round (not on top, where the hook is)
		local spike = darker(def.Color, 0.35)
		for _, row in { { 62, 5, 0 }, { 118, 5, 36 }, { 180, 1, 0 } } do
			for k = 0, row[2] - 1 do
				local cf = CFrame.Angles(0, math.rad(row[3] + k * 72), 0)
					* CFrame.Angles(math.rad(row[1]), 0, 0)
					* CFrame.new(0, d * 0.5, 0)
					* CFrame.Angles(0, math.rad(45), 0)
				part(m, "Spike", V3(d * 0.2, d * 0.34, d * 0.2), spike, cf)
			end
		end
	elseif look == "Fire" then
		core.Material = Enum.Material.SmoothPlastic
		-- glowing cracks of yellow under the band
		for k = 0, 3 do
			local cf = CFrame.Angles(0, math.rad(k * 90 + 20), 0) * CFrame.Angles(math.rad(40), 0, 0) * CFrame.new(0, d * 0.47, 0)
			part(m, "Ember", V3(d * 0.3, d * 0.08, d * 0.12), Color3.fromRGB(255, 220, 70), cf)
		end
		local fire = Instance.new("Fire")
		fire.Size = math.min(30, d * 1.4)
		fire.Heat = 12
		fire.Color = Color3.fromRGB(255, 120, 30)
		fire.SecondaryColor = Color3.fromRGB(255, 220, 60)
		fire.Parent = core
	elseif look == "Frost" then
		core.Material = Enum.Material.Ice
		core.Transparency = 0.05
		core:SetAttribute("BaseTransparency", 0.05)
		for _, row in { { 55, 6, 0 }, { 125, 6, 30 } } do
			for k = 0, row[2] - 1 do
				local cf = CFrame.Angles(0, math.rad(row[3] + k * 60), 0)
					* CFrame.Angles(math.rad(row[1]), 0, 0)
					* CFrame.new(0, d * 0.5, 0)
					* CFrame.Angles(0, math.rad(45), math.rad(12))
				local shard = part(m, "Crystal", V3(d * 0.13, d * 0.42, d * 0.13), lighter(def.Color, 0.45), cf)
				shard.Material = Enum.Material.Ice
			end
		end
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "Sparkle"
		sparkle.Rate = 6
		sparkle.Lifetime = NumberRange.new(0.5, 0.9)
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new(d * 0.12, 0)
		sparkle.Color = ColorSequence.new(Color3.new(1, 1, 1))
		sparkle.Parent = core
	elseif look == "Titan" then
		core.Material = Enum.Material.SmoothPlastic
		core.Reflectance = 0.12
		ringColor = Color3.fromRGB(235, 140, 40)
		hookColor = Color3.fromRGB(200, 110, 30)
		-- two more gold bands, so it has three crossing bands
		part(m, "BandA", V3(d * 0.16, d * 1.05, d * 1.05), Color3.fromRGB(255, 235, 140), CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
		part(m, "BandB", V3(d * 0.16, d * 1.05, d * 1.05), Color3.fromRGB(255, 235, 140), CFrame.new(), Enum.PartType.Cylinder)
		-- gold studs where the bands cross
		for _, cf in { CFrame.new(d * 0.52, 0, 0), CFrame.new(-d * 0.52, 0, 0), CFrame.new(0, -d * 0.52, 0) } do
			local stud = part(m, "Stud", V3(d * 0.16, d * 0.16, d * 0.16), Color3.fromRGB(235, 140, 40), cf)
			stud.TopSurface = Enum.SurfaceType.Studs
		end
	end

	part(m, "Ring", V3(d * 0.22, d * 1.04, d * 1.04), ringColor, CFrame.Angles(0, math.rad(90), 0), Enum.PartType.Cylinder)
	local hook = part(m, "Hook", V3(d * 0.3, d * 0.3, d * 0.3), hookColor, CFrame.new(0, d * 0.55, 0))
	hook.TopSurface = Enum.SurfaceType.Studs

	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("BaseTransparency") == nil then
			p:SetAttribute("BaseTransparency", p.Transparency)
		end
	end
	return m
end

-- Move the whole ball so its middle is at `cf`
function BallModels.place(m: Model, cf: CFrame)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			local offset = p:GetAttribute("Offset")
			p.CFrame = if typeof(offset) == "CFrame" then cf * offset else cf
		end
	end
end

-- 0 = normal, 1 = invisible. Fire and sparkles show only when it's mostly solid.
function BallModels.setTransparency(m: Model, t: number)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local base = (p:GetAttribute("BaseTransparency") :: number?) or 0
			p.Transparency = 1 - (1 - base) * (1 - t)
		elseif p:IsA("Fire") or p:IsA("ParticleEmitter") then
			p.Enabled = t < 0.3
		end
	end
end

return BallModels
