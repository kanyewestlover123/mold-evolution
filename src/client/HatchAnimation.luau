--!strict
-- HatchAnimation: the egg hatch sequence. Display only: the server already
-- rolled the spores and saved them before this starts.
--
--   1. Egg beat   - the egg (one per hatched spore) drops in with a bounce.
--   2. Build-up   - three shakes, each harder, the egg glowing more and more
--                   in the colour of the best rarity inside.
--   3. Crack      - the egg swells and pops with a flash (eggs in a multi-hatch
--                   crack one after another); fx_egg_open plays at the real egg.
--   4. Reveal     - the rolled spore spins in front of rays in its rarity
--                   colour, with its rarity and name, long enough to read.
--
-- Hatches queue. While more are waiting (repeat or auto-hatch) the short
-- version plays, except that Legendary and above always get the full build-up
-- and the long hold. Tapping skips to the reveal, and ends a reveal once it
-- has been up for `minRead` seconds. Timing lives in GameConfig.hatch.animation.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Hatch = require(Shared.Core.Hatch)

local Ui = require(script.Parent.Ui)

local HatchAnimation = {}

local A = GameConfig.hatch.animation

export type Result = { id: string, name: string, rarity: string, reveal: boolean }

type Job = { egg: number, results: { Result }, onDone: () -> () }

type Slot = {
	frame: Frame,
	scale: UIScale,
	egg: ViewportFrame,
	eggModel: Model?,
	eggPivot: CFrame,
	eggBottom: Vector3,
	rays: Frame,
	spore: ViewportFrame?,
	sporeModel: Model?,
	sporePivot: CFrame,
	sporeCenter: Vector3,
	result: Result,
	color: Color3,
	cracked: boolean,
}

local queue: { Job } = {}
local playing = false
local skip = false
local auto = false

local overlay: TextButton
local flash: Frame
local hint: TextLabel

local rarityRank: { [string]: number } = {}
for i, r in Balance.rarities do
	rarityRank[r.name] = i
end

-- Ease-out with a little overshoot (UI "pop").
local function backOut(f: number): number
	local c = 1.7
	local g = f - 1
	return 1 + (c + 1) * g * g * g + c * g * g
end

-- Run `step(f)` every frame for `seconds`, f going 0 -> 1. A tap finishes the
-- phase at once when `skippable`; `minSkip` delays when a tap counts.
local function phase(seconds: number, step: (number) -> (), skippable: boolean, minSkip: number?)
	local start = os.clock()
	while true do
		local elapsed = os.clock() - start
		if elapsed >= seconds then
			break
		end
		if skippable and skip and elapsed >= (minSkip or 0) then
			break
		end
		step(elapsed / seconds)
		RunService.RenderStepped:Wait()
	end
	step(1)
end

local function modelOf(viewport: ViewportFrame): Model?
	return viewport:FindFirstChildOfClass("Model")
end

-- Rays behind a spore: thin bars in the rarity colour, slowly spinning.
local function makeRays(parent: Frame, color: Color3, big: boolean): Frame
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(if big then 2 else 1.55, if big then 2 else 1.55)
	rays.BackgroundTransparency = 1
	rays.Visible = false
	rays.ZIndex = 0
	local bars = if big then 8 else 6
	for k = 0, bars - 1 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.new(1, 0, 0, if big then 16 else 11)
		bar.Rotation = k * 180 / bars
		bar.BackgroundColor3 = color
		bar.BackgroundTransparency = 0.55
		bar.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = bar
		bar.Parent = rays
	end
	rays.Parent = parent
	return rays
end

-- The hub egg the hatch came from (its prompt carries the egg index).
local function eggAt(index: number): Instance?
	local world = workspace:FindFirstChild("World")
	local hub = world and world:FindFirstChild("Hub")
	local garden = hub and hub:FindFirstChild("HatchGarden")
	if not garden then
		return nil
	end
	for _, d in garden:GetDescendants() do
		if d:IsA("ProximityPrompt") and d:GetAttribute("EggIndex") == index then
			return d.Parent
		end
	end
	return nil
end

local function makeSlot(i: number, count: number, egg: number, result: Result): Slot
	local frame = Instance.new("Frame")
	frame.Name = if result.reveal
		then (if result.rarity == "Secret" then "ui_reveal_secret" else "ui_reveal_legendary")
		else `Hatch{i}`
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	local size = if count > 1 then 170 else 210
	frame.Size = UDim2.fromOffset(size, size)
	frame.Position = UDim2.new(0.5, (i - (count + 1) / 2) * (size + 50), 0.42, 0)
	frame.BackgroundTransparency = 1
	frame.ZIndex = 2
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	frame.Parent = overlay

	local color = Ui.rarity(result.rarity)
	local rays = makeRays(frame, color, result.reveal)
	local eggView = Ui.preview(frame, Balance.eggs[egg].id, UDim2.new(), UDim2.fromScale(1, 1))
	eggView.ZIndex = 1
	local model = modelOf(eggView)
	local pivot = if model then model:GetPivot() else CFrame.new()
	local bottom = Vector3.zero
	if model then
		local box, extents = model:GetBoundingBox()
		bottom = box.Position - Vector3.new(0, extents.Y / 2, 0)
	end
	return {
		frame = frame,
		scale = scale,
		egg = eggView,
		eggModel = model,
		eggPivot = pivot,
		eggBottom = bottom,
		rays = rays,
		spore = nil,
		sporeModel = nil,
		sporePivot = CFrame.new(),
		sporeCenter = Vector3.zero,
		result = result,
		color = color,
		cracked = false,
	}
end

-- Tilt the egg about its base (the camera looks along +z, so a z roll reads as
-- a left/right rock).
local function tilt(s: Slot, angle: number)
	local m = s.eggModel
	if m then
		local b = s.eggBottom
		m:PivotTo(CFrame.new(b) * CFrame.Angles(0, 0, angle) * CFrame.new(-b) * s.eggPivot)
	end
end

local function reveal(s: Slot)
	s.cracked = true
	s.egg.Visible = false
	s.rays.Visible = not s.result.reveal
	if s.result.reveal then
		local colors = Ui.colors
		local shades = if s.result.rarity == "Secret"
			then { colors.red, colors.orange, colors.yellow, colors.green, colors.blue, colors.pink }
			else { s.color, colors.yellow }
		Ui.brickBurst(
			s.frame,
			UDim2.fromScale(0.5, 0.5),
			shades,
			if s.result.rarity == "Secret" then 16 else 10
		)
	end
	local view = Ui.preview(s.frame, s.result.id, UDim2.new(), UDim2.fromScale(1, 1))
	view.ZIndex = 1
	s.spore = view
	local m = modelOf(view)
	s.sporeModel = m
	if m then
		s.sporePivot = m:GetPivot()
		s.sporeCenter = m:GetBoundingBox().Position
	end
	local title = Ui.text(
		s.frame,
		"Rarity",
		string.upper(s.result.rarity) .. (if s.result.reveal then "!" else ""),
		UDim2.new(0, -40, 1, -6),
		UDim2.new(1, 80, 0, if s.result.reveal then 40 else 32),
		if s.result.reveal then 34 else 27
	)
	title.TextColor3 = s.color
	title.ZIndex = 3
	local name = Ui.text(
		s.frame,
		"Spore",
		s.result.name,
		UDim2.new(0, -40, 1, if s.result.reveal then 32 else 24),
		UDim2.new(1, 80, 0, 28),
		22
	)
	name.ZIndex = 3
	Ui.pop(s.frame)
end

local function spin(s: Slot, t: number)
	local m = s.sporeModel
	if m then
		local c = s.sporeCenter
		local bob = math.sin(t * 2.4) * 0.08
		m:PivotTo(
			CFrame.new(c + Vector3.new(0, bob, 0))
				* CFrame.Angles(0, t * 1.4, 0)
				* CFrame.new(-c)
				* s.sporePivot
		)
	end
	s.rays.Rotation = t * (if s.result.reveal then 40 else 22)
end

local function bestColor(results: { Result }): (Color3, number)
	local best = results[1]
	for _, r in results do
		if (rarityRank[r.rarity] or 0) > (rarityRank[best.rarity] or 0) then
			best = r
		end
	end
	return Ui.rarity(best.rarity), rarityRank[best.rarity] or 1
end

local function play(job: Job, fast: boolean)
	local results = job.results
	local count = #results
	local anyReveal = false
	for _, r in results do
		anyReveal = anyReveal or r.reveal
	end
	local tl = Hatch.timeline(A, count, fast, anyReveal)
	local glowColor, rank = bestColor(results)
	-- Common eggs barely glow; better rarities glow harder.
	local glowStrength = math.clamp(0.15 + 0.12 * (rank - 1), 0.15, 0.85)

	skip = false
	overlay.Visible = true
	hint.Visible = false
	local slots: { Slot } = {}
	for i, r in results do
		slots[i] = makeSlot(i, count, job.egg, r)
	end
	local startBackdrop = overlay.BackgroundTransparency

	-- 1. Egg beat
	phase(tl.intro, function(f)
		overlay.BackgroundTransparency = startBackdrop + (0.4 - startBackdrop) * math.min(1, f * 2)
		for _, s in slots do
			s.scale.Scale = math.max(0, backOut(f))
		end
	end, true)

	-- 2. Build-up: harder shakes, growing glow
	local beats = if tl.shake < 0.6 then 1 else 3
	local lastBeat = 0
	phase(tl.shake, function(f)
		local beatF = f * beats
		local k = math.min(beats, math.floor(beatF) + 1)
		local local01 = beatF - (k - 1)
		if k ~= lastBeat and f < 1 then
			lastBeat = k
			Assets.playSound("sfx_egg_shake")
		end
		local amp = math.rad(({ 9, 15, 24 })[if beats == 1 then 3 else k])
		-- rock during the first 60% of each beat, then settle
		local rock = if local01 < 0.6
			then amp * math.sin(local01 / 0.6 * math.pi * 4) * (1 - local01 / 0.6 * 0.5)
			else 0
		local glow = glowStrength * f
		for _, s in slots do
			tilt(s, if f >= 1 then 0 else rock)
			s.egg.ImageColor3 = Color3.new(1, 1, 1):Lerp(glowColor, glow)
			s.scale.Scale = 1 + 0.06 * math.max(0, 1 - local01 * 4) * (k / beats)
		end
	end, true)

	-- 3. Crack, one egg after another
	local fxAt = eggAt(job.egg)
	if fxAt then
		Assets.playEffect("fx_egg_open", fxAt)
	end
	local crackEach = tl.crack - tl.stagger * (count - 1)
	local flashed: { [number]: boolean } = {}
	phase(tl.crack, function(f)
		local t = f * tl.crack
		for i, s in slots do
			local start = (i - 1) * tl.stagger
			local localF = math.clamp((t - start) / math.max(crackEach, 1e-3), 0, 1)
			if t >= start and not flashed[i] then
				flashed[i] = true
				Assets.playSound("sfx_hatch")
				flash.BackgroundTransparency = if i == 1 then 0.1 else 0.45
			end
			if not s.cracked then
				s.scale.Scale = 1 + 0.35 * localF
				s.egg.ImageTransparency = localF * 0.6
				tilt(s, math.sin(localF * 40) * math.rad(6) * localF)
				if localF >= 1 then
					s.scale.Scale = 1
					reveal(s)
				end
			end
		end
		flash.BackgroundTransparency = math.min(1, flash.BackgroundTransparency + 0.08)
	end, true)
	for _, s in slots do
		if not s.cracked then
			reveal(s)
		end
	end
	flash.BackgroundTransparency = 1

	-- 4. Reveal: hold long enough to read
	if anyReveal then
		Assets.playSound("sfx_reveal_rare")
	end
	skip = false
	hint.Visible = true
	local spinStart = os.clock()
	phase(tl.hold, function()
		local t = os.clock() - spinStart
		for _, s in slots do
			spin(s, t)
		end
	end, true, A.minRead)
	hint.Visible = false

	-- Out
	local last = #queue == 0
	phase(tl.outro, function(f)
		for _, s in slots do
			s.scale.Scale = 1 - 0.25 * f
			if s.spore then
				s.spore.ImageTransparency = f
			end
			s.rays.Visible = f < 0.5
			for _, d in s.frame:GetChildren() do
				if d:IsA("TextLabel") then
					d.TextTransparency = f
					local stroke = d:FindFirstChildOfClass("UIStroke")
					if stroke then
						stroke.Transparency = f
					end
				end
			end
		end
		if last then
			overlay.BackgroundTransparency = 0.4 + 0.6 * f
		end
	end, false)
	for _, s in slots do
		s.frame:Destroy()
	end
	skip = false
end

local function pump()
	if playing then
		return
	end
	playing = true
	task.spawn(function()
		while #queue > 0 do
			local job = table.remove(queue, 1) :: Job
			local fast = #queue > 0 or auto
			local ok, err = pcall(play, job, fast)
			if not ok then
				warn(`[HatchAnimation] {err}`)
				for _, c in overlay:GetChildren() do
					if c:IsA("Frame") and c ~= flash then
						c:Destroy()
					end
				end
			end
			job.onDone()
		end
		overlay.Visible = false
		overlay.BackgroundTransparency = 1
		flash.BackgroundTransparency = 1
		playing = false
	end)
end

local function hasReveal(job: Job): boolean
	for _, r in job.results do
		if r.reveal then
			return true
		end
	end
	return false
end

--- Queue a hatch. `onDone` runs when it has been shown (or skipped because
--- too many were waiting), so the caller can list the results then.
function HatchAnimation.play(egg: number, results: { Result }, onDone: () -> ())
	if not Balance.eggs[egg] or #results == 0 then
		onDone()
		return
	end
	table.insert(queue, { egg = egg, results = results, onDone = onDone })
	-- Too many waiting: drop the oldest ordinary ones (never a Legendary+).
	while #queue > A.maxQueue do
		local dropped = false
		for i, job in queue do
			if not hasReveal(job) then
				table.remove(queue, i)
				job.onDone()
				dropped = true
				break
			end
		end
		if not dropped then
			break
		end
	end
	pump()
end

--- Auto-hatch running: use the short version even with nothing queued.
function HatchAnimation.setAuto(on: boolean)
	auto = on
end

function HatchAnimation.start()
	-- A full-screen button: dims the world and catches the skip tap, so taps
	-- never fall through to the menus underneath while a hatch plays.
	overlay = Instance.new("TextButton")
	overlay.Name = "HatchSequence"
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.BackgroundColor3 = Color3.fromRGB(10, 14, 30)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 50
	overlay.Visible = false
	overlay.Parent = Ui.root()
	overlay.Activated:Connect(function()
		skip = true
	end)

	flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 10
	flash.Parent = overlay

	hint = Ui.text(
		overlay,
		"Hint",
		"Tap to continue",
		UDim2.new(0.5, -150, 1, -44),
		UDim2.fromOffset(300, 26),
		17
	)
	hint.TextColor3 = Ui.colors.muted
	hint.ZIndex = 3
	hint.Visible = false
end

return HatchAnimation
