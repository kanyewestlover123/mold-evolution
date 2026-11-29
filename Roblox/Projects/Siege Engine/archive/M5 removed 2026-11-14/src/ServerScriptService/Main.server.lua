-- Main server script. Runs when the game starts.
-- M1: builds the map fresh from Config every time, so Config changes always show up.
-- M2: gives each player a plot and runs the shared slingshot launch.
-- M3: saving, per-player castles, critters, the pen and income.
-- After the M3 playtest: one castle per band, critters are carried home and placed by hand.
-- M4: the Ball Shop, crank station upgrades, and crank training.
-- M5: the onboarding guide, the critter Index, the friend boost and the leaderboards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Plots = require(script.Parent:WaitForChild("Plots"))
local LaunchServer = require(script.Parent:WaitForChild("LaunchServer"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local CastleServer = require(script.Parent:WaitForChild("CastleServer"))
local CritterServer = require(script.Parent:WaitForChild("CritterServer"))
local Pose = require(script.Parent:WaitForChild("Pose"))
local ShopServer = require(script.Parent:WaitForChild("ShopServer"))
local TrainingServer = require(script.Parent:WaitForChild("TrainingServer"))
local ProgressServer = require(script.Parent:WaitForChild("ProgressServer"))
local LeaderboardServer = require(script.Parent:WaitForChild("LeaderboardServer"))

local started = os.clock()
local map = MapBuilder.Build(Config, Format)
print(string.format("[Siege Engine] Map built in %.2f s", os.clock() - started))

-- the M3 remote: castles, critters, pen and the My Critters panel
local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local gameRemote = remotes:FindFirstChild("Game") or Instance.new("RemoteEvent")
gameRemote.Name = "Game"
gameRemote.Parent = remotes

Plots.Start(map)
CastleServer.Start(Config, GameMath, gameRemote, PlayerData)
CritterServer.Start(Config, GameMath, gameRemote, PlayerData, Plots, map, Pose)
LaunchServer.Start(Config, LaunchMath, map, { Data = PlayerData, Castles = CastleServer, Critters = CritterServer, GameMath = GameMath, Pose = Pose })
ShopServer.Start(Config, GameMath, gameRemote, PlayerData, Plots, map, MapBuilder, Format)
TrainingServer.Start(Config, GameMath, gameRemote, PlayerData, Plots)
ProgressServer.Start(Config, GameMath, PlayerData, Format)
LeaderboardServer.Start(Config, PlayerData, Format, map)
PlayerData.Start(Config) -- last, so everything above hears each player's data arrive

-- a phone that starts late asks for its castles again
gameRemote.OnServerEvent:Connect(function(player, action)
	if action == "Hello" then
		CastleServer.SendAll(player)
	end
end)
