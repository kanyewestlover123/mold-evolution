-- S20 checks outside Studio (Lune): the 204 Blender plants of zones 7-20 (98 + 106 from 2026-11-18).
--   * every zone 7-20 plant has its own model, and every model belongs to a real plant
--   * every face is readable: nothing solid in front of the eyes or the mouth
--   * every material slot is a real Roblox material, every particle kind exists
--   * every moving piece belongs to a real animation, and the animations move it
--   * the tier aura ladder: commonest plants plain, the rarest with a halo, Secret gold
--   * a plant with its aura and particles stays inside the phone part budget,
--     and a garden of 36 of the heaviest stays inside Config.PlantIdle-free limits
--   * blinking blinks; sleepy plants stay asleep
--   * no strong purple in the colours the S20 art adds itself
-- Usage (from "Projects/Siege Engine"):  lune run tools/s20_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("./model_runtime")

local env = setmetatable({
	Vector3 = rb.Vector3, Color3 = rb.Color3, CFrame = rb.CFrame, Instance = rb.Instance, Enum = rb.Enum,
	Vector2 = rb.Vector2, NumberRange = rb.NumberRange, NumberSequence = rb.NumberSequence,
	ColorSequence = rb.ColorSequence, NumberSequenceKeypoint = rb.NumberSequenceKeypoint,
}, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local PM = load("src/ReplicatedStorage/PlantModels.lua")
local Art = load("src/ReplicatedStorage/PlantArtData.lua")
PM.ArtData = Art

local failures = 0
local function check(ok: boolean, msg: string)
	if not ok then
		failures += 1
		print("  FAIL " .. msg)
	end
end

local byId = {}
for _, def in Config.Critters do
	byId[def.Id] = def
end

print("Every zone 7-20 plant has its own Blender model:")
local count = 0
for _, def in Config.Critters do
	if def.Band >= 7 then
		count += 1
		check(Art[def.Id] ~= nil, def.Id .. " has no model")
		check(PM.authored(Config, def), def.Id .. " is not drawn from its model")
	else
		check(Art[def.Id] == nil, def.Id .. " (zone 1-6) must keep its S3/S11 look")
	end
end
for id in Art do
	check(byId[id] ~= nil, id .. " is a model with no plant")
end
check(count == 204, "expected 204 zone 7-20 plants, got " .. count)
print("  " .. count .. " plants")

print("Faces are readable (nothing solid in front of the eyes or mouth):")
local blocked = 0
for id, art in Art do
	local fy, fz = art.face[1], art.face[2]
	-- just in front of the eye and mouth fronts (z -0.88): a piece reaching here hides them
	local spots = { rb.Vector3.new(-0.48, 3.5 + fy, -0.87 + fz), rb.Vector3.new(0.48, 3.5 + fy, -0.87 + fz), rb.Vector3.new(0, 2.95 + fy, -0.87 + fz) }
	for _, p in art.pieces do
		if p.m ~= "Glass" then
			local r = p.r or { 0, 0, 0 }
			local cf = rb.CFrame.new(p.p[1], p.p[2], p.p[3]) * rb.CFrame.Angles(r[1], r[2], r[3])
			for _, spot in spots do
				local l = cf:PointToObjectSpace(spot)
				if math.abs(l.X) < p.s[1] / 2 and math.abs(l.Y) < p.s[2] / 2 and math.abs(l.Z) < p.s[3] / 2 then
					blocked += 1
					check(false, id .. "." .. p.n .. " covers the face")
					break
				end
			end
		end
	end
	-- and there's a head behind the eyes (the face isn't floating in the air)
	local behind = rb.Vector3.new(0, 3.5 + fy, -0.6 + fz)
	local backed = false
	for _, p in art.pieces do
		local r = p.r or { 0, 0, 0 }
		local cf = rb.CFrame.new(p.p[1], p.p[2], p.p[3]) * rb.CFrame.Angles(r[1], r[2], r[3])
		local l = cf:PointToObjectSpace(behind)
		if math.abs(l.X) < p.s[1] / 2 and math.abs(l.Y) < p.s[2] / 2 and math.abs(l.Z) < p.s[3] / 2 then
			backed = true
		end
	end
	check(backed, id .. "'s face has no head behind it")
end
print("  " .. blocked .. " blocked faces")

print("Materials and particles are real:")
local materialNames = {}
for _, item in rb.Enum.Material:GetEnumItems() do
	materialNames[item.Name] = true
end
local M = Config.PlantMaterials
for slot, look in M.Default do
	check(materialNames[look.Material] == true, "default slot " .. slot .. " material " .. tostring(look.Material))
end
for band, zone in M.Zones do
	check(band >= 7 and band <= 20, "material zone " .. band)
	for slot, look in zone do
		check(M.Default[slot] ~= nil, "zone " .. band .. " slot " .. slot .. " is not a known slot")
		check(materialNames[look.Material] == true, "zone " .. band .. " slot " .. slot .. " material " .. tostring(look.Material))
	end
end
for id, art in Art do
	for _, p in art.pieces do
		check(p.m == nil or M.Default[p.m] ~= nil, id .. "." .. p.n .. " uses unknown slot " .. tostring(p.m))
	end
	for _, e in art.emit do
		check(Config.PlantFx.Kinds[e.kind] ~= nil, id .. " emits unknown kind " .. e.kind)
	end
end
for kind, look in Config.PlantFx.Kinds do
	check(Config.Tex[look.Texture] ~= nil, "particle " .. kind .. " texture " .. tostring(look.Texture))
end

print("Every moving piece has an animation and the animations move:")
for id, art in Art do
	local groups = {}
	for _, a in art.anim do
		check(a.kind == "spin" or a.kind == "swing" or a.kind == "bob", id .. " anim kind " .. a.kind)
		groups[a.g] = true
	end
	local used = {}
	for _, p in art.pieces do
		if p.g then
			check(groups[p.g] == true, id .. "." .. p.n .. " is in group " .. p.g .. " that never moves")
			used[p.g] = true
		end
	end
	for g in groups do
		check(used[g] == true, id .. " animates empty group " .. g)
	end
end
-- drive a few in a real model
for _, id in { "OrbitOlive", "PeppermintPinwheel", "PendulumPine", "Snoozebud", "TheFirstSeed" } do
	local m = PM.build(Config, byId[id], nil, 3)
	PM.preparePose(m)
	local root = m.PrimaryPart
	local function where(): { [any]: any }
		local out = {}
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p:GetAttribute("AnimGroup") then
				local w = p:FindFirstChild("PlantAnim")
				out[p] = w and (w :: any).C0.Position
			end
		end
		return out
	end
	PM.animate(Config, m, 0.3)
	local a = where()
	PM.animate(Config, m, 1.1)
	local b = where()
	local moved = false
	for p, pos in a do
		check(pos ~= nil, id .. " moving piece has no joint")
		if pos and b[p] and (pos - b[p]).Magnitude > 0.01 then
			moved = true
		end
	end
	check(moved, id .. "'s moving pieces stand still")
	check(root ~= nil, id .. " root")
	m:Destroy()
end

print("Tier auras by place in the zone:")
for band = 1, 20 do
	local plants = {}
	for _, def in Config.Critters do
		if def.Band == band then
			table.insert(plants, def)
		end
	end
	table.sort(plants, function(x, y)
		return x.Odds > y.Odds
	end)
	local PER_ZONE = { 7, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15 } -- 2026-11-18 more plants
	check(#plants == PER_ZONE[band], "zone " .. band .. " has " .. PER_ZONE[band] .. " plants")
	for i, def in plants do
		local level = PM.auraLevel(Config, def)
		if i <= 3 then
			check(level == nil, def.Id .. " (one of its zone's 3 commonest) should be plain")
		end
		if i == #plants then
			check(level ~= nil and (level.Halo or 0) > 0, def.Id .. " (its zone's rarest) needs a halo")
		end
		if def.Rarity == "Secret" then
			check(level == Config.PlantAuras.Secret, def.Id .. " (Secret) gets the gold aura")
		end
	end
	-- rarer never gets a smaller aura than commoner in the same zone
	local last = -1
	for _, def in plants do
		local level = PM.auraLevel(Config, def)
		local weight = if level then (level.Stars or 0) + (level.Halo or 0) + (level.Glints or 0) + 1 else 0
		check(weight >= last, def.Id .. " has a smaller aura than a commoner plant in its zone")
		last = weight
	end
end

print("Index and My Plants show the aura as a tile ring (pre-S24 fix S20-3):")
do
	local function outlines(m: any): number
		local n = 0
		for _, d in m:GetDescendants() do
			if d:IsA("Highlight") then
				n += 1
			end
		end
		return n
	end
	local ringed, gardenRims = 0, 0
	for _, def in Config.Critters do
		if def.Shape == "Plant" then
			local level = PM.auraLevel(Config, def)
			check((PM.auraColor(Config, def) ~= nil) == (level ~= nil), def.Id .. ": aura colour exactly when it has an aura")
			if level then
				ringed += 1
				-- the little 3D pictures: no outline (it never draws there)
				local m = PM.build(Config, def, nil, 3)
				PM.addAura(Config, def, m, false, false)
				check(outlines(m) == 0, def.Id .. ": no outline made inside the Index / My Plants pictures")
				m:Destroy()
				-- the garden keeps its outline exactly as before
				local g = PM.build(Config, def, nil, 3)
				PM.addAura(Config, def, g)
				local want = if level.Outline then 1 else 0
				check(outlines(g) == want, def.Id .. ": the garden still gets its outline")
				gardenRims += outlines(g)
				g:Destroy()
			end
		end
	end
	-- the two that looked plain before: 4th and 5th of 7 counting up from the commonest.
	-- 2026-11-18 more plants: in bigger zones, every plant from tier step 7 up (the rarer half)
	for band = 1, 20 do
		local plants = {}
		for _, def in Config.Critters do
			if def.Band == band then
				table.insert(plants, def)
			end
		end
		table.sort(plants, function(x, y)
			return x.Odds > y.Odds
		end)
		if #plants == 7 then
			for i = 4, 5 do
				local def = plants[i]
				check(def ~= nil and PM.auraColor(Config, def) ~= nil, `zone {band}: plant {i} of 7 gets a ring`)
			end
		end
		for i, def in plants do
			local tier = PM.step(Config, def)
			check((PM.auraColor(Config, def) ~= nil) == (tier >= 7), `zone {band}: plant {i} of {#plants} (tier {tier}) has a ring exactly from tier 7`)
		end
	end
	local TR = Config.PlantAuras.TileRing
	check(TR and TR.Thickness > 0 and TR.Inset >= 0, "Config.PlantAuras.TileRing has its sizes")
	local progress = fs.readFile("src/StarterPlayerScripts/ProgressUi.client.lua")
	local critter = fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua")
	check(progress:find("addAura(Config,def,model,false,false)", 1, true) ~= nil, "the Index makes no outline")
	check(progress:find("if known then Plants.auraColor(Config,def)", 1, true) ~= nil, "the Index rings found plants only (no hint on ??? tiles)")
	check(progress:find("Ui.ring(", 1, true) ~= nil and critter:find("UiKit.ring(", 1, true) ~= nil, "both screens draw the ring")
	check(critter:find("addAura(Config, def, model, false, false)", 1, true) ~= nil, "My Plants makes no outline")
	print(`  {ringed} plants get a ring; the garden keeps {gardenRims} outlines`)
end

print("Part budget with auras and particles:")
-- pre-S24 fix (S20-8): also count the weather looks (Wet drops etc.) and the S22 garden
-- pedestal the rarest plants of each zone stand on, so this is the real worst case
local GameMath = load("src/ReplicatedStorage/GameMath.lua")
local weathers: { any } = { false }
for _, mu in Config.Mutations do
	if mu.Weather then
		table.insert(weathers, mu)
	end
end
local GS = Config.GardenShow
local worst, worstId = 0, ""
for _, def in Config.Critters do
	local pedestal = 0
	if GS and def.Shape == "Plant" and def.Band then
		local step = GameMath.tierStep(Config, def) -- 2026-11-18: PenClient uses the tier step
		if step >= GS.PedestalFromStep then
			pedestal = 1 -- PenClient adds one Pedestal part
		end
	end
	for _, mutation in { false, Config.Mutations[3] } do
		for _, weather in weathers do
			local m = PM.build(Config, def, mutation or nil, 3, weather or nil)
			PM.preparePose(m)
			PM.addAura(Config, def, m)
			PM.addEffects(Config, m)
			PM.animate(Config, m, 0.5)
			local n = pedestal
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					n += 1
					check(not p.CanCollide and not p.CanTouch and not p.CanQuery, def.Id .. "." .. p.Name .. " must not collide or be touched")
				end
			end
			if n > worst then
				worst, worstId = n, def.Id
			end
			check(n <= Config.PlantArt.MaxParts, def.Id .. " has " .. n .. " parts with its aura, weather and pedestal (max " .. Config.PlantArt.MaxParts .. ")")
			m:Destroy()
		end
	end
end
print("  worst " .. worstId .. " " .. worst .. " parts; a garden of 36 of it is " .. worst * 36)

print("Blinking and sleeping:")
do
	local m = PM.build(Config, byId.Cloudcot, nil, 3)
	PM.setEyes(m, true)
	m:SetAttribute("Blink", true)
	local shutSeen, openSeen = false, false
	for t = 0, 12, 0.05 do
		PM.animate(Config, m, t, 0)
		local eye = m:FindFirstChild("EyeOpen") :: any
		if eye.Transparency == 1 then shutSeen = true else openSeen = true end
	end
	check(shutSeen and openSeen, "a garden plant blinks (open " .. tostring(openSeen) .. ", shut " .. tostring(shutSeen) .. ")")
	local z = PM.build(Config, byId.Snoozebud, nil, 3)
	PM.setEyes(z, true)
	check((z:FindFirstChild("EyeOpen") :: any).Transparency == 1, "Snoozebud stays asleep")
end

print("No strong purple in the S20 art's own colours:")
local function isPurple(c: { number }): boolean
	local h, s, v = rb.Color3.fromRGB(c[1], c[2], c[3]):ToHSV()
	return h >= 0.7 and h <= 0.88 and s >= 0.3 and v > 0.2
end
for id, art in Art do
	for _, p in art.pieces do
		if type(p.c) == "table" then
			check(not isPurple(p.c), id .. "." .. p.n .. " is strong purple")
		end
	end
end

if failures > 0 then
	error(failures .. " S20 check(s) failed")
end
print("PASS: S20 plants")
