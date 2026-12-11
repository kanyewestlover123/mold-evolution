--!strict
-- DevService: Studio-only QA hook. NEVER exists on a live server.
--
-- Creates ServerStorage/DevCommand (a BindableFunction). Clients cannot see
-- ServerStorage, so no player can call it, and it is not created at all
-- unless RunService:IsStudio(). Use it from the Studio command bar (server
-- view) or MCP to set up test states quickly:
--
--   game.ServerStorage.DevCommand:Invoke("coins", 100000)
--   game.ServerStorage.DevCommand:Invoke("xp", 99999)     -- jumps to Level 100
--   game.ServerStorage.DevCommand:Invoke("trained", 5000)
--   game.ServerStorage.DevCommand:Invoke("rebirths", 500) -- opens every training tier
--   game.ServerStorage.DevCommand:Invoke("clear", 5)      -- zonesCleared = 5
--   game.ServerStorage.DevCommand:Invoke("zone", 5)       -- start a run in Zone 5
--   game.ServerStorage.DevCommand:Invoke("mold", 3)       -- own and wear mold 3
--   game.ServerStorage.DevCommand:Invoke("world", 2)      -- go to World 2's hub (no unlock check)
--   game.ServerStorage.DevCommand:Invoke("playtime", 60)  -- 60 more minutes toward the playtime gifts
--   game.ServerStorage.DevCommand:Invoke("skipboosts", 4) -- run timed boosts down by 4 minutes
--   game.ServerStorage.DevCommand:Invoke("newgifts")      -- replace the gift set as if its 20 hours were up
--   game.ServerStorage.DevCommand:Invoke("dump")          -- returns a summary
--
-- Applies to the first player in the server (Studio solo testing).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage:WaitForChild("Shared").Config.Balance)
local Molds = require(ReplicatedStorage:WaitForChild("Shared").Core.Molds)
local Worlds = require(ReplicatedStorage:WaitForChild("Shared").Core.Worlds)
local Economy = require(ReplicatedStorage:WaitForChild("Shared").Core.Economy)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local RewardService = require(script.Parent.RewardService)
local ZoneService = require(script.Parent.ZoneService)

local DevService = {}

local function handle(cmd: string, amount: number?): any
	local player = Players:GetPlayers()[1]
	local d = player and DataService.get(player)
	if not player or not d then
		return "no loaded player"
	end
	local n = amount or 0
	if cmd == "coins" then
		d.coins = Economy.cleanCoins(d.coins + n)
	elseif cmd == "xp" then
		PlayerService.addXp(player, n)
	elseif cmd == "trained" then
		d.trainedIS += n
	elseif cmd == "rebirths" then
		d.rebirths = math.max(0, math.floor(n)) -- opens training tiers
	elseif cmd == "clear" then
		d.zonesCleared = math.clamp(math.floor(n), 0, #Balance.zones)
	elseif cmd == "zone" then
		ZoneService.devEnter(player, math.clamp(math.floor(n), 1, #Balance.zones))
	elseif cmd == "world" then
		local w = math.floor(n)
		if not Worlds.get(w) then
			return `no world {w}`
		end
		ZoneService.devWorld(player, w)
	elseif cmd == "mold" then
		local mold = Molds.list[math.clamp(math.floor(n), 1, Molds.count)]
		d.ownedMolds[mold.id] = true
		d.equippedMold = mold.id
		PlayerService.refreshAppearance(player)
	elseif cmd == "playtime" then
		RewardService.devAddPlaytime(player, n * 60)
	elseif cmd == "skipboosts" then
		RewardService.devSkipBoosts(player, n * 60)
	elseif cmd == "newgifts" then
		RewardService.devExpire(player)
	elseif cmd ~= "dump" then
		return `unknown command {cmd}`
	end
	DataService.changed(player)
	local spores = 0
	for _, byVariant in d.spores do
		for _, c in byVariant do
			spores += c
		end
	end
	return {
		coins = d.coins,
		level = d.level,
		xp = d.xp,
		rebirths = d.rebirths,
		trainedIS = d.trainedIS,
		is = PlayerService.infectionStrength(player),
		zonesCleared = d.zonesCleared,
		spores = spores,
		equipped = #d.equippedSpores,
		mold = d.equippedMold,
		world = player:GetAttribute("World"),
	}
end

function DevService.start()
	if not RunService:IsStudio() then
		return
	end
	local fn = Instance.new("BindableFunction")
	fn.Name = "DevCommand"
	fn.OnInvoke = handle
	fn.Parent = ServerStorage
	print("[DevService] Studio only: ServerStorage.DevCommand ready")
end

return DevService
