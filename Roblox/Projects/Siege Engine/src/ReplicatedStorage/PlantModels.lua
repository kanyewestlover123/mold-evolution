--!strict
-- PlantModels: the configured plant creatures for the growth reveal, in
-- its 3 stages. Blocky and chunky like the brief asks: a stem body, a flower
-- head with a simple face, two leaf arms and tiny root feet.
--   stage 1  sprout: a thin stem with two little leaves
--   stage 2  bud:    a taller stem, bigger leaves and a closed bud
--   stage 3  the full plant (eyes shut until PlantModels.setEyes opens them)
-- S3 uses Config.PlantArt silhouettes and crowns for all 49 plants.
-- Existing mutations remain compatible; gameplay numbers stay in Config.
--
-- The model: Root (invisible, anchored, at the plant's feet; move this to move
-- the plant) + parts welded to it. Local -Z = the way it faces.
--
--   local m = PlantModels.build(Config, def, mutation, 3)
--   PlantModels.place(m, cframe)
--   PlantModels.setEyes(m, true)

local PlantModels = {}
-- S20: per-model state for the moving pieces, aura parts and eyes (weak keys, so models clean up)
local animJoints: { [Model]: { any } } = setmetatable({} :: any, { __mode = "k" })
local auraParts: { [Model]: { any } } = setmetatable({} :: any, { __mode = "k" })
local eyeParts: { [Model]: any } = setmetatable({} :: any, { __mode = "k" })
-- Offline test runners load this file without a `script`; they fall back to the stem body.
local BodyData = if script ~= nil and script.Parent:FindFirstChild("PlantBodyData") then require(script.Parent:FindFirstChild("PlantBodyData") :: any) else nil
-- S20: the Blender-authored plants of zones 7-20 (tools/s20_plant_models.py). Tests set this.
-- S24: the new mutations' permanent looks (src/ReplicatedStorage/MutationLooks.lua). Tests set this directly.
PlantModels.Looks = if script ~= nil and script.Parent and script.Parent:FindFirstChild("MutationLooks") then require(script.Parent:FindFirstChild("MutationLooks") :: any) else nil
PlantModels.ArtData = if script ~= nil and script.Parent:FindFirstChild("PlantArtData") then require(script.Parent:FindFirstChild("PlantArtData") :: any) else nil

local V3 = Vector3.new

-- S21: how many rarity steps a plant sits above its zone's commonest plant.
-- 2026-11-18 more plants: returns the TIER step, the same rule as GameMath.tierStep
-- (that step stretched onto 0..Config.PlantTiers.Top, so 7- and 15-plant zones share one
-- ladder). PlantModels is also loaded without GameMath in tests, hence the copy.
function PlantModels.step(cfg: any, def: any): number
	local function at(id: string): number
		for i, r in cfg.Rarities do
			if r.Id == id then
				return i
			end
		end
		return 0
	end
	local lowest, n = math.huge, 0
	for _, c in cfg.Critters do
		if c.Band == def.Band then
			lowest = math.min(lowest, at(c.Rarity))
			n += 1
		end
	end
	if lowest == math.huge or n <= 1 then
		return 0
	end
	local step = math.max(0, at(def.Rarity) - lowest)
	local top = (cfg.PlantTiers and cfg.PlantTiers.Top) or 6
	return math.clamp(math.floor(step * top / (n - 1) + 0.5), 0, top)
end

-- S21: the size a plant is drawn at. Same rule as GameMath.plantScale (s21_test checks both agree).
-- 2026-11-18: the plant's own size first (SoftCap), then its mutations multiply it
-- (the bigger Scale, x MutationStack with two), then HugeCap. weather = the weather mutation.
function PlantModels.scale(cfg: any, def: any, mutation: any?, extra: number?, weather: any?): number
	local s = (def.Size or 1) * (extra or 1)
	local P = cfg.PlantSize
	if P and P.StepScale and def.Shape == "Plant" and def.Band then
		s *= P.StepScale[PlantModels.step(cfg, def)] or 1
	end
	-- S21: above SoftCap a plant only grows a little more (a top plant was taller than the trees)
	if P and P.SoftCap and s > P.SoftCap then
		s = P.SoftCap + (s - P.SoftCap) * (P.OverCap or 0.35)
	end
	local a = if mutation and typeof(mutation.Scale) == "number" then mutation.Scale else 1
	local b = if weather and typeof(weather.Scale) == "number" then weather.Scale else 1
	local k = math.max(1, a, b)
	if a > 1 and b > 1 then
		k *= (P and P.MutationStack) or 1
	end
	s *= k
	if P and P.HugeCap and s > P.HugeCap then
		s = P.HugeCap + (s - P.HugeCap) * (P.OverCap or 0.35)
	end
	return s
end
local EYE = Color3.fromRGB(35, 30, 45)
local WHITE = Color3.new(1, 1, 1)

-- pre-S24 fix: a material name from Config; a misspelled one falls back to Plastic
-- (and warns once) instead of breaking the plant
local warnedMaterial: { [string]: boolean } = {}
local function materialNamed(name: any): Enum.Material
	local ok, mat = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	if ok and typeof(mat) == "EnumItem" then
		return mat
	end
	local key = tostring(name)
	if not warnedMaterial[key] then
		warnedMaterial[key] = true
		warn("PlantModels: no material called " .. key .. " (Config.PlantMaterials); using Plastic")
	end
	return Enum.Material.Plastic
end

-- How tall each stage is at Size 1 (studs). The reveal uses this to aim the camera.
PlantModels.StageHeight = { 1.7, 3.7, 5.5 }

-- cfg: Config. def: one Config.Critters entry (S3: one plant). mutation: one
-- Config.Mutations entry or nil. stage: 1, 2 or 3.
-- S21: extra = drawn this much bigger again (Config.PlantSize.Garden in gardens)
function PlantModels.build(cfg: any, def: any, mutation: any?, stage: number, weather: any?, extra: number?): Model
	local G = cfg.Growth
	local scale = PlantModels.scale(cfg, def, mutation, extra, weather) -- S21: rarer = bigger (Config.PlantSize). 2026-11-18: + weather size
	local golden = mutation ~= nil and mutation.Id == "Golden"
	local rainbow = mutation ~= nil and mutation.Id == "Rainbow"

	local m = Instance.new("Model")
	m.Name = def.Id or "Plant"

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

	local petal: Color3 = def.Body
	local petalDark = petal:Lerp(Color3.new(0, 0, 0), 0.12)
	local face: Color3 = def.Belly or petal:Lerp(Color3.fromRGB(255, 240, 170), 0.75)
	local stem: Color3 = G.Stem
	local leaf: Color3 = G.Leaf

	-- kind: nil = a normal piece, "eye" = dark face piece (never painted by mutations),
	-- "open" / "shut" = the two sets of eyes (only one set shows at a time)
	local function add(size: Vector3, pos: Vector3, color: Color3, opts: { kind: string?, studs: boolean?, rot: CFrame? }?): Part
		local o = opts or {}
		local facePiece = o.kind ~= nil
		local p = Instance.new("Part")
		p.Name = if o.kind == "open" then "EyeOpen" elseif o.kind == "shut" then "EyeShut" elseif facePiece then "Face" else "Bit"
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
		if facePiece then
			p.Color = color
		elseif golden then
			p.Color = (mutation :: any).Color:Lerp(color, 0.15)
			p.Reflectance = 0.15
		else
			p.Color = color
		end
		if rainbow and not facePiece then
			p:SetAttribute("Paint", true)
		end
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end

	local function tilt(z: number): CFrame
		return CFrame.Angles(0, 0, z)
	end

	if stage <= 1 then
		-- sprout
		add(V3(0.34, 1.3, 0.34), V3(0, 0.65, 0), stem)
		add(V3(0.66, 0.2, 0.44), V3(-0.42, 1.35, 0), leaf, { rot = tilt(-0.5) })
		add(V3(0.66, 0.2, 0.44), V3(0.42, 1.45, 0), leaf, { rot = tilt(0.5) })
	elseif stage == 2 then
		-- bud
		add(V3(0.7, 1.9, 0.7), V3(0, 0.95, 0), stem, { studs = true })
		add(V3(1.0, 0.24, 0.6), V3(-0.78, 1.05, 0), leaf, { rot = tilt(-0.45) })
		add(V3(1.0, 0.24, 0.6), V3(0.78, 1.2, 0), leaf, { rot = tilt(0.45) })
		add(V3(1.4, 0.42, 1.4), V3(0, 2.1, 0), leaf)
		add(V3(1.2, 1.15, 1.2), V3(0, 2.85, 0), petal, { studs = true })
		add(V3(0.66, 0.4, 0.66), V3(0, 3.5, 0), petalDark, { studs = true })
	elseif PlantModels.authored(cfg, def) then
		-- S20: a plant drawn in Blender, piece by piece, in its zone's materials
		local art = PlantModels.ArtData[def.Id]
		local roles = { Stem = stem, Leaf = leaf, Root = G.Root, Body = petal, Accent = def.Accent or face }
		local mats = PlantModels.materials(cfg, def.Band)
		for _, piece in art.pieces do
			local color: Color3 = if type(piece.c) == "string" then roles[piece.c] else Color3.fromRGB(piece.c[1], piece.c[2], piece.c[3])
			local d = piece.d or 0
			if d > 0 then color = color:Lerp(WHITE, d) elseif d < 0 then color = color:Lerp(Color3.new(0, 0, 0), -d) end
			local r = piece.r
			local part = add(V3(piece.s[1], piece.s[2], piece.s[3]), V3(piece.p[1], piece.p[2], piece.p[3]), color,
				{ studs = true, rot = if r then CFrame.Angles(r[1], r[2], r[3]) else nil })
			local look = mats[piece.m or "Main"] or mats.Main
			if look then
				part.Material = materialNamed(look.Material)
				if not golden then part.Reflectance = look.Reflectance or 0 end
				part.Transparency = look.Transparency or 0
			end
			local tag: string? = piece.t
			if tag and tag ~= "" then
				local side = if tag:sub(2, 2) == "-" then -1 else 1
				part:SetAttribute(if tag:sub(1, 1) == "L" then "LeafArm" else "RootFoot", side)
			end
			if piece.g then part:SetAttribute("AnimGroup", piece.g) end
		end
		m:SetAttribute("ArtId", def.Id)
		if art.flags.sleepy then m:SetAttribute("Sleepy", true) end
		if art.flags.float then m:SetAttribute("Float", art.flags.float) end
		local fo = V3(0, art.face[1], art.face[2])
		for _, x in { -0.48, 0.48 } do
			add(V3(0.34, 0.46, 0.1), V3(x, 3.5, -0.83) + fo, EYE, { kind = "open" })
			add(V3(0.13, 0.15, 0.06), V3(x - 0.07, 3.62, -0.88) + fo, WHITE, { kind = "open" })
			add(V3(0.42, 0.1, 0.1), V3(x, 3.42, -0.83) + fo, EYE, { kind = "shut" })
			add(V3(0.34, 0.2, 0.08), V3(x * 1.7, 3.02, -0.82) + fo, G.Cheek, { kind = "eye" })
		end
		add(V3(0.46, 0.13, 0.1), V3(0, 2.95, -0.83) + fo, EYE, { kind = "eye" })
		if cfg.VisualFinish then
			for _, piece in cfg.VisualFinish.Assets.PlantFinish do
				if piece.Name == "Brow" or piece.Name == "SmileTip" then
					add(piece.Size, piece.At + fo, cfg.VisualFinish.FaceOutline, { kind = "eye", rot = tilt(piece.Tilt) })
				end
			end
		end
	else
		-- S11: the body comes from the Blender plant bodies (by plant kind) when enabled.
		local bodyCfg = cfg.PlantBodies
		local bodyName = if bodyCfg and bodyCfg.Enabled then (bodyCfg.Kinds[def.PlantKind or ""] or "Sprout") else nil
		if bodyName and BodyData and BodyData[bodyName] then
			local roles = { Stem = stem, Leaf = leaf, Root = G.Root, Body = petal, Accent = def.Accent or face }
			for _, piece in BodyData[bodyName] do
				local color = if type(piece.c) == "string" then roles[piece.c] else Color3.fromRGB(piece.c[1], piece.c[2], piece.c[3])
				local part = add(V3(piece.s[1], piece.s[2], piece.s[3]), V3(piece.p[1], piece.p[2], piece.p[3]), color, { studs = true, rot = tilt(piece.rz) })
				local tag: string = piece.t
				if tag ~= "" then
					local side = if tag:sub(2, 2) == "-" then -1 else 1
					part:SetAttribute(if tag:sub(1, 1) == "L" then "LeafArm" else "RootFoot", side)
				end
			end
		else
			-- the full plant: tiny root feet
			for _, x in { -0.5, 0.5 } do
				local foot=add(V3(0.7, 0.5, 0.95), V3(x, 0.25, -0.12), G.Root)
	            foot:SetAttribute("RootFoot",if x<0 then -1 else 1)
			end
			-- stem body with a lighter tummy
			add(V3(1.4, 1.9, 1.3), V3(0, 1.4, 0), stem, { studs = true })
			add(V3(0.9, 1.0, 0.12), V3(0, 1.35, -0.68), leaf)
			-- two leaf arms, tips up
			add(V3(1.3, 0.32, 0.75), V3(-1.2, 1.8, 0), leaf, { rot = tilt(-0.5) }):SetAttribute("LeafArm", -1)
			add(V3(1.3, 0.32, 0.75), V3(1.2, 1.8, 0), leaf, { rot = tilt(0.5) }):SetAttribute("LeafArm", 1)
		end
		-- S3: each species combines a silhouette and a distinct crown from Config.
		local art = cfg.PlantArt
		local shape = art and art.Shapes[def.PlantKind]
		local crown = art and art.Crowns[def.Crown]
		local palette = { Body = petal, Accent = def.Accent or face, Leaf = leaf, Stem = stem }
		if shape then
			for _, pieces in { shape, crown or {} } do
				for index, piece in pieces do
					add(piece.Size, piece.At + art.LayerOffset * index, palette[piece.Color], { studs = true, rot = tilt(piece.Tilt) })
				end
			end
		else
			-- Compatibility for historical animal reveals and isolated S2 fixtures.
			add(V3(3.1, 2.6, 0.9), V3(0, 3.5, 0.2), petal, { studs = true })
		end
		add(V3(2.1, 1.8, 1.6), V3(0, 3.3, 0), if shape then petal else face, { studs = true })
		-- the face: eyes (open and shut sets), mouth, cheeks
		for _, x in { -0.48, 0.48 } do
			add(V3(0.34, 0.46, 0.1), V3(x, 3.5, -0.83), EYE, { kind = "open" })
			add(V3(0.13, 0.15, 0.06), V3(x - 0.07, 3.62, -0.88), WHITE, { kind = "open" })
			add(V3(0.42, 0.1, 0.1), V3(x, 3.42, -0.83), EYE, { kind = "shut" })
			add(V3(0.34, 0.2, 0.08), V3(x * 1.7, 3.02, -0.82), G.Cheek, { kind = "eye" })
		end
		add(V3(0.46, 0.13, 0.1), V3(0, 2.95, -0.83), EYE, { kind = "eye" })
  if cfg.VisualFinish then
   for _, piece in cfg.VisualFinish.Assets.PlantFinish do
    if piece.Name == "LeafVein" and bodyName and bodyName ~= "Sprout" then continue end
    local faceDetail = piece.Name == "Brow" or piece.Name == "SmileTip"
    local color = if faceDetail then cfg.VisualFinish.FaceOutline elseif piece.Name == "RootToe" then G.Root else leaf
    local detail=add(piece.Size,piece.At,color,{kind=if faceDetail then "eye" else nil,rot=tilt(piece.Tilt)})
    if piece.Name=="RootToe" then detail:SetAttribute("RootFoot",if piece.At.X<0 then -1 else 1) end
   end
  end
	end

	-- S21: a vivid pass (Config.PlantSize.Vivid): every body colour a little brighter and
	-- more saturated so plants pop on the grass. Faces and eyes keep their colours.
	local vivid = cfg.PlantSize and cfg.PlantSize.Vivid or 0
	if vivid > 0 then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p ~= root and p.Name ~= "Face" and p.Name ~= "EyeOpen" and p.Name ~= "EyeShut" then
				local h, sat, v = p.Color:ToHSV()
				if sat > 0.08 then -- leave whites and greys alone
					p.Color = Color3.fromHSV(h, math.min(1, sat + (1 - sat) * vivid * 0.6), math.min(1, v + (1 - v) * vivid))
				end
			end
		end
	end

	m:SetAttribute("Scale", scale)
	m:SetAttribute("Stage", math.clamp(stage, 1, 3))
	local radius = 0
	local height = PlantModels.StageHeight[math.clamp(stage, 1, 3)] * scale
	for _, part in m:GetChildren() do
		if part:IsA("BasePart") and part ~= root then
			local extent = math.abs(part.CFrame.RightVector.Y) * part.Size.X + math.abs(part.CFrame.UpVector.Y) * part.Size.Y + math.abs(part.CFrame.LookVector.Y) * part.Size.Z
			height = math.max(height, part.CFrame.Y + extent / 2)
   -- A conservative horizontal bound includes rotated crowns and leaf poses.
   local center = part.CFrame.Position
   radius = math.max(radius, Vector3.new(center.X,0,center.Z).Magnitude + part.Size.Magnitude/2)
		end
	end
	m:SetAttribute("Height", height)
 m:SetAttribute("Width", radius*2)
	if stage >= 3 then
		PlantModels.setEyes(m, false)
	end
	-- S20: hubs of the moving pieces scale with the plant
	m:SetAttribute("ArtScale", scale)
	-- S24: Diamond and Galaxy get their permanent look (Config.MutationLooks)
	if mutation and mutation.Look and PlantModels.Looks then
		PlantModels.Looks.apply(cfg, m, mutation)
	end
	if weather then PlantModels.applyWeather(cfg, m, weather) end
	return m
end

-- Shared appearance for reveal, garden and server-created carry models.
-- Idempotent: safe when a replicated carried model streams back in.
function PlantModels.applyWeather(cfg: any, m: Model, weather: any)
 if not m.PrimaryPart or m:FindFirstChild("WeatherAppearance") then return end
 -- S24: the new weather mutations (Blooming, Sugared, Aurora, Radiant) have their own
 -- look instead of the S7 sparkles and outline (Config.MutationLooks)
 if weather.Look then
  if m:GetAttribute("WeatherLook") == weather.Id then
   return
  end
  m:SetAttribute("WeatherLook", weather.Id)
  if PlantModels.Looks then
   PlantModels.Looks.apply(cfg, m, weather)
  end
  return
 end
 local A = cfg.MutationArt
 local root = m.PrimaryPart
 local at = Instance.new("Attachment")
 at.Name = "WeatherAppearance"
 at.Position = Vector3.new(0, ((m:GetAttribute("Height") :: number?) or 4) / 2, 0)
 at.Parent = root
 -- FindFirstChild on the root also protects callers before parenting the model.
 m:SetAttribute("WeatherLook", weather.Id)
 local e = Instance.new("ParticleEmitter")
 e.Name = "WeatherParticles"
 e.Texture = if weather.Id == "Wet" then "rbxasset://textures/particles/smoke_main.dds" else "rbxasset://textures/particles/sparkles_main.dds"
 e.Color = ColorSequence.new(weather.Color)
 e.Size = NumberSequence.new(A.Size, 0)
 e.Transparency = NumberSequence.new(A.ParticleTransparency, 1)
 e.Lifetime = NumberRange.new(A.Life)
 e.Speed = NumberRange.new(A.Speed)
 e.Rate = A.Rate
 e.LightEmission = 0
 e.SpreadAngle = Vector2.new(180, 180)
 if weather.Id == "Wet" then
  e.Acceleration = Vector3.new(0, A.WetAcceleration, 0)
  local scale = (m:GetAttribute("Scale") :: number?) or 1
  for i = 1, A.Droplets do
   local angle = i / A.Droplets * math.pi * 2
   local drop = Instance.new("Part")
   drop.Name = "WetDroplet"
   drop.Size = A.DropletSize * scale
   drop.Color = weather.Color
   drop.Material = Enum.Material.Glass
   drop.Transparency = A.ParticleTransparency
   drop.CanCollide, drop.CanTouch, drop.CanQuery = false, false, false
   drop.Massless = true
   drop.CFrame = root.CFrame * CFrame.new(math.cos(angle)*A.DropletRadius*scale, ((m:GetAttribute("Height") :: number?) or 4)*A.DropletHeight, math.sin(angle)*A.DropletRadius*scale)
   local weld = Instance.new("WeldConstraint")
   weld.Part0, weld.Part1, weld.Parent = root, drop, drop
   drop.Parent = m
  end
  for _, p in m:GetChildren() do
   if p:IsA("BasePart") and p.Name == "Bit" then
    p.Reflectance = A.Reflectance
    p.Color = p.Color:Lerp(weather.Color, A.WetTint)
   end
  end
 elseif weather.Id == "Shocked" then
  e.Acceleration = Vector3.new(0, A.ShockAcceleration, 0)
 end
 e.Parent = at
 local rim = Instance.new("Highlight")
 rim.Name = "WeatherAppearance"
 rim.FillColor, rim.OutlineColor = weather.Color, weather.Color
 rim.FillTransparency, rim.OutlineTransparency = A.FillTransparency, A.OutlineTransparency
 rim.DepthMode = Enum.HighlightDepthMode.Occluded
 rim.Adornee, rim.Parent = m, m
end

-- Open or shut the full plant's eyes
function PlantModels.setEyes(m: Model, open: boolean)
	-- S20: sleepy plants (Snoozebud, the Slumberking) keep their eyes shut
	if m:GetAttribute("Sleepy") then open = false end
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "EyeOpen" then
				p.Transparency = if open then 0 else 1
			elseif p.Name == "EyeShut" then
				p.Transparency = if open then 1 else 0
			end
		end
	end
end

-- Move every part, including before the model enters Workspace and its welds
-- become active. Moving only Root here leaves the visible plant at the origin
-- when the reveal first positions a newly built stage.
function PlantModels.place(m: Model, cf: CFrame)
	if m.PrimaryPart then
		m:PivotTo(cf)
	end
end

-- Local reveal and garden creatures opt into leaf motion; server carry stays rigid.
function PlantModels.preparePose(m: Model): { Weld }
 local joints: { Weld } = {}
 local root = m.PrimaryPart
 if not root then return joints end
 for _, p in m:GetChildren() do
  if p:IsA("BasePart") and (p:GetAttribute("LeafArm") or p:GetAttribute("RootFoot")) then
   local old = p:FindFirstChildOfClass("WeldConstraint")
   if old then old:Destroy() end
   local joint = Instance.new("Weld")
   joint.Name = "RevealLeaf"
   joint.Part0, joint.Part1 = root, p
   joint.C0 = root.CFrame:ToObjectSpace(p.CFrame)
   joint:SetAttribute("Rest", joint.C0)
   joint:SetAttribute("Side", p:GetAttribute("LeafArm") or p:GetAttribute("RootFoot"))
   joint:SetAttribute("Foot",p:GetAttribute("RootFoot")~=nil)
   joint.Parent = p
   table.insert(joints, joint)
  end
 end
 -- S20: the moving pieces (spinning rings, swinging tails, bobbing bubbles) get their own joints
 local art = PlantModels.ArtData and PlantModels.ArtData[m:GetAttribute("ArtId") or ""]
 if art and #art.anim > 0 then
  local groups: { [string]: any } = {}
  for _, a in art.anim do groups[a.g] = groups[a.g] or {}; table.insert(groups[a.g], a) end
  local moving = {}
  for _, p in m:GetChildren() do
   local g = p:IsA("BasePart") and p:GetAttribute("AnimGroup")
   if g and groups[g] then
    local old = p:FindFirstChildOfClass("WeldConstraint")
    if old then old:Destroy() end
    local joint = Instance.new("Weld")
    joint.Name = "PlantAnim"
    joint.Part0, joint.Part1 = root, p
    joint.C0 = root.CFrame:ToObjectSpace(p.CFrame)
    joint.Parent = p
    table.insert(moving, { joint = joint, rest = joint.C0, anims = groups[g] })
   end
  end
  animJoints[m] = moving
 end
 return joints
end

function PlantModels.pose(joints: { Weld }, angle: number, shownScale: number?, stride: number?)
 for _, joint in joints do
  local rest = joint:GetAttribute("Rest") :: CFrame
  local side = joint:GetAttribute("Side") :: number
  if joint:GetAttribute("Foot") then
   joint.C0 = CFrame.new(rest.Position * (shownScale or 1)) * rest.Rotation * CFrame.Angles((stride or 0)*side,0,0)
  else
   joint.C0 = CFrame.new(rest.Position * (shownScale or 1)) * rest.Rotation * CFrame.Angles(0,0,angle*side)
  end
 end
end

----------------------------------------------------------------------
-- S20: authored plants, zone materials, tier auras, idle life
----------------------------------------------------------------------

-- True when this plant has a Blender model of its own (zones 7-20)
function PlantModels.authored(cfg: any, def: any): boolean
	local M = cfg.PlantMaterials
	return M ~= nil and M.Enabled and PlantModels.ArtData ~= nil and def.Id ~= nil and PlantModels.ArtData[def.Id] ~= nil
end

-- The material language of a zone: the zone's own looks over the defaults
function PlantModels.materials(cfg: any, band: number?): { [string]: any }
	local M = cfg.PlantMaterials
	local out = table.clone(M.Default)
	local zone = M.Zones[band or 0]
	if zone then
		for k, v in zone do
			out[k] = v
		end
	end
	return out
end

local function rarityAt(cfg: any, id: string): number
	for i, r in cfg.Rarities do
		if r.Id == id then
			return i
		end
	end
	return 0
end

-- Which aura a plant wears: by how many rarity steps it sits above its zone's commonest
-- plant, as a tier step (the same 0..14 ladder in every zone), so a zone's rare ones always stand out.
function PlantModels.auraLevel(cfg: any, def: any): any?
	local A = cfg.PlantAuras
	if not A or not A.Enabled or def.Band == nil then
		return nil
	end
	local step = PlantModels.step(cfg, def) -- 2026-11-18: the tier step (0..Config.PlantTiers.Top)
	if def.Rarity == "Secret" and A.Secret then
		return A.Secret
	end
	return A.Levels[step]
end

local function auraPart(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

-- The colour of a plant's tier aura, or nil when it has none (pre-S24 fix S20-3:
-- the Index and My Plants draw it as a ring round the tile).
function PlantModels.auraColor(cfg: any, def: any): Color3?
	local level = PlantModels.auraLevel(cfg, def)
	if not level then
		return nil
	end
	return level.Color or (cfg.Rarities[rarityAt(cfg, def.Rarity)] or {}).Color or WHITE
end

-- Builds the plant's permanent tier aura (outline, glints, orbiting stars, a halo).
-- Returns true when the plant got one. The star and halo parts are anchored:
-- PlantModels.animate moves them every frame. particles = false skips the glints
-- (ViewportFrames don't draw particles). outline = false skips the outline
-- (ViewportFrames don't draw Highlights either; those screens use a tile ring).
function PlantModels.addAura(cfg: any, def: any, m: Model, particles: boolean?, outline: boolean?): boolean
	local level = PlantModels.auraLevel(cfg, def)
	local root = m.PrimaryPart
	if not level or not root or m:FindFirstChild("TierAura") then
		return false
	end
	local A = cfg.PlantAuras
	local color: Color3 = PlantModels.auraColor(cfg, def) :: Color3
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local h = (m:GetAttribute("Height") :: number?) or 5
	local folder = Instance.new("Folder")
	folder.Name = "TierAura"
	folder.Parent = m
	local list = {}
	if level.Outline and outline ~= false then
		local rim = Instance.new("Highlight")
		rim.Name = "RarityOutline"
		rim.FillColor, rim.OutlineColor = color, color
		rim.FillTransparency, rim.OutlineTransparency = A.Fill, A.Outline
		rim.DepthMode = Enum.HighlightDepthMode.Occluded
		rim.Adornee, rim.Parent = m, m
	end
	for i = 1, level.Stars or 0 do
		local star = auraPart("AuraStar", Vector3.one * A.StarSize * scale, if i % 2 == 0 then A.Gold else color, folder)
		table.insert(list, { part = star, kind = "star", i = i, n = level.Stars })
	end
	for i = 1, level.Halo or 0 do
		local bit = auraPart("AuraHalo", A.HaloPiece * scale, if level.HaloGold then A.Gold else color:Lerp(A.Gold, 0.35), folder)
		table.insert(list, { part = bit, kind = "halo", i = i, n = level.Halo })
	end
	if particles ~= false and (level.Glints or 0) > 0 then
		local box = Instance.new("Part")
		box.Name = "GlintBox"
		box.Transparency = 1
		box.CanCollide, box.CanTouch, box.CanQuery, box.CastShadow = false, false, false, false
		box.Massless = true
		box.Size = Vector3.new(h * 0.9, h, h * 0.9)
		box.CFrame = root.CFrame * CFrame.new(0, h * 0.5, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = root, box
		weld.Parent = box
		box.Parent = m
		local tw = Instance.new("ParticleEmitter")
		tw.Name = "RareGlints"
		tw.Texture = cfg.Tex.Glint
		tw.Color = ColorSequence.new(color:Lerp(A.Gold, 0.3), A.Gold)
		tw.LightEmission, tw.LightInfluence = A.GlintGlow, 0
		tw.Shape = Enum.ParticleEmitterShape.Box
		tw.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		tw.Speed = NumberRange.new(0.5, 1.5)
		tw.SpreadAngle = Vector2.new(180, 180)
		tw.Lifetime = NumberRange.new(0.6, 1)
		tw.Rate = level.Glints
		tw.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, h * A.GlintSize), NumberSequenceKeypoint.new(1, 0) })
		tw.Rotation = NumberRange.new(0, 90)
		tw.Parent = box
	end
	if level.Cycle or (A.CycleTiers and A.CycleTiers[def.Rarity]) then
		m:SetAttribute("AuraCycle", true)
	end
	auraParts[m] = list
	return true
end

-- A plant's own particles from its Blender data (petals, Zs, sparks, mist...)
function PlantModels.addEffects(cfg: any, m: Model): { ParticleEmitter }
	local out = {}
	local art = PlantModels.ArtData and PlantModels.ArtData[(m:GetAttribute("ArtId") :: string?) or ""]
	local root = m.PrimaryPart
	if not art or not root or #art.emit == 0 then
		return out
	end
	local F = cfg.PlantFx
	local scale = (m:GetAttribute("ArtScale") :: number?) or 1
	for i, e in art.emit do
		local look = F.Kinds[e.kind]
		if look then
			local box = Instance.new("Part")
			box.Name = "PlantFxBox"
			box.Transparency = 1
			box.CanCollide, box.CanTouch, box.CanQuery, box.CastShadow = false, false, false, false
			box.Massless = true
			box.Size = V3(e.size[1], e.size[2], e.size[3]) * scale
			box.CFrame = root.CFrame * CFrame.new(V3(e.at[1], e.at[2], e.at[3]) * scale)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, box
			weld.Parent = box
			box.Parent = m
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "PlantFx" .. i
			pe.Texture = cfg.Tex[look.Texture] or look.Texture
			pe.Color = ColorSequence.new(look.Color, look.Color2 or look.Color)
			pe.LightEmission, pe.LightInfluence = look.Glow or 0, 0
			pe.Shape = Enum.ParticleEmitterShape.Box
			pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			pe.Rate = look.Rate
			pe.Lifetime = NumberRange.new(look.Life * 0.7, look.Life)
			pe.Speed = NumberRange.new(look.Speed * 0.5, look.Speed)
			pe.SpreadAngle = Vector2.new(look.Spread or 180, look.Spread or 180)
			pe.Acceleration = Vector3.new(0, look.Fall or 0, 0) * scale
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, look.Size * scale), NumberSequenceKeypoint.new(1, 0) })
			pe.Transparency = NumberSequence.new(look.Transparency or 0.1, 1)
			pe.Rotation = NumberRange.new(0, 360)
			pe.RotSpeed = NumberRange.new(-look.Spin, look.Spin)
			pe.Parent = box
			table.insert(out, pe)
		end
	end
	return out
end

local AXES = { x = Vector3.xAxis, y = Vector3.yAxis, z = Vector3.zAxis }

-- One frame of a plant's idle life: its spinning / swinging / bobbing pieces, its
-- aura stars and halo, and blinking (when the model has the Blink attribute).
-- shown: the reveal's grow-in size (1 = full size). Safe to call on any plant.
function PlantModels.animate(cfg: any, m: Model, clock: number, phase: number?, shown: number?)
	local ph = phase or 0
	local k = shown or 1
	local moving = animJoints[m]
	if moving then
		local scale = ((m:GetAttribute("ArtScale") :: number?) or 1) * k
		for _, j in moving do
			local cf = CFrame.identity
			for _, a in j.anims do
				if a.kind == "bob" then
					cf = CFrame.new(0, math.sin(clock * a.rate + ph) * a.amp * scale, 0) * cf
				else
					local hub = V3(a.hub[1], a.hub[2], a.hub[3]) * scale
					local angle = if a.kind == "spin" then clock * a.rate + ph else math.sin(clock * a.rate + ph) * a.amp
					cf = CFrame.new(hub) * CFrame.fromAxisAngle(AXES[a.axis] or Vector3.yAxis, angle) * CFrame.new(-hub) * cf
				end
			end
			j.joint.C0 = cf * CFrame.new(j.rest.Position * k) * j.rest.Rotation
		end
	end
	local aura = auraParts[m]
	local root = m.PrimaryPart
	if aura and root then
		local A = cfg.PlantAuras
		local s = ((m:GetAttribute("Scale") :: number?) or 1) * k
		local h = ((m:GetAttribute("Height") :: number?) or 5) * k
		local cycle = if m:GetAttribute("AuraCycle") then Color3.fromHSV((clock * A.CycleRate + ph) % 1, 0.45, 1) else nil
		local base = root.CFrame.Position
		for _, a in aura do
			local p: BasePart = a.part
			if a.kind == "star" then
				local ang = clock * A.StarSpeed + ph + a.i / a.n * math.pi * 2
				p.CFrame = CFrame.new(base + Vector3.new(math.cos(ang) * A.StarRadius * s, h * A.StarHeight + math.sin(ang * 2) * A.StarBob * s, math.sin(ang) * A.StarRadius * s)) * CFrame.Angles(ang, 0, math.pi / 4)
			else
				local ang = clock * A.HaloSpeed + a.i / a.n * math.pi * 2
				p.CFrame = CFrame.new(base + Vector3.new(math.cos(ang) * A.HaloRadius * s, h + A.HaloGap * s + math.sin(clock * 2 + ph) * 0.08 * s, math.sin(ang) * A.HaloRadius * s)) * CFrame.Angles(0, -ang, 0)
			end
			if cycle and (a.kind == "halo" or a.i % 2 == 1) then
				p.Color = cycle
			end
		end
	end
	if m:GetAttribute("Blink") and not m:GetAttribute("Sleepy") then
		local eyes = eyeParts[m]
		if not eyes then
			eyes = { open = {}, shut = {} }
			for _, p in m:GetChildren() do
				if p.Name == "EyeOpen" then
					table.insert(eyes.open, p)
				elseif p.Name == "EyeShut" then
					table.insert(eyes.shut, p)
				end
			end
			eyeParts[m] = eyes
		end
		local B = cfg.PlantIdle
		local every = B.BlinkEvery + (ph * 7.3) % B.BlinkJitter
		local shut = (clock + ph * 3.1) % every < B.BlinkSeconds
		local want = if shut then 1 else 0
		if eyes.open[1] and eyes.open[1].Transparency ~= want then
			for _, p in eyes.open do
				p.Transparency = want
			end
			for _, p in eyes.shut do
				p.Transparency = 1 - want
			end
		end
	end
	-- S24: the floating diamond, orbiting stars and waving aurora
	if PlantModels.Looks then
		PlantModels.Looks.animate(cfg, m, clock, ph, k)
	end
end

-- Show or hide a plant's aura parts and its particles (the garden hides far ones)
function PlantModels.setLively(m: Model, on: boolean)
	local aura = auraParts[m]
	if aura then
		for _, a in aura do
			a.part.Transparency = if on then 0 else 1
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("ParticleEmitter") and (d.Name == "RareGlints" or d.Name:sub(1, 7) == "PlantFx" or d.Name:sub(1, 5) == "MutFx") then
			d.Enabled = on
		end
	end
end

return PlantModels
