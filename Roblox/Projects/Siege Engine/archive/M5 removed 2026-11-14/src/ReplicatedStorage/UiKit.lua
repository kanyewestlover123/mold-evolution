--!strict
-- UiKit (M4): small helpers for drawing screen UI in the game's style
-- (chunky outlined text, rounded panels with a magenta-to-purple header and a red X).
-- Used by the M4 screens (ShopUi, TrainingUi). Older screens keep their own copies.

local UiKit = {}

local Config = require(script.Parent:WaitForChild("Config")) :: any

UiKit.FONT = Font.fromEnum(Enum.Font.FredokaOne)
UiKit.OUTLINE = Config.Colors.TextOutline

function UiKit.corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

function UiKit.stroke(parent: Instance, thickness: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or UiKit.OUTLINE
	s.Parent = parent
	return s
end

function UiKit.label(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, outline: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = UiKit.FONT
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Size = size
	t.Position = pos or UDim2.new()
	if outline ~= 0 then
		UiKit.stroke(t, outline or 3)
	end
	t.Parent = parent
	return t
end

function UiKit.button(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, radius: number?): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = color
	b.Size = size
	b.Position = pos or UDim2.new()
	b.Text = ""
	b.Parent = parent
	UiKit.corner(b, radius or 12)
	UiKit.stroke(b, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local t = UiKit.label(b, text, Color3.new(1, 1, 1), UDim2.new(1, -12, 1, -10), UDim2.fromOffset(6, 5))
	t.Name = "Label"
	return b
end

function UiKit.setButtonText(b: GuiObject, text: string)
	local t = b:FindFirstChild("Label")
	if t and t:IsA("TextLabel") then
		t.Text = text
	end
end

-- A panel in the middle of the screen with a gradient header, a title and a red X.
-- Returns the panel, its header and the X button.
function UiKit.panel(parent: Instance, name: string, title: string, headerHeight: number, maxSize: Vector2): (Frame, Frame, TextButton)
	local UI = Config.UI
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.fromScale(0.9, 0.84)
	panel.BackgroundColor3 = UI.Panel
	panel.Visible = false
	panel.ZIndex = 10
	panel.Parent = parent
	UiKit.corner(panel, 22)
	UiKit.stroke(panel, 5)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = panel

	local h = Instance.new("Frame")
	h.Name = "Header"
	h.Size = UDim2.new(1, 0, 0, headerHeight)
	h.BackgroundColor3 = Color3.new(1, 1, 1)
	h.BorderSizePixel = 0
	h.Parent = panel
	UiKit.corner(h, 18)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(UI.HeaderA, UI.HeaderB)
	g.Parent = h
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Position = UDim2.new(0, 0, 1, -18)
	fill.Size = UDim2.new(1, 0, 0, 18)
	fill.Parent = h
	g:Clone().Parent = fill
	local t = UiKit.label(h, title, Color3.new(1, 1, 1), UDim2.new(0.6, 0, 0, headerHeight - 16), UDim2.fromOffset(18, 8), 3.5)
	t.Name = "Title"
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 2

	local x = UiKit.button(h, "X", UI.Close, UDim2.fromOffset(headerHeight - 14, headerHeight - 14), UDim2.new(1, -(headerHeight - 6), 0, 7), 15)
	x.ZIndex = 3;
	(x:FindFirstChild("Label") :: TextLabel).ZIndex = 4
	return panel, h, x
end

-- Pop a frame in with a little bounce
function UiKit.popIn(frame: GuiObject, from: number?)
	local TweenService = game:GetService("TweenService")
	local s = frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = frame
	s.Scale = from or 0.85
	TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- A press is ignored if it comes too soon after the last one (no tap spamming)
function UiKit.cooldown(): () -> boolean
	local last = 0
	return function(): boolean
		local t = os.clock()
		if t - last < Config.UI.ActionCooldown then
			return false
		end
		last = t
		return true
	end
end

return UiKit
