--!strict
-- Molds: the molds that are in the game right now, and which world sells them.
--
-- The sheet (Balance.molds) keeps all 20. Each world in GameConfig.worlds sells
-- its own range (World 1: molds 1-10, World 2: molds 11-20). The molds of every
-- listed world are active: sold in their world's hub, wearable anywhere (D3),
-- and counted for aura size and zone tiers. Tiers are global: mold 11 is tier 11.
local Balance = if script
	then require(script.Parent.Parent.Config.Balance)
	else require("../Config/Balance")
local Worlds = if script then require(script.Parent.Worlds) else require("./Worlds")

local Molds = {}

local last = 1
for _, world in Worlds.list do
	last = math.max(last, world.lastMold)
end
local count = math.clamp(last, 1, #Balance.molds)
Molds.list = table.move(Balance.molds, 1, count, 1, {}) :: { typeof(Balance.molds[1]) }
Molds.count = count

local active: { [string]: number } = {}
for i, mold in Molds.list do
	active[mold.id] = i
end

function Molds.isActive(id: string): boolean
	return active[id] ~= nil
end

--- The mold's tier (1..count), or nil for a parked or unknown mold.
function Molds.tier(id: string): number?
	return active[id]
end

--- The molds sold in `world`'s hub, cheapest first.
function Molds.forWorld(world: number): { typeof(Balance.molds[1]) }
	local def = Worlds.get(world)
	if not def then
		return {}
	end
	return table.move(Molds.list, def.firstMold, math.min(def.lastMold, count), 1, {})
end

--- The best active mold in `owned` (a set of mold IDs). Falls back to mold 1.
function Molds.bestOwned(owned: { [string]: boolean }): string
	for i = count, 1, -1 do
		if owned[Molds.list[i].id] then
			return Molds.list[i].id
		end
	end
	return Molds.list[1].id
end

return Molds
