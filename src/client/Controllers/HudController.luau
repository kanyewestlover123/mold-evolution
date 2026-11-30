--!strict
-- HudController: strength, coins, XP/level, boosts, VIP badge, notifications and
-- the buttons that open the other screens. Display only.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Progression = require(Shared.Core.Progression)
local Strength = require(Shared.Core.Strength)

local Ui = require(script.Parent.Parent.Ui)
local Theme = require(script.Parent.Parent.Theme)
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
	-- Set once the player has trained (this session or ever, from the saved
	-- data), so the first-steps hint goes away for good.
	local hasTrained = false

	-- Menu tiles: a 2 x 2 block, like the reference's left-side buttons.
	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.BackgroundTransparency = 1
	menu.Parent = root
	local storeTile = Ui.tile(menu, "Store", "STORE", "🛒", color.red, function()
		HudController.open("store")
	end)
	local sporesTile = Ui.tile(menu, "Inventory", "SPORES", "🍄", color.yellow, function()
		HudController.open("inventory")
	end)
	local rebirthTile = Ui.tile(menu, "RebirthButton", "REBIRTH", "🔄", color.blue, function()
		HudController.open("rebirth")
	end)
	local teleportTile = Ui.tile(menu, "TeleportButton", "TELEPORT", "🌀", color.pink, function()
		HudController.open("teleport")
	end)
	local tiles = { storeTile, sporesTile, rebirthTile, teleportTile }
	local ready = Ui.badge(rebirthTile)
	ready.Visible = false

	local guide = Ui.text(root, "HubGuide", "", at(0.5, -245, 0, 92), size(490, 28), 19)
	local function renderGuide()
		local status = player:GetAttribute("TrainingStatus")
		local rate = player:GetAttribute("TrainingRate")
		if typeof(rate) == "number" then
			hasTrained = true
			local input = if UserInputService.TouchEnabled then "Tap" else "Click"
			guide.Text = `Training: +{Ui.short(rate)} strength/sec  ·  {input} for a bonus`
			guide.TextColor3 = color.green
			guide.Visible = not fighting
		elseif typeof(status) == "string" then
			guide.Text = status
			guide.TextColor3 = color.yellow
			guide.Visible = not fighting
		else
			guide.Text = "Train on a pad to the left  ·  Zone 1 straight ahead"
			guide.TextColor3 = color.text
			guide.Visible = not fighting and not hasTrained
		end
	end
	player:GetAttributeChangedSignal("TrainingRate"):Connect(renderGuide)
	player:GetAttributeChangedSignal("TrainingStatus"):Connect(renderGuide)
	local started = Net.client("FightStart")
	if started then
		started.OnClientEvent:Connect(function()
			fighting = true
			renderGuide()
			teleportTile.Visible = false
		end)
	end
	local ended = Net.client("FightEnd")
	if ended then
		ended.OnClientEvent:Connect(function()
			fighting = false
			renderGuide()
			teleportTile.Visible = true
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

	-- Level bar bottom-centre (like the reference): clear of the chat window
	-- (top-left on PC), the thumbstick and the jump button.
	local xpPanel = Ui.panel("ui_xp_level", at(0.5, -135, 1, -50), size(270, 38))
	local xpFill = Ui.bar(xpPanel, "Bar", size(78, 6), at(1, -86, 0, 24), color.blue)
	local level = Ui.text(xpPanel, "Level", "Level 1", size(4, 0), size(70, 34), 16)
	local xp = Ui.text(xpPanel, "XP", "", size(78, 3), at(1, -86, 0, 28), 15)
	local vip = Ui.panel("ui_vip_badge", at(1, -92, 0, 10), size(76, 36))
	Ui.text(vip, "Value", "VIP", size(0, 0), at(1, 0, 1, -5))
	vip.Visible = false

	-- Stats: strength and coins as the two big numbers, each with its details in
	-- small text right under it. Bottom-left on PC; on phones it moves to the
	-- top-left so the thumbstick (bottom-left) never covers it.
	local stats = Instance.new("Frame")
	stats.Name = "Stats"
	stats.BackgroundTransparency = 1
	stats.Size = size(262, 118)
	stats.Parent = root
	local function statLine(name: string, y: number, height: number, textSize: number): TextLabel
		local label = Ui.text(stats, name, "", size(0, y), size(262, height), textSize)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.RichText = true
		return label
	end
	local isValue = statLine("InfectionStrength", 0, 40, 36)
	local isDetail = statLine("StrengthDetail", 40, 18, 14)
	isDetail.TextColor3 = color.muted
	local coins = statLine("Coins", 64, 36, 32)
	coins.TextColor3 = color.yellow
	local coinDetail = statLine("CoinDetail", 100, 18, 14)
	coinDetail.TextColor3 = color.muted

	-- Boost offers, like the reference's promo buttons: the next step's
	-- multiplier in big text and its Robux price on a green tag.
	local boosts = Instance.new("Frame")
	boosts.Name = "Boosts"
	boosts.BackgroundTransparency = 1
	boosts.Parent = root
	type Promo = { button: TextButton, headline: TextLabel, price: TextLabel, tag: Frame }
	local function promo(name: string, icon: string, tint: Color3, kind: string): Promo
		local button = Ui.button(boosts, name, "", at(), size(158, 58), function()
			Net.send("BuyProduct", kind)
		end, tint)
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Icon"
		glyph.BackgroundTransparency = 1
		glyph.Position = size(6, 7)
		glyph.Size = size(38, 38)
		glyph.Font = Enum.Font.FredokaOne
		glyph.TextScaled = true
		glyph.Text = icon
		glyph.Parent = button
		local headline = Ui.text(button, "Headline", "", size(46, 4), at(1, -52, 0, 26), 21)
		headline.TextXAlignment = Enum.TextXAlignment.Left
		local tag = Instance.new("Frame")
		tag.Name = "PriceTag"
		tag.Position = size(48, 31)
		tag.Size = at(1, -56, 0, 20)
		tag.BackgroundColor3 = color.green
		tag.BorderSizePixel = 0
		Theme.corner(tag, 6)
		Theme.stroke(tag, color.ink, 2)
		local price = Ui.text(tag, "Price", "", size(2, 0), at(1, -4, 1, 0), 16)
		tag.Parent = button
		return { button = button, headline = headline, price = price, tag = tag }
	end
	local trainingBuy = promo("BuyTraining", "⚡", color.blue, "trainingBoost")
	local coinsBuy = promo("BuyCoin", "💰", color.orange, "coinBoost")

	-- Phone = touch with no keyboard. A "HudLayout" attribute on the local
	-- player ("phone" / "pc") overrides it, for checking both in Studio.
	local function placeTiles(tile: number)
		local gap = 8
		menu.Size = size(tile * 2 + gap, tile * 2 + gap)
		for i, t in tiles do
			local col, row = (i - 1) % 2, (i - 1) // 2
			t.Position = size(col * (tile + gap), row * (tile + gap))
			t.Size = size(tile, tile)
		end
	end
	local function layout()
		local forced = player:GetAttribute("HudLayout")
		local phone = if forced == "phone"
			then true
			elseif forced == "pc" then false
			else UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		if phone then
			stats.AnchorPoint = Vector2.new(0, 0)
			stats.Position = at(0, 16, 0, 6)
			-- Top-right under the VIP badge: the thumbstick owns the lower left
			-- and the jump button the lower right.
			placeTiles(64)
			menu.AnchorPoint = Vector2.new(1, 0)
			menu.Position = at(1, -12, 0, 62)
			-- One row under the stats, above the thumbstick.
			boosts.AnchorPoint = Vector2.new(0, 0)
			boosts.Position = at(0, 14, 0, 128)
			boosts.Size = size(276, 54)
			trainingBuy.button.Position, trainingBuy.button.Size = size(0, 0), size(134, 54)
			coinsBuy.button.Position, coinsBuy.button.Size = size(142, 0), size(134, 54)
		else
			stats.AnchorPoint = Vector2.new(0, 1)
			stats.Position = at(0, 18, 1, -12)
			-- Left side, mid-height: under the PC chat window, above the stats.
			placeTiles(72)
			menu.AnchorPoint = Vector2.new(0, 0.5)
			menu.Position = at(0, 14, 0.5, -16)
			-- Right side, mid-height.
			boosts.AnchorPoint = Vector2.new(1, 0.5)
			boosts.Position = at(1, -14, 0.5, 0)
			boosts.Size = size(158, 126)
			trainingBuy.button.Position, trainingBuy.button.Size = size(0, 0), size(158, 58)
			coinsBuy.button.Position, coinsBuy.button.Size = size(0, 68), size(158, 58)
		end
	end
	player:GetAttributeChangedSignal("HudLayout"):Connect(layout)
	layout()

	-- Rebirth: what you have now and after, like the reference's rebirth card.
	local confirm = Ui.screen("ui_rebirth", at(0.5, -230, 0.5, -132), size(460, 264))
	confirm.Visible = false
	Ui.text(confirm, "Title", "REBIRTH", size(20, 13), size(380, 34), 30)
	local function bonusCard(name: string, x: number, heading: string): TextLabel
		local card = Instance.new("Frame")
		card.Name = name
		card.Position = size(x, 68)
		card.Size = size(176, 62)
		Theme.block(card, color.green, 12)
		Ui.text(card, "Heading", heading, size(6, 4), at(1, -12, 0, 18), 15).TextColor3 =
			Color3.fromHex("EFFFE0")
		local value = Ui.text(card, "Value", "", size(6, 20), at(1, -12, 0, 34), 26)
		card.Parent = confirm
		return value
	end
	local nowBonus = bonusCard("Now", 24, "NOW")
	Ui.text(confirm, "Arrow", "▶", size(204, 76), size(52, 46), 40)
	local nextBonus = bonusCard("After", 260, "AFTER REBIRTH")
	local progress = Ui.bar(confirm, "Progress", size(24, 142), size(412, 30), color.blue)
	Theme.stroke(progress.Parent :: Frame, color.ink, 2.5)
	local status = Ui.text(confirm, "Status", "", size(24, 141), size(412, 32), 21)
	local reset = Ui.text(
		confirm,
		"Reset",
		"Resets your level and trained strength. Keeps coins, molds, spores and zones.",
		size(20, 178),
		size(420, 20),
		15
	)
	reset.TextColor3 = color.muted
	local accept = Ui.button(
		confirm,
		"Confirm",
		"REBIRTH",
		size(105, 206),
		size(250, 48),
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
	local MAX_LEVEL = Progression.MAX_LEVEL
	local function showOffer(offer: Promo, what: string, now: number, step: { price: number }?)
		if step then
			offer.headline.Text = `×{now + 1} {what}`
			offer.price.Text = `R$ {step.price}`
			offer.tag.BackgroundColor3 = color.green
		else
			offer.headline.Text = `×{now} {what}`
			offer.price.Text = "MAXED"
			offer.tag.BackgroundColor3 = color.well
		end
		offer.button.Interactable = step ~= nil
	end
	local vipCoins = `  ·  VIP ×{Monetization.vip.coinMultiplier}`
	ClientState.onChange(function(s)
		level.Text = `Level {s.level}`
		xp.Text = `{Ui.short(s.xp)} / {Ui.short(s.xpToMax)} XP`
		xpFill.Size =
			UDim2.fromScale(if s.xpToMax > 0 then math.clamp(s.xp / s.xpToMax, 0, 1) else 0, 1)
		local green = color.green:ToHex()
		isValue.Text = `{Ui.short(s.infectionStrength)} <font color="#{green}">STRENGTH</font>`
		isDetail.Text =
			`Trained {Ui.short(s.trainedIS)}  ·  Mold ×{Ui.short(s.moldMultiplier)}  ·  Spores +{Ui.short(
				s.sporePower
			)}`
		coins.Text = `{Ui.short(s.coins)} COINS`
		coinDetail.Text = if s.coinBoost > 1 or s.vip
			then `Coin boost ×{s.coinBoost}{if s.vip then vipCoins else ""}`
			else "Cash out on the gold pad after clearing a zone"
		vip.Visible = s.vip
		ready.Visible = s.canRebirth
		hasTrained = hasTrained or s.trainedIS > GameConfig.player.startingTrained or s.rebirths > 0
		renderGuide()
		showOffer(
			trainingBuy,
			"TRAINING",
			s.trainingBoost,
			Monetization.trainingBoost[s.trainingBoostSteps + 1]
		)
		showOffer(coinsBuy, "COINS", s.coinBoost, Monetization.coinBoost[s.coinBoostSteps + 1])
		local percent = math.round(Strength.REBIRTH_BONUS * 100)
		nowBonus.Text = `+{s.rebirths * percent}% STRENGTH`
		nextBonus.Text = `+{(s.rebirths + 1) * percent}% STRENGTH`
		status.Text = if s.canRebirth then "READY!" else `Level {s.level} / {MAX_LEVEL}`
		progress.Size = UDim2.fromScale(math.clamp(s.level / MAX_LEVEL, 0, 1), 1)
		progress.BackgroundColor3 = if s.canRebirth then color.green else color.blue
		accept.Text = if s.canRebirth then "REBIRTH!" else `REACH LEVEL {MAX_LEVEL}`
		accept.BackgroundColor3 = if s.canRebirth then color.blue else color.well
		accept.Interactable = s.canRebirth
		offline.Visible = s.offline == true
	end)

	-- Server messages: a short line under the XP bar, no box.
	local notify = Net.client("Notify")
	if notify then
		notify.OnClientEvent:Connect(function(message: string)
			Ui.notice(message)
		end)
	end
	-- Sounds the server wants only this player to hear.
	local sfx = Net.client("Sfx")
	if sfx then
		sfx.OnClientEvent:Connect(function(soundId: unknown)
			if typeof(soundId) == "string" and Assets.exists(soundId) then
				Assets.playSound(soundId)
			end
		end)
	end
end

return HudController
