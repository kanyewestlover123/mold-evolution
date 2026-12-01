--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Core.Economy)
local Strength = require(Shared.Core.Strength)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local InventoryController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset
local variants: { Strength.Variant } = { "normal", "gold", "rainbow" }
local rarityPower: { [string]: number } = {}
for _, rarity in Balance.rarities do
	rarityPower[rarity.name] = rarity.power
end
local sporesById = {}
for _, spore in Balance.spores do
	sporesById[spore.id] = spore
end

local function assetId(id: string, variant: Strength.Variant): string
	return if variant == "normal" then id else id .. "_" .. variant
end

local function tint(rarity: string, variant: Strength.Variant): Color3
	return if variant == "gold" then color.gold else Ui.rarity(rarity)
end

local function power(rarity: string, variant: Strength.Variant): string
	return Ui.short(rarityPower[rarity] * Strength.variantMultiplier(variant, Balance.params))
end

local function horizontal(parent: Instance, position: UDim2, dimensions: UDim2): ScrollingFrame
	local list = Ui.list(parent, position, dimensions)
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.AutomaticCanvasSize = Enum.AutomaticSize.X
	local layout = list:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 9)
	end
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft = UDim.new(0, 5)
	inset.PaddingRight = UDim.new(0, 5)
	inset.PaddingTop = UDim.new(0, 4)
	inset.Parent = list
	return list
end

local function updateShopTags(state: any)
	local world = workspace:FindFirstChild("World")
	local hub = world and world:FindFirstChild("Hub")
	local shop = hub and hub:FindFirstChild("MoldShop")
	if not shop then
		return
	end
	local owned = {}
	for _, id in state.ownedMolds do
		owned[id] = true
	end
	for _, mold in Balance.molds do
		local stand = shop:FindFirstChild(mold.id)
		local board = stand and stand:FindFirstChild("InfoSign", true)
		local source = board and board:FindFirstChildWhichIsA("TextLabel")
		if not board or not source then
			continue
		end
		local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
		local active = state.equippedMold == mold.id
		local affordable = owned[mold.id] or state.coins >= price
		local tag = board:FindFirstChild("ui_shop_mold")
		if not tag or not tag:IsA("Frame") then
			local frame = Ui.layer(board, "ui_shop_mold", UDim2.new(), UDim2.fromScale(1, 1))
			Ui.block(frame, color.green, false)
			tag = frame
			source.Visible = false
			Ui.text(
				tag,
				"Mold",
				string.upper(mold.name),
				at(0.05, 0, 0.02, 0),
				at(0.9, 0, 0.24, 0),
				28
			)
			Ui.text(
				tag,
				"Multiplier",
				`×{Ui.short(mold.multiplier)}`,
				at(0.06, 0, 0.24, 0),
				at(0.88, 0, 0.39, 0),
				42
			)
		end
		tag.BackgroundColor3 = if active
			then color.yellow
			elseif affordable then color.green
			else color.grey
		local caption = if active
			then "EQUIPPED"
			elseif owned[mold.id] then "OWNED"
			else `{Ui.short(price)} COINS`
		Ui.text(tag, "Price", caption, at(0.06, 0, 0.65, 0), at(0.88, 0, 0.23, 0), 25).TextColor3 = if affordable
			then color.text
			else color.red
	end
end

function InventoryController.start()
	local panel = Ui.screen("ui_inventory", at(0.5, -340, 0.5, -174), size(680, 348))
	local title = Ui.heading(panel, "SPORES", function()
		panel.Visible = false
	end)
	local powerBadge = Ui.panel("ui_is_display", size(470, 10), size(141, 33), panel)
	local powerLabel = Ui.text(powerBadge, "Power", "", size(4, 0), size(133, 29), 17)
	local sporePage = Ui.layer(panel, "SporePage", UDim2.new(), UDim2.fromScale(1, 1))
	local moldPage = Ui.layer(panel, "MoldPage", UDim2.new(), UDim2.fromScale(1, 1))
	local equippedLabel = Ui.text(sporePage, "EquippedLabel", "", size(20, 70), size(450, 21), 16)
	equippedLabel.TextXAlignment = Enum.TextXAlignment.Left
	local equipped = Ui.layer(sporePage, "Equipped", size(20, 98), size(465, 83))
	Ui.text(sporePage, "OwnedLabel", "OWNED", size(20, 189), size(238, 23), 16).TextXAlignment =
		Enum.TextXAlignment.Left
	local owned = horizontal(sporePage, size(17, 216), size(470, 118))
	Ui.well(owned, 12)
	local moldList = Ui.list(moldPage, size(20, 72), size(640, 260))
	Ui.button(sporePage, "MoldsTab", "MOLDS", size(539, 65), size(119, 42), function()
		sporePage.Visible, moldPage.Visible = false, true
		title.Text = "MOLDS"
		powerBadge.Visible = false
	end, color.blue, 17)
	Ui.button(moldPage, "SporesTab", "SPORES", size(494, 5), size(119, 45), function()
		sporePage.Visible, moldPage.Visible = true, false
		title.Text = "SPORES"
		powerBadge.Visible = true
	end, color.green, 17)
	local fillSlots = Ui.button(
		sporePage,
		"FillSlots",
		"FILL SLOTS",
		size(504, 126),
		size(154, 46),
		function()
			Net.send("BuyProduct", "slotFill")
		end,
		color.pink
	)
	Ui.button(sporePage, "GoFuse", "FUSE", size(504, 219), size(154, 47), function()
		HudController.open("ui_fuse")
	end, color.orange)
	local equipBest = Ui.button(
		sporePage,
		"EquipBest",
		"EQUIP BEST",
		size(504, 277),
		size(154, 47),
		function()
			Net.send("EquipBest")
		end,
		color.yellow
	)

	local fusion = Ui.screen("ui_fuse", at(0.5, -330, 0.5, -171), size(660, 342))
	Ui.heading(fusion, "FUSE SPORES", function()
		fusion.Visible = false
	end)
	Ui.text(fusion, "Free", "FREE", size(462, 8), size(116, 34), 19)
	local selectors = horizontal(fusion, size(18, 66), size(622, 60))
	local lanes = Ui.layer(fusion, "Lanes", size(20, 131), size(620, 177))
	local hint = Ui.text(
		fusion,
		"Hint",
		"Use the Fuse Station in the hub. Equipped spores stay equipped.",
		size(20, 313),
		size(620, 20),
		14,
		true
	)
	hint.TextColor3 = color.muted
	local selectedSpore: string?
	local renderedKey: string?
	local function inventoryKey(state: any): string
		local values = {
			tostring(state.slots),
			tostring(state.ownedMolds and #state.ownedMolds),
			state.equippedMold,
			tostring(state.vip),
		}
		for _, id in state.ownedMolds do
			table.insert(values, id)
		end
		for _, entry in state.equippedSpores do
			table.insert(values, assetId(entry.id, entry.variant))
		end
		for _, spore in Balance.spores do
			local counts = state.spores[spore.id]
			if counts then
				table.insert(
					values,
					`{spore.id}:{counts.normal or 0}:{counts.gold or 0}:{counts.rainbow or 0}`
				)
			end
		end
		return table.concat(values, ";")
	end

	local function renderLanes(state: any, id: string, countEquipped: { [string]: number })
		lanes:ClearAllChildren()
		local spore = sporesById[id]
		local ownedVariants = state.spores[id]
		local cost = GameConfig.hatch.fuseCost
		for row, variant in { "normal" :: Strength.Variant, "gold" :: Strength.Variant } do
			local target: Strength.Variant = if variant == "normal" then "gold" else "rainbow"
			local free = (ownedVariants[variant] or 0) - (countEquipped[assetId(id, variant)] or 0)
			local y = (row - 1) * 90
			local step = math.min(58, 280 / cost)
			for index = 1, cost do
				local available = index <= free
				local box = Ui.layer(
					lanes,
					"Ingredient",
					size((index - 1) * step, y + 14),
					size(step - 7, 57)
				)
				box.BackgroundTransparency = 0
				Ui.block(
					box,
					if available then tint(spore.rarity, variant) else color.well,
					available,
					8
				)
				if available then
					Ui.preview(box, assetId(id, variant), size(2, 2), at(1, -4, 1, -10))
				else
					Ui.text(box, "Missing", "+", UDim2.new(), at(1, 0, 1, -5), 23).TextColor3 =
						color.muted
				end
			end
			Ui.text(lanes, "Arrow", "›", size(280, y + 16), size(36, 53), 38)
			local result = Ui.layer(lanes, "Output", size(322, y + 4), size(82, 76))
			result.BackgroundTransparency = 0
			Ui.block(result, color.gold, true, 9)
			if target == "rainbow" then
				Ui.stripes(result)
			end
			Ui.preview(result, assetId(id, target), size(15, 1), size(52, 46))
			Ui.text(result, "Variant", string.upper(target), size(2, 49), size(78, 20), 15)
			local multiplier = Strength.variantMultiplier(target, Balance.params)
			Ui.text(
				lanes,
				"Requirement",
				`{free}/{cost} READY\n×{multiplier} POWER`,
				size(416, y + 12),
				size(96, 56),
				15
			)
			local action = Ui.button(
				lanes,
				"Fuse",
				"FUSE",
				size(521, y + 19),
				size(99, 48),
				function()
					Net.send("FuseSpore", id, variant)
				end,
				if row == 1 then color.green else color.orange,
				18
			)
			action.Interactable = free >= cost
		end
	end

	local function render(state: any)
		if not (panel.Visible or fusion.Visible) then
			return
		end
		local displayKey = (if fusion.Visible then "fusion:" else "inventory:")
			.. inventoryKey(state)
		if displayKey == renderedKey then
			return
		end
		renderedKey = displayKey
		local countEquipped: { [string]: number } = {}
		for _, entry in state.equippedSpores do
			local key = assetId(entry.id, entry.variant)
			countEquipped[key] = (countEquipped[key] or 0) + 1
		end
		if fusion.Visible then
			Ui.clearList(selectors)
			lanes:ClearAllChildren()
			local first: string?
			local current = selectedSpore and state.spores[selectedSpore]
			if not current or ((current.normal or 0) + (current.gold or 0) == 0) then
				selectedSpore = nil
			end
			local choices: { [TextButton]: string } = {}
			for index, spore in Balance.spores do
				local have = state.spores[spore.id]
				if have and (have.normal or 0) + (have.gold or 0) > 0 then
					first = first or spore.id
					local choice = Ui.button(
						selectors,
						spore.id,
						spore.name,
						UDim2.new(),
						size(149, 45),
						function()
							selectedSpore = spore.id
							renderLanes(state, spore.id, countEquipped)
							for option, id in choices do
								option.Interactable = id ~= selectedSpore
							end
						end,
						Ui.rarity(spore.rarity),
						17
					)
					choice.LayoutOrder = index
					choices[choice] = spore.id
				end
			end
			selectedSpore = selectedSpore or first
			if selectedSpore then
				for option, id in choices do
					option.Interactable = id ~= selectedSpore
				end
				renderLanes(state, selectedSpore, countEquipped)
			else
				Ui.text(
					lanes,
					"Empty",
					"Hatch an egg to collect spores for fusion.",
					UDim2.new(),
					size(620, 143),
					22
				)
			end
			return
		end

		powerLabel.Text = `+{Ui.short(state.sporePower)} POWER`
		equippedLabel.Text = `EQUIPPED {#state.equippedSpores} / {state.slots}`
		fillSlots.Visible = state.missingSlots > 0
		equipBest.Interactable = next(state.spores) ~= nil
		equipped:ClearAllChildren()
		for i = 1, state.slotCap do
			local entry = state.equippedSpores[i]
			local spore = entry and sporesById[entry.id]
			local position = size((i - 1) * 78, 0)
			if spore then
				local slot = Ui.button(
					equipped,
					"Equipped" .. i,
					"",
					position,
					size(70, 82),
					function()
						Net.send("UnequipSpore", entry.id, entry.variant)
					end,
					tint(spore.rarity, entry.variant)
				)
				if entry.variant == "rainbow" or spore.rarity == "Secret" then
					Ui.stripes(slot)
				end
				Ui.preview(slot, assetId(entry.id, entry.variant), size(8, 0), size(54, 54))
				Ui.text(
					slot,
					"Power",
					`+{power(spore.rarity, entry.variant)}`,
					size(1, 53),
					size(68, 23),
					18
				)
			else
				local slot = Ui.layer(equipped, "Empty" .. i, position, size(70, 82))
				Ui.well(slot, 11)
				Ui.text(
					slot,
					"Caption",
					if i <= state.slots then "+" else "LOCKED",
					size(2, 0),
					size(66, 75),
					if i <= state.slots then 35 else 13
				).TextColor3 =
					color.muted
			end
		end
		Ui.clearList(owned)
		local order = 0
		for _, spore in Balance.spores do
			local counts = state.spores[spore.id]
			if not counts then
				continue
			end
			for _, variant in variants do
				local count = counts[variant] or 0
				if count == 0 then
					continue
				end
				local equippedCopies = countEquipped[assetId(spore.id, variant)] or 0
				order += 1
				local card = Ui.button(owned, spore.id, "", UDim2.new(), size(97, 102), function()
					if equippedCopies < count then
						Net.send("EquipSpore", spore.id, variant)
					else
						Net.send("UnequipSpore", spore.id, variant)
					end
				end, tint(spore.rarity, variant))
				card.LayoutOrder = order
				if variant == "rainbow" or spore.rarity == "Secret" then
					Ui.stripes(card)
				end
				Ui.preview(card, assetId(spore.id, variant), size(20, 1), size(57, 52))
				local countChip = Ui.panel("ui_coins", size(64, 0), size(30, 20), card)
				Ui.text(countChip, "Count", `×{count}`, size(0, 0), size(30, 16), 13)
				Ui.text(card, "Name", spore.name, size(4, 49), size(89, 21), 13)
				local caption = if equippedCopies == count
					then "EQUIPPED"
					else `+{power(spore.rarity, variant)}`
				Ui.text(card, "Power", caption, size(4, 72), size(89, 23), 16)
			end
		end
		if order == 0 then
			Ui.text(
				owned,
				"Empty",
				"No spores yet. Hatch an egg in the hub.",
				UDim2.new(),
				size(451, 102),
				19
			)
		end
		Ui.clearList(moldList)
		local ownedMolds = {}
		for _, id in state.ownedMolds do
			ownedMolds[id] = true
		end
		for index, mold in Balance.molds do
			local row = Ui.layer(moldList, mold.id, UDim2.new(), size(628, 64))
			row.LayoutOrder = index
			row.BackgroundTransparency = 0
			Ui.block(row, color.well, false)
			Ui.preview(row, mold.id, size(5, 2), size(62, 56))
			local name = Ui.text(row, "Name", mold.name, size(74, 3), size(339, 55), 20)
			name.TextXAlignment = Enum.TextXAlignment.Left
			Ui.text(
				row,
				"Multiplier",
				`×{Ui.short(mold.multiplier)}`,
				size(372, 3),
				size(103, 55),
				23
			).TextColor3 =
				color.yellow
			local wearing = state.equippedMold == mold.id
			local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
			local caption = if wearing
				then "WEARING"
				elseif ownedMolds[mold.id] then "WEAR"
				else `BUY {Ui.short(price)}`
			local buy = Ui.button(row, "Act", caption, size(485, 7), size(132, 48), function()
				Net.send(if ownedMolds[mold.id] then "EquipMold" else "BuyMold", mold.id)
			end, if ownedMolds[mold.id] then color.yellow else color.green, 17)
			buy.Interactable = not wearing
		end
	end

	HudController.registerScreen("inventory", function()
		panel.Visible = true
		sporePage.Visible, moldPage.Visible = true, false
		title.Text, powerLabel.Visible = "SPORES", true
		if ClientState.data then
			render(ClientState.data)
		end
		Ui.pop(panel)
	end, panel)
	HudController.registerScreen("ui_fuse", function()
		fusion.Visible = true
		if ClientState.data then
			render(ClientState.data)
		end
		Ui.pop(fusion)
	end, fusion)
	ClientState.onChange(function(state)
		updateShopTags(state)
		render(state)
	end)
end

return InventoryController
