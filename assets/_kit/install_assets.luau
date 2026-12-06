-- install_assets.luau
-- Run in Roblox Studio AFTER importing one or more of the packed files with Import 3D
-- (assets/spore/all_spores.glb, assets/unit/all_units.glb, assets/egg/all_eggs.glb,
-- assets/training_object/all_training.glb, assets/zone_portal/all_portals.glb, ...).
-- Paste into View > Command Bar and press Ctrl+Enter (or run through the Studio MCP).
-- Safe to run again: it only touches imported parts named "<assetId>__<part>".
--
-- For every asset it finds:
--   * groups its parts into one Model named the asset ID
--   * reads PivotMarker / FrontMarker / UpMarker: pivot = marker (bbox centre),
--     LookVector = the face, then deletes the markers; fixes scale if the importer
--     did not use studs (marker spacing must be 1 stud)
--   * Glow_<HEX>          -> Material Neon, that colour, no shadow
--   * Glass_<HEX>_<alpha> -> Material Glass, that colour, Transparency = 1 - alpha/100
--   * anchors everything, no collision / touch / query (the game decides that)
--   * arenas and hub_ground get an invisible walkable "Floor" part at the pivot, the
--     same size as the placeholder (arenaSize / hubSize x 1), so the floor top is
--     0.5 above the pivot exactly as before; the mesh itself never collides
--   * puts the Model at ReplicatedStorage/Assets/<type>/<id>, replacing the placeholder
-- Nothing in src/ changes: Assets.get(id) picks the real asset up automatically.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- id pattern -> Assets/<type> folder (first match wins)
local TYPES = {
	{ "^spore_.+_gold$", "spore_variant" },
	{ "^spore_.+_rainbow$", "spore_variant" },
	{ "^spore_", "spore" },
	{ "^egg_", "egg" },
	{ "^unit_", "unit" },
	{ "^train_", "training_object" },
	{ "^zone_.+_portal$", "zone_portal" },
	{ "^zone_", "zone_arena" },
	{ "^hub_", "hub" },
	{ "^hub2_", "hub" }, -- World 2 hub pieces (Lord, 4 December 2026)
	{ "^mold_", "mold" },
}

-- Walkable floor sizes; read from the game config when it is synced, else the defaults
local FLOOR = { arena = 90, hub = 220 }
do
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local cfg = shared and shared:FindFirstChild("Config")
	local gc = cfg and cfg:FindFirstChild("GameConfig")
	if gc and gc:IsA("ModuleScript") then
		local ok, c = pcall(require, gc)
		if ok and c.world then
			FLOOR.arena = c.world.arenaSize or FLOOR.arena
			FLOOR.hub = c.world.hubSize or FLOOR.hub
		end
	end
end

local function typeOf(id: string): string?
	for _, t in TYPES do
		if id:match(t[1]) then
			return t[2]
		end
	end
	return nil
end

local assets = ReplicatedStorage:FindFirstChild("Assets")
if not assets then
	assets = Instance.new("Folder")
	assets.Name = "Assets"
	assets.Parent = ReplicatedStorage
end

local function folderFor(t: string): Folder
	local f = assets:FindFirstChild(t)
	if not f then
		f = Instance.new("Folder")
		f.Name = t
		f.Parent = assets
	end
	return f
end

local function topLevel(inst)
	local cur = inst
	while cur.Parent and cur.Parent ~= workspace do
		cur = cur.Parent
	end
	return cur
end

local function stripTexture(p)
	if p:IsA("MeshPart") then
		p.TextureID = ""
	end
	for _, c in p:GetChildren() do
		if c:IsA("SurfaceAppearance") or c:IsA("Decal") or c:IsA("Texture") then
			c:Destroy()
		end
	end
end

local function importedName(part: BasePart): (string?, string?)
	local id, suffix = part.Name:match("^([%w_]-)__(.+)$")
	if id and typeOf(id) then
		return id, suffix
	end

	-- Studio can shorten long glTF mesh names in the middle. The enclosing
	-- model still has the original asset ID, and the suffix identifies the part.
	local prefix, tail = part.Name:match("^([%w_]+)%.%.%.[%w_]*__(.+)$")
	if prefix then
		local ancestor = part.Parent
		while ancestor and ancestor ~= workspace do
			if
				ancestor:IsA("Model")
				and not ancestor.Name:find("__", 1, true)
				and ancestor.Name:sub(1, #prefix) == prefix
				and typeOf(ancestor.Name)
			then
				return ancestor.Name, tail
			end
			ancestor = ancestor.Parent
		end
	end
	return nil, nil
end

local groups, roots = {}, {}
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") then
		local id, part = importedName(d)
		if id and part then
			groups[id] = groups[id] or {}
			table.insert(groups[id], { inst = d, part = part })
			roots[topLevel(d)] = true
		end
	end
end

local installed, problems = {}, {}
for id, list in groups do
	local model = Instance.new("Model")
	model.Name = id
	local pivot, front, up, body
	for _, e in list do
		local p = e.inst
		if e.part == "PivotMarker" then
			pivot = p.Position
		elseif e.part == "FrontMarker" then
			front = p.Position
		elseif e.part == "UpMarker" then
			up = p.Position
		elseif e.part == "BakedWalkwaysMarker" then
			model:SetAttribute("BakedWalkways", true)
		else
			p.Name = e.part
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			local glowHex = e.part:match("^Glow_(%x%x%x%x%x%x)")
			local glassHex, alpha = e.part:match("^Glass_(%x%x%x%x%x%x)_(%d+)")
			if glowHex then
				stripTexture(p)
				p.Material = Enum.Material.Neon
				p.Color = Color3.fromHex(glowHex)
				p.CastShadow = false
			elseif glassHex then
				stripTexture(p)
				p.Material = Enum.Material.Glass
				p.Color = Color3.fromHex(glassHex)
				p.Transparency = 1 - tonumber(alpha) / 100
				p.CastShadow = false
			elseif e.part == "Body" then
				body = p
			end
			p.Parent = model
		end
	end
	for _, e in list do
		if e.part:match("Marker$") then
			e.inst:Destroy()
		end
	end
	if not (pivot and front and up and body) then
		table.insert(problems, id .. ": missing Body or a marker")
		model.Parent = workspace
		continue
	end
	local spacing = (front - pivot).Magnitude
	local cf = CFrame.lookAt(pivot, front, (up - pivot).Unit)
	model.PrimaryPart = body
	body.PivotOffset = body.CFrame:ToObjectSpace(cf)
	if math.abs(spacing - 1) > 0.02 and spacing > 0 then
		model:ScaleTo(model:GetScale() / spacing)
	end
	model:PivotTo(CFrame.new())
	local kind = typeOf(id) :: string
	if kind == "zone_arena" or id == "hub_ground" or id == "hub2_ground" then
		local s = if kind == "zone_arena" then FLOOR.arena else FLOOR.hub
		local floor = Instance.new("Part")
		floor.Name = "Floor"
		floor.Size = Vector3.new(s, 1, s)
		floor.CFrame = CFrame.new()
		floor.Anchored = true
		floor.CanCollide = true
		floor.CanTouch = false
		floor.CanQuery = false
		floor.Transparency = 1
		floor.Parent = model
	end
	local folder = folderFor(typeOf(id) :: string)
	local old = folder:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	model.Parent = folder
	table.insert(installed, id)
end

for root in roots do
	if root.Parent and not root:FindFirstChildWhichIsA("BasePart", true) then
		root:Destroy()
	end
end

table.sort(installed)
print(("[install_assets] installed %d assets into ReplicatedStorage.Assets"):format(#installed))
for _, msg in problems do
	warn("[install_assets] " .. msg)
end
