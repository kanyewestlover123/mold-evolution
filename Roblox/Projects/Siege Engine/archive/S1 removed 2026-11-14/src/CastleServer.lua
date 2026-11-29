--!strict
-- CastleServer: every player's own castles.
-- Changed after the M3 playtest: ONE castle per band, no HP. Any shot that
-- reaches a band flies straight into that band's castle and breaks it.
-- Only the owner sees their castles (CastleClient draws them on the owner's screen).
--
-- Messages to the owner on the Game remote:
--   "Castles" { {id, band, alive} ... }   (the full list)
--   "CastleRespawn" id

local Players = game:GetService("Players")

local CastleServer = {}

export type Castle = {
	id: string,
	band: number,
	spot: Vector3,
	hit: Vector3,
	alive: boolean,
	token: number,
}

local Config: any
local GameMath: any
local remote: RemoteEvent
local castles: { [Player]: { Castle } } = {}

local function listFor(player: Player): { any }
	local out = {}
	for _, c in castles[player] or {} do
		table.insert(out, { id = c.id, band = c.band, alive = c.alive })
	end
	return out
end

function CastleServer.SendAll(player: Player)
	if castles[player] then
		remote:FireClient(player, "Castles", listFor(player))
	end
end

local function create(player: Player)
	local list: { Castle } = {}
	for band = 1, #Config.Bands do
		table.insert(list, {
			id = "Castle" .. band,
			band = band,
			spot = GameMath.castleSpot(Config, band),
			hit = GameMath.castleHitPoint(Config, band),
			alive = true,
			token = 0,
		})
	end
	castles[player] = list
	CastleServer.SendAll(player)
end

local function respawnNow(player: Player, c: Castle)
	c.token += 1
	c.alive = true
	remote:FireClient(player, "CastleRespawn", c.id)
end

-- Which castle does a shot fly into? nil = none (short of the first band: it hits the ground).
-- starter = one of a brand new player's guaranteed Perfect shots (always the starter band).
-- A castle that's still broken from the last shot pops back instantly.
function CastleServer.PickTarget(player: Player, band: number, starter: boolean): Castle?
	local want = if starter then Config.Castles.StarterBand else band
	if want < 1 then
		return nil
	end
	for _, c in castles[player] or {} do
		if c.band == want then
			if not c.alive then
				respawnNow(player, c)
			end
			return c
		end
	end
	return nil
end

-- The ball reaches the castle: it always breaks.
function CastleServer.Hit(player: Player, c: Castle): any
	c.alive = false
	c.token += 1
	local token = c.token
	task.delay(Config.Castles.RespawnSeconds, function()
		if castles[player] and c.token == token and not c.alive then
			respawnNow(player, c)
		end
	end)
	return { id = c.id, broken = true }
end

function CastleServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any)
	Config = config
	GameMath = gameMath
	remote = gameRemote
	playerData.OnReady(function(player: Player)
		create(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		castles[p] = nil
	end)
end

return CastleServer
