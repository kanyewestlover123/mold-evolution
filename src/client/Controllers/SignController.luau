--!strict
-- SignController: colours the floating world signs for this player (Lord,
-- 4 December 2026). Names stay white; detail lines turn green when the thing is
-- available to this player and red when it is not. Display only: the server
-- still checks every purchase and pad.
--
-- Signs carry a SignKind attribute (WorldService.sign):
--   mold      price line: FREE / coins / OWNED / EQUIPPED; green if owned or affordable
--   training  multiplier and rebirth lines; green once unlocked (VIP altar: VIP only)
--   egg       price line; green if affordable
--   cashout   red until a clear (FightController turns it green with the payout)
--   worldportal  red "clear zone N to open" until that zone is cleared, then green
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Core.Economy)
local Format = require(Shared.Format)
local Molds = require(Shared.Core.Molds)
local SignText = require(Shared.SignText)
local ClientState = require(script.Parent.Parent.ClientState)

local SignController = {}

local moldById: { [string]: any } = {}
for _, mold in Molds.list do
	moldById[mold.id] = mold
end

local function paint(gui: BillboardGui, state: any)
	local kind = gui:GetAttribute("SignKind")
	if kind == "cashout" then
		return -- FightController owns it during a run
	end
	if not state then
		return
	end
	if kind == "mold" then
		local id = gui:GetAttribute("MoldId")
		local mold = typeof(id) == "string" and moldById[id]
		if not mold then
			return
		end
		local owned = table.find(state.ownedMolds, mold.id) ~= nil
		local price = Economy.moldPrice(mold.price, state.vip, Balance.params.vipMoldDiscount)
		SignText.setLine(
			gui,
			"Detail2",
			if state.equippedMold == mold.id
				then "Equipped"
				elseif owned then "Owned"
				elseif price == 0 then "Free"
				else `{Format.short(price)} coins`
		)
		SignText.setState(gui, owned or state.coins >= price)
	elseif kind == "training" then
		local needed = gui:GetAttribute("RebirthsNeeded")
		local unlocked = if gui:GetAttribute("VipOnly")
			then state.vip == true
			else (state.rebirths or 0) >= (if typeof(needed) == "number" then needed else 0)
		SignText.setState(gui, unlocked)
	elseif kind == "egg" then
		local index = gui:GetAttribute("EggIndex")
		local egg = typeof(index) == "number" and Balance.eggs[index]
		if egg then
			SignText.setState(gui, state.coins >= egg.price)
		end
	elseif kind == "worldportal" then
		local zone = gui:GetAttribute("WorldPortalZone")
		if typeof(zone) ~= "number" then
			return
		end
		local open = (state.zonesCleared or 0) >= zone
		SignText.setLine(gui, "Detail1", if open then "Walk in" else `Clear Zone {zone} to open`)
		SignText.setState(gui, open)
	end
end

local function paintAll(state: any)
	for _, gui in CollectionService:GetTagged("StudSign") do
		if gui:IsA("BillboardGui") then
			paint(gui, state)
		end
	end
end

function SignController.start()
	CollectionService:GetInstanceAddedSignal("StudSign"):Connect(function(gui)
		if not gui:IsA("BillboardGui") then
			return
		end
		if gui:GetAttribute("SignKind") == "cashout" then
			SignText.setState(gui, false)
		end
		paint(gui, ClientState.data)
	end)
	for _, gui in CollectionService:GetTagged("StudSign") do
		if gui:IsA("BillboardGui") and gui:GetAttribute("SignKind") == "cashout" then
			SignText.setState(gui, false)
		end
	end
	ClientState.onChange(paintAll)
end

return SignController
