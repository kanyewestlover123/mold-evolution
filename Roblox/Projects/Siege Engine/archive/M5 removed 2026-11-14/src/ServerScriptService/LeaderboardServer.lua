--!strict
-- LeaderboardServer (M5): fills the three boards on the back cliff.
--   MOST CRITTERS = critters caught in total, TOP MONEY = money right now,
--   BIGGEST HIT = longest shot ever (studs). (See Config.Leaderboards.)
-- The boards show the all-time top players from every server (Roblox
-- OrderedDataStores), mixed with the live scores of everyone in this server,
-- so your own number moves the moment it changes.
-- If saving isn't available (Studio before the game is published), the boards
-- just show the players in this server.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local LeaderboardServer = {}

local Config: any
local Data: any
local Format: any
local map: Instance

type Entry = { userId: number, value: number }

local stores: { [string]: OrderedDataStore } = {}
local online = false -- the all-time boards work
local allTime: { [string]: { Entry } } = {}
local lastSaved: { [Player]: { [string]: number } } = {}
local names: { [number]: string } = {}

-- A player's score on one board
local function scoreOf(player: Player, id: string): number
	local p = Data.Get(player)
	if not p then
		return 0
	end
	if id == "MostCritters" then
		return p.Caught or #p.Critters
	elseif id == "TopMoney" then
		return p.Money or 0
	elseif id == "BiggestHit" then
		return p.BestShot or 0
	end
	return 0
end

local function nameOf(userId: number): string
	local p = Players:GetPlayerByUserId(userId)
	if p then
		return p.DisplayName
	end
	local known = names[userId]
	if known then
		return known
	end
	names[userId] = "..."
	task.spawn(function()
		local ok, result = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		names[userId] = if ok then result else "Player"
	end)
	return "..."
end

----------------------------------------------------------------------
-- Drawing
----------------------------------------------------------------------
local function draw(def: any)
	local board = map:FindFirstChild("Leaderboards") and (map :: any).Leaderboards:FindFirstChild("Leaderboard_" .. def.Id)
	local screen = board and board:FindFirstChild("Screen")
	local gui = screen and screen:FindFirstChild("BoardGui")
	local rows = gui and gui:FindFirstChild("Rows")
	if not rows then
		return
	end

	-- all-time list, with this server's players' live scores on top
	local merged: { [number]: number } = {}
	for _, e in allTime[def.Id] or {} do
		merged[e.userId] = e.value
	end
	for _, p in Players:GetPlayers() do
		if Data.Get(p) then
			merged[p.UserId] = scoreOf(p, def.Id) -- players here always show their live score
		end
	end
	local list: { Entry } = {}
	for userId, value in merged do
		if value > 0 then
			table.insert(list, { userId = userId, value = value })
		end
	end
	table.sort(list, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.userId < b.userId
	end)

	for r = 1, Config.LeaderboardRows do
		local row = rows:FindFirstChild("Row" .. r)
		if row then
			local e = list[r]
			local nameCell = row:FindFirstChild("Name") :: TextLabel?
			local valueCell = row:FindFirstChild("Value") :: TextLabel?
			if nameCell then
				nameCell.Text = if e then nameOf(e.userId) else "---"
			end
			if valueCell then
				local text = ""
				if e then
					text = if def.Id == "TopMoney" then Format.money(e.value) else Format.short(e.value)
					text ..= def.Suffix or ""
				end
				valueCell.Text = text
			end
		end
	end
end

local function drawAll()
	for _, def in Config.Leaderboards do
		draw(def)
	end
end

----------------------------------------------------------------------
-- All-time boards (every server)
----------------------------------------------------------------------
local function fetch()
	for _, def in Config.Leaderboards do
		local store = stores[def.Id]
		if store then
			local ok, pages = pcall(function()
				return store:GetSortedAsync(false, Config.LeaderboardRows)
			end)
			if ok and pages then
				local list: { Entry } = {}
				for _, item in (pages :: any):GetCurrentPage() do
					local id = tonumber(item.key)
					if id then
						table.insert(list, { userId = id, value = item.value })
					end
				end
				allTime[def.Id] = list
			elseif not ok then
				online = false
				warn("[Siege Engine] Leaderboards: showing this server only (" .. tostring(pages) .. ")")
				return
			end
		end
	end
end

local function saveScores(player: Player)
	if not online or player.UserId <= 0 or not Data.Get(player) then
		return
	end
	local mine = lastSaved[player] or {}
	lastSaved[player] = mine
	for _, def in Config.Leaderboards do
		local store = stores[def.Id]
		local value = math.floor(scoreOf(player, def.Id))
		if store and value > 0 and mine[def.Id] ~= value then
			local ok = pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				mine[def.Id] = value
			end
		end
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
function LeaderboardServer.Start(config: any, playerData: any, format: any, mapModel: Instance)
	Config = config
	Data = playerData
	Format = format
	map = mapModel
	local T = Config.LeaderboardTiming

	if Config.Save.Enabled then
		online = true
		for _, def in Config.Leaderboards do
			local ok, store = pcall(function()
				return DataStoreService:GetOrderedDataStore(T.StoreName, def.Id)
			end)
			if ok then
				stores[def.Id] = store
			else
				online = false
			end
		end
	end

	Players.PlayerRemoving:Connect(function(p)
		saveScores(p)
		lastSaved[p] = nil
	end)

	-- all-time boards: fetch now and then, save each player's scores now and then
	task.spawn(function()
		if online then
			fetch()
		end
		local sinceFetch, sinceSave = 0, 0
		while true do
			drawAll()
			task.wait(T.ShowSeconds)
			sinceFetch += T.ShowSeconds
			sinceSave += T.ShowSeconds
			if online and sinceSave >= T.SaveSeconds then
				sinceSave = 0
				for _, p in Players:GetPlayers() do
					task.spawn(saveScores, p)
				end
			end
			if online and sinceFetch >= T.FetchSeconds then
				sinceFetch = 0
				task.spawn(fetch)
			end
		end
	end)
end

return LeaderboardServer
