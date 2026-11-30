--!strict
-- StoreService: Robux game passes and developer products.
--
-- * The client only says WHAT it wants ("trainingBoost"); the server picks the
--   one correct product (the next boost step, the right slot-fill tier) and
--   prompts it. Never sells a slot the player cannot use.
-- * ProcessReceipt is idempotent: the PurchaseId is stored in the player's
--   data and saved BEFORE the purchase is reported as granted.
-- * Product/pass IDs live in Config/Monetization. While an ID is 0 (not created
--   yet), Studio grants the item for free so the mechanics can be tested;
--   live servers just say it is not available.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Economy = require(Shared.Core.Economy)
local Profile = require(Shared.Core.Profile)
local Inventory = require(Shared.Core.Inventory)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)

local StoreService = {}

type Grant = { kind: string, step: number }

local productGrants: { [number]: Grant } = {}
for k, p in Monetization.slotFill do
	if p.id ~= 0 then
		productGrants[p.id] = { kind = "slotFill", step = k }
	end
end
for step, p in Monetization.trainingBoost do
	if p.id ~= 0 then
		productGrants[p.id] = { kind = "trainingBoost", step = step }
	end
end
for step, p in Monetization.coinBoost do
	if p.id ~= 0 then
		productGrants[p.id] = { kind = "coinBoost", step = step }
	end
end

local passKinds = { "vip", "hatch3x", "autoHatch" }

-- One developer-product purchase in flight per player. Set when we prompt,
-- cleared when the prompt closes without a purchase or when the receipt is
-- processed. Stops a second prompt for the same step being bought before the
-- first one is granted (double charge). Expires so it can never stick.
local PENDING_PROMPT_SECONDS = 60 -- technical timeout, not a balance number
local pendingPrompt: { [Player]: number } = {}

local function hasPendingPrompt(player: Player): boolean
	local at = pendingPrompt[player]
	return at ~= nil and os.clock() - at < PENDING_PROMPT_SECONDS
end

local function grantPass(player: Player, kind: string)
	local d = DataService.get(player)
	if not d then
		return
	end
	local purchases = d.purchases :: any
	if purchases[kind] then
		return
	end
	purchases[kind] = true
	if kind == "vip" then
		Inventory.sanitize(
			d.spores,
			d.equippedSpores,
			PlayerService.slots(player),
			PlayerService.isKnownSpore
		)
	end
	PlayerService.playSound(player, "sfx_purchase")
	DataService.changed(player)
end

local function applyProduct(player: Player, grant: Grant)
	local d = DataService.get(player)
	if not d then
		return
	end
	if grant.kind == "slotFill" then
		d.purchases.slotsFilled = true
	elseif grant.kind == "trainingBoost" then
		d.purchases.trainingBoostSteps =
			Economy.addBoostStep(d.purchases.trainingBoostSteps, GameConfig.boosts.maxSteps)
	elseif grant.kind == "coinBoost" then
		d.purchases.coinBoostSteps =
			Economy.addBoostStep(d.purchases.coinBoostSteps, GameConfig.boosts.maxSteps)
	end
	PlayerService.playSound(player, "sfx_purchase")
	DataService.changed(player)
end

local function processReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local d = player and DataService.get(player)
	if not player or not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(info.PurchaseId)
	if Profile.hasReceipt(d, purchaseId) then
		-- Already applied in memory, but an earlier save may have failed. Only
		-- report granted once the receipt is actually saved.
		return if DataService.saveNow(player)
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local grant = productGrants[info.ProductId]
	if not grant then
		warn(`[StoreService] unknown product {info.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	applyProduct(player, grant)
	Profile.rememberReceipt(d, purchaseId)
	pendingPrompt[player] = nil
	if not DataService.saveNow(player) then
		-- Roblox will retry; the remembered receipt stops a double grant.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Pick the one product this player should be offered for `kind`.
local function productFor(player: Player, kind: string): (number?, Grant?, string?)
	local d = DataService.get(player)
	if not d then
		return nil, nil, nil
	end
	if kind == "slotFill" then
		local missing =
			Economy.missingSlots(d.purchases.vip, d.purchases.slotsFilled, GameConfig.slots)
		if missing <= 0 then
			return nil, nil, `All {GameConfig.slots.cap} slots are already open.`
		end
		return Monetization.slotFill[missing].id, { kind = kind, step = missing }, nil
	end
	if kind == "trainingBoost" or kind == "coinBoost" then
		local owned = if kind == "trainingBoost"
			then d.purchases.trainingBoostSteps
			else d.purchases.coinBoostSteps
		local step = owned + 1
		if not Economy.canBuyBoostStep(owned, step, GameConfig.boosts.maxSteps) then
			return nil, nil, `That boost is already at {GameConfig.boosts.maxSteps + 1}x.`
		end
		local list = if kind == "trainingBoost"
			then Monetization.trainingBoost
			else Monetization.coinBoost
		return list[step].id, { kind = kind, step = step }, nil
	end
	return nil, nil, nil
end

local function ownsPass(player: Player, id: number): boolean
	if id == 0 then
		return false
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return ok and owns == true
end

local function buy(player: Player, kind: unknown)
	if typeof(kind) ~= "string" then
		return
	end
	local pass = (Monetization.passes :: any)[kind]
	if pass then
		local d = DataService.get(player)
		if d and (d.purchases :: any)[kind] then
			PlayerService.notify(player, "You already own that.")
			return
		end
		if pass.id == 0 then
			if RunService:IsStudio() then
				grantPass(player, kind)
				PlayerService.notify(
					player,
					`[Studio] {kind} granted for testing (no pass ID yet).`
				)
			else
				PlayerService.notify(player, "Not available yet.")
			end
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
		return
	end

	local id, grant, reason = productFor(player, kind)
	if reason then
		PlayerService.notify(player, reason)
		return
	end
	if not grant then
		return
	end
	if id == 0 or id == nil then
		if RunService:IsStudio() then
			applyProduct(player, grant)
			PlayerService.notify(
				player,
				`[Studio] {kind} step {grant.step} granted for testing (no product ID yet).`
			)
		else
			PlayerService.notify(player, "Not available yet.")
		end
		return
	end
	if hasPendingPrompt(player) then
		PlayerService.notify(player, "Finishing your last purchase, try again in a moment.")
		return
	end
	pendingPrompt[player] = os.clock()
	MarketplaceService:PromptProductPurchase(player, id)
end

function StoreService.start()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for _, kind in passKinds do
			if (Monetization.passes :: any)[kind].id == passId then
				grantPass(player, kind)
			end
		end
	end)

	-- Closed without buying: allow a new prompt now. If it was bought, keep the
	-- guard until ProcessReceipt has granted it (or the guard expires).
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _productId, purchased)
		local player = Players:GetPlayerByUserId(userId)
		if player and not purchased then
			pendingPrompt[player] = nil
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		pendingPrompt[player] = nil
	end)

	-- Passes bought outside the game (website) are picked up on join.
	DataService.onLoaded(function(player)
		for _, kind in passKinds do
			if ownsPass(player, (Monetization.passes :: any)[kind].id) then
				grantPass(player, kind)
			end
		end
	end)

	Net.onServer("BuyProduct", 0.5, buy)
end

return StoreService
