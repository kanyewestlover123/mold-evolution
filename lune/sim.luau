--!strict
-- Progression report: `lune run sim` from the repository root.
-- Plays one free player through all 40 zones with the current config
-- (tests/ProgressionSim.luau) and prints when each milestone is reached.
-- The pass/fail gates on the same run are in tests/Progression.spec.luau.

local Sim = require("../tests/ProgressionSim")
local Balance = require("../src/shared/Config/Balance")

local r = Sim.run()

local function hours(s: number): string
	return string.format("%5.2f h", s / 3600)
end

print("Zone first clears (free player, no VIP, no boosts):")
for zone = 1, #Balance.zones do
	local s = r.firstClear[zone]
	if s then
		print(string.format("  zone %2d  %s  %s", zone, hours(s), Balance.zones[zone].name))
	end
end
print("Molds bought:")
for k = 2, #Balance.molds do
	local s = r.moldAt[k]
	if s then
		print(string.format("  mold %2d  %s  %s", k, hours(s), Balance.molds[k].name))
	end
end
local gaps = {}
local prev = 0
for i, s in r.rebirthAt do
	if i <= 12 then
		table.insert(gaps, string.format("%.1f", (s - prev) / 60))
	end
	prev = s
end
print(`Rebirths: {r.rebirths}. Minutes between the first ones: {table.concat(gaps, ", ")}`)
print(`Walls (training over {Sim.WALL_SECONDS / 60} min for one zone):`)
for _, w in r.walls do
	print(
		string.format(
			"  zone %2d  %.0f min  (mold %d, %d rebirths)",
			w.zone,
			w.minutes,
			w.mold,
			w.rebirths
		)
	)
end
print(
	string.format(
		"End: %s, %d zones, mold %d, spore power %.1f, most coins held %.3g, top strength %.3g",
		hours(r.seconds),
		r.zonesCleared,
		r.mold,
		r.sporePower,
		r.maxCoins,
		r.maxStrength
	)
)
