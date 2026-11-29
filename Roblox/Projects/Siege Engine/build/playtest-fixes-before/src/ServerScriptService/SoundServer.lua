--!strict
-- SoundServer (S10): the saved "sounds on/off" setting. The server never plays
-- sounds (SoundClient does, on each phone); it only keeps the choice.
--
-- Game remote:
--   phone -> server: "SetSound" true | false
-- Player attribute SoundOn (true / false), set when the save loads and after
-- every change. Saved as profile.SoundOn (old saves: nil = on).

local SoundServer = {}

local Data: any
-- S18: how many camera-shake choices there are (Config.CameraComfort; 3 if Config can't be reached, e.g. offline tests)
local SHAKE_LEVELS = 3
pcall(function()
	local cfg = require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Config"))
	SHAKE_LEVELS = #cfg.CameraComfort.Levels
end)

local function apply(player: Player, profile: any)
	player:SetAttribute("SoundOn", profile.SoundOn ~= false)
	-- S18: camera shake comfort (1 = full, 2 = low, 3 = none; Config.CameraComfort)
	local levels = SHAKE_LEVELS
	local level = if typeof(profile.ShakeLevel) == "number" then math.clamp(math.floor(profile.ShakeLevel), 1, levels) else 1
	player:SetAttribute("ShakeLevel", level)
end

-- S18: "SetShake" 1..3 (the SHAKE button under SOUND)
function SoundServer.SetShake(player: Player, level: any): boolean
	if typeof(level) ~= "number" or level ~= level then
		return false
	end
	local n = math.floor(level)
	if n < 1 or n > SHAKE_LEVELS then
		return false
	end
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	profile.ShakeLevel = n
	apply(player, profile)
	return true
end

function SoundServer.Set(player: Player, on: any): boolean
	if typeof(on) ~= "boolean" then
		return false
	end
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	profile.SoundOn = on
	apply(player, profile)
	return true
end

function SoundServer.Start(gameRemote: RemoteEvent, playerData: any)
	Data = playerData
	Data.OnReady(function(player: Player, profile: any)
		apply(player, profile)
	end)
	gameRemote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if action == "SetSound" then
			SoundServer.Set(player, arg)
		elseif action == "SetShake" then
			SoundServer.SetShake(player, arg)
		end
	end)
end

return SoundServer
