--!strict
-- AbsorbController: the training "absorb" animation. Each gain the server confirms
-- (TrainingGain) squashes the training object, streams glowing orbs from it into
-- the mold, and floats a green "+N" up from the object. The mold swells a little
-- as orbs land. Rules are in Core/Absorb, tuning in GameConfig.absorb, and the
-- pieces (fx_train_*, sfx_train_absorb) are replaceable assets.
-- Cosmetic and local only.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Absorb = require(Shared.Core.Absorb)
local Assets = require(Shared.Assets)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Effects = require(script.Parent.Parent.MoldEffects)
local StudMotion = require(script.Parent.Parent.StudMotion)
local Theme = require(script.Parent.Parent.Theme)
local Ui = require(script.Parent.Parent.Ui)

local AbsorbController = {}
local config = GameConfig.absorb

local GAIN_COLOR = Color3.fromHex("B6FF6E")
local GAIN_COLUMNS = { 0, 112, -112 } -- px, so close gains sit side by side
local MIN_SATURATION = 0.7
local WHITE = Color3.new(1, 1, 1)
local IDLE_SECONDS = 2 -- no gains for this long: the orb pool is destroyed
local LOSE_STUDS = 60 -- the mold teleported away: drop the orbs

type Orb = {
	part: BasePart,
	trail: Trail?,
	launch: number,
	from: Vector3,
	bend: Vector3, -- the curve's control point
	live: boolean,
	last: boolean, -- the final orb of a wave that shakes the screen
	merge: number,
}
type Piece = { part: BasePart, size: Vector3, position: Vector3, tall: Vector3 }
type Source = { model: Model, base: Vector3, height: number, width: number, pieces: { Piece } }

local random = Random.new()
local folder: Folder
local anchor: Part -- at the training object: holds the ring and the pop
local board: Frame -- follows the object on screen
local blip: Sound?
local ring: Instance?
local pop: Instance?

local source: Source? = nil
local hitAt = -math.huge
local tier = 0
local accent = WHITE
local free: { Orb } = {}
local flying: { Orb } = {}
local gains: { number } = {}
local gainCount = 0
local lastGain = -math.huge
local bigAt = -math.huge
local shakeAt = -math.huge
local shaking = false

-- The mold being swelled, with the size and joint to give back.
local mold: Model? = nil
local joint: Motor6D? = nil
local moldScale = 1
local jointC0 = CFrame.identity
local moldHeight = 0
local pulseAt = -math.huge
local pulseFrom = 1

-- Neon and bloom wash the pads' pastel accents out to white, so deepen them first.
local function vivid(color: Color3): Color3
	local hue, saturation = color:ToHSV()
	return Color3.fromHSV(hue, math.max(saturation, MIN_SATURATION), 1)
end

local function tintAll(root: Instance?, color: Color3)
	if not root then
		return
	end
	local sequence = ColorSequence.new(color:Lerp(WHITE, 0.25), color)
	for _, item in root:GetDescendants() do
		if item:IsA("ParticleEmitter") or item:IsA("Trail") then
			item.Color = sequence
		end
	end
end

local function emit(root: Instance?, at: Vector3)
	if root and root:IsA("Attachment") then
		root.WorldPosition = at
		for _, item in root:GetChildren() do
			if item:IsA("ParticleEmitter") then
				item:Emit(item:GetAttribute("EmitCount") or 1)
			end
		end
	end
end

local function show(orb: Orb, live: boolean)
	orb.live = live
	orb.part.Transparency = if live then 0 else 1
	for _, item in orb.part:GetChildren() do
		if item:IsA("ParticleEmitter") or item:IsA("Trail") then
			item.Enabled = live
		end
	end
end

local function clearOrbs()
	for _, list in { free, flying } do
		for _, orb in list do
			orb.part:Destroy()
		end
		table.clear(list)
	end
end

local function makeOrb(): Orb
	local made = Assets.piece("fx_train_orb")
	local part: BasePart
	if made and made:IsA("BasePart") then
		part = made
	else
		local ball = Effects.part("fx_train_orb", accent, folder)
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one
		part = ball
	end
	local size = config.orbSize[tier]
	part.Size *= size
	part.Color = accent
	for _, item in part:GetChildren() do
		if item:IsA("ParticleEmitter") then
			local keys = {}
			for _, key in item.Size.Keypoints do
				table.insert(keys, NumberSequenceKeypoint.new(key.Time, key.Value * size))
			end
			item.Size = NumberSequence.new(keys)
		end
	end
	local trail: Trail? = nil
	if Absorb.hasTrail(tier) then
		local piece = Assets.piece("fx_train_trail")
		if piece and piece:IsA("Trail") then
			local function edge(y: number): Attachment
				local attachment = Instance.new("Attachment")
				attachment.Position = Vector3.yAxis * y * size
				attachment.Parent = part
				return attachment
			end
			piece.Attachment0 = edge(0.4)
			piece.Attachment1 = edge(-0.4)
			piece.Parent = part
			trail = piece
		end
	end
	tintAll(part, accent)
	part.Parent = folder
	local orb: Orb = {
		part = part,
		trail = trail,
		launch = 0,
		from = Vector3.zero,
		bend = Vector3.zero,
		live = false,
		last = false,
		merge = 0,
	}
	show(orb, false)
	return orb
end

local function poseSource(height: number)
	if not source then
		return
	end
	-- Flatter is wider, so the object keeps its bulk.
	local wide = 1 + (1 - height) * 0.5
	for _, piece in source.pieces do
		local offset = piece.position - source.base
		piece.part.Size = piece.size * (Vector3.one * wide + piece.tall * (height - wide))
		piece.part.Position = source.base + offset * Vector3.new(wide, height, wide)
	end
end

local function restoreSource()
	if source then
		for _, piece in source.pieces do
			piece.part.Size = piece.size
			piece.part.Position = piece.position
		end
	end
	hitAt = -math.huge
end

local function useSource(model: Model): Source
	if source and source.model == model then
		return source
	end
	restoreSource()
	local bounds, size = model:GetBoundingBox()
	local pieces: { Piece } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			-- Which of the part's own axes points up, so turned parts flatten too.
			local up = part.CFrame:VectorToObjectSpace(Vector3.yAxis)
			local x, y, z = math.abs(up.X), math.abs(up.Y), math.abs(up.Z)
			local tall = if y >= x and y >= z
				then Vector3.yAxis
				elseif x >= z then Vector3.xAxis
				else Vector3.zAxis
			table.insert(
				pieces,
				{ part = part, size = part.Size, position = part.Position, tall = tall }
			)
		end
	end
	local made: Source = {
		model = model,
		base = bounds.Position - Vector3.yAxis * size.Y / 2,
		height = size.Y,
		width = math.min(size.X, size.Z),
		pieces = pieces,
	}
	source = made
	return made
end

local function poseMold(scale: number)
	if mold and joint and mold.Parent then
		mold:ScaleTo(moldScale * scale)
		-- Grow up from the floor, not out from the middle.
		joint.C0 = jointC0 + Vector3.yAxis * moldHeight * (scale - 1) / 2
	end
end

local function restoreMold()
	poseMold(1)
	mold, joint = nil, nil
end

-- Landings within `merge` seconds of the last pulse are part of it. A later one
-- restarts the pulse from the current size, so pulses never stack.
local function pulse(now: number, merge: number, model: Model)
	if now - pulseAt < merge then
		return
	end
	if mold ~= model then
		restoreMold()
		local found = model:FindFirstChild("MoldBodyJoint", true)
		if not found or not found:IsA("Motor6D") then
			return
		end
		mold, joint = model, found
		moldScale, jointC0 = model:GetScale(), found.C0
		moldHeight = model:GetExtentsSize().Y
		pulseFrom = 1
	else
		pulseFrom = Absorb.swell(pulseFrom, now - pulseAt)
	end
	pulseAt = now
	if blip then
		blip.PlaybackSpeed = Absorb.pitch(tier)
		blip:Play()
	end
end

local function floatGain(amount: number)
	gainCount += 1
	local x = if #gains > 1 then GAIN_COLUMNS[gainCount % #GAIN_COLUMNS + 1] else 0
	local label = StudMotion.floatText(
		board,
		`+{Ui.short(amount)}`,
		UDim2.new(0.5, x, 0, 58),
		UDim2.fromOffset(132, 42),
		GAIN_COLOR,
		function(text)
			Theme.type(text, 42)
		end
	)
	label.Name = "FloatingGain"
end

local function onGain(amount: number, pad: string, model: Model)
	local now = os.clock()
	for i = #gains, 1, -1 do
		if now - gains[i] > config.busySeconds then
			table.remove(gains, i)
		end
	end
	table.insert(gains, now)
	lastGain = now

	local from = useSource(model)
	local color = model:GetAttribute("Accent")
	local nextAccent = vivid(if typeof(color) == "Color3" then color else GAIN_COLOR)
	local nextTier = Absorb.tier(pad)
	if nextTier ~= tier or nextAccent ~= accent then
		clearOrbs()
		tier, accent = nextTier, nextAccent
		tintAll(ring, accent)
		tintAll(pop, accent)
	end

	hitAt = now
	local top = from.base + Vector3.yAxis * from.height * 0.8
	anchor.Position = top
	floatGain(amount)
	local big = Absorb.isBig(tier) and now - bigAt > config.busySeconds
	if big then
		bigAt = now
		emit(ring, from.base + Vector3.yAxis * from.height * 0.35)
	end

	local count = Absorb.orbCount(tier, #gains, #flying)
	local stagger = Absorb.stagger(count)
	local turn = random:NextNumber(0, math.pi * 2)
	for i = 1, count do
		local orb = table.remove(free) or makeOrb()
		-- Each orb pops up and out its own way (golden angle), then curves in.
		local angle = turn + i * 2.4
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		orb.from = top + out * from.width * 0.2
		orb.bend = top
			+ out * (from.width * 0.5 + random:NextNumber(1.5, 3))
			+ Vector3.yAxis * random:NextNumber(2.5, 4.5)
		orb.launch = now + config.launchDelay + (i - 1) * stagger
		orb.last = big and i == count
		orb.merge = Absorb.mergeSeconds(#gains)
		table.insert(flying, orb)
	end
end

local function stepOrbs(now: number, body: Model, root: BasePart)
	local center = root.Position
	local reach = math.min(root.Size.X, root.Size.Y, root.Size.Z) * 0.45
	for i = #flying, 1, -1 do
		local orb = flying[i]
		local t = (now - orb.launch) / config.flightSeconds
		if t < 0 then
			continue
		end
		if not orb.live then
			orb.part.Position = orb.from
			if orb.trail then
				orb.trail:Clear()
			end
			show(orb, true)
		end
		local target = center + (orb.bend - center).Unit * reach
		if t < 1 then
			-- Quick pop, short hang, fast dive.
			local s = t * t * 0.55 + t * 0.45
			orb.part.Position = orb.from:Lerp(orb.bend, s):Lerp(orb.bend:Lerp(target, s), s)
			continue
		end
		emit(pop, target)
		pulse(now, orb.merge, body)
		if orb.last and not GuiService.ReducedMotionEnabled then
			shakeAt = now
		end
		show(orb, false)
		table.remove(flying, i)
		table.insert(free, orb)
	end
end

-- The "+N" starts at the object's middle, below its sign. Up close the object can
-- leave the view, so the number stays inside the middle of the screen, off the HUD.
local function placeBoard()
	local camera = workspace.CurrentCamera
	if not source or not camera then
		return
	end
	local point = camera:WorldToViewportPoint(source.base + Vector3.yAxis * source.height / 2)
	board.Visible = point.Z > 0
	local view = camera.ViewportSize
	board.Position = UDim2.fromOffset(
		math.clamp(point.X, view.X * 0.4, view.X * 0.6),
		math.clamp(point.Y, view.Y * 0.25, view.Y * 0.75)
	)
end

local function step()
	local now = os.clock()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local body = character and character:FindFirstChild("MoldBody")

	if now - lastGain < IDLE_SECONDS then
		placeBoard()
	end
	if hitAt > -math.huge then
		if now - hitAt >= config.squashSeconds then
			restoreSource()
		else
			poseSource(Absorb.squash(now - hitAt))
		end
	end

	if #flying > 0 then
		local root = if body and body:IsA("Model") then body.PrimaryPart else nil
		if
			root
			and humanoid
			and humanoid.Health > 0
			and (root.Position - anchor.Position).Magnitude < LOSE_STUDS
		then
			stepOrbs(now, body :: Model, root)
		else
			clearOrbs()
		end
	elseif #free > 0 and now - lastGain > IDLE_SECONDS then
		clearOrbs()
	end

	if mold then
		if mold ~= body or now - pulseAt >= config.swellRise + config.swellFall then
			restoreMold()
		else
			poseMold(Absorb.swell(pulseFrom, now - pulseAt))
		end
	end

	-- CameraOffset moves the view without fighting the camera script.
	if humanoid then
		local shake = (now - shakeAt) / config.shakeSeconds
		if shake < 1 then
			shaking = true
			humanoid.CameraOffset = random:NextUnitVector() * config.shakeStuds * (1 - shake)
		elseif shaking then
			shaking = false
			humanoid.CameraOffset = Vector3.zero
		end
	end
end

function AbsorbController.start()
	folder = Instance.new("Folder")
	folder.Name = "Absorb"
	folder.Parent = workspace

	anchor = Effects.part("AbsorbAnchor", WHITE, folder)
	anchor.Size = Vector3.one * 0.05
	anchor.Transparency = 1
	local gui = Instance.new("ScreenGui")
	gui.Name = "TrainingGain"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1 -- under the HUD and menus
	board = Instance.new("Frame")
	board.Name = "Board"
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Size = UDim2.fromOffset(360, 84)
	board.BackgroundTransparency = 1
	board.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	ring = Assets.piece("fx_train_ring")
	if ring then
		ring.Parent = anchor
	end
	pop = Assets.piece("fx_train_pop")
	if pop then
		pop.Parent = anchor
	end
	local sound = Assets.piece("sfx_train_absorb")
	if sound and sound:IsA("Sound") then
		sound.Parent = folder
		blip = sound
	end

	RunService.RenderStepped:Connect(step)
	task.spawn(function()
		local remote = Net.client("TrainingGain")
		if remote then
			remote.OnClientEvent:Connect(function(amount: unknown, pad: unknown, model: unknown)
				if
					typeof(amount) == "number"
					and typeof(pad) == "string"
					and typeof(model) == "Instance"
					and model:IsA("Model")
				then
					onGain(amount, pad, model)
				end
			end)
		end
	end)
end

return AbsorbController
