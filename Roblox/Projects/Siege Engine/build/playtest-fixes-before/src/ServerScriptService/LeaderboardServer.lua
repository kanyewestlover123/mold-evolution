--!strict
-- LeaderboardServer (S8): fills the three boards on the back cliff
-- (Workspace.Map.Leaderboards.Leaderboard_<Id>, built by MapBuilder from
-- Config.Leaderboards): Longest Throw, Most Plants, Richest.
--
-- Every Config.LeaderboardUpdate.RefreshSeconds it saves each player's numbers to an
-- all-servers list (an OrderedDataStore per board) and reads the top rows back.
-- Players in this server always show their newest numbers. If the lists can't be
-- reached (Studio before publishing, or Roblox is down) the boards show the
-- players in this server only (in the real game it tries again next refresh).
--
-- Each board's rows are written into its SurfaceGui:
--   Screen.BoardGui.Rows.Row<N>.Rank / .Name / .Value (TextLabels; Name "---" = empty row)
--   Screen.BoardGui.Header.Title gets the board's Config Title.
-- The same rows are also on the board model as attributes, for any restyled board:
--   Row<N>Name (string, "" = empty), Row<N>Value (number), Row<N>Text (the value as shown),
--   Row<N>UserId (number), and Rows (how many rows are filled).
-- S17: a board with Encode = "Log10" (Richest) saves floor(log10(value + 1) x 1e6) so huge
-- money fits in the list, and turns it back into money when it reads the rows.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LeaderboardServer = {}

type Row = { userId: number, name: string, value: number }

local Config: any
local Format: any
local Data: any
local stores: { [string]: OrderedDataStore } = {}
local storesOff = false
local warned = false
local lastSaved: { [string]: { [number]: number } } = {} -- board Id -> userId -> value saved
local nameCache: { [number]: string } = {}
local Podium: any = nil -- S22: winners' podium (PodiumServer), loaded in Start

local function warnOnce(msg: string)
	if not warned then
		warned = true
		warn("[Throw Seeds] Leaderboards show this server only: " .. msg)
	end
end

-- A failed save/read: in Studio (no API access) stop trying; in the real game
-- just skip this round (this server's players still show) and try again next time.
local function failed(msg: string)
	warnOnce(msg)
	if RunService:IsStudio() then
		storesOff = true
	end
end

-- A player's number for a board's Stat ("BestThrow", "Grown", "Money"). Whole numbers only.
local function statOf(profile: any, stat: string): number
	local v = profile[stat]
	if typeof(v) ~= "number" or v ~= v then
		return 0
	end
	return math.max(0, math.floor(v))
end

-- S17: what goes into / comes out of the all-servers list for a board
local LOG_SCALE = 1e6
function LeaderboardServer.Encode(def: any, value: number): number
	if def.Encode == "Log10" then
		return math.floor(math.log10(math.max(0, value) + 1) * LOG_SCALE)
	end
	return value
end

function LeaderboardServer.Decode(def: any, stored: number): number
	if def.Encode == "Log10" then
		return math.max(0, math.floor(10 ^ (stored / LOG_SCALE) - 1 + 0.5))
	end
	return stored
end

local function valueText(def: any, value: number): string
	if def.Stat == "Money" then
		return Format.money(value)
	end
	return Format.commas(value) .. (def.Suffix or "")
end

local function nameOf(userId: number): string
	local p = Players:GetPlayerByUserId(userId)
	if p then
		nameCache[userId] = p.DisplayName
		return p.DisplayName
	end
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local result = if ok and typeof(name) == "string" then name else "Player"
	nameCache[userId] = result
	return result
end

-- Merge the all-servers rows with the live players here, best first.
function LeaderboardServer.Merge(saved: { Row }, live: { Row }, rows: number): { Row }
	local byId: { [number]: Row } = {}
	for _, r in saved do
		byId[r.userId] = r
	end
	for _, r in live do
		byId[r.userId] = r -- a player in this server: their newest number counts
	end
	local list = {}
	for _, r in byId do
		if r.value > 0 then
			table.insert(list, r)
		end
	end
	table.sort(list, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.userId < b.userId
	end)
	local out = {}
	for i = 1, math.min(rows, #list) do
		out[i] = list[i]
	end
	return out
end

local function boardModel(def: any): Instance?
	local map = Workspace:FindFirstChild("Map")
	local boards = map and map:FindFirstChild("Leaderboards")
	return boards and boards:FindFirstChild("Leaderboard_" .. def.Id)
end

local function draw(def: any, rows: { Row })
	local m = boardModel(def)
	if not m then
		return
	end
	local count = Config.LeaderboardRows
	m:SetAttribute("Rows", #rows)
	local gui = m:FindFirstChild("BoardGui", true)
	local title = gui and gui:FindFirstChild("Title", true)
	if title and title:IsA("TextLabel") then
		title.Text = def.Title
	end
	local list = gui and gui:FindFirstChild("Rows")
	for i = 1, count do
		local r = rows[i]
		local name = if r then r.name else ""
		local text = if r then valueText(def, r.value) else ""
		m:SetAttribute("Row" .. i .. "Name", name)
		m:SetAttribute("Row" .. i .. "Value", if r then r.value else 0)
		m:SetAttribute("Row" .. i .. "Text", text)
		m:SetAttribute("Row" .. i .. "UserId", if r then r.userId else 0)
		local row = list and list:FindFirstChild("Row" .. i)
		if row then
			local n = row:FindFirstChild("Name")
			local v = row:FindFirstChild("Value")
			if n and n:IsA("TextLabel") then
				n.Text = if r then name else "---"
			end
			if v and v:IsA("TextLabel") then
				v.Text = text
			end
		end
	end
	if Podium then
		pcall(Podium.Update, def.Id, rows)
	end
end

local function liveRows(def: any): { Row }
	local out = {}
	for _, p in Players:GetPlayers() do
		local profile = Data.Get(p)
		if profile then
			table.insert(out, { userId = p.UserId, name = p.DisplayName, value = statOf(profile, def.Stat) })
		end
	end
	return out
end

local function savedRows(def: any): { Row }?
	local store = stores[def.Id]
	if storesOff or not store then
		return nil
	end
	-- save the players here whose number went up (or changed, for money)
	local seen = lastSaved[def.Id] or {}
	lastSaved[def.Id] = seen
	for _, p in Players:GetPlayers() do
		local profile = Data.Get(p)
		if profile then
			local value = statOf(profile, def.Stat)
			if seen[p.UserId] ~= value and (value > 0 or seen[p.UserId] ~= nil) then
				local ok, err = pcall(function()
					store:SetAsync(tostring(p.UserId), LeaderboardServer.Encode(def, value))
				end)
				if ok then
					seen[p.UserId] = value
				else
					failed(tostring(err))
					return nil
				end
			end
		end
	end
	local ok, result = pcall(function()
		local pages = store:GetSortedAsync(false, Config.LeaderboardRows)
		local out = {}
		for _, entry in pages:GetCurrentPage() do
			local userId = tonumber(entry.key)
			if userId then
				table.insert(out, { userId = userId, name = "", value = LeaderboardServer.Decode(def, entry.value) })
			end
		end
		return out
	end)
	if not ok then
		failed(tostring(result))
		return nil
	end
	for _, r in result do
		r.name = nameOf(r.userId)
	end
	return result
end

function LeaderboardServer.Refresh()
	for _, def in Config.Leaderboards do
		local saved = savedRows(def) or {}
		draw(def, LeaderboardServer.Merge(saved, liveRows(def), Config.LeaderboardRows))
	end
end

function LeaderboardServer.Start(config: any, format: any, playerData: any)
	Config = config
	Format = format
	Data = playerData
	if Config.Save.Enabled then
		for _, def in Config.Leaderboards do
			local ok, store = pcall(function()
				return DataStoreService:GetOrderedDataStore(def.Store)
			end)
			if ok then
				stores[def.Id] = store
			else
				warnOnce(tostring(store))
				storesOff = true
			end
		end
	else
		storesOff = true
	end
	local podium = if typeof(script) == "Instance" and script.Parent then script.Parent:FindFirstChild("PodiumServer") else nil
	if podium then
		local ok, mod = pcall(require, podium)
		if ok then
			Podium = mod
			Podium.Start(Config)
		else
			warn("[Leaderboard] podium failed to load: " .. tostring(mod))
		end
	end
	for _, def in Config.Leaderboards do
		draw(def, {})
	end
	task.spawn(function()
		task.wait(Config.LeaderboardUpdate.FirstRefreshSeconds)
		while true do
			LeaderboardServer.Refresh()
			task.wait(Config.LeaderboardUpdate.RefreshSeconds)
		end
	end)
end

return LeaderboardServer
