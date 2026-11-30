--!strict
-- StoreController: the Robux store. Laid out like the reference shops: a lime
-- title bar, "BOOSTS" and "PASSES" sections, and a bright stud tile per
-- product with a big icon and a green price button. Display only: the server
-- checks and grants every purchase.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Ui = require(script.Parent.Parent.Ui)
local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local StoreController = {}
local panel: Frame
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset

-- What a tile shows for the current state. `price` 0 = a pass whose price is
-- not set yet; `unavailable` replaces the price (OWNED, MAXED...).
type Offer = { title: string, description: string, price: number, unavailable: string? }

type Tile = {
	title: TextLabel,
	description: TextLabel,
	buy: TextButton,
}

type Product = {
	kind: string,
	icon: string,
	tint: Color3,
	tag: string?,
	offer: (state: any) -> Offer,
}

local maxBoost = GameConfig.boosts.maxSteps + 1

local function boostOffer(name: string, now: number, step: { price: number }?): Offer
	return {
		title = if step then `×{now + 1} {name}` else `×{now} {name}`,
		description = if step
			then `Now ×{now}  ·  up to ×{maxBoost}`
			else `Maxed at ×{maxBoost}`,
		price = if step then step.price else 0,
		unavailable = if step then nil else "MAXED",
	}
end

local sections: { { title: string, products: { Product } } } = {
	{
		title = "BOOSTS",
		products = {
			{
				kind = "trainingBoost",
				icon = "⚡",
				tint = color.blue,
				offer = function(s)
					local step = Monetization.trainingBoost[s.trainingBoostSteps + 1]
					return boostOffer("TRAINING", s.trainingBoost, step)
				end,
			},
			{
				kind = "coinBoost",
				icon = "💰",
				tint = color.orange,
				offer = function(s)
					local step = Monetization.coinBoost[s.coinBoostSteps + 1]
					return boostOffer("COINS", s.coinBoost, step)
				end,
			},
			{
				kind = "slotFill",
				icon = "➕",
				tint = color.pink,
				offer = function(s)
					local step = Monetization.slotFill[s.missingSlots]
					return {
						title = "FILL SLOTS",
						description = `{s.slots} / {s.slotCap} spore slots open`,
						price = if step then step.price else 0,
						unavailable = if step then nil else "ALL OPEN",
					}
				end,
			},
		},
	},
	{
		title = "PASSES",
		products = {
			{
				kind = "vip",
				icon = "👑",
				tint = color.gold,
				tag = "BEST!",
				offer = function(s)
					return {
						title = "VIP",
						description = `×{Monetization.vip.coinMultiplier} strength, coins, XP\n+{GameConfig.slots.vipBonus} slot · VIP altar`,
						price = Monetization.passes.vip.price,
						unavailable = if s.vip then "OWNED" else nil,
					}
				end,
			},
			{
				kind = "hatch3x",
				icon = "🥚",
				tint = color.purple,
				offer = function(s)
					return {
						title = "3× HATCH",
						description = "Open 3 eggs at once",
						price = Monetization.passes.hatch3x.price,
						unavailable = if s.hatch3x then "OWNED" else nil,
					}
				end,
			},
			{
				kind = "autoHatch",
				icon = "🔁",
				tint = color.cyan,
				offer = function(s)
					return {
						title = "AUTO HATCH",
						description = "Keeps hatching at the egg stand",
						price = Monetization.passes.autoHatch.price,
						unavailable = if s.autoHatch then "OWNED" else nil,
					}
				end,
			},
		},
	},
}

local tiles: { [string]: Tile } = {}

local TILE_W, TILE_H, GAP = 204, 142, 12

local function buildTile(row: Frame, index: number, product: Product)
	local tile = Instance.new("Frame")
	tile.Name = product.kind
	tile.LayoutOrder = index
	tile.Size = size(TILE_W, TILE_H)
	Theme.block(tile, product.tint, 12, { shine = false })

	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = size(8, 8)
	icon.Size = size(52, 52)
	icon.Font = Enum.Font.FredokaOne
	icon.TextScaled = true
	icon.Text = product.icon
	icon.Parent = tile

	local title = Ui.text(tile, "Name", "", size(64, 8), at(1, -70, 0, 28), 24)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local description = Ui.text(tile, "Description", "", size(64, 38), at(1, -70, 0, 40), 15)
	description.TextXAlignment = Enum.TextXAlignment.Left
	description.TextYAlignment = Enum.TextYAlignment.Top

	if product.tag then
		local tag = Instance.new("Frame")
		tag.Name = "Tag"
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.Position = at(1, -30, 0, 14)
		tag.Size = size(58, 22)
		tag.Rotation = 10
		tag.BackgroundColor3 = color.red
		tag.ZIndex = 3
		Theme.corner(tag, 6)
		Theme.stroke(tag, color.ink, 2)
		Ui.text(tag, "Text", product.tag, size(3, 0), at(1, -6, 1, 0), 15).ZIndex = 3
		tag.Parent = tile
	end

	local buy = Ui.button(tile, "Buy", "", at(0, 10, 1, -50), at(1, -20, 0, 40), function()
		Net.send("BuyProduct", product.kind)
	end, color.green)
	tiles[product.kind] = { title = title, description = description, buy = buy }
	tile.Parent = row
end

local function render()
	local state = ClientState.data
	if not state or not panel.Visible then
		return
	end
	for _, section in sections do
		for _, product in section.products do
			local tile = tiles[product.kind]
			local offer = product.offer(state)
			tile.title.Text = offer.title
			tile.description.Text = offer.description
			tile.buy.Text = offer.unavailable
				or (if offer.price > 0 then `R$ {offer.price}` else "GET PASS")
			tile.buy.BackgroundColor3 = if offer.unavailable then color.well else color.green
			tile.buy.Interactable = offer.unavailable == nil
		end
	end
end

function StoreController.start()
	panel = Ui.screen("ui_store", at(0.5, -346, 0.5, -176), size(692, 352))
	panel.Visible = false
	Ui.text(panel, "Title", "STORE", size(22, 12), size(560, 35), 32)
	Ui.button(panel, "Close", "X", size(645, 11), size(35, 40), function()
		panel.Visible = false
	end)

	local list = Ui.list(panel, size(14, Theme.HEADER + 8), at(1, -28, 1, -(Theme.HEADER + 16)))
	local layout = list:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.Padding = UDim.new(0, 6)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	end
	for i, section in sections do
		local heading = Ui.text(
			list,
			`{section.title}Heading`,
			`— {section.title} —`,
			at(),
			size(400, 28),
			24
		)
		heading.LayoutOrder = i * 2 - 1
		heading.TextColor3 = color.lime
		local row = Instance.new("Frame")
		row.Name = `{section.title}Row`
		row.LayoutOrder = i * 2
		row.BackgroundTransparency = 1
		row.Size = size(TILE_W * 3 + GAP * 2, TILE_H + 6)
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.Padding = UDim.new(0, GAP)
		rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rowLayout.Parent = row
		for j, product in section.products do
			buildTile(row, j, product)
		end
		row.Parent = list
	end

	HudController.registerScreen("store", function()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end, panel)
	ClientState.onChange(render)
end

return StoreController
