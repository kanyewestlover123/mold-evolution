-- Siege Engine Studio toolbar.
-- "Rebuild Map" builds Green Valley in the editor so you can fly around it without pressing Play.
-- (The game also rebuilds the map by itself every time you press Play.)

local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("Siege Engine")
local button = toolbar:CreateButton("SiegeRebuildMap", "Build Green Valley in the editor from Config", "", "Rebuild Map")
button.ClickableWhenViewportHidden = true

-- require a fresh copy each click so the latest code and Config are used
local function fresh(module: Instance?): any
	assert(module and module:IsA("ModuleScript"), "Missing module. Is Rojo connected?")
	return require(module:Clone() :: ModuleScript)
end

button.Click:Connect(function()
	button:SetActive(false)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")

	local recording = ChangeHistoryService:TryBeginRecording("Rebuild Map")
	local ok, err = pcall(function()
		local Config = fresh(ReplicatedStorage:FindFirstChild("Config"))
		local Format = fresh(ReplicatedStorage:FindFirstChild("Format"))
		local MapBuilder = fresh(ServerScriptService:FindFirstChild("MapBuilder"))
		local started = os.clock()
		MapBuilder.Build(Config, Format)
		print(string.format("[Siege Engine] Map rebuilt in the editor (%.2f s)", os.clock() - started))
	end)
	if recording then
		ChangeHistoryService:FinishRecording(recording, if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel)
	end
	if not ok then
		warn("[Siege Engine] Rebuild Map failed: " .. tostring(err))
	end
end)
