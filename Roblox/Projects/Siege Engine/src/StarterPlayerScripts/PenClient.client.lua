--!strict
-- PenClient: draws every player's critters in their pens (M3).
--   * garden creatures wander around their server-owned home slots, hop and wave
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
local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])
local OUTLINE = Config.Colors.TextOutline
local P = Config.Pen
local A = Config.GardenArt
local PlantModels = require(ReplicatedStorage:WaitForChild("PlantModels"))
local PlantMotion = require(ReplicatedStorage:WaitForChild("PlantMotion")) -- pre-S24 S20-2/S20-4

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
 joints: { Weld },
 home: Vector3?,
 lively: boolean?, -- S20: aura/particles currently shown
 plain: boolean?, -- pre-S24 fix: its S20 extras failed to build, so it shows as the plain plant
 waveAt: number, -- S20: when its walk-past wave started
 dance: number, -- pre-S24 S20-2: 0 = not dancing, 1 = fully dancing (eases between)
 danceStyle: any?, -- S24: the dance it's doing (eases toward each event's Config.PlantIdle.EventDance)
 dancePhase: number, -- S24: dance clock in radians (grows by the style's Rate a second)
 wasNear: boolean,
}

local pets: { [Instance]: Pet } = {}
local arrivals: { [Player]: { pet: any, at: number } } = {} -- S22: the plant you just planted
-- S22: when you plant one, the others in your garden turn to look at it
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent
gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Placed" and typeof(data) == "table" then
		for entry, pet in pets do
			if pet.owner == me and entry.Name == tostring(data.id) then
				arrivals[me] = { pet = pet, at = os.clock() }
			end
		end
	end
end)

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

----------------------------------------------------------------------
-- Building a pet
----------------------------------------------------------------------
local function addTag(m: Model, income: number, mutation: any, def: any?)
	local root = m.PrimaryPart :: BasePart
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	-- 2026-11-19 money fix: a small zone line under the $/s (Config.ZoneTag)
	local ZT = Config.ZoneTag
	local zoneText, zoneColor = GameMath.zoneTag(Config, def)
	local zoneShare = if ZT and ZT.Garden and zoneText ~= "" then (ZT.GardenShare or 0.6) else 0
	local gui = Instance.new("BillboardGui")
	gui.Name = "IncomeTag"
	gui.Adornee = root
	gui.Size = UDim2.fromOffset(A.TagWidth * (1 + zoneShare * 0.6), A.TagHeight * (1 + zoneShare))
	local plantHeight = m:GetAttribute("Height") :: number?
	gui.StudsOffsetWorldSpace = Vector3.new(0, if plantHeight then plantHeight + Config.PlantArt.IncomeTagGap else 4.6 * scale + 1, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = P.TagDistance
	gui.Parent = root
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1 / (1 + zoneShare))
	t.FontFace = FONT
	t.TextScaled = true
	t.Text = Format.money(income) .. "/s"
	t.TextColor3 = if mutation then mutation.Color else Color3.fromRGB(120, 255, 90)
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = OUTLINE
	s.Parent = t
	t.Parent = gui
	if zoneShare > 0 then
		local z = Instance.new("TextLabel")
		z.Name = "Zone"
		z.BackgroundTransparency = 1
		z.AnchorPoint = Vector2.new(0.5, 1)
		z.Position = UDim2.fromScale(0.5, 1)
		z.Size = UDim2.fromScale(1, zoneShare / (1 + zoneShare))
		z.FontFace = FONT
		z.TextScaled = true
		z.Text = zoneText
		z.TextColor3 = zoneColor or Color3.new(1, 1, 1)
		local zs = Instance.new("UIStroke")
		zs.Thickness = 2
		zs.Color = OUTLINE
		zs.Parent = z
		z.Parent = gui
	end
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
	pet.plain = nil
	local def = GameMath.critter(Config, pet.entry:GetAttribute("Species") :: string)
	if not def then
		return
	end
	local mutation = GameMath.mutation(Config, pet.entry:GetAttribute("Mutation") :: string?)
	local weather = GameMath.mutation(Config, pet.entry:GetAttribute("Weather") :: string?)
	local gardenExtra = if def.Shape == "Plant" then Config.PlantSize.Garden else 1
	local m = CritterModels.build(def, mutation, weather, gardenExtra) -- S21: gardens show plants bigger
	-- 2026-11-18 HUGE MUTANTS: a mutated plant may be much wider before it's shrunk
	local maxWide = if (mutation or weather) and Config.PlantSize.GardenMaxWidthMutated
		then Config.PlantSize.GardenMaxWidthMutated
		else Config.PlantSize.GardenMaxWidth
	if def.Shape == "Plant" and maxWide then
		-- S21: a very wide plant is rebuilt a bit smaller so it doesn't cover its neighbours
		local _, box = m:GetBoundingBox()
		local wide = math.max(box.X, box.Z)
		if wide > maxWide then
			m:Destroy()
			m = CritterModels.build(def, mutation, weather, gardenExtra * maxWide / wide)
		end
	end
 pet.joints = if def.Shape == "Plant" then PlantModels.preparePose(m) else {}
	addTag(m, (pet.entry:GetAttribute("Income") :: number?) or 0, weather or mutation, def)
	-- S22: the rarest plants of each zone roam on a little gold pedestal
	local GS = Config.GardenShow
	if GS and def.Shape == "Plant" and def.Band and m.PrimaryPart then
		local step = GameMath.tierStep(Config, def) -- 2026-11-18: tier step, 0..Config.PlantTiers.Top
		if step >= GS.PedestalFromStep then
			local _, box = m:GetBoundingBox()
			local w = math.clamp(math.max(box.X, box.Z) * 0.8, 2.5, 9)
			local ped = Instance.new("Part")
			ped.Name = "Pedestal"
			ped.Shape = Enum.PartType.Cylinder
			ped.Size = Vector3.new(GS.PedestalHeight, w, w)
			ped.Color = GameMath.rarityColor(Config, def.Rarity):Lerp(GS.PedestalColor, 0.5)
			ped.Material = Enum.Material.SmoothPlastic
			ped.Reflectance = 0.1
			ped.Anchored, ped.CanCollide, ped.CanTouch, ped.CanQuery, ped.Massless = (m.PrimaryPart :: BasePart).Anchored, false, false, false, true
			local root = m.PrimaryPart :: BasePart
			ped.CFrame = root.CFrame * CFrame.new(0, -GS.PedestalHeight / 2 + 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, ped
			weld.Parent = ped
			ped.Parent = m
		end
	end
 if def.Shape == "Plant" and Config.PlantAuras.Enabled then
  -- S20: the tier aura by the plant's place in its zone, its own particles, and blinking
  -- pre-S24 fix: if these extras fail (say a typo in Config), skip them and show the plain
  -- plant, so one bad plant can't stop every plant after it in the garden
  local ok, err = pcall(function()
   PlantModels.addAura(Config, def, m)
   PlantModels.addEffects(Config, m)
  end)
  pet.lively = nil
  pet.plain = not ok
  if ok then
   m:SetAttribute("Blink", true)
  else
   warn("PenClient: plant extras skipped for " .. tostring(def.Id) .. ": " .. tostring(err))
   for _, d in m:GetChildren() do
    if d.Name == "TierAura" or d.Name == "RarityOutline" or d.Name == "GlintBox" or d.Name == "PlantFxBox" then
     d:Destroy()
    end
   end
   m:SetAttribute("AuraCycle", nil)
  end
 elseif GameMath.rarityIndex(Config, def.Rarity) >= GameMath.rarityIndex(Config, A.RareFrom) then
  local color = GameMath.rarityColor(Config, def.Rarity)
  local rim = Instance.new("Highlight")
  rim.Name = "RarityOutline"
  rim.FillColor, rim.OutlineColor = color, color
  rim.FillTransparency, rim.OutlineTransparency = A.RareFill, A.RareOutline
  rim.DepthMode = Enum.HighlightDepthMode.Occluded
  rim.Adornee, rim.Parent = m, m
  -- S16: rare plants twinkle (more glints the rarer), like the Throw a Seed garden
  local root = m.PrimaryPart
  if root then
   local h = ((m:GetAttribute("Height") :: number?) or 4)
   -- an invisible box the size of the plant, welded on, so glints twinkle all over it
   -- (on the 1-stud root they all came from one hidden point at the feet)
   local box = Instance.new("Part")
   box.Name = "GlintBox"
   box.Transparency = 1
   box.CanCollide, box.CanTouch, box.CanQuery, box.CastShadow = false, false, false, false
   box.Massless = true
   box.Anchored = false
   box.Size = Vector3.new(h * 0.9, h, h * 0.9)
   box.CFrame = root.CFrame * CFrame.new(0, h * 0.5, 0)
   local weld = Instance.new("WeldConstraint")
   weld.Part0, weld.Part1 = root, box
   weld.Parent = box
   box.Parent = m
   local tw = Instance.new("ParticleEmitter")
   tw.Name = "RareGlints"
   tw.Texture = Config.Tex.Glint
   tw.Color = ColorSequence.new(color:Lerp(Config.UI.Gold, 0.3), Config.UI.Gold)
   tw.LightEmission, tw.LightInfluence = A.GlintGlow, 0
   tw.Shape = Enum.ParticleEmitterShape.Box
   tw.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
   tw.Speed = NumberRange.new(0.5, 1.5)
   tw.SpreadAngle = Vector2.new(180, 180)
   tw.Lifetime = NumberRange.new(0.6, 1)
   tw.Rate = A.GlintRate * (1 + GameMath.rarityIndex(Config, def.Rarity) - GameMath.rarityIndex(Config, A.RareFrom))
   tw.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, h * A.GlintSize), NumberSequenceKeypoint.new(1, 0) })
   tw.Rotation = NumberRange.new(0, 90)
   tw.Parent = box -- on the part (not an attachment) so the box shape spreads them around
  end
  local aura=Instance.new("Folder");aura.Name="GardenGeometry";aura.Parent=m
  for i=1,Config.VisualFinish.GardenAura.Count do
   local p=Instance.new("Part");p.Name="Diamond";p.Size=Vector3.one*Config.VisualFinish.GardenAura.Size
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
   p.Color=if i%2==0 then Config.UI.Gold else color;p.Material=Enum.Material.SmoothPlastic;p.Parent=aura
  end
 end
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
  joints = {},
  home = nil,
  lively = nil,
  waveAt = -100,
  wasNear = false,
  dance = 0,
  dancePhase = 0,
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
-- Every frame: wander safely inside the garden; slots remain server-owned.
----------------------------------------------------------------------
local paintClock = 0

-- S22: during weather a plant dances for DanceSeconds out of every DanceCycle
-- (each at its own moment), and roams the rest of the time
-- pre-S24 S20-4: turn toward a flat direction at a steady, limited speed
-- (Config.GardenArt.TurnMaxDegrees). The old vector blend barely moved when the
-- target was right behind, then spun the plant round in a frame or two.
local function faceToward(pet: Pet, direction: Vector3, dt: number)
 local yaw = PlantMotion.turn(PlantMotion.yaw(pet.heading.X, pet.heading.Z), PlantMotion.yaw(direction.X, direction.Z), dt, A.TurnSpeed, A.TurnMaxDegrees or 0)
 local x, z = PlantMotion.direction(yaw)
 pet.heading = Vector3.new(x, 0, z)
end

local function danceNow(pet: Pet, clock: number): boolean
 local I = Config.PlantIdle
 local cycle = I.DanceCycle or 0
 if cycle <= 0 then return true end
 return (clock + pet.phase * 3) % cycle < (I.DanceSeconds or cycle)
end

RunService.Heartbeat:Connect(function(dt)
	local clock = os.clock()
	paintClock += dt
	local doPaint = paintClock > 0.1
	if doPaint then
		paintClock = 0
	end

	local camera = Workspace.CurrentCamera
 local serverNow = Workspace:GetServerTimeNow()
 -- S20: plants dance while a weather event is on
 local I = Config.PlantIdle
 local dancing = typeof(Workspace:GetAttribute("Weather")) == "string" and (tonumber(Workspace:GetAttribute("WeatherEnds")) or 0) > serverNow
 -- S24: each event has its own dance (Config.PlantIdle.EventDance)
 local eventDance = (I.EventDance and I.EventDance[Workspace:GetAttribute("Weather") :: any]) or I.Dance
 local myChar = me.Character
 local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	for entry, pet in pets do
		local state = (entry:GetAttribute("State") :: string?) or "Stored"
		local pen = penOf(pet.owner)
		-- S2: a plant that just grew is still walking home; it shows up in the garden when it arrives
		local arriveAt = entry:GetAttribute("ArriveAt")
		local arrived = typeof(arriveAt) ~= "number" or serverNow >= arriveAt
		local placed = entry:GetAttribute("PlaceAt")
  local near = typeof(placed) == "Vector3" and (not camera or (camera.CFrame.Position - placed).Magnitude <= A.CullDistance)
  local show = pen ~= nil and state == "Pen" and arrived and near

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
					pet.target = pet.pos
					pet.pause = 0
				end
			end
			local m = pet.model
			if m then
				local scale = (m:GetAttribute("Scale") :: number?) or 1
    if typeof(placed) == "Vector3" then
     -- Always read PlaceAt, including when Equip Best changes a box in-place.
     if pet.home ~= placed then
      pet.home = placed
      pet.pos, pet.target = placed, placed
      pet.pause = clock + pet.rng:NextNumber(A.WanderPauseMin, A.WanderPauseMax)
     end
     local cf = penBox(penInst)
     local age = clock - pet.born
     local land = if age < A.LandSeconds then math.sin(math.clamp(age / A.LandSeconds, 0, 1) * math.pi) * A.LandHeight else 0
     local delta = pet.target - pet.pos
     local walking = delta.Magnitude > A.WanderSpeed * dt
     if walking then
      local direction = delta.Unit
      pet.pos += direction * math.min(delta.Magnitude, A.WanderSpeed * dt)
      faceToward(pet, direction, dt)
     elseif dancing and danceNow(pet, clock) then
      pet.pause = math.max(pet.pause, clock + 0.25) -- S22: dance a few seconds, then roam again
     elseif clock >= pet.pause and cf then
      local area = penInst:FindFirstChild("PenArea") :: BasePart
      local localHome = cf:PointToObjectSpace(placed)
      local margin = A.WanderMargin + scale
      local x = math.max(0, area.Size.X / 2 - margin)
      local z = math.max(0, area.Size.Z / 2 - margin)
      -- S22 (Selim: plants should roam the garden): pick a spot anywhere in the
      -- garden (RoamWholeGarden), the one of a few tries that is furthest from the
      -- other plants, so they spread out instead of bunching up
      local best, bestRoom = nil, -1
      for _ = 1, (A.RoamTries or 1) do
       local tx, tz
       if A.RoamWholeGarden then
        tx, tz = pet.rng:NextNumber(-x, x), pet.rng:NextNumber(-z, z)
       else
        tx = math.clamp(localHome.X + pet.rng:NextNumber(-A.WanderRadius, A.WanderRadius), -x, x)
        tz = math.clamp(localHome.Z + pet.rng:NextNumber(-A.WanderRadius, A.WanderRadius), -z, z)
       end
       local spot = cf:PointToWorldSpace(Vector3.new(tx, 0, tz))
       local room = math.huge
       for _, other in pets do
        if other ~= pet and other.owner == pet.owner and other.model then
         room = math.min(room, (Vector3.new(other.target.X - spot.X, 0, other.target.Z - spot.Z)).Magnitude, (Vector3.new(other.pos.X - spot.X, 0, other.pos.Z - spot.Z)).Magnitude)
        end
       end
       if room > bestRoom then best, bestRoom = spot, room end
      end
      pet.target = best :: Vector3
      pet.pause = clock + (pet.target - pet.pos).Magnitude / A.WanderSpeed + pet.rng:NextNumber(A.WanderPauseMin, A.WanderPauseMax)
     end
     local wave = (clock + pet.phase) % A.WaveEvery
     local visitor = false
     local playerRoot = myRoot
     local toMe: Vector3? = nil
     if playerRoot and playerRoot:IsA("BasePart") then
      toMe = Vector3.new(playerRoot.Position.X - pet.pos.X, 0, playerRoot.Position.Z - pet.pos.Z)
     end
     -- S20: wave once when you walk past (neighbours a moment apart)
     local passing = toMe ~= nil and toMe.Magnitude < I.WaveDistance
     if passing and not pet.wasNear and clock - pet.waveAt > I.WaveCooldown then
      pet.waveAt = clock + pet.rng:NextNumber(0, I.WaveStagger)
     end
     pet.wasNear = passing
     if not walking then
      -- S20: look at the owner when they're close; otherwise at you when you visit
      local look: Vector3? = nil
      local ownerChar = pet.owner.Character
      local ownerRoot = ownerChar and ownerChar:FindFirstChild("HumanoidRootPart")
      if ownerRoot and ownerRoot:IsA("BasePart") then
       local toOwner = Vector3.new(ownerRoot.Position.X - pet.pos.X, 0, ownerRoot.Position.Z - pet.pos.Z)
       if toOwner.Magnitude < I.OwnerLook then look = toOwner end
      end
      visitor = toMe ~= nil and toMe.Magnitude < A.VisitorDistance
      if not look and visitor then look = toMe end
      -- S22: everyone turns to see the new arrival for a few seconds
      local GS = Config.GardenShow
      local arrival = arrivals[pet.owner]
      if GS and arrival and arrival.pet ~= pet and clock - arrival.at < GS.LookAtArrival then
       local toNew = Vector3.new(arrival.pet.pos.X - pet.pos.X, 0, arrival.pet.pos.Z - pet.pos.Z)
       if toNew.Magnitude < GS.LookAtArrivalDistance then look = toNew end
      end
      if look and look.Magnitude > 0.1 then
       faceToward(pet, look, dt)
      end
     end
     local bob = if walking then math.abs(math.sin(clock * A.WalkRate + pet.phase)) * A.WalkHop else (1 + math.sin(clock * A.BobRate + pet.phase)) * A.BobHeight / 2
     local leaf = math.sin(clock * (if walking then A.WalkRate else A.BobRate) + pet.phase) * A.IdleLeaf
     if not walking and visitor and wave < A.WaveSeconds then leaf += math.sin(wave / A.WaveSeconds * math.pi) * A.WaveLeaf end
     local sinceWave = clock - pet.waveAt
     if sinceWave >= 0 and sinceWave < A.WaveSeconds then leaf += math.sin(sinceWave / A.WaveSeconds * math.pi) * A.WaveLeaf * 1.4 end
     local twist = 0
     -- pre-S24 S20-2: ease into and out of the dance over Config.PlantIdle.DanceEase
     -- seconds instead of snapping (twist, arms and hop used to jump in one frame)
     local danceOn = dancing and not walking and danceNow(pet, clock)
     pet.dance = PlantMotion.ease(pet.dance, if danceOn then 1 else 0, dt, I.DanceEase or 0)
     -- S24: the style eases toward this event's dance while dancing, and keeps its last
     -- style while easing out, so neither a new event nor the end of one makes it jump
     if danceOn or not pet.danceStyle then
      pet.danceStyle = PlantMotion.styleToward(pet.danceStyle, eventDance, dt, I.DanceEase or 0)
     end
     if pet.dance > 0 then
      local D = pet.danceStyle
      local w = PlantMotion.smooth(pet.dance)
      pet.dancePhase = (pet.dancePhase + dt * D.Rate) % (math.pi * 4)
      local hop, tw, arms = PlantMotion.dance(pet.dancePhase, D, pet.phase)
      bob = PlantMotion.mix(bob, hop * scale, w)
      twist = tw * w
      leaf = PlantMotion.mix(leaf, arms, w)
     end
     local float = m:GetAttribute("Float")
     if float then bob += I.FloatHeight * scale + math.sin(clock * I.FloatRate + pet.phase) * I.FloatBob * scale end
     PlantModels.pose(pet.joints, leaf, nil, if walking then math.sin(clock*A.WalkRate+pet.phase)*Config.VisualFinish.RootStride else 0)
     local position = pet.pos + Vector3.new(0, A.SoilTop + bob + land, 0)
     CritterModels.place(m, CFrame.lookAt(position, position + pet.heading) * CFrame.Angles(0, twist, math.sin(clock * (if walking then A.WalkRate else A.BobRate) + pet.phase) * A.Sway))
     -- S20: aura, moving pieces, blinking; aura and particles only near the camera
     -- pre-S24 fix: measured from where the plant stands now (it roams), not its home spot
     local lively = not pet.plain and camera ~= nil and (camera.CFrame.Position - position).Magnitude < Config.PlantFx.Distance
     if lively ~= pet.lively then
      pet.lively = lively
      PlantModels.setLively(m, lively)
     end
     if lively then PlantModels.animate(Config, m, clock, pet.phase) end
     local weatherEmitter = m:FindFirstChild("WeatherParticles", true)
     if weatherEmitter and weatherEmitter:IsA("ParticleEmitter") then
      weatherEmitter.Enabled = camera ~= nil and (camera.CFrame.Position - placed).Magnitude < Config.MutationArt.Distance
     end
     local aura=m:FindFirstChild("GardenGeometry")
     if aura then
      local art=Config.VisualFinish.GardenAura
      local visible=camera~=nil and (camera.CFrame.Position-placed).Magnitude<A.ParticleDistance
      for i,part in aura:GetChildren() do
       if part:IsA("BasePart") then
        local a=clock*art.Speed+pet.phase+i/art.Count*math.pi*2
        part.CFrame=CFrame.new(position+Vector3.new(math.cos(a)*scale*art.Radius,scale*art.Height+math.sin(a*2)*art.Bob,math.sin(a)*scale*art.Radius))*CFrame.Angles(a,0,math.pi/4)
        part.Transparency=if visible then art.Transparency else 1
       end
      end
     end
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
			prompt.MaxActivationDistance = if mine then A.ExpandDistance else 0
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

----------------------------------------------------------------------
-- S16: every few seconds each of YOUR plants pops up what it just earned
-- ("+$12" over its head), like the reference gardens. Display only: the money
-- itself is paid by the server every second.
----------------------------------------------------------------------
local Hype = require(ReplicatedStorage:WaitForChild("Hype"))
task.spawn(function()
	local H = Config.Hype
	while H.PlantPops do
		task.wait(H.PlantPopSeconds)
		local cam = Workspace.CurrentCamera
		if cam and me:GetAttribute("Training") ~= true and me:GetAttribute("ThrowPresentationBusy") ~= true then
			local shown = 0
			local topIncome = 0
			for _, pet in pets do
				if pet.owner == me then
					topIncome = math.max(topIncome, (pet.entry:GetAttribute("Income") :: number?) or 0)
				end
			end
			for _, pet in pets do
				if shown >= H.PlantPopMax then
					break
				end
				local m = pet.model
				local root = m and m.PrimaryPart
				if pet.owner == me and root then
					local income = (pet.entry:GetAttribute("Income") :: number?) or 0
					local _, onScreen = cam:WorldToViewportPoint(root.Position)
					if income > 0 and onScreen and (root.Position - cam.CFrame.Position).Magnitude <= H.PlantPopDistance then
						shown += 1
						local h = ((m :: Model):GetAttribute("Height") :: number?) or 4
						local at = root.Position + Vector3.new(0, h + Config.PlantArt.IncomeTagGap + 1.6, 0)
						-- S22: richer plants pop bigger (the richest one in your garden is biggest)
						local GS = Config.GardenShow
						local size = 0.85
						if GS and topIncome > 0 then
							local k = math.clamp(math.log10(income + 1) / math.max(1, math.log10(topIncome + 1)), 0, 1)
							size = GS.PopSizeMin + (GS.PopSizeMax - GS.PopSizeMin) * k ^ 2
						end
						task.delay(math.random() * 0.6, function()
							Hype.worldPop(at, "+" .. Format.money(income * H.PlantPopSeconds), Config.UI.StatMoney, size)
						end)
					end
				end
			end
		end
	end
end)
