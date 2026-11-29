--!strict
-- TrainingServer (M4, S6 Seed Toss Trainer): copied from the pull-up bar in Throw Food For Animals.
--   * walk onto the ring of the trainer on YOUR plot: training starts by itself
--   * every seed tossed at the dummy is one rep and gives XP (the trainer's XP per rep)
--   * enough XP: LEVEL UP, Throw Power +5 (stored as CrankPower; sets how far you throw)
--   * every 3 to 5 seconds a "2x" bubble pops up on screen. Tap it in time and
--     XP per rep doubles for 3 seconds (another tap restarts the 3 s, never 4x)
--   * STOP button or walking off the ring ends training. 2026-11-19: being away no
--     longer does (Config.Training.AfkMinutes = 0), and an AFK trainer who Roblox
--     is about to kick for idling is moved to a fresh server, back on their trainer
-- The server counts every rep and decides every boost. Phones only show it.
--
-- Attributes on each Player (phones read these):
--   CrankLevel, CrankXp, CrankXpNeeded, CrankPower, Training (true/false),
--   Boost (1 or 2), BoostEnds (server time)
-- Messages on the Game remote:
--   from phone: "StopTraining", "TapBubble" id, "Active" (touched the screen, for AFK)
--   to owner:   "Rep" {gain}, "LevelUp" {level, power, gained}, "Bubble" {id, expires},
--               "Boosted" {boost, ends}, "TrainingStopped" reason, "Notice" text

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local TrainingServer = {}

type State = {
	training: boolean,
	waitForLeave: boolean, -- pressed STOP (or was stopped): don't restart until they step off the ring
	nextRepAt: number,
	nextBubbleAt: number,
	bubbleId: number,
	bubbleExpires: number,
	boost: number,
	boostEnds: number,
	lastActive: number,
	carryWarned: boolean,
}

local Config: any
local GameMath: any
local Data: any
local Plots: any
local remote: RemoteEvent
local states: { [Player]: State } = {}
local rejoining: { [Player]: boolean } = {}
local rng = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function newState(): State
	return {
		training = false,
		waitForLeave = false,
		nextRepAt = 0,
		nextBubbleAt = 0,
		bubbleId = 0,
		bubbleExpires = 0,
		boost = 1,
		boostEnds = 0,
		lastActive = now(),
		carryWarned = false,
	}
end

----------------------------------------------------------------------
-- Level, XP and Crank Power
----------------------------------------------------------------------
local function publish(player: Player, profile: any)
	player:SetAttribute("CrankLevel", profile.CrankLevel)
	player:SetAttribute("CrankXp", profile.CrankXp)
	player:SetAttribute("CrankXpNeeded", GameMath.xpToNext(Config, profile.CrankLevel))
	player:SetAttribute("CrankPower", GameMath.crankPower(Config, profile.CrankLevel))
end

local function onRingOf(player: Player): boolean
	local plot = Plots.Get(player)
	local station = plot and plot:FindFirstChild("CrankStation")
	local platform = station and station:FindFirstChild("Platform")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (station and platform and platform:IsA("BasePart") and root and root:IsA("BasePart")) then
		return false
	end
	local def = Config.CrankStations[(station:GetAttribute("StationIndex") :: number?) or 1] or Config.CrankStations[1]
	local radius = Config.Map.CrankRingRadius * def.Scale + Config.Training.RingSlack
	local flat = Vector3.new(root.Position.X - platform.Position.X, 0, root.Position.Z - platform.Position.Z)
	local height = root.Position.Y - platform.Position.Y
	return flat.Magnitude <= radius and height > -4 and height < 12
end

----------------------------------------------------------------------
-- Start / stop
----------------------------------------------------------------------
local function setBoost(player: Player, state: State, boost: number, ends: number)
	state.boost = boost
	state.boostEnds = ends
	player:SetAttribute("Boost", boost)
	player:SetAttribute("BoostEnds", ends)
end

local function start(player: Player, state: State, profile: any)
	local t = now()
	state.training = true
	state.nextRepAt = t + GameMath.repSeconds(Config, GameMath.crankPower(Config, profile.CrankLevel))
	state.nextBubbleAt = t + rng:NextNumber(Config.Training.BubbleEveryMin, Config.Training.BubbleEveryMax)
	state.bubbleExpires = 0
	state.lastActive = math.max(state.lastActive, t) -- stepping on counts as being here
	player:SetAttribute("Training", true)
end

local function stop(player: Player, state: State, reason: string)
	if not state.training then
		return
	end
	state.training = false
	state.bubbleExpires = 0
	state.waitForLeave = reason ~= "Left"
	player:SetAttribute("Training", false)
	remote:FireClient(player, "TrainingStopped", reason)
	if reason == "Afk" then
		remote:FireClient(player, "Notice", "Training stopped: you were away for a while")
	end
end

----------------------------------------------------------------------
-- One rep
----------------------------------------------------------------------
local progress: any = { Note = function() end } -- S8: set by Main
function TrainingServer.SetProgress(p: any)
	progress = p
end

local function rep(player: Player, state: State, profile: any)
	local station = Config.CrankStations[profile.Station] or Config.CrankStations[1]
	-- S9: the 2x Training gamepass (MonetizationServer sets Pass_DoubleTraining on the Player)
	local pass = if player:GetAttribute("Pass_DoubleTraining") == true then Config.Monetization.DoubleTraining else 1
	-- S22: crit reps. The server rolls them: CritChance of reps give CritMultiplier x XP ("x5 REP!")
	local T = Config.Training
	local crit = (T.CritChance or 0) > 0 and rng:NextNumber(0, 1) < T.CritChance
	local gain = station.XpPerRep * state.boost * pass * (if crit then T.CritMultiplier else 1)
	local before = profile.CrankLevel
	local level, xp, gained = GameMath.addXp(Config, profile.CrankLevel, profile.CrankXp, gain)
	profile.CrankLevel = level
	profile.CrankXp = xp
	publish(player, profile)
	remote:FireClient(player, "Rep", { gain = gain, boost = state.boost, crit = crit, critX = if crit then T.CritMultiplier else nil })
	if gained > 0 then
		local every = T.MilestoneEvery or 0
		remote:FireClient(player, "LevelUp", {
			level = level,
			milestone = every > 0 and math.floor(level / every) > math.floor(before / every), -- S22: passed a level that is a multiple of MilestoneEvery
			power = GameMath.crankPower(Config, level),
			gained = GameMath.crankPower(Config, level) - GameMath.crankPower(Config, level - gained), -- S17: power per level can taper (Config.Crank.PowerSteps)
		})
		progress.Note(player, "Trained") -- S8: quests
	end
end

local function step(player: Player, state: State)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local t = now()
	local T = Config.Training

	if state.boost > 1 and t >= state.boostEnds then
		setBoost(player, state, 1, 0)
	end

	local onRing = onRingOf(player)
	if not onRing then
		state.waitForLeave = false
		state.carryWarned = false
		stop(player, state, "Left")
		return
	end

	if not state.training then
		if state.waitForLeave then
			return
		end
		if not Config.Training.AllowWhileHolding and ((player:GetAttribute("Carrying") :: string?) or "") ~= "" then
			if not state.carryWarned then
				state.carryWarned = true
				remote:FireClient(player, "Notice", "Hands full! Put your plant away to train.")
			end
			return
		end
		start(player, state, profile)
		return
	end

	-- AFK: no touches or key presses for a long time (2026-11-19: off when AfkMinutes = 0)
	if GameMath.trainingAfkStop(Config, t - state.lastActive) then
		stop(player, state, "Afk")
		return
	end
	-- picked up a critter somehow while training (it can't happen today, but be safe)
	if not Config.Training.AllowWhileHolding and ((player:GetAttribute("Carrying") :: string?) or "") ~= "" then
		stop(player, state, "Carrying")
		return
	end

	-- reps (catch up if the server was slow, but never more than a few at once)
	local n = 0
	while t >= state.nextRepAt and n < 4 do
		rep(player, state, profile)
		state.nextRepAt += GameMath.repSeconds(Config, GameMath.crankPower(Config, profile.CrankLevel))
		n += 1
	end
	if t >= state.nextRepAt then
		state.nextRepAt = t + GameMath.repSeconds(Config, GameMath.crankPower(Config, profile.CrankLevel))
	end

	-- 2x bubbles
	if t >= state.nextBubbleAt then
		state.bubbleId += 1
		state.bubbleExpires = t + T.BubbleSeconds
		state.nextBubbleAt = t + rng:NextNumber(T.BubbleEveryMin, T.BubbleEveryMax)
		remote:FireClient(player, "Bubble", { id = state.bubbleId, expires = state.bubbleExpires })
	end
end

local function onTapBubble(player: Player, state: State, id: any)
	if not state.training or typeof(id) ~= "number" or id ~= state.bubbleId then
		return
	end
	local t = now()
	if t > state.bubbleExpires + Config.Training.TapTolerance then
		return
	end
	state.bubbleExpires = 0 -- each bubble works once
	local T = Config.Training
	-- S6: never stacks. A tap while 2x is running just restarts the timer.
	local boost = T.BoostMultiplier
	setBoost(player, state, boost, t + T.BoostSeconds)
	remote:FireClient(player, "Boosted", { boost = boost, ends = state.boostEnds })
end

----------------------------------------------------------------------
-- 2026-11-19: AFK trainers stay in the game
----------------------------------------------------------------------
-- The phone says Roblox has counted them idle for `idle` seconds (Player.Idled).
-- Close to Roblox's 20 minute kick, save and move them to a fresh server; they come
-- back standing on their trainer, so training starts again by itself.
local function onAfkRejoin(player: Player, state: State, idle: any)
	-- (no other check: moving to a fresh server gives nothing, so it can't be abused)
	if rejoining[player] or not GameMath.afkRejoinDue(Config, idle, state.training) then
		return
	end
	rejoining[player] = true
	Data.SaveNow(player)
	local ok, err = pcall(function()
		local options = Instance.new("TeleportOptions")
		options:SetTeleportData({ afkTraining = true })
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		rejoining[player] = nil
		warn("[Launch a Seed] AFK rejoin failed: " .. tostring(err))
	end
end

-- Did this player arrive from an AFK rejoin? (the teleport data says so)
local function cameFromAfkRejoin(player: Player): boolean
	local ok, join = pcall(function()
		return player:GetJoinData()
	end)
	local data = if ok and typeof(join) == "table" then join.TeleportData else nil
	return typeof(data) == "table" and data.afkTraining == true
end

-- Arrived from an AFK rejoin: stand them on their own trainer again.
local function backOnTrainer(player: Player)
	local deadline = os.clock() + 20
	while player.Parent and os.clock() < deadline do
		local plot = Plots.Get(player)
		local station = plot and plot:FindFirstChild("CrankStation")
		local platform = station and station:FindFirstChild("Platform")
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if platform and platform:IsA("BasePart") and char and root then
			char:PivotTo(CFrame.new(platform.Position + Vector3.new(0, platform.Size.Y / 2 + 3, 0)))
			remote:FireClient(player, "Notice", Config.Training.RejoinNotice)
			return
		end
		task.wait(0.5)
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
function TrainingServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any, plots: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	Plots = plots
	remote = gameRemote

	Data.OnReady(function(player, profile)
		if typeof(profile.CrankLevel) ~= "number" or profile.CrankLevel < 1 then
			profile.CrankLevel = 1
		end
		if typeof(profile.CrankXp) ~= "number" or profile.CrankXp < 0 then
			profile.CrankXp = 0
		end
		publish(player, profile)
		player:SetAttribute("Training", false)
		player:SetAttribute("Boost", 1)
		player:SetAttribute("BoostEnds", 0)
		if not states[player] then
			states[player] = newState()
		end
		if cameFromAfkRejoin(player) then -- 2026-11-19
			task.spawn(backOnTrainer, player)
		end
	end)

	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
		rejoining[p] = nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		local state = states[player]
		if not state then
			return
		end
		if action == "StopTraining" then
			stop(player, state, "Stop")
		elseif action == "TapBubble" then
			state.lastActive = now()
			onTapBubble(player, state, arg)
		elseif action == "Active" then
			state.lastActive = now()
		elseif action == "AfkRejoin" then
			onAfkRejoin(player, state, arg)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.1)
			for player, state in states do
				if player.Parent then
					local ok, err = pcall(step, player, state)
					if not ok then
						warn("[Throw Seeds] Training: " .. tostring(err))
					end
				end
			end
		end
	end)
end

return TrainingServer
