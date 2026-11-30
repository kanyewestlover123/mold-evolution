--!strict
-- Server resolves the pad, eligibility and gain for both passive training and taps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Progression = require(Shared.Core.Progression)
local Economy = require(Shared.Core.Economy)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local TrainingService = {}
local config = GameConfig.training

type Session = { pad: string, character: Model, nextGain: number }
local sessions: { [Player]: Session } = {}

local function currentPad(player: Player): (string?, Model?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character.PrimaryPart
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	if math.abs(root.Position.Y - GameConfig.world.groundY) > 5 then
		return nil, nil
	end
	-- Round spot: the character's root must be over the disc (a little
	-- forgiveness so the edge does not flicker on and off).
	local reach = config.padRadius + 0.4
	for key, pad in WorldService.trainingPads do
		local dx = root.Position.X - pad.Position.X
		local dz = root.Position.Z - pad.Position.Z
		if dx * dx + dz * dz <= reach * reach then
			return key, character
		end
	end
	return nil, nil
end

local function update(player: Player, now: number, tapped: boolean)
	local data = DataService.get(player)
	local key, character = currentPad(player)
	local tier = if key == "vip" then Balance.vipTraining else Balance.training[tonumber(key) or 0]
	if not data or not key or not character or not tier then
		sessions[player] = nil
		player:SetAttribute("TrainingStatus", nil)
		player:SetAttribute("TrainingRate", nil)
		player:SetAttribute("TrainingPad", nil)
		return
	end
	if not Progression.canUseTraining(tier, data.rebirths, data.purchases.vip) then
		sessions[player] = nil
		player:SetAttribute("TrainingRate", nil)
		player:SetAttribute("TrainingPad", nil)
		player:SetAttribute(
			"TrainingStatus",
			if tier.vipOnly then "VIP training" else `Requires {tier.rebirthsNeeded} rebirths`
		)
		return
	end

	local boost = Economy.boostMultiplier(data.purchases.trainingBoostSteps)
	local rep = Progression.gainPerRep(tier.perRep, Balance.params.baseGainPerRep, boost)
	local passive = rep * config.passiveRepsPerSecond
	-- The HUD and the pop-ups show shown strength (IS), not raw training, so
	-- "+N" grows with the mold, spores, level, rebirths and VIP.
	local shown = PlayerService.strengthPerTrained(player)
	player:SetAttribute("TrainingRate", passive * shown)
	player:SetAttribute("TrainingStatus", tier.name)
	player:SetAttribute("TrainingPad", key)

	local session = sessions[player]
	if not session or session.pad ~= key or session.character ~= character then
		session = { pad = key, character = character, nextGain = now + 1 }
		sessions[player] = session
	end
	local bonus = if tapped then rep else 0
	local gained = 0
	if now >= session.nextGain then
		session.nextGain = math.max(session.nextGain + 1, now + 0.1)
		gained = passive
	end
	if bonus + gained > 0 then
		data.trainedIS += bonus + gained
		DataService.changed(player)
		-- Display only: the client pops each number over the character.
		local remote = Net.server("TrainingGain")
		if gained > 0 then
			remote:FireClient(player, gained * shown, false)
		end
		if bonus > 0 then
			remote:FireClient(player, bonus * shown, true)
		end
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
