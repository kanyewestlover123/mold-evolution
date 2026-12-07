--!strict
-- +1 Mold Evolution - client entry point. Boot only; logic lives in Controllers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.GameConfig)

Players.LocalPlayer.CameraMaxZoomDistance = GameConfig.player.cameraMaxZoom

local ProximityPromptService = game:GetService("ProximityPromptService")

local ClientState = require(script:WaitForChild("ClientState"))
local Controllers = script:WaitForChild("Controllers")
local HudController = require(Controllers:WaitForChild("HudController"))
local HatchController = require(Controllers:WaitForChild("HatchController"))

ClientState.start()

-- Purchase and rebirth sounds the server sends to this player only.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
task.spawn(function()
	local sfx = Net.client("Sfx")
	if sfx then
		sfx.OnClientEvent:Connect(function(soundId: unknown)
			if typeof(soundId) == "string" and Assets.exists(soundId) then
				Assets.playSound(soundId)
			end
		end)
	end
end)

for _, name in
	{
		"HudController",
		"FightController",
		"MoldEffectsController",
		"AbsorbController",
		"SparkleController",
		"SpinController",
		"ExpeditionController",
		"InventoryController",
		"HatchController",
		"StoreController",
		"TeleportController",
		"RewardsController",
		"SignController",
	}
do
	local ok, err = pcall(function()
		(require(Controllers:WaitForChild(name)) :: any).start()
	end)
	if not ok then
		warn(`[Boot] {name}.start failed: {err}`)
	end
end

-- Prompts tagged with OpenUi open that screen locally (the server handles the
-- prompt's own action, if it has one).
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local ui = prompt:GetAttribute("OpenUi")
	if typeof(ui) ~= "string" then
		return
	end
	local egg = prompt:GetAttribute("EggIndex")
	if typeof(egg) == "number" then
		HatchController.setEgg(egg)
	end
	HudController.open(ui)
end)

print("[Mold Evolution] Client started - BUILD combined-handoff")
