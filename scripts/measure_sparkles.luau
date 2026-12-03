--!nocheck
-- Studio command bar (Edit mode): measures which Glow_/Glass_ meshes in
-- ReplicatedStorage/Assets are only floating bits, and prints the table for
-- src/client/SparkleParts.luau. Takes 20-40 minutes for every model (each mesh
-- is downloaded as an EditableMesh); it runs in the background and prints
-- progress. Needs meshes the place's owner can edit (your own uploads).
--
-- A mesh is split into pieces (vertices welded by position). A piece "floats"
-- when it is more than FLOAT_GAP studs from every other mesh in the model.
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

local function pieceCentres(mesh)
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
		else
			boxes[r] = { min = p, max = p }
		end
	end
	local centres = {}
	for _, b in boxes do
		table.insert(centres, (b.min + b.max) / 2)
	end
	return centres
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
				local centres = pieceCentres(mesh)
				local floating = 0
				for _, c in centres do
					local world = part.CFrame:PointToWorldSpace(c * s)
					local best = math.huge
					for other, otherMesh in loaded do
						if other ~= part then
							local os = scaleOf(other)
							local localPoint = other.CFrame:PointToObjectSpace(world) / os
							local ok, _, closest = pcall(function()
								return otherMesh:FindClosestPointOnSurface(localPoint)
							end)
							if ok and closest then
								best = math.min(best, ((closest - localPoint) * os).Magnitude)
							end
						end
					end
					if best > FLOAT_GAP then
						floating += 1
					end
				end
				if #centres >= 3 and floating / #centres >= LISTED_SHARE then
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
