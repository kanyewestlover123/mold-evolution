--!strict
-- ShopService: buy and wear molds. Nothing is locked: any mold can be bought
-- if affordable. Bread (mold 1) is free. VIP gets the sheet's discount.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local Format = require(Shared.Format)
local Economy = require(Shared.Core.Economy)
local Molds = require(Shared.Core.Molds)
local Worlds = require(Shared.Core.Worlds)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local ShopService = {}

local function wear(player: Player, moldId: string)
	local d = DataService.get(player)
	-- Owned is not enough: a parked or unknown mold ID can never be worn.
	if not d or not d.ownedMolds[moldId] or not PlayerService.moldById[moldId] then
		return
	end
	if d.equippedMold == moldId then
		return
	end
	d.equippedMold = moldId
	PlayerService.refreshAppearance(player)
	DataService.changed(player)
end

local function buy(player: Player, moldId: string)
	local d = DataService.get(player)
	local mold = PlayerService.moldById[moldId]
	if not d or not mold then
		return
	end
	if d.ownedMolds[moldId] then
		wear(player, moldId)
		return
	end
	-- Each world's molds are sold in that world's hub (D5): a world the player has
	-- not opened sells nothing yet, whatever the client asks for.
	local world = Worlds.ofMold(Molds.tier(moldId) or 0)
	if not world or not Worlds.unlocked(world, d.zonesCleared) then
		PlayerService.notify(
			player,
			`{mold.name} is sold in {if world then Worlds.list[world].name else "another world"}.`
		)
		return
	end
	local price = Economy.moldPrice(mold.price, d.purchases.vip, Balance.params.vipMoldDiscount)
	if d.coins < price then
		PlayerService.notify(player, `{mold.name} costs {Format.short(price)} coins.`)
		return
	end
	d.coins -= price
	d.ownedMolds[moldId] = true
	PlayerService.playSound(player, "sfx_purchase")
	wear(player, moldId)
end

function ShopService.start()
	for id, stand in WorldService.moldStands do
		local mold = PlayerService.moldById[id]
		local prompt = WorldService.prompt(stand, "Buy / Wear", mold.name)
		prompt.Triggered:Connect(function(player)
			buy(player, id)
		end)
	end

	Net.onServer("BuyMold", 0.2, function(player, moldId)
		if typeof(moldId) == "string" then
			buy(player, moldId)
		end
	end)
	Net.onServer("EquipMold", 0.2, function(player, moldId)
		if typeof(moldId) == "string" then
			wear(player, moldId)
		end
	end)
end

return ShopService
