--!strict
-- Hud: the bits of screen UI M2 needs.
--   * money, bottom left, with a drawn cash-stack icon (so coin bundles show up)
--   * a floating "LAUNCH" marker over the shared launch pad
--   * M3: income per second ("+$5/s") above the money
--   * M4: Crank Power with a drawn crank icon, above that (pops when it goes up)
--   * M5: the friend boost line under the money
-- The Index and Shop buttons are in IndexUi (M5). Animals is in CritterUi (M3).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))

local player = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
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
money.BackgroundTransparency = 1
money.Parent = gui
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
amount.TextColor3 = Color3.fromRGB(120, 255, 90)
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
local function refreshIncome()
	local perSecond = (player:GetAttribute("Income") :: number?) or 0
	income.Text = if perSecond > 0 then "+" .. Format.money(perSecond) .. "/s" else ""
end
player:GetAttributeChangedSignal("Income"):Connect(refreshIncome)
refreshIncome()

-- M5: friend boost, just under the money ("+10% per friend: +20%"), once a friend is in the server
local friends = Instance.new("TextLabel")
friends.Name = "FriendBoost"
friends.BackgroundTransparency = 1
friends.AnchorPoint = Vector2.new(0, 1)
friends.Position = UDim2.new(0, 84, 1, -2)
friends.Size = UDim2.fromOffset(190, 18)
friends.FontFace = FONT
friends.TextScaled = true
friends.TextXAlignment = Enum.TextXAlignment.Left
friends.TextColor3 = Color3.fromRGB(120, 210, 255)
friends.Text = ""
friends.Parent = gui
local friendsStroke = Instance.new("UIStroke")
friendsStroke.Thickness = 2
friendsStroke.Color = OUTLINE
friendsStroke.Parent = friends
local function refreshFriends()
	local boost = (player:GetAttribute("FriendBoost") :: number?) or 0
	local per = math.floor(Config.FriendBoost.PerFriend * 100 + 0.5)
	friends.Text = if boost > 0 then string.format("+%d%% per friend: +%d%%", per, math.floor(boost * 100 + 0.5)) else ""
end
player:GetAttributeChangedSignal("FriendBoost"):Connect(refreshFriends)
refreshFriends()

local shown = -1
local function refreshMoney()
	local value = (player:GetAttribute("Money") :: number?) or 0
	amount.Text = Format.money(value)
	-- pop on bigger gains, not on every second of income
	local perSecond = (player:GetAttribute("Income") :: number?) or 0
	if shown >= 0 and value - shown > perSecond * 1.5 then
		moneyScale.Scale = 1.18
		TweenService:Create(moneyScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	shown = value
end
player:GetAttributeChangedSignal("Money"):Connect(refreshMoney)

----------------------------------------------------------------------
-- M4: Crank Power (above the money and income)
----------------------------------------------------------------------
local crank = Instance.new("Frame")
crank.Name = "CrankPower"
crank.AnchorPoint = Vector2.new(0, 1)
crank.Position = UDim2.new(0, 18, 1, -106)
crank.Size = UDim2.fromOffset(200, 48)
crank.BackgroundTransparency = 1
crank.Parent = gui
local crankScale = Instance.new("UIScale")
crankScale.Parent = crank

-- crank icon: an orange wheel with a hub, two spokes and a handle sticking out
local wheel = Instance.new("Frame")
wheel.Size = UDim2.fromOffset(40, 40)
wheel.Position = UDim2.fromOffset(6, 4)
wheel.BackgroundColor3 = Color3.fromRGB(255, 160, 50)
wheel.Parent = crank
local wc = Instance.new("UICorner")
wc.CornerRadius = UDim.new(1, 0)
wc.Parent = wheel
local ws = Instance.new("UIStroke")
ws.Thickness = 3
ws.Color = OUTLINE
ws.Parent = wheel
for _, rot in { 0, 90 } do
	local spoke = Instance.new("Frame")
	spoke.AnchorPoint = Vector2.new(0.5, 0.5)
	spoke.Position = UDim2.fromScale(0.5, 0.5)
	spoke.Size = UDim2.new(0.8, 0, 0, 6)
	spoke.Rotation = rot + 45
	spoke.BackgroundColor3 = Color3.fromRGB(170, 95, 40)
	spoke.BorderSizePixel = 0
	spoke.Parent = wheel
end
local hub = Instance.new("Frame")
hub.AnchorPoint = Vector2.new(0.5, 0.5)
hub.Position = UDim2.fromScale(0.5, 0.5)
hub.Size = UDim2.fromOffset(14, 14)
hub.BackgroundColor3 = Color3.fromRGB(255, 215, 90)
hub.Parent = wheel
local hc = Instance.new("UICorner")
hc.CornerRadius = UDim.new(1, 0)
hc.Parent = hub
local hs = Instance.new("UIStroke")
hs.Thickness = 2
hs.Color = OUTLINE
hs.Parent = hub
local handle = Instance.new("Frame")
handle.Position = UDim2.fromOffset(32, -2)
handle.Size = UDim2.fromOffset(10, 16)
handle.BackgroundColor3 = Color3.fromRGB(255, 215, 90)
handle.Parent = wheel
local hdc = Instance.new("UICorner")
hdc.CornerRadius = UDim.new(0, 4)
hdc.Parent = handle
local hds = Instance.new("UIStroke")
hds.Thickness = 2
hds.Color = OUTLINE
hds.Parent = handle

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

----------------------------------------------------------------------
-- "LAUNCH" marker over the shared launch pad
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
	b.Size = UDim2.fromScale(12, 6)
	b.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	b.LightInfluence = 0
	b.MaxDistance = 600
	b.Parent = gui

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.55)
	label.FontFace = FONT
	label.TextScaled = true
	label.Text = "LAUNCH"
	label.TextColor3 = Color3.fromRGB(255, 225, 60)
	label.Parent = b
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = OUTLINE
	s.Parent = label

	local arrow = Instance.new("TextLabel")
	arrow.BackgroundTransparency = 1
	arrow.Position = UDim2.fromScale(0, 0.5)
	arrow.Size = UDim2.fromScale(1, 0.5)
	arrow.FontFace = FONT
	arrow.TextScaled = true
	arrow.Text = "V"
	arrow.TextColor3 = Color3.fromRGB(255, 225, 60)
	arrow.Parent = b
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
