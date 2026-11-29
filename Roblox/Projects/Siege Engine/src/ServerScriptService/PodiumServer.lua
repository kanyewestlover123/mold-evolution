--!strict
-- PodiumServer (S22): a 3-step winners' podium under the LONGEST THROW board.
-- The board's top 3 players stand on it as gold / silver / bronze statues of
-- their own avatars. LeaderboardServer calls PodiumServer.Update with the
-- board's rows every refresh; a statue is only rebuilt when that place changes.
-- Numbers: Config.Podium. Statues can't be bumped into and never break anything:
-- a failed avatar load leaves a simple blocky statue instead.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PodiumServer = {}

local Config: any
local folder: Model? = nil
local tops: { BasePart } = {}
local plates: { TextLabel } = {}
local shown: { [number]: number } = {} -- place -> userId standing there (0 = nobody)
local statues: { [number]: Model } = {}
local busy: { [number]: boolean } = {}

local V3 = Vector3.new

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- x offset of each place: 1st middle, 2nd left (as seen from the hub), 3rd right
local function placeX(place: number): number
	local w = Config.Podium.StepWidth
	return if place == 1 then 0 elseif place == 2 then -w else w
end

local function build()
	local P = Config.Podium
	local m = Instance.new("Model")
	m.Name = "Podium"
	local base = CFrame.new(P.Center) -- faces -Z; the hub is at +Z, so the front is +Z
	for place = 1, 3 do
		local h = P.StepHeights[place]
		local cf = base * CFrame.new(placeX(place), h / 2, 0)
		local step = part(m, "Step" .. place, V3(P.StepWidth, h, P.StepDepth), cf, P.StepColor)
		step.CanCollide = true
		part(m, "Trim" .. place, V3(P.StepWidth + 0.2, 0.4, P.StepDepth + 0.2), cf * CFrame.new(0, h / 2 - 0.2, 0), P.StepTrim).CanCollide = false
		tops[place] = step
		-- the place number and name on the front of the step
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back -- Back = +Z, toward the hub
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = step
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.TextScaled = true
		t.FontFace = Font.fromEnum(Enum.Font[Config.UI.TextFont])
		t.TextColor3 = P.Metals[place]
		t.Text = "#" .. place
		local st = Instance.new("UIStroke")
		st.Thickness = 4
		st.Color = Config.Colors.TextOutline
		st.Parent = t
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0.06, 0), UDim.new(0.06, 0)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0.1, 0), UDim.new(0.1, 0)
		pad.Parent = t
		t.Parent = gui
		plates[place] = t
	end
	local map = Workspace:FindFirstChild("Map")
	m.Parent = map or Workspace
	folder = m
end

-- turn every part of a model into one metal colour, no clothes or textures
local function metal(m: Model, color: Color3)
	local P = Config.Podium
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Color = color
			d.Material = Enum.Material.SmoothPlastic
			d.Reflectance = P.StatueShine
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
			d.VertexColor = V3(1, 1, 1)
		elseif d:IsA("Decal") or d:IsA("Texture") then
			d.Transparency = 1
		elseif d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.PlatformStand = true
	end
end

-- the simple stand-in when the avatar can't be loaded
local function blocky(color: Color3): Model
	local m = Instance.new("Model")
	m.Name = "Statue"
	local root = part(m, "HumanoidRootPart", V3(2, 2, 1), CFrame.new(0, 3, 0), color)
	part(m, "Torso", V3(2, 2, 1), CFrame.new(0, 3, 0), color)
	part(m, "Head", V3(1.2, 1.2, 1.2), CFrame.new(0, 4.6, 0), color)
	part(m, "LeftLeg", V3(1, 2, 1), CFrame.new(-0.5, 1, 0), color)
	part(m, "RightLeg", V3(1, 2, 1), CFrame.new(0.5, 1, 0), color)
	part(m, "LeftArm", V3(1, 2, 1), CFrame.new(-1.5, 3, 0), color)
	part(m, "RightArm", V3(1, 2, 1), CFrame.new(1.5, 3, 0) * CFrame.Angles(0, 0, math.rad(150)) * CFrame.new(0, -0.5, 0), color)
	root.Transparency = 1
	m.PrimaryPart = root
	return m
end

local function standOn(place: number, m: Model)
	local top = tops[place]
	if not top then
		return
	end
	m:ScaleTo(Config.Podium.StatueScale)
	local cf, size = m:GetBoundingBox()
	local stand = top.CFrame * CFrame.new(0, top.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0) -- face the hub (+Z)
	local feetToPivot = m:GetPivot().Position.Y - (cf.Position.Y - size.Y / 2)
	m:PivotTo(stand * CFrame.new(0, feetToPivot, 0))
	m.Parent = folder
end

local function setPlace(place: number, row: any?)
	local userId = if row then row.userId else 0
	local plate = plates[place]
	if plate then
		plate.Text = if row then "#" .. place .. " " .. row.name else "#" .. place
	end
	if shown[place] == userId or busy[place] then
		return
	end
	shown[place] = userId
	if statues[place] then
		statues[place]:Destroy()
		statues[place] = nil
	end
	if userId == 0 then
		return
	end
	busy[place] = true
	task.spawn(function()
		local color = Config.Podium.Metals[place]
		local m: Model
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromUserId(userId)
		end)
		if ok and result then
			m = result :: Model
			m.Name = "Statue"
		else
			if not ok then
				warn("[Podium] avatar for " .. userId .. " didn't load, using a block statue: " .. tostring(result))
			end
			m = blocky(color)
		end
		local fine = pcall(function()
			metal(m, color)
			standOn(place, m)
		end)
		busy[place] = false
		if shown[place] ~= userId or not fine then -- someone else took this place while it loaded
			m:Destroy()
			if shown[place] ~= userId then
				shown[place] = -1 -- force a rebuild on the next update
			end
			return
		end
		statues[place] = m
	end)
end

function PodiumServer.Start(config: any)
	Config = config
	if not (Config.Podium and Config.Podium.Enabled) then
		return
	end
	build()
end

function PodiumServer.Update(boardId: string, rows: { any })
	if not folder or not Config or boardId ~= Config.Podium.Board then
		return
	end
	for place = 1, 3 do
		setPlace(place, rows[place])
	end
end

return PodiumServer
