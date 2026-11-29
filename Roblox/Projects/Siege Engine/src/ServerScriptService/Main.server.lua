-- Main server script. Runs when the game starts.
-- M1: builds the map fresh from Config every time, so Config changes always show up.
-- M2: gives each player a plot and runs the shared throw spot.
-- M3: saving, critters, the pen and income.
-- M4: the Seed Shop (was the Ball Shop), crank station upgrades, and crank training.
-- Addendum 1, A1: the long valley, distance signs, streaming, retuned training.
-- Throw Seeds for Plants, S1: castles and the slingshot are gone. Seeds are
-- thrown by hand, fly free down the six repainted zones, and a critter pops out
-- where the seed lands (S2 turns that into the plant growth reveal).
-- S7: mutations and server-wide weather events (WeatherServer).
-- S8: quests (QuestServer), the Index, the three leaderboards (LeaderboardServer)
-- and server messages for Divine or rarer plants.
-- S9: gamepasses and dev products (MonetizationServer); plants can be put in and
-- out of your hands, and holding one never stops you throwing.
-- S10: sounds (SoundClient on each phone; SoundServer saves the on/off choice).
-- 2026-11-19: the admin panel and OWNER sign (AdminServer).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Plots = require(script.Parent:WaitForChild("Plots"))
local LaunchServer = require(script.Parent:WaitForChild("LaunchServer"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local CritterServer = require(script.Parent:WaitForChild("CritterServer"))
local Pose = require(script.Parent:WaitForChild("Pose"))
local ShopServer = require(script.Parent:WaitForChild("ShopServer"))
local TrainingServer = require(script.Parent:WaitForChild("TrainingServer"))
local WeatherServer = require(script.Parent:WaitForChild("WeatherServer"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local QuestServer = require(script.Parent:WaitForChild("QuestServer"))
local LeaderboardServer = require(script.Parent:WaitForChild("LeaderboardServer"))
local MonetizationServer = require(script.Parent:WaitForChild("MonetizationServer"))
local SoundServer = require(script.Parent:WaitForChild("SoundServer"))
local AdminServer = require(script.Parent:WaitForChild("AdminServer"))

local started = os.clock()
local map = MapBuilder.Build(Config, Format)
print(string.format("[Throw Seeds] Map built in %.2f s", os.clock() - started))

-- Addendum 1: the long valley needs streaming on phones (set in default.project.json)
if not game:GetService("Workspace").StreamingEnabled then
	warn("[Throw Seeds] Streaming is off, so phones load the whole long valley at once. Restart Start Siege Engine.bat, reconnect Rojo, then File > Save to File.")
end

-- the M3 remote: critters, pen, shop and the My Critters panel
local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local gameRemote = remotes:FindFirstChild("Game") or Instance.new("RemoteEvent")
gameRemote.Name = "Game"
gameRemote.Parent = remotes

-- S23: player walk speed (Config.Player.WalkSpeed)
do
	local Players = game:GetService("Players")
	local speed = (Config.Player and Config.Player.WalkSpeed) or 16
	game:GetService("StarterPlayer").CharacterWalkSpeed = speed
	local function apply(char: Model)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum and hum:IsA("Humanoid") then
			hum.WalkSpeed = speed
		end
	end
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(apply)
		if p.Character then task.spawn(apply, p.Character) end
	end)
	for _, p in Players:GetPlayers() do
		p.CharacterAdded:Connect(apply)
		if p.Character then task.spawn(apply, p.Character) end
	end
end
Plots.Start(map)
-- S9: first, so each player's gamepasses are known before the garden and income use them
MonetizationServer.Start(Config, GameMath, gameRemote, PlayerData)
CritterServer.Start(Config, GameMath, gameRemote, PlayerData, Plots, map, Pose)
LaunchServer.Start(Config, LaunchMath, map, { Data = PlayerData, Critters = CritterServer, GameMath = GameMath, Plots = Plots })
ShopServer.Start(Config, GameMath, gameRemote, PlayerData, Plots, map, MapBuilder, Format)
TrainingServer.Start(Config, GameMath, gameRemote, PlayerData, Plots)
WeatherServer.Start(Config, GameMath, gameRemote) -- S7: weather events
CritterServer.SetWeather(WeatherServer.EventAt)
-- S8: quests hear what players do; Index, leaderboards and server messages
CritterServer.SetProgress(Progress)
LaunchServer.SetProgress(Progress)
ShopServer.SetProgress(Progress)
TrainingServer.SetProgress(Progress)
QuestServer.Start(Config, GameMath, gameRemote, PlayerData, Progress)
LeaderboardServer.Start(Config, Format, PlayerData)
MonetizationServer.SetServices({ Critters = CritterServer, Weather = WeatherServer })
LaunchServer.SetMonetization(MonetizationServer)
SoundServer.Start(gameRemote, PlayerData) -- S10: the saved sounds on/off setting
-- 2026-11-19: admin panel, the OWNER sign and plant gifts
AdminServer.Start(Config, GameMath, gameRemote, PlayerData, { Critters = CritterServer, Monetization = MonetizationServer, Weather = WeatherServer })
PlayerData.Start(Config) -- last, so everything above hears each player's data arrive
