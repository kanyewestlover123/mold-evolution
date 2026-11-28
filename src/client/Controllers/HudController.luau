--!strict
-- HudController: IS, coins, XP/level, boosts, VIP badge, notifications and
-- the buttons that open the other screens. Display only.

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

	local isPanel = Ui.panel("ui_is_display", UDim2.new(0.5, -160, 0, 8), UDim2.fromOffset(320, 56))
	-- Coins, boosts and the VIP badge sit top-right: the chat owns the
	-- top-left and the screen buttons the bottom-left, so nothing collides
	-- on short (phone / small window) screens.
	local coinsPanel = Ui.panel("ui_coins", UDim2.new(1, -188, 0, 8), UDim2.fromOffset(180, 40))
	local xpPanel = Ui.panel("ui_xp_level", UDim2.new(0.5, -160, 0, 70), UDim2.fromOffset(320, 30))
	local xpFill = Ui.bar(
		xpPanel,
		"Bar",
		UDim2.fromOffset(4, 14),
		UDim2.new(1, -8, 0, 12),
		Color3.fromRGB(90, 170, 255)
	)
	local boostPanel = Ui.panel("ui_boosts", UDim2.new(1, -188, 0, 54), UDim2.fromOffset(180, 74))
	local vipBadge = Ui.panel("ui_vip_badge", UDim2.new(1, -88, 0, 134), UDim2.fromOffset(80, 28))
	Ui.text(vipBadge, "Value", "VIP", UDim2.fromScale(0, 0.3), UDim2.fromScale(1, 0.7))
	vipBadge.Visible = false

	-- Buttons
	local x = 8
	for _, b in { { "Inventory", "inventory" }, { "Store", "store" } } do
		Ui.button(root, b[1], b[1], UDim2.new(0, x, 1, -52), UDim2.fromOffset(110, 40), function()
			HudController.open(b[2])
		end)
		x += 118
	end
	local rebirthBtn = Ui.button(
		root,
		"RebirthButton",
		"Rebirth!",
		UDim2.new(0, x, 1, -52),
		UDim2.fromOffset(110, 40),
		function()
			Net.send("Rebirth")
		end
	)
	rebirthBtn.Visible = false

	Ui.button(
		boostPanel,
		"BuyTraining",
		"+ Train",
		UDim2.new(0, 4, 1, -24),
		UDim2.new(0.5, -6, 0, 20),
		function()
			Net.send("BuyProduct", "trainingBoost")
		end
	)
	Ui.button(
		boostPanel,
		"BuyCoin",
		"+ Coins",
		UDim2.new(0.5, 2, 1, -24),
		UDim2.new(0.5, -6, 0, 20),
		function()
			Net.send("BuyProduct", "coinBoost")
		end
	)

	ClientState.onChange(function(s)
		Ui.text(
			isPanel,
			"Value",
			`IS {Ui.short(s.infectionStrength)}   (mold x{Ui.short(s.moldMultiplier)})`,
			UDim2.fromScale(0, 0.25),
			UDim2.fromScale(1, 0.45)
		)
		Ui.text(
			isPanel,
			"Detail",
			`Trained {Ui.short(s.trainedIS)} | Spores +{Ui.short(s.sporePower)} | Rebirths {s.rebirths}`,
			UDim2.fromScale(0, 0.7),
			UDim2.fromScale(1, 0.28)
		)
		Ui.text(
			coinsPanel,
			"Value",
			`{Ui.short(s.coins)} coins`,
			UDim2.fromScale(0, 0.3),
			UDim2.fromScale(1, 0.7)
		)
		Ui.text(
			xpPanel,
			"Value",
			`Level {s.level}  ({Ui.short(s.xp)} / {Ui.short(s.xpToMax)} XP)`,
			UDim2.fromScale(0, 0),
			UDim2.new(1, 0, 0, 14)
		)
		xpFill.Size =
			UDim2.fromScale(if s.xpToMax > 0 then math.clamp(s.xp / s.xpToMax, 0, 1) else 0, 1)
		Ui.text(
			boostPanel,
			"Value",
			`Training {s.trainingBoost}x  |  Coins {s.coinBoost}x`,
			UDim2.fromOffset(0, 14),
			UDim2.new(1, 0, 0, 28)
		)
		vipBadge.Visible = s.vip
		rebirthBtn.Visible = s.canRebirth
		if s.offline then
			Ui.text(
				root,
				"OfflineWarning",
				"Studio: data is NOT saved",
				UDim2.new(1, -260, 1, -30),
				UDim2.fromOffset(250, 22)
			)
		end
	end)

	-- Notifications: one line, fades after a few seconds
	local toast =
		Ui.text(root, "Toast", "", UDim2.new(0.5, -250, 0.22, 0), UDim2.fromOffset(500, 30))
	toast.TextStrokeTransparency = 0.2
	local seq = 0
	local notify = Net.client("Notify")
	if notify then
		notify.OnClientEvent:Connect(function(text: string)
			seq += 1
			local mine = seq
			toast.Text = text
			task.delay(3, function()
				if seq == mine then
					toast.Text = ""
				end
			end)
		end)
	end
end

return HudController
