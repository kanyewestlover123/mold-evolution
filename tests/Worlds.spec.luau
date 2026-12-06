--!strict
-- World 2 (CLAUDE.md "World 2: Planet Sterilia", decisions D1-D10): world ranges,
-- global mold tiers, the aura range, teleport and unlock across the world border.
local Aura = require("../src/shared/Core/Aura")
local Economy = require("../src/shared/Core/Economy")
local Molds = require("../src/shared/Core/Molds")
local Worlds = require("../src/shared/Core/Worlds")
local Balance = require("../src/shared/Config/Balance")
local Manifest = require("../src/shared/Config/Manifest")
local GameConfig = require("../src/shared/Config/GameConfig")

local function manifestIds(): { [string]: string }
	local ids = {}
	for _, e in Manifest do
		ids[e.id] = e.type
	end
	return ids
end

return {
	["each world is 20 zones and 10 molds, and matches the sheet's World column"] = function()
		assert(Worlds.count == 2)
		local nextZone, nextMold = 1, 1
		for w, def in Worlds.list do
			assert(def.firstZone == nextZone and def.lastZone - def.firstZone + 1 == 20, def.name)
			assert(def.firstMold == nextMold and def.lastMold - def.firstMold + 1 == 10, def.name)
			nextZone, nextMold = def.lastZone + 1, def.lastMold + 1
			for zone = def.firstZone, def.lastZone do
				assert(Balance.zones[zone].world == w, `zone {zone} sheet world`)
				assert(Worlds.ofZone(zone) == w)
			end
		end
		assert(nextZone - 1 == #Balance.zones and nextMold - 1 == #Balance.molds)
		assert(Worlds.ofZone(0) == nil and Worlds.ofZone(41) == nil)
		assert(Worlds.zoneInWorld(21) == 1 and Worlds.zoneInWorld(40) == 20)
		assert(Worlds.isFirstZone(1) and Worlds.isFirstZone(21) and not Worlds.isFirstZone(20))
		assert(Worlds.isLastZone(20) and Worlds.isLastZone(40) and not Worlds.isLastZone(21))
	end,

	["World 2 is Planet Sterilia at (4000, 0, 0); hubs are told apart by X"] = function()
		local w2 = Worlds.list[2]
		assert(w2.name == "Planet Sterilia" and w2.originX == 4000 and w2.originZ == 0)
		assert(Worlds.atX(0) == 1 and Worlds.atX(-80) == 1 and Worlds.atX(1999) == 1)
		assert(Worlds.atX(4000) == 2 and Worlds.atX(3930) == 2 and Worlds.atX(2001) == 2)
	end,

	["all 20 molds are active; each hub sells its own 10 (D5)"] = function()
		assert(Molds.count == 20)
		local w1, w2 = Molds.forWorld(1), Molds.forWorld(2)
		assert(#w1 == 10 and #w2 == 10)
		assert(w1[1].id == "mold_01_bread" and w1[10].index == 10)
		assert(w2[1].index == 11 and w2[10].index == 20)
		assert(Worlds.ofMold(10) == 1 and Worlds.ofMold(11) == 2 and Worlds.ofMold(20) == 2)
		assert(#Molds.forWorld(3) == 0)
	end,

	["aura runs from mold 1 to mold 20 (D4)"] = function()
		local P = GameConfig.player
		assert(Aura.radius(1) == P.minAuraRadius and Aura.radius(20) == P.auraRadius)
		assert(Aura.radius(10) < P.auraRadius, "mold 10 is no longer the biggest aura")
		assert(Aura.tier("mold_20_king_cosmic") == 20 and Aura.tier("mold_11_purple") == 11)
	end,

	["recommended tiers step through each world's own molds"] = function()
		assert(Aura.recommendedTier(1) == 1 and Aura.recommendedTier(20) == 10)
		assert(Aura.recommendedTier(21) == 11 and Aura.recommendedTier(22) == 11)
		assert(Aura.recommendedTier(23) == 12 and Aura.recommendedTier(40) == 20)
		for zone in Balance.zones do
			local def = Worlds.list[Worlds.ofZone(zone) :: number]
			local tier = Aura.recommendedTier(zone)
			assert(tier >= def.firstMold and tier <= def.lastMold, `zone {zone}`)
		end
	end,

	["a World 1 mold in World 2 is weaker but never blocked (D3)"] = function()
		local factor = GameConfig.fight.underTierDamageFactor
		local top1 = Aura.damage(1e9, 10, 21)
		assert(math.abs(top1 - Aura.damage(1e9, 11, 21) * factor) < 1e-3)
		local bread = Aura.damage(1e9, 1, 40)
		assert(bread > 0 and Aura.damage(2e9, 1, 40) == 2 * bread, "a penalty, never a cap")
	end,

	["World 2 opens when Zone 20 is cleared, and stays open (D1, D7)"] = function()
		assert(Worlds.unlocked(1, 0))
		assert(not Worlds.unlocked(2, 19) and Worlds.unlocked(2, 20) and Worlds.unlocked(2, 37))
		assert(not Worlds.unlocked(3, 40), "no World 3")
	end,

	["teleport crosses the world border: Zone 21 needs Zone 20 cleared"] = function()
		local zones, factor = Balance.zones, GameConfig.teleport.priceFactor
		local price = Economy.teleportPrice(21, zones, factor) :: number
		assert(price == math.floor(zones[20].coinsPerClear * factor))
		local ok, why = Economy.canTeleport(21, 19, price, zones, factor)
		assert(not ok and why == "locked")
		assert(Economy.canTeleport(21, 20, price, zones, factor))
		assert(Economy.teleportPrice(40, zones, factor) ~= nil)
	end,

	["every World 2 zone has its arena, portal, 3 units, attack effect and pattern"] = function()
		local ids = manifestIds()
		for zone = 21, 40 do
			local z = Balance.zones[zone]
			assert(ids[z.id] == "zone_arena" and ids[z.portalId] == "zone_portal", z.id)
			for _, kind in { "small", "medium", "boss" } do
				assert(ids[z.unitIds[kind]] == "unit", z.unitIds[kind])
			end
			assert(ids[z.attackFxId] == "effect", z.attackFxId)
			assert(GameConfig.zonePatterns[zone] ~= nil, `pattern for zone {zone}`)
		end
		assert(
			GameConfig.zonePatterns[40].pattern == "combined",
			"the last zone combines all patterns"
		)
	end,

	["each world's hub art and the World Portal are in the manifest"] = function()
		local ids = manifestIds()
		for _, def in Worlds.list do
			for _, piece in { "fuse_station", "rebirth_station", "teleport_station" } do
				assert(ids[def.hubPrefix .. piece] == "hub", def.hubPrefix .. piece)
			end
		end
		assert(ids[GameConfig.worldPortal.id] == "hub")
		for _, id in { "hub2_ground", "hub2_mold_shop", "hub2_egg_area" } do
			assert(ids[id] == "hub", id)
		end
	end,
}
