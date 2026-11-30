--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local StoreController = {}
local panel: Frame
local cards: ScrollingFrame
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset

type Product = {
	kind: string,
	title: string,
	description: string,
	tint: Color3,
	price: number,
	unavailable: string?,
}

local function render()
	local state = ClientState.data
	if not state or not panel.Visible then
		return
	end

	local training = Monetization.trainingBoost[state.trainingBoostSteps + 1]
	local coins = Monetization.coinBoost[state.coinBoostSteps + 1]
	local slots = Monetization.slotFill[state.missingSlots]
	local maxBoost = GameConfig.boosts.maxSteps + 1
	local vip = Monetization.vip.coinMultiplier
	local products: { Product } = {
		{
			kind = "vip",
			title = "VIP",
			description = `×{vip} strength, coins and XP\n+{GameConfig.slots.vipBonus} spore slot and the VIP altar`,
			tint = color.yellow,
			price = Monetization.passes.vip.price,
			unavailable = if state.vip then "OWNED" else nil,
		},
		{
			kind = "trainingBoost",
			title = "TRAINING BOOST",
			description = `Now ×{state.trainingBoost} · up to ×{maxBoost}`,
			tint = color.blue,
			price = if training then training.price else 0,
			unavailable = if training then nil else "MAXED",
		},
		{
			kind = "coinBoost",
			title = "COIN BOOST",
			description = `Now ×{state.coinBoost} · up to ×{maxBoost}`,
			tint = color.orange,
			price = if coins then coins.price else 0,
			unavailable = if coins then nil else "MAXED",
		},
		{
			kind = "slotFill",
			title = "FILL SLOTS",
			description = `{state.slots} / {state.slotCap} slots open`,
			tint = color.pink,
			price = if slots then slots.price else 0,
			unavailable = if slots then nil else "ALL SLOTS OPEN",
		},
		{
			kind = "hatch3x",
			title = "3× HATCH",
			description = "Open 3 eggs at once",
			tint = color.green,
			price = Monetization.passes.hatch3x.price,
			unavailable = if state.hatch3x then "OWNED" else nil,
		},
		{
			kind = "autoHatch",
			title = "AUTO HATCH",
			description = "Keep hatching at the egg stand",
			tint = color.blue,
			price = Monetization.passes.autoHatch.price,
			unavailable = if state.autoHatch then "OWNED" else nil,
		},
	}

	Ui.clearList(cards)
	for i, product in products do
		local card = Instance.new("Frame")
		card.Name = product.kind
		card.LayoutOrder = i
		Ui.card(card, product.tint)
		Ui.text(card, "Name", product.title, size(7, 5), at(1, -14, 0, 28), 22).TextColor3 =
			product.tint
		Ui.text(card, "Description", product.description, size(8, 32), at(1, -16, 0, 37), 15)
		local caption = product.unavailable
			or (if product.price > 0 then `R$ {product.price}` else "GET PASS")
		local buy = Ui.button(card, "Buy", caption, at(0, 10, 1, -39), at(1, -20, 0, 30), function()
			Net.send("BuyProduct", product.kind)
		end, if product.unavailable then color.well else color.green)
		buy.Interactable = product.unavailable == nil
		card.Parent = cards
	end
end

function StoreController.start()
	panel = Ui.screen("ui_store", at(0.5, -346, 0.5, -172), size(692, 344))
	panel.Visible = false
	Ui.text(panel, "Title", "STORE", size(22, 12), size(595, 35), 29)
	Ui.button(panel, "Close", "X", size(645, 11), size(35, 40), function()
		panel.Visible = false
	end)
	cards = Ui.list(panel, size(20, 66), at(1, -40, 1, -78))
	local vertical = cards:FindFirstChildOfClass("UIListLayout")
	if vertical then
		vertical:Destroy()
	end
	local grid = Instance.new("UIGridLayout")
	-- Three columns: 3 x 202 + 2 x 12 fits the 640 px inside the list padding.
	grid.CellSize = size(202, 122)
	grid.CellPadding = size(12, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = cards
	HudController.registerScreen("store", function()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end, panel)
	ClientState.onChange(render)
end

return StoreController
