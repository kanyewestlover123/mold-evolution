--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HatchAnimation = require(script.Parent.Parent.HatchAnimation)
local HudController = require(script.Parent.HudController)
local StudMotion = require(script.Parent.Parent.StudMotion)
local StudStyle = require(Shared.StudStyle)

local HatchController = {}
local eggIndex = 1
local activeAutoEgg: number?
local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

local function left(label: TextLabel): TextLabel
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

-- Card colour per egg (Egg 2 is the FigCraft frame's Rainbow).
local eggVariants = { "Lime", "Rainbow", "Purple" }
local rarityText: { [string]: Color3 } = {
	Common = Color3.fromHex("D8D8D8"),
	Uncommon = Color3.fromHex("8CFF5A"),
	Rare = Color3.fromHex("6FC3FF"),
	Epic = Color3.fromHex("FF8CF7"),
	Legendary = Color3.fromHex("FFD23A"),
	Mythic = Color3.fromHex("FF6B6B"),
	Secret = Color3.fromHex("FFF27A"),
}
-- Odds tiles grow toward the rarest (FigCraft "05 Egg Hatch").
local tileSizes = { 64, 64, 64, 80, 104 }
local percentSizes = { 20, 20, 20, 25, 30 }
local miniEggs = {
	{ 11, 12, 36, 12 },
	{ 155, 26, 30, -18 },
	{ 3, 128, 32, 25 },
	{ 162, 130, 34, -8 },
	{ 81, -1, 28, 30 },
}

local function passTag(parent: Instance, pos: UDim2): Frame
	local frame = Ui.layer(parent, "PassTag", pos, size(46, 20))
	frame.Rotation, frame.ZIndex = -14, 4
	StudStyle.plate(frame, "Lime", { radius = 6, stroke = 3, studs = false, lip = 3 })
	Ui.text(frame, "Text", "PASS", size(2, 0), at(1, -4, 1, -3), 14).ZIndex = 5
	return frame
end

function HatchController.start()
	local screen = Ui.screen("ui_egg_hatch", at(0.5, -320, 0.5, -165), size(640, 330))
	local title = Ui.heading(screen, "EGG 1", function()
		screen.Visible = false
	end)
	title.Position, title.Size = size(0, 20), size(568, 26)
	local badge = Ui.layer(screen, "Badge", size(-52, -43), size(96, 96))
	badge.Rotation, badge.ZIndex = 8, 4
	StudMotion.wiggle(badge, 6)

	-- Featured card: the egg on spinning rays, faint mini eggs around it, the price plate.
	local card = Ui.layer(screen, "EggCard", size(12, 78), size(196, 222))
	local cardArt = Ui.layer(card, "Art", UDim2.new(), UDim2.fromScale(1, 1))
	cardArt.ZIndex = 2
	local pricePlate = Ui.layer(card, "PricePlate", size(12, 168), size(172, 44))
	pricePlate.ZIndex = 3
	StudStyle.plate(pricePlate, "Gold", { radius = 10 })
	local coin = Ui.icon(pricePlate, "coin", "", size(10, 2), size(36, 36))
	coin.ZIndex = 4
	local price = Ui.text(pricePlate, "Price", "", size(48, 0), size(116, 39), 39)
	price.ZIndex = 4

	left(Ui.text(screen, "OddsTitle", "WHAT'S INSIDE", size(222, 80), size(300, 16), 25))
	local odds = Ui.layer(screen, "Odds", UDim2.new(), UDim2.fromScale(1, 1))
	local note = left(
		Ui.text(screen, "Note", "LEGENDARY+ GETS A BIG REVEAL", size(222, 232), size(320, 12), 13)
	)
	note.TextColor3 = Color3.fromHex("FFD23A")

	local one = Ui.button(screen, "One", "HATCH 1", size(222, 252), size(128, 54), function()
		Net.send("Hatch", eggIndex, 1)
	end, color.green, 30)
	local multiCount = GameConfig.hatch.multiCount
	local multi = Ui.button(screen, "Multi", "", size(362, 252), size(128, 54), function()
		local state = ClientState.data
		if state and state.hatch3x then
			Net.send("Hatch", eggIndex, multiCount)
		else
			Net.send("BuyProduct", "hatch3x")
		end
	end, color.blue, 30)
	local auto = Ui.button(screen, "Auto", "", size(502, 252), size(128, 54), function()
		local state = ClientState.data
		if state and state.autoHatch then
			Net.send("SetAutoHatch", if activeAutoEgg == eggIndex then nil else eggIndex)
		else
			Net.send("BuyProduct", "autoHatch")
		end
	end, color.pink, 30)
	auto:SetAttribute("BaseVariant", "Magenta")
	local multiPass = passTag(screen, size(455, 237))
	local autoPass = passTag(screen, size(595, 237))
	StudMotion.wiggle(multiPass, 6)
	StudMotion.wiggle(autoPass, 6)
	local resultLine = left(Ui.text(screen, "LastResult", "", size(222, 312), size(400, 12), 14))
	resultLine.TextColor3 = Color3.fromHex("BDE7FF")

	local previewEgg: number?
	local function render()
		local state = ClientState.data
		local egg = Balance.eggs[eggIndex]
		one.Interactable = state ~= nil and state.coins >= egg.price
		one.Text = if state and state.coins < egg.price then "NEED COINS" else "HATCH 1"
		multi.Text = `HATCH {multiCount}`
		multiPass.Visible = not (state and state.hatch3x)
		multi.Interactable = state ~= nil
			and (not state.hatch3x or state.coins >= egg.price * multiCount)
		auto.Text = if activeAutoEgg == eggIndex then "STOP" else "AUTO"
		autoPass.Visible = not (state and state.autoHatch)
		if previewEgg == eggIndex then
			return
		end
		previewEgg = eggIndex
		title.Text = `EGG {eggIndex}`
		price.Text = Ui.short(egg.price)
		badge:ClearAllChildren()
		Ui.preview(badge, egg.id, UDim2.new(), UDim2.fromScale(1, 1))
		StudStyle.plate(card, eggVariants[eggIndex] or "Rainbow", { radius = 12 })
		cardArt:ClearAllChildren()
		for _, mini in miniEggs do
			local ghost =
				Ui.preview(cardArt, egg.id, size(mini[1], mini[2]), size(mini[3], mini[3]))
			ghost.Rotation, ghost.ImageTransparency = mini[4], 0.6
		end
		StudMotion.rays(cardArt, UDim2.fromOffset(98, 88), 180, Color3.new(1, 1, 1), 0.55, 2)
		local eggArt = Ui.preview(cardArt, egg.id, size(28, 12), size(140, 150))
		eggArt.ZIndex = 3
		StudMotion.spring(eggArt)

		odds:ClearAllChildren()
		local column = 0
		local x = 222
		for _, rarity in Balance.rarities do
			local chance = (egg.odds :: { [string]: number })[rarity.name]
			if not chance then
				continue
			end
			column += 1
			local tile = tileSizes[column] or 64
			local top = 214 - tile
			local plate = Ui.layer(odds, rarity.name, size(x, top), size(tile, tile))
			StudStyle.plate(
				plate,
				if rarity.name == "Secret" then "Rainbow" else Ui.rarityVariant(rarity.name),
				{ radius = 10 }
			)
			if column == #tileSizes then
				local clip = Ui.layer(plate, "RaysClip", size(3, 3), at(1, -6, 1, -9))
				clip.ClipsDescendants = true
				StudMotion.rays(
					clip,
					UDim2.fromScale(0.5, 0.5),
					tile * 1.6,
					Color3.new(1, 1, 1),
					0.5,
					1
				)
			end
			for _, spore in Balance.spores do
				if spore.rarity == rarity.name then
					local inset = if tile >= 100 then 8 else 6
					local art = Ui.preview(
						plate,
						spore.id,
						size(inset, 4),
						size(tile - 2 * inset, tile - 2 * inset)
					)
					art.ZIndex = 2
					break
				end
			end
			local textSize = percentSizes[column] or 20
			local pct = left(
				Ui.text(
					odds,
					"Chance" .. column,
					`{Ui.short(chance * 100)}%`,
					size(x + 2, top - 8),
					size(tile, textSize),
					textSize
				)
			)
			pct.ZIndex = 4
			if column == #tileSizes then
				pct.TextColor3 = Color3.fromHex("FFE27A")
			end
			local label = Ui.text(
				odds,
				"Rarity" .. column,
				string.upper(rarity.name),
				size(x + tile / 2 - 50, 220),
				size(100, 10),
				12
			)
			label.TextColor3 = rarityText[rarity.name] or color.text
			x += tile + 8
		end
	end

	HudController.registerScreen("ui_egg_hatch", function()
		resultLine.Text = ""
		screen.Visible = true
		render()
		Ui.pop(screen)
	end, screen)
	ClientState.onChange(function()
		if screen.Visible then
			render()
		end
	end)
	local autoEvent = Net.client("AutoHatch")
	if autoEvent then
		autoEvent.OnClientEvent:Connect(function(egg: number?)
			activeAutoEgg = egg
			if screen.Visible then
				render()
			end
		end)
	end
	local hatchEvent = Net.client("Hatched")
	if hatchEvent then
		hatchEvent.OnClientEvent:Connect(
			function(results: { HatchAnimation.Result }, fromEgg: number?, gift: number?)
				local names = {}
				for _, result in results do
					table.insert(names, string.upper(`{result.name} ({result.rarity})`))
				end
				resultLine.Text = "LAST HATCH: " .. table.concat(names, ", ")
				local origin = fromEgg or activeAutoEgg or eggIndex
				local stopAuto = if activeAutoEgg == origin and not gift
					then function()
						Net.send("SetAutoHatch", nil)
					end
					else nil
				HatchAnimation.enqueue(origin, results, stopAuto, gift)
			end
		)
	end
end

function HatchController.setEgg(index: number)
	if Balance.eggs[index] then
		eggIndex = index
	end
end

return HatchController
