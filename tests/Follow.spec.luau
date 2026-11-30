--!strict
local Follow = require("../src/shared/Core/Follow")
local GameConfig = require("../src/shared/Config/GameConfig")

local T = GameConfig.sporeFollow
local DT = 1 / 60

local function near(a: number, b: number, eps: number): boolean
	return math.abs(a - b) <= eps
end

return {
	["slots: every spore behind the player, none overlapping, up to the cap"] = function()
		for n = 1, GameConfig.slots.cap do
			local pts = {}
			for i = 1, n do
				local right, back = Follow.slot(i, n, T)
				assert(back >= T.rowBack, `slot {i}/{n} is not behind`)
				for _, p in pts do
					local d = math.sqrt((p[1] - right) ^ 2 + (p[2] - back) ^ 2)
					assert(d >= math.min(T.spacing, T.rowGap) - 1e-9, `slots overlap at n={n}`)
				end
				table.insert(pts, { right, back })
			end
		end
		-- one spore sits straight behind; a full set has a second row
		local r1, b1 = Follow.slot(1, 1, T)
		assert(r1 == 0 and b1 == T.rowBack)
		local _, b6 = Follow.slot(6, 6, T)
		assert(b6 == T.rowBack + T.rowGap)
	end,

	["later slots trail more"] = function()
		for i = 2, GameConfig.slots.cap do
			assert(Follow.smoothFor(i, T) > Follow.smoothFor(i - 1, T))
		end
	end,

	["place: facing +z, behind is -z and right is -x (Roblox RightVector)"] = function()
		local x, z = Follow.place(10, 10, Follow.heading(0, 1), 0, 5)
		assert(near(x, 10, 1e-9) and near(z, 5, 1e-9), `got {x}, {z}`)
		local rx, rz = Follow.place(0, 0, Follow.heading(0, 1), 2, 0)
		assert(near(rx, -2, 1e-9) and near(rz, 0, 1e-9), `got {rx}, {rz}`)
	end,

	["damp settles on the target without overshooting"] = function()
		local x, v = 0, 0
		local maxX = 0
		for _ = 1, 120 do
			x, v = Follow.damp(x, v, 10, 0.15, DT)
			maxX = math.max(maxX, x)
		end
		assert(near(x, 10, 0.01), `ended at {x}`)
		assert(maxX <= 10 + 1e-6, `overshot to {maxX}`)
	end,

	["damp is stable with a long frame"] = function()
		local x, v = Follow.damp(0, 0, 10, 0.1, 0.5)
		assert(x > 0 and x <= 10 + 1e-6 and v == v, `x {x} v {v}`)
	end,

	["the formation turns at a capped rate, the short way round"] = function()
		local h = Follow.turn(0, math.pi * 0.9, 0.1, T)
		assert(near(h, T.turnRate * 0.1, 1e-9))
		-- from just below +pi to just above -pi is a tiny step, not a full spin
		local a = math.pi - 0.05
		local b = -math.pi + 0.05
		assert(near(Follow.angleDelta(a, b), 0.1, 1e-9))
	end,

	["a 180 degree turn swings spores round, never through the player"] = function()
		local n = GameConfig.slots.cap
		local heading = 0
		local xs, zs, vxs, vzs = {}, {}, {}, {}
		for i = 1, n do
			local right, back = Follow.slot(i, n, T)
			xs[i], zs[i] = Follow.place(0, 0, heading, right, back)
			vxs[i], vzs[i] = 0, 0
		end
		local closest = math.huge
		for _ = 1, 120 do
			heading = Follow.turn(heading, math.pi, DT, T) -- player now faces -z
			for i = 1, n do
				local right, back = Follow.slot(i, n, T)
				local tx, tz = Follow.place(0, 0, heading, right, back)
				local s = Follow.smoothFor(i, T)
				xs[i], vxs[i] = Follow.damp(xs[i], vxs[i], tx, s, DT)
				zs[i], vzs[i] = Follow.damp(zs[i], vzs[i], tz, s, DT)
				closest = math.min(closest, math.sqrt(xs[i] ^ 2 + zs[i] ^ 2))
			end
		end
		assert(closest > 2.5, `a spore came within {closest} studs of the player`)
		-- and they end up behind the new facing (+z side)
		for i = 1, n do
			assert(zs[i] > 0, `spore {i} not behind after the turn`)
		end
	end,
}
