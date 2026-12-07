--!strict
-- SporeService: hatching (1x free, 3x and auto-hatch passes), equipping and
-- fusing spores. Every roll happens here, on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Format = require(Shared.Format)
local Hatch = require(Shared.Core.Hatch)
local Inventory = require(Shared.Core.Inventory)
local Strength = require(Shared.Core.Strength)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local SporeService = {}

local rarityOrder: { string } = {}
local rarityPower: { [string]: number } = {}
local sporePower: { [string]: number } = {}
for _, r in Balance.rarities do
	table.insert(rarityOrder, r.name)
	rarityPower[r.name] = r.power
end
for _, spore in Balance.spores do
	sporePower[spore.id] = rarityPower[spore.rarity]
end

local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

local autoHatch: { [Player]: number } = {} -- player -> egg index

-- Start (egg index) or stop (nil) auto-hatch, and tell the client so its
-- button always shows the server's real state.
local function setAutoHatch(player: Player, eggIndex: number?)
	autoHatch[player] = eggIndex
	Net.server("AutoHatch"):FireClient(player, eggIndex)
end

local function near(player: Player, model: Model, slack: number): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - model:GetPivot().Position).Magnitude
		<= GameConfig.interactDistance * slack
end

-- Every hub has its own stand for each egg and its own Fuse Station (D6).
local function nearEgg(player: Player, eggIndex: number, slack: number): boolean
	for _, entry in WorldService.eggStands do
		if entry.index == eggIndex and near(player, entry.stand, slack) then
			return true
		end
	end
	return false
end

local function nearAny(player: Player, models: { Model }, slack: number): boolean
	for _, model in models do
		if near(player, model, slack) then
			return true
		end
	end
	return false
end

-- Put one spore in the inventory and describe it for the hatch animation.
local function award(d: DataService.Data, spore: Hatch.Spore, variant: Inventory.Variant)
	Inventory.add(d.spores, spore.id, variant, 1)
	local known = PlayerService.sporeById[spore.id]
	local id, name = spore.id, spore.name
	if variant == "gold" then
		id, name = known.goldId, `Gold {name}`
	elseif variant == "rainbow" then
		id, name = known.rainbowId, `Rainbow {name}`
	end
	return {
		id = id,
		name = name,
		rarity = spore.rarity,
		power = sporePower[spore.id] * Strength.variantMultiplier(variant, Balance.params),
		reveal = Hatch.isReveal(spore.rarity, rarityOrder, GameConfig.hatch.revealFrom),
	}
end

-- Add the spores' animation and sound. Only the hatching player hears it
-- (Assets.playSound on the server plays for everyone).
local function present(player: Player, results: { any }, eggIndex: number, gift: number?)
	PlayerService.playSound(player, "sfx_hatch")
	Net.server("Hatched"):FireClient(player, results, eggIndex, gift)
end

local function hatchFree(
	player: Player,
	d: DataService.Data,
	eggIndex: number,
	count: number,
	silent: boolean?
)
	local results = {}
	for _ = 1, count do
		local spore = Hatch.hatch(Balance.eggs[eggIndex], rarityOrder, Balance.spores, roll)
		table.insert(results, award(d, spore, "normal"))
	end
	if not silent then
		present(player, results, eggIndex)
	end
	DataService.changed(player)
end

--- Free hatches from a playtime gift, with the egg's normal odds. `silent` adds
--- the spores without the animation.
function SporeService.giveEggs(player: Player, eggIndex: number, count: number, silent: boolean?)
	local d = DataService.get(player)
	if d then
		hatchFree(player, d, eggIndex, count, silent)
	end
end

--- Guaranteed spores of one rarity from playtime gift `gift`, shown hatching
--- from the best egg.
function SporeService.giveSpores(
	player: Player,
	gift: number,
	rarity: string,
	variant: Inventory.Variant,
	count: number,
	silent: boolean?
)
	local d = DataService.get(player)
	if not d then
		return
	end
	local results = {}
	for _ = 1, count do
		table.insert(results, award(d, Hatch.pickSpore(Balance.spores, rarity, roll), variant))
	end
	if not silent then
		present(player, results, #Balance.eggs, gift)
	end
	DataService.changed(player)
end

--- Hatch `count` eggs. Returns false if nothing was hatched. `quiet` skips
--- the "costs X coins" message (auto-hatch reports its own stop instead).
local function hatch(player: Player, eggIndex: number, count: number, quiet: boolean?): boolean
	local d = DataService.get(player)
	local egg = Balance.eggs[eggIndex]
	if not d or not egg then
		return false
	end
	if count ~= 1 and not (count == GameConfig.hatch.multiCount and d.purchases.hatch3x) then
		return false
	end
	if not nearEgg(player, eggIndex, 1.5) then
		if not quiet then
			PlayerService.notify(player, `Walk up to Egg {eggIndex} to hatch it.`)
		end
		return false
	end
	local cost = egg.price * count
	if d.coins < cost then
		if not quiet then
			PlayerService.notify(player, `Egg {eggIndex} costs {Format.short(cost)} coins.`)
		end
		return false
	end
	d.coins -= cost
	hatchFree(player, d, eggIndex, count)
	return true
end

local function equip(player: Player, id: unknown, variant: unknown)
	local d = DataService.get(player)
	if not d or typeof(id) ~= "string" or not Inventory.isVariant(variant) then
		return
	end
	local v = variant :: Inventory.Variant
	if not PlayerService.isKnownSpore(id) then
		return
	end
	if not Inventory.canEquip(d.spores, d.equippedSpores, id, v, PlayerService.slots(player)) then
		PlayerService.notify(player, "No free slot, or no spare copy of that spore to equip.")
		return
	end
	table.insert(d.equippedSpores, { id = id, variant = v })
	PlayerService.refreshAppearance(player)
	DataService.changed(player)
end

local function equipBest(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	data.equippedSpores = Inventory.best(
		data.spores,
		PlayerService.slots(player),
		function(id, variant)
			local power = sporePower[id]
			return if power
				then power * Strength.variantMultiplier(variant, Balance.params)
				else nil
		end
	)
	PlayerService.refreshAppearance(player)
	DataService.changed(player)
end

local function unequip(player: Player, id: unknown, variant: unknown)
	local d = DataService.get(player)
	if not d or typeof(id) ~= "string" or not Inventory.isVariant(variant) then
		return
	end
	if Inventory.unequip(d.equippedSpores, id, variant :: Inventory.Variant) then
		PlayerService.refreshAppearance(player)
		DataService.changed(player)
	end
end

local function fuse(player: Player, id: unknown, variant: unknown)
	local d = DataService.get(player)
	if not d or typeof(id) ~= "string" or not Inventory.isVariant(variant) then
		return
	end
	if not PlayerService.isKnownSpore(id) then
		return
	end
	if not nearAny(player, WorldService.stations.fuse, 2) then
		PlayerService.notify(player, "Fuse at the Fuse Station in the hub.")
		return
	end
	if variant == "rainbow" then
		PlayerService.notify(player, "Rainbow is the best version. It cannot be fused further.")
		return
	end
	local result = Inventory.fuse(
		d.spores,
		d.equippedSpores,
		id,
		variant :: Inventory.Variant,
		GameConfig.hatch.fuseCost
	)
	if not result then
		PlayerService.notify(
			player,
			`You need {GameConfig.hatch.fuseCost} unequipped copies to fuse.`
		)
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		Assets.playEffect("fx_fuse", root)
	end
	local name = PlayerService.sporeById[id].name
	local to = if result == "gold" then "Gold" else "Rainbow"
	PlayerService.notify(player, `Fused {GameConfig.hatch.fuseCost} {name} into 1 {to} {name}!`)
	DataService.changed(player)
end

function SporeService.start()
	for _, entry in WorldService.eggStands do
		local i = entry.index
		local prompt = WorldService.prompt(entry.stand, "Hatch", `Egg {i}`, "ui_egg_hatch")
		prompt:SetAttribute("EggIndex", i)
		prompt.Triggered:Connect(function(player)
			hatch(player, i, 1)
		end)
	end
	for _, station in WorldService.stations.fuse do
		WorldService.prompt(station, "Open", "Fuse Station", "ui_fuse")
	end

	Net.onServer("Hatch", 0.3, function(player, eggIndex, count)
		if typeof(eggIndex) == "number" and typeof(count) == "number" then
			hatch(player, eggIndex, count)
		end
	end)
	Net.onServer("SetAutoHatch", 0.3, function(player, eggIndex)
		local d = DataService.get(player)
		if not d then
			return
		end
		if eggIndex == nil then
			setAutoHatch(player, nil)
		elseif typeof(eggIndex) == "number" and Balance.eggs[eggIndex] then
			if not d.purchases.autoHatch then
				PlayerService.notify(player, "Auto-hatch needs the Auto Hatch game pass.")
				setAutoHatch(player, nil)
				return
			end
			setAutoHatch(player, eggIndex)
		end
	end)
	Net.onServer("EquipSpore", 0.1, equip)
	Net.onServer("EquipBest", 0.25, equipBest)
	Net.onServer("UnequipSpore", 0.1, unequip)
	Net.onServer("FuseSpore", 0.2, fuse)

	Players.PlayerRemoving:Connect(function(p)
		autoHatch[p] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(GameConfig.hatch.autoHatchInterval)
			for player, eggIndex in autoHatch do
				local d = DataService.get(player)
				local count = if d and d.purchases.hatch3x then GameConfig.hatch.multiCount else 1
				-- With the 3x pass, fall back to a single egg when 3 are not
				-- affordable. Both tries are quiet so nothing repeats every tick.
				local ok = hatch(player, eggIndex, count, true)
					or (count ~= 1 and hatch(player, eggIndex, 1, true))
				if not ok then
					setAutoHatch(player, nil)
					PlayerService.notify(
						player,
						"Auto-hatch stopped (not enough coins, or too far from the egg)."
					)
				end
			end
		end
	end)
end

return SporeService
