--!strict
-- InventoryController: molds (buy / wear) and spores (equip / unequip / fuse).
-- Opened from the HUD, or in fuse mode from the Fuse Station prompt.
-- Every button sends intent only; the server decides.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Core.Economy)

local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local InventoryController = {}

local panel: GuiObject
local title: TextLabel
local list: ScrollingFrame
local fuseMode = false
local tab: "spores" | "molds" = "spores"

local VARIANTS = { "normal", "gold", "rainbow" }

local function row(height: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, height)
	f.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	f.BorderSizePixel = 0
	f.Parent = list
	return f
end

local function rowText(f: Frame, text: string, width: number)
	local t = Ui.text(f, "Label", text, UDim2.fromOffset(6, 2), UDim2.new(width, -6, 1, -4))
	t.TextXAlignment = Enum.TextXAlignment.Left
end

local function render()
	local s = ClientState.data
	if not s or not panel.Visible then
		return
	end
	Ui.clearList(list)
	if tab == "molds" then
		title.Text = "Molds"
		local owned: { [string]: boolean } = {}
		for _, id in s.ownedMolds do
			owned[id] = true
		end
		for i, m in Balance.molds do
			local f = row(30)
			f.LayoutOrder = i
			local price = Economy.moldPrice(m.price, s.vip, Balance.params.vipMoldDiscount)
			rowText(f, `{i}. {m.name}  x{Ui.short(m.multiplier)}`, 0.6)
			local label = if s.equippedMold == m.id
				then "Wearing"
				elseif owned[m.id] then "Wear"
				else `Buy {Ui.short(price)}`
			Ui.button(
				f,
				"Act",
				label,
				UDim2.new(0.62, 0, 0, 3),
				UDim2.new(0.36, 0, 1, -6),
				function()
					Net.send(if owned[m.id] then "EquipMold" else "BuyMold", m.id)
				end
			)
		end
		return
	end

	title.Text = if fuseMode
		then `Fuse ({GameConfig.hatch.fuseCost} = 1 of the next)`
		else `Spores  ({#s.equippedSpores}/{s.slots} slots, cap {s.slotCap})`
	local equippedCount: { [string]: number } = {}
	for _, e in s.equippedSpores do
		local k = e.id .. ":" .. e.variant
		equippedCount[k] = (equippedCount[k] or 0) + 1
	end
	local order = 0
	for _, sp in Balance.spores do
		local byVariant = s.spores[sp.id]
		if byVariant then
			for _, variant in VARIANTS do
				local count = byVariant[variant]
				if count and count > 0 then
					order += 1
					local f = row(30)
					f.LayoutOrder = order
					local eq = equippedCount[sp.id .. ":" .. variant] or 0
					local vname = if variant == "normal" then "" else ` ({variant})`
					rowText(f, `{sp.name}{vname} [{sp.rarity}]  x{count}  eq {eq}`, 0.6)
					if fuseMode then
						if variant ~= "rainbow" then
							Ui.button(
								f,
								"Fuse",
								"Fuse",
								UDim2.new(0.62, 0, 0, 3),
								UDim2.new(0.36, 0, 1, -6),
								function()
									Net.send("FuseSpore", sp.id, variant)
								end
							)
						end
					else
						Ui.button(
							f,
							"Equip",
							"Equip",
							UDim2.new(0.62, 0, 0, 3),
							UDim2.new(0.17, 0, 1, -6),
							function()
								Net.send("EquipSpore", sp.id, variant)
							end
						)
						if eq > 0 then
							Ui.button(
								f,
								"Unequip",
								"Remove",
								UDim2.new(0.81, 0, 0, 3),
								UDim2.new(0.17, 0, 1, -6),
								function()
									Net.send("UnequipSpore", sp.id, variant)
								end
							)
						end
					end
				end
			end
		end
	end
	if order == 0 then
		rowText(row(30), "No spores yet. Hatch eggs in the hub.", 1)
	end
end

local function open(fuse: boolean)
	fuseMode = fuse
	tab = "spores"
	panel.Visible = true
	render()
end

function InventoryController.start()
	panel = Ui.screen("ui_inventory", UDim2.new(0.5, -220, 0.5, -200), UDim2.fromOffset(440, 400))
	panel.Visible = false
	title = Ui.text(panel, "Title", "", UDim2.fromOffset(0, 14), UDim2.new(1, 0, 0, 26))
	list = Ui.list(panel, UDim2.fromOffset(4, 80), UDim2.new(1, -8, 1, -84))
	Ui.button(panel, "Close", "X", UDim2.new(1, -30, 0, 2), UDim2.fromOffset(28, 28), function()
		panel.Visible = false
	end)
	Ui.button(
		panel,
		"SporesTab",
		"Spores",
		UDim2.fromOffset(4, 44),
		UDim2.new(0.5, -6, 0, 30),
		function()
			tab = "spores"
			render()
		end
	)
	Ui.button(
		panel,
		"MoldsTab",
		"Molds",
		UDim2.new(0.5, 2, 0, 44),
		UDim2.new(0.5, -6, 0, 30),
		function()
			tab = "molds"
			fuseMode = false
			render()
		end
	)

	HudController.registerScreen("inventory", function()
		open(false)
	end, panel)
	HudController.registerScreen("ui_fuse", function()
		open(true)
	end, panel)
	ClientState.onChange(function()
		render()
	end)
end

return InventoryController
