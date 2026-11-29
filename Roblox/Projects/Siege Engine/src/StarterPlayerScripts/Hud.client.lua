--!strict
-- Hud: the bits of screen UI M2 needs.
--   * money, bottom left, with a drawn cash-stack icon (so coin bundles show up)
--   * a floating "THROW" marker over the shared throw spot (was LAUNCH)
--   * M3: income per second ("+$5/s") above the money
--   * M4: Throw Power with a drawn crank icon, above that (pops when it goes up)
-- Animals is in CritterUi (M3).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local Hype = require(ReplicatedStorage:WaitForChild("Hype")) -- S16

local player = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])
local OUTLINE = Config.Colors.TextOutline

local gui = Instance.new("ScreenGui")
gui.Name = "HudGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- Money (bottom left)
----------------------------------------------------------------------
local money = Instance.new("Frame")
money.Name = "Money"
money.AnchorPoint = Vector2.new(0, 1)
money.Position = UDim2.new(0, 18, 1, -18)
money.Size = UDim2.fromOffset(220, 58)
money.BackgroundTransparency = 0
money.BackgroundColor3 = Config.UI.Row
money.Parent = gui
UiKit.corner(money, Config.UI.ButtonRadius)
UiKit.stroke(money, 3)
UiKit.bevel(money)
local moneyScale = Instance.new("UIScale")
moneyScale.Parent = money

-- cash stack icon: three green bills
local icon = Instance.new("Frame")
icon.Name = "Icon"
icon.BackgroundTransparency = 1
icon.Size = UDim2.fromOffset(58, 58)
icon.Parent = money
for i = 0, 2 do
	local bill = Instance.new("Frame")
	bill.Size = UDim2.fromOffset(50, 22)
	bill.Position = UDim2.fromOffset(4 - i * 2, 30 - i * 11)
	bill.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(110, 210, 80) else Color3.fromRGB(90, 190, 65)
	bill.BorderSizePixel = 0
	bill.Parent = icon
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4 + i)
	c.Parent = bill
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = OUTLINE
	s.Parent = bill
	if i == 2 then
		local dollar = Instance.new("TextLabel")
		dollar.BackgroundTransparency = 1
		dollar.Size = UDim2.fromScale(1, 1)
		dollar.FontFace = FONT
		dollar.TextScaled = true
		dollar.Text = "$"
		dollar.TextColor3 = Color3.fromRGB(230, 255, 210)
		dollar.Parent = bill
	end
end

local amount = Instance.new("TextLabel")
amount.Name = "Amount"
amount.BackgroundTransparency = 1
amount.Position = UDim2.fromOffset(66, 6)
amount.Size = UDim2.new(1, -66, 1, -12)
amount.FontFace = FONT
amount.TextScaled = true
amount.TextXAlignment = Enum.TextXAlignment.Left
amount.TextColor3 = Config.UI.Green
amount.Text = "$0"
amount.Parent = money
local amountStroke = Instance.new("UIStroke")
amountStroke.Thickness = 3
amountStroke.Color = OUTLINE
amountStroke.Parent = amount

-- M3: income per second, just above the money
local income = Instance.new("TextLabel")
income.Name = "Income"
income.BackgroundTransparency = 1
income.AnchorPoint = Vector2.new(0, 1)
income.Position = UDim2.new(0, 84, 1, -76)
income.Size = UDim2.fromOffset(150, 26)
income.FontFace = FONT
income.TextScaled = true
income.TextXAlignment = Enum.TextXAlignment.Left
income.TextColor3 = Color3.new(1, 1, 1)
income.Text = ""
income.Parent = gui
local incomeStroke = Instance.new("UIStroke")
incomeStroke.Thickness = 2.5
incomeStroke.Color = OUTLINE
incomeStroke.Parent = income
local incomeScale = Instance.new("UIScale")
incomeScale.Parent = income
local shownIncome = -1
local function refreshIncome()
	local perSecond = (player:GetAttribute("Income") :: number?) or 0
	local function fmt(v: number): string
		return if v > 0 then "+" .. Format.money(math.floor(v + 0.5)) .. "/s" else ""
	end
	-- S23: a bigger income counts up and the line pops (ticks that don't change it do nothing)
	if shownIncome > 0 and perSecond > shownIncome * 1.001 then
		Hype.countUp(income, shownIncome, perSecond, Config.HudArt.IncomeCountSeconds, fmt)
		incomeScale.Scale = Config.HudArt.IncomeUpPunch
		TweenService:Create(incomeScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif perSecond ~= shownIncome then
		income.Text = fmt(perSecond)
	end
	shownIncome = perSecond
end
player:GetAttributeChangedSignal("Income"):Connect(refreshIncome)
refreshIncome()

local shown = -1
local rollingUntil = 0 -- S16: while the number rolls up, income ticks don't overwrite it
local HA = Config.HudArt
local displayMoney = -1 -- S23: what the counter shows; it rolls toward the real money
local function refreshMoney()
	local value = (player:GetAttribute("Money") :: number?) or 0
	if displayMoney < 0 then
		displayMoney = value
		amount.Text = Format.money(value)
	end
	-- S23: spending: a red "-$500" floats off and the counter rolls down
	if shown >= 0 and value < shown then
		local spent = shown - value
		pcall(function()
			local at = amount.AbsolutePosition + Vector2.new(amount.AbsoluteSize.X * 0.5, -8) + game:GetService("GuiService"):GetGuiInset()
			Juice.floatText("-" .. Format.money(spent), HA.SpendColor, at)
			Juice.wobble(money)
		end)
	end
	-- pop on bigger gains, not on every second of income
	local perSecond = (player:GetAttribute("Income") :: number?) or 0
	if shown >= 0 and value - shown > perSecond * 1.5 then
		local gain = value - shown
		local before = shown
		-- S16: cash bits burst from the middle of the screen and fly into the money,
		-- which then rolls up to the new total and bounces
		local H = Config.Hype
		local center = gui.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset()
		local bits = math.clamp(H.CoinsPer + math.floor(math.log10(math.max(1, gain)) * 2), 1, H.CoinMax)
		rollingUntil = os.clock() + H.CoinOut + H.CoinIn + 0.7
		amount.Text = Format.money(before)
		Hype.coinsTo(center, money, bits, Config.UI.StatMoney, function()
			moneyScale.Scale = Config.MomentJuice.MoneyPunch
			TweenService:Create(moneyScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			Hype.countUp(amount, before, value, 0.6, function(v: number): string
				return Format.money(math.floor(v))
			end)
			task.delay(0.65, function()
				rollingUntil = 0
				displayMoney = (player:GetAttribute("Money") :: number?) or 0
				amount.Text = Format.money(displayMoney)
			end)
			-- S13: the gain floats up from the money number
			if gain >= Config.MomentJuice.MoneyFloatMin then
				pcall(function()
					local at = amount.AbsolutePosition + Vector2.new(amount.AbsoluteSize.X * 0.5, -8) + game:GetService("GuiService"):GetGuiInset()
					Juice.floatText("+" .. Format.money(gain), Config.UI.StatMoney, at)
				end)
			end
		end)
	end
	shown = value
end
player:GetAttributeChangedSignal("Money"):Connect(refreshMoney)
-- S23: between big pops, the money rolls smoothly to each new value (income ticks too)
RunService.Heartbeat:Connect(function(dt: number)
	if os.clock() < rollingUntil or displayMoney < 0 then return end
	local target = (player:GetAttribute("Money") :: number?) or 0
	if displayMoney == target then return end
	local step = (target - displayMoney) * math.min(1, dt * HA.MoneyRollRate)
	displayMoney += step
	if math.abs(target - displayMoney) <= math.max(1, math.abs(target) * 1e-4) then displayMoney = target end
	amount.Text = Format.money(math.floor(displayMoney))
end)

----------------------------------------------------------------------
-- M4: Throw Power (above the money and income)
----------------------------------------------------------------------
local crank = Instance.new("Frame")
crank.Name = "CrankPower"
crank.AnchorPoint = Vector2.new(0, 1)
crank.Position = UDim2.new(0, 18, 1, -106)
crank.Size = UDim2.fromOffset(200, 48)
crank.BackgroundTransparency = 0
crank.BackgroundColor3 = Config.UI.Row
crank.Parent = gui
UiKit.corner(crank, Config.UI.ButtonRadius)
UiKit.stroke(crank, 3)
UiKit.bevel(crank)
local crankScale = Instance.new("UIScale")
crankScale.Parent = crank

-- A blocky acorn with a leaf replaces the old crank wheel.
local seedIcon = Instance.new("Frame")
seedIcon.Name = "ThrowPowerSeed"
seedIcon.Size = UDim2.fromOffset(28, 30)
seedIcon.Position = UDim2.fromOffset(12, 12)
seedIcon.Rotation = -18
seedIcon.BackgroundColor3 = Config.TrainerArt.SeedColors[1]
seedIcon.Parent = crank
UiKit.corner(seedIcon, 8)
UiKit.stroke(seedIcon, 3)
local cap = Instance.new("Frame")
cap.Size = UDim2.new(1, 6, 0, 10)
cap.Position = UDim2.fromOffset(-3, -3)
cap.BackgroundColor3 = Config.TrainerArt.Wood
cap.Parent = seedIcon
UiKit.corner(cap, 3)
UiKit.stroke(cap, 2)
local leaf = Instance.new("Frame")
leaf.Size = UDim2.fromOffset(12, 7)
leaf.Position = UDim2.fromOffset(16, -9)
leaf.Rotation = -25
leaf.BackgroundColor3 = Config.TrainerArt.Leaf
leaf.Parent = seedIcon
UiKit.corner(leaf, 3)
UiKit.stroke(leaf, 2)

local crankText = Instance.new("TextLabel")
crankText.BackgroundTransparency = 1
crankText.Position = UDim2.fromOffset(54, 6)
crankText.Size = UDim2.new(1, -54, 1, -12)
crankText.FontFace = FONT
crankText.TextScaled = true
crankText.TextXAlignment = Enum.TextXAlignment.Left
crankText.TextColor3 = Color3.fromRGB(255, 185, 60)
crankText.Text = tostring(Config.Crank.StartPower)
crankText.Parent = crank
local crankStroke = Instance.new("UIStroke")
crankStroke.Thickness = 3
crankStroke.Color = OUTLINE
crankStroke.Parent = crankText

local shownPower = -1
local function refreshCrank()
	local power = (player:GetAttribute("CrankPower") :: number?) or Config.Crank.StartPower
	crankText.Text = Format.short(power)
	if shownPower >= 0 and power > shownPower then
		crankScale.Scale = 1.25
		TweenService:Create(crankScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	shownPower = power
end
player:GetAttributeChangedSignal("CrankPower"):Connect(refreshCrank)
refreshCrank()
refreshMoney()

-- S12 (Figma "Stat"): no box behind money and power, just the icon and a big outlined number.
for _, box in { money, crank } do
	box.BackgroundTransparency = 1
	for _, c in box:GetChildren() do
		if c:IsA("UIStroke") or c.Name == "LowerEdge" or c.Name == "Gloss" then c:Destroy() end
	end
end
amount.TextColor3 = Config.UI.StatMoney
crankText.TextColor3 = Config.UI.StatPower
amountStroke.Thickness, crankStroke.Thickness = 3.5, 3.5

-- Clear the training controls and flight presentation on narrow screens.
local function refreshHudVisibility()
    local show = player:GetAttribute("Training") ~= true and player:GetAttribute("CameraBusy") ~= true and player:GetAttribute("ThrowPresentationBusy") ~= true
    money.Visible, crank.Visible, income.Visible = show, show, show
    local strip = money.Parent and money.Parent:FindFirstChild("ZoneStrip")
    if strip and strip:IsA("GuiObject") then strip.Visible = show end -- S23
end
for _, attr in { "Training", "CameraBusy", "ThrowPresentationBusy" } do
    player:GetAttributeChangedSignal(attr):Connect(refreshHudVisibility)
end
refreshHudVisibility()

-- Keep the native Backpack hotbar and phone movement controls unobstructed.
local H = Config.HotbarArt
local stats = Instance.new("Frame")
stats.Name = "Stats"
stats.BackgroundTransparency = 1
stats.Size = UDim2.fromOffset(220, 154)
stats.Parent = gui
local statsScale = Instance.new("UIScale")
statsScale.Parent = stats
money.Parent, income.Parent, crank.Parent = stats, stats, stats

-- S23: zone strip: "🌋 Zone 6/20" (your furthest discovered zone). Selim didn't
-- want a next-zone distance, so it's only the zone count.
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local zoneStrip = Instance.new("Frame")
zoneStrip.Name = "ZoneStrip"
zoneStrip.BackgroundTransparency = 1
zoneStrip.AnchorPoint = Vector2.new(0, 1)
zoneStrip.Size = UDim2.fromOffset(HA.ZoneWidth, HA.ZoneHeight)
zoneStrip.Parent = stats
local zoneLabel = UiKit.label(zoneStrip, "", Config.Colors.TextWhite, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), 3)
zoneLabel.Name = "ZoneText"
zoneLabel.TextXAlignment = Enum.TextXAlignment.Left
local zoneScale = Instance.new("UIScale")
zoneScale.Parent = zoneStrip
local shownZone = 0
local function refreshZone()
	local mask = player:GetAttribute("ZonesFound") :: number?
	local best = 1
	for b = #Config.Bands, 1, -1 do
		if LaunchMath.zoneFound(mask, b) then best = b break end
	end
	local bands = Config.Bands
	zoneLabel.Text = (bands[best].Emoji or "") .. " Zone " .. best .. "/" .. #bands
	if shownZone > 0 and best > shownZone then
		zoneScale.Scale = 1.3
		TweenService:Create(zoneScale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	shownZone = best
end
player:GetAttributeChangedSignal("ZonesFound"):Connect(refreshZone)
refreshZone()
money.Position = UDim2.new(0, 0, 1, 0)
income.Position = UDim2.new(0, 66, 1, -58)
crank.Position = UDim2.new(0, 0, 1, -88)
local function layoutStats()
 local size = gui.AbsoluteSize
 -- playtest 2026-11-18: the phone sizes only on touch screens, never on a PC window
 local touch = UiKit.touchScreen()
 local compact = Config.Inventory.HotbarTools and touch and size.X < H.CompactWidth
 local row = compact and size.Y < H.StatsRowBelow
 stats.AnchorPoint = Vector2.new(0, 1)
 stats.Size = UDim2.fromOffset(if row then H.StatsRowWidth else 220, if row then H.StatsRowHeight else 154)
 money.Position = UDim2.new(0, 0, 1, 0)
 crank.Position = UDim2.new(0, if row then money.Size.X.Offset + H.StatsRowGap else 0, 1, if row then 0 else -88)
 income.Position = UDim2.new(0, 66, 1, -58)
 if row then
  -- phone fix (2026-11-18): in the one-row layout "+$/s" used to sit on top of
  -- the zone line; it now goes on that line, just right of "Zone N/20"
  income.Position = UDim2.new(0, HA.ZoneWidth + H.StatsRowGap, 1, -(money.Size.Y.Offset + HA.ZoneGap + (HA.ZoneHeight - income.Size.Y.Offset) / 2))
 end
 stats.Position = UDim2.new(0, H.Margin, 1,
  -(if not Config.Inventory.HotbarTools then 18 elseif compact and size.Y < H.ShortHeight then H.ShortHudBottom elseif compact then H.HudBottom else H.DesktopHudBottom))
 zoneStrip.Position = UDim2.new(0, 0, 1, if row then -(money.Size.Y.Offset + HA.ZoneGap) else -(88 + crank.Size.Y.Offset + HA.ZoneGap))
 local scale = if compact then (if size.Y < H.ShortHeight then (if row then H.StatsShortRowScale else H.ShortScale) else H.CompactScale) else 1
 statsScale.Scale = math.min(scale, (size.X - H.Margin * 2) / stats.Size.X.Offset)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutStats)
layoutStats()

-- Read the server's Held record, never the optimistic local Tool selection.
-- The model must yield to the throw animation; this label confirms the equip on the pad.
local equipped = Instance.new("TextLabel")
equipped.Name = "EquippedPlant"
equipped.AnchorPoint = Vector2.new(0.5, 1)
equipped.Position = UDim2.new(0.5, 0, 1, -H.Bottom)
equipped.Size = UDim2.new(1, -H.Margin * 2, 0, H.StatusHeight)
equipped.BackgroundColor3 = Config.UI.Row
equipped.BackgroundTransparency = 1 -- S15: plain outlined words (TFFA), shown briefly after each equip
equipped.FontFace = FONT
equipped.TextColor3 = Config.Colors.TextWhite
equipped.TextScaled = true
equipped.Visible = false
equipped.Parent = gui
local statusLimit = Instance.new("UISizeConstraint")
statusLimit.MaxSize = Vector2.new(H.StatusWidth, H.StatusHeight)
statusLimit.Parent = equipped
local textStroke = Instance.new("UIStroke")
textStroke.Color, textStroke.Thickness = OUTLINE, 3
textStroke.Parent = equipped
local function layoutStatus()
 local short = gui.AbsoluteSize.Y < H.ShortHeight and UiKit.touchScreen()
 equipped.Position = UDim2.new(0.5, 0, 1, -(if short then H.ShortStatusBottom else H.Bottom))
 equipped.Size = UDim2.new(if short then H.ShortStatusWidth else 1, if short then 0 else -H.Margin * 2, 0, H.StatusHeight)
 if short then
  -- phone fix: never wider than the gap between the money lines on the left and the same space on the right
  local width = gui.AbsoluteSize.X
  local statsRight = H.Margin + stats.Size.X.Offset * statsScale.Scale + H.ShortStatusGap
  equipped.Size = UDim2.fromOffset(math.min(width * H.ShortStatusWidth, width - 2 * statsRight), H.StatusHeight)
 end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutStatus)
layoutStatus()
local lastEquippedName: string? = nil
local equippedUntil = 0
RunService.Heartbeat:Connect(function()
 local selected: Tool? = nil
 local records = player:FindFirstChild("Critters")
 if player.Character and records then
  for _, tool in player.Character:GetChildren() do
   if tool:IsA("Tool") and tool:GetAttribute("PlantTool") then
    local rec = records:FindFirstChild(tostring(tool:GetAttribute("PlantId")))
    if rec and rec:GetAttribute("State") == "Held" then selected = tool; break end
   end
  end
 end
 local name = if selected then selected.Name else nil
 if name ~= lastEquippedName then
  lastEquippedName = name
  equippedUntil = os.clock() + (Config.Inventory.EquippedNoticeSeconds or 2.2)
 end
 equipped.Visible = Config.Inventory.HotbarTools and selected ~= nil and money.Visible
  and os.clock() < equippedUntil
  and player:GetAttribute("UiBusy") ~= true and player:GetAttribute("ThrowPresentationBusy") ~= true
 if selected then
  equipped.Text = "Equipped: " .. selected.Name
 end
end)

----------------------------------------------------------------------
-- "THROW" marker over the shared throw spot
----------------------------------------------------------------------
local padMarker: BillboardGui? = nil

local function placePadMarker()
	if padMarker then
		padMarker:Destroy()
		padMarker = nil
	end
	local map = Workspace:WaitForChild("Map")
	local zone = map:WaitForChild("Launch"):WaitForChild("PadZone") :: BasePart

	local b = Instance.new("BillboardGui")
	b.Name = "LaunchMarker"
	b.Adornee = zone
	b.Size = UDim2.fromScale(8, 5.5) -- S15: was 12 x 6 (too loud)
	b.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	b.LightInfluence = 0
	b.MaxDistance = 600
	b.Parent = gui

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.55)
	label.FontFace = FONT
	label.TextScaled = true
	label.Text = "THROW"
	label.TextColor3 = Color3.fromRGB(255, 225, 60)
	label.Parent = b
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = OUTLINE
	s.Parent = label

	-- S15: a chunky yellow diamond (TFFA's floating marker) instead of a "V"
	local arrow = Instance.new("Frame")
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.74)
	arrow.Size = UDim2.fromScale(0.26, 0.4)
	arrow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	arrow.Rotation = 45
	arrow.BackgroundColor3 = Color3.fromRGB(255, 215, 40)
	arrow.Parent = b
	local ac = Instance.new("UICorner")
	ac.CornerRadius = UDim.new(0.18, 0)
	ac.Parent = arrow
	local s2 = Instance.new("UIStroke")
	s2.Thickness = 3
	s2.Color = OUTLINE
	s2.Parent = arrow

	-- gentle bob
	task.spawn(function()
		while b.Parent do
			b.StudsOffsetWorldSpace = Vector3.new(0, 9 + math.sin(os.clock() * 3) * 0.8, 0)
			-- hide it while you're standing on the pad
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local rel = zone.CFrame:PointToObjectSpace(root.Position)
				local half = zone.Size / 2
				b.Enabled = not (math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z)
			end
			task.wait(0.05)
		end
	end)
	padMarker = b
end

task.spawn(placePadMarker)

-- S10: arriving in your own garden (join / respawn): put the camera behind you,
-- looking out of your garden gate toward the hub, under your name sign.
player:GetAttributeChangedSignal("HomeArrival"):Connect(function()
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (cam and root) or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local back = root.CFrame * CFrame.new(0, 7, 15)
	cam.CFrame = CFrame.lookAt(back.Position, root.Position + Vector3.new(0, 2, 0))
end)
