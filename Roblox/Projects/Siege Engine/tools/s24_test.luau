-- S24 checks outside Studio (Lune): weather and mutations.
--   * the four new events, their mutations and multipliers (the plan's numbers)
--   * Selim's choices: 12-18 minute gap, rarer events give bigger mutations, Diamond
--     and Galaxy get at least reveal level 4 (sky flash, beam, chat line)
--   * Diamond (1 in 10,000) and Galaxy (1 in 50,000) roll at their rate and never stack
--     with Rainbow, Gold or Big
--   * Studio test switches are off, the event order only works in Studio
--   * no purple: new event tints, skies and banners, every zone under each new tint,
--     new mutation colours and every new look colour
--   * every plant with every new look (and every random + weather pair) stays inside the
--     phone part budget, never collides, adds its look once, and its particles switch off
--     far away; the floating diamond and the stars really move
--   * plants dancing through a change of event never jump in one frame (60 and 15 fps)
-- Usage (from "Projects/Siege Engine"):  lune run tools/s24_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("./model_runtime")

-- a tiny stand-in for Roblox's Random (same interface the game uses)
local Random = {}
Random.__index = Random
function Random.new(seed: number?)
	return setmetatable({ s = (seed or 1) % 2147483647 }, Random)
end
function Random:NextNumber(a: number?, b: number?): number
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	if a and b then
		return a + (b - a) * r
	end
	return r
end

local env = setmetatable({
	Vector3 = rb.Vector3,
	Color3 = rb.Color3,
	CFrame = rb.CFrame,
	Instance = rb.Instance,
	Enum = rb.Enum,
	Vector2 = rb.Vector2,
	NumberRange = rb.NumberRange,
	NumberSequence = rb.NumberSequence,
	ColorSequence = rb.ColorSequence,
	NumberSequenceKeypoint = rb.NumberSequenceKeypoint,
	ColorSequenceKeypoint = rb.ColorSequenceKeypoint,
	Random = Random,
}, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local PM = load("src/ReplicatedStorage/PlantModels.lua")
local Looks = load("src/ReplicatedStorage/MutationLooks.lua")
local Motion = load("src/ReplicatedStorage/PlantMotion.lua")
PM.ArtData = load("src/ReplicatedStorage/PlantArtData.lua")
Looks.ArtData = load("src/ReplicatedStorage/MutationArtData.lua")
PM.Looks = Looks

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok   " else "  FAIL ") .. msg)
	if not ok then
		failures += 1
	end
end

----------------------------------------------------------------------
print("S24 events and mutations (the plan's numbers)")
local want = {
	BloomFestival = { "Blooming", 8 },
	CandyRain = { "Sugared", 20 },
	AuroraDay = { "Aurora", 50 },
	GoldenHour = { "Radiant", 60 },
}
for id, w in want do
	local e = GM.weatherEvent(Config, id)
	local m = GM.mutation(Config, w[1])
	check(e ~= nil and e.Mutation == w[1], id .. " gives " .. w[1])
	check(m ~= nil and m.Multiplier == w[2] and m.Weather == id, w[1] .. " is x" .. w[2] .. " and only during " .. id)
	check(
		m ~= nil and m.Look == w[1] and Config.MutationLooks[w[1]] ~= nil,
		w[1] .. " has its own permanent plant look"
	)
	check(e ~= nil and e.Chance == 0.25, id .. " gives its mutation 1 in 4 like the old events (Selim)")
	check(
		e ~= nil and typeof(e.Banner) == "string" and e.Banner:find(m and m.Name or "?", 1, true) ~= nil,
		id .. " banner names the mutation"
	)
	check(Config.WeatherArt[id] ~= nil, id .. " has a sky look (WeatherArt)")
end
check(#Config.Weather.Events == 7, "7 weather events in all (" .. #Config.Weather.Events .. ")")
check(
	Config.Weather.GapMin == 12 * 60 and Config.Weather.GapMax == 18 * 60,
	"events come every 12 to 18 minutes (Selim)"
)
-- Selim: rarer events give bigger mutations
local list = {}
for _, e in Config.Weather.Events do
	table.insert(list, { w = e.Weight, x = GM.mutation(Config, e.Mutation).Multiplier, id = e.Id })
end
local ordered = true
for _, a in list do
	for _, b in list do
		if
			a.w > b.w
			and a.x > b.x
			and (a.id == "BloomFestival" or a.id == "CandyRain" or a.id == "AuroraDay" or a.id == "GoldenHour")
		then
			ordered = false
		end
	end
end
check(ordered, "no new event is both more common and bigger than another event")
check(
	GM.weatherEvent(Config, "BloomFestival").Weight == 3
		and GM.weatherEvent(Config, "CandyRain").Weight == 2
		and GM.weatherEvent(Config, "AuroraDay").Weight == 1
		and GM.weatherEvent(Config, "GoldenHour").Weight == 1,
	"weights 3 / 2 / 1 / 1 (Selim)"
)

local diamond, galaxy = GM.mutation(Config, "Diamond"), GM.mutation(Config, "Galaxy")
check(
	diamond.Multiplier == 50 and diamond.Chance == 0.0015 and not diamond.Weather, -- 2026-11-18 economy: was 1 in 10,000
	"Diamond x50, 1 in 667, on any throw"
)
check(
	galaxy.Multiplier == 100 and galaxy.Chance == 0.0003 and not galaxy.Weather, -- 2026-11-18 economy: was 1 in 50,000
	"Galaxy x100, 1 in 3,333, on any throw"
)
check(
	GM.mutationReveal(Config, diamond, nil) >= 4 and GM.mutationReveal(Config, galaxy, nil) >= 4,
	"Diamond and Galaxy reveal at level 4+ (sky flash, beam, chat line; Selim)"
)
check(
	Config.RevealSocial.BeamFrom <= 4 and Config.RevealSocial.ChatFrom <= 4,
	"level 4 is where the beam and chat line start"
)
check(
	-- 2026-11-18 HUGE MUTANTS: every mutation is at least level 1 (time for the pump-up),
	-- but only Diamond and Galaxy get the sky flash and beam
	GM.mutationReveal(Config, GM.mutation(Config, "Golden"), GM.mutation(Config, "Blooming")) == 1,
	"Gold and Blooming reveal at level 1 (pump-up), not the Diamond/Galaxy level"
)
check(GM.mutationReveal(Config, nil, nil) == 0, "no mutation, no change")
check(
	math.abs(GM.resultOneIn(Config, 5, galaxy, nil, nil) - 5 / galaxy.Chance) < 1,
	"a 1 in 5 Galaxy plant shows 1 in 16,667"
)
check(
	GM.income(Config, "Piproot", "Galaxy", "Radiant") == 100 * 60,
	"Galaxy + Radiant Piproot earns 1 x 100 x 60 = 6,000/s"
)

-- one roll: sweep the roll evenly and count what each part of it gives
local counts, n = {}, 1000000
for i = 0, n - 1 do
	local r = (i + 0.5) / n
	local m = GM.rollMutation(Config, function()
		return r
	end)
	local id = if m then m.Id else "none"
	counts[id] = (counts[id] or 0) + 1
end
check(
	math.abs((counts.Galaxy or 0) / n - galaxy.Chance) < 1e-6,
	("Galaxy exactly its chance of the roll (%d per million)"):format(counts.Galaxy or 0)
)
check(
	math.abs((counts.Diamond or 0) / n - diamond.Chance) < 1e-6,
	("Diamond exactly its chance of the roll (%d per million)"):format(counts.Diamond or 0)
)
check(
	math.abs((counts.Rainbow or 0) / n - GM.mutation(Config, "Rainbow").Chance) < 1e-6
		and math.abs((counts.Golden or 0) / n - GM.mutation(Config, "Golden").Chance) < 1e-6
		and math.abs((counts.Giant or 0) / n - GM.mutation(Config, "Giant").Chance) < 1e-6,
	"Rainbow, Gold and Big keep their exact chances"
)
check(
	(counts.none or 0)
			+ (counts.Galaxy or 0)
			+ (counts.Diamond or 0)
			+ (counts.Rainbow or 0)
			+ (counts.Golden or 0)
			+ (counts.Giant or 0)
		== n,
	"one roll gives at most one of them (never stack)"
)
check(GM.rollWeatherMutation(Config, "CandyRain", function()
	return 0
end) == GM.mutation(Config, "Sugared"), "Candy Rain gives Sugared")

check(
	Config.Testing.StudioMutation == "" and Config.Testing.StudioWeatherMutation == false,
	"the Studio test switches are off"
)
local critter = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(
	critter:find("studio and typeof(T.StudioMutation)", 1, true) ~= nil
		and critter:find("studio and T.StudioWeatherMutation", 1, true) ~= nil,
	"both test switches only work in Studio"
)
check(
	critter:find("GameMath.mutationReveal(Config, mutation, weatherMut)", 1, true) ~= nil,
	"the server uses the mutation's reveal level"
)
local ws = fs.readFile("src/ServerScriptService/WeatherServer.lua")
check(ws:find("if fast() and typeof(order)", 1, true) ~= nil, "the Studio event order only applies in Studio fast mode")

----------------------------------------------------------------------
print("No purple (Selim's UI rule, and pinks that turn lilac under a tint)")
local function isPurple(c: Color3): boolean
	local h, s, v = c:ToHSV()
	return h >= 0.68 and h <= 0.88 and s >= 0.08 and v > 0.2
end
local purple = {}
for id in want do
	for _, key in { "Color", "Tint", "Sky" } do
		if isPurple(Config.WeatherArt[id][key]) then
			table.insert(purple, id .. " " .. key)
		end
	end
	local t = Config.WeatherArt[id].Tint
	check(math.min(t.R, t.G, t.B) >= 0.78, id .. " tint stays bright (no dark screen)")
	check(t.B <= math.max(t.R, t.G) + 0.01, id .. " tint doesn't lean blue (S19-3)")
	for i, b in Config.Bands do
		for _, key in { "GroundA", "GroundB", "CliffTop", "CliffDirt", "Label" } do
			local c = b[key]
			if c and isPurple(rb.Color3.new(c.R * t.R, c.G * t.G, c.B * t.B)) and not isPurple(c) then
				table.insert(purple, b.Name .. " " .. key .. " in " .. id)
			end
		end
	end
end
for _, m in Config.Mutations do
	if (m.Look or m.Id == "Diamond" or m.Id == "Galaxy") and isPurple(m.Color) then
		table.insert(purple, m.Id .. " colour")
	end
end
-- a colour list that fades from one colour into the next must never pass through lilac
-- (blue fading into pink does: S24 texture preview, 2026-11-18)
local function fades(name: string, list: { Color3 }, loop: boolean)
	local n = #list
	for i = 1, if loop then n else n - 1 do
		local a, b = list[i], list[i % n + 1]
		for _, k in { 0.25, 0.5, 0.75 } do
			if isPurple(a:Lerp(b, k)) then
				table.insert(purple, name .. " fade " .. i .. "->" .. (i % n + 1))
				break
			end
		end
	end
end
fades("WeatherFx.RibbonColors", Config.WeatherFx.RibbonColors, true)
fades("MutationLooks.Aurora.Colors", Config.MutationLooks.Aurora.Colors, false)
fades("MutationLooks.Galaxy.RingColors", Config.MutationLooks.Galaxy.RingColors, false)
local function scan(name: string, v: any)
	if typeof(v) == "Color3" then
		if isPurple(v) then
			table.insert(purple, name)
		end
	elseif type(v) == "table" then
		for k, x in v do
			scan(name .. "." .. tostring(k), x)
		end
	end
end
scan("MutationLooks", Config.MutationLooks)
for _, key in { "PetalColors", "SprinkleColors", "RibbonColors", "MoteColor", "CandyCloudColor" } do
	scan("WeatherFx." .. key, Config.WeatherFx[key])
end
check(#purple == 0, "no purple or lilac: " .. table.concat(purple, ", "))

----------------------------------------------------------------------
print("No look turns a plant purple (every piece of every plant)")
-- A look that tints a plant mixes its colour into the plant's own: ice blue or cobalt into a
-- pink plant comes out lilac (seen live 2026-11-18 on a Galaxy Tulip Tumbler). Compare every
-- piece with the same piece on the plain plant.
do
	local lilac = {}
	local function pieces(m: any): { any }
		local out = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				local look = d:FindFirstAncestorWhichIsA("Folder")
				if not (look and look.Name:sub(1, 7) == "MutLook") then
					table.insert(out, d)
				end
			end
		end
		return out
	end
	for _, def in Config.Critters do
		if def.Shape == "Plant" then
			local plain = pieces(PM.build(Config, def, nil, 3))
			for _, id in { "Diamond", "Galaxy", "Sugared", "Radiant" } do
				local mu = GM.mutation(Config, id)
				local isWeather = mu.Weather ~= nil
				local m = if isWeather then PM.build(Config, def, nil, 3, mu) else PM.build(Config, def, mu, 3)
				local now = pieces(m)
				if #now ~= #plain then
					table.insert(lilac, def.Id .. " " .. id .. " piece count changed")
				else
					for i, p in now do
						if isPurple(p.Color) and not isPurple(plain[i].Color) then
							table.insert(lilac, def.Id .. " " .. id)
							break
						end
					end
				end
			end
		end
	end
	check(
		#lilac == 0,
		"no look turns any plant purple (" .. #lilac .. "): " .. table.concat(lilac, ", ", 1, math.min(#lilac, 8))
	)
end

----------------------------------------------------------------------
print("Every plant with every new look")
local maxParts = Config.PlantArt.MaxParts
local worst, worstName = 0, ""
local over, collide, twice, missing, lively, built = {}, 0, 0, {}, 0, 0
local function count(m: any): number
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end
local randoms = { false, "Diamond", "Galaxy" }
local weathers = { false, "Blooming", "Sugared", "Aurora", "Radiant" }
for _, def in Config.Critters do
	if def.Shape == "Plant" then
		for _, r in randoms do
			for _, w in weathers do
				if r or w then
					local mut = if r then GM.mutation(Config, r) else nil
					local wm = if w then GM.mutation(Config, w) else nil
					local m = PM.build(Config, def, mut, 3, wm)
					built += 1
					-- the aura the garden adds on top (the heaviest case)
					PM.addAura(Config, def, m, true, true)
					local n = count(m)
					if n > worst then
						worst, worstName = n, def.Id .. " " .. tostring(r) .. "+" .. tostring(w)
					end
					if n > maxParts then
						table.insert(over, def.Id .. " " .. tostring(r) .. "+" .. tostring(w) .. " (" .. n .. ")")
					end
					for _, d in m:GetDescendants() do
						if d:IsA("BasePart") and (d.CanCollide or d.CanTouch or d.CanQuery) then
							collide += 1
						end
					end
					for _, id in { r, w } do
						if id and not m:FindFirstChild("MutLook" .. id) then
							table.insert(missing, def.Id .. " " .. id)
						end
					end
					local before = #m:GetDescendants()
					if mut then
						Looks.apply(Config, m, mut)
					end
					if wm then
						PM.applyWeather(Config, m, wm)
					end
					if #m:GetDescendants() ~= before then
						twice += 1
					end
					PM.setLively(m, false)
					for _, d in m:GetDescendants() do
						if d:IsA("ParticleEmitter") and d.Name:sub(1, 5) == "MutFx" and d.Enabled then
							lively += 1
						end
					end
				end
			end
		end
	end
end
print(("  built %d plants; worst %d parts (%s), budget %d"):format(built, worst, worstName, maxParts))
check(#over == 0, "every plant, look and aura together stays inside the phone part budget " .. table.concat(over, ", "))
check(collide == 0, "no look piece collides, touches or blocks clicks (" .. collide .. ")")
check(#missing == 0, "every look is added " .. table.concat(missing, ", "))
check(twice == 0, "adding a look twice adds nothing (" .. twice .. ")")
check(lively == 0, "look particles switch off far away (" .. lively .. " left on)")

-- the old weather mutations keep their S7 look; the new ones skip the S7 outline
local plain = Config.Critters[1]
local wet = PM.build(Config, plain, nil, 3, GM.mutation(Config, "Wet"))
check(wet:FindFirstChild("WeatherParticles", true) ~= nil, "Wet keeps its S7 sparkles")
local bloom = PM.build(Config, plain, nil, 3, GM.mutation(Config, "Blooming"))
check(
	bloom:FindFirstChild("WeatherParticles", true) == nil and bloom:FindFirstChildOfClass("Highlight") == nil,
	"Blooming has its own look (no S7 outline, which would use up Highlights)"
)
check(bloom:GetAttribute("WeatherLook") == "Blooming", "the plant remembers its weather look")
local flowers, sprinkles = 0, 0
for _, d in bloom:GetDescendants() do
	if d.Name == "MutFlower" then
		flowers += 1
	end
end
local sugar = PM.build(Config, plain, nil, 3, GM.mutation(Config, "Sugared"))
for _, d in sugar:GetDescendants() do
	if d.Name == "MutSprinkle" then
		sprinkles += 1
	end
end
check(
	flowers == Config.MutationLooks.Blooming.Flowers * #Looks.ArtData.Flower,
	"Blooming grows " .. Config.MutationLooks.Blooming.Flowers .. " flowers (" .. flowers .. " pieces)"
)
check(
	sprinkles == Config.MutationLooks.Sugared.Sprinkles,
	"Sugared has " .. Config.MutationLooks.Sugared.Sprinkles .. " sprinkles (" .. sprinkles .. ")"
)
local aurora = PM.build(Config, plain, nil, 3, GM.mutation(Config, "Aurora"))
local beams = 0
for _, d in aurora:GetDescendants() do
	if d:IsA("Beam") then
		beams += 1
	end
end
check(beams == 2, "Aurora's ribbon is one loop of 2 beams (no parts)")
local radiant = PM.build(Config, plain, nil, 3, GM.mutation(Config, "Radiant"))
check(radiant:FindFirstChild("MutFxHalo", true) ~= nil, "Radiant has its sunburst")

-- the floating diamond and the orbiting stars move (their welds change)
local function welds(m: any, name: string): { any }
	local out = {}
	for _, d in m:GetDescendants() do
		if d:IsA("Weld") and d.Part1 and d.Part1.Name == name then
			table.insert(out, d)
		end
	end
	return out
end
local dm = PM.build(Config, plain, diamond, 3)
local gw = welds(dm, "MutGem")
check(#gw == #Looks.ArtData.Gem, "the diamond is the " .. #Looks.ArtData.Gem .. "-block Blender gem")
local c0 = gw[1] and gw[1].C0
PM.animate(Config, dm, 0.37, 0)
check(
	gw[1] ~= nil
		and (gw[1].C0.Position - c0.Position).Magnitude + math.abs(gw[1].C0.LookVector:Dot(c0.LookVector) - 1)
			> 1e-3,
	"the diamond bobs and spins"
)
local h = dm:GetAttribute("Height")
check(gw[1] ~= nil and gw[1].C0.Position.Y > h, "the diamond floats above the plant's head")
local gx = PM.build(Config, plain, galaxy, 3)
local sw = welds(gx, "MutStar")
check(#sw == Config.MutationLooks.Galaxy.Stars, "Galaxy has " .. Config.MutationLooks.Galaxy.Stars .. " orbiting stars")
local s0 = sw[1] and sw[1].C0.Position
PM.animate(Config, gx, 1.1, 0)
check(sw[1] ~= nil and (sw[1].C0.Position - s0).Magnitude > 0.05, "the stars orbit")
local ringBeams = 0
for _, d in gx:GetDescendants() do
	if d:IsA("Beam") and d.Name:sub(1, 7) == "MutRing" then
		ringBeams += 1
	end
end
check(ringBeams == 2, "Galaxy's planet ring is beams, not parts")
check(
	dm:GetAttribute("Scale") > PM.build(Config, plain, nil, 3):GetAttribute("Scale"),
	"Diamond plants are drawn bigger"
)

----------------------------------------------------------------------
print("Plants dancing through a change of weather (roblox-animation: no one-frame jumps)")
local I = Config.PlantIdle
local styles = { I.Dance }
for _, d in I.EventDance do
	table.insert(styles, d)
end
local maxRate, maxAmp = 0, { hop = 0, twist = 0, arms = 0 }
for _, d in styles do
	maxRate = math.max(maxRate, d.Rate)
	maxAmp.hop = math.max(maxAmp.hop, d.Hop)
	maxAmp.twist = math.max(maxAmp.twist, d.Twist)
	maxAmp.arms = math.max(maxAmp.arms, d.Arms)
end
check(
	I.EventDance.BloomFestival and I.EventDance.CandyRain and I.EventDance.AuroraDay and I.EventDance.GoldenHour,
	"each new event has its own dance"
)
-- the events in a row, including straight from one to the next (a summoned event)
local timeline =
	{ { "Rain", 3 }, { "CandyRain", 3 }, { "", 1 }, { "GoldenHour", 2.5 }, { "AuroraDay", 2.5 }, { "", 1.5 } }
local function play(fps: number, smooth: boolean): (number, any)
	local dt = 1 / fps
	local style = nil
	local phase, weight, clock = 0, 0, 0
	local last = nil
	local worst = 0
	local worstK = {}
	for _, step in timeline do
		local target = I.EventDance[step[1]] or I.Dance
		local on = step[1] ~= ""
		for _ = 1, math.floor(step[2] * fps) do
			clock += dt
			weight = Motion.ease(weight, if on then 1 else 0, dt, I.DanceEase)
			local hop, tw, arms
			if smooth then
				if on or not style then
					style = Motion.styleToward(style, target, dt, I.DanceEase)
				end
				phase = (phase + dt * style.Rate) % (math.pi * 4)
				hop, tw, arms = Motion.dance(phase, style, 0.3)
			else
				-- the S22 way: clock x the new event's numbers at once
				local d = target
				hop, tw, arms =
					math.abs(math.sin(clock * d.Rate + 0.3)) * d.Hop,
					math.sin(clock * d.Rate * 0.5 + 0.3) * d.Twist,
					math.sin(clock * d.Rate + 0.3) * d.Arms
			end
			local w = Motion.smooth(weight)
			local now = { hop = hop * w, twist = tw * w, arms = arms * w }
			if last then
				for k, v in now do
					-- the most a steady dance can move in one frame, plus easing in or out
					local limit = (maxRate * maxAmp[k] + maxAmp[k] / I.DanceEase * 2) * dt * 1.05
					local over = math.abs(v - last[k]) / limit
					if over > worst then
						worst, worstK = over, { k = k, step = step[1] }
					end
				end
			end
			last = now
		end
	end
	return worst, worstK
end
for _, fps in { 60, 15 } do
	local w, k = play(fps, true)
	check(
		w <= 1,
		("%d fps: every frame inside the limit (worst %.2f of the limit, %s during %s)"):format(
			fps,
			w,
			tostring(k.k),
			tostring(k.step)
		)
	)
end
local oldWorst = play(60, false)
check(oldWorst > 1, ("the same test catches a dance that switches at once (%.1fx the limit)"):format(oldWorst))

print()
if failures > 0 then
	print(("S24: %d check(s) FAILED"):format(failures))
	error("S24 checks failed")
end
print("S24: all checks passed.")
