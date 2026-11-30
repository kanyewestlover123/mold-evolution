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

local panel: Frame
local fusePanel: Frame
local title: TextLabel
local equipped: Frame
local fillSlots: TextButton
local equipBest: TextButton
local goFuse: TextButton
local owned: ScrollingFrame
local molds: ScrollingFrame
local recipes: ScrollingFrame
local showingMolds = false
local sporesTab: TextButton
local moldsTab: TextButton

local function tint(rarity: string, variant: string): Color3
	return if variant == "gold"
		then color.gold
		elseif variant == "rainbow" then color.pink
		else Ui.rarity(rarity)
end

local function assetId(id: string, variant: string): string
	return if variant == "normal" then id else id .. "_" .. variant
end

local function tile(
	parent: Instance,
	name: string,
	rarity: string,
	variant: string,
	id: string,
	detail: string
): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size(91, 112)
	Ui.block(frame, tint(rarity, variant), 11)
	Ui.preview(frame, assetId(id, variant), size(8, 0), size(75, 58))
	Ui.text(frame, "Name", name, size(4, 56), size(83, 18), 15)
	Ui.text(frame, "Detail", detail, size(3, 73), size(85, 16), 13)
	frame.Parent = parent
	return frame
end

local function row(parent: Instance, label: string, order: number): Frame
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = at(1, -12, 0, 37)
	Ui.card(frame, color.muted)
	Ui.text(frame, "Label", label, size(13, 2), at(0.72, -15, 1, -4), 17).TextXAlignment =
		Enum.TextXAlignment.Left
	frame.Parent = parent
	return frame
end

local function render()
	local state = ClientState.data
	if not state or not (panel.Visible or fusePanel.Visible) then
		return
	end

	if panel.Visible and showingMolds then
		title.Text = "MOLDS"
		Ui.clearList(molds)
		local ownedMolds = {}
		for _, id in state.ownedMolds do
			ownedMolds[id] = true
		end
		for i, mold in Balance.molds do
			local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
			local f = row(molds, `{mold.name}   ×{Ui.short(mold.multiplier)}`, i)
			local wearing = state.equippedMold == mold.id
			local caption = if wearing
				then "WEARING"
				elseif ownedMolds[mold.id] then "WEAR"
				else `BUY {Ui.short(price)}`
			local buy = Ui.button(
				f,
				"Act",
				caption,
				at(0.75, 0, 0, 4),
				at(0.25, -6, 1, -8),
				function()
					Net.send(if ownedMolds[mold.id] then "EquipMold" else "BuyMold", mold.id)
				end,
				if wearing then color.well else color.yellow
			)
			buy.Interactable = not wearing
		end
		return
	end

	local equippedCount: { [string]: number } = {}
	for _, entry in state.equippedSpores do
		local key = assetId(entry.id, entry.variant)
		equippedCount[key] = (equippedCount[key] or 0) + 1
	end

	if panel.Visible then
		title.Text = "SPORES"
		Ui.text(
			panel,
			"Power",
			`+{Ui.short(state.sporePower)} POWER`,
			size(487, 60),
			size(153, 28),
			17
		).Visible =
			true
		Ui.text(
			panel,
			"EquippedLabel",
			`EQUIPPED {#state.equippedSpores} / {state.slots}`,
			size(20, 94),
			size(480, 22),
			17
		).TextXAlignment =
			Enum.TextXAlignment.Left
		equipped:ClearAllChildren()
		for i = 1, state.slotCap do
			local entry = state.equippedSpores[i]
			local spore = entry and sporesById[entry.id]
			local p = size((i - 1) * 75 + 3, 2)
			if spore then
				local slot = Ui.button(equipped, "Equipped" .. i, "", p, size(67, 65), function()
					Net.send("UnequipSpore", entry.id, entry.variant)
				end, tint(spore.rarity, entry.variant))
				Ui.preview(slot, assetId(entry.id, entry.variant), size(5, 0), size(57, 43))
				Ui.text(
					slot,
					"Power",
					`+{Ui.short(
						rarityPower[spore.rarity]
							* Strength.variantMultiplier(entry.variant, Balance.params)
					)}`,
					size(2, 43),
					size(63, 16),
					14
				)
			else
				local slot = Ui.button(
					equipped,
					"Empty" .. i,
					if i <= state.slots then "+" else "LOCKED",
					p,
					size(67, 65),
					function() end,
					color.well
				)
				slot.Interactable = false
			end
		end
		fillSlots.Visible = state.missingSlots > 0
		equipBest.Interactable = next(state.spores) ~= nil
		Ui.clearList(owned)
	else
		Ui.clearList(recipes)
	end

	local order = 0
	for _, spore in Balance.spores do
		local byVariant = state.spores[spore.id]
		if not byVariant then
			continue
		end
		for _, variant in variants do
			local count = byVariant[variant] or 0
			if count <= 0 or (fusePanel.Visible and variant == "rainbow") then
				continue
			end
			order += 1
			local eq = equippedCount[assetId(spore.id, variant)] or 0
			if panel.Visible then
				local card = tile(
					owned,
					spore.name,
					spore.rarity,
					variant,
					spore.id,
					`×{count}  ·  +{Ui.short(
						rarityPower[spore.rarity]
							* Strength.variantMultiplier(variant, Balance.params)
					)}`
				)
				card.LayoutOrder = order
				local caption = if count > eq then "EQUIP" else "EQUIPPED"
				Ui.text(card, "Action", caption, size(3, 90), size(85, 17), 14)
				local button = Instance.new("TextButton")
				button.Name = "Equip"
				button.Size = UDim2.fromScale(1, 1)
				button.BackgroundTransparency = 1
				button.TextTransparency = 1
				button.Text = caption
				button.Interactable = count > eq
				button.Activated:Connect(function()
					Net.send("EquipSpore", spore.id, variant)
				end)
				button.Parent = card
			else
				local cost = GameConfig.hatch.fuseCost
				local target = if variant == "normal" then "GOLD" else "RAINBOW"
				local free = count - eq
				local f =
					row(recipes, `{spore.name}  ·  {free}/{cost} {variant} → {target}`, order)
				local button = Ui.button(
					f,
					"Fuse",
					"FUSE",
					at(0.76, 0, 0, 4),
					at(0.24, -6, 1, -8),
					function()
						Net.send("FuseSpore", spore.id, variant)
					end,
					if free >= cost then color.orange else color.well
				)
				button.Interactable = free >= cost
			end
		end
	end

	if order == 0 then
		if panel.Visible then
			Ui.text(
				owned,
				"Empty",
				"No spores yet. Hatch an egg in the hub.",
				size(7, 22),
				size(360, 38),
				19
			)
		else
			row(recipes, "Hatch spores to unlock fusion recipes.", 1)
		end
	end
end

local function selectTab(showMolds: boolean)
	showingMolds = showMolds
	-- The open tab keeps its colour; the other one goes grey.
	sporesTab.BackgroundColor3 = if showMolds then color.well else color.green
	moldsTab.BackgroundColor3 = if showMolds then color.blue else color.well
	equipped.Visible = not showMolds
	owned.Visible = not showMolds
	molds.Visible = showMolds
	equipBest.Visible = not showMolds
	goFuse.Visible = not showMolds
	if showMolds then
		fillSlots.Visible = false
	end
	for _, name in { "EquippedLabel", "OwnedLabel", "OwnedWell", "Power" } do
		local label = panel:FindFirstChild(name)
		if label and label:IsA("GuiObject") then
			label.Visible = not showMolds
		end
	end
	render()
end

local function updateShopTags(state: any)
	local world = workspace:FindFirstChild("World")
	local hub = world and world:FindFirstChild("Hub")
	local shop = hub and hub:FindFirstChild("MoldShop")
	if not shop then
		return
	end
	local ownedMolds = {}
	for _, id in state.ownedMolds do
		ownedMolds[id] = true
	end
	for _, mold in Balance.molds do
		local stand = shop:FindFirstChild(mold.id)
		local board = stand and stand:FindFirstChild("InfoSign", true)
		local label = board and board:FindFirstChildWhichIsA("TextLabel")
		if label then
			local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
			local active = state.equippedMold == mold.id
			local ownedMold = ownedMolds[mold.id]
			local affordable = ownedMold or state.coins >= price
			label.BackgroundColor3 = if active
				then color.yellow
				elseif affordable then color.green
				else color.well
			local caption = if active
				then "EQUIPPED"
				elseif ownedMold then "OWNED"
				else `{Ui.short(price)} COINS`
			label.Text = `{mold.name}\n×{Ui.short(mold.multiplier)}  ·  {caption}`
			label.TextColor3 = if affordable then color.text else Color3.fromHex("FFC3B8")
		end
	end
end

function InventoryController.start()
	panel = Ui.screen("ui_inventory", at(0.5, -335, 0.5, -174), size(670, 348))
	panel.Visible = false
	-- Tabs sit in the title row at full touch height; the title takes the rest.
	title = Ui.title(panel, "SPORES", 246)
	Ui.close(panel, function()
		panel.Visible = false
	end)
	sporesTab = Ui.button(panel, "SporesTab", "SPORES", size(16, 8), size(104, 44), function()
		selectTab(false)
	end, color.green)
	moldsTab = Ui.button(panel, "MoldsTab", "MOLDS", size(128, 8), size(104, 44), function()
		selectTab(true)
	end, color.blue)

	equipped = Instance.new("Frame")
	equipped.Name = "Equipped"
	equipped.BackgroundTransparency = 1
	equipped.Position = size(20, 119)
	equipped.Size = size(456, 71)
	equipped.Parent = panel

	Ui.text(panel, "OwnedLabel", "OWNED", size(20, 191), size(450, 18), 17).TextXAlignment =
		Enum.TextXAlignment.Left
	local ownedWell = Instance.new("Frame")
	ownedWell.Name = "OwnedWell"
	ownedWell.Position = size(16, 211)
	ownedWell.Size = size(465, 127)
	Ui.card(ownedWell, color.ink)
	ownedWell.Parent = panel
	owned = Ui.list(ownedWell, size(3, 1), size(459, 124))
	owned.ScrollingDirection = Enum.ScrollingDirection.X
	owned.AutomaticCanvasSize = Enum.AutomaticSize.X
	local layout = owned:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 9)
	end

	molds = Ui.list(panel, size(20, 104), size(633, 233))

	fillSlots = Ui.button(
		panel,
		"FillSlots",
		"FILL SLOTS",
		size(497, 129),
		size(150, 44),
		function()
			Net.send("BuyProduct", "slotFill")
		end,
		color.pink
	)
	goFuse = Ui.button(panel, "GoFuse", "FUSE", size(497, 220), size(150, 43), function()
		HudController.open("ui_fuse")
	end, color.orange)
	equipBest = Ui.button(
		panel,
		"EquipBest",
		"EQUIP BEST",
		size(497, 275),
		size(150, 43),
		function()
			Net.send("EquipBest")
		end,
		color.yellow
	)

	fusePanel = Ui.screen("ui_fuse", at(0.5, -305, 0.5, -155), size(610, 310))
	fusePanel.Visible = false
	Ui.title(fusePanel, "FUSE SPORES")
	Ui.close(fusePanel, function()
		fusePanel.Visible = false
	end)
	Ui.text(fusePanel, "Recipe", "NORMAL → GOLD → RAINBOW", size(22, 63), size(566, 23), 21)
	Ui.text(
		fusePanel,
		"Instructions",
		`Use {GameConfig.hatch.fuseCost} unequipped copies at the hub Fuse Station.`,
		size(22, 90),
		size(566, 23),
		16
	)
	recipes = Ui.list(fusePanel, size(21, 125), size(568, 174))

	HudController.registerScreen("inventory", function()
		panel.Visible = true
		selectTab(false)
		Ui.pop(panel)
	end, panel)
	HudController.registerScreen("ui_fuse", function()
		fusePanel.Visible = true
		render()
		Ui.pop(fusePanel)
	end, fusePanel)
	ClientState.onChange(function(state)
		updateShopTags(state)
		render()
	end)
end

return InventoryController
