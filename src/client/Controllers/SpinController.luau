--!strict
-- SpinController: spins the rings of hub set pieces and adds rising particle
-- columns (SpinParts). Like SparkleController, it hides the original mesh
-- (LocalTransparencyModifier) and turns a local copy, so nothing replicates.
-- Cosmetic and local only.

local RunService = game:GetService("RunService")

local SpinParts = require(script.Parent.Parent.SpinParts)

local SpinController = {}

local NEAR = 160 -- spin within this many studs of the camera
local TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

type Entry = {
	original: BasePart,
	copy: BasePart,
	model: Model,
	speed: number,
	offset: CFrame, -- original part in the model's frame
	axis: CFrame, -- the model's spin frame relative to its pivot
}

local entries: { Entry } = {}
local tracked: { [BasePart]: boolean } = {}
local folder: Folder

local function axisFrame(model: Model): CFrame
	local bounds = model:GetBoundingBox()
	return CFrame.new(bounds.Position) * model:GetPivot().Rotation
end

local function column(model: Model, spec: any)
	local bounds, size = model:GetBoundingBox()
	local base = bounds.Position - Vector3.yAxis * size.Y / 2
	local anchor = Instance.new("Part")
	anchor.Name = `{model.Name}.Column`
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(spec.radius * 2, 0.2, spec.radius * 2)
	anchor.CFrame = CFrame.new(base + Vector3.yAxis * spec.bottom)
	anchor.Parent = folder
	local function emitter(name: string, color: Color3, rate: number, particleSize: number)
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = TEXTURE
		e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4), color)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Rate = rate
		local speed = 4
		e.Speed = NumberRange.new(speed * 0.7, speed * 1.2)
		e.Lifetime = NumberRange.new(spec.height / speed * 0.7, spec.height / speed)
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.new(6, 6)
		e.Shape = Enum.ParticleEmitterShape.Disc
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.RotSpeed = NumberRange.new(-180, 180)
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, particleSize),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Parent = anchor
	end
	emitter("Rise", spec.color, 14, 0.45)
	emitter("RiseAccent", spec.accent, 4, 0.3)
end

local function track(model: Model)
	local id = model:GetAttribute("AssetId")
	if typeof(id) ~= "string" then
		return
	end
	local spins = SpinParts.spins[id]
	local spec = SpinParts.columns[id]
	if not spins and not spec then
		return
	end
	local frame = axisFrame(model)
	for name, speed in spins or {} do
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
		copy.Parent = folder
		original.LocalTransparencyModifier = 1
		table.insert(entries, {
			original = original,
			copy = copy,
			model = model,
			speed = speed,
			offset = frame:ToObjectSpace(original.CFrame),
			axis = model:GetPivot():ToObjectSpace(frame),
		})
	end
	if spec and not folder:FindFirstChild(`{model.Name}.Column`) then
		column(model, spec)
	end
end

local function consider(instance: Instance)
	if instance:IsA("Model") and instance:GetAttribute("AssetId") ~= nil then
		task.defer(function()
			if instance.Parent and instance:IsDescendantOf(workspace) then
				track(instance)
			end
		end)
	end
end

function SpinController.start()
	folder = Instance.new("Folder")
	folder.Name = "Spinners"
	folder.Parent = workspace

	for _, d in workspace:GetDescendants() do
		consider(d)
	end
	workspace.DescendantAdded:Connect(consider)

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local now = os.clock()
		local i = 1
		while i <= #entries do
			local entry = entries[i]
			if not entry.original:IsDescendantOf(workspace) then
				tracked[entry.original] = nil
				entry.copy:Destroy()
				entries[i] = entries[#entries]
				entries[#entries] = nil
				continue
			end
			i += 1
			if (entry.original.Position - eye).Magnitude > NEAR then
				continue
			end
			-- GetPivot is cheap; GetBoundingBox every frame on a big set piece is not.
			local frame = entry.model:GetPivot() * entry.axis
			-- Spin about the model's up axis, with a gentle bob so the rings float.
			local bob = math.sin(now * 1.3 + entry.speed) * 0.12
			entry.copy.CFrame = frame
				* CFrame.new(0, bob, 0)
				* CFrame.Angles(0, now * entry.speed, 0)
				* entry.offset
		end
	end)
end

return SpinController
