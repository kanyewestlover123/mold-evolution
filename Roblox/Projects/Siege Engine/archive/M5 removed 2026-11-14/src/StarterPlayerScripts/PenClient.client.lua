--!strict
-- PenClient: draws every player's critters in their pens (M3).
--   * critters in the pen wander around, hop, and show a "$X/s" tag
--   * a critter you just placed pops in where you put it down, then wanders
--   * Rainbow critters cycle colours
--   * the Expand Pen button only works on your own pen
-- (Since the M3 playtest critters are carried home and placed by hand, so
-- nobody waits at the gate any more.)
-- Reads each player's "Critters" folder (filled by CritterServer). Draws only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local CritterModels = require(ReplicatedStorage:WaitForChild("CritterModels"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))

local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local plotsFolder = map:WaitForChild("Plots")
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local OUTLINE = Config.Colors.TextOutline
local P = Config.Pen

local fx = Instance.new("Folder")
fx.Name = "PenCritters"
fx.Parent = Workspace

type Pet = {
	entry: Instance,
	owner: Player,
	model: Model?,
	state: string,
	pos: Vector3,
	target: Vector3,
	pause: number,
	heading: Vector3,
	rng: Random,
	phase: number,
	born: number,
	paint: { BasePart },
}

local pets: { [Instance]: Pet } = {}

----------------------------------------------------------------------
-- Where things are
----------------------------------------------------------------------
local function penOf(owner: Player): Instance?
	local id = owner:GetAttribute("PlotId")
	if typeof(id) ~= "number" then
		return nil
	end
	local plot = plotsFolder:FindFirstChild("Plot" .. id)
	return plot and plot:FindFirstChild("Pen")
end

local function penBox(pen: Instance): (CFrame?, Vector3?)
	local area = pen:FindFirstChild("PenArea")
	if area and area:IsA("BasePart") then
		return area.CFrame * CFrame.new(0, -area.Size.Y / 2, 0), area.Size
	end
	return nil, nil
end

local function randomSpot(pet: Pet, pen: Instance): Vector3
	local cf, size = penBox(pen)
	if not cf or not size then
		return pet.pos
	end
	local margin = 3
	local x = (pet.rng:NextNumber() - 0.5) * (size.X - margin * 2)
	local z = (pet.rng:NextNumber() - 0.5) * (size.Z - margin * 2)
	return (cf * CFrame.new(x, 0, z)).Position
end

----------------------------------------------------------------------
-- Building a pet
----------------------------------------------------------------------
local function addTag(m: Model, income: number, mutation: any)
	local root = m.PrimaryPart :: BasePart
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "IncomeTag"
	gui.Adornee = root
	gui.Size = UDim2.new(0, 90, 0, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.6 * scale + 1, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = P.TagDistance
	gui.Parent = root
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = FONT
	t.TextScaled = true
	t.Text = Format.money(income) .. "/s"
	t.TextColor3 = if mutation then mutation.Color else Color3.fromRGB(120, 255, 90)
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = OUTLINE
	s.Parent = t
	t.Parent = gui
end

local function removePet(entry: Instance)
	local pet = pets[entry]
	if pet then
		if pet.model then
			pet.model:Destroy()
		end
		pets[entry] = nil
	end
end

local function buildModel(pet: Pet)
	if pet.model then
		pet.model:Destroy()
		pet.model = nil
	end
	local def = GameMath.critter(Config, pet.entry:GetAttribute("Species") :: string)
	if not def then
		return
	end
	local mutation = GameMath.mutation(Config, pet.entry:GetAttribute("Mutation") :: string?)
	local m = CritterModels.build(def, mutation)
	addTag(m, (pet.entry:GetAttribute("Income") :: number?) or 0, mutation)
	table.clear(pet.paint)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Paint") then
			table.insert(pet.paint, p)
		end
	end
	m.Parent = fx
	pet.model = m
end

local function track(owner: Player, entry: Instance)
	if pets[entry] or not entry:IsA("Configuration") then
		return
	end
	local id = tonumber(entry.Name) or 0
	local pet: Pet = {
		entry = entry,
		owner = owner,
		model = nil,
		state = "",
		pos = Vector3.zero,
		target = Vector3.zero,
		pause = 0,
		heading = Vector3.new(0, 0, -1),
		rng = Random.new(owner.UserId * 1000 + id),
		phase = math.random() * 10,
		born = 0,
		paint = {},
	}
	pets[entry] = pet
	entry.AncestryChanged:Connect(function()
		if not entry:IsDescendantOf(game) then
			removePet(entry)
		end
	end)
end

local function watchPlayer(p: Player)
	local function hook(folder: Instance)
		for _, e in folder:GetChildren() do
			track(p, e)
		end
		folder.ChildAdded:Connect(function(e)
			track(p, e)
		end)
		folder.ChildRemoved:Connect(removePet)
	end
	local f = p:FindFirstChild("Critters")
	if f then
		hook(f)
	end
	p.ChildAdded:Connect(function(c)
		if c.Name == "Critters" then
			hook(c)
		end
	end)
end

for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

----------------------------------------------------------------------
-- Every frame: wander and hop
----------------------------------------------------------------------
local paintClock = 0

RunService.Heartbeat:Connect(function(dt)
	local clock = os.clock()
	paintClock += dt
	local doPaint = paintClock > 0.1
	if doPaint then
		paintClock = 0
	end

	for entry, pet in pets do
		local state = (entry:GetAttribute("State") :: string?) or "Stored"
		local pen = penOf(pet.owner)
		local show = pen ~= nil and state == "Pen"

		if not show then
			if pet.model then
				pet.model:Destroy()
				pet.model = nil
			end
			pet.state = ""
		else
			local penInst = pen :: Instance
			if not pet.model then
				buildModel(pet)
				pet.state = ""
			end
			if pet.state ~= state then
				pet.state = state
				if state == "Pen" then
					local cf = penBox(penInst)
					local placed = entry:GetAttribute("PlaceAt")
					pet.pos = if typeof(placed) == "Vector3" then placed elseif cf then cf.Position else pet.pos
					pet.born = clock
					pet.target = randomSpot(pet, penInst)
					pet.pause = 0
				end
			end
			local m = pet.model
			if m then
				local scale = (m:GetAttribute("Scale") :: number?) or 1
				if state == "Pen" then
					local to = pet.target - pet.pos
					to = Vector3.new(to.X, 0, to.Z)
					local hop = 0
					if pet.pause > 0 then
						pet.pause -= dt
					elseif to.Magnitude < 0.5 then
						pet.pause = 1 + pet.rng:NextNumber() * 3
						pet.target = randomSpot(pet, penInst)
					else
						local step = math.min(to.Magnitude, P.WalkSpeed * dt)
						pet.heading = to.Unit
						pet.pos += pet.heading * step
						hop = math.abs(math.sin((clock + pet.phase) * 9)) * 0.45 * scale
					end
					-- just placed: a quick bounce as it lands
					local age = clock - pet.born
					if age < 0.5 then
						hop = math.sin(age / 0.5 * math.pi) * 2.5 * scale
					end
					local feet = Vector3.new(pet.pos.X, pet.target.Y, pet.pos.Z)
					CritterModels.place(m, CFrame.lookAt(feet, feet + pet.heading) + Vector3.new(0, hop, 0))
				end
			end
			if doPaint and #pet.paint > 0 then
				local c = Color3.fromHSV((clock * 0.35 + pet.phase) % 1, 0.65, 1)
				for _, p in pet.paint do
					p.Color = c
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- The Expand Pen button only works on your own pen
----------------------------------------------------------------------
local function watchPlot(plot: Instance)
	local function apply()
		local mine = plot:GetAttribute("OwnerUserId") == me.UserId
		local prompt = plot:FindFirstChild("ExpandPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.MaxActivationDistance = if mine then 12 else 0
		end
	end
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(apply)
	plot.DescendantAdded:Connect(function(d)
		if d.Name == "ExpandPrompt" then
			apply()
		end
	end)
	apply()
end

for _, plot in plotsFolder:GetChildren() do
	watchPlot(plot)
end
