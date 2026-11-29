-- 2026-11-18 playtest fixes (Selim and a friend played):
--   1. "he got the same plant like 5 times in a row": never 4 of the same plant in a row,
--      fewer repeats overall, and the zone's commonest plant no longer most of every throw.
--   2. "the layout assumed im on a phone even though i joined on pc": phone layout only on
--      touch screens (phone_hud_test covers the drawn layout).
--   3. Slow motion only the first time a throw reaches a zone, from zone 4 on.
--   4. "the prices for seeds jump up in a crazy manner": each seed costs a steady step
--      more than the one before, priced by how long it takes to earn.
--   5. "too easy to get a perfect +20": a smaller Perfect window, like TFFA.
--   6. "the seed looks too heavy": smaller in the air, a floatier arc, softer landing.
--   7. A Sell stand menu with SELL ALL, apart from My Plants.
-- Usage (from "Projects/Siege Engine"): lune run tools/playtest_fixes_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")

local failures = 0
local function check(ok: boolean, what: string)
	print((if ok then "  ok   " else "  FAIL ") .. what)
	if not ok then
		failures += 1
	end
end

-- a small seeded random number maker, so the run is the same every time
local function rngFrom(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

----------------------------------------------------------------------
print("1. Odds and repeats:")
local NR = Config.Rolls.NoRepeat
check(NR and NR.Enabled == true and NR.MaxInARow == 3, "Config.Rolls.NoRepeat is on, 3 in a row at most")
check(GM.repeatWeight(Config, "Piproot", nil) == 1, "no streak = normal odds")
check(GM.repeatWeight(Config, "Piproot", { id = "Butterbutton", count = 2 }) == 1, "another plant's streak doesn't touch this one")
check(GM.repeatWeight(Config, "Piproot", { id = "Piproot", count = 1 }) < 1, "the plant you just got is less likely")
check(GM.repeatWeight(Config, "Piproot", { id = "Piproot", count = 3 }) == 0, "after 3 in a row it can't come again")
local st = GM.nextStreak(nil, "A")
st = GM.nextStreak(st, "A")
check(st.id == "A" and st.count == 2, "streak counts up for the same plant")
st = GM.nextStreak(st, "B")
check(st.id == "B" and st.count == 1, "a different plant starts a new streak")

-- the zone's commonest plant is no longer most throws
for band = 1, #Config.Bands do
	local pool, total = GM.rollPool(Config, band, 1)
	local top = 0
	for _, e in pool do
		if e.step == 0 then
			top = math.max(top, e.weight / total)
		end
	end
	if band == 1 or band == #Config.Bands then
		check(top <= 0.55, ("zone %d: the commonest plant is %.0f%% of throws at 1.00X (was 61%%)"):format(band, top * 100))
	end
end

-- 20,000 throws in each of a few zones, at the real luck range: never 4 in a row,
-- and 3 in a row is rare
for _, band in { 1, 2, 7, 20 } do
	local rng = rngFrom(1234 + band)
	local streak = nil
	local worst, threes, n = 0, 0, 20000
	for i = 1, n do
		local luck = 1 + rng() * 2
		local def = GM.rollCritter(Config, band, luck, rng, nil, nil, streak)
		streak = GM.nextStreak(streak, def.Id)
		worst = math.max(worst, streak.count)
		if streak.count == 3 then
			threes += 1
		end
	end
	check(worst <= 3, ("zone %d: longest run of one plant in %d throws = %d (never 4)"):format(band, n, worst))
	check(threes / n < 0.06, ("zone %d: 3 in a row on %.1f%% of throws"):format(band, threes / n * 100))
end

-- the old rule, for comparison: how often 5 in a row happened before
do
	local saved = Config.Rolls.NoRepeat.Enabled
	Config.Rolls.NoRepeat.Enabled = false
	local rng = rngFrom(99)
	local streak = nil
	local fives = 0
	for _ = 1, 20000 do
		local def = GM.rollCritter(Config, 1, 1, rng, nil, nil, streak)
		streak = GM.nextStreak(streak, def.Id)
		if streak.count == 5 then
			fives += 1
		end
	end
	Config.Rolls.NoRepeat.Enabled = saved
	print(("  (with NoRepeat off, 5 in a row would start on %.1f%% of zone 1 throws)"):format(fives / 200))
end

-- the "1 in X" on the card stays the plant's normal odds even mid-streak
do
	local always0 = function()
		return 0
	end
	local _, _, oneInA = GM.rollCritter(Config, 1, 1, always0, nil, nil, nil)
	local defB, _, oneInB = GM.rollCritter(Config, 1, 1, always0, nil, nil, { id = "Piproot", count = 3 })
	check(defB.Id ~= "Piproot", "a blocked plant is skipped even on the lowest roll")
	check(oneInA >= 1 and oneInB >= 1, "1 in X still reported")
	local pool, total = GM.rollPool(Config, 1, 1)
	local w = 0
	for _, e in pool do
		if e.def.Id == defB.Id then
			w = e.weight
		end
	end
	check(oneInB == math.max(1, math.floor(total / w + 0.5)), "the 1 in X is the plant's normal odds, not the streak-adjusted ones")
end

-- the best-luck caps are unchanged (steps 4-6 untouched)
do
	local S = Config.Rolls.StepOdds
	check(S[4] == 3.2 and S[5] == 3.6 and S[6] == 4, "Legendary-or-better StepOdds unchanged")
end

----------------------------------------------------------------------
print("3. Slow motion only for a new zone, from zone 4:")
do
	local TF = Config.ThrowFlair
	check(TF.SlowNewZoneFrom == 4, "Config.ThrowFlair.SlowNewZoneFrom = 4")
	check(not LM.slowMoFor(Config, 1, {}), "zone 1, never reached: no slow motion")
	check(not LM.slowMoFor(Config, 3, { ["1"] = true, ["2"] = true }), "zone 3, never reached: no slow motion")
	check(LM.slowMoFor(Config, 4, { ["1"] = true, ["2"] = true, ["3"] = true }), "zone 4, never reached: slow motion")
	check(LM.slowMoFor(Config, 12, { ["4"] = true }), "zone 12, never reached: slow motion")
	check(not LM.slowMoFor(Config, 4, { ["4"] = true }), "zone 4 again (already reached): no slow motion")
	-- a Perfect that isn't a new zone is shown at normal speed
	local d = 2500
	local flight = LM.flightDuration(Config.Launch, d, Config.Bands)
	local perfectOld = { distance = d, flight = flight, perfect = true, slowMo = false }
	local newZone = { distance = d, flight = flight, perfect = false, slowMo = true }
	local e = TF.SlowSeconds * 0.5
	check(math.abs(LM.shownProgress(Config, perfectOld, e) - LM.progressAt(Config.Launch, d, e, flight)) < 1e-9, "a Perfect throw to an old zone: no slow motion")
	check(LM.shownProgress(Config, newZone, e) < LM.progressAt(Config.Launch, d, e, flight) * 0.5, "a new zone: slow motion, Perfect or not")
	-- the server and the camera both use shot.slowMo
	local server = fs.readFile("src/ServerScriptService/LaunchServer.lua")
	local client = fs.readFile("src/StarterPlayerScripts/LaunchClient.client.lua")
	check(server:find("slowMo = LaunchMath.slowMoFor(Config, band, profile.BandsCleared)", 1, true) ~= nil, "the server decides slowMo at the tap")
	check(server:find("slowMo = shot.slowMo", 1, true) ~= nil, "and sends it with the Shot")
	check(client:find("shot and shot.slowMo and TF", 1, true) ~= nil and client:find("shot and shot.perfect and TF and LaunchMath.slowMoElapsed", 1, true) == nil, "the camera's slow-motion hold follows slowMo, not Perfect")
end

----------------------------------------------------------------------
print("4. Seed prices: a steady ladder:")
do
	local Seeds = Config.Seeds
	local steady = true
	local steps = {}
	for i = 3, #Seeds do
		local step = Seeds[i].Price / Seeds[i - 1].Price
		local before = Seeds[i - 1].Price / math.max(1, Seeds[i - 2].Price)
		table.insert(steps, ("x%.3g"):format(step))
		if i > 3 and step <= before then
			steady = false
		end
	end
	check(steady, "each price step is bigger than the one before (" .. table.concat(steps, " ") .. ")")
	-- the pretend player's buy times grow evenly too
	local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()
	local _, log = Pacing.run(Config, GM, LM, 2600, false)
	local times = {}
	for _, l in log do
		local t = l:match("^%s*([%d.]+) min  buys .+ Seed$")
		if t then
			table.insert(times, tonumber(t))
		end
	end
	check(#times == #Seeds - 1, ("the pretend player buys all %d seeds (bought %d)"):format(#Seeds - 1, #times))
	local worst, shown = 0, {}
	for i, t in times do
		table.insert(shown, ("%.0f"):format(t))
		if i >= 2 then
			worst = math.max(worst, t / math.max(0.5, times[i - 1]))
		end
	end
	check(worst <= 2.5, ("no seed takes more than 2.5x as long as the one before (worst %.2fx; bought at %s min)"):format(worst, table.concat(shown, ", ")))
	check(times[1] <= 2 and times[#times] >= 900 and times[#times] <= 1500, "first seed within 2 min, Genesis between 15 and 25 hours")
end

----------------------------------------------------------------------
print("5. A harder Perfect:")
do
	local L = Config.Launch
	local window = 2 * (1 - L.Perfect.From) * L.MeterCycleSeconds / 2
	check(window <= 0.08, ("the Perfect window is %.3f s per pass (was 0.126 s)"):format(window))
	check(window >= 0.05, "...but still possible (at least 3 frames at 60 fps)")
	check(LM.meterValue(L, 0.95) == 19 and LM.meterValue(L, 0.97) == 20, "+19 just under the window, +20 only inside it")
end

----------------------------------------------------------------------
print("6. A lighter seed:")
do
	local L, LD = Config.Launch, Config.Landing
	check(L.FlightSeedScale and L.FlightSeedScale < 1 and L.FlightSeedScale > L.HeldSeedScale, "smaller in the air, still bigger than in the hand")
	local k = L.ArcFloat
	check(k and k < 1 and k > 0.4, "a floaty arc shape")
	local peakU, peakH = 0, 0
	local smooth = true
	local last = 0
	for i = 0, 1000 do
		local u = i / 1000
		local hgt = LM.arcHeight(u, k)
		if hgt > peakH then
			peakU, peakH = u, hgt
		end
		if i > 0 and math.abs(hgt - last) > 0.03 then
			smooth = false
		end
		last = hgt
	end
	check(math.abs(LM.arcHeight(0, k)) < 1e-9 and math.abs(LM.arcHeight(1, k)) < 1e-9, "starts and ends on the ground (lands where the server says)")
	check(math.abs(peakH - 1) < 1e-3, "peaks at exactly the apex height")
	check(peakU > 0.3 and peakU < 0.45, ("peaks early, at %.0f%% of the way (it floats down after)"):format(peakU * 100))
	check(smooth, "no jumps in height between frames")
	-- glides in: the last 10% drops less than the even arc does
	local dropNew = LM.arcHeight(0.9, k)
	local dropOld = LM.arcHeight(0.9, nil)
	check(dropNew < dropOld, ("comes in at a shallower angle (height at 90%%: %.2f vs %.2f)"):format(dropNew, dropOld))
	check(L.ShakeNormal <= 0.3 and L.ShakePerfect <= 0.7 and LD.BounceShake <= 0.15, "a softer landing shake")
	check(LD.Bounce1.Height > 5.5 and LD.Bounce2.Height > 2.4, "springier bounces")
	local vis = fs.readFile("src/StarterPlayerScripts/LaunchVisuals.client.lua")
	local cli = fs.readFile("src/StarterPlayerScripts/LaunchClient.client.lua")
	check(vis:find("data.apex, u, L.ArcFloat", 1, true) ~= nil and cli:find("shot.apex, u, L.ArcFloat", 1, true) ~= nil, "the seed and the chase camera use the same arc")
	check(vis:find("L.FlightSeedScale", 1, true) ~= nil, "the flying seed uses FlightSeedScale")
end

----------------------------------------------------------------------
-- Follow-up (Selim, same day): "slomo still happens everytime" and "ever so slightly increase
-- the speed of the white bar". The every-throw slow-down was the Zone Rush handing the landing
-- zone all the time it saved, so the seed crawled at the end of every throw into found zones.
print("8. No crawl at the end of a rushed throw:")
do
	local ZR, L = Config.ZoneRush, Config.Launch
	check(ZR.LandingSpeed == 1, "the landing zone flies at its normal speed")
	-- a real case: zones 1-4 found, a throw into the middle of zone 4 (Selim's save)
	local b4 = Config.Bands[4]
	local distance = (b4.Start + (b4.Finish or b4.End or (b4.Start + 1000))) / 2
	local found = { ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true }
	local plain = LM.flightDuration(L, distance, Config.Bands)
	local share = LM.rushShare(Config, 0, distance, 4, plain, found)
	check(share ~= nil, ("a throw into found zone 4 rushes (%.0f%% of the path)"):format((share or 0) * 100))
	local flight, rushTime = LM.rushFlight(Config, plain, share)
	check(flight < plain and rushTime ~= nil, ("the flight is shorter: %.2f s instead of %.2f s"):format(flight, plain))
	local shot = { flight = flight, distance = distance, rush = share, rushTime = rushTime }
	local oldShot = { flight = plain, distance = distance, rush = share }
	check(math.abs(LM.shownProgress(Config, shot, flight) - 1) < 1e-6, "touches down exactly at the server's (new) time")
	-- the rush itself is as fast as before
	local rushEnd = share * ZR.TimeShare * plain
	check(math.abs(LM.shownProgress(Config, shot, rushEnd) - share) < 1e-6, "the rush through found zones is as fast as before")
	-- speed in the landing zone, as a share of the plain (no-rush) speed
	local function landingSpeed(s: any, f: number): number
		local t0, t1 = f - 0.1, f - 0.05
		return (LM.shownProgress(Config, s, t1) - LM.shownProgress(Config, s, t0)) / 0.05 * plain
	end
	local newSpeed, oldSpeed = landingSpeed(shot, flight), landingSpeed(oldShot, plain)
	check(math.abs(newSpeed - 1) < 0.02, ("landing zone at %.0f%% of normal speed (was %.0f%%: the slo-mo crawl)"):format(newSpeed * 100, oldSpeed * 100))
	check(oldSpeed < 0.5, "(the old timing really did crawl)")
	-- no other slow-down: every step of the shown flight moves at least normal speed
	local slowest = math.huge
	for i = 1, 200 do
		local t0, t1 = flight * (i - 1) / 200, flight * i / 200
		local v = (LM.shownProgress(Config, shot, t1) - LM.shownProgress(Config, shot, t0)) / (t1 - t0) * plain
		slowest = math.min(slowest, v)
	end
	check(slowest > 0.98, ("never slower than normal speed anywhere in the flight (slowest %.0f%%)"):format(slowest * 100))
	-- no rush: nothing changes
	local f2, r2 = LM.rushFlight(Config, plain, nil)
	check(f2 == plain and r2 == nil, "throws without a rush keep their flight")
	-- the server uses it and sends it
	local server = fs.readFile("src/ServerScriptService/LaunchServer.lua")
	check(server:find("flight, rushTime = LaunchMath.rushFlight(Config, flight, rush)", 1, true) ~= nil, "the server shortens the flight (it lands at the new time)")
	check(server:find("rushTime = rushTime,", 1, true) ~= nil, "the server sends rushTime to every phone")
	-- the real slow motion is still only for new zones
	check(LM.slowMoFor(Config, 4, found) == false and LM.slowMoFor(Config, 5, found) == true, "real slo-mo: none in a found zone, yes in a new zone 5")
end

print("9. A slightly faster bar:")
do
	local L = Config.Launch
	check(L.MeterCycleSeconds < 1.8 and L.MeterCycleSeconds >= 1.55, ("one trip up and down takes %.2f s (was 1.8 s): a touch faster"):format(L.MeterCycleSeconds))
end

if failures > 0 then
	error(`{failures} playtest-fix check(s) FAILED`)
end
print("All playtest-fix checks passed.")
