--!strict
-- TrainingService: one rep per prompt use on a training object.
-- Gain per rep = tier multiplier x base gain x training boost (Core/Progression).
-- The server checks the tier gate, the distance and a reps-per-second ceiling.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Progression = require(Shared.Core.Progression)
local Economy = require(Shared.Core.Economy)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local TrainingService = {}

local lastRep: { [Player]: number } = {}
local MIN_GAP = 1 / GameConfig.training.maxRepsPerSecond

local function rep(player: Player, obj: any, stand: Model)
	local d = DataService.get(player)
	if not d then
		return
	end
	local now = os.clock()
	if lastRep[player] and now - lastRep[player] < MIN_GAP then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	if (root.Position - stand:GetPivot().Position).Magnitude > GameConfig.training.maxDistance then
		return
	end
	if not Progression.canUseTraining(obj, d.rebirths, d.purchases.vip) then
		if obj.vipOnly then
			PlayerService.notify(player, "The VIP Spore Altar is for VIP owners.")
		else
			PlayerService.notify(player, `{obj.name} needs {obj.rebirthsNeeded} rebirths.`)
		end
		return
	end
	lastRep[player] = now
	local boost = Economy.boostMultiplier(d.purchases.trainingBoostSteps)
	d.trainedIS += Progression.gainPerRep(obj.perRep, Balance.params.baseGainPerRep, boost)
	DataService.changed(player)
end

function TrainingService.start()
	for i, obj in Balance.training do
		local stand = WorldService.trainingStands[tostring(i)]
		local prompt = WorldService.prompt(stand, "Train", obj.name)
		prompt.Triggered:Connect(function(player)
			rep(player, obj, stand)
		end)
	end
	local vipStand = WorldService.trainingStands.vip
	local prompt = WorldService.prompt(vipStand, "Train", Balance.vipTraining.name)
	prompt.Triggered:Connect(function(player)
		rep(player, Balance.vipTraining, vipStand)
	end)

	Players.PlayerRemoving:Connect(function(p)
		lastRep[p] = nil
	end)
end

return TrainingService
