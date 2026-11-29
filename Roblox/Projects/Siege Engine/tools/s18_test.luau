-- S18 checks outside Studio (Lune): the flight is only RE-TIMED on phones
-- (Perfect slow motion, Zone Rush) - it always leaves the hand and touches down
-- at the server's times, at the same spot. Plus the S18 Config lists.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s18_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local L = Config.Launch

local failures = 0
local function check(ok: any, text: string)
	print((if ok then "  ok   " else "  FAIL ") .. text)
	if not ok then
		failures += 1
	end
end
local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

local function shotFor(distance: number, perfect: boolean, rush: number?, ff: any?): any
	-- playtest 2026-11-18: the slow motion follows shot.slowMo (a new zone), not Perfect; here they go together
	return { distance = distance, flight = LM.flightDuration(L, distance, Config.Bands), perfect = perfect, slowMo = perfect, rush = rush, ff = ff }
end

-- shown progress never goes backwards and stays in 0..1
local function monotonic(shot: any): (boolean, number)
	local last = -1
	local steps = 400
	for i = 0, steps do
		local e = shot.flight * i / steps
		local u = LM.shownProgress(Config, shot, e)
		if u < last - 1e-9 or u < 0 or u > 1 + 1e-9 then
			return false, e
		end
		last = u
	end
	return true, 0
end

----------------------------------------------------------------------
print("Perfect slow motion:")
local TF = Config.ThrowFlair
check(TF.SlowSeconds > 0 and TF.SlowRate > 0 and TF.SlowRate < 1, "slow motion is on and slower than real time")
for _, d in { 120, 600, 2500, 9000, 45000 } do
	local shot = shotFor(d, true)
	local ok, at = monotonic(shot)
	check(ok, string.format("%d studs: never goes backwards (first bad at %.2f s)", d, at))
	check(near(LM.shownProgress(Config, shot, shot.flight), 1), string.format("%d studs: touches down exactly at the server's time", d))
	check(near(LM.shownProgress(Config, shot, 0), 0), string.format("%d studs: leaves the hand at the server's time", d))
end
do
	local shot = shotFor(2500, true)
	local plain = shotFor(2500, false)
	local slowU = LM.shownProgress(Config, shot, TF.SlowSeconds * 0.5)
	local realU = LM.shownProgress(Config, plain, TF.SlowSeconds * 0.5)
	check(slowU < realU * 0.5, "a Perfect really is slower just after release")
	local after = TF.SlowSeconds + TF.CatchSeconds + 0.01
	check(near(LM.shownProgress(Config, shot, after), LM.shownProgress(Config, plain, after), 1e-9), "after the catch-up it is exactly where a normal throw would be")
	-- a short flight that couldn't catch up skips slow motion entirely
	local tiny = { distance = 10, flight = TF.SlowSeconds + TF.CatchSeconds, perfect = true, slowMo = true }
	check(near(LM.shownProgress(Config, tiny, 0.1), LM.progressAt(L, 10, 0.1, tiny.flight)), "no slow motion on flights too short to catch up")
end

----------------------------------------------------------------------
print("Zone Rush:")
local ZR = Config.ZoneRush
local found = {}
for b = 1, 20 do
	found[tostring(b)] = true
end
local fromZ, flight = -5, LM.flightDuration(L, 44000, Config.Bands)
local rush = LM.rushShare(Config, fromZ, 44000, 20, flight, found)
check(rush ~= nil and rush > 0.8 and rush <= ZR.MaxShare, string.format("a zone 20 throw with every zone found rushes most of the way (%.2f)", rush or -1))
local partial = table.clone(found)
partial["12"] = nil
local rush12 = LM.rushShare(Config, fromZ, 44000, 20, flight, partial)
local expect12 = (Config.Bands[12].Start - fromZ) / (44000 - fromZ)
check(rush12 ~= nil and near(rush12, expect12, 1e-9), "the rush stops at the first zone you haven't found")
check(LM.rushShare(Config, fromZ, 600, 2, LM.flightDuration(L, 600, Config.Bands), found) == nil, "short throws never rush")
check(LM.rushShare(Config, fromZ, 44000, 20, flight, { ["1"] = true }) == nil, "nothing found yet = no rush")
for _, share in { 0.35, 0.6, 0.9, ZR.MaxShare } do
	local shot = shotFor(44000, false, share)
	local ok, at = monotonic(shot)
	check(ok, string.format("rush %.2f: never goes backwards (first bad at %.2f s)", share, at))
	check(near(LM.shownProgress(Config, shot, shot.flight), 1), string.format("rush %.2f: touches down exactly at the server's time", share))
	local _, rushingEarly = LM.shownProgress(Config, shot, shot.flight * 0.05)
	local _, rushingLate = LM.shownProgress(Config, shot, shot.flight * 0.99)
	check(rushingEarly and not rushingLate, string.format("rush %.2f: rushes first, then slows into the landing zone", share))
	-- reaches the end of the found zones sooner than a plain flight would
	local b = share * ZR.TimeShare
	local u = LM.shownProgress(Config, shot, shot.flight * b)
	check(near(u, share, 1e-6), string.format("rush %.2f: the found zones take %.0f%% of their normal time", share, ZR.TimeShare * 100))
end
do
	-- Perfect + Rush + fast-forward together still land on time
	local shot = shotFor(44000, true, 0.9, { at = 3, seconds = L.FastForwardSeconds })
	local landAt = 3 + L.FastForwardSeconds
	local ok, at = monotonic({ distance = shot.distance, flight = landAt, perfect = true, rush = 0.9, ff = shot.ff })
	check(ok, string.format("Perfect + Rush + speed-up: never goes backwards (first bad at %.2f s)", at))
	check(near(LM.shownProgress(Config, shot, landAt), 1), "Perfect + Rush + speed-up: touches down when the server says")
end

----------------------------------------------------------------------
print("S18 lists in Config:")
check(#Config.SeedTrails == #Config.Seeds, "one trail per seed (" .. #Config.Seeds .. ")")
local trailsOk = true
for _, tr in Config.SeedTrails do
	trailsOk = trailsOk and #tr.Colors >= 1 and tr.Width > 0 and tr.Life > 0 and (tr.Sparkle or 0) >= 0
end
check(trailsOk, "every trail has colours, a width and a life")
check(#Config.CameraComfort.Levels == #Config.CameraComfort.Names and Config.CameraComfort.Levels[1] == 1, "camera comfort: full shake first, one name per level")
local maxApex = L.ApexMax + 30 -- hand height on the ridge + the highest arc
check(Config.ZoneGates.HeaderBottom > maxApex, "zone gate beams sit above the highest seed arc")
check(Config.Map.FarGroundPiece <= 2048, "far ground pieces fit Roblox's 2,048-stud part limit")
local purple = false
for _, c in Config.FlightHud.LuckColors do
	local h, s = c:ToHSV()
	if s > 0.3 and h > 0.7 and h < 0.9 then
		purple = true
	end
end
check(not purple, "no purple in the flight luck colours (Selim's UI rule)")
do
	-- the rainbow luck number and rainbow trails never cycle through purple
	local FF = luau.load(fs.readFile("src/ReplicatedStorage/FlightFlair.lua"), { debugName = "FlightFlair", environment = setmetatable({
		game = { GetService = function() return {} end },
		script = { Parent = { WaitForChild = function() return {} end } },
		require = function() return {} end,
		Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame, math = math, string = string, table = table,
	}, { __index = _G }) })
	local okLoad, mod = pcall(FF)
	if okLoad and type(mod) == "table" and mod.rainbowHue then
		local worst = 0
		for i = 0, 2000 do
			worst = math.max(worst, mod.rainbowHue(i * 0.013, Config.FlightHud.RainbowSpeed))
		end
		check(worst <= 0.66, string.format("rainbow stays red-to-blue, never purple (highest hue %.2f)", worst))
	else
		check(false, "FlightFlair.rainbowHue loads offline: " .. tostring(mod))
	end
end

print(if failures == 0 then "All S18 checks passed." else failures .. " S18 check(s) FAILED.")
if failures > 0 then
	error("S18 checks failed")
end
