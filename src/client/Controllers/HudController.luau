--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Progression = require(Shared.Core.Progression)
local Strength = require(Shared.Core.Strength)
local Monetization = require(Shared.Config.Monetization)
local Ui = require(script.Parent.Parent.Ui)
local View = require(script.Parent.Parent.HudView)
local ClientState = require(script.Parent.Parent.ClientState)
local StudMotion = require(script.Parent.Parent.StudMotion)
local Theme = require(script.Parent.Parent.Theme)

local HudController = {}
local screens: { [string]: { open: () -> (), panel: GuiObject } } = {}
local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

-- Timed boosts running now, by kind. endsAt is a server time.
export type Boosts = { [string]: { multiplier: number, endsAt: number } }

local boostChips: { [string]: { frame: Frame, label: TextLabel, name: string } } = {}
local refreshActions: (() -> ())? = nil
local showRewards: ((ready: number, countdown: string) -> ())? = nil

--- RewardsController: gifts ready to open, and the time to the next one.
function HudController.setRewards(ready: number, countdown: string)
	if showRewards then
		showRewards(ready, countdown)
	end
end

--- RewardsController: the timed boosts and their countdowns.
function HudController.setBoosts(boosts: Boosts, now: number)
	for kind, chip in boostChips do
		local boost = boosts[kind]
		local running = boost ~= nil and boost.endsAt > now
		if running then
			chip.label.Text = `{boost.multiplier}x {chip.name} {Format.clock(boost.endsAt - now)}`
		end
		if running and not chip.frame.Visible then
			chip.frame.Visible = true
			StudMotion.pop(chip.frame, 0.7)
		end
		chip.frame.Visible = running
	end
end

function HudController.registerScreen(name: string, open: () -> (), panel: GuiObject)
	screens[name] = { open = open, panel = panel }
	-- A screen registered after the HUD started (Teleport) shows its tile now.
	if refreshActions then
		refreshActions()
	end
end

function HudController.isScreenOpen(): boolean
	for _, screen in screens do
		if screen.panel.Visible then
			return true
		end
	end
	return false
end

function HudController.open(name: string)
	local screen = screens[name]
	if not screen then
		return
	end
	for _, other in screens do
		if other.panel ~= screen.panel then
			other.panel.Visible = false
		end
	end
	screen.open()
end

-- Rebirth (FigCraft "09 Rebirth"): 640 x 330 panel, a purple reward strip with spinning rays,
-- the level bar, RESETS (Red) and KEEPS (Lime) plates with tilted art, REBIRTH! button.
local function rebirthScreen(): (TextLabel, Frame, TextLabel, TextButton)
	local panel = Ui.screen("ui_rebirth", at(0.5, -320, 0.5, -165), size(640, 330))
	local title = Ui.heading(panel, "REBIRTH", function()
		panel.Visible = false
	end)
	title.Position, title.Size = size(0, 20), size(568, 26)
	local badge = Ui.preview(panel, "hub_rebirth_station", size(-52, -43), size(96, 96))
	badge.Rotation, badge.ZIndex = 8, 4
	StudMotion.wiggle(badge, 6)

	local reward = Ui.layer(panel, "Reward", size(12, 76), size(616, 66))
	Theme.plate(reward, "Purple", true, 10)
	local rays = Ui.layer(reward, "RaysClip", size(3, 3), at(1, -6, 1, -8))
	rays.ClipsDescendants = true
	StudMotion.rays(rays, UDim2.fromOffset(57, 30), 160, Color3.new(1, 1, 1), 0.6, 1)
	StudMotion.rays(rays, UDim2.fromOffset(553, 30), 160, Color3.new(1, 1, 1), 0.6, 1)
	local bonus = math.floor(Strength.REBIRTH_BONUS * 100 + 0.5)
	local rewardText =
		Ui.text(reward, "Benefit", `+{bonus}% MULTIPLIER`, size(0, 14), size(616, 26), 46)
	rewardText.ZIndex = 3
	StudMotion.gleam(rewardText)
	local sub = Ui.text(reward, "Sub", "EVERY REP IS WORTH MORE", size(0, 46), size(616, 10), 14)
	sub.TextColor3 = Color3.fromHex("FFD23A")
	sub.ZIndex = 3

	local progress = Ui.bar(panel, "Progress", size(14, 156), size(612, 34), color.green)
	local status = Ui.text(panel, "Status", "", size(14, 156), size(612, 31), 23)
	local function summary(name: string, variant: string, text: string, x: number): Frame
		local plate = Ui.layer(panel, name, size(x, 202), size(300, 70))
		Theme.plate(plate, variant, true, 12)
		local heading = Ui.text(plate, "Title", name, size(14, 10), size(200, 16), 25)
		heading.TextXAlignment = Enum.TextXAlignment.Left
		local body = Ui.text(plate, "Details", text, size(14, 30), size(230, 36), 18)
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.LineHeight = 0.95
		return plate
	end
	local resets = summary("RESETS", "Red", "STRENGTH\nLEVEL AND XP", 12)
	local strengthArt = Ui.icon(resets, "infection", "", size(225, -6), size(76, 76))
	strengthArt.Rotation, strengthArt.ZIndex = 8, 4
	local keeps = summary("KEEPS", "Lime", "COINS, MOLDS, SPORES\nZONES AND REBIRTHS", 328)
	local coinArt = Ui.icon(keeps, "coin", "", size(243, -6), size(66, 66))
	coinArt.Rotation, coinArt.ZIndex = -8, 4
	local accept = Ui.button(panel, "Confirm", "REBIRTH!", size(170, 280), size(300, 44), function()
		local state = ClientState.data
		if state and state.canRebirth then
			Net.send("Rebirth")
			panel.Visible = false
		end
	end, color.green, 39)
	StudMotion.gleam(accept:FindFirstChild("Caption") :: TextLabel)
	HudController.registerScreen("rebirth", function()
		panel.Visible = true
		Ui.pop(panel)
	end, panel)
	return title, progress, status, accept
end

local function trainingGuide(root: Frame, player: Player)
	-- No standing text in the middle of the screen. The line only appears while
	-- the player stands on a pad they cannot use yet ("Requires 2 rebirths").
	local panel = View.plate(root, "HubGuide", "Red", at(0.5, -168, 0, 10), size(336, 36))
	local guide = View.label(panel, "Direction", "", size(10, 0), size(316, 31), 20)
	local function renderGuide()
		local status = player:GetAttribute("TrainingStatus")
		local training = typeof(player:GetAttribute("TrainingRate")) == "number"
		panel.Visible = player:GetAttribute("ActiveZone") == nil
			and not training
			and typeof(status) == "string"
		guide.Text = if typeof(status) == "string" then status else ""
	end
	player:GetAttributeChangedSignal("TrainingRate"):Connect(renderGuide)
	player:GetAttributeChangedSignal("TrainingStatus"):Connect(renderGuide)
	player:GetAttributeChangedSignal("ActiveZone"):Connect(renderGuide)
	Input:GetPropertyChangedSignal("TouchEnabled"):Connect(renderGuide)
	local function bonus(processed: boolean)
		if
			not processed
			and player:GetAttribute("ActiveZone") == nil
			and player:GetAttribute("TrainingRate")
		then
			if not HudController.isScreenOpen() then
				Net.send("TrainingTap")
			end
		end
	end
	Input.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			bonus(processed)
		end
	end)
	Input.TouchTap:Connect(function(_, processed)
		bonus(processed)
	end)
	renderGuide()
end

function HudController.start()
	local root = Ui.root()
	local player = Players.LocalPlayer
	trainingGuide(root, player)
	local left = Enum.TextXAlignment.Left
	-- Layout and font sizes follow the FigCraft frame "HUD hub (remake)" (844x390, the
	-- canvas size), so positions here are that frame's numbers.
	-- Strength on a Mold plate with a rainbow multiplier chip, coins on a Gold plate.
	local stats = View.plate(root, "Stats", "Mold", size(12, 10), size(224, 56))
	Ui.icon(stats, "infection", "", size(-10, -10), size(64, 64), color.green)
	View.label(stats, "StrengthLabel", "STRENGTH", size(58, 5), size(150, 12), 14, nil, left)
	-- Sits 4 px higher and a size smaller than the coins number so long values
	-- ("1.25M") clear the tilted multiplier chip under them.
	local strength = View.label(
		stats,
		"InfectionStrength",
		"-",
		size(58, 16),
		size(158, 22),
		36,
		color.text,
		left
	)
	local chip = Ui.layer(stats, "MultiplierChip", size(107, 46), size(112, 22))
	chip.Rotation = 4
	chip.ZIndex = 3
	Theme.plate(chip, "Rainbow", false, 5)
	local detail = View.label(chip, "StrengthDetail", "", size(4, 0), size(104, 18), 14, nil)
	detail.ZIndex = 4
	StudMotion.gleam(chip)
	local purse = View.plate(root, "CoinsPlate", "Gold", size(12, 84), size(224, 46))
	Ui.icon(purse, "coin", "", size(-8, -4), size(54, 54), color.yellow)
	local coins = View.label(purse, "Coins", "-", size(54, 10), size(162, 22), 39, color.text, left)

	-- Level: a Blue LV badge on the left end of a studded XP bar, VIP chip under its right end.
	local xpPanel = Ui.layer(root, "LevelBar", size(6, 186), size(230, 50))
	local track = View.panel(xpPanel, "ui_xp_level", size(24, 10), size(206, 30))
	local xpFill = View.bar(track, "Bar", size(3, 3), size(200, 24), color.blue)
	local xp = View.label(track, "XP", "", size(24, 6), size(176, 18), 18, nil)
	xp.ZIndex = 4
	local badge = View.plate(xpPanel, "LevelBadge", "Blue", size(0, 0), size(48, 48))
	badge.ZIndex = 3
	View.label(badge, "LV", "LV", size(5, 2), size(20, 8), 11, nil, left).ZIndex = 4
	local level = View.label(badge, "Level", "-", size(2, 12), size(44, 26), 25, nil)
	level.ZIndex = 4
	local vipChip = Ui.layer(xpPanel, "VIPChip", size(185, 38), size(52, 22))
	vipChip.Rotation = 8
	vipChip.ZIndex = 5
	Theme.plate(vipChip, "Rainbow", false, 5)
	local vip = View.label(vipChip, "VIP", "VIP", size(2, 0), size(48, 18), 18)
	vip.ZIndex = 6
	StudMotion.wiggle(vipChip, 6)
	vip.Visible = false

	local dock = Ui.layer(root, "Actions", at(1, -12, 0, 12), size(76, 382))
	dock.AnchorPoint = Vector2.new(1, 0)
	-- One column on PC. On touch screens a column reaches down into the jump
	-- button, so the tiles sit in two rows of up to 3 in the top-right corner.
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = size(76, 70)
	layout.CellPadding = size(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Parent = dock
	local function layoutDock()
		if Input.TouchEnabled then
			dock.Size = size(244, 148)
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.FillDirectionMaxCells = 3
		else
			dock.Size = size(76, 382)
			layout.FillDirection = Enum.FillDirection.Vertical
			layout.FillDirectionMaxCells = 5
		end
	end
	layoutDock()
	Input:GetPropertyChangedSignal("TouchEnabled"):Connect(layoutDock)
	local function action(name: string, tint: Color3, screen: string, order: number, icon: string?)
		local caption = string.upper(name)
		local button = Ui.button(dock, name, caption, UDim2.new(), size(76, 70), function()
			HudController.open(screen)
		end, tint, if #caption > 7 then 13 else 14, false)
		button.LayoutOrder = order
		local label = button:FindFirstChild("Caption")
		if label and label:IsA("TextLabel") then
			label.Position = size(0, 47)
			label.Size = size(76, 14)
			label.ZIndex = 4
		end
		Ui.icon(button, icon or string.lower(name), "", size(12, -4), size(52, 52))
		return button
	end
	local rewards = action("Rewards", Color3.fromHex("FF6CB5"), "rewards", 1, "gift1")
	action("Store", Color3.fromHex("F5AA56"), "store", 2)
	action("Spores", Color3.fromHex("70C355"), "inventory", 3)
	local rebirth = action("Rebirth", Color3.fromHex("52AFEC"), "rebirth", 4)
	local teleport = action("Teleport", Color3.fromHex("C98BFF"), "teleport", 5)
	local function readyBadge(button: TextButton): (Frame, TextLabel)
		local dot = Ui.layer(button, "ReadyBadge", size(56, -8), size(26, 26))
		dot.BackgroundTransparency = 0
		dot.ZIndex = 5
		Ui.block(dot, color.red, false, 13)
		local mark = Ui.text(dot, "Ready", "!", UDim2.new(), size(26, 23), 23)
		mark.ZIndex = 6
		dot.Visible = false
		StudMotion.wiggle(dot)
		return dot, mark
	end
	local ready = readyBadge(rebirth)
	-- The rewards tile counts down to the next gift, then shows how many are ready.
	local giftBadge, giftCount = readyBadge(rewards)
	giftCount.Size = size(26, 22)
	local countdown = Ui.text(rewards, "Countdown", "", size(0, 32), size(76, 14), 13)
	countdown.TextColor3 = Color3.fromHex("FFE27A")
	countdown.ZIndex = 4
	showRewards = function(readyGifts: number, timeLeft: string)
		countdown.Text = if readyGifts > 0 then "CLAIM!" else timeLeft
		giftCount.Text = tostring(readyGifts)
		if readyGifts > 0 and not giftBadge.Visible then
			Ui.pop(giftBadge)
		end
		giftBadge.Visible = readyGifts > 0
	end

	-- Timed boosts from gifts, stacked beside the strength plate while they run.
	local chips = Ui.layer(root, "TimedBoosts", size(248, 12), size(132, 90))
	local chipList = Instance.new("UIListLayout")
	chipList.Padding = UDim.new(0, 6)
	chipList.SortOrder = Enum.SortOrder.LayoutOrder
	chipList.Parent = chips
	local function boostChip(kind: string, name: string, variant: string, order: number)
		local frame = View.plate(chips, kind, variant, UDim2.new(), size(132, 26))
		frame.LayoutOrder = order
		frame.Visible = false
		local label = View.label(frame, "Time", "", size(5, 1), size(122, 19), 13)
		label.ZIndex = 4
		boostChips[kind] = { frame = frame, label = label, name = name }
	end
	boostChip("training", "TRAIN", "Blue", 1)
	boostChip("coins", "COINS", "Gold", 2)
	boostChip("xp", "XP", "Purple", 3)

	local boosts = Ui.layer(root, "Boosts", size(12, 140), size(224, 44))
	local function boost(kind: string, name: string, x: number, tint: Color3)
		local button, label = View.button(boosts, kind, name, size(x, 0), size(108, 44), function()
			Net.send("BuyProduct", kind)
		end, tint)
		Ui.icon(button, kind, "", size(2, 5), size(32, 32), tint)
		label.Position = size(34, 2)
		label.Size = size(70, 36)
		label.TextXAlignment = left
		label.LineHeight = 1.15
		button.Interactable = false
		return button
	end
	local trainingBuy = boost("trainingBoost", "TRAIN", 0, color.blue)
	local coinsBuy = boost("coinBoost", "COINS", 116, color.yellow)
	local function updateActions()
		local inZone = player:GetAttribute("ActiveZone") ~= nil
		boosts.Visible = not inZone
		-- In a run the zone/enemies box (FightController) takes the boosts' slot
		-- and is taller, so the level panel moves down under it.
		xpPanel.Position = if inZone then size(6, 218) else size(6, 186)
		teleport.Visible = not inZone and screens.teleport ~= nil
	end
	player:GetAttributeChangedSignal("ActiveZone"):Connect(updateActions)
	refreshActions = updateActions
	updateActions()
	task.defer(updateActions)
	local title, progress, status, accept = rebirthScreen()
	local offline = Ui.text(
		root,
		"OfflineWarning",
		"STUDIO DATA IS NOT SAVED",
		at(1, -204, 1, -14),
		size(194, 10),
		12
	)
	offline.Visible = false
	local previousTrained: number?
	ClientState.onChange(function(s)
		level.Text = tostring(s.level)
		xp.Text = `{Ui.short(s.xp)} / {Ui.short(s.xpToMax)}`
		xpFill.Size =
			UDim2.fromScale(if s.xpToMax > 0 then math.clamp(s.xp / s.xpToMax, 0, 1) else 0, 1)
		strength.Text = Ui.short(s.infectionStrength)
		detail.Text = `x{Ui.short(s.trainingMultiplier)} MULTI`
		coins.Text = Ui.short(s.coins)
		vipChip.Visible = s.vip
		vip.Visible = s.vip
		if s.canRebirth and not ready.Visible then
			Ui.pop(ready)
		end
		ready.Visible = s.canRebirth
		local trainingOffer = Monetization.trainingBoost[s.trainingBoostSteps + 1]
		local coinOffer = Monetization.coinBoost[s.coinBoostSteps + 1]
		trainingBuy.Text = `TRAIN x{s.trainingBoost}\n{if trainingOffer
			then `+1 R${trainingOffer.price}`
			else "MAXED"}`
		coinsBuy.Text =
			`COINS x{s.coinBoost}\n{if coinOffer then `+1 R${coinOffer.price}` else "MAXED"}`
		trainingBuy.Interactable = trainingOffer ~= nil
		coinsBuy.Interactable = coinOffer ~= nil
		local requiredLevel = Progression.rebirthLevel(s.rebirths)
		title.Text = `REBIRTH #{s.rebirths + 1}`
		status.Text = `LEVEL {s.level} / {requiredLevel}`
		progress.Size = UDim2.fromScale(math.clamp(s.level / requiredLevel, 0, 1), 1)
		accept.Text = if s.canRebirth then "REBIRTH!" else `NEED LEVEL {requiredLevel}`
		accept.Interactable = s.canRebirth
		offline.Visible = s.offline == true
		-- The "+N" itself floats up from the training object (AbsorbController).
		if previousTrained and s.trainedIS > previousTrained then
			Ui.pop(strength)
		end
		previousTrained = s.trainedIS
	end)
	local toastPanel =
		View.plate(root, "Notification", "Purple", at(0.5, -213, 1, -54), size(426, 42))
	toastPanel.ZIndex = 25
	toastPanel.Visible = false
	local toast = View.label(toastPanel, "Toast", "", size(12, 0), size(402, 37), 23)
	local sequence = 0
	local notify = Net.client("Notify")
	if notify then
		notify.OnClientEvent:Connect(function(message: string)
			sequence += 1
			local version = sequence
			toast.Text = string.upper(message)
			toastPanel.Visible = true
			StudMotion.pop(toastPanel, 0.7)
			task.delay(3, function()
				if sequence == version then
					toastPanel.Visible = false
				end
			end)
		end)
	end
end

return HudController
