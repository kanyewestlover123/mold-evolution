--!strict
-- HatchController: the egg screen (1x, 3x and auto-hatch buttons), hatch
-- results, and the Legendary+ reveal. Rolls happen on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)

local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local HatchController = {}

local panel: GuiObject
local results: TextLabel
local buttons: Frame
local eggIndex = 1
local autoOn = false
local preview: ViewportFrame?
local previewEgg: number?
local odds: Frame
local at, size = UDim2.new, UDim2.fromOffset

local function renderEgg()
	if previewEgg == eggIndex then
		return
	end
	previewEgg = eggIndex
	if preview then
		preview:Destroy()
	end
	odds:ClearAllChildren()
	local egg = Balance.eggs[eggIndex]
	preview = Ui.preview(panel, egg.id, size(18, 62), size(156, 148))
	Ui.text(panel, "Price", `{Ui.short(egg.price)} COINS`, size(18, 210), size(156, 27), 20).TextColor3 =
		Ui.colors.yellow
	local column = 0
	for _, rarity in Balance.rarities do
		local chance = (egg.odds :: { [string]: number })[rarity.name]
		if chance then
			local tile = Instance.new("Frame")
			tile.Name = rarity.name
			tile.Position = size(column * 79 + 3, 6)
			tile.Size = size(72, 77)
			Ui.card(tile, Ui.rarity(rarity.name))
			Ui.text(tile, "Chance", `{math.round(chance * 100)}%`, size(1, 3), size(70, 40), 25).TextColor3 =
				Ui.rarity(rarity.name)
			Ui.text(tile, "Rarity", rarity.name, size(3, 42), size(66, 23), 15)
			tile.Parent = odds
			column += 1
		end
	end
end

local function renderButtons()
	for _, c in buttons:GetChildren() do
		c:Destroy()
	end
	local s = ClientState.data
	renderEgg()
	Ui.text(panel, "Title", `EGG {eggIndex}`, size(20, 12), size(500, 34), 29)
	Ui.button(buttons, "One", "Hatch 1", UDim2.fromScale(0, 0), UDim2.fromScale(0.32, 1), function()
		Net.send("Hatch", eggIndex, 1)
	end, Ui.colors.green)
	local m = GameConfig.hatch.multiCount
	Ui.button(
		buttons,
		"Multi",
		if s and s.hatch3x then `Hatch {m}` else `Hatch {m} (pass)`,
		UDim2.fromScale(0.34, 0),
		UDim2.fromScale(0.32, 1),
		function()
			if s and s.hatch3x then
				Net.send("Hatch", eggIndex, m)
			else
				Net.send("BuyProduct", "hatch3x")
			end
		end,
		Ui.colors.blue
	)
	Ui.button(
		buttons,
		"Auto",
		if autoOn then "Auto: ON" elseif s and s.autoHatch then "Auto: off" else "Auto (pass)",
		UDim2.fromScale(0.68, 0),
		UDim2.fromScale(0.32, 1),
		function()
			if s and s.autoHatch then
				autoOn = not autoOn
				Net.send("SetAutoHatch", if autoOn then eggIndex else nil)
				renderButtons()
			else
				Net.send("BuyProduct", "autoHatch")
			end
		end,
		Ui.colors.orange
	)
end

local currentReveal: Frame?
local function reveal(rarity: string, name: string, sporeId: string)
	if currentReveal then
		currentReveal:Destroy()
	end
	local id = if rarity == "Secret" then "ui_reveal_secret" else "ui_reveal_legendary"
	local o = Ui.panel(id, at(0.5, -210, 0.5, -118), size(420, 236))
	o.ZIndex = 20
	currentReveal = o
	Ui.text(o, "Rarity", string.upper(rarity) .. "!", size(10, 8), size(400, 42), 35)
	Ui.preview(o, sporeId, size(139, 51), size(142, 135))
	Ui.text(o, "Spore", name, size(10, 185), size(400, 40), 27)
	Ui.pop(o)
	Assets.playSound("sfx_reveal_rare")
	task.delay(2.5, function()
		if currentReveal == o then
			currentReveal = nil
			o:Destroy()
		end
	end)
end

function HatchController.start()
	panel = Ui.screen("ui_egg_hatch", at(0.5, -310, 0.5, -160), size(620, 320))
	panel.Visible = false
	Ui.text(panel, "OddsTitle", "WHAT'S INSIDE", size(190, 70), size(400, 26), 20)
	odds = Instance.new("Frame")
	odds.Name = "Odds"
	odds.BackgroundTransparency = 1
	odds.Position = size(190, 101)
	odds.Size = size(400, 89)
	odds.Parent = panel
	buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.Position = size(186, 208)
	buttons.Size = size(414, 43)
	buttons.Parent = panel
	results = Ui.text(panel, "Results", "", size(18, 258), size(584, 55), 17)
	Ui.button(panel, "Close", "X", size(574, 11), size(35, 40), function()
		panel.Visible = false
	end)

	HudController.registerScreen("ui_egg_hatch", function()
		panel.Visible = true
		results.Text = ""
		renderButtons()
		Ui.pop(panel)
	end, panel)
	ClientState.onChange(function()
		if panel.Visible then
			renderButtons()
		end
	end)

	-- The server says when auto-hatch really runs or stops (out of coins,
	-- walked away), so the button never shows a stale "ON".
	local auto = Net.client("AutoHatch")
	if auto then
		auto.OnClientEvent:Connect(function(egg: number?)
			autoOn = egg ~= nil
			if panel.Visible then
				renderButtons()
			end
		end)
	end

	local hatched = Net.client("Hatched")
	if hatched then
		hatched.OnClientEvent:Connect(function(list: { any })
			local lines = {}
			for _, r in list do
				table.insert(lines, `{r.name} [{r.rarity}]`)
				if r.reveal then
					reveal(r.rarity, r.name, r.id)
				end
			end
			results.Text = table.concat(lines, "\n")
		end)
	end
end

--- Called by the prompt hook with the egg the player is at.
function HatchController.setEgg(i: number)
	if Balance.eggs[i] then
		eggIndex = i
	end
end

return HatchController
