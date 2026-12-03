--!strict
-- Stud UI motion kit (Mold Evolution UI remake, 2026-12-02).
-- Port of the effects in Roblox/Design/Shop UI tutorial effects demo.client.luau:
-- smooth, burst, gleam, jump, spin, spring, wiggle, fall, plus pop, count-up, floating numbers,
-- shake, blink and bob used by the game screens. Every loop stops when its object leaves the game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local StudUi = require(ReplicatedStorage:WaitForChild("Shared").Config.StudUi)
local M = StudUi.motion

local StudMotion = {}

local function tween(
	object: Instance,
	time: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	delay: number?
): Tween
	local t = TweenService:Create(
		object,
		TweenInfo.new(
			time,
			style or Enum.EasingStyle.Quad,
			direction or Enum.EasingDirection.Out,
			0,
			false,
			delay or 0
		),
		props
	)
	t:Play()
	return t
end
StudMotion.tween = tween

local function alive(object: Instance): boolean
	return object.Parent ~= nil and object:IsDescendantOf(game)
end

-- One RenderStepped connection drives every per-frame effect.
type Stepper = { object: Instance, step: (dt: number) -> () }
local steppers: { Stepper } = {}
local connection: RBXScriptConnection? = nil
local function addStepper(object: Instance, step: (dt: number) -> ())
	table.insert(steppers, { object = object, step = step })
	if connection then
		return
	end
	connection = RunService.RenderStepped:Connect(function(dt)
		for i = #steppers, 1, -1 do
			local s = steppers[i]
			if alive(s.object) then
				s.step(dt)
			elseif s.object.Parent == nil then
				table.remove(steppers, i)
			end
		end
		if #steppers == 0 and connection then
			connection:Disconnect()
			connection = nil
		end
	end)
end

local function scaleOf(object: GuiObject, name: string): UIScale
	local existing = object:FindFirstChild(name)
	if existing and existing:IsA("UIScale") then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Name = name
	scale.Parent = object
	return scale
end

-- Screen-space layer above every clipped frame, for bursts and jumps.
local overlay: Frame? = nil
function StudMotion.overlay(): Frame
	if overlay and overlay.Parent then
		return overlay
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = playerGui:FindFirstChild("MoldUI")
	local layer = Instance.new("Frame")
	layer.Name = "FxOverlay"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 60
	layer.Active = false
	layer.Parent = gui or playerGui
	overlay = layer
	return layer
end

local function canvasFactor(object: GuiObject): number
	local canvas = object:FindFirstAncestor("Canvas")
	local uiScale = canvas and canvas:FindFirstChildOfClass("UIScale")
	return if uiScale then uiScale.Scale else 1
end

-- Smooth: grow on hover, shrink on press.
function StudMotion.smooth(button: GuiButton)
	local scale = scaleOf(button, "SmoothScale")
	local hovered = false
	local function settle()
		if not button.Interactable then
			tween(scale, 0.12, { Scale = 1 })
			return
		end
		tween(scale, 0.15, { Scale = if hovered then M.smoothHover else 1 }, Enum.EasingStyle.Back)
	end
	button.MouseEnter:Connect(function()
		hovered = true
		settle()
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		settle()
	end)
	button.SelectionGained:Connect(function()
		hovered = true
		settle()
	end)
	button.SelectionLost:Connect(function()
		hovered = false
		settle()
	end)
	button.MouseButton1Down:Connect(function()
		if button.Interactable then
			tween(scale, 0.08, { Scale = M.smoothPress })
		end
	end)
	button.MouseButton1Up:Connect(settle)
	button:GetPropertyChangedSignal("Interactable"):Connect(settle)
end

-- Burst: cubes fly out from behind the object (call on click).
function StudMotion.burst(object: GuiObject, color: Color3?)
	local layer = StudMotion.overlay()
	local origin = layer.AbsolutePosition
	local centre = object.AbsolutePosition + object.AbsoluteSize / 2 - origin
	local factor = canvasFactor(object)
	local reach = object.AbsoluteSize.Y * M.burstReach + object.AbsoluteSize.X / 2
	local tint = color or Color3.fromHex("FFE27A")
	for i = 1, M.burstCount do
		local angle = math.rad((i - 1) * 360 / M.burstCount + math.random(-8, 8))
		local size = math.random(M.burstMin, M.burstMax) * factor * 0.5
		local cube = Instance.new("Frame")
		cube.Name = "BurstCube"
		cube.AnchorPoint = Vector2.new(0.5, 0.5)
		cube.Position = UDim2.fromOffset(centre.X, centre.Y)
		cube.Size = UDim2.fromOffset(size, size)
		cube.Rotation = math.random(0, 90)
		cube.BackgroundColor3 = if i % 3 == 0 then Color3.new(1, 1, 1) else tint
		cube.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, math.max(2, size * 0.15))
		corner.Parent = cube
		cube.Parent = layer
		local target = centre + Vector2.new(math.cos(angle), math.sin(angle)) * reach
		tween(cube, M.burstTime, {
			Position = UDim2.fromOffset(target.X, target.Y),
			Rotation = cube.Rotation + 180,
		})
		tween(cube, M.burstTime, {
			Size = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(M.burstTime, function()
			cube:Destroy()
		end)
	end
end

-- Gleam: a warm band slides across text or a plate face, then pauses.
function StudMotion.gleam(target: GuiObject, sweep: number?, pause: number?): UIGradient
	local half = M.gleamWidth / 2
	local white = Color3.new(1, 1, 1)
	local g = Instance.new("UIGradient")
	g.Name = "Gleam"
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, white),
		ColorSequenceKeypoint.new(0.5 - half, white),
		ColorSequenceKeypoint.new(0.5, M.gleamColor),
		ColorSequenceKeypoint.new(0.5 + half, white),
		ColorSequenceKeypoint.new(1, white),
	})
	g.Rotation = 20
	g.Offset = Vector2.new(-1, 0)
	g.Parent = target
	local time = sweep or M.gleamSweepButton
	local rest = pause or M.gleamPause
	task.spawn(function()
		while g.Parent and target.Parent do
			g.Offset = Vector2.new(-1, 0)
			tween(g, time, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear).Completed:Wait()
			task.wait(rest)
		end
	end)
	return g
end

-- Jump: hop once, drawn above clipping by borrowing the overlay.
function StudMotion.jump(icon: GuiObject)
	if icon:GetAttribute("Jumping") then
		return
	end
	icon:SetAttribute("Jumping", true)
	local layer = StudMotion.overlay()
	local home, homePos, homeSize = icon.Parent, icon.Position, icon.Size
	local anchor = icon.AnchorPoint
	local abs = icon.AbsolutePosition - layer.AbsolutePosition + icon.AbsoluteSize * anchor
	local height = M.jumpHeight * canvasFactor(icon)
	icon.Parent = layer
	icon.Size = UDim2.fromOffset(icon.AbsoluteSize.X, icon.AbsoluteSize.Y)
	icon.Position = UDim2.fromOffset(abs.X, abs.Y)
	task.spawn(function()
		tween(icon, 0.12, { Position = UDim2.fromOffset(abs.X, abs.Y - height) }).Completed:Wait()
		tween(icon, 0.2, { Position = UDim2.fromOffset(abs.X, abs.Y) }, Enum.EasingStyle.Bounce).Completed:Wait()
		if home and home.Parent then
			icon.Parent = home
			icon.Position = homePos
			icon.Size = homeSize
		else
			icon:Destroy()
		end
		icon:SetAttribute("Jumping", nil)
	end)
end

-- Spin: constant rotation (rays behind rewards).
function StudMotion.spin(object: GuiObject, degreesPerSecond: number?)
	local rate = degreesPerSecond or M.spinDegPerSec
	addStepper(object, function(dt)
		object.Rotation = (object.Rotation + dt * rate) % 360
	end)
end

-- Rays: a spinning fan of light behind a reward or banner. Each ray fades at both ends.
function StudMotion.rays(
	parent: Instance,
	position: UDim2,
	diameter: number,
	tint: Color3,
	transparency: number,
	zIndex: number?
): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = position
	holder.Size = UDim2.fromOffset(diameter, diameter)
	holder.BackgroundTransparency = 1
	holder.ZIndex = zIndex or 1
	for i = 0, 8 do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(0, diameter * 0.09, 1, 0)
		ray.Rotation = i * 20
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = tint
		ray.ZIndex = holder.ZIndex
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, transparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
		ray.Parent = holder
	end
	holder.Parent = parent
	StudMotion.spin(holder)
	return holder
end

-- Spring: lean toward the pointer and grow a little while it is near.
function StudMotion.spring(object: GuiObject)
	local scale = scaleOf(object, "SpringScale")
	local rotation, offset = 0, Vector2.zero
	local base = object.Position
	addStepper(object, function(dt)
		local mouse = UserInputService:GetMouseLocation()
		local centre = object.AbsolutePosition + object.AbsoluteSize / 2
		local d = mouse - centre
		local near = math.abs(d.X) < object.AbsoluteSize.X and math.abs(d.Y) < object.AbsoluteSize.Y
		local targetRotation = if near
			then math.clamp(d.X / math.max(object.AbsoluteSize.X / 2, 1), -1, 1) * M.springTilt
			else 0
		local targetOffset = if near and d.Magnitude > 0
			then d.Unit * math.min(d.Magnitude, 6)
			else Vector2.zero
		local k = 1 - math.exp(-M.springRate * dt)
		rotation += (targetRotation - rotation) * k
		offset = offset:Lerp(targetOffset, k)
		object.Rotation = rotation
		object.Position = base + UDim2.fromOffset(offset.X, offset.Y)
		scale.Scale += ((if near then M.springHover else 1) - scale.Scale) * k
	end)
end

-- Wiggle: swing, settle, rest, repeat (badges, tags).
function StudMotion.wiggle(object: GuiObject, angle: number?)
	local a = angle or M.wiggleAngle
	local rest = object.Rotation
	task.spawn(function()
		while object.Parent do
			for _, deg in { a, -a * 0.8, a * 0.5, -a * 0.25, 0 } do
				tween(
					object,
					0.1,
					{ Rotation = rest + deg },
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut
				).Completed:Wait()
			end
			task.wait(M.wiggleRest)
		end
	end)
end

-- Fall: copies rain down behind the content of a clipped card.
function StudMotion.fall(card: GuiObject, make: (parent: Instance, size: number) -> GuiObject)
	card.ClipsDescendants = true
	for i = 1, M.fallCount do
		task.spawn(function()
			task.wait((i - 1) * M.fallTime / M.fallCount)
			while card.Parent do
				local size = math.random(26, 44)
				local piece = make(card, size)
				piece.Position = UDim2.new(math.random(), -size / 2, 0, -size)
				piece.ZIndex = 0
				piece.Rotation = math.random(-20, 20)
				local time = M.fallTime * (0.85 + math.random() * 0.3)
				tween(piece, time, {
					Position = UDim2.new(piece.Position.X.Scale, piece.Position.X.Offset, 1, size),
					Rotation = piece.Rotation + 40,
				}, Enum.EasingStyle.Linear).Completed:Wait()
				piece:Destroy()
			end
		end)
	end
end

-- Pop: 0 to overshoot to 1 (screens opening, rewards landing).
function StudMotion.pop(object: GuiObject, from: number?)
	local scale = scaleOf(object, "PopScale")
	scale.Scale = from or 0.6
	tween(scale, M.popTime, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Count-up: number rolls from one value to another on a label.
function StudMotion.countUp(
	label: TextLabel,
	from: number,
	to: number,
	format: (n: number) -> string,
	time: number?
)
	local token = (label:GetAttribute("CountToken") or 0) :: number + 1
	label:SetAttribute("CountToken", token)
	local duration = time or M.countUpTime
	local start = os.clock()
	task.spawn(function()
		while label.Parent and label:GetAttribute("CountToken") == token do
			local t = math.clamp((os.clock() - start) / duration, 0, 1)
			local eased = 1 - (1 - t) ^ 3
			label.Text = format(from + (to - from) * eased)
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

-- Floating "+N": rises from a point and fades (works inside a BillboardGui too).
function StudMotion.floatText(
	parent: Instance,
	text: string,
	position: UDim2,
	size: UDim2,
	color: Color3,
	style: (label: TextLabel) -> ()
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "FloatingText"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = position
	label.Size = size
	label.Text = text
	style(label)
	label.TextColor3 = color
	label.ZIndex = 30
	label.Parent = parent
	StudMotion.pop(label, 0.4)
	tween(label, M.floatTime, {
		Position = position - UDim2.fromOffset(0, M.floatRise),
	}, Enum.EasingStyle.Quart)
	local fade = M.floatTime * 0.4
	tween(
		label,
		fade,
		{ TextTransparency = 1 },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		M.floatTime - fade
	)
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		tween(
			outline,
			fade,
			{ Transparency = 1 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			M.floatTime - fade
		)
	end
	task.delay(M.floatTime, function()
		label:Destroy()
	end)
	return label
end

-- Shake: quick side-to-side jolt (damage, refusals).
function StudMotion.shake(object: GuiObject, amount: number?)
	if object:GetAttribute("Shaking") then
		return
	end
	object:SetAttribute("Shaking", true)
	local base = object.Position
	local strength = amount or M.shakeAmount
	local start = os.clock()
	task.spawn(function()
		while object.Parent and os.clock() - start < M.shakeTime do
			local fade = 1 - (os.clock() - start) / M.shakeTime
			object.Position = base
				+ UDim2.fromOffset(
					math.random(-100, 100) / 100 * strength * fade,
					math.random(-60, 60) / 100 * strength * fade
				)
			RunService.RenderStepped:Wait()
		end
		object.Position = base
		object:SetAttribute("Shaking", nil)
	end)
end

-- Blink: "TAP TO CONTINUE" style fade in and out.
function StudMotion.blink(label: TextLabel)
	task.spawn(function()
		while label.Parent do
			tween(label, M.blinkPeriod / 2, { TextTransparency = 0.7 }, Enum.EasingStyle.Sine).Completed:Wait()
			tween(label, M.blinkPeriod / 2, { TextTransparency = 0 }, Enum.EasingStyle.Sine).Completed:Wait()
		end
	end)
end

-- Bob: world BillboardGui labels float up and down (client side only).
function StudMotion.bob(board: BillboardGui)
	local base = board.StudsOffset
	local phase = math.random() * math.pi * 2
	addStepper(board, function()
		local t = os.clock() * (2 * math.pi / M.bobPeriod) + phase
		board.StudsOffset = base + Vector3.new(0, math.sin(t) * M.bobHeight, 0)
	end)
end

return StudMotion
