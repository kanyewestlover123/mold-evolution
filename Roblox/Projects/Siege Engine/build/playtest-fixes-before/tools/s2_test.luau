-- S2 checks outside Studio (Lune): the growth reveal's timeline, the numbers
-- it reads from Config.Growth, the placeholder plant models, and that the
-- client reveal is driven by the server's stopAt with no teleport and no tap
-- required.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s2_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("./model_runtime")
local Instance, CFrame, Vector3, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok   " else "  FAIL ") .. msg)
	if not ok then
		failures += 1
	end
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

local env = setmetatable({ Instance = Instance, CFrame = CFrame, Vector3 = Vector3, Color3 = Color3, Enum = roblox.Enum }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local PM = load("src/ReplicatedStorage/PlantModels.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local G = Config.Growth

-- Domain invariants for short and long throws: bounces never change the awarded
-- endpoint, go backwards or go below the ground, and stopping stays stopped.
print("Seed settling:")
for _, distance in { 1, 160, 400, 1000, 2800, 5500 } do
	local run = LM.runLength(Config.Landing, distance)
	check(run >= 0 and run <= distance * 0.5, `range {distance}: landing run stays inside the throw`)
	local impact, rest = Vector3.new(3, 0, distance - run), Vector3.new(3, 0, distance)
	local total = LM.settleSeconds(Config.Landing)
	local previousZ, previousTouches = impact.Z, 1
	local valid = true
	for sample = 0, 240 do
		local pos, touches = LM.settlePoint(Config.Landing, impact, rest, total * sample / 240)
		valid = valid and pos.Y >= -1e-6 and math.abs(pos.X - rest.X) < 1e-6
			and pos.Z >= previousZ - 1e-6 and pos.Z <= rest.Z + 1e-6 and touches >= previousTouches
		previousZ, previousTouches = pos.Z, touches
	end
	check(valid, `range {distance}: continuous forward landing stays above ground`)
	local stopped, touches = LM.settlePoint(Config.Landing, impact, rest, total + 10)
	check((stopped - rest).Magnitude < 1e-6 and touches == 4, `range {distance}: seed stops at the authoritative endpoint`)
	for _, boundary in { Config.Landing.Bounce1.Seconds, Config.Landing.Bounce1.Seconds + Config.Landing.Bounce2.Seconds } do
		local left = LM.settlePoint(Config.Landing, impact, rest, boundary - 1e-7)
		local right = LM.settlePoint(Config.Landing, impact, rest, boundary + 1e-7)
		check((left - right).Magnitude < 1e-3, `range {distance}: bounce-to-roll transitions have no jump`)
	end
end

-- 1. timeline
print("Growth timeline:")
local T = GM.growthTimes(Config)
local order = { "sprout", "bud", "full", "wake", "card", "walk", "walkEnd" }
local rising = true
for i = 2, #order do
	if not (T[order[i]] > T[order[i - 1]]) then
		rising = false
	end
end
check(rising, "sprout < bud < full < wake < card < walk < walkEnd")
check(near(T.sprout, G.PauseSeconds), "the first stage pops after the pause")
check(near(T.bud - T.sprout, G.StageSeconds) and near(T.full - T.bud, G.StageSeconds) and near(T.wake - T.full, G.StageSeconds), "each stage lasts StageSeconds")
-- S10 feel fix: after the wake the name fills in (Drama.Name), then the payoff holds (Drama.Hold)
local D0 = G.Drama[0]
check(near(T.card - T.wake, G.WakeSeconds + D0.Name), "the payoff follows the wake and the name fill")
check(near(T.walk - T.card, D0.Hold), "the walk starts Drama.Hold after the payoff")
check(near(T.walkEnd - T.walk, G.WalkSeconds), "the camera comes back WalkSeconds after the walk starts")
local total = G.PauseSeconds + D0.Build + 3 * G.StageSeconds + G.WakeSeconds + D0.Name + D0.Hold + G.WalkSeconds
local T4 = GM.growthTimes(Config, 4)
check(T4.walkEnd > T.walkEnd + 2, string.format("a very lucky reveal lasts clearly longer (%.2f s vs %.2f s)", T4.walkEnd, T.walkEnd))
check(near(T.walkEnd, total), string.format("whole reveal matches the Config comment formula (%.2f s)", total))
check(T.walkEnd >= 4 and T.walkEnd <= 7, string.format("whole reveal is about 5 s (%.2f s)", T.walkEnd))
check(near(G.PauseSeconds, 0.5) and near(G.WalkSeconds, 2), "brief: half-second pause, 2 s walk-off")

-- 2. the numbers fit inside their windows
print("Growth numbers:")
check(G.CrackAt >= 0 and G.CrackAt < G.PauseSeconds, "the crack opens during the pause")
check(G.PopSeconds > 0 and G.PopSeconds <= G.StageSeconds, "each pop settles before the next stage")
check(G.PopFrom > 0 and G.PopFrom < 1 and G.PopOvershoot >= 1, "pops grow from small, past full size, then settle")
check(G.JumpAt >= 0 and G.JumpAt < 1, "eyes open before the little jump, inside WakeSeconds")
check(G.RootPullSeconds > 0 and G.RootPullSeconds < G.WalkSeconds, "roots come out before the walk ends")
check(G.DirtFlySeconds > 0 and G.DirtFlySeconds <= T.wake - T.sprout, "dirt bits are gone before it wakes")
check(G.TapAfter > 0 and T.card + G.TapAfter < T.walkEnd, "there is a window to tap-skip after the card")
check(G.SafetySeconds > 0, "a safety release exists")
check(G.CameraEnd > 0 and G.CameraStart > 0 and G.WalkCameraBack >= 1 and G.CameraGlide > 0, "camera moves in on the plant (S15: pushes in, TFFA-style), and backs away while it walks")
check(G.Card and G.Card.Height > 0 and G.Card.Width > 0 and G.Card.Width <= 1 and G.Card.MaxWidth > 0 and G.Card.PopSeconds > 0, "card size and pop are set")
local longest = 0
for _, c in Config.Critters do
	longest = math.max(longest, #c.Name)
end
check(longest * G.TypeSeconds < G.CardHoldSeconds, string.format("the longest name (%d letters) types in before it walks off", longest))

-- every Config.Growth.X the client scripts read must exist
for _, path in { "src/StarterPlayerScripts/CritterUi.client.lua", "src/StarterPlayerScripts/LaunchVisuals.client.lua" } do
	local src = fs.readFile(path)
	local missing = {}
	local seen = {}
	for key in string.gmatch(src, "%f[%w_]G%.([%a_][%w_]*)") do
		if not seen[key] then
			seen[key] = true
			if G[key] == nil then
				table.insert(missing, key)
			end
		end
	end
	check(#missing == 0, path .. " only reads Config.Growth numbers that exist" .. (if #missing > 0 then " (missing: " .. table.concat(missing, ", ") .. ")" else ""))
end

-- 3. the client reveal
print("Client reveal (source):")
local ui = fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua")
check(not string.find(ui, "Config.CritterRelease", 1, true) and not string.find(ui, "%f[%w_]R%.%a"), "CritterUi no longer reads the removed CritterRelease reveal numbers")
check(not string.find(ui, "CritterModels", 1, true), "the reveal grows a plant (PlantModels), not the old animal model")
check(string.find(ui, "PlantModels.build", 1, true) ~= nil and string.find(ui, "PlantModels.setEyes", 1, true) ~= nil, "it builds plant stages and opens their eyes")
check(not string.find(ui, "PivotTo", 1, true) and not string.find(ui, "goHome", 1, true) and not string.find(ui, "\"GoHome\"", 1, true), "no teleport to the pen after a reveal")
check(string.find(ui, "GetServerTimeNow", 1, true) ~= nil and string.find(ui, "data.stopAt", 1, true) ~= nil, "the reveal is timed from the server's stopAt")
check(string.find(ui, "GameMath.growthTimes", 1, true) ~= nil, "it uses the shared timeline")
check(string.find(ui, "\"SkipReveal\"", 1, true) ~= nil and string.find(ui, "times.card + G.TapAfter", 1, true) ~= nil, "a tap after the card may SkipReveal (same window as the server)")
check(not string.find(ui, "while not tapped", 1, true), "no tap is needed to finish")
check(string.find(ui, "SetAttribute(\"CameraBusy\", false)", 1, true) ~= nil, "the camera is handed back")
check(string.find(ui, "G.SafetySeconds", 1, true) ~= nil, "a safety timer releases the camera and screen")
local srv = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(string.find(srv, "growthTimes(Config, shot.drama).card + G.TapAfter", 1, true) ~= nil, "server accepts SkipReveal from card + TapAfter")
local cs = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(string.find(cs, "growthTimes(Config, drama).walkEnd", 1, true) ~= nil and string.find(cs, "stopAt = stopAt", 1, true) ~= nil and string.find(cs, "deliverAt = if where == \"Held\"", 1, true) ~= nil, "server sends stopAt and puts it in the hands at walkEnd (see hand_delivery_test)")

-- 4. plant models
print("Plant models:")
local def = Config.Critters[1]
local golden, giant, rainbow = GM.mutation(Config, "Golden"), GM.mutation(Config, "Giant"), GM.mutation(Config, "Rainbow")
check(GM.mutation(Config, "") == nil, "an empty mutation id means none")
local heights = {}
for stage = 1, 3 do
	local m = PM.build(Config, def, nil, stage)
	local root = m.PrimaryPart
	check(root ~= nil and root.Name == "Root" and root.Anchored == true, `stage {stage}: anchored Root is the PrimaryPart`)
	check(m:GetAttribute("Stage") == stage, `stage {stage}: Stage attribute`)
	check(m:GetAttribute("Height") >= PM.StageHeight[stage] * def.Size - 1e-6, `stage {stage}: Height contains the stage geometry`)
	local loose = 0
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= root then
			if p.Anchored or p.CanCollide or not p:FindFirstChildOfClass("WeldConstraint") then
				loose += 1
			end
		end
	end
	check(loose == 0, `stage {stage}: every piece is welded, unanchored and non-colliding`)
	heights[stage] = m:GetAttribute("Height")
	if stage < 3 then
		check(m:FindFirstChild("EyeOpen") == nil, `stage {stage}: no face yet`)
	end
end
check(heights[1] < heights[2] and heights[2] < heights[3], "each stage is taller")

local full = PM.build(Config, def, nil, 3)
local function eyes(m: any, name: string): number
	local n, shown = 0, 0
	for _, p in m:GetChildren() do
		if p.Name == name then
			n += 1
			if p.Transparency < 1 then
				shown += 1
			end
		end
	end
	return if n == 0 then -1 else shown / n
end
check(eyes(full, "EyeShut") == 1 and eyes(full, "EyeOpen") == 0, "full plant starts with its eyes shut")
PM.setEyes(full, true)
check(eyes(full, "EyeShut") == 0 and eyes(full, "EyeOpen") == 1, "setEyes opens them")
local spot = CFrame.new(10, 2, -30)
PM.place(full, spot)
check((full.PrimaryPart.CFrame.Position - spot.Position).Magnitude < 1e-6, "place moves the Root")

if giant then
	check(PM.build(Config, def, giant, 3):GetAttribute("Height") > heights[3], "Giant plants are bigger")
end
if rainbow then
	local painted = 0
	for _, p in PM.build(Config, def, rainbow, 3):GetChildren() do
		if p:GetAttribute("Paint") then
			painted += 1
		end
	end
	check(painted > 0, "Rainbow plants tag parts for colour cycling")
end
if golden then
	local m = PM.build(Config, def, golden, 3)
	local bit = m:FindFirstChild("Bit")
	check(bit ~= nil and bit.Reflectance > 0, "Golden plants are shiny")
end

if failures > 0 then
	error(`{failures} S2 check(s) failed`)
end
print("All S2 checks passed.")
