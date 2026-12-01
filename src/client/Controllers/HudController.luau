--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Progression = require(Shared.Core.Progression)
local Monetization = require(Shared.Config.Monetization)
local Ui = require(script.Parent.Parent.Ui)
local View = require(script.Parent.Parent.HudView)
local ClientState = require(script.Parent.Parent.ClientState)

local HudController = {}
local screens: { [string]: { open: () -> (), panel: GuiObject } } = {}
local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

function HudController.registerScreen(name: string, open: () -> (), panel: GuiObject)
	screens[name] = { open = open, panel = panel }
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

local function rebirthScreen(): (TextLabel, Frame, TextLabel, TextButton)
	local panel = Ui.screen("ui_rebirth", at(0.5, -310, 0.5, -162), size(620, 324))
	local title = Ui.heading(panel, "REBIRTH", function()
		panel.Visible = false
	end)
	Ui.text(panel, "Benefit", "+2% TRAINING MULTIPLIER", size(301, 9), size(255, 34), 18).TextColor3 =
		color.yellow
	local progress = Ui.bar(panel, "Progress", size(22, 74), size(576, 34), color.green)
	local status = Ui.text(panel, "Status", "", size(22, 74), size(576, 31), 18)
	local function summary(name: string, text: string, x: number, tint: Color3)
		local well = Ui.layer(panel, name, size(x, 126), size(280, 104))
		well.BackgroundTransparency = 0
		Ui.block(well, color.well, false)
		local chip = Ui.layer(well, "Chip", size(12, 10), size(90, 28))
		chip.BackgroundTransparency = 0
		Ui.block(chip, tint, true, 8)
		Ui.text(chip, "Title", name, size(2, 0), size(86, 23), 15)
		local body = Ui.text(well, "Details", text, size(14, 43), size(252, 46), 18, true)
		body.TextXAlignment = Enum.TextXAlignment.Left
	end
	summary("RESETS", "Strength\nLevel and XP", 22, color.red)
	summary("KEEPS", "Coins, molds, spores\nZone progress and rebirths", 318, color.green)
	local accept = Ui.button(panel, "Confirm", "REBIRTH!", size(162, 248), size(296, 56), function()
		local state = ClientState.data
		if state and state.canRebirth then
			Net.send("Rebirth")
			panel.Visible = false
		end
	end, color.green, 27)
	HudController.registerScreen("rebirth", function()
		panel.Visible = true
		Ui.pop(panel)
	end, panel)
	return title, progress, status, accept
end

local function trainingGuide(root: Frame, player: Player)
	-- No standing text in the middle of the screen. The line only appears while
	-- the player stands on a pad they cannot use yet ("Requires 2 rebirths").
	local panel = View.panel(root, "HubGuide", at(0.5, -168, 0, 10), size(336, 36))
	local guide = View.label(panel, "Direction", "", size(10, 0), size(316, 36), 16, color.yellow)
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
	local right = Enum.TextXAlignment.Right
	local stats = View.panel(root, "Stats", size(12, 10), size(224, 106))
	Ui.icon(stats, "infection", "✦", size(8, 14), size(40, 40), color.green, 30)
	View.label(
		stats,
		"StrengthLabel",
		"STRENGTH",
		size(48, 9),
		size(164, 15),
		12,
		color.muted,
		left
	)
	local strength = View.label(
		stats,
		"InfectionStrength",
		"—",
		size(48, 25),
		size(162, 26),
		25,
		color.green,
		left
	)
	local detail =
		View.label(stats, "StrengthDetail", "", size(13, 52), size(198, 17), 13, color.muted, left)
	local rule = Ui.layer(stats, "Divider", size(12, 74), size(200, 1))
	rule.BackgroundColor3 = color.muted
	rule.BackgroundTransparency = 0.75
	Ui.icon(stats, "coin", "●", size(10, 77), size(25, 24), color.yellow, 20)
	View.label(stats, "CoinsLabel", "COINS", size(40, 79), size(59, 20), 12, color.muted, left)
	local coins =
		View.label(stats, "Coins", "—", size(97, 77), size(113, 23), 20, color.yellow, right)

	-- Small, under the boosts on the left: the middle of the screen stays clear.
	local xpPanel = View.panel(root, "ui_xp_level", size(12, 176), size(224, 42))
	local level =
		View.label(xpPanel, "Level", "Level —", size(10, 4), size(96, 19), 15, nil, left)
	local xp = View.label(xpPanel, "XP", "", size(104, 5), size(110, 17), 12, color.muted, right)
	local xpFill = View.bar(xpPanel, "Bar", size(10, 28), size(204, 6), color.blue)
	local vip = View.label(xpPanel, "VIP", "VIP", size(86, 5), size(30, 17), 11, color.yellow)
	vip.Visible = false

	local dock = Ui.layer(root, "Actions", at(1, -12, 0, 12), size(76, 286))
	dock.AnchorPoint = Vector2.new(1, 0)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 7)
	layout.Parent = dock
	local function action(name: string, tint: Color3, screen: string, order: number)
		local button = Ui.button(dock, name, name, UDim2.new(), size(76, 65), function()
			HudController.open(screen)
		end, tint, 15, false)
		button.LayoutOrder = order
		local caption = button:FindFirstChild("Caption")
		if caption and caption:IsA("TextLabel") then
			caption.Position = size(2, 43)
			caption.Size = size(72, 17)
		end
		Ui.icon(button, string.lower(name), "", size(16, 0), size(44, 44))
		return button
	end
	action("Store", Color3.fromHex("F5AA56"), "store", 1)
	action("Spores", Color3.fromHex("70C355"), "inventory", 2)
	local rebirth = action("Rebirth", Color3.fromHex("52AFEC"), "rebirth", 3)
	local teleport = action("Teleport", Color3.fromHex("C98BFF"), "teleport", 4)
	local ready = Ui.layer(rebirth, "ReadyBadge", size(56, -3), size(22, 22))
	ready.BackgroundTransparency = 0
	Ui.block(ready, color.red, false, 11)
	Ui.text(ready, "Ready", "!", UDim2.new(), size(22, 20), 14)
	ready.Visible = false

	local boosts = Ui.layer(root, "Boosts", size(12, 124), size(224, 46))
	local function boost(kind: string, name: string, x: number, tint: Color3)
		local button, label = View.button(boosts, kind, name, size(x, 0), size(109, 44), function()
			Net.send("BuyProduct", kind)
		end, tint)
		Ui.icon(button, kind, "", size(3, 7), size(29, 29), tint)
		label.Position = size(35, 1)
		label.Size = size(70, 41)
		label.TextXAlignment = left
		button.Interactable = false
		return button
	end
	local trainingBuy = boost("trainingBoost", "Training", 0, color.blue)
	local coinsBuy = boost("coinBoost", "Coins", 115, color.yellow)
	local function updateActions()
		local inZone = player:GetAttribute("ActiveZone") ~= nil
		boosts.Visible = not inZone
		-- In a run the zone/enemies box (FightController) takes the boosts' slot
		-- and is taller, so the level panel moves down under it.
		xpPanel.Position = if inZone then size(12, 200) else size(12, 176)
		teleport.Visible = not inZone and screens.teleport ~= nil
	end
	player:GetAttributeChangedSignal("ActiveZone"):Connect(updateActions)
	updateActions()
	task.defer(updateActions)
	local title, progress, status, accept = rebirthScreen()
	local offline = Ui.text(
		root,
		"OfflineWarning",
		"Studio data is not saved",
		at(1, -186, 1, -13),
		size(176, 12),
		11
	)
	offline.Visible = false
	local previousTrained: number?
	local gainBillboard: BillboardGui?
	local function gain(amount: number)
		local character = player.Character
		local part = character and character:FindFirstChild("HumanoidRootPart")
		if not (part and part:IsA("BasePart")) then
			return
		end
		if not gainBillboard or gainBillboard.Parent ~= part then
			local board = Instance.new("BillboardGui")
			board.Name = "TrainingGain"
			board.Size = size(132, 84)
			board.AlwaysOnTop = true
			board.Parent = part
			gainBillboard = board
		end
		local mold = character and character:FindFirstChild("MoldBody")
		local height = 3.2
		if mold and mold:IsA("Model") then
			local bounds, extent = mold:GetBoundingBox()
			height = math.max(height, bounds.Y + extent.Y / 2 - part.Position.Y + 1.1)
		end
		gainBillboard.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
		local label =
			Ui.text(gainBillboard, "Gain", `+{Ui.short(amount)}`, size(0, 40), size(132, 35), 29)
		label.Name = "FloatingGain"
		label.TextColor3 = color.green
		-- One pop a second: rise, hold, then fade before the next one lands.
		TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quart), {
			Position = size(0, 0),
		}):Play()
		local fade =
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55)
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		local outline = label:FindFirstChildOfClass("UIStroke")
		if outline then
			TweenService:Create(outline, fade, { Transparency = 1 }):Play()
		end
		task.delay(0.9, function()
			label:Destroy()
		end)
		Ui.pop(strength)
	end
	ClientState.onChange(function(s)
		level.Text = `Level {s.level}`
		xp.Text = `{Ui.short(s.xp)} / {Ui.short(s.xpToMax)} XP`
		xpFill.Size =
			UDim2.fromScale(if s.xpToMax > 0 then math.clamp(s.xp / s.xpToMax, 0, 1) else 0, 1)
		strength.Text = Ui.short(s.infectionStrength)
		detail.Text = `Training multiplier ×{Ui.short(s.trainingMultiplier)}`
		coins.Text = Ui.short(s.coins)
		vip.Visible = s.vip
		if s.canRebirth and not ready.Visible then
			Ui.pop(ready)
		end
		ready.Visible = s.canRebirth
		local trainingOffer = Monetization.trainingBoost[s.trainingBoostSteps + 1]
		local coinOffer = Monetization.coinBoost[s.coinBoostSteps + 1]
		trainingBuy.Text = `Training ×{s.trainingBoost}\n{if trainingOffer
			then `+1× · R$ {trainingOffer.price}`
			else "MAXED"}`
		coinsBuy.Text =
			`Coins ×{s.coinBoost}\n{if coinOffer then `+1× · R$ {coinOffer.price}` else "MAXED"}`
		trainingBuy.Interactable = trainingOffer ~= nil
		coinsBuy.Interactable = coinOffer ~= nil
		local requiredLevel = Progression.rebirthLevel(s.rebirths)
		title.Text = `REBIRTH #{s.rebirths + 1}`
		status.Text =
			`LEVEL {s.level} / {requiredLevel}{if s.canRebirth then "  ·  READY!" else ""}`
		progress.Size = UDim2.fromScale(math.clamp(s.level / requiredLevel, 0, 1), 1)
		accept.Text = if s.canRebirth then "REBIRTH!" else `REQUIRES LEVEL {requiredLevel}`
		accept.Interactable = s.canRebirth
		offline.Visible = s.offline == true
		-- Bonus clicks only bump the counter; the "+N" pop comes once a second
		-- from the server (TrainingGain below).
		if previousTrained and s.trainedIS > previousTrained then
			Ui.pop(strength)
		end
		previousTrained = s.trainedIS
	end)
	task.spawn(function()
		local remote = Net.client("TrainingGain")
		if remote then
			remote.OnClientEvent:Connect(function(amount: unknown)
				if typeof(amount) == "number" and amount > 0 then
					gain(amount)
				end
			end)
		end
	end)
	local toastPanel = View.panel(root, "Notification", at(0.5, -213, 1, -94), size(426, 38))
	toastPanel.ZIndex = 25
	toastPanel.Visible = false
	local toast = View.label(toastPanel, "Toast", "", size(12, 0), size(402, 38), 17)
	local sequence = 0
	local notify = Net.client("Notify")
	if notify then
		notify.OnClientEvent:Connect(function(message: string)
			sequence += 1
			local version = sequence
			toast.Text = message
			toastPanel.Visible = true
			task.delay(3, function()
				if sequence == version then
					toastPanel.Visible = false
				end
			end)
		end)
	end
end

return HudController
