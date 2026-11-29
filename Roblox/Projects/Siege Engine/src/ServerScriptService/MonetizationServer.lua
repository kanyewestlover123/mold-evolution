--!strict
-- MonetizationServer (S9): gamepasses and dev products (Config.Monetization).
-- The server decides who owns what and gives every purchase. Phones only ask
-- to buy and show the result.
--
-- Gamepasses (each one is a Player attribute, true when owned):
--   Pass_DoubleMoney     garden income x2 (CritterServer)
--   Pass_DoubleTraining  trainer XP x2 (TrainingServer)
--   Pass_ExtraThrow      +1 plant per throw, straight into My Plants (LaunchServer/CritterServer)
--   Pass_ExtraSlots      +6 planter boxes (CritterServer)
-- Dev products:
--   LuckyThrow     +1 "100x Luck Throw": the next throw's plant roll uses 100x LUCK.
--                  Player attribute LuckyThrows = how many are left (saved).
--   MegaLuckThrow  (2026-11-18) +1 "500x Luck Throw" (the popup on the throw strip).
--                  Player attribute MegaLuckThrows (saved). Used before 100x throws.
--   LuckyThrowBundle (2026-11-18) +3 100x Luck Throws (the popup when you walk
--                  off the strip without throwing). Adds to LuckyThrows.
--   ServerLuck     everyone in the server gets 2x LUCK for 15 minutes. Workspace
--                  attributes ServerLuck (multiplier, 1 = off), ServerLuckEnds (server
--                  time), ServerLuckBy (buyer's name).
--   WeatherSummon  starts Rain for the server (or right after the weather that's on).
--                  WeatherServer sets Workspace WeatherBy to the buyer's name.
--   SeedPack       grows 3 plants from your furthest zone with 10x LUCK into My Plants
--                  (CritterServer "Caught" with source = "Pack").
--
-- Game remote:
--   phone -> server: "Buy" { kind = "Pass" | "Product", key = "DoubleMoney" ... }
--   server -> owner: "Purchased" { kind, key, name }, "Notice" text
--   server -> everyone: "ServerBoost" { kind = "ServerLuck", by, ends, multiplier }
--                       "ServerBoost" { kind = "Weather", by, event, queued }
--
-- Robux purchases need the Ids from the Creator Dashboard in Config.Monetization.
-- In Studio, Config.Testing.StudioFakePurchases gives them for free instead.
-- Nothing here ever changes throw distance (the Longest Throw board stays fair).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MonetizationServer = {}

local Config: any
local GameMath: any
local Data: any
local remote: RemoteEvent
local services: any = {} -- { Critters = CritterServer, Weather = WeatherServer }
local lastBuy: { [Player]: number } = {}
local luckToken = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function M(): any
	return Config.Monetization
end

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

local function fakeOk(): boolean
	return RunService:IsStudio() and Config.Testing and Config.Testing.StudioFakePurchases == true
end

----------------------------------------------------------------------
-- Gamepasses
----------------------------------------------------------------------
function MonetizationServer.Owns(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

-- Mark a pass owned or not. save = remember it in the save (real ownership only).
local function setPass(player: Player, key: string, owned: boolean, save: boolean)
	local was = player:GetAttribute("Pass_" .. key) == true
	player:SetAttribute("Pass_" .. key, owned)
	if save then
		local profile = Data.Get(player)
		if profile then
			profile.OwnedPasses = profile.OwnedPasses or {}
			profile.OwnedPasses[key] = if owned then true else nil
		end
	end
	if was ~= owned and services.Critters then
		services.Critters.PassesChanged(player) -- garden boxes, income
	end
end

-- Ask Roblox which passes this player owns (passes without an Id are skipped)
local function checkPasses(player: Player)
	for _, pass in M().Passes do
		if typeof(pass.Id) == "number" and pass.Id > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
			end)
			if ok and player.Parent then
				setPass(player, pass.Key, owns == true, true)
			end -- if Roblox can't be reached, keep what the save remembers
		end
	end
end

----------------------------------------------------------------------
-- Boosts used by other scripts
----------------------------------------------------------------------
-- The Server Luck Boost multiplier right now (1 = off)
function MonetizationServer.ServerLuck(): number
	local ends = (Workspace:GetAttribute("ServerLuckEnds") :: number?) or 0
	if now() < ends then
		return M().ServerLuck
	end
	return 1
end

-- Called once per throw, at the tap (LaunchServer). Uses up one lucky throw if
-- the player has any: a 500x one first, else a 100x one. Returns the luck boost
-- for the plant roll, whether a lucky throw was used, and its LUCK (0 = none).
function MonetizationServer.ThrowBoost(player: Player): (number, boolean, number)
	local boost = MonetizationServer.ServerLuck()
	-- S21: the Lucky Aura (someone grew a Secret plant) multiplies on top
	boost *= GameMath.luckyAura(Config, now(), Workspace:GetAttribute("LuckyAuraEnds") :: number?)
	local profile = Data.Get(player)
	local luck = 0
	-- 2026-11-19: the free Favorite 25x goes first, then 500x, then 100x (GameMath.nextLuckThrow)
	local kind, kindLuck = nil, 0
	if profile then
		kind, kindLuck = GameMath.nextLuckThrow(Config, profile.FavoriteLuckThrows, profile.MegaLuckThrows, profile.LuckyThrows)
	end
	if profile and kind == "Favorite" then
		profile.FavoriteLuckThrows = (profile.FavoriteLuckThrows or 0) - 1
		player:SetAttribute("FavoriteLuckThrows", profile.FavoriteLuckThrows)
		luck = kindLuck
	elseif profile and kind == "Mega" then
		profile.MegaLuckThrows -= 1
		player:SetAttribute("MegaLuckThrows", profile.MegaLuckThrows)
		luck = kindLuck
	elseif profile and kind == "Lucky" then
		profile.LuckyThrows -= 1
		player:SetAttribute("LuckyThrows", profile.LuckyThrows)
		luck = kindLuck
	end
	if luck > 0 then
		boost *= luck
	end
	return boost, luck > 0, luck
end

-- Extra plants a throw grows (+1 Seed per Throw gamepass)
function MonetizationServer.ExtraSeeds(player: Player): number
	return if MonetizationServer.Owns(player, "ExtraThrow") then M().ExtraSeeds else 0
end

----------------------------------------------------------------------
-- Giving a dev product. Returns true when it was given.
----------------------------------------------------------------------
local function startServerLuck(player: Player, by: string?)
	local t = now()
	local ends = math.max(t, (Workspace:GetAttribute("ServerLuckEnds") :: number?) or 0) + M().ServerLuckMinutes * 60
	Workspace:SetAttribute("ServerLuck", M().ServerLuck)
	Workspace:SetAttribute("ServerLuckEnds", ends)
	Workspace:SetAttribute("ServerLuckBy", by or player.DisplayName)
	luckToken += 1
	local token = luckToken
	task.delay(ends - t, function()
		if token == luckToken then
			Workspace:SetAttribute("ServerLuck", 1)
			Workspace:SetAttribute("ServerLuckEnds", 0)
			Workspace:SetAttribute("ServerLuckBy", "")
		end
	end)
	remote:FireAllClients("ServerBoost", { kind = "ServerLuck", by = by or player.DisplayName, ends = ends, multiplier = M().ServerLuck })
end

-- 2026-11-19 (admin panel): start the Server Luck Boost for free, by `player`
function MonetizationServer.AdminServerLuck(player: Player)
	startServerLuck(player, player.DisplayName)
end

-- 2026-11-19 (admin panel): give `n` 100x Luck Throws
function MonetizationServer.GiveLuckyThrows(player: Player, n: number): boolean
	local profile = Data.Get(player)
	if not profile or n <= 0 then
		return false
	end
	profile.LuckyThrows = (profile.LuckyThrows or 0) + math.floor(n)
	player:SetAttribute("LuckyThrows", profile.LuckyThrows)
	return true
end

----------------------------------------------------------------------
-- 2026-11-19 (Selim): favorite the game -> FREE 25x LUCK on the next throw, once ever.
-- Roblox doesn't let the server check favorites, so the phone says when it's done.
-- The worst a cheat gets is the same free 25x throw, once, so that's fine.
----------------------------------------------------------------------
-- 2026-11-19 (admin panel): forget a player's favorite reward, so the popup can be tested again
function MonetizationServer.ResetFavorite(player: Player): boolean
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	profile.FavoriteRewarded = nil
	profile.FavoriteLuckThrows = 0
	player:SetAttribute("FavoriteDone", false)
	player:SetAttribute("FavoriteLuckThrows", 0)
	return true
end

local function onFavorited(player: Player)
	local F = Config.Favorite
	local profile = Data.Get(player)
	if not (F and F.Enabled and profile) or profile.FavoriteRewarded then
		return
	end
	profile.FavoriteRewarded = true
	profile.FavoriteLuckThrows = (profile.FavoriteLuckThrows or 0) + F.Throws
	player:SetAttribute("FavoriteDone", true)
	player:SetAttribute("FavoriteLuckThrows", profile.FavoriteLuckThrows)
	remote:FireClient(player, "FavoriteRewarded", { luck = F.Luck, throws = F.Throws })
	Data.SaveNow(player)
end

local function giveProduct(player: Player, product: any): boolean
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	local key = product.Key
	if key == "LuckyThrow" or key == "LuckyThrowBundle" then
		local add = if key == "LuckyThrow" then M().LuckyThrowsPerPurchase else M().LuckyBundleThrows
		profile.LuckyThrows = (profile.LuckyThrows or 0) + add
		player:SetAttribute("LuckyThrows", profile.LuckyThrows)
	elseif key == "MegaLuckThrow" then
		profile.MegaLuckThrows = (profile.MegaLuckThrows or 0) + M().MegaLuckThrowsPerPurchase
		player:SetAttribute("MegaLuckThrows", profile.MegaLuckThrows)
	elseif key == "ServerLuck" then
		startServerLuck(player)
	elseif key == "WeatherSummon" then
		local Weather = services.Weather
		local result = Weather and Weather.Summon(M().SummonEvent, player.DisplayName)
		if not result then
			return false
		end
		remote:FireAllClients("ServerBoost", { kind = "Weather", by = player.DisplayName, event = M().SummonEvent, queued = result == "Queued" })
	elseif key == "SeedPack" then
		local Critters = services.Critters
		if not Critters then
			return false
		end
		local band = GameMath.furthestBand(profile.BandsCleared)
		if not Critters.Grant(player, band, M().PackLuck, M().PackPlants, "Pack") then
			return false
		end
	else
		return false
	end
	remote:FireClient(player, "Purchased", { kind = "Product", key = key, name = product.Name })
	return true
end

-- Roblox calls this for every dev product purchase (also again later if we
-- answer NotProcessedYet). Each purchase is given exactly once.
local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = player and Data.Get(player)
	if not (player and profile) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- not here / not loaded: Roblox retries later
	end
	profile.Receipts = profile.Receipts or {}
	local receipts = profile.Receipts :: { string }
	local id = tostring(info.PurchaseId)
	if table.find(receipts, id) then
		-- already given (the save may not have gone through last time)
		return if Data.SaveNow(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local product = GameMath.productById(Config, info.ProductId)
	if not product then
		warn("[Throw Seeds] Unknown dev product " .. tostring(info.ProductId) .. ": add its Id to Config.Monetization.Products")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, given = pcall(giveProduct, player, product)
	if not (ok and given) then
		if not ok then
			warn("[Throw Seeds] Giving " .. product.Key .. " failed: " .. tostring(given))
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(receipts, id)
	while #receipts > M().ReceiptMemory do
		table.remove(receipts, 1)
	end
	return if Data.SaveNow(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

----------------------------------------------------------------------
-- "Buy" from the phone
----------------------------------------------------------------------
local function onBuy(player: Player, arg: any)
	if typeof(arg) ~= "table" or not Data.Get(player) then
		return
	end
	local t = os.clock()
	if t - (lastBuy[player] or 0) < math.max(1, Config.UI.ActionCooldown) then
		return
	end
	lastBuy[player] = t
	local kind, key = arg.kind, arg.key
	if kind == "Pass" then
		local pass = GameMath.pass(Config, key)
		if not pass then
			return
		end
		if MonetizationServer.Owns(player, pass.Key) then
			notice(player, "You already own " .. pass.Name .. "!")
			return
		end
		if fakeOk() then
			setPass(player, pass.Key, true, false) -- Studio test: until you stop Play
			remote:FireClient(player, "Purchased", { kind = "Pass", key = pass.Key, name = pass.Name })
		elseif pass.Id > 0 then
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		else
			notice(player, pass.Name .. " isn't set up yet.")
		end
	elseif kind == "Product" then
		local product = GameMath.product(Config, key)
		if not product then
			return
		end
		if fakeOk() then
			giveProduct(player, product) -- Studio test: free
		elseif product.Id > 0 then
			MarketplaceService:PromptProductPurchase(player, product.Id)
		else
			notice(player, product.Name .. " isn't set up yet.")
		end
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
-- services: { Critters = CritterServer, Weather = WeatherServer } (can be set later
-- with MonetizationServer.SetServices, before any player buys anything)
function MonetizationServer.SetServices(s: any)
	services = s
end

local function onReady(player: Player, profile: any)
	-- passes remembered in the save count straight away (before the other scripts
	-- use them), then Roblox is asked to confirm
	local owned = if typeof(profile.OwnedPasses) == "table" then profile.OwnedPasses else {}
	for _, pass in M().Passes do
		player:SetAttribute("Pass_" .. pass.Key, owned[pass.Key] == true)
	end
	if typeof(profile.LuckyThrows) ~= "number" or profile.LuckyThrows < 0 then
		profile.LuckyThrows = 0
	end
	player:SetAttribute("LuckyThrows", profile.LuckyThrows)
	if typeof(profile.MegaLuckThrows) ~= "number" or profile.MegaLuckThrows < 0 then
		profile.MegaLuckThrows = 0
	end
	player:SetAttribute("MegaLuckThrows", profile.MegaLuckThrows)
	-- 2026-11-19: the Favorite reward (once ever) and its free throw if not used yet
	if typeof(profile.FavoriteLuckThrows) ~= "number" or profile.FavoriteLuckThrows < 0 then
		profile.FavoriteLuckThrows = 0
	end
	player:SetAttribute("FavoriteLuckThrows", profile.FavoriteLuckThrows)
	player:SetAttribute("FavoriteDone", profile.FavoriteRewarded == true)
	task.spawn(checkPasses, player)
end

function MonetizationServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	remote = gameRemote

	Workspace:SetAttribute("ServerLuck", 1)
	Workspace:SetAttribute("ServerLuckEnds", 0)
	Workspace:SetAttribute("ServerLuckBy", "")

	Data.OnReady(onReady)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased then
			return
		end
		for _, pass in M().Passes do
			if pass.Id == passId and pass.Id > 0 then
				setPass(player, pass.Key, true, true)
				remote:FireClient(player, "Purchased", { kind = "Pass", key = pass.Key, name = pass.Name })
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastBuy[p] = nil
	end)
	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if action == "Buy" then
			onBuy(player, arg)
		elseif action == "Favorited" then
			onFavorited(player)
		end
	end)
end

return MonetizationServer
