--!strict
-- SparkleController: makes the floating bits baked into the voxel models move.
--
-- The voxel art bakes its floating sparkles, spores and motes into the model's
-- Glow_/Glass_ meshes, so on their own they hang frozen in the air. SparkleParts
-- lists the meshes that are ONLY floating bits (measured in Studio: every piece
-- is detached from the body). For each one this client hides the original
-- (LocalTransparencyModifier) and draws a local copy that orbits the model,
-- bobs, breathes and twinkles, with a few real particles drifting off it.
-- Eyes, trims and gems are never in the list, so they stay put.
--
-- Cosmetic and local: nothing here replicates or touches gameplay.

local RunService = game:GetService("RunService")

local SparkleParts = require(script.Parent.Parent.SparkleParts)

local SparkleController = {}

local NEAR = 150 -- animate within this many studs of the camera
local FAR_REFRESH = 12 -- frames between snaps for the far ones
local TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

type Entry = {
	original: BasePart,
	copy: BasePart,
	model: Model,
	pivotOffset: Vector3, -- model centre in the primary part's space
	phase: number,
	speed: number,
	direction: number,
	bob: number,
}

local entries: { Entry } = {}
local tracked: { [BasePart]: boolean } = {}
local folder: Folder

local function hash(text: string): number
	local h = 0
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 1000003
	end
	return h / 1000003
end

local function remove(entry: Entry)
	tracked[entry.original] = nil
	entry.copy:Destroy()
	if entry.original.Parent then
		entry.original.LocalTransparencyModifier = 0
	end
end

local function addEmitter(copy: BasePart, original: BasePart)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Drift"
	e.Texture = TEXTURE
	e.Color = ColorSequence.new(original.Color:Lerp(Color3.new(1, 1, 1), 0.25), original.Color)
	e.LightEmission = 1
	e.LightInfluence = 0
	local span = math.max(original.Size.X, original.Size.Y, original.Size.Z)
	e.Rate = math.clamp(span * 0.6, 0.8, 4)
	e.Lifetime = NumberRange.new(0.6, 1.3)
	e.Speed = NumberRange.new(0.3, 1.2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 0.6, 0)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, math.clamp(span * 0.05, 0.12, 0.4)),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(0.1)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Parent = copy
end

local function track(model: Model)
	local id = model:GetAttribute("AssetId")
	local names = typeof(id) == "string" and SparkleParts[id]
	if not names then
		return
	end
	local primary = model.PrimaryPart
	if not primary then
		return
	end
	local bounds = model:GetBoundingBox()
	local pivotOffset = primary.CFrame:PointToObjectSpace(bounds.Position)
	for _, name in names do
		local original = model:FindFirstChild(name)
		if not original or not original:IsA("BasePart") or tracked[original] then
			continue
		end
		tracked[original] = true
		local copy = original:Clone()
		copy:ClearAllChildren()
		copy.Name = `{id}.{name}`
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.CastShadow = false
		copy.Massless = true
		copy.Parent = folder
		addEmitter(copy, original)
		original.LocalTransparencyModifier = 1
		local seed = hash(model:GetFullName() .. name)
		local entry: Entry = {
			original = original,
			copy = copy,
			model = model,
			pivotOffset = pivotOffset,
			phase = seed * math.pi * 2,
			speed = 0.3 + seed * 0.45,
			direction = if seed > 0.5 then 1 else -1,
			bob = 0.1 + 0.12 * hash(name),
		}
		table.insert(entries, entry)
	end
end

local function consider(instance: Instance)
	if instance:IsA("Model") and instance:GetAttribute("AssetId") ~= nil then
		-- Wait a frame: callers parent the model first, then scale or rename it.
		task.defer(function()
			if instance.Parent and instance:IsDescendantOf(workspace) then
				track(instance)
			end
		end)
	end
end

function SparkleController.start()
	folder = Instance.new("Folder")
	folder.Name = "Sparkles"
	folder.Parent = workspace

	for _, d in workspace:GetDescendants() do
		consider(d)
	end
	workspace.DescendantAdded:Connect(consider)

	local frame = 0
	RunService.RenderStepped:Connect(function()
		frame += 1
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local now = os.clock()
		local i = 1
		while i <= #entries do
			local entry = entries[i]
			local original = entry.original
			local primary = entry.model.PrimaryPart
			if not original:IsDescendantOf(workspace) or not primary then
				remove(entry)
				entries[i] = entries[#entries]
				entries[#entries] = nil
				continue
			end
			i += 1
			local base = original.CFrame
			local near = (base.Position - eye).Magnitude < NEAR
			if not near then
				if (frame + i) % FAR_REFRESH == 0 then
					entry.copy.CFrame = base
				end
				continue
			end
			local t = now + entry.phase
			local up = primary.CFrame.UpVector
			local center = primary.CFrame:PointToWorldSpace(entry.pivotOffset)
			local angle = entry.direction * now * entry.speed + math.sin(t * 0.7) * 0.25
			local orbit = CFrame.new(center) * CFrame.fromAxisAngle(up, angle) * CFrame.new(-center)
			local lift = up * math.sin(t * 1.6) * entry.bob
			entry.copy.CFrame = orbit * base + lift
			local breathe = 1 + 0.07 * math.sin(t * 2.1)
			entry.copy.Size = original.Size * breathe
			local twinkle = 0.5 + 0.5 * math.sin(t * 3.4)
			local solid = original.Transparency
			entry.copy.Transparency = solid + (1 - solid) * twinkle * 0.45
		end
	end)
end

return SparkleController
