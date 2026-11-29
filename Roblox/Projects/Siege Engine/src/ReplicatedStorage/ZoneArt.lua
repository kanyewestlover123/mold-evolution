--!strict
-- ZoneArt (S19): the art for zones 7-20, built on each phone (never on the server).
-- Models come from ZoneArtData (authored in tools/s19_zone_models.py, rendered in Blender);
-- every number is in Config.ZoneArt. Nothing here changes a result.
--
--   ZoneArt.fixedItems(cfg, data)        -- landmarks, skyline pieces and channel strips (always kept)
--   ZoneArt.chunkItems(cfg, data, i)     -- the props in valley chunk i (built only near the camera)
--   ZoneArt.itemParts(data, item)        -- how many parts an item makes
--   ZoneArt.build(cfg, data, item, parent) -> (Model, Anim?)  -- the parts, plus its animation (or nil)
--   ZoneArt.animate(anim, t)             -- moves one built item's animated groups to time t
--
-- Pure placement (fixedItems, chunkItems) runs outside Studio in tools/s19_test.luau.

local ZoneArt = {}

local V3 = Vector3.new

export type Item = {
	model: string,
	pos: Vector3, -- where the model's ground point (x, 0, z in model space) goes
	yaw: number,
	scale: number,
	band: number,
	kind: string, -- "Landmark", "Skyline", "Strip", or the lane name
	phase: number, -- 0..1, so bobbing things don't move in step
	size: Vector3?, -- Strips only: the strip's size
	color: Color3?, -- Strips only
	water: boolean?, -- Strips only
}

----------------------------------------------------------------------
-- Small deterministic random numbers (same chunk = same props, on every phone)
----------------------------------------------------------------------
local function rng(seed: number): () -> number
	local s = (math.floor(math.abs(seed)) % 2147483646) + 1
	return function(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
end

local function bandAt(bands: { any }, z: number): number
	local current = 1
	for i, b in bands do
		if z >= b.Start then
			current = i
		end
	end
	return current
end
ZoneArt.bandAt = bandAt

local function bandEnd(cfg: any, i: number): number
	local nextBand = cfg.Bands[i + 1]
	return if nextBand then nextBand.Start else cfg.Map.ValleyLength
end
ZoneArt.bandEnd = bandEnd

-- the valley's shape beside a zone (same numbers MapBuilder uses)
function ZoneArt.shape(cfg: any, band: any)
	local M = cfg.Map
	local halfW = M.WalkwayWidth / 2 + M.PlotYardDepth + M.PenSize + 2
	local c = band.ChannelHalf or M.ChannelHalf
	return {
		channel = c,
		ledgeOuter = c + (band.LedgeWidth or M.LedgeWidth),
		outer = halfW + M.OuterDepth,
		ledgeY = M.LedgeHeight,
		topY = M.TopHeight,
	}
end

-- footprint radius of a model (largest half-width across, either way) at a scale
local function radius(def: any, scale: number): number
	local hx = math.max(math.abs(def.min[1]), math.abs(def.max[1]))
	local hz = math.max(math.abs(def.min[3]), math.abs(def.max[3]))
	return math.max(hx, hz) * scale
end
ZoneArt.radius = radius

-- half-width across the channel of a model turned to face the middle (give or take `turn` radians)
function ZoneArt.across(def: any, scale: number, turn: number): number
	local hx = math.max(math.abs(def.min[1]), math.abs(def.max[1]))
	local hz = math.max(math.abs(def.min[3]), math.abs(def.max[3]))
	return (hz * math.cos(turn) + hx * math.sin(turn)) * scale
end

-- turn a model so its front (-Z) faces the middle of the valley, a little back toward the throw spot
local function faceIn(side: number, turn: number): number
	return math.atan2(side * turn, 1)
end

----------------------------------------------------------------------
-- Always-kept pieces: one landmark and one skyline piece per zone, plus channel strips
----------------------------------------------------------------------
function ZoneArt.fixedItems(cfg: any, data: any): { Item }
	local A = cfg.ZoneArt
	local items: { Item } = {}
	for i, band in cfg.Bands do
		local zc = A.Zones[i]
		if zc then
			local s = ZoneArt.shape(cfg, band)
			local z0, z1 = band.Start, bandEnd(cfg, i)
			local len = z1 - z0
			for _, kind in { "Landmark", "Skyline" } do
				local spot = zc[kind]
				if spot then
					local def = data[spot.Model]
					assert(def, "ZoneArt: no model " .. tostring(spot.Model))
					local side = spot.Side or 1
					local scale = spot.Scale or 1
					local x = if spot.X then side * spot.X else side * (s.ledgeOuter + (s.outer - s.ledgeOuter) * 0.5)
					local z = if spot.Z then spot.Z else z0 + len * (spot.At or 0.3)
					local groundY = if spot.Y then spot.Y else s.topY
					local yaw = if spot.Yaw then math.rad(spot.Yaw) else faceIn(side, A.FaceTurn)
					table.insert(items, {
						model = spot.Model,
						pos = V3(x, groundY, z),
						yaw = yaw,
						scale = scale,
						band = i,
						kind = kind,
						phase = 0,
					})
				end
			end
			-- flat strips across the channel (water, chocolate, rainbow streams)
			local st = zc.Strips
			if st and st.Count > 0 then
				local r = rng(i * 7919 + 13)
				for k = 1, st.Count do
					local z = z0 + len * (k - 0.5) / st.Count + (r() - 0.5) * len * 0.2 / st.Count
					local colors = st.Colors
					local color = colors[(k - 1) % #colors + 1]
					table.insert(items, {
						model = "",
						pos = V3(0, 0.12, z),
						yaw = 0,
						scale = 1,
						band = i,
						kind = "Strip",
						phase = 0,
						size = V3(s.channel * 2 - 0.4, 0.24, st.Width),
						color = color,
						water = st.Water == true,
					})
				end
			end
		end
	end
	return items
end

----------------------------------------------------------------------
-- Props in one valley chunk (Config.ZoneArt.Chunk studs long)
----------------------------------------------------------------------
local LANES = { "Edge", "Ledge", "Top", "Scatter", "Float" }
ZoneArt.Lanes = LANES

-- where a lane puts an item (nil = it doesn't fit there)
local function lanePos(cfg: any, lane: string, s: any, side: number, rad: number, r: () -> number): (number?, number)
	local A = cfg.ZoneArt
	if lane == "Edge" then
		-- just inside the channel's edge; slim things only (see the test)
		return side * (s.channel - A.EdgeInset - rad), 0
	elseif lane == "Ledge" then
		local lo, hi = s.channel + rad * 0.6, s.ledgeOuter - rad * 0.6
		if hi < lo then
			return side * (s.channel + s.ledgeOuter) / 2, s.ledgeY
		end
		return side * (lo + (hi - lo) * r()), s.ledgeY
	elseif lane == "Top" then
		local lo, hi = s.ledgeOuter + rad + 2, s.outer - rad - 2
		if hi < lo then
			return nil, 0
		end
		return side * (lo + (hi - lo) * r()), s.topY
	elseif lane == "Scatter" then
		local lo, hi = A.ScatterClearOfMiddle, s.channel - A.EdgeInset - rad
		if hi < lo then
			return nil, 0
		end
		return side * (lo + (hi - lo) * r()), 0
	else -- Float: in the air over the ledges and the top level
		local lo, hi = s.channel + A.FloatClear, s.outer
		local y = s.topY + A.FloatHeight[1] + (A.FloatHeight[2] - A.FloatHeight[1]) * r()
		return side * (lo + (hi - lo) * r()), y
	end
end

function ZoneArt.chunkItems(cfg: any, data: any, index: number): { Item }
	local A = cfg.ZoneArt
	local M = cfg.Map
	local items: { Item } = {}
	local z0 = index * A.Chunk
	local z1 = z0 + A.Chunk
	if z1 <= 0 or z0 >= M.ValleyLength then
		return items
	end
	local r = rng(index * 104729 + 7)
	for _, lane in LANES do
		for _, side in { -1, 1 } do
			local spacing = A.Spacing[lane]
			local count = A.Chunk / spacing
			local n = math.floor(count) + (if r() < count - math.floor(count) then 1 else 0)
			for _ = 1, n do
				local z = z0 + r() * A.Chunk
				local pick, jitter, turn, ph, keep = r(), r(), r(), r(), r()
				local bi = bandAt(cfg.Bands, z)
				local zc = A.Zones[bi]
				local band = cfg.Bands[bi]
				local list = zc and zc[lane]
				-- Density thins a zone with heavy props (Config.ZoneArt.Zones[i].Density, 1 = all)
				-- ...and Thin = { Lane = share } thins one lane only
				local thin = if zc and zc.Thin then (zc.Thin[lane] or 1) else 1
				local dense = keep < ((zc and zc.Density) or 1) * thin
				if list and #list > 0 and dense and z < M.ValleyLength - A.EndClear then
					local fromStart = z - band.Start
					local fromEnd = bandEnd(cfg, bi) - z
					local fromSign = math.abs(z - math.floor(z / M.DistanceSignEveryFar + 0.5) * M.DistanceSignEveryFar)
					local clearOfGate = fromStart > A.GateClear and fromEnd > A.GateClear * 0.3
					local clearOfSign = lane ~= "Edge" or fromSign > A.SignClear
					if clearOfGate and clearOfSign then
						local name = list[math.min(#list, 1 + math.floor(pick * #list))]
						local def = data[name]
						assert(def, "ZoneArt: no model " .. tostring(name))
						local scale = 1 + (jitter - 0.5) * 2 * A.ScaleJitter
						local s = ZoneArt.shape(cfg, band)
						local yaw = turn * math.pi * 2
						local rad = radius(def, scale)
						if lane == "Edge" then
							-- edge props face the middle, so their slim side is across the channel
							yaw = side * math.pi / 2 + (turn - 0.5) * 2 * A.EdgeTurn
							rad = ZoneArt.across(def, scale, A.EdgeTurn)
						end
						local x, y = lanePos(cfg, lane, s, side, rad, r)
						if x then
							-- floating models: their lowest point sits at the lane height
							if lane == "Float" then
								y -= def.min[2] * scale
							end
							local item = {
								model = name,
								pos = V3(x, y, z),
								yaw = yaw,
								scale = scale,
								band = bi,
								kind = lane,
								phase = ph,
							}
							-- pre-S24 fix S19-2: the gate gap counts the prop's own size, not just its middle
							-- (a red maple's branches reached into the zone 9 gate). Checked last, so the
							-- random draws stay in the same order and no other prop moves.
							local lo, hi = ZoneArt.itemBox(data, item)
							if lo.Z - band.Start > A.GateClear and bandEnd(cfg, bi) - hi.Z > A.GateClear * 0.3 then
								table.insert(items, item)
							end
						end
					end
				end
			end
		end
	end
	return items
end

function ZoneArt.itemParts(data: any, item: Item): number
	if item.kind == "Strip" then
		return 1
	end
	return #data[item.model].pieces
end

-- world-space box of an item (axis-aligned, from the model's measured bounds; yaw-safe)
function ZoneArt.itemBox(data: any, item: Item): (Vector3, Vector3)
	if item.kind == "Strip" then
		local h = (item.size :: Vector3) / 2
		return item.pos - h, item.pos + h
	end
	local def = data[item.model]
	local k = item.scale
	local lo, hi = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	local c, s = math.cos(item.yaw), math.sin(item.yaw)
	for _, x in { def.min[1], def.max[1] } do
		for _, z in { def.min[3], def.max[3] } do
			-- CFrame.Angles(0, yaw, 0): x' = x cos + z sin, z' = -x sin + z cos
			local wx, wz = x * c + z * s, -x * s + z * c
			for _, y in { def.min[2], def.max[2] } do
				local p = item.pos + V3(wx, y, wz) * k
				lo = V3(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
				hi = V3(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
			end
		end
	end
	return lo, hi
end

----------------------------------------------------------------------
-- Building (phones only)
----------------------------------------------------------------------
export type Group = { parts: { BasePart }, base: { CFrame }, sizes: { Vector3 }, spec: any }
export type Anim = { root: CFrame, groups: { Group }, phase: number, model: Model, zap: any? }

local SMOOTH = Enum.SurfaceType.Smooth
local STUDS = Enum.SurfaceType.Studs
local INLET = Enum.SurfaceType.Inlet

local function newPart(name: string, size: Vector3, cf: CFrame, color: Color3, flags: string, shadow: boolean, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	local smooth = string.find(flags, "s", 1, true) ~= nil
	if string.find(flags, "w", 1, true) then
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.2
		smooth = true
	elseif string.find(flags, "b", 1, true) then
		p.Material = Enum.Material.Glass
		p.Transparency = 0.55
		smooth = true
	elseif string.find(flags, "g", 1, true) then
		p.Material = Enum.Material.Glass
		p.Transparency = 0.25
		smooth = true
	elseif string.find(flags, "i", 1, true) then
		p.Material = Enum.Material.Ice
	else
		p.Material = Enum.Material.Plastic
	end
	p.TopSurface = if smooth then SMOOTH else STUDS
	p.BottomSurface = if smooth then SMOOTH else INLET
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = shadow
	p.Parent = parent
	return p
end

local function emitter(cfg: any, spec: any, root: CFrame, scale: number, parent: Instance)
	local P = cfg.ZoneArt.Particles[spec.kind]
	if not P then
		return
	end
	local at = spec.at
	local size = spec.size
	local holder = Instance.new("Part")
	holder.Name = "Emitter"
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Size = V3(math.max(size[1], 0.2), math.max(size[2], 0.2), math.max(size[3], 0.2)) * scale
	holder.CFrame = root * CFrame.new(V3(at[1], at[2], at[3]) * scale)
	local e = Instance.new("ParticleEmitter")
	e.Texture = cfg.Tex[P.Texture] or P.Texture
	e.Rate = (spec.rate or 1) * P.Rate
	e.Lifetime = NumberRange.new(P.Life[1], P.Life[2])
	e.Speed = NumberRange.new(P.Speed[1], P.Speed[2])
	e.SpreadAngle = Vector2.new(P.Spread, P.Spread)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-P.Spin, P.Spin)
	e.Acceleration = V3(0, P.Gravity, 0)
	e.Drag = P.Drag
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, P.Size * scale), NumberSequenceKeypoint.new(1, P.Size * scale * P.SizeEnd) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, P.Fade[1]), NumberSequenceKeypoint.new(0.7, P.Fade[1]), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission = P.Glow
	local c = if spec.color then Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3]) else P.Color
	e.Color = ColorSequence.new(c)
	e.EmissionDirection = Enum.NormalId.Top
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.LockedToPart = false
	e.Parent = holder
	holder.Parent = parent
end

function ZoneArt.build(cfg: any, data: any, item: Item, parent: Instance): (Model, Anim?)
	local A = cfg.ZoneArt
	local m = Instance.new("Model")
	if item.kind == "Strip" then
		m.Name = "Strip"
		newPart("Strip", item.size :: Vector3, CFrame.new(item.pos), item.color :: Color3, if item.water then "w" else "s", false, m)
		m.Parent = parent
		return m, nil
	end
	local def = data[item.model]
	m.Name = item.model
	local k = item.scale
	local root = CFrame.new(item.pos) * CFrame.Angles(0, item.yaw, 0)
	local shadow = (A.Shadows :: any)[item.kind] == true
	local byGroup: { [string]: Group } = {}
	for _, piece in def.pieces do
		local cf = root * CFrame.new(piece.p[1] * k, piece.p[2] * k, piece.p[3] * k) * CFrame.Angles(piece.r[1], piece.r[2], piece.r[3])
		local p = newPart(piece.n, V3(piece.s[1], piece.s[2], piece.s[3]) * k, cf, Color3.fromRGB(piece.c[1], piece.c[2], piece.c[3]), piece.f, shadow, m)
		if piece.g then
			local g = byGroup[piece.g]
			if not g then
				g = { parts = {}, base = {}, sizes = {}, spec = nil }
				byGroup[piece.g] = g
			end
			table.insert(g.parts, p)
			table.insert(g.base, root:ToObjectSpace(cf))
			table.insert(g.sizes, p.Size)
		end
	end
	if A.Particles and A.ParticlesOn ~= false then
		for _, spec in def.emit do
			emitter(cfg, spec, root, k, m)
		end
	end
	m.Parent = parent
	local anim: Anim? = nil
	if #def.anim > 0 then
		local groups: { Group } = {}
		for _, spec in def.anim do
			local g = byGroup[spec.g]
			if g then
				-- a group can have more than one motion (bob and spin): give each its own copy
				table.insert(groups, { parts = g.parts, base = g.base, sizes = g.sizes, spec = spec })
			end
		end
		if #groups > 0 then
			anim = { root = root, groups = groups, phase = item.phase * math.pi * 2, model = m, scale = k } :: any
		end
	end
	return m, anim
end

-- One frame of animation. Each group's parts move as one piece; a group with two
-- motions (bob + spin) combines them in the order they were authored.
function ZoneArt.animate(anim: Anim, t: number, bulk: ({ BasePart }, { CFrame }) -> ())
	local k = (anim :: any).scale or 1
	-- combine every motion that targets the same parts
	local offsets: { [any]: CFrame } = {}
	local order: { any } = {}
	for _, g in anim.groups do
		local s = g.spec
		local key = g.parts
		local off = offsets[key]
		if not off then
			off = CFrame.identity
			table.insert(order, g)
		end
		local w = t * (s.speed or 1) + anim.phase
		local pv = if s.pivot then V3(s.pivot[1], s.pivot[2], s.pivot[3]) * k else Vector3.zero
		if s.kind == "spin" or s.kind == "sway" then
			local a = if s.kind == "spin" then w else math.sin(w) * (s.amp or 0.3)
			local axis = s.axis or "Y"
			local rot = if axis == "X" then CFrame.Angles(a, 0, 0) elseif axis == "Z" then CFrame.Angles(0, 0, a) else CFrame.Angles(0, a, 0)
			off = off * CFrame.new(pv) * rot * CFrame.new(-pv)
		elseif s.kind == "bob" then
			off = CFrame.new(0, math.sin(w) * (s.amp or 1) * k, 0) * off
		end
		offsets[key] = off
	end
	for _, g in order do
		local off = offsets[g.parts]
		local cfs = table.create(#g.parts)
		for i, base in g.base do
			cfs[i] = anim.root * off * base
		end
		bulk(g.parts, cfs)
	end
	-- breathing: a slow, gentle grow and shrink about the pivot
	for _, g in anim.groups do
		local s = g.spec
		if s.kind == "breathe" then
			local f = 1 + math.sin(t * (s.speed or 1) + anim.phase) * (s.amp or 0.04)
			local pv = if s.pivot then V3(s.pivot[1], s.pivot[2], s.pivot[3]) * k else Vector3.zero
			for i, p in g.parts do
				local base = g.base[i]
				local rel = base.Position - pv
				p.Size = g.sizes[i] * f
				p.CFrame = anim.root * (CFrame.new(pv + rel * f) * base.Rotation)
			end
		end
	end
end

-- the zap spec of a built item, if it has one ({ top, bottom, every } in world space)
function ZoneArt.zapOf(data: any, item: Item): any?
	if item.kind == "Strip" then
		return nil
	end
	for _, s in data[item.model].anim do
		if s.kind == "zap" then
			local root = CFrame.new(item.pos) * CFrame.Angles(0, item.yaw, 0)
			local k = item.scale
			return {
				top = root * (V3(s.top[1], s.top[2], s.top[3]) * k),
				bottom = root * (V3(s.bottom[1], s.bottom[2], s.bottom[3]) * k),
				every = s.every or 10,
			}
		end
	end
	return nil
end

return ZoneArt
