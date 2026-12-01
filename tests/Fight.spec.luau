--!strict
local Aura = require("../src/shared/Core/Aura")
local Fight = require("../src/shared/Core/Fight")
local Patterns = require("../src/shared/Core/Patterns")
local Balance = require("../src/shared/Config/Balance")
local GameConfig = require("../src/shared/Config/GameConfig")

local zone = Balance.zones[1]
local counts = { small = 4, medium = 2, boss = 1 }
local radii = GameConfig.units.radius
local rules = {
	auraRadius = 10,
	bodyRadius = 1.5,
	invulnerableSeconds = 1,
	spawnProtectSeconds = 2,
}

-- All units parked far away except the ones listed, which sit at (x, 0).
local function layout(near: { [number]: number }): ({ number }, { number })
	local xs, zs = {}, {}
	for i = 1, 7 do
		xs[i] = near[i] or 1000
		zs[i] = 0
	end
	return xs, zs
end

return {
	["7 units: 4 small, 2 medium, 1 boss"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		assert(#s.units == 7)
		assert(
			s.units[1].kind == "small" and s.units[5].kind == "medium" and s.units[7].kind == "boss"
		)
	end,

	["aura drains IS per second; a unit whose body is outside the aura is untouched"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local xs, zs = layout({ [1] = 6, [2] = 12.01 })
		Fight.step(s, 0, 1, 0, 0, xs, zs, 30, rules)
		assert(s.units[1].health == 70, `got {s.units[1].health}`)
		assert(s.units[2].health == 100)
	end,

	["unit on the aura edge counts as inside"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local xs, zs = layout({ [1] = 12 })
		Fight.step(s, 0, 1, 0, 0, xs, zs, 5, rules)
		assert(s.units[1].health == 95)
	end,

	["empty bar = infected, and infected units stop hurting"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local xs, zs = layout({ [1] = 0 })
		local ev = Fight.step(s, 0, 1, 0, 0, xs, zs, 1000, rules)
		assert(s.units[1].infected and ev[1].kind == "infected")
		assert(s.health == 100, "an infected unit on top of you does no damage")
	end,

	["touching hurts by the unit's share, then invulnerability"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local xs, zs = layout({ [1] = 2 })
		Fight.step(s, 10, 0.05, 0, 0, xs, zs, 0, rules)
		assert(math.abs(s.health - 92) < 1e-9, `got {s.health}`)
		Fight.step(s, 10.5, 0.05, 0, 0, xs, zs, 0, rules)
		assert(math.abs(s.health - 92) < 1e-9, "inside invulnerability window")
		Fight.step(s, 11, 0.05, 0, 0, xs, zs, 0, rules)
		assert(math.abs(s.health - 84) < 1e-9)
	end,

	["overlapping units: only the biggest hit lands"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local xs, zs = layout({ [1] = 1, [7] = 1 })
		Fight.step(s, 0, 0.05, 0, 0, xs, zs, 0, rules)
		assert(math.abs(s.health - 80) < 1e-9, `boss share 20%, got {s.health}`)
	end,

	["disinfected: full bar, infected stay infected, partial progress resets"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		s.units[2].infected = true
		s.units[2].health = 0
		s.units[3].health = 10
		s.health = 5
		local xs, zs = layout({ [1] = 2 })
		local ev = Fight.step(s, 0, 0.05, 0, 0, xs, zs, 0, rules)
		assert(ev[#ev].kind == "disinfected")
		assert(s.health == 100)
		assert(s.units[2].infected)
		assert(s.units[3].health == s.units[3].maxHealth)
	end,

	["boss alone cannot clear; the final enemy refills health and clears once"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		s.health = 40
		local xs, zs = layout({ [7] = 8 })
		local first = Fight.step(s, 0, 1, 0, 0, xs, zs, 1e9, rules)
		assert(s.units[7].infected and not s.cleared and #first == 1)
		assert(s.health == 40)
		xs, zs = layout({ 8, 8, 8, 8, 8, 8 })
		local last = Fight.step(s, 1, 1, 0, 0, xs, zs, 1e9, rules)
		assert(s.cleared and last[#last].kind == "cleared" and s.health == 100)
		assert(#Fight.step(s, 2, 1, 0, 0, xs, zs, 1e9, rules) == 0)
	end,

	["the starter aura can infect the first boss at the edge of its body"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local starterRules = table.clone(rules)
		starterRules.auraRadius = Aura.radius(1)
		local reach = starterRules.auraRadius + radii.boss
		local damage = Aura.damage(5000, 1, 1, zone.bossHealth)
		local xs, zs = layout({ [7] = reach + 0.01 })
		Fight.step(s, 0, 0.1, 0, 0, xs, zs, damage, starterRules)
		assert(s.units[7].health == zone.bossHealth)
		xs[7] = reach
		Fight.step(s, 0.1, 0.1, 0, 0, xs, zs, damage, starterRules)
		assert(s.units[7].health < zone.bossHealth)
		Fight.step(s, 0.2, 0.1, 0, 0, xs, zs, damage, starterRules)
		assert(s.units[7].infected and s.health == 100)
	end,

	["40 IS takes almost fourteen seconds of aura contact to infect the first boss"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		local xs, zs = layout({ [7] = 9 })
		local damage = Aura.damage(40, 1, 1, zone.bossHealth)
		Fight.step(s, 0, 13, 0, 0, xs, zs, damage, rules)
		assert(s.units[7].health == 46)
		Fight.step(s, 13, 1, 0, 0, xs, zs, damage, rules)
		assert(s.units[7].infected)
	end,

	["no regeneration: standing still for a minute heals nothing"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		s.health = 50
		s.units[1].health = 40
		local xs, zs = layout({})
		for t = 1, 600 do
			Fight.step(s, t * 0.1, 0.1, 0, 0, xs, zs, 0, rules)
		end
		assert(s.health == 50 and s.units[1].health == 40)
	end,

	["after being disinfected there is spawn protection, then hits land again"] = function()
		local s = Fight.new(zone, counts, radii, 100)
		s.health = 5
		local xs, zs = layout({ [1] = 2 })
		Fight.step(s, 10, 0.05, 0, 0, xs, zs, 0, rules)
		assert(s.health == 100)
		Fight.step(s, 11.9, 0.05, 0, 0, xs, zs, 0, rules)
		assert(s.health == 100, "still protected")
		Fight.step(s, 12, 0.05, 0, 0, xs, zs, 0, rules)
		assert(s.health < 100, "protection ended")
	end,

	["no unit in any pattern can touch a player standing at the entrance"] = function()
		-- Found in the first playtest: the entrance sat inside a unit lane.
		local W = GameConfig.world
		local half = W.arenaSize / 2
		local unitHalf = half - W.unitMargin
		local entranceZ = half - W.entranceInset
		local biggest = math.max(radii.small, radii.medium, radii.boss)
		local reach = biggest + GameConfig.player.bodyRadius
		for _, name in Patterns.names do
			for t = 0, 300, 0.25 do
				for i = 1, 7 do
					local x, z = Patterns.position(name, i, 7, t, 0.3)
					local dx, dz = x * unitHalf, z * unitHalf - entranceZ
					assert(
						dx * dx + dz * dz > reach * reach,
						`{name} unit {i} reaches the entrance at t={t}`
					)
				end
			end
		end
	end,

	["every pattern keeps every unit inside the arena for 10 minutes"] = function()
		for _, name in Patterns.names do
			for t = 0, 600, 0.37 do
				for i = 1, 7 do
					local x, z = Patterns.position(name, i, 7, t, 0.25)
					assert(math.abs(x) <= 1 and math.abs(z) <= 1, `{name} unit {i} at t={t}`)
					assert(x == x and z == z, `{name} produced NaN`)
				end
			end
		end
	end,

	["patterns are deterministic (server and client agree)"] = function()
		for _, name in Patterns.names do
			local x1, z1 = Patterns.position(name, 3, 7, 123.456, 0.2)
			local x2, z2 = Patterns.position(name, 3, 7, 123.456, 0.2)
			assert(x1 == x2 and z1 == z2, name)
		end
	end,

	["units actually move"] = function()
		for _, name in Patterns.names do
			local x1, z1 = Patterns.position(name, 2, 7, 10, 0.2)
			local x2, z2 = Patterns.position(name, 2, 7, 13, 0.2)
			assert(x1 ~= x2 or z1 ~= z2, `{name} is stationary`)
		end
	end,
}
