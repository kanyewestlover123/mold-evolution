--!strict
-- StoreController: the Robux store screen. Prices shown come from
-- Config/Monetization (placeholders). Buttons send intent; the server picks
-- the product and prompts it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Monetization = require(Shared.Config.Monetization)

local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local StoreController = {}

local panel: GuiObject
local list: ScrollingFrame

local function price(p: number): string
	return if p > 0 then `R$ {p}` else "R$ ?"
end

local function render()
	local s = ClientState.data
	if not s or not panel.Visible then
		return
	end
	Ui.clearList(list)
	local items: { { string } } = {}
	local function add(label: string, kind: string, owned: boolean)
		table.insert(items, { label, kind, if owned then "1" else "" })
	end
	add(
		`VIP: x1.25 IS, coins, XP; +1 slot; mold discount; VIP altar  {price(
			Monetization.passes.vip.price
		)}`,
		"vip",
		s.vip
	)
	add(`3x hatch  {price(Monetization.passes.hatch3x.price)}`, "hatch3x", s.hatch3x)
	add(`Auto-hatch  {price(Monetization.passes.autoHatch.price)}`, "autoHatch", s.autoHatch)
	if s.missingSlots > 0 then
		add(
			`Fill spore slots to {s.slotCap} (+{s.missingSlots})  {price(
				Monetization.slotFill[s.missingSlots].price
			)}`,
			"slotFill",
			false
		)
	else
		add("Spore slots: all open", "slotFill", true)
	end
	local tStep = s.trainingBoostSteps + 1
	local nextT = Monetization.trainingBoost[tStep]
	add(
		if nextT
			then `Training boost {s.trainingBoost}x -> {s.trainingBoost + 1}x  {price(nextT.price)}`
			else "Training boost: max 6x",
		"trainingBoost",
		nextT == nil
	)
	local cStep = s.coinBoostSteps + 1
	local nextC = Monetization.coinBoost[cStep]
	add(
		if nextC
			then `Coin boost {s.coinBoost}x -> {s.coinBoost + 1}x  {price(nextC.price)}`
			else "Coin boost: max 6x",
		"coinBoost",
		nextC == nil
	)
	for i, it in items do
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, -8, 0, 40)
		f.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
		f.BorderSizePixel = 0
		f.LayoutOrder = i
		f.Parent = list
		local t = Ui.text(f, "Label", it[1], UDim2.fromOffset(6, 2), UDim2.new(0.72, -6, 1, -4))
		t.TextXAlignment = Enum.TextXAlignment.Left
		if it[3] == "" then
			local kind = it[2]
			Ui.button(
				f,
				"Buy",
				"Buy",
				UDim2.new(0.74, 0, 0, 5),
				UDim2.new(0.24, 0, 1, -10),
				function()
					Net.send("BuyProduct", kind)
				end
			)
		else
			Ui.text(f, "Owned", "Owned", UDim2.new(0.74, 0, 0, 5), UDim2.new(0.24, 0, 1, -10))
		end
	end
end

function StoreController.start()
	panel = Ui.screen("ui_store", UDim2.new(0.5, -240, 0.5, -170), UDim2.fromOffset(480, 340))
	panel.Visible = false
	Ui.text(
		panel,
		"Title",
		"Store (prices are placeholders)",
		UDim2.fromOffset(0, 14),
		UDim2.new(1, 0, 0, 26)
	)
	list = Ui.list(panel, UDim2.fromOffset(4, 46), UDim2.new(1, -8, 1, -50))
	Ui.button(panel, "Close", "X", UDim2.new(1, -30, 0, 2), UDim2.fromOffset(28, 28), function()
		panel.Visible = false
	end)
	HudController.registerScreen("store", function()
		panel.Visible = true
		render()
	end, panel)
	ClientState.onChange(function()
		render()
	end)
end

return StoreController
