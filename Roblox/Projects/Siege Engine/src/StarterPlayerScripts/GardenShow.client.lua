--!strict
-- GardenShow (S22): for every owned garden, drawn on this phone only:
--   * the showcase: the owner's best plant (most $/s) on a pedestal just outside
--     the gate, with its name and income, so visitors see it
--   * border flowers along the inside of the fence, in the colours of the owner's
--     best zone (they change when the owner reaches a new zone)
-- Reads each player's Critters folder and BestThrow attribute. Changes nothing.
-- Numbers: Config.GardenShow.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local PlantModels = require(ReplicatedStorage:WaitForChild("PlantModels"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))

local GS = Config.GardenShow
if not GS then
	return
end

local plotsFolder = Workspace:WaitForChild("Map"):WaitForChild("Plots")
local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])
local V3 = Vector3.new

local groundOnly = RaycastParams.new()
groundOnly.FilterType = Enum.RaycastFilterType.Include
groundOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local folder = Instance.new("Folder")
folder.Name = "GardenShow"
folder.Parent = Workspace

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	for _, face in { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do
		(p :: any)[face] = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	end
	p.Parent = parent
	return p
end

local function text(parent: Instance, name: string, value: string, color: Color3, size: UDim2, offset: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = size
	gui.StudsOffsetWorldSpace = V3(0, offset, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.FontFace = FONT
	t.TextColor3 = color
	t.Text = value
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5
	st.Color = Config.Colors.TextOutline
	st.Parent = t
	t.Parent = gui
	return t
end

type Show = {
	plot: Instance,
	owner: Player?,
	root: Model, -- this garden's own folder of parts
	showcase: Model?,
	bestKey: string,
	band: number,
	flowers: { { bloom: BasePart, alt: boolean } },
	stand: BasePart?,
	nameLabel: TextLabel?,
	incomeLabel: TextLabel?,
}
local shows: { [Instance]: Show } = {}

local function ownerOf(plot: Instance): Player?
	local id = plot:GetAttribute("OwnerUserId")
	if typeof(id) ~= "number" or id == 0 then
		return nil
	end
	return Players:GetPlayerByUserId(id)
end

-- Showcase pedestal (built once per garden; the plant on it changes)
local function buildStand(show: Show)
	local pen = show.plot:FindFirstChild("Pen")
	local gate = pen and pen:FindFirstChild("GateSpot")
	if not (gate and gate:IsA("BasePart")) then
		return
	end
	local S = GS.Showcase
	local at = gate.CFrame * CFrame.new(S.Across, 0, -S.Out)
	-- stand on the real ground under the spot
	local hit = Workspace:Raycast(at.Position + V3(0, 20, 0), V3(0, -60, 0), groundOnly)
	local ground = if hit then hit.Position.Y else at.Position.Y - gate.Size.Y / 2
	local base = CFrame.new(at.Position.X, ground, at.Position.Z) * at.Rotation
	local h = S.StandHeight or 2.2 -- step + block + gold top
	part(show.root, "ShowStep", V3(4.6, 0.6, 4.6), base * CFrame.new(0, 0.3, 0), S.Stone, true)
	part(show.root, "ShowBlock", V3(3.4, h - 1, 3.4), base * CFrame.new(0, 0.6 + (h - 1) / 2, 0), S.Stone, true)
	local top = part(show.root, "ShowTop", V3(3.8, 0.4, 3.8), base * CFrame.new(0, h - 0.2, 0), S.Trim, true)
	show.stand = top
	show.nameLabel = text(top, "ShowName", "", Color3.new(1, 1, 1), UDim2.fromOffset(130, 22), 0)
	show.incomeLabel = text(top, "ShowIncome", "", Config.UI.StatMoney, UDim2.fromOffset(90, 18), 0)
end

local function bestEntry(owner: Player): Instance?
	local f = owner:FindFirstChild("Critters")
	if not f then
		return nil
	end
	local best, bestIncome = nil, -1
	for _, e in f:GetChildren() do
		local income = (e:GetAttribute("Income") :: number?) or 0
		if income > bestIncome then
			best, bestIncome = e, income
		end
	end
	return best
end

local function refreshShowcase(show: Show)
	local owner = show.owner
	local e = owner and bestEntry(owner)
	local key = if e then e.Name .. "|" .. tostring(e:GetAttribute("Species")) .. "|" .. tostring(e:GetAttribute("Mutation")) .. "|" .. tostring(e:GetAttribute("Weather")) else ""
	if key == show.bestKey then
		return
	end
	show.bestKey = key
	if show.showcase then
		show.showcase:Destroy()
		show.showcase = nil
	end
	local stand = show.stand
	if not stand then
		return
	end
	if not e then
		if show.nameLabel then
			(show.nameLabel :: TextLabel).Text = ""
		end
		if show.incomeLabel then
			(show.incomeLabel :: TextLabel).Text = ""
		end
		return
	end
	local def = GameMath.critter(Config, e:GetAttribute("Species") :: string)
	if not (def and def.Shape == "Plant") then
		return
	end
	local mutation = GameMath.mutation(Config, e:GetAttribute("Mutation") :: string?)
	local weather = GameMath.mutation(Config, e:GetAttribute("Weather") :: string?)
	local ok, m = pcall(PlantModels.build, Config, def, mutation, 3, weather, GS.Showcase.PlantSize)
	if not ok or not m then
		return
	end
	PlantModels.setEyes(m, true)
	PlantModels.addAura(Config, def, m, false)
	m.Parent = show.root
	show.showcase = m
	local _, size = m:GetBoundingBox()
	local h = (m:GetAttribute("Height") :: number?) or size.Y
	PlantModels.place(m, stand.CFrame * CFrame.new(0, stand.Size.Y / 2, 0))
	if show.nameLabel then
		local nl = show.nameLabel :: TextLabel
		nl.Text = "BEST: " .. def.Name
		;(nl.Parent :: BillboardGui).StudsOffsetWorldSpace = V3(0, h + 2.4, 0)
	end
	if show.incomeLabel then
		local il = show.incomeLabel :: TextLabel
		il.Text = Format.money((e:GetAttribute("Income") :: number?) or 0) .. "/s"
		;(il.Parent :: BillboardGui).StudsOffsetWorldSpace = V3(0, h + 1.2, 0)
	end
end

-- Border flowers (built once per garden; their colours follow the owner's best zone)
local function buildFlowers(show: Show)
	if not GS.BorderFlowers then
		return
	end
	local pen = show.plot:FindFirstChild("Pen")
	local area = pen and pen:FindFirstChild("PenArea")
	local gate = pen and pen:FindFirstChild("GateSpot")
	if not (area and area:IsA("BasePart") and gate and gate:IsA("BasePart")) then
		return
	end
	local floor = area.CFrame * CFrame.new(0, -area.Size.Y / 2, 0)
	local hx, hz = area.Size.X / 2 - GS.FlowerInset, area.Size.Z / 2 - GS.FlowerInset
	local gateLocal = floor:PointToObjectSpace(gate.Position)
	local spots: { Vector3 } = {}
	local function line(a: Vector3, b: Vector3)
		local len = (b - a).Magnitude
		local n = math.max(1, math.floor(len / GS.FlowerGap))
		for k = 0, n do
			local p = a:Lerp(b, k / n)
			-- keep the gate clear
			if (V3(p.X, 0, p.Z) - V3(gateLocal.X, 0, gateLocal.Z)).Magnitude > 7 then
				table.insert(spots, p)
			end
		end
	end
	line(V3(-hx, 0, -hz), V3(hx, 0, -hz))
	line(V3(-hx, 0, hz), V3(hx, 0, hz))
	line(V3(-hx, 0, -hz), V3(-hx, 0, hz))
	line(V3(hx, 0, -hz), V3(hx, 0, hz))
	local green = Color3.fromRGB(70, 160, 60)
	for i, p in spots do
		local at = floor * CFrame.new(p)
		part(show.root, "Stem", V3(0.3, 1.3, 0.3), at * CFrame.new(0, 0.65, 0), green, false)
		local bloom = part(show.root, "Bloom", V3(1, 0.6, 1), at * CFrame.new(0, 1.45, 0) * CFrame.Angles(0, i * 0.7, 0), GS.FlowerDefault[1], true)
		part(show.root, "Middle", V3(0.45, 0.25, 0.45), at * CFrame.new(0, 1.85, 0), Color3.fromRGB(255, 240, 160), false)
		table.insert(show.flowers, { bloom = bloom, alt = i % 2 == 0 })
	end
end

local function zoneColors(band: number): (Color3, Color3)
	local zone = Config.Bands[band]
	if not zone or band <= 0 then
		return GS.FlowerDefault[1], GS.FlowerDefault[2]
	end
	local a = zone.Label or GS.FlowerDefault[1]
	local b = (zone.GroundA or GS.FlowerDefault[2]):Lerp(Color3.new(1, 1, 1), 0.35)
	return a, b
end

local function refreshFlowers(show: Show)
	local best = if show.owner then (show.owner:GetAttribute("BestThrow") :: number?) or 0 else 0
	local band = if show.owner then math.max(1, LaunchMath.bandAt(Config.Bands, best)) else 0
	if band == show.band then
		return
	end
	show.band = band
	local a, b = zoneColors(band)
	for _, f in show.flowers do
		f.bloom.Color = if f.alt then b else a
	end
end

local function watchPlot(plot: Instance)
	local root = Instance.new("Model")
	root.Name = plot.Name
	root.Parent = folder
	local show: Show = { plot = plot, owner = nil, root = root, showcase = nil, bestKey = "?", band = -1, flowers = {} }
	shows[plot] = show
	task.spawn(function()
		plot:WaitForChild("Pen", 30)
		buildStand(show)
		buildFlowers(show)
		show.band = -1
		refreshFlowers(show)
	end)
end

for _, plot in plotsFolder:GetChildren() do
	watchPlot(plot)
end
plotsFolder.ChildAdded:Connect(watchPlot)

-- light polling (twice a second) keeps this simple and cheap
local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock < 0.5 then
		return
	end
	clock = 0
	for plot, show in shows do
		local owner = ownerOf(plot)
		if owner ~= show.owner then
			show.owner = owner
			show.bestKey = "?"
			show.band = -1
		end
		refreshShowcase(show)
		refreshFlowers(show)
	end
end)
