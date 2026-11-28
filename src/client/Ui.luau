--!strict
-- Ui: tiny helpers for placeholder UI. Every screen starts from Assets.ui(id)
-- (a plain labelled frame until the friend's design lands); these helpers
-- only add the text and buttons the mechanics need.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)

local Ui = {}

local gui: ScreenGui? = nil

function Ui.root(): ScreenGui
	if gui then
		return gui
	end
	local g = Instance.new("ScreenGui")
	g.Name = "MoldUI"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
	return g
end

--- A manifest UI asset placed on screen.
function Ui.panel(id: string, pos: UDim2, size: UDim2, parent: Instance?): GuiObject
	local f = Assets.ui(id)
	f.Position = pos
	f.Size = size
	f.Parent = parent or Ui.root()
	return f
end

--- A full screen (store, inventory, hatch): drawn above the HUD, and opaque
--- while it is still a placeholder so HUD text does not bleed through. A real
--- asset from the friend keeps its own transparency.
local SCREEN_Z = 10

function Ui.screen(id: string, pos: UDim2, size: UDim2): GuiObject
	local f = Ui.panel(id, pos, size)
	f.ZIndex = SCREEN_Z
	if f:GetAttribute("IsPlaceholder") == true then
		f.BackgroundTransparency = 0
	end
	return f
end

function Ui.text(parent: Instance, name: string, text: string, pos: UDim2, size: UDim2): TextLabel
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("TextLabel") then
		existing.Text = text
		return existing
	end
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Position = pos
	t.Size = size
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = text
	t.Parent = parent
	return t
end

function Ui.button(
	parent: Instance,
	name: string,
	text: string,
	pos: UDim2,
	size: UDim2,
	onClick: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Position = pos
	b.Size = size
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
	b.BorderSizePixel = 0
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.AutoButtonColor = true
	b.Parent = parent
	b.Activated:Connect(onClick)
	return b
end

--- A bar (fill frame inside a background). Returns the fill to resize.
function Ui.bar(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3): Frame
	local bg = Instance.new("Frame")
	bg.Name = name
	bg.Position = pos
	bg.Size = size
	bg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	bg.BorderSizePixel = 0
	bg.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = bg
	return fill
end

--- A scrolling list that grows downwards.
function Ui.list(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Name = "List"
	s.Position = pos
	s.Size = size
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 6
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = s
	s.Parent = parent
	return s
end

function Ui.clearList(list: ScrollingFrame)
	for _, c in list:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end

function Ui.short(n: number): string
	local units = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while math.abs(n) >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	return (if i == 1 then string.format("%d", math.floor(n)) else string.format("%.1f", n))
		.. units[i]
end

return Ui
