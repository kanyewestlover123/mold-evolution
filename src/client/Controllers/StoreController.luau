--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local StudStyle = require(Shared.StudStyle)
local Ui = require(script.Parent.Parent.Ui)
local View = require(script.Parent.Parent.HudView)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local StoreController = {}
local panel: Frame
local products: Frame
local loading: TextLabel
local rendered: string?
local color = Ui.colors
local size = UDim2.fromOffset
local left = Enum.TextXAlignment.Left
-- Stud kit colours (UI remake 2026-12-02, FigCraft "10 Store").
local cream = color.text
local detail = Color3.fromHex("D0D0D0")

type Product = {
	kind: string,
	title: string,
	description: string,
	variant: string,
	price: number,
	unavailable: string?,
}

-- Layout follows the FigCraft frame "Robux store (remake)": a Sunset VIP card on the left and
-- five coloured product rows on the right. Positions are panel pixels. Cards sit GAP apart so
-- the grey panel shows between their black outlines (4 px each, drawn outside the card).
-- GAP 12 keeps the panel inside a landscape phone's 390-pixel design height with room to spare.
local TOP, ROW, GAP = 78, 40, 12
local function slab(
	parent: Instance,
	name: string,
	position: UDim2,
	dimensions: UDim2,
	variant: string,
	radius: number
): Frame
	local frame = Ui.layer(parent, name, position, dimensions)
	StudStyle.plate(
		frame,
		variant,
		{ radius = radius, studs = variant ~= "Dark", shine = variant ~= "Dark" }
	)
	return frame
end

local function purchase(
	parent: Frame,
	product: Product,
	position: UDim2,
	dimensions: UDim2,
	textSize: number
)
	if product.unavailable then
		local status = slab(parent, "Status", position, dimensions, "Disabled", 10)
		View.label(
			status,
			"Label",
			string.upper(product.unavailable),
			size(4, 0),
			UDim2.new(1, -8, 1, -5),
			textSize,
			detail
		)
		return
	end
	local caption = if product.price > 0 then `R$ {product.price}` else "GET PASS"
	Ui.button(parent, "Buy", caption, position, dimensions, function()
		Net.send("BuyProduct", product.kind)
	end, color.green, textSize, true)
end

local function featured(vip: Product)
	local card = slab(products, "VIP", size(12, TOP), size(228, 5 * ROW + 4 * GAP), "Sunset", 12)
	for i, spot in { { 14, 10, 26 }, { 190, 60, 24 }, { 30, 120, 22 } } do
		local coin = Ui.icon(card, "coin", "", size(spot[1], spot[2]), size(spot[3], spot[3]))
		coin.Name = "MiniCoin" .. i
		if coin:IsA("ImageLabel") then
			coin.ImageTransparency = 0.55
		end
	end
	local crown = Ui.icon(card, "vip", "", size(70, 4), size(88, 88))
	crown.ZIndex = 3
	Ui.motion.spring(crown)
	local name = View.label(card, "Name", vip.title, size(0, 92), size(228, 30), 53, cream)
	name.ZIndex = 4
	Ui.motion.gleam(name, 2.4)
	local benefits = View.label(
		card,
		"Benefits",
		string.upper(table.concat({
			vip.description,
			`+{GameConfig.slots.vipBonus} spore slot`,
			`{math.round(Balance.params.vipMoldDiscount * 100)}% off molds`,
			"VIP spore altar",
		}, "\n")),
		size(14, 134),
		size(200, 62),
		13,
		cream,
		left
	)
	benefits.LineHeight = 0.95
	benefits.ZIndex = 4
	purchase(card, vip, size(12, 206), size(204, 40), 28)
end

local function productRow(product: Product, index: number)
	local y = TOP + (index - 1) * (ROW + GAP)
	local row = slab(products, product.kind, size(254, y), size(414, ROW), product.variant, 10)
	Ui.icon(row, product.kind, "", size(6, 2), size(34, 34)).ZIndex = 3
	View.label(
		row,
		"Name",
		string.upper(product.title),
		size(44, 3),
		size(256, 17),
		18,
		cream,
		left
	).ZIndex =
		3
	View.label(
		row,
		"Description",
		string.upper(product.description),
		size(44, 22),
		size(256, 11),
		11,
		cream,
		left
	).ZIndex =
		3
	purchase(row, product, size(308, 3), size(98, 30), 18)
end

local function render()
	local state = ClientState.data
	if not state or not panel.Visible then
		return
	end
	local signature =
		`{state.trainingBoostSteps}:{state.coinBoostSteps}:{state.slots}:{state.missingSlots}:{state.vip}:{state.hatch3x}:{state.autoHatch}`
	if rendered == signature then
		return
	end
	rendered = signature
	loading.Visible = false
	products:ClearAllChildren()

	local training = Monetization.trainingBoost[state.trainingBoostSteps + 1]
	local coins = Monetization.coinBoost[state.coinBoostSteps + 1]
	local slots = Monetization.slotFill[state.missingSlots]
	local vipMultiplier = Balance.params.vipMultiplier
	local vipPerks = Monetization.vip
	local vipPower = if vipMultiplier == vipPerks.coinMultiplier
			and vipMultiplier == vipPerks.xpMultiplier
		then `x{vipMultiplier} strength,\ncoins and XP`
		else `x{vipMultiplier} strength\nx{vipPerks.coinMultiplier} coins, x{vipPerks.xpMultiplier} XP`
	featured({
		kind = "vip",
		title = "VIP",
		description = vipPower,
		variant = "Sunset",
		price = Monetization.passes.vip.price,
		unavailable = if state.vip then "Owned" else nil,
	})
	productRow({
		kind = "trainingBoost",
		title = "Training boost",
		description = if training
			then `x{state.trainingBoost} now  +1x per buy`
			else `x{state.trainingBoost} now  maxed`,
		variant = "Blue",
		price = if training then training.price else 0,
		unavailable = if training then nil else "Maxed",
	}, 1)
	productRow({
		kind = "coinBoost",
		title = "Coin boost",
		description = if coins
			then `x{state.coinBoost} now  +1x per buy`
			else `x{state.coinBoost} now  maxed`,
		variant = "Gold",
		price = if coins then coins.price else 0,
		unavailable = if coins then nil else "Maxed",
	}, 2)
	productRow({
		kind = "slotFill",
		title = "Fill spore slots",
		description = if slots
			then `{state.missingSlots} missing  up to {state.slotCap}`
			else `all {state.slotCap} slots open`,
		variant = "Lime",
		price = if slots then slots.price else 0,
		unavailable = if slots then nil else "Full",
	}, 3)
	productRow({
		kind = "hatch3x",
		title = "3x hatch",
		description = "Game pass  hatch 3 at once",
		variant = "Magenta",
		price = Monetization.passes.hatch3x.price,
		unavailable = if state.hatch3x then "Owned" else nil,
	}, 4)
	productRow({
		kind = "autoHatch",
		title = "Auto hatch",
		description = "Game pass  hatch on repeat",
		variant = "Purple",
		price = Monetization.passes.autoHatch.price,
		unavailable = if state.autoHatch then "Owned" else nil,
	}, 5)
end

function StoreController.start()
	panel = Ui.screen(
		"ui_store",
		UDim2.new(0.5, -340, 0.5, -164),
		size(680, TOP + 5 * ROW + 4 * GAP + 12)
	)
	Ui.heading(panel, "STORE", function()
		panel.Visible = false
	end)
	-- The basket hangs over the header's top-left corner, as in the FigCraft Store frame.
	local basket = Ui.icon(panel, "store", "", size(-37, -58), size(96, 96))
	basket.ZIndex = 4
	Ui.motion.wiggle(basket, 10)
	products = Ui.layer(panel, "Products", UDim2.new(), UDim2.fromScale(1, 1))
	loading =
		View.label(panel, "Loading", "LOADING STORE...", size(18, 160), size(644, 30), 20, cream)
	HudController.registerScreen("store", function()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end, panel)
	ClientState.onChange(render)
end

return StoreController
