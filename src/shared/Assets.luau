--!strict
-- Assets: the ONE way code gets a visual or audio asset.
--
--   Assets.get(id)            -> Model clone: the friend's real asset if it is in
--                                ReplicatedStorage/Assets/<type>/<id>, otherwise a
--                                labelled coloured placeholder.
--   Assets.ui(id)             -> GuiObject clone, or a plain labelled Frame.
--   Assets.playSound(id, at?) -> plays the real Sound, or logs the ID once.
--   Assets.playEffect(id, at) -> plays the real effect, or logs the ID once.
--   Assets.piece(id)          -> clone of a real effect or sound to pool, or nil.
--   Assets.ensurePlaceholders() (server, at boot) fills ReplicatedStorage/Assets
--                                with a placeholder for every manifest ID that
--                                has no real asset. It never replaces anything.
--
-- When the friend delivers an asset they put it at
-- ReplicatedStorage/Assets/<type>/<id>, named exactly the ID, and it is used
-- everywhere with no code change. IDs and types come from
-- design/asset_manifest.csv (via Config/Manifest).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Manifest = require(script.Parent.Config.Manifest)
local GameConfig = require(script.Parent.Config.GameConfig)

local Assets = {}

local ROOT_NAME = "Assets"
local PLACEHOLDER_ATTR = "IsPlaceholder"

type Entry = { id: string, type: string, name: string, status: string }

local byId: { [string]: Entry } = {}
for _, e in Manifest do
	byId[e.id] = e
end

-- Placeholder colours by category (CLAUDE.md). Types the doc does not name
-- get a neutral colour so they are still obvious.
local COLORS: { [string]: Color3 } = {
	mold = Color3.fromRGB(70, 200, 90), -- green
	spore = Color3.fromRGB(240, 210, 60), -- yellow
	spore_variant = Color3.fromRGB(240, 210, 60),
	unit = Color3.fromRGB(220, 60, 60), -- red
	hub = Color3.fromRGB(70, 120, 230), -- blue
	zone_arena = Color3.fromRGB(150, 80, 210), -- purple
	zone_portal = Color3.fromRGB(150, 80, 210),
	training_object = Color3.fromRGB(230, 140, 50), -- not in the doc: orange
	egg = Color3.fromRGB(235, 235, 235), -- not in the doc: white
}

local MODEL_TYPES = {
	"mold",
	"spore",
	"spore_variant",
	"unit",
	"hub",
	"zone_arena",
	"zone_portal",
	"training_object",
	"egg",
}

local function sizeFor(e: Entry): Vector3
	if e.type == "mold" then
		return Vector3.new(3, 3, 3)
	elseif e.type == "spore" or e.type == "spore_variant" then
		return Vector3.new(1.5, 1.5, 1.5)
	elseif e.type == "unit" then
		local r = GameConfig.units.radius
		local d = if e.id:match("_boss$")
			then r.boss * 2
			elseif e.id:match("_medium$") then r.medium * 2
			else r.small * 2
		return Vector3.new(d, d, d)
	elseif e.type == "zone_arena" then
		local s = GameConfig.world.arenaSize
		return Vector3.new(s, 1, s)
	elseif e.type == "zone_portal" then
		return Vector3.new(8, 12, 1)
	elseif e.type == "training_object" then
		return Vector3.new(6, 4, 6)
	elseif e.type == "egg" then
		return Vector3.new(4, 5, 4)
	elseif e.id == "hub_ground" then
		local s = GameConfig.world.hubSize
		return Vector3.new(s, 1, s)
	elseif e.id == "hub_egg_area" then
		return Vector3.new(42, 0.3, 38) -- flat plaza footprint; the eggs stand on it
	end
	return Vector3.new(8, 6, 8)
end

local function shapeFor(e: Entry): Enum.PartType
	if e.type == "spore" or e.type == "spore_variant" or e.type == "unit" or e.type == "mold" then
		return Enum.PartType.Ball
	end
	return Enum.PartType.Block
end

-- Placeholder ID label, sized in studs so it scales with the object and does
-- not cover its neighbours. Width follows the object, capped so labels in a
-- 10-stud row (molds, portals) never touch.
local LABEL_HEIGHT_STUDS = 1
local LABEL_MAX_WIDTH_STUDS = 9

local function label(text: string, parent: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "PlaceholderLabel"
	local width = math.min(math.max(parent.Size.X, 4) + 2, LABEL_MAX_WIDTH_STUDS)
	gui.Size = UDim2.fromScale(width, LABEL_HEIGHT_STUDS)
	gui.StudsOffset = Vector3.new(0, parent.Size.Y / 2 + 1.4, 0)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 120
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 0.4
	t.BackgroundColor3 = Color3.new(0, 0, 0)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.Code
	t.Text = text
	t.Parent = gui
	gui.Parent = parent
end

--- A labelled coloured placeholder model for a manifest ID.
function Assets.makePlaceholder(id: string): Model
	local e = byId[id]
	assert(e, `Assets: {id} is not in design/asset_manifest.csv`)
	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute(PLACEHOLDER_ATTR, true)
	local part = Instance.new("Part")
	part.Name = "Body"
	part.Shape = shapeFor(e)
	part.Size = sizeFor(e)
	part.Color = COLORS[e.type] or Color3.fromRGB(128, 128, 128)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = e.type == "zone_arena" or e.id == "hub_ground"
	part.CanTouch = false
	part.CanQuery = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if e.type == "zone_portal" then
		part.Transparency = 0.3
	end
	part.Parent = model
	model.PrimaryPart = part
	if e.type ~= "zone_arena" and e.id ~= "hub_ground" then
		label(id, part)
	end
	return model
end

local function root(): Folder?
	local f = ReplicatedStorage:FindFirstChild(ROOT_NAME)
	return if f and f:IsA("Folder") then f else nil
end

local function stored(id: string): Instance?
	local e = byId[id]
	local r = root()
	if not e or not r then
		return nil
	end
	local folder = r:FindFirstChild(e.type)
	return if folder then folder:FindFirstChild(id) else nil
end

function Assets.exists(id: string): boolean
	return byId[id] ~= nil
end

--- True if the friend's real asset is in place (not our placeholder).
function Assets.isReal(id: string): boolean
	local inst = stored(id)
	return inst ~= nil and inst:GetAttribute(PLACEHOLDER_ATTR) ~= true
end

--- A clone of the asset, ready to parent and pivot. Always a Model: a real
--- asset delivered as a single Part is wrapped in one.
function Assets.get(id: string): Model
	local inst = stored(id)
	local out: Model
	if inst and inst:IsA("Model") then
		out = inst:Clone()
	elseif inst and inst:IsA("BasePart") then
		out = Instance.new("Model")
		out.Name = id
		local part = inst:Clone()
		part.Parent = out
		out.PrimaryPart = part
	else
		out = Assets.makePlaceholder(id)
	end
	if not out.PrimaryPart then
		local first = out:FindFirstChildWhichIsA("BasePart", true)
		if first then
			out.PrimaryPart = first
		end
	end
	-- Callers rename clones (MoldBody, unit_18_small_3); this keeps the manifest ID
	-- readable for client-side dressing such as SparkleController.
	out:SetAttribute("AssetId", id)
	return out
end

--- A UI asset: the friend's GuiObject if present, else a plain labelled Frame.
function Assets.ui(id: string): GuiObject
	local inst = stored(id)
	if inst and inst:IsA("GuiObject") then
		return inst:Clone()
	end
	assert(byId[id], `Assets.ui: {id} is not in the manifest`)
	local frame = Instance.new("Frame")
	frame.Name = id
	frame:SetAttribute(PLACEHOLDER_ATTR, true)
	frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	local tag = Instance.new("TextLabel")
	tag.Name = "IdTag"
	tag.Size = UDim2.new(1, 0, 0, 12)
	tag.BackgroundTransparency = 1
	tag.TextColor3 = Color3.fromRGB(140, 140, 150)
	tag.TextSize = 10
	tag.Font = Enum.Font.Code
	tag.TextXAlignment = Enum.TextXAlignment.Left
	tag.Text = id
	tag.Parent = frame
	return frame
end

local logged: { [string]: boolean } = {}
local function logOnce(kind: string, id: string)
	if not logged[id] then
		logged[id] = true
		print(`[Assets] {kind} {id} is a placeholder (no-op until the real asset lands)`)
	end
end

--- Play a sound. `at` is a part or attachment to play from (nil = 2D).
--- Cosmetic: never errors.
function Assets.playSound(id: string, at: Instance?)
	local ok, err = pcall(function()
		local inst = stored(id)
		if inst and inst:IsA("Sound") then
			local s = inst:Clone()
			s.Parent = at or workspace
			s:Play()
			s.Ended:Once(function()
				s:Destroy()
			end)
		else
			logOnce("sound", id)
		end
	end)
	if not ok then
		warn(`[Assets] sound {id} failed: {err}`)
	end
end

local currentMusic: Sound? = nil
local currentMusicId: string? = nil

--- Switch the looping background music (client). Same ID twice is a no-op.
function Assets.playMusic(id: string)
	if currentMusicId == id then
		return
	end
	currentMusicId = id
	if currentMusic then
		currentMusic:Destroy()
		currentMusic = nil
	end
	local ok, err = pcall(function()
		local inst = stored(id)
		if inst and inst:IsA("Sound") then
			local s = inst:Clone()
			s.Looped = true
			s.Parent = workspace
			s:Play()
			currentMusic = s
		else
			logOnce("music", id)
		end
	end)
	if not ok then
		warn(`[Assets] music {id} failed: {err}`)
	end
end

--- Play an effect at a part or attachment. A real effect is any Instance; its
--- ParticleEmitters are emitted once and it is cleaned up after `life` seconds
--- (default 3). Pass math.huge for an effect that lives as long as `at`: no
--- timer is left waiting, and it goes when its owner is destroyed.
--- Cosmetic: never errors. Returns the spawned effect (nil for a placeholder)
--- so a long-lived effect can be destroyed early by its owner.
function Assets.playEffect(id: string, at: Instance, life: number?): Instance?
	local spawned: Instance? = nil
	local ok, err = pcall(function()
		local inst = stored(id)
		if inst and inst:GetAttribute(PLACEHOLDER_ATTR) ~= true then
			local fx = inst:Clone()
			fx.Parent = at
			spawned = fx
			for _, d in fx:GetDescendants() do
				if d:IsA("ParticleEmitter") then
					d:Emit(d:GetAttribute("EmitCount") or 20)
				end
			end
			local seconds = life or 3
			if seconds ~= math.huge then
				task.delay(seconds, function()
					fx:Destroy()
				end)
			end
		else
			logOnce("effect", id)
		end
	end)
	if not ok then
		warn(`[Assets] effect {id} failed: {err}`)
	end
	return spawned
end

--- A clone of a real effect or sound for a caller that pools it instead of
--- playing it once. nil (and logged once) while it is a placeholder.
function Assets.piece(id: string): Instance?
	local inst = stored(id)
	if inst and inst:GetAttribute(PLACEHOLDER_ATTR) ~= true then
		return inst:Clone()
	end
	logOnce("piece", id)
	return nil
end

--- Server only: make sure every model-type manifest ID has something at
--- ReplicatedStorage/Assets/<type>/<id>. Existing instances are never touched.
function Assets.ensurePlaceholders(): number
	assert(RunService:IsServer(), "ensurePlaceholders is server-only")
	local r = root()
	if not r then
		local f = Instance.new("Folder")
		f.Name = ROOT_NAME
		f.Parent = ReplicatedStorage
		r = f
	end
	-- Empty folders for UI, effects and audio, so it is clear where real ones go.
	for _, t in { "ui", "effect", "audio" } do
		if not (r :: Folder):FindFirstChild(t) then
			local f = Instance.new("Folder")
			f.Name = t
			f.Parent = r
		end
	end
	local made = 0
	for _, t in MODEL_TYPES do
		local folder = (r :: Folder):FindFirstChild(t)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = t
			folder.Parent = r
		end
		for _, e in Manifest do
			if e.type == t and not (folder :: Instance):FindFirstChild(e.id) then
				Assets.makePlaceholder(e.id).Parent = folder
				made += 1
			end
		end
	end
	return made
end

return Assets
