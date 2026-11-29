--!strict
-- PlayerData: loads and saves each player's progress (M3).
-- Money, critters, pen size, shots fired, bands reached, critters discovered,
-- and when they left (for offline earnings).
-- M4: seeds owned and equipped (were wrecking balls), crank station, Crank level and XP.
-- S1: BestThrow, the longest throw ever (studs), for the "Best" flag.
--
-- Saving uses Roblox DataStores. If they aren't available (in Studio before the
-- game is published, or with "Studio Access to API Services" off), the game
-- still runs, it just doesn't save. The Output says so once.
--
-- Other scripts: PlayerData.Get(player) -> profile (nil until loaded),
-- PlayerData.OnReady(fn) -> fn(player, profile, isNew, awaySeconds),
-- PlayerData.AddMoney(player, n), PlayerData.Spend(player, n) -> bool.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerData = {}

export type CritterRecord = { i: number, s: string, m: string?, w: string?, st: string, sl: number? } -- id, species, mutation, S7: weather mutation, state, S4: planter box (only while st = "Pen"); ("Pen", "Held" = in your hands, "Stored" = picked up; old saves may say "Waiting")

export type Profile = {
	Money: number,
	Shots: number,
	BandsCleared: { [string]: boolean },
	Critters: { CritterRecord },
	NextId: number,
	PenSlots: number,
	PenExpands: number,
	Discovered: { [string]: boolean },
	LastSeen: number,
	FirstCatchDone: boolean,
	-- M4
	Balls: { [string]: boolean }, -- seeds owned, by number ("1" = Basic Seed). Named Balls so old saves keep working
	Ball: number, -- equipped seed
	Station: number, -- Seed Toss Trainer (1 = Acorn Toss; was the crank station)
	CrankLevel: number,
	CrankXp: number,
	BestThrow: number, -- S1
	Grown: number?, -- S8: plants grown ever (Most Plants board). Old saves start at the plants they own
	Quest: number?, -- S8: current quest step (QuestServer; nil until first set up)
	QuestCount: number?, -- S8: progress on a counting quest
	QuestVersion: number?, -- S23: which Config.Quests.Version the Quest step belongs to
	PerfectStreak: number?, -- S23: Perfect throws in a row (Perfect quests)
	PenBonus: number?, -- S9: boxes from the Extra Garden Slots pass (worked out each session; for quests)
	LuckyThrows: number?, -- S9: 100x Luck Throws bought and not used yet
	MegaLuckThrows: number?, -- 2026-11-18: 500x Luck Throws bought and not used yet
	FavoriteRewarded: boolean?, -- 2026-11-19: got the free 25x for favoriting the game (once ever)
	FavoriteLuckThrows: number?, -- 2026-11-19: free Favorite luck throws not used yet
	OwnedPasses: { [string]: boolean }?, -- S9: gamepasses last seen owned (so they count the moment you join)
	Receipts: { string }?, -- S9: the last dev product purchases given (never give one twice)
	SoundOn: boolean?, -- S10: false = sounds off (nil = on)
	ShakeLevel: number?, -- S18: camera shake comfort, 1 = full, 2 = low, 3 = none (nil = full)
	PlantStreak: { id: string, count: number }?, -- 2026-11-18: the last throw plant and how many in a row (Config.Rolls.NoRepeat)
	DiscoveredZones: { [string]: boolean }?, -- S17: zones you've landed in ("1" = Sunflower Fields); old saves are filled in from BestThrow on join
}

local Config: any
local store: DataStore? = nil
local saveWarned = false
local profiles: { [Player]: Profile } = {}
local readyCallbacks: { (Player, Profile, boolean, number) -> () } = {}
local noSave: { [Player]: boolean } = {} -- loading failed: never overwrite their real save

local function defaults(): Profile
	return {
		Money = 0,
		Shots = 0,
		BandsCleared = {},
		Critters = {},
		NextId = 1,
		PenSlots = Config.Pen.StartSlots,
		PenExpands = 0,
		Discovered = {},
		LastSeen = 0,
		FirstCatchDone = false,
		Balls = { ["1"] = true },
		Ball = 1,
		Station = 1,
		CrankLevel = 1,
		CrankXp = 0,
		BestThrow = 0,
	}
end

local function warnOnce(msg: string)
	if not saveWarned then
		saveWarned = true
		warn("[Throw Seeds] Saving is off: " .. msg .. " (progress won't be kept between sessions; see Setup and tools)")
	end
end

local function keyFor(player: Player): string
	return "p_" .. player.UserId
end

local function load(player: Player): (Profile, boolean, boolean)
	local data: any = nil
	local ok = false
	if store then
		for attempt = 1, 3 do
			ok = pcall(function()
				data = (store :: DataStore):GetAsync(keyFor(player))
			end)
			if ok or RunService:IsStudio() then
				break -- in Studio a failure means no API access: don't keep retrying
			end
			task.wait(attempt)
		end
		if not ok then
			warnOnce("couldn't load")
			if RunService:IsStudio() then
				store = nil -- play on without saving
			end
		end
	end
	local profile = defaults()
	local isNew = data == nil
	if type(data) == "table" then
		for k, v in data do
			(profile :: any)[k] = v
		end
	end
	return profile, isNew, ok or not store
end

local function save(player: Player, profile: Profile)
	if not store or noSave[player] then
		return
	end
	profile.LastSeen = os.time()
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(keyFor(player), profile)
	end)
	if not ok then
		warnOnce(tostring(err))
	end
end

----------------------------------------------------------------------
-- Money
----------------------------------------------------------------------
function PlayerData.Get(player: Player): Profile?
	return profiles[player]
end

function PlayerData.AddMoney(player: Player, amount: number)
	local p = profiles[player]
	if not p or amount ~= amount then
		return
	end
	p.Money = math.max(0, p.Money + amount)
	player:SetAttribute("Money", p.Money)
end

function PlayerData.Spend(player: Player, amount: number): boolean
	local p = profiles[player]
	if not p or amount < 0 or p.Money < amount then
		return false
	end
	p.Money -= amount
	player:SetAttribute("Money", p.Money)
	return true
end

-- S9: save now (after a Robux purchase). Returns true if it saved (or saving is off),
-- false if it couldn't (the purchase is then not marked done, so Roblox tries again later).
function PlayerData.SaveNow(player: Player): boolean
	local p = profiles[player]
	if not p then
		return false
	end
	if not store then
		return true -- saving is off (Studio without API access): nothing to save to
	end
	if noSave[player] then
		return false -- their save didn't load: don't take purchases we can't keep
	end
	p.LastSeen = os.time()
	local ok = pcall(function()
		(store :: DataStore):SetAsync(keyFor(player), p)
	end)
	return ok
end

function PlayerData.OnReady(fn: (Player, Profile, boolean, number) -> ())
	table.insert(readyCallbacks, fn)
	for player, profile in profiles do
		task.spawn(fn, player, profile, false, 0)
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local function onJoin(player: Player)
	local profile, isNew, loaded = load(player)
	if not loaded then
		noSave[player] = true
	end
	if not player.Parent then
		return -- left while loading
	end
	local away = if profile.LastSeen > 0 then math.max(0, os.time() - profile.LastSeen) else 0
	profile.LastSeen = os.time()
	profiles[player] = profile
	player:SetAttribute("Money", profile.Money)
	player:SetAttribute("DataReady", true)
	for _, fn in readyCallbacks do
		task.spawn(fn, player, profile, isNew, away)
	end
end

local function onLeave(player: Player)
	local profile = profiles[player]
	if profile then
		save(player, profile)
		profiles[player] = nil
	end
	noSave[player] = nil
end

function PlayerData.Start(config: any)
	Config = config
	if Config.Save.Enabled then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(Config.Save.StoreName)
		end)
		if ok then
			store = result
		else
			warnOnce(tostring(result))
		end
	else
		warnOnce("Config.Save.Enabled is false")
	end

	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end

	-- autosave
	task.spawn(function()
		while true do
			task.wait(Config.Save.AutosaveSeconds)
			for player, profile in profiles do
				task.spawn(save, player, profile)
			end
		end
	end)

	-- save everyone when the server shuts down
	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for player, profile in profiles do
			pending += 1
			task.spawn(function()
				save(player, profile)
				pending -= 1
			end)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 20 do
			task.wait(0.1)
		end
	end)
end

return PlayerData
