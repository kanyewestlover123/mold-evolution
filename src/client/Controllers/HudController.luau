--!strict
-- HudController: IS, coins, XP/level, boosts, VIP badge, notifications and
-- the buttons that open the other screens. Display only.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)

local HudController = {}

type Screen = { open: () -> (), panel: GuiObject }

local screens: { [string]: Screen } = {}

--- Other controllers register how to open their screen and its panel.
--- Several names may share one panel (inventory and fuse mode).
function HudController.registerScreen(name: string, open: () -> (), panel: GuiObject)
	screens[name] = { open = open, panel = panel }
end

--- Open one screen. Only one screen is open at a time, so every other
--- screen's panel is closed first.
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

function HudController.start()
	local root = Ui.root()
	local color = Ui.colors
	local at, size = UDim2.new, UDim2.fromOffset

	local player = Players.LocalPlayer
	local fighting = false
	local guide = Ui.text(root, "HubGuide", "", at(0.5, -245, 0, 80), size(490, 32), 20)
	local function renderGuide()
		local status = player:GetAttribute("TrainingStatus")
		local rate = player:GetAttribute("TrainingRate")
		guide.Visible = not fighting
		if typeof(rate) == "number" then
			local input = if UserInputService.TouchEnabled then "Tap" else "Click"
			guide.Text = `Training +{Ui.short(rate)}/sec  ·  {input} for a bonus`
			guide.TextColor3 = color.green
		else
			guide.Text = if typeof(status) == "string"
				then status
				else "Train on a pad to the left  ·  Zone 1 straight ahead"
			guide.TextColor3 = if status then color.yellow else color.text
		end
	end
	player:GetAttributeChangedSignal("TrainingRate"):Connect(renderGuide)
	player:GetAttributeChangedSignal("TrainingStatus"):Connect(renderGuide)
	local started = Net.client("FightStart")
	if started then
		started.OnClientEvent:Connect(function()
			fighting = true
			renderGuide()
		end)
	end
	local ended = Net.client("FightEnd")
	if ended then
		ended.OnClientEvent:Connect(function()
			fighting = false
			renderGuide()
		end)
	end
	local function bonus(processed: boolean)
		if not processed and not fighting and player:GetAttribute("TrainingRate") then
			for _, screen in screens do
				if screen.panel.Visible then
					return
				end
			end
			Net.send("TrainingTap")
		end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			bonus(processed)
		end
	end)
	UserInputService.TouchTap:Connect(function(_, processed)
		bonus(processed)
	end)
	renderGuide()

	local xpPanel = Ui.panel("ui_xp_level", at(0.5, -135, 0, 8), size(270, 38))
	local xpFill = Ui.bar(xpPanel, "Bar", size(52, 6), at(1, -60, 0, 24), color.blue)
	local level = Ui.text(xpPanel, "Level", "LV 1", size(3, 0), size(46, 34), 16)
	local xp = Ui.text(xpPanel, "XP", "", size(52, 3), at(1, -60, 0, 28), 15)
	local vip = Ui.panel("ui_vip_badge", at(1, -92, 0, 10), size(76, 36))
	Ui.text(vip, "Value", "VIP", size(0, 0), at(1, 0, 1, -5))
	vip.Visible = false

	local isValue = Ui.text(root, "InfectionStrength", "", at(0, 18, 1, -113), size(150, 38), 34)
	isValue.TextXAlignment = Enum.TextXAlignment.Left
	local mold = Ui.panel("ui_is_display", at(0, 158, 1, -108), size(112, 27))
	local moldValue = Ui.text(mold, "Value", "", size(4, 0), at(1, -8, 1, -4), 15)
	local detail = Ui.text(root, "StrengthDetail", "", at(0, 18, 1, -77), size(250, 20), 14)
	detail.TextXAlignment = Enum.TextXAlignment.Left
	local coins = Ui.text(root, "Coins", "", at(0, 18, 1, -52), size(240, 37), 31)
	coins.TextColor3 = color.yellow
	coins.TextXAlignment = Enum.TextXAlignment.Left
	local gain = Ui.text(root, "StrengthGain", "", at(0.5, -38, 0.54, -10), size(76, 35), 26)
	gain.TextColor3 = color.green

	Ui.button(root, "Store", "STORE", at(0, 16, 0.24, -10), size(82, 62), function()
		HudController.open("store")
	end, color.red)
	Ui.button(root, "Inventory", "SPORES", at(0, 16, 0.24, 64), size(82, 62), function()
		HudController.open("inventory")
	end, color.yellow)
	local rebirth = Ui.button(
		root,
		"RebirthButton",
		"REBIRTH",
		at(1, -104, 0.24, -10),
		size(88, 62),
		function()
			HudController.open("rebirth")
		end,
		color.blue
	)
	local ready = Ui.panel("ui_disinfected", at(1, -21, 0, -8), size(24, 24), rebirth)
	Ui.text(ready, "Alert", "!", size(0, 0), at(1, 0, 1, -3))
	ready.Visible = false

	local trainingBuy = Ui.button(
		root,
		"BuyTraining",
		"",
		at(1, -126, 1, -105),
		size(108, 38),
		function()
			Net.send("BuyProduct", "trainingBoost")
		end,
		color.blue
	)
	local coinsBuy = Ui.button(root, "BuyCoin", "", at(1, -126, 1, -57), size(108, 38), function()
		Net.send("BuyProduct", "coinBoost")
	end, color.yellow)

	local confirm = Ui.screen("ui_rebirth", at(0.5, -230, 0.5, -124), size(460, 248))
	confirm.Visible = false
	Ui.text(confirm, "Title", "REBIRTH", size(20, 13), size(380, 34), 28)
	local progress = Ui.bar(confirm, "Progress", size(30, 71), size(400, 29), color.green)
	local status = Ui.text(confirm, "Status", "", size(30, 68), size(400, 32), 20)
	Ui.text(
		confirm,
		"Benefit",
		"Gain +2% infection strength per rebirth.",
		size(20, 110),
		size(420, 25),
		20
	)
	Ui.text(
		confirm,
		"Reset",
		"Level and training reset. Keep coins, molds, spores and zones.",
		size(20, 141),
		size(420, 28),
		17
	)
	local accept = Ui.button(
		confirm,
		"Confirm",
		"REBIRTH",
		size(101, 184),
		size(258, 46),
		function()
			local state = ClientState.data
			if state and state.canRebirth then
				Net.send("Rebirth")
				confirm.Visible = false
			end
		end,
		color.blue
	)
	Ui.button(confirm, "Close", "X", size(413, 11), size(35, 40), function()
		confirm.Visible = false
	end)
	HudController.registerScreen("rebirth", function()
		confirm.Visible = true
		Ui.pop(confirm)
	end, confirm)

	local offline = Ui.text(
		root,
		"OfflineWarning",
		"Studio data is not saved",
		at(1, -187, 1, -18),
		size(176, 16),
		12
	)
	offline.Visible = false
	local previousTrained: number? = nil
	local gainVersion = 0
	ClientState.onChange(function(s)
		level.Text = `LV {s.level}`
		xp.Text = `{Ui.short(s.xp)} / {Ui.short(s.xpToMax)} XP`
		xpFill.Size =
			UDim2.fromScale(if s.xpToMax > 0 then math.clamp(s.xp / s.xpToMax, 0, 1) else 0, 1)
		isValue.Text = `{Ui.short(s.infectionStrength)} IS`
		moldValue.Text = `MOLD x{Ui.short(s.moldMultiplier)}`
		detail.Text = `Trained {Ui.short(s.trainedIS)}  ·  Spores +{Ui.short(s.sporePower)}`
		coins.Text = `{Ui.short(s.coins)} COINS`
		vip.Visible = s.vip
		ready.Visible = s.canRebirth
		trainingBuy.Text = `x{s.trainingBoost} TRAIN +`
		coinsBuy.Text = `x{s.coinBoost} COINS +`
		status.Text = `LEVEL {s.level} / 100     ·     {if s.canRebirth
			then "READY!"
			else `{s.rebirths} REBIRTHS`}`
		progress.Size = UDim2.fromScale(math.clamp(s.level / 100, 0, 1), 1)
		accept.Text = if s.canRebirth then "REBIRTH" else "REQUIRES LEVEL 100"
		accept.Interactable = s.canRebirth
		offline.Visible = s.offline == true

		local trained = s.trainedIS
		if previousTrained and trained > previousTrained then
			gainVersion += 1
			local version = gainVersion
			gain.Text = `+{Ui.short(trained - previousTrained)}`
			task.delay(0.55, function()
				if version == gainVersion then
					gain.Text = ""
				end
			end)
		end
		previousTrained = trained
	end)

	local toast = Ui.text(root, "Toast", "", at(0.5, -250, 0, 51), size(500, 30))
	toast.ZIndex = 25
	local sequence = 0
	local notify = Net.client("Notify")
	if notify then
		notify.OnClientEvent:Connect(function(message: string)
			sequence += 1
			local version = sequence
			toast.Text = message
			task.delay(3, function()
				if sequence == version then
					toast.Text = ""
				end
			end)
		end)
	end
end

return HudController
