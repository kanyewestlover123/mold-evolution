--!strict
-- Server resolves the pad, eligibility and gain for both passive training and taps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Boosts = require(Shared.Core.Boosts)
local Progression = require(Shared.Core.Progression)
local Economy = require(Shared.Core.Economy)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local TrainingService = {}
local config = GameConfig.training

type Session = { pad: string, character: Model, nextGain: number }
local sessions: { [Player]: Session } = {}

local function currentPad(player: Player): (string?, Model?, Model?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character.PrimaryPart
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	if math.abs(root.Position.Y - GameConfig.world.groundY) > 5 then
		return nil, nil, nil
	end
	-- Every hub has the same pads (D6); a pad's key is its tier ("1".."10", "vip").
	for _, entry in WorldService.trainingPads do
		local offset = root.Position - entry.pad.Position
		if
			math.abs(offset.X) <= entry.pad.Size.X / 2
			and math.abs(offset.Z) <= entry.pad.Size.Z / 2
		then
			return entry.key, character, entry.display
		end
	end
	return nil, nil, nil
end

local function update(player: Player, now: number, tapped: boolean)
	local data = DataService.get(player)
	local key, character, display = currentPad(player)
	local tier = if key == "vip" then Balance.vipTraining else Balance.training[tonumber(key) or 0]
	if not data or not key or not character or not tier then
		sessions[player] = nil
		player:SetAttribute("TrainingStatus", nil)
		player:SetAttribute("TrainingRate", nil)
		return
	end
	if not Progression.canUseTraining(tier, data.rebirths, data.purchases.vip) then
		sessions[player] = nil
		player:SetAttribute("TrainingRate", nil)
		player:SetAttribute(
			"TrainingStatus",
			if tier.vipOnly then "VIP training" else `Requires {tier.rebirthsNeeded} rebirths`
		)
		return
	end

	local boost = Economy.boostMultiplier(data.purchases.trainingBoostSteps)
		* Boosts.multiplier(data.boosts, "training")
	local rep = Progression.gainPerRep(
		tier.perRep,
		Balance.params.baseGainPerRep,
		boost,
		PlayerService.trainingMultiplier(data)
	)
	local passive = rep * config.passiveRepsPerSecond
	player:SetAttribute("TrainingRate", passive)
	player:SetAttribute("TrainingStatus", tier.name)

	local session = sessions[player]
	if not session or session.pad ~= key or session.character ~= character then
		session = { pad = key, character = character, nextGain = now + 1 }
		sessions[player] = session
	end
	local bonus = if tapped then rep else 0
	local timed = 0
	if now >= session.nextGain then
		session.nextGain = math.max(session.nextGain + 1, now + 0.1)
		timed = passive
	end
	local gained = bonus + timed
	if gained > 0 then
		data.trainedIS += gained
		-- Display only: the client plays one absorb wave and one "+N" per confirmed gain.
		Net.server("TrainingGain"):FireClient(player, gained, key, display)
		player:SetAttribute("TrainingPulse", workspace:GetServerTimeNow())
		DataService.changed(player)
	end
end

function TrainingService.start()
	Net.onServer("TrainingTap", 1 / config.maxBonusTapsPerSecond, function(player)
		update(player, os.clock(), true)
	end)
	local nextScan = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextScan then
			return
		end
		nextScan = now + 0.1
		for _, player in Players:GetPlayers() do
			update(player, now, false)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

return TrainingService
