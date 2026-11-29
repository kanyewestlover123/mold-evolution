-- 2026-11-18 economy and HUGE mutants (Selim: "players must feel rewarded ALL the time in the
-- first 30 minutes, ESPECIALLY the first 5"; "mutated plants have to feel and look HUGE").
-- Checks: the flatter odds keep the best-luck caps, Beginner Luck fades, the Starter Throws
-- always land, older players are untouched, the reward targets a new player really gets
-- (real rolls along the pacing player's run), and the pump-up curve frame by frame.
-- Usage (from "Projects/Siege Engine"): lune run tools/economy_rewards_test.luau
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
local Pacing = luau.load(fs.readFile("tools/pacing.luau"), { debugName = "tools/pacing.luau" })()

local failures = 0
local function check(ok: boolean, what: string)
	print((if ok then "  ok   " else "  FAIL ") .. what)
	if not ok then
		failures += 1
	end
end

----------------------------------------------------------------------
print("Odds:")
local pool1 = GM.rollPool(Config, 1, 1)
local share = {}
local total = 0
for _, e in pool1 do
	total += e.weight
end
for _, e in pool1 do
	share[e.step] = (share[e.step] or 0) + e.weight / total
end
local rarePlus = 0
for s = 2, 6 do
	rarePlus += share[s] or 0
end
check(
	rarePlus > 0.13,
	string.format("zone 1, Basic Seed, no luck: Rare or better is %.1f%% (was 7.6%%, nearly double)", rarePlus * 100)
)
local strongest = 300 * Config.Launch.Perfect.LuckMultiplier * LM.zoneLuck(Config, Config.Map.ValleyLength)
local worstTop = 0
for band = 1, 20 do
	local pool, t = GM.rollPool(Config, band, strongest)
	local top = 0
	for _, e in pool do
		top = math.max(top, e.step)
	end
	for _, e in pool do
		if e.step == top then
			worstTop = math.max(worstTop, e.weight / t)
		end
	end
end
check(
	worstTop < 0.0185,
	string.format(
		"the rarest plant at the strongest luck is no likelier than before (%.2f%%, was 1.82%%)",
		worstTop * 100
	)
)

----------------------------------------------------------------------
print("Beginner Luck:")
local B = Config.BeginnerLuck
check(math.abs(GM.beginnerStep(Config, 1) - B.Start) < 1e-9, "throw 1 gets the full Beginner Luck")
local falling = true
for n = 2, B.Throws + 1 do
	if GM.beginnerStep(Config, n) >= GM.beginnerStep(Config, n - 1) then
		falling = false
	end
end
check(falling, "it fades a little every throw")
check(GM.beginnerStep(Config, B.Throws + 1) == 1 and GM.beginnerStep(Config, 500) == 1, "gone after throw " .. B.Throws)
check(
	GM.beginnerStep(Config, nil) == 1 and GM.beginnerStep(Config, 0) == 1,
	"no throw number (extra seeds, packs): none"
)

----------------------------------------------------------------------
print("Starter Throws:")
local function sweep(shots: number?, band: number): (number, number, { [string]: number })
	local minStep, minMul = math.huge, math.huge
	local muts = {}
	for i = 1, 4000 do
		math.randomseed(i)
		local def, mut = GM.rollCritter(Config, band, 1.5, math.random, nil, shots)
		minStep = math.min(minStep, GM.rarityStep(Config, def))
		minMul = math.min(minMul, if mut then mut.Multiplier else 1)
		local id = if mut then mut.Id else "none"
		muts[id] = (muts[id] or 0) + 1
	end
	return minStep, minMul, muts
end
local s1, m1 = sweep(1, 1)
check(s1 >= 2 and m1 >= 2, "throw 1: always Rare or better, always at least Big")
local s2 = sweep(2, 2)
check(s2 >= 3, "throw 2: always Epic or better")
local s3, m3 = sweep(3, 2)
check(s3 >= 2 and m3 >= 10, "throw 3: always Rare or better and at least Gold")
local s4 = sweep(4, 2)
check(s4 == 0, "throw 4: anything can come (no floor)")
local s5 = sweep(5, 3)
check(s5 >= 4, "throw 5: always Legendary or better")
local sOld, _, mOld = sweep(200, 2)
check(sOld == 0 and (mOld.none or 0) > 2000, "an old player's throw 200: no floor, mostly no mutation")
local sNil = sweep(nil, 1)
check(sNil == 0, "no throw number (+1 Seed, packs): no floor")
-- the floor never asks a zone for more than it has, and the odds shown are the real ones
local def, _, oneIn = GM.rollCritter(Config, 1, 1, function()
	return 0
end, nil, 5)
local pool, t = GM.rollPool(Config, 1, 1, nil, GM.beginnerStep(Config, 5))
local w = 0
for _, e in pool do
	if e.def == def then
		w = e.weight
	end
end
check(
	GM.rarityStep(Config, def) == 4 and oneIn == math.floor(t / w + 0.5),
	"a floored plant still shows its real 1 in X"
)

----------------------------------------------------------------------
print("What a new player really gets (real rolls along the pacing player's run, 150 players):")
local runs = 150
local win = { [5] = { n = 0, rare = 0, mut = 0 }, [30] = { n = 0, rare = 0, epic = 0, leg = 0, mut = 0 } }
local hadLegBy10 = 0
for r = 1, runs do
	math.randomseed(1000 + r)
	local shots = 0
	local leg10 = false
	Pacing.OnThrow = function(minute: number, band: number, luck: number)
		shots += 1
		local d, m = GM.rollCritter(Config, band, luck, math.random, nil, shots)
		local st = GM.rarityStep(Config, d)
		for limit, a in win do
			if minute <= limit then
				a.n += 1
				if st >= 2 then
					a.rare += 1
				end
				if st >= 3 then
					a.epic = (a.epic or 0) + 1
				end
				if st >= 4 then
					a.leg = (a.leg or 0) + 1
				end
				if m then
					a.mut += 1
				end
			end
		end
		if st >= 4 and minute <= 10 then
			leg10 = true
		end
	end
	Pacing.run(Config, GM, LM, 31, true)
	if leg10 then
		hadLegBy10 += 1
	end
end
Pacing.OnThrow = nil
local a5, a30 = win[5], win[30]
check(
	a5.rare / a5.n >= 0.6,
	string.format("first 5 min: Rare or better on %.0f%% of throws (was 10%%)", a5.rare / a5.n * 100)
)
check(a5.mut / a5.n >= 0.4, string.format("first 5 min: mutated on %.0f%% of throws (was 11%%)", a5.mut / a5.n * 100))
check(
	a30.rare / a30.n >= 0.35,
	string.format("first 30 min: Rare or better on %.0f%% of throws (was 12%%)", a30.rare / a30.n * 100)
)
check(
	a30.epic / a30.n >= 0.15,
	string.format("first 30 min: Epic or better on %.0f%% of throws (was 3%%)", a30.epic / a30.n * 100)
)
check(
	a30.leg / a30.n >= 0.05 and a30.leg / a30.n <= 0.25,
	string.format(
		"first 30 min: Legendary or better on %.1f%% of throws (was 0.8%%; still special)",
		a30.leg / a30.n * 100
	)
)
check(
	a30.mut / a30.n >= 0.25,
	string.format("first 30 min: mutated on %.0f%% of throws (was 10%%)", a30.mut / a30.n * 100)
)
check(
	hadLegBy10 == runs,
	string.format("every new player has a Legendary or better by minute 10 (%d of %d)", hadLegBy10, runs)
)

----------------------------------------------------------------------
print("HUGE pump-up, frame by frame:")
local H = Config.HugeReveal
local endAt = H.Beats * H.BeatSeconds + H.SettleSeconds
for _, k in { 3, 4, 5, 5.75 } do
	for _, fps in { 60, 30 } do
		local dt = 1 / fps
		local prev = GM.hugePump(Config, k, -dt)
		local worst, low, lastBeat, beatsOk = 1, math.huge, 0, true
		for f = 0, math.ceil((endAt + 0.5) * fps) do
			local size, beat = GM.hugePump(Config, k, f * dt)
			worst = math.max(worst, size / prev, prev / size)
			low = math.min(low, size)
			if beat < lastBeat or beat > lastBeat + 1 then
				beatsOk = false
			end
			lastBeat = beat
			prev = size
		end
		local limit = if fps == 60 then 1.35 else 1.8
		check(
			worst < limit,
			string.format("x%.2f at %d fps: biggest change in one frame x%.2f (no pops)", k, fps, worst)
		)
		check(low >= 1 / k - 1e-9, string.format("x%.2f at %d fps: never smaller than its normal size", k, fps))
		check(
			beatsOk and lastBeat == H.Beats + 1,
			string.format("x%.2f at %d fps: beats come 1, 2, 3 in order", k, fps)
		)
	end
	check(GM.hugePump(Config, k, -1) == 1 / k, string.format("x%.2f: normal size before the pump", k))
	check(GM.hugePump(Config, k, endAt + 0.01) == 1, string.format("x%.2f: exactly full size after it", k))
end
check(GM.hugePump(Config, 1, 0.2) == 1, "no mutation: no pump")

if failures > 0 then
	error(`{failures} economy check(s) FAILED`)
end
print("All economy checks passed.")
