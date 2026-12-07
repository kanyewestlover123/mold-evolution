--!strict
-- +1 Mold Evolution - server entry point. Boot only; logic lives in Services.
-- Order matters: data first, then stats, then the world, then the systems that
-- attach prompts to the world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
Net.createAll()

local Services = script:WaitForChild("Services")
local order = {
	"DataService",
	"PlayerService",
	"WorldService",
	"TrainingService",
	"ShopService",
	"SporeService",
	"RebirthService",
	"ZoneService",
	"RewardService",
	"StoreService",
	"DevService", -- Studio only, does nothing on live servers
}

for _, name in order do
	local module = Services:FindFirstChild(name)
	assert(module and module:IsA("ModuleScript"), `missing service {name}`)
	local service = require(module) :: any
	local ok, err = pcall(service.start)
	if not ok then
		warn(`[Boot] {name}.start failed: {err}`)
	end
end

-- BUILD STAMP. If this exact line is not in Output on Play, Studio is NOT
-- running the code on disk: check the Rojo plugin is connected and syncing.
print("[Mold Evolution] Server started - BUILD combined-handoff")
