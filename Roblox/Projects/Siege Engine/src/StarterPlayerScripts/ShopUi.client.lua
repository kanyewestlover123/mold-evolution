--!strict
-- ShopUi (M4): the Seed Shop panel (Ball Shop until S1) and the "you can afford it" toasts.
--   * Seed Shop panel (from the Seed Shop stall or the pedestal on your plot):
--     one card per seed with its model, name and an
--     Equip or price button. Any seed you can afford can be bought.
--   * "NEW SEED UNLOCKED!" at the top when you can afford the next seed
--   * "NEW EQUIPMENT!" with an Upgrade button when you can afford the next crank station
--   * hides the shop and UPGRADE prompts on other players' plots
-- The server decides every purchase; buttons only ask.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Popup = require(ReplicatedStorage:WaitForChild("PopupPresentation"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local SeedModels = require(ReplicatedStorage:WaitForChild("SeedModels"))
local View = require(ReplicatedStorage:WaitForChild("SeedShopPresentation"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath")) -- S23: odds browser
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent

local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local UI = Config.UI
local label, button = UiKit.label, UiKit.button

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 6
gui.Parent = me:WaitForChild("PlayerGui")

local canPress = UiKit.cooldown()

local function money(): number
	return (me:GetAttribute("Money") :: number?) or 0
end

local function owned(): { [number]: boolean }
	return GameMath.parseOwned(me:GetAttribute("OwnedBalls") :: string?)
end

local function equipped(): number
	return (me:GetAttribute("BallIndex") :: number?) or 1
end

----------------------------------------------------------------------
-- Seed Shop panel
----------------------------------------------------------------------
local A = Config.SeedShopArt
local HEADER = A.PanelHeader
local panel, _header, close = UiKit.panel(gui, "BallShop", "Seed Shop", HEADER, Vector2.new(A.PanelMaxWidth, A.PanelMaxHeight), UI.HeaderSeeds)
-- TFFA palette is scoped to the Seed Shop; shared UI keeps its existing theme.
-- S12: the shared Figma header; only the panel background is shop-specific.
panel.BackgroundColor3 = A.ShopBackground
local listTop = HEADER + 12
local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(12, listTop)
list.Size = UDim2.new(1, -24, 1, -listTop - 10)
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = A.ShopCard
list.AutomaticCanvasSize = Enum.AutomaticSize.X
list.ScrollingDirection = Enum.ScrollingDirection.X
list.CanvasSize = UDim2.new()
list.ZIndex = 11
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 12)
layout.FillDirection = Enum.FillDirection.Horizontal
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local cards: { [number]: any } = {}
local seedPreviews: {any} = {}

local function ballIcon(parent: Instance, index: number)
    -- S23: the trail preview, dots in the seed's Trail colour behind the seed (under the 3D view)
    local trail = Instance.new("Frame")
    trail.Name = "TrailPreview"
    trail.BackgroundTransparency = 1
    trail.Size = UDim2.new(1, -24, 1, -A.CardPreviewBottom)
    trail.Position = UDim2.fromOffset(12, A.CardPreviewTop)
    trail.ZIndex = 11
    trail.ClipsDescendants = true
    trail.Parent = parent
    local dots = {}
    local trailColor = Config.Seeds[index].Trail or Color3.new(1, 1, 1)
    for d = 1, A.TrailDots do
        local dot = Instance.new("Frame")
        dot.Name = "Dot"
        dot.AnchorPoint = Vector2.new(0.5, 0.5)
        dot.BackgroundColor3 = trailColor
        dot.BorderSizePixel = 0
        dot.ZIndex = 11
        dot.Parent = trail
        UiKit.corner(dot, 4)
        local ds = UiKit.stroke(dot, 2, A.ShopOutline)
        ds.Transparency = 0.4
        dots[d] = dot
    end
    local vp = Instance.new("ViewportFrame")
    vp.Size = UDim2.new(1, -24, 1, -A.CardPreviewBottom)
    vp.Position = UDim2.fromOffset(12, A.CardPreviewTop)
    vp.BackgroundTransparency = 1
    vp.LightColor = A.ShopText
    vp.Ambient = A.ShopCard
    vp.ZIndex = 12
    vp.Parent = parent
    UiKit.corner(vp, 8)
    local m = SeedModels.build(Config, index)
    SeedModels.place(m, CFrame.Angles(math.rad(-15), math.rad(115), 0))
    m.Parent = vp
    local d = m:GetAttribute("Diameter") :: number
    local cam = Instance.new("Camera")
    cam.FieldOfView = 40
    cam.CFrame = CFrame.lookAt(Vector3.new(0, d * 0.95, d * 2.6), Vector3.new(0, d * 0.18, 0)) -- S23: a bit from above, so seed tops show
    cam.Parent = vp
    vp.CurrentCamera = cam
    table.insert(seedPreviews,{model=m,diameter=d,index=index,dots=dots,trail=trail})
end

local nextSeed: number? = nil -- S23: the seed that glows and hops
local function refreshButtons()
    local mine, eq, cash = owned(), equipped(), money()
    nextSeed = GameMath.nextBall(Config, mine)
    for i, c in cards do
        local def = Config.Seeds[i]
        local state = View.state(Config, i, mine, eq, cash)
        -- S12: green price = buy, red price = not enough money, blue = equip, grey = equipped
        c.button.BackgroundColor3 = if state == "EQUIPPED" then A.ShopEquipped
            elseif state == "LOCKED" then A.ShopLocked
            elseif state == "OWNED" then A.ShopOwned else A.ShopBuy
        c.outline.Color = if state == "EQUIPPED" then A.ShopSelected else A.ShopOutline
        c.outline.Thickness = if state == "EQUIPPED" then 5 else 3.5
        UiKit.setButtonText(c.button, if state == "LOCKED" or state == "BUY!" then Format.money(def.Price)
            elseif state == "OWNED" then "EQUIP" else "EQUIPPED")
        if c.tag then c.tag.Visible = i == nextSeed end

    end
end

local openOdds: (number) -> () -- S23: set below (the odds browser)
local function buildCards()
    for _, old in cards do old.card:Destroy() end
    table.clear(cards)
    for i, def in Config.Seeds do
        local card = Instance.new("Frame")
        card.Name = "Seed" .. i
        card.LayoutOrder = i
        card.Size = UDim2.new(0, A.CardWidth, 1, -A.CardScrollInset)
        card.BackgroundColor3 = A.ShopCard
        card.ZIndex = 11
        card.Parent = list
        UiKit.corner(card, 16)
        UiKit.studs(card, 26, 0.35) -- flat stud card, no gradient
        local outline = UiKit.stroke(card, 3.5, A.ShopOutline)
        ballIcon(card, i)
        local name = label(card, def.Name, A.ShopText, UDim2.new(1, -24, 0, A.CardTitleHeight), UDim2.fromOffset(12, 10), 3)
        -- (no luck/odds line: Pre-S6 asked for a simple shop without stats)
        local nameStroke = name:FindFirstChildOfClass("UIStroke") :: UIStroke
        nameStroke.Color = A.ShopOutline
        name.TextXAlignment = Enum.TextXAlignment.Center
        name.ZIndex = 12
        local b = button(card, "", A.ShopBuy, UDim2.new(1, -24, 0, A.ActionHeight), UDim2.new(0, 12, 1, -A.CardActionInset), 7)
        b.AnchorPoint = Vector2.new(0, 1)
        b.ZIndex = 12
        b.Activated:Connect(function()
            if not canPress() then return end
            if owned()[i] then
                if i ~= equipped() then gameRemote:FireServer("EquipBall", i) end
            else
                gameRemote:FireServer("BuyBall", i)
            end
        end)
        -- S23: ODDS opens this seed's plant odds for every zone
        local odds = button(card, "ODDS", UI.Blue, UDim2.fromOffset(A.OddsButtonWidth, A.OddsButtonHeight), UDim2.new(1, -A.OddsButtonWidth - 8, 0, A.CardPreviewTop + 4), 7)
        odds.Name = "OddsButton"
        odds.ZIndex = 14
        odds.Activated:Connect(function()
            if canPress() then openOdds(i) end
        end)
        -- S23: the next seed to buy gets a NEXT! tag (and glows and hops, below)
        local tag = label(card, A.NextTag, A.NextGlow, UDim2.fromOffset(96, 30), UDim2.new(0, 10, 0, A.CardPreviewTop + 4), 3)
        tag.Name = "NextTag"
        tag.ZIndex = 14
        tag.Rotation = -8
        tag.Visible = false
        cards[i] = { button = b, card = card, outline = outline, tag = tag }
    end
    refreshButtons()
end
----------------------------------------------------------------------
-- S23: odds browser. One seed's plant odds in any of the 20 zones, from the same
-- maths as the server's roll (SeedShopPresentation.oddsRows). Plants you haven't
-- found show "???". No rarity words, just "1 in X".
----------------------------------------------------------------------
local odds = Instance.new("Frame")
odds.Name = "OddsBrowser"
odds.BackgroundColor3 = A.ShopBackground
odds.BorderSizePixel = 0
odds.Position = UDim2.fromOffset(0, listTop - 6)
odds.Size = UDim2.new(1, 0, 1, -(listTop - 6))
odds.ZIndex = 20
odds.Visible = false
odds.Parent = panel
UiKit.corner(odds, 16)
local oddsTitle = label(odds, "", A.ShopText, UDim2.new(1, -150, 0, 34), UDim2.fromOffset(14, 8), 3)
oddsTitle.Name = "OddsTitle"
oddsTitle.TextXAlignment = Enum.TextXAlignment.Left
oddsTitle.ZIndex = 21
local back = button(odds, "BACK", UI.Red, UDim2.fromOffset(110, 44), UDim2.new(1, -122, 0, 4), 7)
back.Name = "Back"
back.ZIndex = 22
local chips = Instance.new("ScrollingFrame")
chips.Name = "Zones"
chips.BackgroundTransparency = 1
chips.BorderSizePixel = 0
chips.Position = UDim2.fromOffset(10, 56)
chips.Size = UDim2.new(1, -20, 0, A.OddsChipHeight + 10)
chips.ScrollingDirection = Enum.ScrollingDirection.X
chips.AutomaticCanvasSize = Enum.AutomaticSize.X
chips.CanvasSize = UDim2.new()
chips.ScrollBarThickness = 4
chips.ZIndex = 21
chips.Parent = odds
local chipLayout = Instance.new("UIListLayout")
chipLayout.FillDirection = Enum.FillDirection.Horizontal
chipLayout.Padding = UDim.new(0, 8)
chipLayout.SortOrder = Enum.SortOrder.LayoutOrder
chipLayout.Parent = chips
local hint = label(odds, "Normal throw at the start of the zone  /  Perfect at its end", A.ShopText, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 66 + A.OddsChipHeight), 2)
hint.Name = "OddsHint"
hint.ZIndex = 21
local rowsFrame = Instance.new("ScrollingFrame")
rowsFrame.Name = "Rows"
rowsFrame.BackgroundTransparency = 1
rowsFrame.BorderSizePixel = 0
rowsFrame.Position = UDim2.fromOffset(10, 92 + A.OddsChipHeight)
rowsFrame.Size = UDim2.new(1, -20, 1, -(102 + A.OddsChipHeight))
rowsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
rowsFrame.CanvasSize = UDim2.new()
rowsFrame.ScrollBarThickness = 6
rowsFrame.ZIndex = 21
rowsFrame.Parent = odds
local rowLayout = Instance.new("UIListLayout")
rowLayout.Padding = UDim.new(0, 6)
rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
rowLayout.Parent = rowsFrame
local oddsSeed, oddsBand = 1, 1

local function foundPlants(): { [string]: boolean }
	local out = {}
	local folder = me:FindFirstChild("Index")
	if folder then
		for id, v in folder:GetAttributes() do
			if v == true then out[id] = true end
		end
	end
	return out
end

local function oneInText(n: number): string
	if n == math.huge then return "never" end
	return "1 in " .. Format.short(n)
end

local function showOddsRows()
	for _, c in rowsFrame:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local band = Config.Bands[oddsBand]
	local rows = View.oddsRows(Config, GameMath, LaunchMath, oddsSeed, oddsBand, foundPlants())
	for k, r in rows do
		local row = Instance.new("Frame")
		row.Name = "Row" .. k
		row.LayoutOrder = k
		row.Size = UDim2.new(1, -10, 0, A.OddsListRowHeight)
		row.BackgroundColor3 = if r.known then A.ShopCard else A.ShopEquipped
		row.ZIndex = 22
		row.Parent = rowsFrame
		UiKit.corner(row, 10)
		UiKit.stroke(row, 3, A.ShopOutline)
		local n = label(row, r.name, A.ShopText, UDim2.new(0.5, -12, 1, -10), UDim2.fromOffset(12, 5), 2.5)
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.ZIndex = 23
		local o = label(row, oneInText(r.oneIn), A.ShopBuy, UDim2.new(0.26, 0, 1, -12), UDim2.new(0.5, 0, 0, 6), 2.5)
		o.TextXAlignment = Enum.TextXAlignment.Right
		o.ZIndex = 23
		local b2 = label(row, oneInText(r.bestOneIn), A.NextGlow, UDim2.new(0.22, -12, 1, -16), UDim2.new(0.78, 0, 0, 8), 2)
		b2.TextXAlignment = Enum.TextXAlignment.Right
		b2.ZIndex = 23
	end
	oddsTitle.Text = Config.Seeds[oddsSeed].Name .. "  in  " .. GameMath.zoneTitle(Config, oddsBand)
	for _, c in chips:GetChildren() do
		if c:IsA("GuiButton") then
			local on = c:GetAttribute("Band") == oddsBand
			c.BackgroundColor3 = if on then A.ShopBuy else (c:GetAttribute("Color") :: Color3)
			local st = c:FindFirstChildOfClass("UIStroke")
			if st then st.Thickness = if on then 5 else 3 end
		end
	end
	if not band then return end
end

local function buildChips()
	for _, c in chips:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local mask = me:GetAttribute("ZonesFound") :: number?
	for b, def in Config.Bands do
		local known = b == 1 or LaunchMath.zoneFound(mask, b)
		local color = if known then def.Label else A.ShopLocked:Lerp(A.ShopEquipped, 0.6)
		local chip = button(chips, (if known then "" else "? ") .. (def.Emoji or "") .. " " .. b, color, UDim2.fromOffset(A.OddsChipWidth * 0.55, A.OddsChipHeight), nil, 7)
		chip.Name = "Zone" .. b
		chip.LayoutOrder = b
		chip.ZIndex = 22
		chip:SetAttribute("Band", b)
		chip:SetAttribute("Color", color)
		chip.Activated:Connect(function()
			oddsBand = b
			showOddsRows()
		end)
	end
end

openOdds = function(seed: number)
	oddsSeed = seed
	-- start on your furthest discovered zone
	local mask = me:GetAttribute("ZonesFound") :: number?
	oddsBand = 1
	for b = #Config.Bands, 1, -1 do
		if LaunchMath.zoneFound(mask, b) then oddsBand = b break end
	end
	buildChips()
	showOddsRows()
	odds.Visible = true
	UiKit.popIn(odds, 0.92)
	task.defer(pcall, function()
		local chip = chips:FindFirstChild("Zone" .. oddsBand)
		if chip and chip:IsA("GuiObject") then
			chips.CanvasPosition = Vector2.new(math.max(0, chip.AbsolutePosition.X - chips.AbsolutePosition.X + chips.CanvasPosition.X - 60), 0)
		end
	end)
end
back.Activated:Connect(function()
	odds.Visible = false
end)

buildCards()
RunService.RenderStepped:Connect(function()
 if not panel.Visible then return end
 -- S23: each seed has its own idle (Config.SeedShopArt.Idle), the next one hops higher
 -- and glows, and its trail streams out behind it
 local clock = os.clock() * A.IdleSpeed
 local pulse = 0.5 + 0.5 * math.sin(os.clock() * A.NextGlowPulse * math.pi)
 for _, preview in seedPreviews do
  if preview.model.Parent then
   local style = A.Idle[preview.index] or "Float"
   local lift, yaw, roll, flip = View.idle(style, clock, preview.index * 0.77)
   local isNext = preview.index == nextSeed
   if isNext then
    lift += math.abs(math.sin(clock * 3)) * A.NextHop
   end
   local d = preview.diameter
   SeedModels.place(preview.model, CFrame.new(0, lift * d, 0) * CFrame.Angles(math.rad(-15) + flip, yaw, roll))
   local size = preview.trail.AbsoluteSize
   for k, dot in preview.dots do
    local u, fade = View.trailDot(k, #preview.dots, os.clock(), A.TrailSpeed)
    local x = 0.5 - u * A.TrailLength
    local y = 0.5 + math.sin(u * math.pi * 0.9) * 0.12 + lift * 0.25
    dot.Position = UDim2.fromScale(x, y)
    local px = math.max(4, A.TrailSize * (1 - u * 0.6) * (if isNext then 1.15 else 1))
    dot.Size = UDim2.fromOffset(px, px)
    dot.BackgroundTransparency = fade
    dot.Visible = size.X > 0
   end
  end
 end
 for i, c in cards do
  if i == nextSeed then
   c.outline.Color = A.ShopOutline:Lerp(A.NextGlow, 0.55 + 0.45 * pulse)
   c.outline.Thickness = 4 + pulse * 3
   if c.tag then c.tag.Rotation = -8 + math.sin(os.clock() * 4) * 4 end
  end
 end
end)

local openedFromNav = false
local function openPanel(on: boolean)
	openedFromNav = false
	panel.Visible = on
	odds.Visible = false -- S23
	me:SetAttribute("ShopOpen",on)
	if on then
        me:SetAttribute("MenuRequested","Shop")
		refreshButtons()
		UiKit.popIn(panel)
		-- S23: start scrolled so the next seed (or the one you hold) is in view
		task.defer(pcall, function()
			local focus = cards[nextSeed or equipped()]
			if focus then
				local x = focus.card.AbsolutePosition.X - list.AbsolutePosition.X + list.CanvasPosition.X
				list.CanvasPosition = Vector2.new(math.max(0, x - 12), 0)
			end
		end)
	end
end
local nav = UiKit.button(gui,"Seed Shop",UI.Green,UDim2.fromOffset(Config.ProgressArt.NavWidth,Config.ProgressArt.NavHeight),UDim2.new(0,12,Config.ProgressArt.NavY,-Config.ProgressArt.NavHeight*1.5-Config.ProgressArt.NavGap))
nav.Name = "SeedShopButton"
UiKit.navigation(nav,1)
nav.Activated:Connect(function() openPanel(not panel.Visible); openedFromNav = panel.Visible end)
me:GetAttributeChangedSignal("MenuRequested"):Connect(function()
 if me:GetAttribute("MenuRequested") ~= "Shop" and panel.Visible then openPanel(false) end
end)
local function navVisibility()
 nav.Visible = me:GetAttribute("CameraBusy") ~= true and me:GetAttribute("ThrowPresentationBusy") ~= true and me:GetAttribute("Training") ~= true and me:GetAttribute("UiBusy") ~= true
end
for _, attr in {"CameraBusy","Training","ThrowPresentationBusy","UiBusy"} do me:GetAttributeChangedSignal(attr):Connect(navVisibility) end
navVisibility()
close.Activated:Connect(function()
	openPanel(false)
end)

for _, attr in { "Money", "OwnedBalls", "BallIndex", "NextSeed" } do
	me:GetAttributeChangedSignal(attr):Connect(function()
		if panel.Visible then
			refreshButtons()
		end
	end)
end

----------------------------------------------------------------------
-- Prompts: the Seed Shop opens the panel; prompts on other players' plots are hidden
----------------------------------------------------------------------
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == me and prompt.Name == "BallShopPrompt" then
		openPanel(true)
	end
end)

local function plotOfPrompt(prompt: Instance): Instance?
	local node = prompt.Parent
	while node and node ~= map do
		if node:GetAttribute("PlotId") ~= nil then
			return node
		end
		node = node.Parent
	end
	return nil
end

local OWNER_ONLY = { BallShopPrompt = true, UpgradePrompt = true }
local function gatePrompt(prompt: Instance)
	if prompt:IsA("ProximityPrompt") and OWNER_ONLY[prompt.Name] then
		local plot = plotOfPrompt(prompt)
		prompt.Enabled = plot ~= nil and plot:GetAttribute("OwnerUserId") == me.UserId
	end
end

local plotsFolder = map:WaitForChild("Plots")
local function gateAll()
	for _, d in plotsFolder:GetDescendants() do
		gatePrompt(d)
	end
end
plotsFolder.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		task.defer(gatePrompt, d)
	end
end)
for _, plot in plotsFolder:GetChildren() do
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(gateAll)
end
gateAll()

-- walking away closes the shop
task.spawn(function()
	while true do
		task.wait(0.5)
		if panel.Visible and not openedFromNav then
			local plotId = me:GetAttribute("PlotId")
			local plot = plotId and plotsFolder:FindFirstChild("Plot" .. tostring(plotId))
			local stall = plot and plot:FindFirstChild("BallShop")
			local char = me.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if stall and stall:IsA("Model") and root and root:IsA("BasePart") then
				if (stall:GetPivot().Position - root.Position).Magnitude > A.CloseDistance then
					openPanel(false)
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Toasts at the top: NEW SEED UNLOCKED! / NEW EQUIPMENT!
----------------------------------------------------------------------
type Toast = { title: string, sub: string, color: Color3, upgrade: boolean }
local function pushToast(t: Toast)
 Popup.Push({ title=t.title, sub=t.sub, color=t.color, key=if t.upgrade then "trainer-affordable" else "seed-affordable",
  priority=Config.PopupArt.HintPriority,
  action=if t.upgrade then function() if canPress() then gameRemote:FireServer("BuyStation") end end else nil })
end

local toastedBall = 0
local toastedStation = 0
local function checkToasts()
	if not me:GetAttribute("DataReady") or me:GetAttribute("OwnedBalls") == nil then
		return
	end
	local cash = money()
	local nb = GameMath.nextBall(Config, owned())
	if nb and nb ~= toastedBall and cash >= Config.Seeds[nb].Price then
		toastedBall = nb
		local def = Config.Seeds[nb]
		pushToast({
			title = "NEW SEED UNLOCKED!",
			sub = def.Name .. " (Luck x" .. tostring(def.Luck) .. ") at your Seed Shop",
			color = GameMath.rarityColor(Config, def.Rarity or "Common"),
			upgrade = false,
		})
	end
	local station = (me:GetAttribute("StationIndex") :: number?) or 1
	local ns = GameMath.nextStation(Config, station)
	if ns and ns ~= toastedStation and cash >= Config.CrankStations[ns].Price then
		toastedStation = ns
		local def = Config.CrankStations[ns]
		pushToast({
			title = "NEW EQUIPMENT!",
			sub = def.Name .. "  +" .. def.XpPerRep .. " XP / rep",
			color = Color3.fromRGB(255, 150, 40),
			upgrade = true,
		})
	end
end
for _, attr in { "Money", "OwnedBalls", "StationIndex", "DataReady" } do
	me:GetAttributeChangedSignal(attr):Connect(checkToasts)
end
checkToasts()

----------------------------------------------------------------------
-- Bought something: a big word in the middle, and a sparkle burst at the station
----------------------------------------------------------------------
local function bigWord(text: string, color: Color3)
 Popup.Push({title=text,color=color,priority=Config.PopupArt.NormalPriority})
end

local function burstAt(pos: Vector3, color: Color3)
	-- S13: ring, light pillar, cubes and confetti for a trainer upgrade
	Juice.ring(pos, color, 3, Config.MomentJuice.LevelUpRing)
	Juice.pillar(pos, color, Config.MomentJuice.LevelUpPillar, 3)
	Juice.cubes(pos + Vector3.new(0, 3, 0), { color, UI.Gold, Color3.new(1, 1, 1) }, 22, 24, 0.6)
	Juice.sparkles(pos + Vector3.new(0, 4, 0), color, 20, 8)
	Juice.confetti({ color, UI.Gold, Color3.new(1, 1, 1) }, Config.MomentJuice.BuyConfetti)
	do
		local speed = Config.Emotes.BuyPumpSpeed
		local char = game:GetService("Players").LocalPlayer.Character
		if char and speed > 0 then
			require(ReplicatedStorage:WaitForChild("ThrowAnimation")).Emote(char, "Pump", speed)
		end
	end
	do return end
	for i = 1, 18 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.8, 0.8, 0.8)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
		p.Color = if i % 2 == 0 then color else Color3.fromRGB(255, 230, 80)
		p.Material = Enum.Material.SmoothPlastic
		p.CanQuery = false
		p.CanTouch = false
		p.CanCollide = false
		p.CastShadow = false
		p.Parent = Workspace
		local a = math.random() * math.pi * 2
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 14, 30 + math.random() * 14, math.sin(a) * 14)
		task.delay(0.9, function()
			TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end)
		task.delay(1.4, function()
			p:Destroy()
		end)
	end
end

gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "BallBought" then
		local def = Config.Seeds[data]
		if def then
			-- S23: restyled toast: "NEW SEED!" with the seed's name under it
			Popup.Push({ title = "NEW SEED!", sub = def.Name, color = def.Color, style = "seed", priority = Config.PopupArt.RewardPriority })
			refreshButtons()
			local char = me.Character
			if char and Config.Emotes.BuyPumpSpeed > 0 then
				require(ReplicatedStorage:WaitForChild("ThrowAnimation")).Emote(char, "Pump", Config.Emotes.BuyPumpSpeed)
			end
			Juice.confetti({ UI.Green, UI.Gold, Color3.new(1, 1, 1) }, Config.MomentJuice.BuyConfetti)
			Juice.flash(Color3.new(1, 1, 1), 0.25, 0.25)
		end
	elseif action == "SeedEquipped" then
        local def = Config.Seeds[data]
        if def then
            bigWord(def.Name .. " equipped!", UI.Blue)
            refreshButtons()
        end
    elseif action == "SeedTooExpensive" and typeof(data) == "table" then
        -- CritterUi shows the server's Notice; the stand shows the missing amount.
        refreshButtons()
	elseif action == "StationUpgraded" then
		local def = Config.CrankStations[data]
		if def then
			Popup.Push({ title = "NEW TRAINER!", sub = def.Name, color = def.Ring, style = "trainer", priority = Config.PopupArt.NormalPriority }) -- S23
			local plotId = me:GetAttribute("PlotId")
			local plot = plotId and plotsFolder:FindFirstChild("Plot" .. tostring(plotId))
			local station = plot and plot:WaitForChild("CrankStation", 3)
			if station and station:IsA("Model") then
				burstAt(station:GetPivot().Position, def.Ring)
			end
		end
	end
end)
