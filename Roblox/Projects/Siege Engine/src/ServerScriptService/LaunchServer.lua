--!strict
-- LaunchServer: the server side of the shared throw strip (M2, reworked in S1).
-- Everyone throws from the strip along the valley edge (S1 fix: the whole edge). Each player only sees their own throws
-- (see LaunchVisuals), and players never bump into each other.
-- The server decides everything that matters: where the marker was when you
-- tapped, the power zone, where the seed lands and which zone that is.
-- Phones only ask ("I'm on the pad", "I tapped") and draw what the server says.
--
-- One RemoteEvent, ReplicatedStorage.Remotes.Launch, carries these messages:
--   phone -> server: "Aim", "Fire" (tap time), "Cancel", "Skip", "SkipReveal", "FastForward" (S17)
--   (each player's throw state is on their own Player: ThrowState, ThrowChanged)
--   server -> owner: "AimStarted", "Ready"
--   server -> everyone: "Shot", "Landed", "FastForward" (S17)
--   server -> owner: "ZoneDiscovered" (S17)
-- S1: no slingshot and no castles. The seed is thrown by hand.
-- S2: the seed still STOPS at max range x the meter zone's power (same as S1),
-- but the flight comes down a little short (`to` in "Shot" is where it first
-- touches, `rest` is where it stops) and bounces twice, rolls and stops
-- (Config.Landing, LaunchMath.settlePoint). The plant is rolled at the first
-- touch (CritterServer.Release), saved as Held, and put in your hands when the
-- growth reveal (played by the phone from `stopAt`) ends or is skipped. You
-- carry it home and place it before you can throw again.
-- S3: the plant comes from the zone where the seed stops (`distance`), and the
-- roll's luck includes that spot's zone LUCK (GameMath.rollLuck).
-- S9: carrying a plant no longer stops you throwing (the new plant swaps into
-- your hands, see CritterServer). Paid/server luck (100x Luck Throw, Server Luck
-- Boost) is decided at the tap and only changes the plant roll, never distance:
-- "Shot" adds boost (1 = none) and lucky (true = this throw used a 100x Luck Throw)
-- and extra (+1 Seed gamepass plants, which go to My Plants).
-- S17: 20 zones. "FastForward" (phone -> server): after Config.Launch.FastForwardAfter
-- seconds of flight the server lands the seed FastForwardSeconds from now instead of
-- waiting out the whole ride; where it lands and what grows never change. Everyone
-- gets "FastForward" { userId, at, seconds } so the seed speeds up on every phone.
-- The server asks Roblox to stream in the landing spot during the windup, and the
-- first landing in a new zone saves it (DiscoveredZones) and pays discovery cash:
-- "ZoneDiscovered" { userId, band, reward, zoneName } to the thrower.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LaunchServer = {}

type State = {
	phase: string, -- "Idle", "Aiming", "Flying", "Cooldown"
	meterStart: number,
	shot: any?,
	readyToken: number, -- bumps each time "Ready" is rescheduled, so only the latest one fires
}

local Config: any
local LaunchMath: any
local GameMath: any
local Data: any -- PlayerData (saved shots, zones reached, best throw)
local Critters: any -- CritterServer
local Plots: any = nil -- S22: sends the thrower home after the reveal (Config.Launch.SendHomeAfterThrow)
local launchArea: Instance
local remote: RemoteEvent
local states: { [Player]: State } = {}
local progress: any = { Note = function() end } -- S8: set by Main (LaunchServer.SetProgress)
-- S9: set by Main (LaunchServer.SetMonetization). Default: no boosts.
local monetization: any = {
	ThrowBoost = function()
		return 1, false, 0
	end,
	ExtraSeeds = function()
		return 0
	end,
}

function LaunchServer.SetProgress(p: any)
	progress = p
end

function LaunchServer.SetMonetization(m: any)
	monetization = m
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function rootOf(player: Player): BasePart?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function onPad(player: Player): boolean
	local root = rootOf(player)
	local zone = launchArea:FindFirstChild("PadZone")
	if not (root and zone and zone:IsA("BasePart")) then
		return false
	end
	local rel = zone.CFrame:PointToObjectSpace(root.Position)
	local half = zone.Size / 2 + Vector3.new(4, 6, 4) -- a little slack for lag
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
end

local function setThrowState(player: Player, throwState: string)
	player:SetAttribute("ThrowState", throwState)
	player:SetAttribute("ThrowChanged", now())
end

local function throwPower(player: Player): number
	local power = (player:GetAttribute("CrankPower") :: number?) or Config.Crank.StartPower
	-- S1 testing helper: Studio only, never in the real game
	local studio = Config.Testing and Config.Testing.StudioThrowPower or 0
	if studio > 0 and RunService:IsStudio() then
		power = math.max(power, studio)
	end
	-- S17 testing switch: Studio only, every throw at max level (reaches all 20 zones)
	if Config.Testing and Config.Testing.StudioMaxPower and RunService:IsStudio() then
		power = math.max(power, GameMath.crankPower(Config, Config.Crank.MaxLevel))
	end
	return power
end

local function seedIndex(player: Player): number
	return (player:GetAttribute("BallIndex") :: number?) or 1
end

----------------------------------------------------------------------
-- Landing
----------------------------------------------------------------------
-- "Ready" (you can throw again) at server time `at`. Rescheduling replaces the old one.
-- S22 (Selim): when the reveal is over (the camera comes back), move the
-- thrower back to their garden so they can plant straight away
local function scheduleHome(player: Player, state: State, shot: any, at: number)
	if not (Config.Launch.SendHomeAfterThrow and Plots) then
		return
	end
	shot.homeToken = (shot.homeToken or 0) + 1
	local token = shot.homeToken
	task.delay(math.max(0, at - now()), function()
		if states[player] ~= state or state.shot ~= shot or shot.homeToken ~= token or shot.sentHome then
			return
		end
		shot.sentHome = true
		Plots.SendHome(player, Config.Launch.SendHomeIn)
	end)
end

local function scheduleReady(player: Player, state: State, shot: any, at: number)
	state.readyToken += 1
	local token = state.readyToken
	shot.readyAt = at
	task.delay(math.max(0, at - now()), function()
		if states[player] ~= state or state.shot ~= shot or state.readyToken ~= token then
			return
		end
		state.shot = nil
		state.phase = "Idle"
		setThrowState(player, "Idle")
		remote:FireClient(player, "Ready")
	end)
end

-- S17: marks every zone up to `band` as found. Pays discovery cash for the new
-- ones (never zone 1) and tells the thrower. Returns the cash paid.
local function discover(player: Player, profile: any, band: number): number
	if typeof(profile.DiscoveredZones) ~= "table" then
		profile.DiscoveredZones = {}
	end
	local zones = profile.DiscoveredZones
	local reward, newest = 0, 0
	for b = 1, math.min(band, #Config.Bands) do
		local key = tostring(b)
		if zones[key] ~= true then
			zones[key] = true
			if b > 1 then
				reward += GameMath.discoveryReward(Config, b)
				newest = b
			end
		end
	end
	if newest > 0 then
		-- S19: the phone's Zone Map board and discovery flyover read this
		player:SetAttribute("ZonesFound", LaunchMath.zoneMask(zones, #Config.Bands))
		if reward > 0 then
			Data.AddMoney(player, reward)
		end
		remote:FireClient(player, "ZoneDiscovered", {
			userId = player.UserId,
			band = newest,
			reward = reward,
			zoneName = Config.Bands[newest].Name,
		})
	end
	return reward
end

-- S17: old saves get DiscoveredZones from their best throw and the zones they
-- reached (no cash for those). Safe to run on every join.
local function backfillDiscovered(profile: any)
	local into = if typeof(profile.DiscoveredZones) == "table" then profile.DiscoveredZones else nil
	profile.DiscoveredZones = LaunchMath.discoveredFrom(Config.Bands, profile.BestThrow, profile.BandsCleared, into)
end

local function land(player: Player, state: State, skipped: boolean)
	local shot = state.shot
	if not shot or shot.landed then
		return
	end
	shot.landed = true
	local L = Config.Launch
	-- S2: the first touch is now; it bounces, rolls and stops settleSeconds later
	local touchAt = now()
	local stopAt = touchAt + LaunchMath.settleSeconds(Config.Landing)
	shot.touchAt = touchAt
	shot.stopAt = stopAt

	local profile = Data.Get(player)
	local newBest = false
	local best = 0
	local newZone = false -- S8: first seed ever into this zone (not the first zone): "NEW ZONE REACHED!"
	if profile then
		newZone = shot.band > 1 and profile.BandsCleared[tostring(shot.band)] ~= true
		profile.BandsCleared[tostring(shot.band)] = true
		discover(player, profile, shot.band) -- S17
		best = profile.BestThrow or 0
		if shot.distance > best + 0.5 then
			newBest = best > 0 -- your very first throw just sets the flag, no "NEW BEST!"
			best = shot.distance
			profile.BestThrow = best
			player:SetAttribute("BestThrow", best)
		end
	end

	remote:FireAllClients("Landed", {
		userId = player.UserId,
		position = shot.to, -- where it first touched
		rest = shot.rest, -- where it stops (the plant grows here)
		touchAt = touchAt,
		stopAt = stopAt,
		band = shot.band,
		distance = shot.distance,
		perfect = shot.perfect,
		ball = shot.ball,
		skipped = skipped,
		newBest = newBest,
		best = best,
		newZone = newZone, -- S8: true the first time this player's seed reaches this zone (zone 2 and up)
		zoneName = if Config.Bands[shot.band] then Config.Bands[shot.band].Name else "",
	})
	progress.Note(player, "Throw", { band = shot.band, distance = shot.distance, perfect = shot.perfect == true }) -- S8: quests (S23: + perfect, for Perfect-streak quests)

	-- S2: the plant from this zone is rolled now and saved as Held; your phone
	-- shows it growing where the seed stops, from stopAt, then it's in your hands.
	local grown, drama = Critters.Release(player, {
		band = shot.band,
		depth = LaunchMath.zoneDepth(Config, shot.distance), -- 2026-11-19: deeper into the zone opens rarer plants (hidden)
		spot = Vector3.new(shot.rest.X, 0, shot.rest.Z),
		stopAt = stopAt,
		shot = shot, -- the same throw never awards twice
		extra = shot.extra, -- S9: +1 Seed gamepass
	}, shot.luck, shot.boost)
	shot.grown = grown == true
	shot.drama = if typeof(drama) == "number" then drama else 0 -- S10: the reveal's length depends on the result

	state.phase = "Cooldown"
	local revealEnd = stopAt + (if shot.grown then GameMath.growthTimes(Config, shot.drama).walkEnd else 0)
	scheduleHome(player, state, shot, revealEnd + (L.SendHomeDelay or 0))
	scheduleReady(player, state, shot, revealEnd + L.ReloadSeconds)
end

----------------------------------------------------------------------
-- Messages from phones
----------------------------------------------------------------------
local function onAim(player: Player, state: State)
	if state.phase ~= "Idle" then
		return
	end
	if not onPad(player) or not Data.Get(player) then
		return -- not on the pad, or their save hasn't loaded yet
	end
	-- S9: holding a plant is fine; you can throw with it in your hands
	state.phase = "Aiming"
	state.meterStart = now()
	setThrowState(player, "Aiming")
	remote:FireClient(player, "AimStarted", {
		meterStart = state.meterStart,
		maxRange = LaunchMath.maxRange(Config.Crank, throwPower(player)),
	})
end

local function onCancel(player: Player, state: State)
	if state.phase ~= "Aiming" then
		return
	end
	state.phase = "Idle"
	setThrowState(player, "Idle")
end

local function onFire(player: Player, state: State, tapTime: any)
	if state.phase ~= "Aiming" then
		return
	end
	local L = Config.Launch
	local t = now()
	if t - state.meterStart < L.MinAimSeconds then
		return
	end
	-- walking around the pad while aiming is allowed; throwing from off the pad is not
	local root = rootOf(player)
	if not root or not onPad(player) then
		onCancel(player, state)
		return
	end

	-- When did the tap really happen? Trust the phone's clock only if it's
	-- close to what the server expects given this player's ping.
	local expected = t - player:GetNetworkPing() / 2
	local tap = expected
	if typeof(tapTime) == "number" and tapTime == tapTime and tapTime <= t and math.abs(tapTime - expected) <= L.TapTimeTolerance then
		tap = tapTime
	end
	tap = math.max(tap, state.meterStart)

	local profile = Data.Get(player)
	if not profile then
		return
	end
	local marker = LaunchMath.markerAt(L, tap - state.meterStart)
	local zone, perfect = LaunchMath.zoneAt(L, marker)
	profile.Shots += 1 -- saved, so only brand new players get the free Perfects
	if profile.Shots <= L.GuaranteedPerfectShots then
		zone, perfect = L.Perfect, true
		marker = (L.Perfect.From + L.Perfect.To) / 2
	end

	local maxRange = LaunchMath.maxRange(Config.Crank, throwPower(player))
	local distance = math.clamp(maxRange * zone.Power, 1, Config.Map.ValleyLength - 12)
	local band = math.max(1, LaunchMath.bandAt(Config.Bands, distance))
	local ball = seedIndex(player)
	local def = Config.Seeds[ball] or Config.Seeds[1]
	-- S3: the roll's luck = seed Luck x Perfect bonus x the zone LUCK where the
	-- seed stops (the same number the counter shows there). Decided here, never by the phone.
	local luck = GameMath.rollLuck(Config, ball, perfect, LaunchMath.zoneLuck(Config, distance), if perfect then nil else zone.LuckMultiplier) -- 2026-11-19: below GREAT = a little less luck
	-- S9: 100x Luck Throw (used up by this throw) x Server Luck Boost. Plant roll only.
	local boost, lucky, luckyLuck = monetization.ThrowBoost(player)
	local size = Config.Map.BallBaseDiameter * def.Size

	-- the seed leaves the throwing hand (above the right shoulder) and flies
	-- straight down the valley to where it lands
	local from = (root.CFrame * CFrame.new(1, 2.6, 0.5)).Position
	-- S1 fix: you can throw from anywhere along the strip. Throws from near the
	-- ends drift in a little so they never land in the props by the valley walls.
	-- Playtest 4: the valley is a canyon now, so seeds land inside the channel
	-- of the zone they reach (Sunflower Fields is wide, the later zones narrow).
	local landBand = Config.Bands[band]
	local halfW = (landBand and landBand.ChannelHalf) or Config.Map.ChannelHalf
	local maxX = math.max(0, halfW - Config.Map.LandingSideClear)
	-- S2: `rest` is where the seed stops (the same spot S1 landed on, so throw
	-- distances are unchanged); the flight comes down `run` studs short of it at
	-- `to`, then bounces and rolls the rest of the way straight down the valley.
	local rest = Vector3.new(math.clamp(from.X, -maxX, maxX), size * 0.32, distance)
	local run = LaunchMath.runLength(Config.Landing, distance)
	local to = rest - Vector3.new(0, 0, run)
	local flight = LaunchMath.flightDuration(L, distance, Config.Bands) -- S17: longer rides to far zones (capped)
	-- S18: phones race through the zones you've already found and slow into the
	-- landing zone (the landing time and spot are unchanged; presentation only)
	local rush = LaunchMath.rushShare(Config, from.Z, to.Z, band, flight, profile.DiscoveredZones)
	-- playtest 2026-11-18: the landing zone flies at normal speed (no crawl), so a rushed
	-- flight is shorter; the seed still lands here, at the new time
	local rushTime
	flight, rushTime = LaunchMath.rushFlight(Config, flight, rush)

	local shot = {
		from = from,
		to = to,
		rest = rest,
		distance = distance,
		band = band,
		perfect = perfect,
		luck = luck,
		boost = boost,
		lucky = lucky,
		extra = monetization.ExtraSeeds(player),
		ball = ball,
		releaseAt = t,
		flyAt = t + LaunchMath.releaseDelay(L),
		flight = flight,
		canSkip = profile.BandsCleared[tostring(band)] == true,
		slowMo = LaunchMath.slowMoFor(Config, band, profile.BandsCleared), -- playtest 2026-11-18: a new zone, zone 4 on
		landed = false,
	}
	state.shot = shot
	state.phase = "Flying"
	setThrowState(player, "Thrown")

	remote:FireAllClients("Shot", {
		userId = player.UserId,
		from = from,
		to = to,
		rest = rest,
		apex = LaunchMath.apex(L, distance),
		distance = distance,
		band = band,
		perfect = perfect,
		perfectBonus = math.floor(maxRange * (L.Perfect.Power - L.Zones[#L.Zones].Power) + 0.5),
		zone = zone.Name,
		marker = marker,
		meterValue = LaunchMath.meterValue(L, marker), -- S10: the number the meter showed (MeterValueMax = PERFECT)
		ball = ball,
		releaseAt = shot.releaseAt,
		flyAt = shot.flyAt,
		flight = flight,
		canSkip = shot.canSkip,
		slowMo = shot.slowMo, -- playtest 2026-11-18: slow motion only for a new zone (zone 4 on)
		best = profile.BestThrow or 0,
		boost = boost, -- S9: paid/server luck on this throw's plant roll (1 = none)
		lucky = lucky, -- S9: this throw used a 100x Luck Throw
		luckyLuck = luckyLuck, -- 2026-11-18: that lucky throw's LUCK (500 or 100; 0 = none)
		extra = shot.extra, -- S9: extra plants from the +1 Seed gamepass
		rush = rush, -- S18: share of the path the phones rush through (nil = no rush)
		rushTime = rushTime, -- playtest 2026-11-18: the rush's share of the time (LaunchMath.rushFlight)
	})

	-- S17: ask Roblox to load the ground where the seed will stop during the windup,
	-- so far zones are there when it lands (phones also ask, see LaunchVisuals)
	if Workspace.StreamingEnabled then
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(rest, LaunchMath.releaseDelay(L) + flight)
			end)
		end)
	end

	task.delay(LaunchMath.releaseDelay(L) + flight, function()
		if states[player] == state and state.shot == shot then
			land(player, state, false)
		end
	end)
end

-- S17: tap to fast-forward a long flight. Only after FastForwardAfter seconds in
-- the air, once per throw, and only if it really shortens the wait. The landing
-- spot, zone, luck and plant were decided at the tap and stay the same.
local function onFastForward(player: Player, state: State)
	local shot = state.shot
	local L = Config.Launch
	if state.phase ~= "Flying" or not shot or shot.landed or shot.ff then
		return
	end
	local t = now()
	local elapsed = t - shot.flyAt
	local seconds = L.FastForwardSeconds
	if elapsed < L.FastForwardAfter or shot.flyAt + shot.flight - t <= seconds then
		return
	end
	shot.ff = { at = elapsed, seconds = seconds }
	remote:FireAllClients("FastForward", { userId = player.UserId, at = elapsed, seconds = seconds })
	task.delay(seconds, function()
		if states[player] == state and state.shot == shot then
			land(player, state, false)
		end
	end)
end

local function onSkip(player: Player, state: State)
	local shot = state.shot
	if state.phase ~= "Flying" or not shot or not shot.canSkip then
		return
	end
	if now() - shot.flyAt < Config.Launch.SkipAfterSeconds then
		return
	end
	land(player, state, true)
end

-- S2: a tap once the name card is up skips the rest of the growth reveal, so
-- you can throw again sooner. Never earlier than the phone is allowed to skip.
local function onSkipReveal(player: Player, state: State)
	local shot = state.shot
	if state.phase ~= "Cooldown" or not shot or not shot.grown or not shot.stopAt then
		return
	end
	local G = Config.Growth
	local earliest = shot.stopAt + GameMath.growthTimes(Config, shot.drama).card + G.TapAfter - Config.Launch.TapTimeTolerance
	local t = now()
	if t < earliest then
		return
	end
	Critters.Deliver(player) -- the plant goes into your hands now
	local at = t + Config.Launch.ReloadSeconds
	if at < (shot.readyAt or math.huge) then
		scheduleHome(player, state, shot, t + (Config.Launch.SendHomeDelay or 0))
		scheduleReady(player, state, shot, at)
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local PLAYER_GROUP = "SiegePlayers"

local function noBumping(char: Model)
	local function set(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = PLAYER_GROUP
		end
	end
	for _, d in char:GetDescendants() do
		set(d)
	end
	char.DescendantAdded:Connect(set)
end

local function newState(player: Player): State
	player:SetAttribute("CrankPower", player:GetAttribute("CrankPower") or Config.Crank.StartPower)
	player:SetAttribute("BallIndex", player:GetAttribute("BallIndex") or 1)
	setThrowState(player, "Idle")
	local state: State = {
		phase = "Idle",
		meterStart = 0,
		shot = nil,
		readyToken = 0,
	}
	states[player] = state

	-- respawning resets the throw
	player.CharacterAdded:Connect(function(char)
		noBumping(char)
		if states[player] ~= state then
			return
		end
		if state.phase == "Aiming" then
			onCancel(player, state)
		end
	end)
	if player.Character then
		noBumping(player.Character)
	end
	return state
end

function LaunchServer.Start(config: any, launchMath: any, map: Instance, services: any)
	Config = config
	LaunchMath = launchMath
	Data = services.Data
	GameMath = services.GameMath
	Critters = services.Critters
	Plots = services.Plots
	launchArea = map:WaitForChild("Launch")

	-- players walk through each other (everyone shares one throw spot)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(PLAYER_GROUP)
	end)
	PhysicsService:CollisionGroupSetCollidable(PLAYER_GROUP, PLAYER_GROUP, false)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
	local r = remotes:FindFirstChild("Launch") or Instance.new("RemoteEvent")
	r.Name = "Launch"
	r.Parent = remotes
	remote = r :: RemoteEvent

	-- the "Best" flag: each player's longest throw, from their save
	Data.OnReady(function(player: Player, profile: any, isNew: boolean?)
		player:SetAttribute("FirstVisit", isNew == true) -- S22: the phone plays the arrival swoop for brand-new players
		if typeof(profile.BestThrow) ~= "number" then
			profile.BestThrow = 0
		end
		player:SetAttribute("BestThrow", profile.BestThrow)
		backfillDiscovered(profile) -- S17
		player:SetAttribute("ZonesFound", LaunchMath.zoneMask(profile.DiscoveredZones, #Config.Bands)) -- S19
	end)

	Players.PlayerAdded:Connect(newState)
	for _, p in Players:GetPlayers() do
		if not states[p] then
			newState(p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		local state = states[p]
		if state then
			state.shot = nil
		end
		states[p] = nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		local state = states[player]
		if not state then
			return
		end
		if action == "Aim" then
			onAim(player, state)
		elseif action == "Fire" then
			onFire(player, state, arg)
		elseif action == "Cancel" then
			onCancel(player, state)
		elseif action == "Skip" then
			onSkip(player, state)
		elseif action == "SkipReveal" then
			onSkipReveal(player, state)
		elseif action == "FastForward" then
			onFastForward(player, state) -- S17
		end
	end)
end

return LaunchServer
