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

local function renderButtons()
	for _, c in buttons:GetChildren() do
		c:Destroy()
	end
	local s = ClientState.data
	local egg = Balance.eggs[eggIndex]
	Ui.text(
		panel,
		"Title",
		`Egg {eggIndex}  ({Ui.short(egg.price)} coins)`,
		UDim2.fromOffset(0, 14),
		UDim2.new(1, 0, 0, 26)
	)
	Ui.button(buttons, "One", "Hatch 1", UDim2.fromScale(0, 0), UDim2.fromScale(0.32, 1), function()
		Net.send("Hatch", eggIndex, 1)
	end)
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
		end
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
		end
	)
end

local function reveal(rarity: string, name: string)
	local id = if rarity == "Secret" then "ui_reveal_secret" else "ui_reveal_legendary"
	local o = Ui.panel(id, UDim2.new(0.5, -220, 0.3, 0), UDim2.fromOffset(440, 120))
	Ui.text(o, "Value", `{rarity}!\n{name}`, UDim2.fromScale(0, 0.15), UDim2.fromScale(1, 0.8))
	Assets.playSound("sfx_reveal_rare")
	task.delay(2.5, function()
		o:Destroy()
	end)
end

function HatchController.start()
	panel = Ui.screen("ui_egg_hatch", UDim2.new(1, -330, 0.5, -110), UDim2.fromOffset(320, 220))
	panel.Visible = false
	buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.Position = UDim2.fromOffset(6, 46)
	buttons.Size = UDim2.new(1, -12, 0, 36)
	buttons.Parent = panel
	results = Ui.text(panel, "Results", "", UDim2.fromOffset(6, 90), UDim2.new(1, -12, 1, -96))
	results.TextYAlignment = Enum.TextYAlignment.Top
	Ui.button(panel, "Close", "X", UDim2.new(1, -30, 0, 2), UDim2.fromOffset(28, 28), function()
		panel.Visible = false
	end)

	HudController.registerScreen("ui_egg_hatch", function()
		panel.Visible = true
		renderButtons()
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
					reveal(r.rarity, r.name)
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
