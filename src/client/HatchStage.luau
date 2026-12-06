--!strict
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)

local HatchStage = {}

export type Actor = {
	model: Model,
	centerOffset: Vector3,
	framing: number,
	scale: number,
}

local DEPTH = 14
local LENS = 40
local CAMERA = CFrame.new(0, 2048, 12)

local shellPalettes = {
	{ Color3.fromHex("CDE38E"), Color3.fromHex("6BD12F"), Color3.fromHex("E8FAAA") },
	{ Color3.fromHex("557DFF"), Color3.fromHex("B987FF"), Color3.fromHex("7AFCFF") },
	{ Color3.fromHex("503074"), Color3.fromHex("FF9B36"), Color3.fromHex("FFEA8C") },
}

-- The hub egg meshes have their pedestals baked into the main body. Use a
-- freestanding shell for the close-up and keep the original world art intact.
local function hatchShell(index: number): Model
	local palette = shellPalettes[index]
	local shell = Instance.new("Model")
	shell.Name = "HatchShell"
	local body = Instance.new("Part")
	body.Name = "Shell"
	body.Size = Vector3.new(3.25, 4.25, 3.25)
	body.Shape = Enum.PartType.Ball
	body.Color = palette[1]
	body.Material = Enum.Material.SmoothPlastic
	body.Parent = shell
	shell.PrimaryPart = body

	for row = -2, 2 do
		local height = row * 0.68
		local radius = 1.59 * math.sqrt(1 - (height / 2.12) ^ 2)
		local count = if row % 2 == 0 then 8 else 6
		for i = 1, count do
			local angle = i * 2 * math.pi / count + row * 0.31
			local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local stud = Instance.new("Part")
			stud.Name = "ShellStud"
			local width = if (i + row) % 3 == 0 then 0.34 else 0.23
			stud.Size = Vector3.new(width, width, 0.13)
			stud.CFrame = CFrame.lookAlong(dir * radius + Vector3.yAxis * height, dir)
				* CFrame.Angles(0, 0, (i + row) * 0.24)
			stud.Color = if (i + row) % 3 == 0 then palette[3] else palette[2]
			stud.Material = if index > 1 and (i + row) % 3 == 0
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
			stud.Parent = shell
		end
	end
	return shell
end

function HatchStage.open(stage: Frame, color: Color3)
	local camera = assert(workspace.CurrentCamera, "The hatch needs a camera")
	local originalType, originalCFrame, originalFocus, originalFov =
		camera.CameraType, camera.CFrame, camera.Focus, camera.FieldOfView
	local root = stage.Parent :: GuiObject
	local scaleObject = root:FindFirstChildOfClass("UIScale")
	local hidden: { GuiObject } = {}
	for _, child in root:GetChildren() do
		if child ~= stage and child:IsA("GuiObject") and child.Visible then
			child.Visible = false
			table.insert(hidden, child)
		end
	end
	-- The HUD canvas is a sibling of the menus canvas. On phones its stat column
	-- and button dock cover the outer rewards, so it hides for the reveal too.
	local area = root.Parent
	if area then
		for _, child in area:GetChildren() do
			if child ~= root and child:IsA("GuiObject") and child.Visible then
				child.Visible = false
				table.insert(hidden, child)
			end
		end
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CAMERA
	camera.Focus = CAMERA * CFrame.new(0, 0, -DEPTH)
	camera.FieldOfView = LENS

	local scene = Instance.new("Folder")
	scene.Name = "HatchPresentation"
	scene.Parent = workspace
	local backdrop = Instance.new("Part")
	backdrop.Name = "Backdrop"
	backdrop.Anchored = true
	backdrop.CanCollide = false
	backdrop.CanTouch = false
	backdrop.CanQuery = false
	backdrop.CastShadow = false
	backdrop.Size = Vector3.new(140, 65, 1)
	backdrop.CFrame = CAMERA * CFrame.new(0, 0, -DEPTH - 9)
	backdrop.Material = Enum.Material.Neon
	backdrop.Color = color
	backdrop.Parent = scene

	local lightPart = backdrop:Clone()
	lightPart.Name = "KeyLight"
	lightPart.Size = Vector3.one
	lightPart.Transparency = 1
	lightPart.CFrame = CAMERA * CFrame.new(-2, 3, -6)
	lightPart.Parent = scene
	local light = Instance.new("PointLight")
	light.Brightness = 3.1
	light.Range = 32
	light.Color = Color3.fromRGB(255, 247, 222)
	light.Parent = lightPart
	local rimPart = lightPart:Clone()
	rimPart.Name = "RimLight"
	rimPart.CFrame = CAMERA * CFrame.new(4, 1, -DEPTH - 2)
	rimPart.Parent = scene
	local rim = rimPart:FindFirstChildOfClass("PointLight")
	if rim then
		rim.Color = color:Lerp(Color3.fromRGB(128, 183, 255), 0.75)
		rim.Brightness = 4
		rim.Range = 18
	end

	local presentation = {}
	local function framePosition(x: number, y: number): (CFrame, number)
		local viewport = camera.ViewportSize
		local inset = GuiService:GetGuiInset()
		local scale = if scaleObject then scaleObject.Scale else 1
		local units = 2 * DEPTH * math.tan(math.rad(LENS * 0.5)) / math.max(viewport.Y, 1)
		local frameY = inset.Y + stage.AbsoluteSize.Y * 0.43 + y * scale
		local position = CAMERA
			* CFrame.new(x * scale * units, (viewport.Y / 2 - frameY) * units, -DEPTH)
		return position, scale * units
	end

	function presentation.burst(x: number, tint: Color3, rare: boolean)
		local origin = framePosition(x, 0)
		local rng = Random.new()
		for i = 1, (if rare then 18 else 12) do
			local pitch = i * 2.39996
			local direction =
				Vector3.new(math.cos(pitch), math.sin(pitch) * 0.77, rng:NextNumber(-0.35, 0.45))
			local chip = Instance.new("WedgePart")
			chip.Name = "ShellFragment"
			chip.Size = Vector3.new(rng:NextNumber(0.17, 0.36), rng:NextNumber(0.18, 0.35), 0.2)
			chip.CFrame = origin * CFrame.new(direction * 0.68) * CFrame.Angles(pitch, i, 0)
			chip.Material = if i % 4 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			chip.Color = tint:Lerp(Color3.fromRGB(255, 242, 214), if i % 4 == 0 then 0.55 else 0.2)
			chip.Anchored = true
			chip.CanCollide = false
			chip.CanTouch = false
			chip.CanQuery = false
			chip.CastShadow = false
			chip.Parent = scene
			local duration = rng:NextNumber(0.38, 0.64)
			local finish = origin
				* CFrame.new(direction * rng:NextNumber(2, 4.35) - Vector3.yAxis * 0.46)
				* CFrame.Angles(pitch * 2, i, i * 1.45)
			TweenService:Create(chip, TweenInfo.new(duration, Enum.EasingStyle.Quart), {
				CFrame = finish,
				Size = chip.Size * 0.48,
				Transparency = 1,
			}):Play()
			Debris:AddItem(chip, duration + 0.05)
		end
	end

	local function prepare(model: Model): Actor
		for _, child in model:GetDescendants() do
			if child:IsA("BillboardGui") or child:IsA("ProximityPrompt") then
				child:Destroy()
			elseif child:IsA("BasePart") then
				child.Anchored = true
				child.CanCollide = false
				child.CanTouch = false
				child.CanQuery = false
				child.CastShadow = false
			end
		end
		local bounds, extent = model:GetBoundingBox()
		local actor = {
			model = model,
			centerOffset = model:GetPivot():PointToObjectSpace(bounds.Position),
			framing = math.max(extent.X, extent.Y, extent.Z, 0.1),
			scale = model:GetScale(),
		}
		model:PivotTo(CAMERA * CFrame.new(0, 0, -DEPTH - 14))
		model.Parent = scene
		return actor
	end

	function presentation.add(id: string): Actor
		return prepare(Assets.get(id))
	end

	function presentation.addEgg(index: number): Actor
		return prepare(hatchShell(index))
	end

	function presentation.pose(
		actor: Actor,
		x: number,
		y: number,
		pixels: number,
		yaw: number,
		roll: number
	)
		local viewport = camera.ViewportSize
		if viewport.Y <= 1 or stage.AbsoluteSize.Y <= 1 then
			return
		end
		local position, units = framePosition(x, y)
		local ratio = pixels * units * 0.76 / actor.framing
		actor.model:ScaleTo(actor.scale * ratio)
		actor.model:PivotTo(
			position * CFrame.Angles(0, yaw, roll) * CFrame.new(-actor.centerOffset * ratio)
		)
	end

	function presentation.close()
		scene:Destroy()
		camera.FieldOfView = originalFov
		camera.Focus = originalFocus
		camera.CFrame = originalCFrame
		camera.CameraType = originalType
		for _, child in hidden do
			if child.Parent then
				child.Visible = true
			end
		end
	end

	return presentation
end

return HatchStage
