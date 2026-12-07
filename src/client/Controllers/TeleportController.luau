--!strict
-- TeleportController: the Teleport Station menu (hub station prompt or the HUD
-- TELEPORT tile). A world switch at the top picks a world (D7). The selected
-- world's list starts with its hub (free travel, once the world is open), then
-- its zones with their price in coins (Zones 2-20, Zones 21-40). A zone opens
-- once the zone before it has been cleared in any run; paying starts a fresh run
-- there, so players skip the zones they have already beaten.
-- Display only: the server checks every unlock and the coins (TeleportZone,
-- TravelWorld).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Aura = require(Shared.Core.Aura)
local Economy = require(Shared.Core.Economy)
local Worlds = require(Shared.Core.Worlds)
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
local rows: { [number]: Row } = {} -- by zone
local hubRows: { [number]: Row } = {} -- by world
local tabs: { [number]: TextButton } = {}
local selectedWorld = 1

local function setVariant(row: Row, variant: string)
	if row.variant ~= variant then
		row.variant = variant
		Theme.setVariant(row.frame, variant)
	end
end

local function render()
	local state = ClientState.data
	if not state or not panel.Visible then
		return
	end
	local fighting = player:GetAttribute("ActiveZone") ~= nil
	local here = player:GetAttribute("World")
	local factor = GameConfig.teleport.priceFactor
	coinsLabel.Text = `YOU HAVE {Ui.short(state.coins)} COINS`

	for w, tab in tabs do
		local open = Worlds.unlocked(w, state.zonesCleared)
		tab:SetAttribute(
			"BaseVariant",
			if w == selectedWorld then "Lime" elseif open then "Blue" else "Dark"
		)
		-- A locked world's tab is Dark and its hub row says how to open it, so the
		-- tab shows the name only ("(LOCKED)" ran past the tab's edge).
		tab.Text = string.upper(Worlds.list[w].name)
	end

	for w, row in hubRows do
		row.frame.Visible = w == selectedWorld
		local open = Worlds.unlocked(w, state.zonesCleared)
		local isHere = here == w and not fighting
		setVariant(row, if open then "Purple" else "Dark")
		row.detail.Text = if not open
			then `CLEAR ZONE {Worlds.list[w - 1].lastZone} TO OPEN THIS WORLD`
			elseif isHere then "YOU ARE IN THIS HUB"
			else "FREE TRAVEL TO THIS WORLD'S HUB"
		row.detail.TextColor3 = if open then color.text else Color3.fromHex("A9A9A9")
		row.go.Text = if not open then "LOCKED" elseif isHere then "HERE" else "GO"
		row.go:SetAttribute("BaseVariant", if open and not isHere then "Lime" else "Gold")
		row.go.Interactable = open and not isHere and not fighting
	end

	for i, row in rows do
		row.frame.Visible = Worlds.ofZone(i) == selectedWorld
		local price = Economy.teleportPrice(i, Balance.zones, factor) :: number
		local ok, why =
			Economy.canTeleport(i, state.zonesCleared, state.coins, Balance.zones, factor)
		local locked = why == "locked"
		setVariant(row, if locked then "Dark" else "Purple")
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

local function rowFrame(name: string, order: number, title: string): (Frame, TextLabel)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.Size = at(1, -10, 0, 54)
	Theme.plate(frame, "Dark", false, 10)
	local label = Ui.text(frame, "Name", title, size(14, 7), at(1, -190, 0, 20), 20)
	label.TextXAlignment = left
	local detail = Ui.text(frame, "Detail", "", size(14, 31), at(1, -190, 0, 13), 13)
	detail.TextXAlignment = left
	return frame, detail
end

local function buildRow(list: ScrollingFrame, i: number)
	local zone = Balance.zones[i]
	local frame, detail = rowFrame(`Zone{i}`, i, `ZONE {i} - {string.upper(zone.name)}`)
	local go = Ui.button(frame, "Go", "", at(1, -168, 0, 6), size(158, 38), function()
		Net.send("TeleportZone", i)
		panel.Visible = false
	end, color.green, 17)
	frame.Parent = list
	rows[i] = { frame = frame, detail = detail, go = go }
end

local function buildHubRow(list: ScrollingFrame, w: number)
	local def = Worlds.list[w]
	-- Hub rows sort just before their world's first zone.
	local frame, detail = rowFrame(`Hub{w}`, def.firstZone - 1, `{string.upper(def.name)} HUB`)
	local go = Ui.button(frame, "Go", "", at(1, -168, 0, 6), size(158, 38), function()
		Net.send("TravelWorld", w)
		panel.Visible = false
	end, color.green, 17)
	frame.Parent = list
	hubRows[w] = { frame = frame, detail = detail, go = go }
end

function TeleportController.start()
	panel = Ui.screen("ui_teleport", at(0.5, -300, 0.5, -185), size(600, 370))
	local title = Ui.heading(panel, "TELEPORT", function()
		panel.Visible = false
	end)
	title.Position, title.Size = size(0, 20), size(528, 26)
	local badge = Ui.preview(panel, "hub_teleport_station", size(-52, -43), size(96, 96))
	badge.Rotation, badge.ZIndex = -8, 4
	StudMotion.wiggle(badge, 6)

	-- World switch: one tab per world.
	local tabWidth = math.floor((578 - 6 * (Worlds.count - 1)) / Worlds.count)
	for w in Worlds.list do
		tabs[w] = Ui.button(
			panel,
			`World{w}`,
			"",
			size(12 + (w - 1) * (tabWidth + 6), 74),
			size(tabWidth, 30),
			function()
				selectedWorld = w
				render()
			end,
			color.green,
			15
		)
	end

	local hint =
		Ui.text(panel, "Hint", "SKIP THE ZONES YOU HAVE BEATEN", size(16, 112), size(330, 14), 15)
	hint.TextXAlignment = left
	hint.TextColor3 = Color3.fromHex("FFD23A")
	coinsLabel = Ui.text(panel, "Coins", "", size(354, 112), size(230, 14), 15)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local list = Ui.list(panel, size(12, 134), size(578, 224))
	for w in Worlds.list do
		buildHubRow(list, w)
	end
	for i = 2, #Balance.zones do
		buildRow(list, i)
	end

	local function open()
		local here = player:GetAttribute("World")
		selectedWorld = if typeof(here) == "number" and Worlds.get(here) then here else 1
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
	player:GetAttributeChangedSignal("World"):Connect(render)
end

return TeleportController
