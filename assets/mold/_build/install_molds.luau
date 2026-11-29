-- install_molds.luau
-- Run ONCE in Roblox Studio after importing assets/mold/all_molds.glb with Import 3D.
-- Paste into View > Command Bar and run it (Ctrl+Enter), or run it through the Studio MCP.
--
-- What it does, for every imported part named "<moldId>__<part>":
--   * groups the parts into one Model named the mold ID
--   * reads PivotMarker / FrontMarker / UpMarker to set the pivot (design origin,
--     seat 1.5 studs below) and the facing (face = LookVector), then deletes them
--   * fixes the size if the importer used another unit (marker spacing must be 1 stud)
--   * Glow_<HEX>  -> Material Neon, that colour, no texture, no shadow
--   * Glass_<HEX>_<alpha%> -> Material Glass, that colour, Transparency = 1 - alpha
--   * anchors everything and turns off collision / touch / query (the game welds it)
--   * puts the Model at ReplicatedStorage/Assets/mold/<id>, replacing the placeholder
-- Nothing in src/ changes: Assets.get(id) picks the real mold up automatically.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EXPECTED = {
	"mold_01_bread", "mold_02_blue", "mold_03_green", "mold_04_red", "mold_05_black",
	"mold_06_gray_fuzz", "mold_07_orange", "mold_08_gray_rot", "mold_09_water", "mold_10_pink",
	"mold_11_purple", "mold_12_yellow", "mold_13_cheese_rind", "mold_14_slime", "mold_15_zombie",
	"mold_16_mycelium", "mold_17_snow", "mold_18_lava", "mold_19_moon", "mold_20_king_cosmic",
}

local assets = ReplicatedStorage:FindFirstChild("Assets")
if not assets then
	assets = Instance.new("Folder")
	assets.Name = "Assets"
	assets.Parent = ReplicatedStorage
end
local folder = assets:FindFirstChild("mold")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "mold"
	folder.Parent = assets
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

-- 1. find every imported part
local groups = {}
local roots = {}
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") then
		local id, part = d.Name:match("^(mold_%d%d_.-)__(.+)$")
		if id then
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
	local old = folder:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	model.Parent = folder
	table.insert(installed, id)
end

-- 2. remove what is left of the import (empty groups)
for root in roots do
	if root.Parent and not root:FindFirstChildWhichIsA("BasePart", true) then
		root:Destroy()
	end
end

table.sort(installed)
print(("[install_molds] installed %d molds into ReplicatedStorage.Assets.mold"):format(#installed))
for _, id in EXPECTED do
	if not table.find(installed, id) then
		table.insert(problems, id .. ": not found in the import")
	end
end
for _, msg in problems do
	warn("[install_molds] " .. msg)
end
