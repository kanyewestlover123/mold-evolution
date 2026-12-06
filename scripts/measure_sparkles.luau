--!nocheck
-- Studio command bar (Edit mode): measures which Glow_/Glass_ meshes in
-- ReplicatedStorage/Assets are only floating bits, and prints the table for
-- src/client/SparkleParts.luau. Takes 20-40 minutes for every model (each mesh
-- is downloaded as an EditableMesh); it runs in the background and prints
-- progress. Needs meshes the place's owner can edit (your own uploads).
--
-- A mesh is split into pieces (vertices welded by position). A piece "floats"
-- when its centre and its six outermost vertices (along +-X, +-Y, +-Z) are all
-- more than FLOAT_GAP studs from every other mesh in the model. Testing the
-- outermost vertices too (6 Dec 2026) stops a thick crystal, visor or cone that
-- is glued on at one edge from counting as floating.
-- A mesh is listed when at least LISTED_SHARE of its pieces float.

local FLOAT_GAP = 0.2
local LISTED_SHARE = 0.75
local CATEGORIES =
	{ "egg", "training_object", "hub", "mold", "spore", "spore_variant", "unit", "zone_portal" }

local AssetService = game:GetService("AssetService")
local Assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets")

local function load(part)
	local ok, mesh = pcall(function()
		return AssetService:CreateEditableMeshAsync(
			Content.fromUri(part.MeshId),
			{ FixedSize = false }
		)
	end)
	return if ok then mesh else nil
end

local function pieceProbes(mesh)
	local parent, byKey = {}, {}
	local function find(x)
		while parent[x] ~= x do
			parent[x] = parent[parent[x]]
			x = parent[x]
		end
		return x
	end
	local function union(a, b)
		a, b = find(a), find(b)
		if a ~= b then
			parent[a] = b
		end
	end
	for _, v in mesh:GetVertices() do
		parent[v] = v
		local p = mesh:GetPosition(v)
		local key = string.format(
			"%d,%d,%d",
			math.round(p.X * 200),
			math.round(p.Y * 200),
			math.round(p.Z * 200)
		)
		if byKey[key] then
			union(v, byKey[key])
		else
			byKey[key] = v
		end
	end
	for _, f in mesh:GetFaces() do
		local vs = mesh:GetFaceVertices(f)
		for i = 2, #vs do
			union(vs[1], vs[i])
		end
	end
	local boxes = {}
	for _, v in mesh:GetVertices() do
		local r, p = find(v), mesh:GetPosition(v)
		local b = boxes[r]
		if b then
			b.min, b.max = b.min:Min(p), b.max:Max(p)
			local e = b.ext
			if p.X < e[1].X then
				e[1] = p
			end
			if p.X > e[2].X then
				e[2] = p
			end
			if p.Y < e[3].Y then
				e[3] = p
			end
			if p.Y > e[4].Y then
				e[4] = p
			end
			if p.Z < e[5].Z then
				e[5] = p
			end
			if p.Z > e[6].Z then
				e[6] = p
			end
		else
			boxes[r] = { min = p, max = p, ext = { p, p, p, p, p, p } }
		end
	end
	local pieces = {}
	for _, b in boxes do
		local probes = table.clone(b.ext)
		table.insert(probes, (b.min + b.max) / 2)
		table.insert(pieces, probes)
	end
	return pieces
end

local function scaleOf(part)
	return part.Size / part.MeshSize
end

task.spawn(function()
	local listed = {}
	for _, category in CATEGORIES do
		local folder = Assets:FindFirstChild(category)
		for _, model in (folder and folder:GetChildren() or {}) do
			local meshes = {}
			for _, p in model:GetDescendants() do
				if p:IsA("MeshPart") then
					table.insert(meshes, p)
				end
			end
			local loaded = {}
			for _, p in meshes do
				loaded[p] = load(p)
			end
			local names = {}
			for _, part in meshes do
				local mesh = loaded[part]
				if not mesh or not (part.Name:match("^Glow") or part.Name:match("^Glass")) then
					continue
				end
				local s = scaleOf(part)
				local pieces = pieceProbes(mesh)
				local floating = 0
				for _, probes in pieces do
					local touches = false
					for _, c in probes do
						local world = part.CFrame:PointToWorldSpace(c * s)
						for other, otherMesh in loaded do
							if other ~= part then
								local os = scaleOf(other)
								local localPoint = other.CFrame:PointToObjectSpace(world) / os
								local ok, _, closest = pcall(function()
									return otherMesh:FindClosestPointOnSurface(localPoint)
								end)
								if
									ok
									and closest
									and ((closest - localPoint) * os).Magnitude <= FLOAT_GAP
								then
									touches = true
									break
								end
							end
						end
						if touches then
							break
						end
					end
					if not touches then
						floating += 1
					end
				end
				if #pieces >= 3 and floating / #pieces >= LISTED_SHARE then
					table.insert(names, part.Name)
				end
			end
			for _, mesh in loaded do
				mesh:Destroy()
			end
			if #names > 0 then
				table.sort(names)
				listed[model.Name] = names
			end
			print(`[measure_sparkles] {category}/{model.Name}: {#names} listed`)
			task.wait()
		end
	end
	local ids = {}
	for id in listed do
		table.insert(ids, id)
	end
	table.sort(ids)
	local lines = {}
	for _, id in ids do
		local quoted = {}
		for _, n in listed[id] do
			table.insert(quoted, `"{n}"`)
		end
		table.insert(lines, "\t" .. id .. " = { " .. table.concat(quoted, ", ") .. " },")
	end
	print("[measure_sparkles] done. Paste into SparkleParts:\n" .. table.concat(lines, "\n"))
end)
