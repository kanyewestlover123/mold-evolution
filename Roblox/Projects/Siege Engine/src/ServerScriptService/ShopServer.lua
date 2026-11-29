--!strict
-- ShopServer (M4): seeds (were wrecking balls since S1) and crank station upgrades.
--   * buy any seed you can afford (no need to buy the one before it), equip any seed you own
--   * the next seed sits on the pedestal by your Seed Shop: dimmed until you can afford it
--   * upgrade your crank station: it swaps in place for the next one, and the
--     UPGRADE banner moves on to the one after
-- The server decides every purchase. Phones only ask.
--
-- S5: a stand for every seed beside the throw strip (Map/Launch/SeedStands).
--   Pressing a stand's prompt: own it -> equip it; can afford it -> buy and
--   equip it; otherwise -> "costs $X". The Seed Shop shows each seed's odds
--   (GameMath.seedOdds, the same maths as the real roll).
--
-- Attributes on each Player (phones read these):
--   OwnedBalls "1,2,4"   BallIndex (equipped)   StationIndex
--   NextSeed (S5): the seed after your best one, 0 when you own them all
-- Messages on the Game remote:
--   from phone: "BuyBall" n, "EquipBall" n, "BuyStation"
--   to owner:   "Notice" text, "BallBought" n, "StationUpgraded" n,
--               "SeedEquipped" n (S5), "SeedTooExpensive" { index, price, missing } (S5)

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShopServer = {}

local Config: any
local GameMath: any
local Data: any
local Plots: any
local MapBuilder: any
local Format: any
local SeedModels: any
local remote: RemoteEvent
local lastAction: { [Player]: number } = {}
local plotOf: { [Player]: Model } = {} -- the plot we last dressed for each player (to undo when they leave)

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function owned(profile: any): { [number]: boolean }
	local t: { [number]: boolean } = { [1] = true }
	for k, v in profile.Balls do
		local n = tonumber(k)
		if v and n and Config.Seeds[n] then
			t[n] = true
		end
	end
	return t
end

local function ownedText(profile: any): string
	local list = {}
	for n in owned(profile) do
		table.insert(list, n)
	end
	table.sort(list)
	local parts = {}
	for _, n in list do
		table.insert(parts, tostring(n))
	end
	return table.concat(parts, ",")
end

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

----------------------------------------------------------------------
-- The plot: crank station, UPGRADE banner, next-seed pedestal
----------------------------------------------------------------------
local function addPrompt(parent: Instance, name: string, action: string, object: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Shop.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

-- Make the pedestal's seed look like the real seed, dimmed until the owner can afford it
local function dressPedestal(plot: Model, player: Player?)
	local ped = plot:FindFirstChild("NextBallPedestal")
	if not ped then
		return
	end
	local index = ped:GetAttribute("BallIndex") :: number
	local def = Config.Seeds[index]
	local orb = ped:FindFirstChild("Ball")
	if not (def and orb and orb:IsA("BasePart")) then
		return
	end
	local ball = ped:FindFirstChild("Seed") :: Model?
	if not ball then
		orb.Transparency = 1 -- keep it as the anchor for the price label
		local m = SeedModels.build(Config, index, orb.Size.X, 1.6)
		SeedModels.place(m, orb.CFrame)
		m.Parent = ped
		ball = m
	end
	local money = if player then ((player:GetAttribute("Money") :: number?) or 0) else 0
	local affordable = player ~= nil and money >= def.Price
	if ped:GetAttribute("Affordable") ~= affordable or ped:GetAttribute("Dressed") ~= true then
		ped:SetAttribute("Affordable", affordable)
		ped:SetAttribute("Dressed", true)
		SeedModels.setTransparency(ball :: Model, if affordable then 0 else Config.Shop.PedestalDim)
		local price = orb:FindFirstChild("PriceLabel")
		local text = price and price:FindFirstChild("Text")
		if text and text:IsA("TextLabel") then
			text.Text = if affordable then "BUY! " .. Format.money(def.Price) else Format.money(def.Price)
			text.TextColor3 = if affordable then Config.Colors.PriceGreen else Color3.fromRGB(235, 235, 240)
		end
	end
end

local function showPlot(plot: Model, stationIndex: number, nextBall: number, player: Player?)
	local station = plot:FindFirstChild("CrankStation")
	if not station or station:GetAttribute("StationIndex") ~= stationIndex then
		MapBuilder.SetStation(plot, stationIndex)
	end
	-- S10 fix: the Upgrade prompt used to be made only when the trainer model was
	-- swapped, so a fresh garden (trainer 1 already built by the map) never had one.
	-- Now it is checked every refresh: made if missing, removed at max level.
	local banner = plot:FindFirstChild("UpgradeBanner")
	local cloth = banner and banner:FindFirstChild("Cloth")
	if cloth then
		local nextIndex = GameMath.nextStation(Config, stationIndex)
		local prompt = cloth:FindFirstChild("UpgradePrompt") :: ProximityPrompt?
		if not nextIndex then
			if prompt then
				prompt:Destroy()
			end
		else
			local nextDef = Config.CrankStations[nextIndex]
			local text = nextDef.Name .. "  " .. Format.money(nextDef.Price)
			if not prompt then
				local made = addPrompt(cloth, "UpgradePrompt", "Upgrade", text)
				made.MaxActivationDistance = Config.Shop.PromptDistance + Config.Map.UpgradeBannerHeight
				-- (pressing it is handled by the one PromptTriggered listener below)
			elseif prompt.ObjectText ~= text then
				prompt.ObjectText = text
			end
		end
	end
	local ped = plot:FindFirstChild("NextBallPedestal")
	if not ped or ped:GetAttribute("BallIndex") ~= nextBall then
		MapBuilder.SetPedestal(plot, nextBall)
		ped = plot:FindFirstChild("NextBallPedestal")
		local orb = ped and ped:FindFirstChild("Ball")
		if orb then
			addPrompt(orb, "BallShopPrompt", "Seed Shop", "Seeds")
		end
	end
	dressPedestal(plot, player)
end

local function refreshPlot(player: Player)
	local profile = Data.Get(player)
	local plot = Plots.Get(player)
	if not (profile and plot) then
		return
	end
	plotOf[player] = plot
	local nextBall = GameMath.nextBall(Config, owned(profile)) or (#Config.Seeds + 1)
	showPlot(plot, profile.Station, nextBall, player)
end

local function resetPlot(plot: Model)
	showPlot(plot, 1, 2, nil)
end

local function publish(player: Player)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	player:SetAttribute("OwnedBalls", ownedText(profile))
	player:SetAttribute("BallIndex", profile.Ball)
	player:SetAttribute("NextSeed", GameMath.nextBall(Config, owned(profile)) or 0)
	player:SetAttribute("StationIndex", profile.Station)
	refreshPlot(player)
end

----------------------------------------------------------------------
-- Buying
----------------------------------------------------------------------
local function cooled(player: Player): boolean
	local t = os.clock()
	if t - (lastAction[player] or 0) < Config.UI.ActionCooldown then
		return false
	end
	lastAction[player] = t
	return true
end

local progress: any = { Note = function() end } -- S8: set by Main
function ShopServer.SetProgress(p: any)
	progress = p
end

function ShopServer.BuyBall(player: Player, index: any)
	local profile = Data.Get(player)
	if not profile or typeof(index) ~= "number" or index ~= math.floor(index) then
		return
	end
	local def = Config.Seeds[index]
	if not def then
		return
	end
	if owned(profile)[index] then
		return ShopServer.EquipBall(player, index)
	end
	if not Data.Spend(player, def.Price) then
		notice(player, "Not enough money! " .. def.Name .. " costs " .. Format.money(def.Price))
		remote:FireClient(player, "SeedTooExpensive", {
			index = index,
			price = def.Price,
			missing = math.max(0, def.Price - ((profile.Money :: number?) or 0)),
		})
		return
	end
	profile.Balls[tostring(index)] = true
	profile.Ball = index -- a new seed is equipped straight away
	publish(player)
	remote:FireClient(player, "BallBought", index)
	progress.Note(player, "Bought") -- S8: quests
end

function ShopServer.EquipBall(player: Player, index: any)
	local profile = Data.Get(player)
	if not profile or typeof(index) ~= "number" or not owned(profile)[index] then
		return
	end
	local changed = profile.Ball ~= index
	profile.Ball = index
	publish(player)
	if changed then
		remote:FireClient(player, "SeedEquipped", index)
	end
end

-- S5: a seed stand was used. Owned -> equip, affordable -> buy (BuyBall
-- equips it too), otherwise BuyBall says the price.
function ShopServer.UseStand(player: Player, index: any)
	if typeof(index) ~= "number" or not Config.Seeds[index] or not cooled(player) then
		return
	end
	local profile = Data.Get(player)
	if not profile then
		return
	end
	if owned(profile)[index] then
		if profile.Ball == index then
			notice(player, Config.Seeds[index].Name .. " is already equipped!")
		end
		ShopServer.EquipBall(player, index)
	else
		ShopServer.BuyBall(player, index)
	end
end

function ShopServer.BuyStation(player: Player)
	local profile = Data.Get(player)
	if not profile or not cooled(player) then
		return
	end
	local nextIndex = GameMath.nextStation(Config, profile.Station)
	if not nextIndex then
		notice(player, "Your trainer is maxed!")
		return
	end
	local def = Config.CrankStations[nextIndex]
	if not Data.Spend(player, def.Price) then
		notice(player, "Not enough money! " .. def.Name .. " costs " .. Format.money(def.Price))
		return
	end
	profile.Station = nextIndex
	publish(player)
	remote:FireClient(player, "StationUpgraded", nextIndex)
	progress.Note(player, "Bought") -- S8: quests
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local function onReady(player: Player, profile: any)
	-- tidy old or broken saves
	if typeof(profile.Balls) ~= "table" then
		profile.Balls = { ["1"] = true }
	end
	profile.Balls["1"] = true
	if typeof(profile.Ball) ~= "number" or not owned(profile)[profile.Ball] then
		profile.Ball = 1
	end
	if typeof(profile.Station) ~= "number" or not Config.CrankStations[profile.Station] then
		profile.Station = math.clamp(math.floor(tonumber(profile.Station) or 1), 1, #Config.CrankStations)
	end
	-- testing helper: Studio only (Config.Testing.StudioMoney)
	local gift = Config.Testing and Config.Testing.StudioMoney or 0
	if RunService:IsStudio() and gift > 0 and profile.Money < gift then
		Data.AddMoney(player, gift - profile.Money)
	end
	publish(player)
end

function ShopServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any, plots: any, map: Instance, mapBuilder: any, format: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	Plots = plots
	MapBuilder = mapBuilder
	Format = format
	remote = gameRemote
	SeedModels = require(ReplicatedStorage:WaitForChild("SeedModels")) :: any

	-- every empty plot shows the Acorn Toss trainer and the Sprouty Seed,
	-- and every Seed Shop stall gets a prompt that opens the shop (only its owner sees it)
	for _, plot in map:WaitForChild("Plots"):GetChildren() do
		if plot:IsA("Model") then
			resetPlot(plot)
			local stall = plot:FindFirstChild("BallShop")
			local counter = stall and stall:FindFirstChild("CounterTop")
			if counter then
				addPrompt(counter, "BallShopPrompt", "Seed Shop", "Seeds")
			end
		end
	end

	-- S5: the seed stands beside the throw strip. Each gets its seed model and a
	-- prompt anyone can use (phones change the prompt's words and dim the seed for themselves).
	local launch = map:FindFirstChild("Launch")
	local stands = launch and launch:FindFirstChild("SeedStands")
	if stands then
		for _, stand in stands:GetChildren() do
			local index = stand:GetAttribute("SeedIndex")
			local top = stand:FindFirstChild("Top")
			local def = typeof(index) == "number" and Config.Seeds[index]
			if def and top and top:IsA("BasePart") then
				if not stand:FindFirstChild("Seed") then
					local m = SeedModels.build(Config, index, top.Size.X, 1.6)
					SeedModels.place(m, top.CFrame)
					m.Parent = stand
				end
				local prompt = addPrompt(top, "SeedStandPrompt", "Seed", def.Name)
				prompt:SetAttribute("SeedIndex", index)
				prompt.MaxActivationDistance = Config.SeedStands.PromptDistance
			end
		end
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if prompt.Name == "SeedStandPrompt" and stands and prompt:IsDescendantOf(stands) then
			ShopServer.UseStand(who, prompt:GetAttribute("SeedIndex"))
		end
		-- the trainer Upgrade sign: only the garden's owner can buy the upgrade
		if prompt.Name == "UpgradePrompt" then
			local plot: Instance? = prompt.Parent
			while plot and plot:GetAttribute("OwnerUserId") == nil do
				plot = plot.Parent
			end
			if plot and plot:GetAttribute("OwnerUserId") == who.UserId then
				ShopServer.BuyStation(who)
			end
		end
	end)

	Data.OnReady(function(player, profile)
		onReady(player, profile)
	end)

	local function watch(p: Player)
		p:GetAttributeChangedSignal("PlotId"):Connect(function()
			refreshPlot(p)
		end)
		-- the pedestal seed lights up when you can afford it
		p:GetAttributeChangedSignal("Money"):Connect(function()
			local plot = plotOf[p]
			if plot then
				dressPedestal(plot, p)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local plot = plotOf[p]
		if plot then
			resetPlot(plot)
		end
		plotOf[p] = nil
		lastAction[p] = nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if action == "BuyBall" then
			if cooled(player) then
				ShopServer.BuyBall(player, arg)
			end
		elseif action == "EquipBall" then
			if cooled(player) then
				ShopServer.EquipBall(player, arg)
			end
		elseif action == "BuyStation" then
			ShopServer.BuyStation(player)
		end
	end)
end

return ShopServer
