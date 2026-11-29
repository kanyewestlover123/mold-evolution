-- 2026-11-19 (Selim: "remove my name from the leaderboards and the podium"):
-- the owner, admins and Config.LeaderboardHide.UserIds never show on the boards
-- (and so never on the podium, which uses the Longest Throw board's rows), their
-- old rows are taken off the all-servers lists, and the boards still fill up.
-- Usage (from "Projects/Siege Engine"): lune run tools/leaderboard_hide_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance = roblox.Instance
local baseEnv = { Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame, Enum = roblox.Enum, Instance = Instance }
local function load(path: string, env: any): any
	return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = _G }) })()
end

local failures = 0
local function check(ok: boolean, what: string)
	print((if ok then "  ok   " else "  FAIL ") .. what)
	if not ok then
		failures += 1
	end
end

local Config = load("src/ReplicatedStorage/Config.lua", table.clone(baseEnv))
local Format = load("src/ReplicatedStorage/Format.lua", table.clone(baseEnv))
check(Config.LeaderboardHide and Config.LeaderboardHide.Owner == true and Config.LeaderboardHide.Admins == true, "Config.LeaderboardHide hides the owner and admins")

local OWNER, ADMIN, EXTRA = 1, 2, 3
Config.Admin.UserIds = { ADMIN }
Config.LeaderboardHide.UserIds = { EXTRA }
Config.Save.Enabled = true

-- a pretend all-servers list per board; the owner and the admin are at the top from before
local stores = {}
local removedKeys = {}
local LB: any
local function newStore(id: string)
	local def
	for _, d in Config.Leaderboards do
		if d.Store == id then def = d end
	end
	local data: { [string]: number } = {}
	data[tostring(OWNER)] = LB.Encode(def, 99999999)
	data[tostring(ADMIN)] = LB.Encode(def, 88888888)
	for i = 1, 12 do
		data[tostring(100 + i)] = LB.Encode(def, 1000 + i)
	end
	local s = {}
	function s:SetAsync(k, v)
		data[k] = v
	end
	function s:RemoveAsync(k)
		data[k] = nil
		table.insert(removedKeys, id .. ":" .. k)
	end
	function s:GetSortedAsync(_asc, size)
		local list = {}
		for k, v in data do
			table.insert(list, { key = k, value = v })
		end
		table.sort(list, function(a, b) return a.value > b.value end)
		local page = {}
		for i = 1, math.min(size, #list) do
			page[i] = list[i]
		end
		return { GetCurrentPage = function() return page end }
	end
	stores[id] = data
	return s
end

local users = {}
local players = {}
function players:GetPlayers() return users end
function players:GetPlayerByUserId(id)
	for _, u in users do
		if u.UserId == id then return u end
	end
	return nil
end
function players:GetNameFromUserIdAsync(id) return "user" .. id end

local map = Instance.new("Model")
map.Name = "Map"
local boards = Instance.new("Model")
boards.Name = "Leaderboards"
boards.Parent = map
for _, def in Config.Leaderboards do
	local m = Instance.new("Model")
	m.Name = "Leaderboard_" .. def.Id
	m.Parent = boards
end

local env = table.clone(baseEnv)
env.game = {
	CreatorId = OWNER,
	CreatorType = roblox.Enum.CreatorType.User,
	GetService = function(_, name)
		if name == "Players" then return players end
		if name == "Workspace" then return { FindFirstChild = function(_, n) return if n == "Map" then map else nil end } end
		if name == "DataStoreService" then return { GetOrderedDataStore = function(_, store) return newStore(store) end } end
		if name == "RunService" then return { IsStudio = function() return false end } end
		return nil
	end,
}
local loops = {}
env.task = { spawn = function(f) table.insert(loops, f) end, wait = function() error("stop") end }
env.warn = function() end
LB = load("src/ServerScriptService/LeaderboardServer.lua", env)

local profiles = {}
local function join(name: string, id: number, best: number)
	local p = { UserId = id, DisplayName = name, Name = name }
	profiles[p] = { BestThrow = best, Grown = best, Money = best }
	table.insert(users, p)
end
join("Selim", OWNER, 50000)
join("Helper", ADMIN, 40000)
join("Friend", EXTRA, 30000)
join("Ann", 11, 2500)
LB.Start(Config, Format, { Get = function(p) return profiles[p] end })
pcall(loops[1]) -- finds who's hidden, then stops at the first wait
check(LB.IsHidden(OWNER) and LB.IsHidden(ADMIN) and LB.IsHidden(EXTRA) and not LB.IsHidden(11), "the owner, the admin and the listed id are hidden; Ann isn't")
LB.Refresh()

local function names(def): { [string]: boolean }
	local m = boards:FindFirstChild("Leaderboard_" .. def.Id)
	local out = {}
	for i = 1, Config.LeaderboardRows do
		local n = m:GetAttribute("Row" .. i .. "Name")
		if n and n ~= "" then out[n] = true end
	end
	return out
end
for _, def in Config.Leaderboards do
	local m = boards:FindFirstChild("Leaderboard_" .. def.Id)
	local seen = names(def)
	check(not seen.Selim and not seen.Helper and not seen.Friend and not seen.user1 and not seen.user2, def.Title .. ": no owner, admin or hidden name")
	check(m:GetAttribute("Row1Name") == "Ann", def.Title .. ": Ann is #1 now (so she stands on top of the podium)")
	check(m:GetAttribute("Rows") == Config.LeaderboardRows, def.Title .. ": still " .. Config.LeaderboardRows .. " rows (extra rows read to fill the gaps)")
	local data = stores[def.Store]
	check(data[tostring(OWNER)] == nil and data[tostring(ADMIN)] == nil and data[tostring(EXTRA)] == nil, def.Title .. ": hidden rows taken off the all-servers list")
	check(data["11"] ~= nil, def.Title .. ": Ann is saved as normal")
end
local before = #removedKeys
LB.Refresh()
check(#removedKeys == before, "old rows are only removed once per server")

if failures > 0 then
	error(failures .. " leaderboard hide check(s) FAILED")
end
print("All leaderboard hide checks passed.")
