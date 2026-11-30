--!strict
-- DataService: safe player data persistence (CLAUDE.md "Data to save").
--
-- * Retry with exponential backoff on every DataStore call.
-- * Session lock: the record holds { lock = { jobId, time }, data = ... }.
--   A server only loads a record it can lock, and only saves while it still
--   holds the lock, so two servers can never overwrite each other.
-- * Autosave, save on leave (releasing the lock), save all on shutdown.
-- * Schema version + migrations via Core/Profile. Data from a newer schema is
--   refused and the player is kicked rather than risk overwriting it.
--
-- In Studio without API access the DataStore errors; the player then plays
-- on fresh in-memory data that is never saved, with a warning in Output.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Balance = require(Shared.Config.Balance)
local Profile = require(Shared.Core.Profile)

local cfg = GameConfig.data

local DataService = {}

export type Data = Profile.Data

type Session = {
	data: Data,
	key: string,
	saving: boolean,
	offline: boolean, -- true = never write (Studio without API access, or load failed safely)
}

local sessions: { [Player]: Session } = {}
local loadedCallbacks: { (Player, Data) -> () } = {}
local changedCallbacks: { (Player) -> () } = {}
local store: DataStore? = nil

local function retry<T>(what: string, fn: () -> T): (boolean, T | string)
	local lastErr = ""
	for attempt = 1, cfg.maxRetries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = tostring(result)
		warn(`[DataService] {what} failed (attempt {attempt}): {lastErr}`)
		if attempt < cfg.maxRetries then
			task.wait(cfg.retryBaseSeconds * 2 ^ (attempt - 1))
		end
	end
	return false, lastErr
end

local function keyFor(player: Player): string
	return `player_{player.UserId}`
end

local function startingData(): Data
	local d = Profile.load(nil, GameConfig.player.startingTrained, Balance.molds[1].id)
	return d :: Data
end

type Record = { lock: { jobId: string, time: number }?, data: unknown }

local LOCKED = "__locked__"

-- How long saveNow waits for an in-flight save before giving up (technical
-- timeout, not a balance number). ProcessReceipt is retried by Roblox anyway.
local SAVE_NOW_WAIT_SECONDS = 15

-- Defined below load(), which needs it to release a lock on early leave.
local save: (player: Player, session: Session, release: boolean) -> boolean

-- Try to take the session lock and read the data. Returns raw data, or LOCKED.
local function acquire(key: string): (boolean, any)
	local s = store :: DataStore
	return retry(`load {key}`, function()
		local raw: any = nil
		local locked = false
		s:UpdateAsync(key, function(old: Record?)
			local rec: Record = old or { data = nil }
			local lock = rec.lock
			if
				lock
				and lock.jobId ~= game.JobId
				and os.time() - lock.time < cfg.sessionLockSeconds
			then
				locked = true
				return nil -- cancel the write
			end
			rec.lock = { jobId = game.JobId, time = os.time() }
			raw = rec.data
			return rec
		end)
		return if locked then LOCKED else raw
	end)
end

local function load(player: Player)
	local key = keyFor(player)
	local session: Session

	if not store then
		session = { data = startingData(), key = key, saving = false, offline = true }
	else
		local raw: any = LOCKED
		local ok = false
		-- The previous server may still be saving on leave; give it a moment.
		for _ = 1, 4 do
			ok, raw = acquire(key)
			if not ok or raw ~= LOCKED then
				break
			end
			task.wait(3)
		end
		if not ok then
			player:Kick("Could not load your data. Please rejoin in a minute.")
			return
		end
		if raw == LOCKED then
			player:Kick("Your data is still open on another server. Please rejoin in a minute.")
			return
		end
		local data, err = Profile.load(raw, GameConfig.player.startingTrained, Balance.molds[1].id)
		if not data then
			warn(`[DataService] {player.Name}: {err}`)
			player:Kick("Your data is from a newer version of the game. Please rejoin.")
			return
		end
		session = { data = data, key = key, saving = false, offline = false }
	end

	if not player.Parent then
		-- Left while loading: we may hold the lock, so release it untouched.
		save(player, session, true)
		return
	end
	sessions[player] = session
	for _, cb in loadedCallbacks do
		task.spawn(cb, player, session.data)
	end
end

function save(_player: Player, session: Session, release: boolean): boolean
	if session.offline or not store then
		return true
	end
	if session.saving then
		if not release then
			return false
		end
		-- An autosave may still be writing (and renewing the lock). Let it land
		-- first, or it could finish after the release and re-lock the record,
		-- keeping the player out of every other server until the lock expires.
		local deadline = os.clock() + SAVE_NOW_WAIT_SECONDS
		while session.saving and os.clock() < deadline do
			task.wait(0.1)
		end
	end
	session.saving = true
	local s = store :: DataStore
	local ok, wrote = retry(`save {session.key}`, function()
		local didWrite = false
		s:UpdateAsync(session.key, function(old: Record?)
			local rec: Record = old or { data = nil }
			local lock = rec.lock
			if lock and lock.jobId ~= game.JobId then
				didWrite = false
				return nil -- another server owns it now; never overwrite
			end
			rec.data = session.data
			rec.lock = if release then nil else { jobId = game.JobId, time = os.time() }
			didWrite = true
			return rec
		end)
		return didWrite
	end)
	session.saving = false
	if ok and wrote ~= true then
		-- The call worked but the write was cancelled: another server holds the
		-- lock. Nothing was saved, so this must not count as a success.
		warn(`[DataService] save {session.key} skipped: lock held by another server`)
		return false
	end
	return ok
end

--- The player's live data, or nil if not loaded (yet). Mutate it in place,
--- then call DataService.changed(player).
function DataService.get(player: Player): Data?
	local s = sessions[player]
	return if s then s.data else nil
end

function DataService.onLoaded(cb: (Player, Data) -> ())
	table.insert(loadedCallbacks, cb)
	for player, s in sessions do
		task.spawn(cb, player, s.data)
	end
end

function DataService.onChanged(cb: (Player) -> ())
	table.insert(changedCallbacks, cb)
end

--- Tell listeners (the HUD sync) that this player's data changed.
function DataService.changed(player: Player)
	for _, cb in changedCallbacks do
		task.spawn(cb, player)
	end
end

--- Save now (used after a Robux purchase before granting it). True only if
--- the current data was actually written. If an autosave is in flight, waits
--- for it and then saves again, because that autosave may have started before
--- the latest change.
function DataService.saveNow(player: Player): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	local deadline = os.clock() + SAVE_NOW_WAIT_SECONDS
	while s.saving and os.clock() < deadline do
		task.wait(0.1)
	end
	if s.saving or sessions[player] ~= s then
		return false
	end
	return save(player, s, false)
end

function DataService.isOffline(player: Player): boolean
	local s = sessions[player]
	return s == nil or s.offline
end

-- Final save that releases the lock. The session leaves `sessions` first, so
-- autosave, saveNow and a second release (leave + shutdown) never touch it
-- again; `releasing` lets BindToClose wait for the saves still in flight.
local releasing = 0
local function release(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	sessions[player] = nil
	releasing += 1
	save(player, s, true)
	releasing -= 1
end

function DataService.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(cfg.storeName)
	end)
	if ok then
		store = result
		-- Probe once: Studio without "Enable Studio Access to API Services" errors here.
		local probeOk, probeErr = pcall(function()
			(result :: DataStore):GetAsync("__probe__")
		end)
		if not probeOk then
			warn(`[DataService] DataStore unavailable ({probeErr}). Playing WITHOUT saving.`)
			store = nil
		end
	else
		warn(`[DataService] no DataStore ({result}). Playing WITHOUT saving.`)
	end

	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end

	Players.PlayerRemoving:Connect(release)

	task.spawn(function()
		while true do
			task.wait(cfg.autosaveSeconds)
			for player, s in sessions do
				task.spawn(save, player, s, false)
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		for player in sessions do
			task.spawn(release, player)
		end
		local deadline = os.clock() + 25
		while releasing > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
end

return DataService
