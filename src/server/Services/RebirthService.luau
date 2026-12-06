--!strict
-- RebirthService: checks the current rebirth level. Resets Trained and XP/level; keeps
-- coins, molds, spores, zone unlocks and the rebirth count (+1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local GameConfig = require(Shared.Config.GameConfig)
local Progression = require(Shared.Core.Progression)
local Strength = require(Shared.Core.Strength)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local RebirthService = {}

local function rebirth(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	if not Progression.canRebirth(d.level, d.rebirths) then
		PlayerService.notify(player, `Rebirth needs Level {Progression.rebirthLevel(d.rebirths)}.`)
		return
	end
	d.rebirths += 1
	d.trainedIS = GameConfig.player.startingTrained
	d.xp = 0
	d.level = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		Assets.playEffect("fx_rebirth", root)
	end
	PlayerService.playSound(player, "sfx_rebirth")
	local bonus = math.round(d.rebirths * Strength.REBIRTH_BONUS * 100)
	PlayerService.notify(
		player,
		`Rebirth {d.rebirths}! Training now gives +{bonus}% more strength.`
	)
	DataService.changed(player)
end

function RebirthService.start()
	-- Holding the prompt for 2 seconds is the confirmation.
	for _, station in WorldService.stations.rebirth do
		local prompt = WorldService.prompt(station, "Rebirth", "Rebirth Station")
		prompt.HoldDuration = 2
		prompt.Triggered:Connect(rebirth)
	end
	Net.onServer("Rebirth", 1, function(player)
		rebirth(player)
	end)
end

return RebirthService
