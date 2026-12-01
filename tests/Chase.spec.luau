--!strict
local Chase = require("../src/shared/Core/Chase")
local Fight = require("../src/shared/Core/Fight")
local Patterns = require("../src/shared/Core/Patterns")
local Balance = require("../src/shared/Config/Balance")
local GameConfig = require("../src/shared/Config/GameConfig")

local AI = GameConfig.units.ai
local P = GameConfig.player
local W = GameConfig.world
local bounds = Chase.arenaBounds(
	W.arenaSize,
	W.unitMargin,
	GameConfig.units.wallMargin,
	Patterns.LIMIT,
	W.entranceInset + AI.engagePad + P.auraRadius + GameConfig.units.radius.boss
)
local DT = 1 / GameConfig.fight.tickRate

type Spec = { kind: "small" | "medium" | "boss", radius: number }

local function specs(): { Spec }
	local list: { Spec } = {}
	for _ = 1, 4 do
		table.insert(list, { kind = "small", radius = GameConfig.units.radius.small })
	end
	for _ = 1, 2 do
		table.insert(list, { kind = "medium", radius = GameConfig.units.radius.medium })
	end
	table.insert(list, { kind = "boss", radius = GameConfig.units.radius.boss })
	return list
end

-- Units parked on a row along z = -20, far from a player near the entrance.
local function parkedPatrol(i: number, _t: number): (number, number)
	return -24 + i * 6, -20
end

-- Unit 4 alone at (0, -20); everyone else parked in the near corners, out of
-- aggro range of a player in the middle of the arena.
local function soloPatrol(i: number, _t: number): (number, number)
	if i == 4 then
		return 0, -20
	end
	return if i % 2 == 0 then -38 else 38, 22
end

local function newField(patrol: Chase.Patrol?): Chase.Field
	return Chase.new(patrol or parkedPatrol, bounds, AI, specs(), 1, 0)
end

local function allAlive(): { boolean }
	return table.create(7, true)
end

local function run(
	field: Chase.Field,
	from: number,
	seconds: number,
	px: number,
	pz: number
): number
	local t = from
	local alive = allAlive()
	for _ = 1, math.round(seconds / DT) do
		t += DT
		Chase.step(field, t, DT, px, pz, alive, true)
	end
	return t
end

local function count(field: Chase.Field, mode: Chase.Mode): number
	local n = 0
	for _, b in field.brains do
		if b.mode == mode then
			n += 1
		end
	end
	return n
end

local function near(a: number, b: number, eps: number): boolean
	return math.abs(a - b) <= eps
end

return {
	["nobody near: every unit follows its zone pattern exactly"] = function()
		local function moving(i: number, t: number): (number, number)
			return math.sin(t + i) * 10, math.cos(t * 0.7 + i) * 8
		end
		local f = newField(moving)
		local t = run(f, 0, 2, 0, 44) -- player at the entrance
		for i, b in f.brains do
			local x, z = moving(i, t)
			assert(near(b.x, x, 1e-6) and near(b.z, z, 1e-6), `unit {i} left its pattern`)
			assert(b.mode == "patrol")
		end
	end,

	["a player at the entrance is never chased"] = function()
		local f = newField()
		local half = W.arenaSize / 2
		run(f, 0, 5, 0, half - W.entranceInset)
		assert(count(f, "patrol") == 7)
	end,

	["at most maxEngaged units attack at once, nearest first"] = function()
		local f = newField()
		run(f, 0, 0.1, 0, -10)
		local engagedCount = 7 - count(f, "patrol")
		assert(engagedCount == AI.maxEngaged, `{engagedCount} engaged`)
		-- the three closest to (0, -10) on the row are units 3, 4, 5 (x = -6, 0, 6)
		for _, i in { 3, 4, 5 } do
			assert(f.brains[i].mode ~= "patrol", `unit {i} should engage`)
		end
	end,

	["a chasing unit closes in, never faster than its chase speed"] = function()
		local f = newField(soloPatrol)
		local alive = allAlive()
		local b = f.brains[4] -- small, at (0, -20)
		local t = 0
		local px, pz = 0, 10 -- 30 studs away, inside aggro
		local lastD = math.huge
		for _ = 1, 20 do
			local x0, z0 = b.x, b.z
			t += DT
			Chase.step(f, t, DT, px, pz, alive, true)
			local moved = math.sqrt((b.x - x0) ^ 2 + (b.z - z0) ^ 2)
			if b.mode == "chase" then
				assert(moved <= b.tuning.chaseSpeed * DT + 1e-6, `moved {moved}`)
			end
			local d = math.sqrt((px - b.x) ^ 2 + (pz - b.z) ^ 2)
			assert(d <= lastD + 1e-6, "chaser moved away")
			lastD = d
		end
		assert(lastD < 30, "never got closer")
	end,

	["chase speed stays under the player's walk speed in every zone"] = function()
		for zi, zp in GameConfig.zonePatterns do
			for _, kind in { "small", "medium", "boss" } do
				local speed = (AI :: any)[kind].chaseSpeed * zp.speed
				assert(
					speed < GameConfig.player.walkSpeed,
					`zone {zi} {kind} chases at {speed}, player walks {GameConfig.player.walkSpeed}`
				)
			end
		end
	end,

	["wind-up stands still, then the lunge follows the locked aim"] = function()
		local f = newField(soloPatrol)
		local b = f.brains[4]
		local alive = allAlive()
		-- Player just inside lunge range, straight ahead (+z).
		local px, pz = b.x, b.z + b.tuning.lungeRange - 1
		local t = DT
		Chase.step(f, t, DT, px, pz, alive, true) -- engage
		t += DT
		Chase.step(f, t, DT, px, pz, alive, true) -- in range: wind up
		assert(b.mode == "windup", `mode {b.mode}`)
		local x0, z0 = b.x, b.z
		-- Track the player while the aim is free...
		while t - b.modeAt < b.tuning.windup - AI.aimLock - DT do
			t += DT
			Chase.step(f, t, DT, px, pz, alive, true)
		end
		assert(b.x == x0 and b.z == z0, "moved during the wind-up")
		assert(near(b.aimX, 0, 1e-6) and near(b.aimZ, 1, 1e-6), "aim should point at the player")
		-- ...then sidestep after the lock: the aim must not follow.
		px += 8
		while b.mode == "windup" do
			t += DT
			Chase.step(f, t, DT, px, pz, alive, true)
		end
		assert(near(b.aimX, 0, 1e-6), "aim followed the player after the lock")
		assert(b.mode == "lunge")
		while b.mode == "lunge" do
			t += DT
			Chase.step(f, t, DT, px, pz, alive, true)
		end
		assert(b.mode == "recover")
		local travelled = math.sqrt((b.x - x0) ^ 2 + (b.z - z0) ^ 2)
		assert(near(travelled, b.tuning.lungeDistance, 0.01), `lunge went {travelled}`)
	end,

	["a sidestep after the aim locks dodges the lunge; standing still gets hit"] = function()
		local zone = Balance.zones[1]
		local counts = { small = 4, medium = 2, boss = 1 }
		local rules = {
			auraRadius = GameConfig.player.auraRadius,
			bodyRadius = GameConfig.player.bodyRadius,
			invulnerableSeconds = GameConfig.player.invulnerableSeconds,
			spawnProtectSeconds = GameConfig.player.spawnProtectSeconds,
		}
		local function attempt(dodge: boolean): boolean
			local f = newField()
			local state = Fight.new(zone, counts, GameConfig.units.radius, 100)
			local alive = allAlive()
			local b = f.brains[4]
			local px, pz = b.x, b.z + b.tuning.lungeRange - 1
			local xs, zs = {}, {}
			local t = 0
			local hit = false
			for _ = 1, math.round(3 / DT) do
				t += DT
				if
					dodge
					and b.mode == "windup"
					and t - b.modeAt >= b.tuning.windup - AI.aimLock
				then
					px = b.x + 7 -- out of the strip
				end
				Chase.step(f, t, DT, px, pz, alive, true)
				for i, br in f.brains do
					-- only unit 4 is near; park the rest far away for this check
					xs[i] = if i == 4 then br.x else 1000
					zs[i] = if i == 4 then br.z else 1000
				end
				for _, e in Fight.step(state, t, DT, px, pz, xs, zs, 0, rules) do
					if e.kind == "hit" then
						hit = true
					end
				end
				if b.mode == "recover" then
					break
				end
			end
			return hit
		end
		assert(attempt(false), "standing still should be hit")
		assert(not attempt(true), "the sidestep should dodge")
	end,

	["calm: nobody engages until the calm time is over"] = function()
		local f = newField()
		Chase.calm(f, 0, 2)
		run(f, 0, 1.5, 0, -10)
		assert(count(f, "patrol") == 7)
		run(f, 1.5, 1, 0, -10)
		assert(count(f, "patrol") < 7)
	end,

	["units stay inside the unit area, lunges inside the engage pad"] = function()
		local f = newField()
		local alive = allAlive()
		local t = 0
		local pad = AI.engagePad
		for k = 1, math.round(20 / DT) do
			t += DT
			-- the player runs circles near the far wall corner
			local px = bounds.maxX + 2 * math.cos(k * 0.05)
			local pz = bounds.minZ + 2 * math.sin(k * 0.05)
			Chase.step(f, t, DT, px, pz, alive, true)
			for i, b in f.brains do
				assert(
					b.x >= bounds.minX - pad - 1e-6
						and b.x <= bounds.maxX + pad + 1e-6
						and b.z >= bounds.minZ - pad - 1e-6
						and b.z <= bounds.maxZ + pad + 1e-6,
					`unit {i} at {b.x}, {b.z}`
				)
			end
		end
	end,

	["the entrance is outside the engage area and out of lunge reach"] = function()
		local entrance = W.arenaSize / 2 - W.entranceInset
		local reach = bounds.maxZ + AI.engagePad
		assert(
			entrance - reach > P.auraRadius + GameConfig.units.radius.boss,
			"a lunge enters aura range at the entrance"
		)
		local biggest = math.max(
			GameConfig.units.radius.small,
			GameConfig.units.radius.medium,
			GameConfig.units.radius.boss
		)
		assert(
			entrance - reach > GameConfig.player.bodyRadius + biggest,
			"a lunge can touch a player at the entrance"
		)
	end,

	["infected units do not move"] = function()
		local f = newField()
		local alive = allAlive()
		alive[4] = false
		local x0, z0 = f.brains[4].x, f.brains[4].z
		local t = 0
		for _ = 1, 40 do
			t += DT
			Chase.step(f, t, DT, 0, -10, alive, true)
		end
		assert(f.brains[4].x == x0 and f.brains[4].z == z0)
	end,

	["snapshot round trip keeps positions, modes and aim"] = function()
		local f = newField()
		run(f, 0, 0.7, 0, -12)
		local snap = Chase.decode(Chase.encode(f, 12.5))
		assert(snap and snap.t == 12.5 and #snap.units == 7)
		for i, b in f.brains do
			local u = snap.units[i]
			assert(near(u.x, b.x, 0.006) and near(u.z, b.z, 0.006), `unit {i} position`)
			assert(u.mode == b.mode, `unit {i} mode {u.mode} ~= {b.mode}`)
			local dot = u.aimX * b.aimX + u.aimZ * b.aimZ
			assert(dot > math.cos(2 * math.pi / 256), `unit {i} aim`)
		end
		assert(Chase.decode(buffer.create(3)) == nil, "short buffer must be rejected")
	end,

	["history samples between ticks and clamps at the ends"] = function()
		local f = newField()
		local h = Chase.newHistory(4)
		local b = f.brains[1]
		for k = 0, 5 do
			b.x = k * 10
			Chase.record(h, f, k)
		end
		local xs, zs = {}, {}
		Chase.sample(h, 4.5, xs, zs)
		assert(near(xs[1], 45, 1e-9), `got {xs[1]}`)
		Chase.sample(h, 99, xs, zs)
		assert(xs[1] == 50)
		Chase.sample(h, 0, xs, zs) -- older than the 4 kept ticks
		assert(xs[1] == 20, `got {xs[1]}`)
	end,
	["a pattern that jumps (lanes wrap, zone 20 switches) is walked, never teleported"] = function()
		-- Every unit's pattern point flips from x = -30 to x = +30 at t = 1.
		local function jumpy(i: number, t: number): (number, number)
			return if t < 1 then -30 else 30, -30 + i * 6
		end
		local field = newField(jumpy)
		local alive = allAlive()
		local t = 0
		local maxStep = 0
		for _ = 1, math.round(6 / DT) do
			local before = field.brains[1].x
			t += DT
			-- Player far outside the unit area, so nobody chases.
			Chase.step(field, t, DT, 0, 200, alive, true)
			maxStep = math.max(maxStep, math.abs(field.brains[1].x - before))
		end
		assert(maxStep <= AI.returnSpeed * DT + 1e-6, `moved {maxStep} studs in one tick`)
		assert(math.abs(field.brains[1].x - 30) < 0.5, "reaches the new pattern point")
		assert(field.brains[1].onPattern, "and follows the pattern again")
	end,
}
