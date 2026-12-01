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

local HatchController = {}
local eggIndex = 1
local activeAutoEgg: number?
local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

function HatchController.start()
	local screen = Ui.screen("ui_egg_hatch", at(0.5, -310, 0.5, -165), size(620, 330))
	local title = Ui.heading(screen, "EGG 1", function()
		screen.Visible = false
	end)
	local eggArt = Ui.layer(screen, "EggArt", size(18, 72), size(153, 148))
	eggArt.BackgroundTransparency = 0
	Ui.block(eggArt, color.well, false)
	Ui.icon(screen, "coin", "●", size(21, 226), size(31, 35), color.yellow, 29)
	local price = Ui.text(screen, "Price", "", size(54, 225), size(118, 35), 26)
	price.TextColor3 = color.yellow
	price.TextXAlignment = Enum.TextXAlignment.Left
	local oddsTitle =
		Ui.text(screen, "OddsTitle", "WHAT'S INSIDE", size(191, 71), size(392, 26), 21)
	oddsTitle.TextXAlignment = Enum.TextXAlignment.Left
	local odds = Ui.layer(screen, "Odds", size(191, 105), size(409, 99))
	local note = Ui.text(
		screen,
		"Note",
		"Legendary and higher get a special reveal.",
		size(191, 206),
		size(409, 24),
		15,
		true
	)
	note.TextColor3 = color.muted
	note.TextXAlignment = Enum.TextXAlignment.Left

	local one = Ui.button(screen, "One", "HATCH 1", size(191, 241), size(129, 54), function()
		Net.send("Hatch", eggIndex, 1)
	end, color.green)
	local multiCount = GameConfig.hatch.multiCount
	local multi = Ui.button(screen, "Multi", "", size(331, 241), size(129, 54), function()
		local state = ClientState.data
		if state and state.hatch3x then
			Net.send("Hatch", eggIndex, multiCount)
		else
			Net.send("BuyProduct", "hatch3x")
		end
	end, color.blue, 17)
	local auto = Ui.button(screen, "Auto", "", size(471, 241), size(129, 54), function()
		local state = ClientState.data
		if state and state.autoHatch then
			Net.send("SetAutoHatch", if activeAutoEgg == eggIndex then nil else eggIndex)
		else
			Net.send("BuyProduct", "autoHatch")
		end
	end, color.orange, 17)
	local resultLine = Ui.text(screen, "LastResult", "", size(19, 300), size(580, 21), 14, true)
	resultLine.TextColor3 = color.muted

	local previewEgg: number?
	local function render()
		local state = ClientState.data
		local egg = Balance.eggs[eggIndex]
		one.Interactable = state ~= nil and state.coins >= egg.price
		one.Text = if state and state.coins < egg.price then "NEED COINS" else "HATCH 1"
		multi.Text = if state and state.hatch3x
			then `HATCH {multiCount}`
			else `HATCH {multiCount} · PASS`
		multi.Interactable = state ~= nil
			and (not state.hatch3x or state.coins >= egg.price * multiCount)
		auto.Text = if activeAutoEgg == eggIndex
			then "STOP AUTO"
			elseif state and state.autoHatch then "AUTO"
			else "AUTO · PASS"
		if previewEgg == eggIndex then
			return
		end
		previewEgg = eggIndex
		local old = eggArt:FindFirstChild("Preview")
		if old then
			old:Destroy()
		end
		odds:ClearAllChildren()
		Ui.preview(eggArt, egg.id, size(3, 2), size(147, 142))
		title.Text = `EGG {eggIndex}`
		price.Text = Ui.short(egg.price)
		local column = 0
		for _, rarity in Balance.rarities do
			local chance = (egg.odds :: { [string]: number })[rarity.name]
			if not chance then
				continue
			end
			local card = Ui.layer(odds, rarity.name, size(column * 83, 0), size(76, 94))
			card.BackgroundTransparency = 0
			Ui.block(card, Ui.rarity(rarity.name), true, 10)
			if rarity.name == "Secret" then
				Ui.stripes(card)
			end
			for _, spore in Balance.spores do
				if spore.rarity == rarity.name then
					Ui.preview(card, spore.id, size(12, 1), size(52, 48))
					break
				end
			end
			Ui.text(card, "Chance", `{Ui.short(chance * 100)}%`, size(1, 47), size(74, 22), 21)
			Ui.text(card, "Rarity", string.upper(rarity.name), size(3, 70), size(70, 16), 11)
			column += 1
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
			function(results: { HatchAnimation.Result }, fromEgg: number?)
				local names = {}
				for _, result in results do
					table.insert(names, result.name)
				end
				resultLine.Text = table.concat(names, "  ·  ")
				local origin = fromEgg or activeAutoEgg or eggIndex
				local stopAuto = if activeAutoEgg == origin
					then function()
						Net.send("SetAutoHatch", nil)
					end
					else nil
				HatchAnimation.enqueue(origin, results, stopAuto)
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
