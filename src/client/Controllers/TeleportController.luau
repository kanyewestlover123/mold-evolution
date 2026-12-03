--!strict
-- TeleportController: the Teleport Station menu (hub station prompt or the HUD
-- TELEPORT tile). Lists Zones 2-20 with their price in coins. A zone opens once
-- the zone before it has been cleared in any run; paying starts a fresh run
-- there, so players skip the zones they have already beaten.
-- Display only: the server checks the unlock and the coins (TeleportZone).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Aura = require(Shared.Core.Aura)
local Economy = require(Shared.Core.Economy)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local Theme = require(script.Parent.Parent.Theme)
local StudMotion = require(script.Parent.Parent.StudMotion)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local TeleportController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset
local left = Enum.TextXAlignment.Left

type Row = {
	frame: Frame,
	detail: TextLabel,
	go: TextButton,
	variant: string?,
}

local player = Players.LocalPlayer
local panel: Frame
local coinsLabel: TextLabel
local rows: { [number]: Row } = {}

local function render()
	local state = ClientState.data
	if not state or not panel.Visible then
		return
	end
	local fighting = player:GetAttribute("ActiveZone") ~= nil
	local factor = GameConfig.teleport.priceFactor
	coinsLabel.Text = `YOU HAVE {Ui.short(state.coins)} COINS`
	for i, row in rows do
		local price = Economy.teleportPrice(i, Balance.zones, factor) :: number
		local ok, why =
			Economy.canTeleport(i, state.zonesCleared, state.coins, Balance.zones, factor)
		local locked = why == "locked"
		local variant = if locked then "Dark" else "Purple"
		if row.variant ~= variant then
			row.variant = variant
			Theme.setVariant(row.frame, variant)
		end
		row.detail.Text = if locked
			then `CLEAR ZONE {i - 1} TO UNLOCK`
			else `RECOMMENDED: {Ui.short(Aura.recommendedStrength(i))} STRENGTH, MOLD {Aura.recommendedTier(
				i
			)}`
		row.detail.TextColor3 = if locked then Color3.fromHex("A9A9A9") else color.text
		row.go.Text = if locked then "LOCKED" else `{Ui.short(price)} COINS`
		row.go:SetAttribute("BaseVariant", if ok then "Lime" else "Gold")
		row.go.Interactable = ok and not fighting
	end
end

local function buildRow(list: ScrollingFrame, i: number)
	local zone = Balance.zones[i]
	local frame = Instance.new("Frame")
	frame.Name = `Zone{i}`
	frame.LayoutOrder = i
	frame.Size = at(1, -10, 0, 54)
	Theme.plate(frame, "Dark", false, 10)
	local name = Ui.text(
		frame,
		"Name",
		`ZONE {i} - {string.upper(zone.name)}`,
		size(14, 7),
		at(1, -190, 0, 20),
		20
	)
	name.TextXAlignment = left
	local detail = Ui.text(frame, "Detail", "", size(14, 31), at(1, -190, 0, 13), 13)
	detail.TextXAlignment = left
	local go = Ui.button(frame, "Go", "", at(1, -168, 0, 6), size(158, 38), function()
		Net.send("TeleportZone", i)
		panel.Visible = false
	end, color.green, 17)
	frame.Parent = list
	rows[i] = { frame = frame, detail = detail, go = go }
end

function TeleportController.start()
	panel = Ui.screen("ui_teleport", at(0.5, -300, 0.5, -170), size(600, 340))
	local title = Ui.heading(panel, "TELEPORT", function()
		panel.Visible = false
	end)
	title.Position, title.Size = size(0, 20), size(528, 26)
	local badge = Ui.preview(panel, "hub_teleport_station", size(-52, -43), size(96, 96))
	badge.Rotation, badge.ZIndex = -8, 4
	StudMotion.wiggle(badge, 6)

	local hint =
		Ui.text(panel, "Hint", "SKIP THE ZONES YOU HAVE BEATEN", size(16, 76), size(330, 14), 15)
	hint.TextXAlignment = left
	hint.TextColor3 = Color3.fromHex("FFD23A")
	coinsLabel = Ui.text(panel, "Coins", "", size(354, 76), size(230, 14), 15)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local list = Ui.list(panel, size(12, 100), size(578, 228))
	for i = 2, #Balance.zones do
		buildRow(list, i)
	end

	local function open()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end
	-- "teleport" is the HUD tile, "ui_teleport" the hub station's prompt.
	HudController.registerScreen("teleport", open, panel)
	HudController.registerScreen("ui_teleport", open, panel)
	ClientState.onChange(render)
	player:GetAttributeChangedSignal("ActiveZone"):Connect(function()
		if player:GetAttribute("ActiveZone") ~= nil then
			panel.Visible = false
		end
		render()
	end)
end

return TeleportController
