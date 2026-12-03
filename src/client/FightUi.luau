--!strict
-- Fight result overlays (UI remake 2026-12-02, FigCraft page "11 Zone screens").
-- Positions are the FigCraft frames' numbers (844 x 390, centred on the canvas).
-- Disinfected: red wash, spray streaks, rising bubbles, scrolling hazard rails, a tilted Red
-- banner that drops in and shakes, a dark detail chip, the zone's unit taunting and the
-- player's mold falling. On a Zone 1 retry a gold ring counts down the calm seconds.
-- It ignores input, so the player keeps moving. The Zone Cleared screen was removed on
-- 2026-12-03 (Selim): a clear only updates the cash-out sign and the objective panel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local StudStyle = require(Shared.StudStyle)
local Ui = require(script.Parent.Ui)
local StudMotion = require(script.Parent.StudMotion)
local ClientState = require(script.Parent.ClientState)

local FightUi = {}
local overlay: Frame?

function FightUi.onFightEnd()
	if overlay and overlay.Name ~= "ui_disinfected" then
		FightUi.dismiss()
	end
end

local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors
local white = Color3.new(1, 1, 1)

-- A FigCraft frame position (844 x 390) placed relative to the canvas centre.
local function frame(x: number, y: number): UDim2
	return at(0.5, x - 422, 0.5, y - 195)
end

function FightUi.dismiss()
	if overlay then
		overlay:Destroy()
		overlay = nil
	end
end

local function resultStage(id: string, duration: number): Frame
	FightUi.dismiss()
	local stage = Ui.layer(Ui.menuRoot(), id, UDim2.new(), UDim2.fromScale(1, 1))
	stage.ZIndex = 20
	overlay = stage
	task.delay(duration, function()
		if overlay == stage then
			StudMotion.tween(stage, 0.25, { BackgroundTransparency = 1 })
			for _, d in stage:GetDescendants() do
				if d:IsA("GuiObject") then
					d.Visible = false
				end
			end
			task.wait(0.05)
			if overlay == stage then
				FightUi.dismiss()
			end
		end
	end)
	return stage
end

local function equippedMold(): string
	local state = ClientState.data
	return if state and typeof(state.equippedMold) == "string"
		then state.equippedMold
		else "mold_01"
end

local function activeZone(): number
	local zone = Players.LocalPlayer:GetAttribute("ActiveZone")
	return if typeof(zone) == "number" and zone >= 1 then zone else 1
end

-- Full-screen vertical wash.
local function wash(stage: Frame, top: Color3, bottom: Color3, transparency: number)
	local fill = Ui.layer(stage, "Wash", UDim2.new(), UDim2.fromScale(1, 1))
	fill.BackgroundTransparency = transparency
	fill.BackgroundColor3 = white
	fill.ZIndex = 0
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = fill
	return fill
end

local function hazardRails(stage: Frame)
	for _, top in { true, false } do
		local rail = Ui.layer(
			stage,
			"Hazard",
			at(0, 0, if top then 0 else 1, if top then 0 else -18),
			at(1, 0, 0, 18)
		)
		rail.ClipsDescendants = true
		rail.BackgroundTransparency = 0
		rail.BackgroundColor3 = color.ink
		rail.ZIndex = 5
		local belt = Ui.layer(rail, "Belt", size(-40, 0), at(1, 80, 1, 0))
		for i = 0, 60 do
			local stripe = Ui.layer(belt, "Stripe", size(13 + i * 40, -11), size(18, 40))
			stripe.Rotation = -35
			stripe.BackgroundTransparency = 0
			stripe.BackgroundColor3 = Color3.fromHex("FFD23A")
			stripe.ZIndex = 5
		end
		-- Scroll one stripe period, forever (opposite ways top and bottom).
		belt.Position = size(if top then -40 else 0, 0)
		TweenService:Create(
			belt,
			TweenInfo.new(0.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{ Position = size(if top then 0 else -40, 0) }
		):Play()
	end
end

local function streaks(stage: Frame)
	for _, s in { { 213, 40 }, { 775, 70 } } do
		local streak = Ui.layer(stage, "Streak", frame(s[1], -35), size(s[2], 520))
		streak.Rotation = -30
		streak.BackgroundTransparency = 0.82
		streak.BackgroundColor3 = white
		streak.ZIndex = 1
	end
end

local function bubbles(stage: Frame)
	for i, b in { { 120, 250, 46 }, { 690, 220, 60 }, { 600, 80, 30 }, { 210, 70, 36 } } do
		local bubble = Ui.layer(stage, "Bubble", frame(b[1], b[2]), size(b[3], b[3]))
		bubble.BackgroundTransparency = 0.55
		bubble.BackgroundColor3 = Color3.fromHex("FFD6D6")
		bubble.ZIndex = 2
		StudStyle.corner(bubble, b[3])
		local ring = StudStyle.stroke(bubble, Color3.fromHex("E8FFFF"), 3)
		ring.Transparency = 0.2
		StudMotion.tween(
			bubble,
			2 + i * 0.3,
			{ Position = frame(b[1], b[2] - 60), BackgroundTransparency = 0.9 },
			Enum.EasingStyle.Sine
		)
	end
end

function FightUi.disinfected(stake: number, infected: number?, total: number?)
	local calm = GameConfig.ai.calmAfterDisinfect
	local retry = stake <= 0
	local stage = resultStage("ui_disinfected", if retry then calm else 2.2)
	wash(stage, Color3.fromHex("C2324A"), Color3.fromHex("8A2A10"), 0.3)
	streaks(stage)
	bubbles(stage)
	hazardRails(stage)

	local banner = Ui.layer(stage, "ui_disinfected", frame(172, 96), size(500, 92))
	Ui.plate(banner, "Red", true, 14)
	banner.ZIndex = 3
	Ui.text(banner, "Title", "DISINFECTED!", size(10, 0), size(480, 87), 60).ZIndex = 4

	local detail = if stake > 0
		then `{Ui.short(stake)} UNBANKED COINS LOST`
		elseif infected and total then `{infected}/{total} STAY INFECTED`
		else "BACK TO THE ENTRANCE"
	local chip = Ui.layer(stage, "Detail", frame(172, 214), size(500, 36))
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = Color3.fromHex("141414")
	chip.ZIndex = 3
	StudStyle.corner(chip, 10)
	StudStyle.stroke(chip, color.ink, 4)
	local detailText = Ui.text(chip, "Text", detail, size(10, 0), size(480, 36), 23)
	detailText.TextColor3 = Color3.fromHex("FFF0A0")
	detailText.ZIndex = 4

	local taunt = Ui.preview(
		stage,
		string.format("unit_%02d_small", activeZone()),
		frame(150, 74),
		size(76, 76)
	)
	taunt.Rotation, taunt.ZIndex = -14, 4
	StudMotion.wiggle(taunt, 10)
	local fallen = Ui.preview(stage, equippedMold(), frame(694, 200), size(80, 80))
	fallen.ZIndex = 4
	StudMotion.tween(
		fallen,
		0.6,
		{ Position = frame(694, 241), Rotation = 160 },
		Enum.EasingStyle.Bounce
	)

	if retry then
		local ring = Ui.layer(stage, "Countdown", frame(396, 266), size(52, 52))
		ring.BackgroundTransparency = 0
		ring.BackgroundColor3 = white
		ring.ZIndex = 4
		StudStyle.corner(ring, 26)
		StudStyle.stroke(ring, color.ink, 4)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(Color3.fromHex("FFE27A"), Color3.fromHex("FF9F00"))
		g.Rotation = 90
		g.Parent = ring
		local number = Ui.text(ring, "Number", tostring(calm), size(0, 2), size(52, 46), 46)
		number.ZIndex = 5
		task.spawn(function()
			for n = calm, 1, -1 do
				if not ring.Parent then
					return
				end
				number.Text = tostring(n)
				StudMotion.pop(ring, 0.7)
				task.wait(1)
			end
		end)
	end

	-- Drop in tilted, settle at -3 degrees, then a jolt.
	banner.Rotation = -12
	banner.Position = frame(172, 0)
	StudMotion.tween(
		banner,
		0.35,
		{ Position = frame(172, 96), Rotation = -3 },
		Enum.EasingStyle.Back
	)
	task.delay(0.36, function()
		if banner.Parent then
			StudMotion.shake(banner, 8)
		end
	end)
end

return FightUi
