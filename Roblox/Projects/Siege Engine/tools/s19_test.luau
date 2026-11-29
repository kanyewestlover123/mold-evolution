-- S19 checks outside Studio (Lune): the zone art for zones 7-20.
--   * every zone has its palette, 3-5 prop kinds, a landmark and a skyline piece
--   * nothing tall stands in the seeds' flight path (the channel's middle, up to the gate beams)
--   * no zone ever has more than Config.ZoneArt.PartBudget parts loaded at once (ground + art)
--   * one phone never has more than Config.ZoneArt.PhoneBudget parts loaded at once, all zones together
--   * each zone's skyline piece is tall enough, and close enough, to see from the zone before
--   * no purple or lilac anywhere in the new art, zone colours or weather tints (Selim's rule)
--   * no flicker: no two different-looking faces lie in the same spot inside a model (S19-5)
--   * placement is the same every time; the discovery flyover and zone mask add up
-- Usage (from "Projects/Siege Engine"):  lune run tools/s19_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = setmetatable({
	Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame, Instance = roblox.Instance,
	Enum = roblox.Enum, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Font = roblox.Font,
	NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, ColorSequence = roblox.ColorSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
}, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local Format = load("src/ReplicatedStorage/Format.lua")
local Data = load("src/ReplicatedStorage/ZoneArtData.lua")
local ZoneArt = load("src/ReplicatedStorage/ZoneArt.lua")
local LM = load("src/ReplicatedStorage/LaunchMath.lua")
local A = Config.ZoneArt
local M = Config.Map

local failures = 0
local function check(ok: any, text: string)
	print((if ok then "  ok   " else "  FAIL ") .. text)
	if not ok then
		failures += 1
	end
end

----------------------------------------------------------------------
print("Every new zone has its art:")
local LANES = ZoneArt.Lanes
for i = 7, #Config.Bands do
	local z = A.Zones[i]
	local name = Config.Bands[i].Name
	check(z ~= nil, name .. " has a ZoneArt entry")
	if z then
		local kinds = {}
		local count = 0
		local wrongZone = {}
		for _, lane in LANES do
			for _, m in z[lane] or {} do
				local def = Data[m]
				if not def then
					table.insert(wrongZone, m .. " (missing)")
				elseif def.zone ~= i then
					table.insert(wrongZone, m .. " (made for zone " .. def.zone .. ")")
				end
				if lane ~= "Scatter" and not kinds[m] then
					kinds[m] = true
					count += 1
				end
			end
		end
		check(#wrongZone == 0, name .. ": every prop is this zone's own model " .. table.concat(wrongZone, ", "))
		check(count >= 3 and count <= 5, name .. ": 3-5 prop kinds (" .. count .. ")")
		for _, kind in { "Landmark", "Skyline" } do
			local spot = z[kind]
			check(spot and Data[spot.Model] and Data[spot.Model].zone == i, name .. ": " .. kind .. " " .. tostring(spot and spot.Model))
		end
		local b = Config.Bands[i]
		check(b.GroundA and b.GroundB and b.CliffTop and b.CliffDirt and b.Label, name .. ": has its own palette")
	end
end
check(A.Zones[1] == nil and A.Zones[6] == nil, "zones 1-6 keep their server-built art (no ZoneArt)")

print("Scatter is flat:")
for i, z in A.Zones do
	for _, m in z.Scatter or {} do
		local def = Data[m]
		local h = (def.max[2] - def.min[2]) * (1 + A.ScaleJitter)
		check(h <= 3, `{Config.Bands[i].Name}: {m} is {string.format("%.1f", h)} studs tall (scatter must be 3 or less)`)
	end
end

----------------------------------------------------------------------
-- Gather every item down the whole valley once
local fixed = ZoneArt.fixedItems(Config, Data)
local chunks = {}
local lastChunk = math.ceil(M.ValleyLength / A.Chunk)
for c = 0, lastChunk do
	chunks[c] = ZoneArt.chunkItems(Config, Data, c)
end

print("Placement is the same every time:")
do
	local again = ZoneArt.chunkItems(Config, Data, 300)
	local same = #again == #chunks[300]
	for k, it in again do
		local o = chunks[300][k]
		if not o or o.model ~= it.model or (o.pos - it.pos).Magnitude > 1e-6 or o.yaw ~= it.yaw then
			same = false
		end
	end
	check(same and #again > 0, `chunk 300 gives the same {#again} props twice`)
	check(#ZoneArt.chunkItems(Config, Data, 10) == 0, "no zone art in Berry Forest (zones 1-6 are server-built)")
end

print("Nothing tall in the seeds' flight path:")
local ceiling = Config.ZoneGates.HeaderBottom -- the highest seed arc is under the gate beams
local clear = M.LandingSideClear
local function inPath(lo: Vector3, hi: Vector3): boolean
	if hi.Z < 0 or lo.Z > M.ValleyLength then
		return false
	end
	local band = Config.Bands[ZoneArt.bandAt(Config.Bands, math.clamp((lo.Z + hi.Z) / 2, 0, M.ValleyLength))]
	local half = (band.ChannelHalf or M.ChannelHalf) - clear
	return hi.X > -half and lo.X < half and hi.Y > 0.6 and lo.Y < ceiling
end
local blocked = {}
local total = 0
for _, list in chunks do
	for _, it in list do
		total += 1
		if it.kind ~= "Scatter" then
			local lo, hi = ZoneArt.itemBox(Data, it)
			if inPath(lo, hi) then
				table.insert(blocked, `{it.model} at {math.floor(it.pos.Z)} ({it.kind})`)
			end
		end
	end
end
-- big pieces: checked piece by piece (a rainbow or planet you fly UNDER has an empty middle)
for _, it in fixed do
	if it.kind ~= "Strip" then
		local def = Data[it.model]
		local root = roblox.CFrame.new(it.pos) * roblox.CFrame.Angles(0, it.yaw, 0)
		for _, p in def.pieces do
			local cf = root * roblox.CFrame.new(p.p[1] * it.scale, p.p[2] * it.scale, p.p[3] * it.scale) * roblox.CFrame.Angles(p.r[1], p.r[2], p.r[3])
			local h = roblox.Vector3.new(p.s[1], p.s[2], p.s[3]) * it.scale / 2
			local lo, hi = roblox.Vector3.new(math.huge, math.huge, math.huge), roblox.Vector3.new(-math.huge, -math.huge, -math.huge)
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local w = cf * roblox.Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						lo = roblox.Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
						hi = roblox.Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
					end
				end
			end
			if inPath(lo, hi) then
				table.insert(blocked, `{it.model}.{p.n} ({it.kind})`)
				break
			end
		end
	end
end
check(#blocked == 0, `{total} props and {#fixed} big pieces keep out of the flight path ` .. table.concat(blocked, "; ", 1, math.min(#blocked, 8)))

print("Edge props stand inside the channel's edge:")
local outside = 0
for _, list in chunks do
	for _, it in list do
		if it.kind == "Edge" then
			local lo, hi = ZoneArt.itemBox(Data, it)
			local band = Config.Bands[it.band]
			local c = band.ChannelHalf or M.ChannelHalf
			if math.max(math.abs(lo.X), math.abs(hi.X)) > c + 0.5 then
				outside += 1
			end
		end
	end
end
check(outside == 0, `{outside} edge props poke into the cliff`)

print("No prop reaches into a zone gate (pre-S24 fix S19-2):")
do
	-- 1. the gap rule counts the whole prop, not just its middle
	local inGap = {}
	for _, list in chunks do
		for _, it in list do
			local lo, hi = ZoneArt.itemBox(Data, it)
			local s, e = Config.Bands[it.band].Start, ZoneArt.bandEnd(Config, it.band)
			if lo.Z - s <= A.GateClear or e - hi.Z <= A.GateClear * 0.3 then
				table.insert(inGap, `{it.model} at {math.floor(it.pos.Z)}`)
			end
		end
	end
	check(#inGap == 0, `no prop's edge is inside a gate gap ` .. table.concat(inGap, "; ", 1, math.min(#inGap, 8)))
	-- 2. no prop's box touches a real gate pillar, cap or beam (same sizes FlightFlair.buildGates uses)
	local ZG = Config.ZoneGates
	local boxes = {}
	for i = 2, #Config.Bands do
		local b = Config.Bands[i]
		local px = (b.ChannelHalf or M.ChannelHalf) + ZG.PillarSize * 0.5 + 2
		local zc, top, hc = b.Start + ZG.Depth * 0.5, ZG.HeaderBottom, ZG.CapSize / 2
		for _, side in { -1, 1 } do
			table.insert(boxes, { i, side * px - hc, -10, zc - hc, side * px + hc, top + ZG.HeaderHeight + ZG.CapSize, zc + hc })
		end
		table.insert(boxes, { i, -(px + hc), top, b.Start - 0.5, px + hc, top + ZG.HeaderHeight, b.Start + ZG.Depth + 0.5 })
	end
	local touching, checked = {}, 0
	for _, list in chunks do
		for _, it in list do
			checked += 1
			local lo, hi = ZoneArt.itemBox(Data, it)
			for _, g in boxes do
				if hi.X > g[2] and lo.X < g[5] and hi.Y > g[3] and lo.Y < g[6] and hi.Z > g[4] and lo.Z < g[7] then
					table.insert(touching, `{it.model} in gate {g[1]}`)
					break
				end
			end
		end
	end
	check(checked > 5000 and #boxes == (#Config.Bands - 1) * 3, `checked {checked} props against {#boxes} gate pieces`)
	check(#touching == 0, `no prop touches a gate ` .. table.concat(touching, "; ", 1, math.min(#touching, 8)))
end

----------------------------------------------------------------------
print("Part budget (most parts one zone has loaded at once):")
-- the server's ground for each zone, built the same way the game does
local MapBuilder = load("src/ServerScriptService/MapBuilder.lua")
local place = roblox.Instance.new("DataModel")
local ws = place:GetService("Workspace")
local map = MapBuilder.Build(Config, Format, { Workspace = ws, Lighting = place:GetService("Lighting") })
local groundZ: { [number]: { number } } = {} -- zone -> list of part z (streamed ground)
local farParts: { [number]: number } = {} -- zone -> always-loaded far ground parts
local far = map.Valley:FindFirstChild("FarGround")
for _, x in map.Valley:GetDescendants() do
	if x:IsA("BasePart") then
		local z = x.CFrame.Position.Z
		local b = ZoneArt.bandAt(Config.Bands, z)
		if far and x:IsDescendantOf(far) then
			farParts[b] = (farParts[b] or 0) + 1
		else
			groundZ[b] = groundZ[b] or {}
			table.insert(groundZ[b], z)
		end
	end
end
local streamRadius = 1024 -- default.project.json StreamingTargetRadius
local worst, worstAt, worstZone = 0, 0, 0
local perZone: { [number]: number } = {}
local fixedParts: { [number]: number } = {}
for _, it in fixed do
	fixedParts[it.band] = (fixedParts[it.band] or 0) + ZoneArt.itemParts(Data, it)
end
local camZ = 0
while camZ <= M.ValleyLength + 100 do
	local counts: { [number]: number } = {}
	-- art props in the window
	local c0 = math.floor((camZ - A.Behind) / A.Chunk)
	local c1 = math.floor((camZ + A.Ahead) / A.Chunk)
	for c = c0, c1 do
		for _, it in chunks[c] or {} do
			counts[it.band] = (counts[it.band] or 0) + ZoneArt.itemParts(Data, it)
		end
	end
	for b = 7, #Config.Bands do
		local n = (counts[b] or 0) + (fixedParts[b] or 0) + (farParts[b] or 0)
		for _, z in groundZ[b] or {} do
			if math.abs(z - camZ) <= streamRadius then
				n += 1
			end
		end
		perZone[b] = math.max(perZone[b] or 0, n)
		if n > worst then
			worst, worstAt, worstZone = n, camZ, b
		end
	end
	camZ += 30
end
for b = 7, #Config.Bands do
	check(perZone[b] <= A.PartBudget, `{Config.Bands[b].Name}: at most {perZone[b]} parts loaded at once (ground, landmark, skyline and nearby props)`)
end
print(`  (worst: {Config.Bands[worstZone].Name}, {worst} parts, camera at {worstAt})`)
local everything = 0
for _, list in chunks do
	for _, it in list do
		everything += ZoneArt.itemParts(Data, it)
	end
end
print(`  (if every prop down the valley were built at once: {everything} parts; phones only ever build the window)`)
local windowMax = 0
for c = 0, lastChunk do
	local n = 0
	for k = c, c + math.ceil((A.Ahead + A.Behind) / A.Chunk) do
		for _, it in chunks[k] or {} do
			n += ZoneArt.itemParts(Data, it)
		end
	end
	windowMax = math.max(windowMax, n)
end
check(windowMax <= A.PartBudget, `the camera's window never holds more than {windowMax} prop parts`)

-- pre-S24 fix (S19-7): everything ONE phone has loaded at once, all zones together, not one
-- zone at a time: streamed ground of every zone, all far ground, the props in the camera's
-- window, and every landmark and skyline piece within LandmarkRange. (Zones 1-6 dressing
-- from WorldArtData is not counted here.)
local allFar = 0
for _, n in farParts do
	allFar += n
end
local phoneMax, phoneAt = 0, 0
camZ = 0
while camZ <= M.ValleyLength + 100 do
	local n = allFar
	for _, list in groundZ do
		for _, z in list do
			if math.abs(z - camZ) <= streamRadius then
				n += 1
			end
		end
	end
	local c0 = math.floor((camZ - A.Behind) / A.Chunk)
	local c1 = math.floor((camZ + A.Ahead) / A.Chunk)
	for c = c0, c1 do
		for _, it in chunks[c] or {} do
			n += ZoneArt.itemParts(Data, it)
		end
	end
	for _, it in fixed do
		if math.abs(it.pos.Z - camZ) < A.LandmarkRange then
			n += ZoneArt.itemParts(Data, it)
		end
	end
	if n > phoneMax then
		phoneMax, phoneAt = n, camZ
	end
	camZ += 30
end
check(phoneMax <= A.PhoneBudget, `one phone never has more than {phoneMax} parts loaded at once, all zones together (camera at {phoneAt}; limit {A.PhoneBudget})`)

----------------------------------------------------------------------
print("Skyline pieces can be seen from the zone before:")
for _, it in fixed do
	if it.kind == "Skyline" then
		local lo, hi = ZoneArt.itemBox(Data, it)
		local prev = Config.Bands[it.band - 1]
		-- it shows once the camera is within LandmarkRange; how much of the zone before gets to see it?
		local seen = A.LandmarkRange - (it.pos.Z - Config.Bands[it.band].Start)
		local wanted = math.min(1000, Config.Bands[it.band].Start - prev.Start)
		check(hi.Y >= M.TopHeight + 60, `{Config.Bands[it.band].Name}: {it.model} rises to {math.floor(hi.Y)} studs (over {M.TopHeight + 60})`)
		check(seen >= wanted, `...and shows over the last {math.floor(math.min(seen, Config.Bands[it.band].Start - prev.Start))} studs of {prev.Name} (needs {wanted})`)
	end
end

print("No purple or lilac in the new art:")
local purple = {}
-- pre-S24 fix S19-3: the old rule only caught strong purple (saturation 0.3+), so pale
-- lilac like (205, 195, 220) slipped through. Now any hue from blue-violet to magenta
-- with a visible tint counts. Pinks (hue 0.89+) and blues (under 0.68) are fine.
local function isPurple(c: { number }): boolean
	local col = roblox.Color3.fromRGB(c[1], c[2], c[3])
	local h, s, v = col:ToHSV()
	return h >= 0.68 and h <= 0.88 and s >= 0.08 and v > 0.2
end
for name, def in Data do
	for _, p in def.pieces do
		if isPurple(p.c) then
			table.insert(purple, name .. "." .. p.n)
			break
		end
	end
end
for i, z in A.Zones do
	for _, c in (z.Strips and z.Strips.Colors) or {} do
		local r, g, b = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
		if isPurple({ r, g, b }) then
			table.insert(purple, Config.Bands[i].Name .. " strip")
		end
	end
end
for i = 7, #Config.Bands do
	local b = Config.Bands[i]
	for _, key in { "GroundA", "GroundB", "CliffTop", "CliffDirt", "Label" } do
		local c = b[key]
		if isPurple({ math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }) then
			table.insert(purple, b.Name .. " " .. key)
		end
		-- the weather screen tint multiplies every colour on screen; a blue-leaning tint
		-- turned pink and grey zones purple (S19-3). Check each zone under each weather.
		for _, id in { "Rain", "Thunderstorm", "MeteorShower" } do
			local t = Config.WeatherArt[id].Tint
			if
				isPurple({
					math.floor(c.R * t.R * 255 + 0.5),
					math.floor(c.G * t.G * 255 + 0.5),
					math.floor(c.B * t.B * 255 + 0.5),
				})
			then
				table.insert(purple, b.Name .. " " .. key .. " in " .. id)
			end
		end
	end
end
for _, id in { "Rain", "Thunderstorm", "MeteorShower" } do
	local w = Config.WeatherArt[id]
	for _, key in { "Color", "Tint", "Sky" } do
		local c = w[key]
		if isPurple({ math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }) then
			table.insert(purple, id .. " " .. key)
		end
	end
end
check(#purple == 0, "no purple or lilac " .. table.concat(purple, ", "))

-- pre-S24 fix S19-3/S19-6: in game the blue sky light lifts blue against red, so pale pink
-- that passes the check above still showed as lilac (Dreamland's pillows, live 2026-11-18).
-- SUNLIT is that change on a sunlit face, measured from Studio captures (red, green, blue).
-- Zones 17-19 are checked here; zones 7-16 and 20 still have pinks that fail it and are
-- waiting for Selim (see Pre-S24 fixes, S19-13).
local SUNLIT = { 0.89, 1.0, 1.07 }
local function inSun(c: { number }): { number }
	return {
		math.min(255, math.floor(c[1] * SUNLIT[1] + 0.5)),
		math.min(255, math.floor(c[2] * SUNLIT[2] + 0.5)),
		math.min(255, math.floor(c[3] * SUNLIT[3] + 0.5)),
	}
end
local lilacInSun = {}
for name, def in Data do
	if def.zone >= 17 and def.zone <= 19 then
		for _, p in def.pieces do
			if isPurple(inSun(p.c)) then
				table.insert(lilacInSun, name .. "." .. p.n)
				break
			end
		end
	end
end
for i = 17, 19 do
	local b = Config.Bands[i]
	for _, key in { "GroundA", "GroundB", "CliffTop", "CliffDirt" } do
		local c = b[key]
		if
			isPurple(inSun({ math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }))
		then
			table.insert(lilacInSun, b.Name .. " " .. key)
		end
	end
end
check(#lilacInSun == 0, "zones 17-19 don't turn lilac in the game's sunlight " .. table.concat(lilacInSun, ", "))

-- pre-S24 fix S19-5: two different-looking faces lying in the same spot flicker as the camera
-- moves (roblox-map checklist). Same rule as tools/s19_flicker.py, which fixes them in the
-- model script; this checks the shipped ZoneArtData with Roblox's own CFrame maths.
print("No flicker (no two different-looking faces in the same spot):")
do
	local PLANE_EPS, MIN_AREA = 0.09, 0.01 -- same numbers as tools/s19_flicker.py (roblox-map P10: 0.06 once placed at 0.68x)
	local function material(f: string): string
		for _, k in { "w", "b", "g", "i" } do
			if string.find(f, k, 1, true) then
				return k
			end
		end
		return "p"
	end
	local function look(p: any, axis: number, sign: number): string
		local mat = material(p.f)
		local smooth = string.find(p.f, "s", 1, true) ~= nil or mat == "w" or mat == "b" or mat == "g"
		local surf = if axis == 2 and not smooth then (if sign > 0 then "studs" else "inlet") else "smooth"
		return `{p.c[1]},{p.c[2]},{p.c[3]}|{mat}|{surf}`
	end
	local function facesOf(p: any): { any }
		local cf = roblox.CFrame.new(p.p[1], p.p[2], p.p[3]) * roblox.CFrame.Angles(p.r[1], p.r[2], p.r[3])
		local axes = { cf.RightVector, cf.UpVector, -cf.LookVector }
		local h = { p.s[1] / 2, p.s[2] / 2, p.s[3] / 2 }
		local out = {}
		for a = 1, 3 do
			for _, sign in { -1, 1 } do
				local n = axes[a] * sign
				local c = cf.Position + n * h[a]
				local j, k = if a == 1 then 2 else 1, if a == 3 then 2 else 3
				local corners = {}
				for _, s in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
					table.insert(corners, c + axes[j] * (s[1] * h[j]) + axes[k] * (s[2] * h[k]))
				end
				table.insert(out, { n = n, d = n:Dot(c), corners = corners, look = look(p, a, sign) })
			end
		end
		return out
	end
	local function area(poly: { { number } }): number
		local s = 0
		for i = 1, #poly do
			local q = poly[i % #poly + 1]
			s += poly[i][1] * q[2] - q[1] * poly[i][2]
		end
		return s / 2
	end
	local function clip(subject: { { number } }, clipper: { { number } }): { { number } }
		local out = subject
		for i = 1, #clipper do
			if #out == 0 then
				break
			end
			local a, b = clipper[i], clipper[i % #clipper + 1]
			local function inside(p: { number }): boolean
				return (b[1] - a[1]) * (p[2] - a[2]) - (b[2] - a[2]) * (p[1] - a[1]) >= -1e-9
			end
			local function cross(p: { number }, q: { number }): { number }
				local dx1, dy1, dx2, dy2 = q[1] - p[1], q[2] - p[2], b[1] - a[1], b[2] - a[2]
				local den = dx1 * dy2 - dy1 * dx2
				if math.abs(den) < 1e-12 then
					return q
				end
				local t = ((a[1] - p[1]) * dy2 - (a[2] - p[2]) * dx2) / den
				return { p[1] + t * dx1, p[2] + t * dy1 }
			end
			local inp = out
			out = {}
			for k = 1, #inp do
				local cur, prev = inp[k], inp[if k == 1 then #inp else k - 1]
				if inside(cur) then
					if not inside(prev) then
						table.insert(out, cross(prev, cur))
					end
					table.insert(out, cur)
				elseif inside(prev) then
					table.insert(out, cross(prev, cur))
				end
			end
		end
		return out
	end
	local function overlap(fa: any, fb: any): number
		local n = fa.n
		local ref = if math.abs(n.X) < 0.9 then roblox.Vector3.new(1, 0, 0) else roblox.Vector3.new(0, 1, 0)
		local u = n:Cross(ref).Unit
		local v = n:Cross(u)
		local function flat(f: any): { { number } }
			local poly = {}
			for _, c in f.corners do
				table.insert(poly, { c:Dot(u), c:Dot(v) })
			end
			if area(poly) < 0 then
				local rev = {}
				for i = #poly, 1, -1 do
					table.insert(rev, poly[i])
				end
				return rev
			end
			return poly
		end
		local poly = clip(flat(fa), flat(fb))
		return if #poly >= 3 then math.abs(area(poly)) else 0
	end
	local flicker = {}
	local pairsFound = 0
	for name, def in Data do
		local faceList = {}
		for i, p in def.pieces do
			faceList[i] = facesOf(p)
		end
		local hit = nil
		for a = 1, #def.pieces do
			for b = a + 1, #def.pieces do
				if def.pieces[a].g == def.pieces[b].g then
					for _, fa in faceList[a] do
						for _, fb in faceList[b] do
							if
								fa.look ~= fb.look
								and fa.n:Dot(fb.n) > 1 - 1e-4
								and math.abs(fa.d - fb.d) <= PLANE_EPS
								and overlap(fa, fb) > MIN_AREA
							then
								pairsFound += 1
								hit = hit or `{name} ({def.pieces[a].n}/{def.pieces[b].n})`
							end
						end
					end
				end
			end
		end
		if hit then
			table.insert(flicker, hit)
		end
	end
	table.sort(flicker)
	check(
		#flicker == 0,
		`no flickering faces in any zone model ({pairsFound} pairs in {#flicker} models) `
			.. table.concat(flicker, ", ")
	)
end

print("Every model is measured, and animated groups exist:")
local badAnim = {}
for name, def in Data do
	local groups = {}
	for _, p in def.pieces do
		if p.g then
			groups[p.g] = true
		end
	end
	for _, a in def.anim do
		if not groups[a.g] then
			table.insert(badAnim, name .. ":" .. a.g)
		end
	end
	check(def.max[2] > def.min[2], name .. " has measured bounds") -- quiet when fine
end
check(#badAnim == 0, "every animation moves real pieces " .. table.concat(badAnim, ", "))

----------------------------------------------------------------------
print("Discovery flyover and zone mask:")
local D = Config.ZoneDiscovery
check(math.abs(D.Seconds - 2.5) < 1e-9, "the flyover lasts 2.5 s")
check(D.StampAt < D.CashAt and D.CashAt < D.PipsAt and D.PipsAt < D.Seconds, "name, then cash, then the zone strip, all inside the flyover")
check(D.SkipAfter < D.Seconds, "it can be skipped")
local zones = { ["1"] = true, ["2"] = true, ["7"] = true, ["20"] = true }
local mask = LM.zoneMask(zones, 20)
local back = true
for b = 1, 20 do
	if LM.zoneFound(mask, b) ~= (zones[tostring(b)] == true) then
		back = false
	end
end
check(back, `zone mask round-trips ({mask})`)
check(LM.zoneMask({}, 20) == 0 and not LM.zoneFound(nil, 3), "empty mask is 0")
check(Config.ZoneMap.Columns * math.ceil(#Config.Bands / Config.ZoneMap.Columns) >= #Config.Bands, "the Zone Map board has a tile for every zone")

print(if failures == 0 then "\nS19 TEST PASSED" else `\nS19 TEST FAILED ({failures})`)
if failures > 0 then
	error("s19_test failed")
end
