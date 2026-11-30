--!strict
-- TeleportController: the Teleport menu. Lists zones 2-20 with their price in
-- coins. A zone is open once the zone before it has been cleared in any run;
-- paying starts a fresh run there, so players skip the zones they have
-- already beaten. Display only: the server checks the unlock and the coins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Core.Economy)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local TeleportController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset

local panel: Frame
local rows: ScrollingFrame
local fighting = false

local function render()
	local state = ClientState.data
	if not state or not panel.Visible then
		return
	end
	Ui.clearList(rows)
	local factor = GameConfig.teleport.priceFactor
	for i = 2, #Balance.zones do
		local zone = Balance.zones[i]
		local price = Economy.teleportPrice(i, Balance.zones, factor) :: number
		local ok, why =
			Economy.canTeleport(i, state.zonesCleared, state.coins, Balance.zones, factor)
		local locked = why == "locked"
		local tint = if locked then color.muted elseif ok then color.green else color.orange

		local row = Instance.new("Frame")
		row.Name = `Zone{i}`
		row.LayoutOrder = i
		row.Size = at(1, -6, 0, 62)
		Ui.card(row, tint)
		Ui.text(row, "Name", `Zone {i}: {zone.name}`, size(12, 5), at(1, -196, 0, 28), 22).TextXAlignment =
			Enum.TextXAlignment.Left
		local detail = Ui.text(
			row,
			"Detail",
			if locked
				then `Clear Zone {i - 1} to unlock`
				else `Recommended strength: {Ui.short(zone.recommendedIS)}`,
			size(12, 34),
			at(1, -196, 0, 22),
			15
		)
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.TextColor3 = if locked then color.muted else color.text

		local caption = if locked then "LOCKED" else `{Ui.short(price)} COINS`
		local go = Ui.button(row, "Go", caption, at(1, -180, 0, 9), size(170, 44), function()
			Net.send("TeleportZone", i)
			panel.Visible = false
		end, if ok and not fighting then color.green else color.well)
		go.Interactable = ok and not fighting
		row.Parent = rows
	end
end

function TeleportController.start()
	panel = Ui.screen("ui_teleport", at(0.5, -280, 0.5, -190), size(560, 380))
	panel.Visible = false
	Ui.text(panel, "Title", "TELEPORT", size(22, 12), size(460, 35), 29)
	Ui.button(panel, "Close", "X", size(0, 0), size(44, 44), function()
		panel.Visible = false
	end)
	local hint = Ui.text(
		panel,
		"Hint",
		"Skip the zones you have beaten. Pay coins to start a run at a later zone.",
		size(22, 64),
		size(516, 22),
		16
	)
	hint.TextColor3 = color.muted
	rows = Ui.list(panel, size(20, 94), at(1, -40, 1, -108))

	HudController.registerScreen("teleport", function()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end, panel)
	ClientState.onChange(render)

	local started = Net.client("FightStart")
	if started then
		started.OnClientEvent:Connect(function()
			fighting = true
			panel.Visible = false
		end)
	end
	local ended = Net.client("FightEnd")
	if ended then
		ended.OnClientEvent:Connect(function()
			fighting = false
			render()
		end)
	end
end

return TeleportController
