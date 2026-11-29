--!strict
-- LaunchServer: the server side of the ONE shared slingshot (M2).
-- Everyone fires from the same launch pad. Each player only sees their own
-- pull and shots (see LaunchVisuals), and players never bump into each other.
-- The server decides everything that matters: where the marker was when you
-- tapped, the power zone, the landing distance and band, and the coins.
-- Phones only ask ("I'm on my pad", "I tapped") and draw what the server says.
--
-- One RemoteEvent, ReplicatedStorage.Remotes.Launch, carries these messages:
--   phone -> server: "Aim", "Fire" (tap time), "Cancel", "Skip"
--   (each player's band state is on their own Player: SlingState, SlingChanged)
--   server -> owner: "AimStarted", "Ready"
--   server -> everyone: "Shot", "Landed"
-- M3: a shot that lands in a band with one of your castles curves into it
-- (CastleServer picks which); breaking it releases a critter (CritterServer).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LaunchServer = {}

type State = {
	phase: string, -- "Idle", "Aiming", "Flying", "Cooldown"
	meterStart: number,
	shot: any?,
	shoulders: { [Motor6D]: CFrame },
}

local Config: any
local LaunchMath: any
local GameMath: any
local Pose: any
local Data: any -- M3: PlayerData (saved shots, bands reached, money)
local Castles: any -- M3: CastleServer
local Critters: any -- M3: CritterServer
local launchArea: Instance
local remote: RemoteEvent
local states: { [Player]: State } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- Character pose: arms reach forward to hold the band
----------------------------------------------------------------------
local function poseArms(player: Player, _state: State, holding: boolean)
	Pose.Set(player, "Sling", holding) -- shared with carrying a critter (see Pose)
end

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function slingAttach(name: string): Vector3?
	local sling = launchArea:FindFirstChild("Slingshot")
	local base = sling and sling:FindFirstChild("Base")
	local a = base and base:FindFirstChild(name)
	if a and a:IsA("Attachment") then
		return a.WorldPosition
	end
	return nil
end

local function onPad(player: Player): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local zone = launchArea:FindFirstChild("PadZone")
	if not (root and root:IsA("BasePart") and zone and zone:IsA("BasePart")) then
		return false
	end
	local rel = zone.CFrame:PointToObjectSpace(root.Position)
	local half = zone.Size / 2 + Vector3.new(4, 6, 4) -- a little slack for lag
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
end

local function setSling(player: Player, slingState: string)
	player:SetAttribute("SlingState", slingState)
	player:SetAttribute("SlingChanged", now())
end

local function crankPower(player: Player): number
	return (player:GetAttribute("CrankPower") :: number?) or Config.Crank.StartPower
end

local function ballIndex(player: Player): number
	return (player:GetAttribute("BallIndex") :: number?) or 1
end

----------------------------------------------------------------------
-- Landing
----------------------------------------------------------------------
local function land(player: Player, state: State, skipped: boolean)
	local shot = state.shot
	if not shot or shot.landed then
		return
	end
	shot.landed = true
	local L = Config.Launch

	-- M3: did it curve into a castle? Otherwise it hits the ground and pops coins.
	local coins = 0
	local castleResult = nil
	if shot.castle then
		castleResult = Castles.Hit(player, shot.castle)
		Critters.Release(player, shot.castle, shot.luck)
	else
		coins = if shot.band == 0 then L.GroundCoins.Short else (L.GroundCoins[shot.band] or 1)
		Data.AddMoney(player, coins)
	end
	local profile = Data.Get(player)
	if profile then
		profile.BandsCleared[tostring(shot.band)] = true
	end

	remote:FireAllClients("Landed", {
		castle = castleResult,
		userId = player.UserId,
		position = shot.to,
		band = shot.band,
		distance = shot.distance,
		perfect = shot.perfect,
		ball = shot.ball,
		coins = coins,
		skipped = skipped,
	})

	state.phase = "Cooldown"
	local wait = (if skipped then 0.3 else L.LandingHoldSeconds) + L.ReloadSeconds
	task.delay(wait, function()
		if states[player] ~= state or state.shot ~= shot then
			return
		end
		state.shot = nil
		state.phase = "Idle"
		setSling(player, "Idle")
		poseArms(player, state, false)
		remote:FireClient(player, "Ready")
	end)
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
	if ((player:GetAttribute("Carrying") :: string?) or "") ~= "" then
		return -- place the critter you're carrying first
	end
	state.phase = "Aiming"
	state.meterStart = now()
	setSling(player, "Pulling")
	poseArms(player, state, true)
	remote:FireClient(player, "AimStarted", {
		meterStart = state.meterStart,
		pull = LaunchMath.pullDistance(Config.Crank, crankPower(player)),
	})
end

local function onCancel(player: Player, state: State)
	if state.phase ~= "Aiming" then
		return
	end
	state.phase = "Idle"
	setSling(player, "Idle")
	poseArms(player, state, false)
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
	-- walking around the pad while aiming is allowed; firing from off the pad is not
	if not onPad(player) then
		onCancel(player, state)
		return
	end
	local from = slingAttach("PouchRest")
	if not from then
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
	local starter = profile.Shots <= L.GuaranteedPerfectShots
	if starter then
		zone, perfect = L.Perfect, true
		marker = (L.Perfect.From + L.Perfect.To) / 2
	end

	local maxRange = LaunchMath.maxRange(Config.Crank, crankPower(player))
	-- M5: Biggest Hit board = the longest shot ever (before the valley end stops it)
	profile.BestShot = math.max(profile.BestShot or 0, math.floor(maxRange * zone.Power))
	local distance = math.min(maxRange * zone.Power, Config.Map.ValleyLength - 12)
	local band = LaunchMath.bandAt(Config.Bands, distance)
	local ball = ballIndex(player)
	local def = Config.WreckingBalls[ball]
	local luck = GameMath.shotLuck(Config, ball, perfect)
	local radius = Config.Map.BallBaseDiameter * def.Size / 2
	local to = Vector3.new(from.X, radius, distance)
	local aim: Vector3? = nil -- (no more curving: shots fly straight at the castle)

	-- Any shot that reaches a band flies straight into that band's castle
	-- (starter shots: the starter band's castle). Short shots hit the ground.
	local castle = Castles.PickTarget(player, band, starter)
	if castle then
		band = castle.band
		distance = castle.spot.Z
		to = castle.hit
	end
	local flight = LaunchMath.flightDuration(L, distance)

	local shot = {
		from = from,
		to = to,
		aim = aim,
		castle = castle,
		distance = distance,
		band = band,
		perfect = perfect,
		luck = luck,
		ball = ball,
		releaseAt = t,
		flyAt = t + L.SnapSeconds,
		flight = flight,
		canSkip = profile.BandsCleared[tostring(band)] == true,
		landed = false,
	}
	state.shot = shot
	state.phase = "Flying"
	setSling(player, "Released")

	remote:FireAllClients("Shot", {
		userId = player.UserId,
		from = from,
		to = to,
		aim = aim,
		castleId = if castle then castle.id else nil,
		apex = LaunchMath.apex(L, distance),
		distance = distance,
		band = band,
		perfect = perfect,
		zone = zone.Name,
		marker = marker,
		ball = ball,
		releaseAt = shot.releaseAt,
		flyAt = shot.flyAt,
		flight = flight,
		canSkip = shot.canSkip,
	})

	task.delay(L.SnapSeconds + flight, function()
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
	setSling(player, "Idle")
	local state: State = {
		phase = "Idle",
		meterStart = 0,
		shot = nil,
		shoulders = {},
	}
	states[player] = state

	-- respawning resets the launch
	player.CharacterAdded:Connect(function(char)
		noBumping(char)
		if states[player] ~= state then
			return
		end
		table.clear(state.shoulders)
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
	Pose = services.Pose
	Castles = services.Castles
	Critters = services.Critters
	launchArea = map:WaitForChild("Launch")

	-- players walk through each other (everyone shares one launch pad)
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
		end
	end)
end

return LaunchServer
