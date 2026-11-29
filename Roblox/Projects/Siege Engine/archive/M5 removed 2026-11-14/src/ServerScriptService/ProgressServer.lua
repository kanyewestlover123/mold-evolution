--!strict
-- ProgressServer (M5): the onboarding guide, the critter Index and the friend boost.
--   * Guide: works out each player's step from their progress (shots fired,
--     critter in hand, Crank level, zones reached, balls and station owned)
--     and tells their phone what to show: "GuideText" (the quest line) and
--     "GuideTarget" (what the arrows and marker point at). The step is saved,
--     so a finished step never comes back.
--   * Index: "Discovered" lists the critters this player has ever caught.
--   * Friend boost: "FriendBoost" = +10% income per friend in this server
--     (CritterServer pays income with it). "FriendCount" for the HUD line.
-- The server decides all of it; phones only draw.

local Players = game:GetService("Players")

local ProgressServer = {}

local Config: any
local GameMath: any
local Data: any
local Format: any

local friendCache: { [string]: boolean } = {} -- "low_high" user ids -> friends?

local function discoveredText(profile: any): string
	local ids = {}
	for id, on in profile.Discovered do
		if on then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

local function guideState(profile: any, player: Player): any
	local balls: { [number]: boolean } = {}
	for key, on in profile.Balls do
		local n = tonumber(key)
		if on and n then
			balls[n] = true
		end
	end
	return {
		shots = profile.Shots or 0,
		carrying = ((player:GetAttribute("Carrying") :: string?) or "") ~= "",
		level = profile.CrankLevel or 1,
		bands = profile.BandsCleared or {},
		balls = balls,
		station = profile.Station or 1,
		money = profile.Money or 0,
	}
end

local function update(player: Player)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	-- old saves (before M5): fill in the new fields
	if typeof(profile.GuideStep) ~= "number" then
		profile.GuideStep = 1
	end
	if typeof(profile.Caught) ~= "number" then
		profile.Caught = #profile.Critters
	end

	local step, text, target = GameMath.guide(Config, profile.GuideStep, guideState(profile, player), Format.money)
	profile.GuideStep = step
	if player:GetAttribute("GuideText") ~= text then
		player:SetAttribute("GuideText", text)
	end
	if player:GetAttribute("GuideTarget") ~= target then
		player:SetAttribute("GuideTarget", target)
	end
	player:SetAttribute("GuideStep", step)

	local found = discoveredText(profile)
	if player:GetAttribute("Discovered") ~= found then
		player:SetAttribute("Discovered", found)
	end
end

----------------------------------------------------------------------
-- Friend boost
----------------------------------------------------------------------
local function areFriends(a: Player, b: Player): boolean
	local lo, hi = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	if lo <= 0 then
		return false -- Studio test players aren't real accounts
	end
	local key = lo .. "_" .. hi
	local known = friendCache[key]
	if known ~= nil then
		return known
	end
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	if ok then
		friendCache[key] = result == true
		return result == true
	end
	return false -- try again next time
end

local function refreshFriends()
	local everyone = Players:GetPlayers()
	for _, p in everyone do
		local count = 0
		for _, other in everyone do
			if other ~= p and areFriends(p, other) then
				count += 1
			end
		end
		count = math.min(count, Config.FriendBoost.MaxFriends)
		p:SetAttribute("FriendCount", count)
		p:SetAttribute("FriendBoost", GameMath.friendBoost(Config, count))
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
function ProgressServer.Start(config: any, gameMath: any, playerData: any, format: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	Format = format

	Data.OnReady(function(player)
		update(player)
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Guide.CheckSeconds)
			for _, p in Players:GetPlayers() do
				update(p)
			end
		end
	end)

	Players.PlayerAdded:Connect(function()
		task.defer(refreshFriends)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshFriends)
	end)
	task.spawn(function()
		while true do
			refreshFriends()
			task.wait(Config.FriendBoost.CheckSeconds)
		end
	end)
end

return ProgressServer
