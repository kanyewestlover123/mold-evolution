--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Aura = require(Shared.Core.Aura)
local Economy = require(Shared.Core.Economy)
local Strength = require(Shared.Core.Strength)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)
local StudMotion = require(script.Parent.Parent.StudMotion)
local StudStyle = require(Shared.StudStyle)

local InventoryController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset
local white, black = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local variants: { Strength.Variant } = { "normal", "gold", "rainbow" }
local rarityPower: { [string]: number } = {}
for _, rarity in Balance.rarities do
	rarityPower[rarity.name] = rarity.power
end
local sporesById = {}
for _, spore in Balance.spores do
	sporesById[spore.id] = spore
end
local moldsPerPage = 10

local function assetId(id: string, variant: Strength.Variant): string
	return if variant == "normal" then id else id .. "_" .. variant
end

-- Spore power is a multiplier share (1 = +100%), shown as a percent like FigCraft.
local function percent(value: number): string
	return `+{Ui.short(math.floor(value * 100 + 0.5))}%`
end

local function power(rarity: string, variant: Strength.Variant): string
	return percent(rarityPower[rarity] * Strength.variantMultiplier(variant, Balance.params))
end

-- Card colour: Gold and Rainbow versions wear their own plate, normal spores their rarity.
local function cardVariant(rarity: string, variant: Strength.Variant): string
	return if variant == "gold"
		then "Gold"
		elseif variant == "rainbow" then "Rainbow"
		else StudStyle.rarityVariant(rarity)
end

local function left(label: TextLabel): TextLabel
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

-- Small tilted stud chip (counts, ON, x4, prices).
local function chip(
	parent: Instance,
	name: string,
	text: string,
	variant: string,
	pos: UDim2,
	dims: UDim2,
	textSize: number,
	rotation: number?
): (Frame, TextLabel)
	local frame = Ui.layer(parent, name, pos, dims)
	frame.Rotation = rotation or 0
	frame.ZIndex = 4
	StudStyle.plate(frame, variant, { radius = 6, stroke = 3, studs = false, lip = 3 })
	local label = Ui.text(frame, "Text", text, size(2, 0), at(1, -4, 1, -3), textSize)
	label.ZIndex = 5
	return frame, label
end

-- Stud plate button in a named variant.
local function plateButton(
	parent: Instance,
	name: string,
	text: string,
	variant: string,
	pos: UDim2,
	dims: UDim2,
	textSize: number,
	onClick: () -> ()
): TextButton
	local button = Ui.button(parent, name, text, pos, dims, onClick, nil, textSize)
	button:SetAttribute("BaseVariant", variant)
	return button
end

-- Dashed outline (empty slots): short bars along each edge.
local function dashed(parent: GuiObject, w: number, h: number, tint: Color3)
	local dash, gap, thickness = 9, 6, 3
	local function run(horizontal: boolean, length: number, fixed: number)
		local p = 5
		while p + dash <= length - 5 do
			local bar = Instance.new("Frame")
			bar.Name = "Dash"
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = tint
			bar.Position = if horizontal then size(p, fixed) else size(fixed, p)
			bar.Size = if horizontal then size(dash, thickness) else size(thickness, dash)
			bar.Parent = parent
			p += dash + gap
		end
	end
	run(true, w, 0)
	run(true, w, h - thickness)
	run(false, h, 0)
	run(false, h, w - thickness)
end

local function pulse(object: GuiObject)
	local scale = Instance.new("UIScale")
	scale.Parent = object
	TweenService:Create(
		scale,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.15 }
	):Play()
end

-- Mold shop tags (UI remake 2026-12-02, FigCraft "12 World signs"): one stud plate per mold.
-- EQUIPPED Gold, OWNED Blue ("TAP TO WEAR"), affordable Lime with a wiggling BUY! tag,
-- too pricey grey with a red price.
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
		if not board then
			continue
		end
		local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
		local active = state.equippedMold == mold.id
		local affordable = owned[mold.id] or state.coins >= price
		local tag = board:FindFirstChild("ui_shop_mold")
		if not tag or not tag:IsA("Frame") then
			-- Hide the server's plain sign under the tag.
			for _, child in board:GetChildren() do
				if child:IsA("GuiObject") then
					child.Visible = false
				end
			end
			local frame = Ui.layer(board, "ui_shop_mold", UDim2.new(), UDim2.fromScale(1, 1))
			StudStyle.plate(frame, "Lime", { radius = 10, stroke = 3 })
			tag = frame
			Ui.text(
				frame,
				"Mold",
				string.upper(mold.name) .. " MOLD",
				at(0.05, 0, 0.04, 0),
				at(0.9, 0, 0.22, 0),
				28
			)
			Ui.text(
				frame,
				"Multiplier",
				`x{Ui.short(mold.multiplier)}`,
				at(0.06, 0, 0.26, 0),
				at(0.88, 0, 0.36, 0),
				42
			)
			local buy = Ui.layer(frame, "BuyTag", at(0.72, 0, -0.12, 0), at(0.34, 0, 0.24, 0))
			buy.Rotation = -12
			buy.ZIndex = 4
			StudStyle.plate(buy, "Gold", { radius = 6, stroke = 3, studs = false, lip = 3 })
			Ui.text(buy, "Text", "BUY!", at(0.06, 0, 0, 0), at(0.88, 0, 0.85, 0), 22).ZIndex = 5
			StudMotion.wiggle(buy)
		end
		StudStyle.setVariant(
			tag,
			if active
				then "Gold"
				elseif owned[mold.id] then "Blue"
				elseif affordable then "Lime"
				else "Disabled"
		)
		local buyTag = tag:FindFirstChild("BuyTag")
		if buyTag and buyTag:IsA("GuiObject") then
			buyTag.Visible = not owned[mold.id] and affordable
		end
		local caption = if active
			then "EQUIPPED"
			elseif owned[mold.id] then "TAP TO WEAR"
			else `{Ui.short(price)} COINS`
		Ui.text(tag, "Price", caption, at(0.06, 0, 0.64, 0), at(0.88, 0, 0.22, 0), 25).TextColor3 = if affordable
			then color.text
			else Color3.fromHex("FF5A5A")
		for _, name in { "Mold", "Multiplier" } do
			local label = tag:FindFirstChild(name)
			if label and label:IsA("TextLabel") then
				label.TextColor3 = if affordable then color.text else Color3.fromHex("D0D0D0")
			end
		end
	end
end

function InventoryController.start()
	local renderedKey: string?
	local render: (state: any) -> ()
	local function redraw()
		renderedKey = nil
		if ClientState.data then
			render(ClientState.data)
		end
	end

	-- Spores and Molds menu (FigCraft "07 Spores and molds"): 660 x 330 panel, title on the left
	-- of the rainbow header, SPORES / MOLDS tabs on its right, a tilted badge over the corner.
	local panel = Ui.screen("ui_inventory", at(0.5, -330, 0.5, -165), size(660, 330))
	local title = Ui.heading(panel, "SPORES", function()
		panel.Visible = false
	end)
	title.Position, title.Size = size(66, 20), size(300, 26)
	left(title)
	local sporeBadge = Ui.icon(panel, "spores", "*", size(-52, -43), size(96, 96))
	sporeBadge.Rotation, sporeBadge.ZIndex = 8, 4
	StudMotion.wiggle(sporeBadge, 6)
	local moldBadge = Ui.layer(panel, "MoldBadge", size(-52, -43), size(96, 96))
	moldBadge.Rotation, moldBadge.ZIndex = 8, 4
	StudMotion.wiggle(moldBadge, 6)
	local sporePage = Ui.layer(panel, "SporePage", UDim2.new(), UDim2.fromScale(1, 1))
	local moldPage = Ui.layer(panel, "MoldPage", UDim2.new(), UDim2.fromScale(1, 1))

	local sporesTab: TextButton, moldsTab: TextButton
	local function setTab(tab: string)
		local spores = tab == "spores"
		sporePage.Visible, moldPage.Visible = spores, not spores
		title.Text = if spores then "SPORES" else "MOLDS"
		sporeBadge.Visible, moldBadge.Visible = spores, not spores
		sporesTab.Position = size(380, if spores then 12 else 14)
		sporesTab.Size = if spores then size(100, 42) else size(90, 38)
		sporesTab:SetAttribute("BaseVariant", if spores then "Lime" else "Blue")
		moldsTab.Position = if spores then size(488, 14) else size(478, 12)
		moldsTab.Size = if spores then size(90, 38) else size(100, 42)
		moldsTab:SetAttribute("BaseVariant", if spores then "Blue" else "Lime")
	end
	sporesTab = plateButton(
		panel,
		"SporesTab",
		"SPORES",
		"Lime",
		size(380, 12),
		size(100, 42),
		21,
		function()
			setTab("spores")
		end
	)
	moldsTab = plateButton(
		panel,
		"MoldsTab",
		"MOLDS",
		"Blue",
		size(488, 14),
		size(90, 38),
		21,
		function()
			setTab("molds")
		end
	)
	sporesTab.ZIndex, moldsTab.ZIndex = 3, 3

	-- Spores tab.
	local equippedLabel =
		left(Ui.text(sporePage, "EquippedLabel", "", size(14, 78), size(300, 18), 23))
	local equipped = Ui.layer(sporePage, "Equipped", size(14, 98), size(466, 80))
	local _, powerLabel = chip(sporePage, "Power", "", "Rainbow", size(488, 74), size(158, 24), 18)
	StudMotion.gleam(powerLabel, 2.4)
	local equipBest = plateButton(
		sporePage,
		"EquipBest",
		"EQUIP BEST",
		"Lime",
		size(488, 106),
		size(158, 40),
		21,
		function()
			Net.send("EquipBest")
		end
	)
	-- Fusing happens only at the Fuse Station in the hub (no button here).
	local fillSlots = plateButton(
		sporePage,
		"FillSlots",
		"FILL SLOTS",
		"Gold",
		size(488, 152),
		size(158, 40),
		21,
		function()
			Net.send("BuyProduct", "slotFill")
		end
	)
	local fillPrice, fillPriceLabel =
		chip(sporePage, "FillPrice", "", "Lime", size(609, 134), size(50, 20), 13, -14)
	StudMotion.wiggle(fillPrice, 6)
	left(Ui.text(sporePage, "OwnedLabel", "OWNED", size(14, 188), size(92, 18), 23))
	left(Ui.text(sporePage, "OwnedHint", "TAP A SPORE TO EQUIP", size(110, 192), size(300, 12), 13)).TextColor3 =
		color.muted
	local owned = Ui.list(sporePage, size(14, 208), size(632, 110))
	do
		owned.ScrollingDirection = Enum.ScrollingDirection.X
		owned.AutomaticCanvasSize = Enum.AutomaticSize.X
		local layout = owned:FindFirstChildOfClass("UIListLayout")
		if layout then
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.Padding = UDim.new(0, 8)
		end
		local inset = Instance.new("UIPadding")
		inset.PaddingLeft = UDim.new(0, 8)
		inset.PaddingRight = UDim.new(0, 8)
		inset.PaddingTop = UDim.new(0, 8)
		inset.Parent = owned
		Ui.well(owned, 14)
	end

	-- Molds tab (FigCraft "07b Molds tab"): the worn mold on a big card, ten molds per page.
	local wearingCard = Ui.layer(moldPage, "Wearing", size(14, 78), size(200, 238))
	StudStyle.plate(wearingCard, "Mold", { radius = 12 })
	Ui.text(wearingCard, "Caption", "WEARING", size(10, 10), size(180, 14), 16)
	StudMotion.rays(wearingCard, UDim2.fromOffset(100, 90), 170, white, 0.55, 1)
	local wearingPreview = Ui.layer(wearingCard, "Preview", size(40, 30), size(120, 120))
	wearingPreview.ZIndex = 2
	local wearingName = Ui.text(wearingCard, "Name", "", size(8, 156), size(184, 20), 21)
	local _, wearingMultiText =
		chip(wearingCard, "Multiplier", "", "Rainbow", size(30, 176), size(140, 24), 18)
	StudMotion.gleam(wearingMultiText, 2.4)
	left(Ui.text(wearingCard, "AuraLabel", "AURA", size(12, 210), size(46, 14), 14))
	local auraFill = StudStyle.bar(wearingCard, "Aura", size(62, 210), size(124, 14), "Lime")
	local ownedMoldsLabel =
		left(Ui.text(moldPage, "OwnedLabel", "", size(228, 80), size(180, 18), 23))
	left(Ui.text(moldPage, "Hint", "TAP A MOLD TO WEAR", size(420, 84), size(212, 12), 12)).TextColor3 =
		color.muted
	local moldGrid = Ui.layer(moldPage, "Grid", size(228, 100), size(404, 204))
	local moldPageIndex = 0
	local pageCount = math.max(1, math.ceil(#Balance.molds / moldsPerPage))
	local pager = Instance.new("TextButton")
	pager.Name = "Pager"
	pager.Text = ""
	pager.BackgroundTransparency = 1
	pager.Position, pager.Size = size(228, 310), size(404, 18)
	pager.Parent = moldPage
	local pagerLabel = Ui.text(pager, "Text", "", UDim2.new(), UDim2.fromScale(1, 1), 12)
	pagerLabel.TextColor3 = color.muted
	pager.Activated:Connect(function()
		moldPageIndex = (moldPageIndex + 1) % pageCount
		redraw()
	end)

	-- Fuse screen (FigCraft "08 Fuse"): a gold lane and a rainbow lane, ingredients > result > FUSE.
	local fusion = Ui.screen("ui_fuse", at(0.5, -320, 0.5, -165), size(640, 330))
	local fuseTitle = Ui.heading(fusion, "FUSE SPORES", function()
		fusion.Visible = false
	end)
	fuseTitle.Position, fuseTitle.Size = size(0, 20), size(568, 26)
	local freeChip = chip(fusion, "Free", "FREE", "Lime", size(476, 23), size(70, 28), 21, 8)
	StudMotion.wiggle(freeChip, 6)
	local stationBadge = Ui.preview(fusion, "hub_fuse_station", size(-52, -43), size(96, 96))
	stationBadge.Rotation, stationBadge.ZIndex = 8, 4
	StudMotion.wiggle(stationBadge, 6)
	local laneTitles = { "SAME = 1 GOLD", "GOLD = 1 RAINBOW" }
	local laneColors = { Color3.fromHex("FFD23A"), Color3.fromHex("FF7BF2") }
	local lanes: { Frame } = {}
	for row = 1, 2 do
		local lane = Ui.layer(fusion, "Lane" .. row, size(12, 78 + (row - 1) * 126), size(616, 112))
		Ui.well(lane, 14)
		left(
			Ui.text(
				lane,
				"Title",
				`{GameConfig.hatch.fuseCost} {laneTitles[row]}`,
				size(12, 9),
				size(200, 12),
				18
			)
		).TextColor3 =
			laneColors[row]
		lanes[row] = Ui.layer(lane, "Dynamic", UDim2.new(), UDim2.fromScale(1, 1))
	end
	-- Which spore to fuse: arrows on the gold lane's title row.
	local selectedSpore: string?
	local fusable: { string } = {}
	local function cycle(step: number)
		if #fusable == 0 then
			return
		end
		local index = table.find(fusable, selectedSpore or "") or 1
		selectedSpore = fusable[(index - 1 + step) % #fusable + 1]
		redraw()
	end
	local picker = Ui.layer(fusion, "Picker", size(222, 82), size(150, 22))
	plateButton(picker, "Previous", "<", "Blue", size(0, 0), size(24, 22), 14, function()
		cycle(-1)
	end)
	local pickerName = Ui.text(picker, "Name", "", size(28, 3), size(94, 14), 12)
	plateButton(picker, "Next", ">", "Blue", size(126, 0), size(24, 22), 14, function()
		cycle(1)
	end)

	local function inventoryKey(state: any): string
		local values = {
			tostring(state.slots),
			tostring(state.ownedMolds and #state.ownedMolds),
			state.equippedMold,
			tostring(state.vip),
			tostring(moldPageIndex),
			tostring(selectedSpore),
		}
		-- Mold cards grey out what the player cannot afford, so redraw when that count moves.
		local affordable = 0
		for _, mold in Balance.molds do
			if
				state.coins
				>= Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
			then
				affordable += 1
			end
		end
		table.insert(values, tostring(affordable))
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

	local function renderLane(
		row: number,
		state: any,
		id: string,
		countEquipped: { [string]: number }
	)
		local lane = lanes[row]
		lane:ClearAllChildren()
		local spore = sporesById[id]
		local variant: Strength.Variant = if row == 1 then "normal" else "gold"
		local target: Strength.Variant = if row == 1 then "gold" else "rainbow"
		local have = state.spores[id] or {}
		local cost = GameConfig.hatch.fuseCost
		local free = math.max(0, (have[variant] or 0) - (countEquipped[assetId(id, variant)] or 0))
		local ready = free >= cost
		local step = math.min(62, math.floor(310 / cost))
		local plateSize = step - 6
		for index = 1, cost do
			local x = 12 + (index - 1) * step
			local slot =
				Ui.layer(lane, "Ingredient" .. index, size(x, 30), size(plateSize, plateSize))
			if index <= free then
				StudStyle.plate(slot, cardVariant(spore.rarity, variant), { radius = 8 })
				Ui.preview(
					slot,
					assetId(id, variant),
					size(4, 2),
					size(plateSize - 8, plateSize - 8)
				)
			else
				dashed(slot, plateSize, plateSize, Color3.fromHex("5A5A5A"))
			end
		end
		Ui.text(lane, "Arrow", ">>", size(326, 44), size(47, 24), 42).TextColor3 = if ready
			then Color3.fromHex("6BFF2F")
			else Color3.fromHex("3A3A3A")
		if ready then
			StudMotion.rays(lane, UDim2.fromOffset(436, 54), 140, Color3.fromHex("FFE27A"), 0.5, 1)
			Ui.text(
				lane,
				"Ready",
				`{cost}/{cost}`,
				size(12 + (cost - 1) * step, 90),
				size(plateSize, 12),
				16
			).TextColor3 =
				Color3.fromHex("B6FF6E")
		end
		local output = Ui.layer(lane, "Output", size(396, 14), size(80, 80))
		output.ZIndex = 2
		StudStyle.plate(output, if target == "gold" then "Gold" else "Rainbow", { radius = 10 })
		local result = Ui.preview(output, assetId(id, target), size(6, 2), size(68, 68))
		result.ImageTransparency = if ready then 0 else 0.4
		if ready then
			StudMotion.spring(result)
		end
		local multiplier = Strength.variantMultiplier(target, Balance.params)
		Ui.text(lane, "Power", `x{multiplier} POWER`, size(386, 96), size(100, 12), 14)
		plateButton(
			lane,
			"Fuse",
			if ready then "FUSE" else `{free}/{cost}`,
			if ready then "Lime" else "Disabled",
			size(494, 30),
			size(110, 52),
			39,
			function()
				if ready then
					Net.send("FuseSpore", id, variant)
				end
			end
		)
	end

	local function renderFusion(state: any, countEquipped: { [string]: number })
		fusable = {}
		for _, spore in Balance.spores do
			local have = state.spores[spore.id]
			if have and (have.normal or 0) + (have.gold or 0) > 0 then
				table.insert(fusable, spore.id)
			end
		end
		if not (selectedSpore and table.find(fusable, selectedSpore)) then
			selectedSpore = fusable[1]
		end
		picker.Visible = #fusable > 1
		local id = selectedSpore
		if not id then
			lanes[1]:ClearAllChildren()
			lanes[2]:ClearAllChildren()
			Ui.text(
				lanes[1],
				"Empty",
				"HATCH AN EGG TO COLLECT SPORES",
				size(12, 40),
				size(592, 40),
				18
			)
			return
		end
		pickerName.Text = string.upper(sporesById[id].name)
		renderLane(1, state, id, countEquipped)
		renderLane(2, state, id, countEquipped)
	end

	local function renderEquipped(state: any)
		equipped:ClearAllChildren()
		for i = 1, state.slotCap do
			local entry = state.equippedSpores[i]
			local spore = entry and sporesById[entry.id]
			local position = size((i - 1) * 78, 0)
			if spore then
				local slot = plateButton(
					equipped,
					"Equipped" .. i,
					"",
					cardVariant(spore.rarity, entry.variant),
					position,
					size(70, 70),
					21,
					function()
						Net.send("UnequipSpore", entry.id, entry.variant)
					end
				)
				Ui.preview(slot, assetId(entry.id, entry.variant), size(6, 3), size(58, 58))
				if entry.variant ~= "normal" then
					chip(
						slot,
						"Variant",
						`x{Strength.variantMultiplier(entry.variant, Balance.params)}`,
						if entry.variant == "rainbow" then "Rainbow" else "Gold",
						size(44, -10),
						size(36, 18),
						14,
						-10
					)
				end
			elseif i <= state.slots then
				local slot = Ui.layer(equipped, "Empty" .. i, position, size(70, 70))
				slot.BackgroundTransparency = 0
				slot.BackgroundColor3 = Color3.fromHex("141414")
				StudStyle.corner(slot, 10)
				dashed(slot, 70, 70, Color3.fromHex("6BFF2F"))
				local plus = Ui.text(slot, "Plus", "+", size(0, 4), size(70, 58), 53)
				plus.TextColor3 = Color3.fromHex("6BFF2F")
				pulse(plus)
			else
				local slot = Ui.layer(equipped, "Locked" .. i, position, size(70, 70))
				StudStyle.plate(slot, "Disabled", { radius = 10 })
				Ui.text(slot, "Caption", "LOCK", size(4, 0), size(62, 62), 18)
			end
		end
	end

	local function renderOwned(state: any, countEquipped: { [string]: number })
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
				local card = plateButton(
					owned,
					spore.id .. "_" .. variant,
					"",
					cardVariant(spore.rarity, variant),
					UDim2.new(),
					size(84, 94),
					21,
					function()
						if equippedCopies < count then
							Net.send("EquipSpore", spore.id, variant)
						else
							Net.send("UnequipSpore", spore.id, variant)
						end
					end
				)
				card.LayoutOrder = order
				Ui.preview(card, assetId(spore.id, variant), size(10, 4), size(64, 64))
				if equippedCopies > 0 then
					chip(card, "On", "ON", "Lime", size(4, -6), size(30, 18), 13)
				end
				if count > 1 then
					chip(card, "Count", `x{count}`, "Gold", size(46, -6), size(34, 18), 13)
				end
				Ui.text(card, "Power", power(spore.rarity, variant), size(2, 68), size(80, 18), 16)
			end
		end
		if order == 0 then
			Ui.text(
				owned,
				"Empty",
				"NO SPORES YET. HATCH AN EGG IN THE HUB.",
				UDim2.new(),
				size(600, 94),
				18
			)
		end
	end

	local function renderMolds(state: any)
		local ownedMolds = {}
		for _, id in state.ownedMolds do
			ownedMolds[id] = true
		end
		ownedMoldsLabel.Text = `OWNED {#state.ownedMolds}/{#Balance.molds}`
		local wornTier = Aura.tier(state.equippedMold)
		local worn = Balance.molds[wornTier]
		wearingPreview:ClearAllChildren()
		moldBadge:ClearAllChildren()
		if worn then
			Ui.preview(wearingPreview, worn.id, UDim2.new(), UDim2.fromScale(1, 1))
			Ui.preview(moldBadge, worn.id, UDim2.new(), UDim2.fromScale(1, 1))
			wearingName.Text = string.upper(worn.name) .. " MOLD"
			wearingMultiText.Text = `x{Ui.short(worn.multiplier)} MULTI`
		end
		auraFill.Size = UDim2.fromScale(Aura.radius(wornTier) / Aura.radius(#Balance.molds), 1)

		moldGrid:ClearAllChildren()
		local first = moldPageIndex * moldsPerPage + 1
		local last = math.min(first + moldsPerPage - 1, #Balance.molds)
		local arrow = if moldPageIndex + 1 < pageCount then ">>" else "<<"
		pagerLabel.Text = `{first}-{last} OF {#Balance.molds}  {arrow}`
		pager.Visible = pageCount > 1
		for index = first, last do
			local mold = Balance.molds[index]
			local k = index - first
			local wearing = state.equippedMold == mold.id
			local isOwned = ownedMolds[mold.id] == true
			local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
			local affordable = isOwned or state.coins >= price
			local cell = plateButton(
				moldGrid,
				mold.id,
				"",
				if wearing
					then "Gold"
					elseif isOwned then "Lime"
					elseif affordable then "Blue"
					else "Disabled",
				size((k % 5) * 82, (k // 5) * 106),
				size(76, 98),
				18,
				function()
					if wearing or not affordable then
						return
					end
					Net.send(if isOwned then "EquipMold" else "BuyMold", mold.id)
				end
			)
			local preview = Ui.preview(cell, mold.id, size(10, 6), size(56, 56))
			if isOwned then
				Ui.text(
					cell,
					"Multiplier",
					`x{Ui.short(mold.multiplier)}`,
					size(2, 66),
					size(72, 18),
					18
				)
			else
				preview.ImageTransparency = if affordable then 0.15 else 0.5
				Ui.text(
					cell,
					"Multiplier",
					`x{Ui.short(mold.multiplier)}`,
					size(2, 56),
					size(72, 12),
					12
				)
				Ui.text(cell, "Price", Ui.short(price), size(2, 70), size(72, 16), 16).TextColor3 = if affordable
					then Color3.fromHex("FFE27A")
					else Color3.fromHex("FF8A8A")
			end
			if wearing then
				local on = Ui.layer(cell, "On", size(46, -8), size(38, 18))
				on.Rotation, on.ZIndex = -10, 4
				on.BackgroundTransparency = 0
				on.BackgroundColor3 = white
				StudStyle.corner(on, 5)
				StudStyle.stroke(on, black, 3)
				local label = Ui.text(on, "Text", "ON", UDim2.new(), at(1, 0, 1, 0), 14)
				label.TextColor3 = Color3.fromHex("FF8F1F")
				label.ZIndex = 5
			end
		end
	end

	render = function(state: any)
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
			renderFusion(state, countEquipped)
			return
		end
		powerLabel.Text = `POWER {percent(state.sporePower)}`
		equippedLabel.Text = `EQUIPPED {#state.equippedSpores}/{state.slots}`
		fillSlots.Visible = state.missingSlots > 0
		local slotProduct = Monetization.slotFill[state.missingSlots]
		fillPrice.Visible = fillSlots.Visible and slotProduct ~= nil
		fillPriceLabel.Text = if slotProduct then `R${slotProduct.price}` else ""
		equipBest.Interactable = next(state.spores) ~= nil
		renderEquipped(state)
		renderOwned(state, countEquipped)
		renderMolds(state)
	end

	HudController.registerScreen("inventory", function()
		panel.Visible = true
		setTab("spores")
		redraw()
		Ui.pop(panel)
	end, panel)
	HudController.registerScreen("ui_fuse", function()
		fusion.Visible = true
		redraw()
		Ui.pop(fusion)
	end, fusion)
	ClientState.onChange(function(state)
		updateShopTags(state)
		render(state)
	end)
end

return InventoryController
