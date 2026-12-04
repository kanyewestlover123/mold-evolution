--!strict
-- Molds: the molds that are in the game right now.
--
-- The sheet (Balance.molds) keeps all 20. Lord parked molds 11-20 on
-- 4 December 2026 for later, so only the first GameConfig.molds.activeCount
-- are sold, worn and counted for aura size and zone tiers. Their art and
-- manifest rows stay; raising activeCount brings them back with no other change.
local Balance = if script
	then require(script.Parent.Parent.Config.Balance)
	else require("../Config/Balance")
local GameConfig = if script
	then require(script.Parent.Parent.Config.GameConfig)
	else require("../Config/GameConfig")

local Molds = {}

local count = math.clamp(GameConfig.molds.activeCount, 1, #Balance.molds)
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
