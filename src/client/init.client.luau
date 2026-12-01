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

for _, name in
	{
		"HudController",
		"FightController",
		"MoldEffectsController",
		"ExpeditionController",
		"InventoryController",
		"HatchController",
		"StoreController",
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
