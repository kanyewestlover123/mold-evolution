--!strict
-- Worlds: which world a zone or mold belongs to, and who may travel there.
--
-- Pure rules over GameConfig.worlds (CLAUDE.md "World 2: Planet Sterilia").
-- Zones and molds are numbered globally: World 1 is zones 1-20 and molds 1-10,
-- World 2 is zones 21-40 and molds 11-20. A world opens once the last zone of the
-- world before it has been cleared in any run (D1), and stays open after a rebirth
-- because rebirth keeps zonesCleared (D7).
local GameConfig = if script
	then require(script.Parent.Parent.Config.GameConfig)
	else require("../Config/GameConfig")

local Worlds = {}

export type World = typeof(GameConfig.worlds[1])

Worlds.list = GameConfig.worlds
Worlds.count = #GameConfig.worlds

function Worlds.get(world: number): World?
	return Worlds.list[world]
end

--- The world that zone `zone` (global number) belongs to, or nil.
function Worlds.ofZone(zone: number): number?
	for w, def in Worlds.list do
		if zone >= def.firstZone and zone <= def.lastZone then
			return w
		end
	end
	return nil
end

--- The world whose shop sells mold `index` (its row in the Molds tab), or nil.
function Worlds.ofMold(index: number): number?
	for w, def in Worlds.list do
		if index >= def.firstMold and index <= def.lastMold then
			return w
		end
	end
	return nil
end

--- 1-based position of a zone inside its world (zone 21 -> 1), or nil.
function Worlds.zoneInWorld(zone: number): number?
	local w = Worlds.ofZone(zone)
	return if w then zone - Worlds.list[w].firstZone + 1 else nil
end

function Worlds.isFirstZone(zone: number): boolean
	local w = Worlds.ofZone(zone)
	return w ~= nil and Worlds.list[w].firstZone == zone
end

function Worlds.isLastZone(zone: number): boolean
	local w = Worlds.ofZone(zone)
	return w ~= nil and Worlds.list[w].lastZone == zone
end

--- Has a player with this many zones cleared opened `world`?
function Worlds.unlocked(world: number, zonesCleared: number): boolean
	if world == 1 then
		return true
	end
	local previous = Worlds.list[world - 1]
	return Worlds.list[world] ~= nil and previous ~= nil and zonesCleared >= previous.lastZone
end

--- The world whose origin is nearest to x (worlds sit thousands of studs apart
--- along X), used to tell which hub a player is standing in.
function Worlds.atX(x: number): number
	local best, bestDistance = 1, math.huge
	for w, def in Worlds.list do
		local d = math.abs(x - def.originX)
		if d < bestDistance then
			best, bestDistance = w, d
		end
	end
	return best
end

return Worlds
