--!strict
-- IndexUi (M5): the left side of the HUD and the Critter Index.
--   * Index (blue book) and Shop (red gift box): big square buttons stacked on
--     the left, like the reference. They shrink a little on small phone screens.
--   * Critter Index panel: every critter grouped by zone, a 3D picture of each
--     one you've caught, dark silhouettes with "???" for the rest, and
--     "Unlocked: X/25" at the top.
--   * The Shop is filled in M8. Until then its button says "Soon".
-- What you've caught comes from the server ("Discovered").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local CritterModels = require(ReplicatedStorage:WaitForChild("CritterModels"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))

local me = Players.LocalPlayer
local UI = Config.UI
local H = Config.Hud
local X = Config.Index
local label, button, corner, stroke = UiKit.label, UiKit.button, UiKit.corner, UiKit.stroke

local gui = Instance.new("ScreenGui")
gui.Name = "IndexGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 6
gui.Parent = me:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- Left side buttons
----------------------------------------------------------------------
local left = Instance.new("Frame")
left.Name = "LeftButtons"
left.AnchorPoint = Vector2.new(0, 0.5)
left.Position = UDim2.new(0, 14, 0.42, 0)
left.Size = UDim2.fromOffset(H.ButtonSize, H.ButtonSize * 2 + 18)
left.BackgroundTransparency = 1
left.Parent = gui
local leftLayout = Instance.new("UIListLayout")
leftLayout.Padding = UDim.new(0, 12)
leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
leftLayout.Parent = left
local leftScale = Instance.new("UIScale")
leftScale.Parent = left

-- shrink on short (phone) screens so the buttons never cover the Crank Power and money
local function fitScreen()
	local cam = Workspace.CurrentCamera
	local h = if cam then cam.ViewportSize.Y else 800
	leftScale.Scale = math.clamp(h / H.SmallScreenHeight, H.MinButtonScale, 1)
end
fitScreen()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScreen)
end

local function sideButton(name: string, text: string, top: Color3, bottom: Color3, order: number, radius: number): (TextButton, Frame)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = UDim2.fromOffset(H.ButtonSize, H.ButtonSize + 6)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Text = ""
	b.LayoutOrder = order
	b.Parent = left
	corner(b, radius)
	stroke(b, 4).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = b
	local icon = Instance.new("Frame")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromOffset(56, 54)
	icon.Position = UDim2.new(0.5, -28, 0, 5)
	icon.Parent = b
	local t = label(b, text, Color3.new(1, 1, 1), UDim2.new(1, -8, 0, 24), UDim2.new(0, 4, 1, -29), 2.5)
	t.Name = "Label"
	return b, icon
end

local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, radius: number, outline: number?, rot: number?): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Parent = parent
	corner(f, radius)
	if outline and outline > 0 then
		stroke(f, outline)
	end
	return f
end

-- Index: a blue book with white pages and a gold star on the cover
local indexButton, bookIcon = sideButton("IndexButton", "Index", Color3.fromRGB(160, 225, 255), Color3.fromRGB(70, 155, 245), 1, 18)
box(bookIcon, 12, 6, 38, 46, Color3.fromRGB(250, 248, 240), 5, 2.5) -- pages, peeking out on the right
box(bookIcon, 7, 3, 38, 46, Color3.fromRGB(45, 95, 225), 6, 3) -- cover
box(bookIcon, 7, 3, 9, 46, Color3.fromRGB(30, 65, 175), 4, 0) -- spine
local star = label(bookIcon, "*", Color3.fromRGB(255, 215, 60), UDim2.fromOffset(26, 30), UDim2.fromOffset(16, 12), 2.5)
star.ZIndex = 2

-- Shop: a red gift box with a yellow ribbon and bow
local shopButton, giftIcon = sideButton("ShopButton", "Shop", Color3.fromRGB(255, 175, 185), Color3.fromRGB(240, 85, 120), 2, 14)
box(giftIcon, 9, 22, 38, 30, Color3.fromRGB(235, 50, 60), 5, 3) -- box
box(giftIcon, 6, 14, 44, 11, Color3.fromRGB(255, 80, 85), 4, 3) -- lid
box(giftIcon, 24, 14, 8, 38, Color3.fromRGB(255, 215, 60), 2, 0) -- ribbon down
box(giftIcon, 13, 4, 14, 11, Color3.fromRGB(255, 215, 60), 5, 2.5, -20) -- bow loops
box(giftIcon, 29, 4, 14, 11, Color3.fromRGB(255, 215, 60), 5, 2.5, 20)
if not H.ShopOpen then
	local soon = label(shopButton, "Soon", Color3.new(1, 1, 1), UDim2.fromOffset(48, 20), UDim2.new(1, -38, 0, -8), 2)
	soon.BackgroundTransparency = 0
	soon.BackgroundColor3 = Color3.fromRGB(255, 160, 40)
	soon.Rotation = 12
	soon.ZIndex = 3
	corner(soon, 8)
end

----------------------------------------------------------------------
-- Critter Index panel
----------------------------------------------------------------------
local HEADER = 64
local panel, _header, close = UiKit.panel(gui, "CritterIndex", "Critter Index", HEADER, Vector2.new(680, 600))

local unlocked = label(panel, "Unlocked: 0/" .. #Config.Critters, Color3.fromRGB(255, 215, 80), UDim2.new(1, -28, 0, 30), UDim2.fromOffset(14, HEADER + 8), 3)
unlocked.ZIndex = 11

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 12, 0, HEADER + 46)
list.Size = UDim2.new(1, -24, 1, -(HEADER + 56))
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = 11
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 12)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

type Card = { def: any, vp: ViewportFrame, name: TextLabel, income: TextLabel, tag: TextLabel, frame: Frame }
local cards: { Card } = {}
local bandCounts: { [number]: TextLabel } = {}
local built = false

local function discovered(): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for id in string.gmatch((me:GetAttribute("Discovered") :: string?) or "", "[^,]+") do
		set[id] = true
	end
	return set
end

local function critterPicture(parent: Instance, def: any): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.new(1, -12, 1, -56)
	vp.Position = UDim2.fromOffset(6, 6)
	vp.BackgroundColor3 = Color3.fromRGB(215, 240, 255)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.Ambient = Color3.fromRGB(190, 190, 195)
	vp.ZIndex = 13
	vp.Parent = parent
	corner(vp, 12)
	local m = CritterModels.build(def, nil)
	CritterModels.place(m, CFrame.Angles(0, math.rad(200), 0))
	m.Parent = vp
	local cf, size = m:GetBoundingBox()
	local reach = math.max(size.X, size.Y, size.Z)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	local look = cf.Position
	-- critters face -Z; turned 200 degrees they look back at this camera (a 3/4 view)
	cam.CFrame = CFrame.lookAt(look + Vector3.new(reach * 0.5, reach * 0.5, reach * 1.6), look)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

local function buildIndex()
	built = true
	for band, bandDef in Config.Bands do
		local critters = GameMath.bandCritters(Config, band)
		if #critters > 0 then
			local section = Instance.new("Frame")
			section.Name = bandDef.Name
			section.BackgroundTransparency = 1
			section.Size = UDim2.new(1, -8, 0, 0)
			section.AutomaticSize = Enum.AutomaticSize.Y
			section.LayoutOrder = band
			section.ZIndex = 11
			section.Parent = list
			local sectionLayout = Instance.new("UIListLayout")
			sectionLayout.Padding = UDim.new(0, 8)
			sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
			sectionLayout.Parent = section

			-- zone header
			local look = GameMath.castleLook(Config, band)
			local head = Instance.new("Frame")
			head.LayoutOrder = 1
			head.Size = UDim2.new(1, 0, 0, 40)
			head.BackgroundColor3 = look.Trim
			head.ZIndex = 12
			head.Parent = section
			corner(head, 10 + (band % 3) * 2)
			stroke(head, 3)
			local title = label(head, bandDef.Name, Color3.new(1, 1, 1), UDim2.new(0.6, 0, 1, -10), UDim2.fromOffset(12, 5), 3)
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.ZIndex = 13
			local count = label(head, "0/" .. #critters, Color3.new(1, 1, 1), UDim2.new(0.3, 0, 1, -12), UDim2.new(0.7, -12, 0, 6), 3)
			count.TextXAlignment = Enum.TextXAlignment.Right
			count.ZIndex = 13
			bandCounts[band] = count

			local grid = Instance.new("Frame")
			grid.BackgroundTransparency = 1
			grid.LayoutOrder = 2
			grid.Size = UDim2.new(1, 0, 0, 0)
			grid.AutomaticSize = Enum.AutomaticSize.Y
			grid.ZIndex = 11
			grid.Parent = section
			local gl = Instance.new("UIGridLayout")
			gl.CellSize = UDim2.new(1 / X.PerRow, -10, 0, X.CardHeight)
			gl.CellPadding = UDim2.fromOffset(10, 10)
			gl.SortOrder = Enum.SortOrder.LayoutOrder
			gl.Parent = grid

			for i, def in critters do
				local card = Instance.new("Frame")
				card.Name = def.Id
				card.LayoutOrder = i
				card.BackgroundColor3 = UI.Row
				card.ZIndex = 12
				card.Parent = grid
				corner(card, 14 + (i % 2) * 3)
				stroke(card, 3)
				local vp = critterPicture(card, def)
				local name = label(card, def.Name, Color3.new(1, 1, 1), UDim2.new(1, -10, 0, 22), UDim2.new(0, 5, 1, -50), 2.5)
				name.ZIndex = 13
				local income = label(card, "", Color3.fromRGB(110, 235, 80), UDim2.new(0.5, -6, 0, 20), UDim2.new(0, 5, 1, -25), 2)
				income.TextXAlignment = Enum.TextXAlignment.Left
				income.ZIndex = 13
				local tag = label(card, def.Rarity, Color3.new(1, 1, 1), UDim2.new(0.5, -6, 0, 20), UDim2.new(0.5, 1, 1, -25), 2)
				tag.BackgroundTransparency = 0
				tag.BackgroundColor3 = GameMath.rarityColor(Config, def.Rarity)
				tag.ZIndex = 13
				corner(tag, 6)
				table.insert(cards, { def = def, vp = vp, name = name, income = income, tag = tag, frame = card })
			end
		end
	end
end

local function refresh()
	local found = discovered()
	local total = 0
	local perBand: { [number]: number } = {}
	for _, def in Config.Critters do
		if found[def.Id] then
			total += 1
			perBand[def.Band] = (perBand[def.Band] or 0) + 1
		end
	end
	unlocked.Text = "Unlocked: " .. total .. "/" .. #Config.Critters
	if not built then
		return
	end
	for band, lbl in bandCounts do
		lbl.Text = (perBand[band] or 0) .. "/" .. #GameMath.bandCritters(Config, band)
	end
	for _, c in cards do
		local have = found[c.def.Id] == true
		-- caught: full colour. Not yet: a dark silhouette and "???"
		c.vp.ImageColor3 = if have then Color3.new(1, 1, 1) else X.Silhouette
		c.vp.BackgroundColor3 = if have then Color3.fromRGB(215, 240, 255) else Color3.fromRGB(175, 170, 195)
		c.name.Text = if have then c.def.Name else "???"
		c.income.Text = if have then Format.money(c.def.Income) .. "/s" else ""
		c.tag.Visible = have or X.ShowRarityOfMissing
	end
end

local function openIndex(on: boolean)
	if on and not built then
		buildIndex()
	end
	panel.Visible = on
	if on then
		refresh()
		UiKit.popIn(panel)
	end
end

----------------------------------------------------------------------
-- Shop (filled in M8)
----------------------------------------------------------------------
local shopPanel, _shopHeader, shopClose = UiKit.panel(gui, "Shop", "Shop", HEADER, Vector2.new(520, 300))
local soonText = label(shopPanel, "Coming soon!", Color3.fromRGB(255, 215, 80), UDim2.new(1, -40, 0, 54), UDim2.new(0, 20, 0, HEADER + 40), 3.5)
soonText.ZIndex = 11
local soonSub = label(shopPanel, "Boosts, skins and more are on the way.", Color3.new(1, 1, 1), UDim2.new(1, -40, 0, 30), UDim2.new(0, 20, 0, HEADER + 104), 2.5)
soonSub.ZIndex = 11

local function openShop(on: boolean)
	shopPanel.Visible = on
	if on then
		UiKit.popIn(shopPanel)
	end
end

----------------------------------------------------------------------
-- Buttons
----------------------------------------------------------------------
local canPress = UiKit.cooldown()
indexButton.Activated:Connect(function()
	if canPress() then
		openShop(false)
		openIndex(not panel.Visible)
	end
end)
close.Activated:Connect(function()
	openIndex(false)
end)
shopButton.Activated:Connect(function()
	if canPress() then
		openIndex(false)
		openShop(not shopPanel.Visible)
	end
end)
shopClose.Activated:Connect(function()
	openShop(false)
end)

me:GetAttributeChangedSignal("Discovered"):Connect(function()
	if panel.Visible then
		refresh()
	end
end)
refresh()
