--!strict
-- ShopServer (M4): wrecking balls and crank station upgrades.
--   * buy any ball you can afford (no need to buy the one before it), equip any ball you own
--   * the next ball sits on the pedestal by your Ball Shop: dimmed until you can afford it
--   * upgrade your crank station: it swaps in place for the next one, and the
--     UPGRADE banner moves on to the one after
-- The server decides every purchase. Phones only ask.
--
-- Attributes on each Player (phones read these):
--   OwnedBalls "1,2,4"   BallIndex (equipped)   StationIndex
-- Messages on the Game remote:
--   from phone: "BuyBall" n, "EquipBall" n, "BuyStation"
--   to owner:   "Notice" text, "BallBought" n, "StationUpgraded" n

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShopServer = {}

local Config: any
local GameMath: any
local Data: any
local Plots: any
local MapBuilder: any
local Format: any
local BallModels: any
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
		if v and n and Config.WreckingBalls[n] then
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
-- The plot: crank station, UPGRADE banner, next-ball pedestal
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

-- Make the pedestal's ball look like the real ball, dimmed until the owner can afford it
local function dressPedestal(plot: Model, player: Player?)
	local ped = plot:FindFirstChild("NextBallPedestal")
	if not ped then
		return
	end
	local index = ped:GetAttribute("BallIndex") :: number
	local def = Config.WreckingBalls[index]
	local orb = ped:FindFirstChild("Ball")
	if not (def and orb and orb:IsA("BasePart")) then
		return
	end
	local ball = ped:FindFirstChild("WreckingBall") :: Model?
	if not ball then
		orb.Transparency = 1 -- keep it as the anchor for the price label
		local m = BallModels.build(Config, index, orb.Size.X)
		BallModels.place(m, orb.CFrame)
		m.Parent = ped
		ball = m
	end
	local money = if player then ((player:GetAttribute("Money") :: number?) or 0) else 0
	local affordable = player ~= nil and money >= def.Price
	if ped:GetAttribute("Affordable") ~= affordable or ped:GetAttribute("Dressed") ~= true then
		ped:SetAttribute("Affordable", affordable)
		ped:SetAttribute("Dressed", true)
		BallModels.setTransparency(ball :: Model, if affordable then 0 else Config.Shop.PedestalDim)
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
		local banner = plot:FindFirstChild("UpgradeBanner")
		local cloth = banner and banner:FindFirstChild("Cloth")
		if cloth and GameMath.nextStation(Config, stationIndex) then
			local nextDef = Config.CrankStations[stationIndex + 1]
			local prompt = addPrompt(cloth, "UpgradePrompt", "Upgrade", nextDef.Name .. "  " .. Format.money(nextDef.Price))
			prompt.MaxActivationDistance = Config.Shop.PromptDistance + Config.Map.UpgradeBannerHeight
			prompt.Triggered:Connect(function(who)
				if plot:GetAttribute("OwnerUserId") == who.UserId then
					ShopServer.BuyStation(who)
				end
			end)
		end
	end
	local ped = plot:FindFirstChild("NextBallPedestal")
	if not ped or ped:GetAttribute("BallIndex") ~= nextBall then
		MapBuilder.SetPedestal(plot, nextBall)
		ped = plot:FindFirstChild("NextBallPedestal")
		local orb = ped and ped:FindFirstChild("Ball")
		if orb then
			addPrompt(orb, "BallShopPrompt", "Ball Shop", "Wrecking balls")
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
	local nextBall = GameMath.nextBall(Config, owned(profile)) or (#Config.WreckingBalls + 1)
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

function ShopServer.BuyBall(player: Player, index: any)
	local profile = Data.Get(player)
	if not profile or typeof(index) ~= "number" or index ~= math.floor(index) then
		return
	end
	local def = Config.WreckingBalls[index]
	if not def then
		return
	end
	if owned(profile)[index] then
		return ShopServer.EquipBall(player, index)
	end
	if not Data.Spend(player, def.Price) then
		notice(player, "Not enough money! " .. def.Name .. " costs " .. Format.money(def.Price))
		return
	end
	profile.Balls[tostring(index)] = true
	profile.Ball = index -- a new ball is equipped straight away
	publish(player)
	remote:FireClient(player, "BallBought", index)
end

function ShopServer.EquipBall(player: Player, index: any)
	local profile = Data.Get(player)
	if not profile or typeof(index) ~= "number" or not owned(profile)[index] then
		return
	end
	profile.Ball = index
	publish(player)
end

function ShopServer.BuyStation(player: Player)
	local profile = Data.Get(player)
	if not profile or not cooled(player) then
		return
	end
	local nextIndex = GameMath.nextStation(Config, profile.Station)
	if not nextIndex then
		notice(player, "Your crank station is maxed!")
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
	BallModels = require(ReplicatedStorage:WaitForChild("BallModels")) :: any

	-- every empty plot shows the Wooden Crank and the Iron Ball,
	-- and every Ball Shop stall gets a prompt that opens the shop (only its owner sees it)
	for _, plot in map:WaitForChild("Plots"):GetChildren() do
		if plot:IsA("Model") then
			resetPlot(plot)
			local stall = plot:FindFirstChild("BallShop")
			local counter = stall and stall:FindFirstChild("CounterTop")
			if counter then
				addPrompt(counter, "BallShopPrompt", "Ball Shop", "Wrecking balls")
			end
		end
	end

	Data.OnReady(function(player, profile)
		onReady(player, profile)
	end)

	local function watch(p: Player)
		p:GetAttributeChangedSignal("PlotId"):Connect(function()
			refreshPlot(p)
		end)
		-- the pedestal ball lights up when you can afford it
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
