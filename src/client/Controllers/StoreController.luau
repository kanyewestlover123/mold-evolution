--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Theme = require(script.Parent.Parent.Theme)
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
local cream = Color3.fromHex("FFF3DE")
local gold = Color3.fromHex("FFD57D")
local peach = Color3.fromHex("F5AD6A")
local plum = Color3.fromHex("332740")
local rowColor = Color3.fromHex("493752")
local rowBorder = Color3.fromHex("715773")
local detail = Color3.fromHex("E2CBDD")

type Product = {
	kind: string,
	title: string,
	description: string,
	tint: Color3,
	price: number,
	unavailable: string?,
}

local function slab(
	parent: Instance,
	name: string,
	position: UDim2,
	dimensions: UDim2,
	fill: Color3,
	outline: Color3,
	radius: number
): Frame
	local frame = Ui.layer(parent, name, position, dimensions)
	frame.BackgroundColor3 = fill
	frame.BackgroundTransparency = 0
	Theme.corner(frame, radius)
	Theme.stroke(frame, outline, 1.5)
	return frame
end

local function purchase(parent: Frame, product: Product, position: UDim2, dimensions: UDim2)
	if product.unavailable then
		local status = slab(parent, "Status", position, dimensions, plum, rowBorder, 8)
		View.label(
			status,
			"Label",
			product.unavailable,
			size(5, 0),
			UDim2.new(1, -10, 1, 0),
			14,
			detail
		)
		return
	end

	local caption = if product.price > 0 then `R$ {product.price}` else "Get pass"
	Ui.button(parent, "Buy", caption, position, dimensions, function()
		Net.send("BuyProduct", product.kind)
	end, product.tint, 17, false)
end

local function featured(vip: Product)
	local card =
		slab(products, "VIP", size(0, 0), size(210, 274), Color3.fromHex("56384D"), peach, 13)
	local medallion =
		slab(card, "Medallion", size(67, 10), size(76, 65), Color3.fromHex("704752"), peach, 13)
	Ui.icon(medallion, "vip", "", size(8, 2), size(60, 62))
	View.label(card, "Name", vip.title, size(8, 79), size(194, 32), 29, gold)
	for i, text in
		{
			vip.description,
			`+{GameConfig.slots.vipBonus} spore slot`,
			`{math.round(Balance.params.vipMoldDiscount * 100)}% off molds`,
			"VIP training altar",
		}
	do
		local y = 115 + (i - 1) * 23
		local stud = Ui.layer(card, "BenefitStud", size(15, y + 8), size(5, 5))
		stud.BackgroundColor3 = gold
		stud.BackgroundTransparency = 0
		View.label(card, "Benefit" .. i, text, size(28, y), size(169, 21), 14, cream, left)
	end
	purchase(card, vip, size(12, 222), size(186, 42))
end

local function productRow(product: Product, y: number)
	local row = slab(products, product.kind, size(225, y), size(452, 42), rowColor, rowBorder, 9)
	local iconBed = slab(row, "IconBed", size(5, 4), size(38, 34), plum, rowBorder, 6)
	Ui.icon(iconBed, product.kind, "", size(2, 0), size(34, 34), product.tint)
	View.label(row, "Name", product.title, size(52, 2), size(268, 20), 17, cream, left)
	View.label(
		row,
		"Description",
		product.description,
		size(52, 21),
		size(268, 17),
		14,
		detail,
		left
	)
	purchase(row, product, size(328, 2), size(119, 38))
end

local function category(title: string, y: number)
	View.label(products, title, title, size(227, y), size(442, 18), 13, gold, left)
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
		then `×{vipMultiplier} strength, coins & XP`
		else `×{vipMultiplier} strength · ×{vipPerks.coinMultiplier} coins · ×{vipPerks.xpMultiplier} XP`
	featured({
		kind = "vip",
		title = "VIP",
		description = vipPower,
		tint = peach,
		price = Monetization.passes.vip.price,
		unavailable = if state.vip then "Owned" else nil,
	})
	category("BOOSTS", 0)
	productRow({
		kind = "trainingBoost",
		title = "Training boost",
		description = if training
			then `×{state.trainingBoost} → ×{state.trainingBoost + 1} training gain`
			else `×{state.trainingBoost} training gain`,
		tint = color.blue,
		price = if training then training.price else 0,
		unavailable = if training then nil else "Maxed",
	}, 19)
	productRow({
		kind = "coinBoost",
		title = "Coin boost",
		description = if coins
			then `×{state.coinBoost} → ×{state.coinBoost + 1} coin gain`
			else `×{state.coinBoost} coin gain`,
		tint = peach,
		price = if coins then coins.price else 0,
		unavailable = if coins then nil else "Maxed",
	}, 66)

	category("SPORES & HATCHING", 114)
	productRow({
		kind = "slotFill",
		title = "Unlock spore slots",
		description = `{state.slots} of {state.slotCap} equip slots unlocked`,
		tint = color.pink,
		price = if slots then slots.price else 0,
		unavailable = if slots then nil else "All slots open",
	}, 133)
	productRow({
		kind = "hatch3x",
		title = "Triple hatch",
		description = "Open 3 eggs at once",
		tint = color.green,
		price = Monetization.passes.hatch3x.price,
		unavailable = if state.hatch3x then "Owned" else nil,
	}, 180)
	productRow({
		kind = "autoHatch",
		title = "Auto hatch",
		description = "Keep hatching while at an egg stand",
		tint = color.blue,
		price = Monetization.passes.autoHatch.price,
		unavailable = if state.autoHatch then "Owned" else nil,
	}, 227)
end

function StoreController.start()
	panel = Ui.screen("ui_store", UDim2.new(0.5, -357, 0.5, -178), size(714, 356), false)
	panel.BackgroundColor3 = plum
	Theme.corner(panel, 16)
	Theme.stroke(panel, peach, 2.5)
	local header = slab(panel, "Header", size(8, 8), size(698, 52), peach, gold, 11)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(gold, Color3.fromHex("EC9272"))
	gradient.Parent = header
	Ui.icon(header, "store", "", size(8, 0), size(52, 52))
	View.label(
		header,
		"Title",
		"Store",
		size(70, 0),
		size(465, 52),
		33,
		Color3.fromHex("492835"),
		left
	)
	Ui.button(header, "Close", "×", size(645, 4), size(44, 44), function()
		panel.Visible = false
	end, color.red, 28, false)
	products = Ui.layer(panel, "Products", size(18, 70), size(678, 274))
	loading =
		View.label(panel, "Loading", "Loading store…", size(18, 135), size(678, 55), 20, cream)
	HudController.registerScreen("store", function()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end, panel)
	ClientState.onChange(render)
end

return StoreController
