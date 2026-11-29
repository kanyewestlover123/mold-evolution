--!strict
-- ShopUi (M4): the Ball Shop panel and the "you can afford it" toasts.
--   * Ball Shop panel (from the Ball Shop stall or the pedestal on your plot):
--     one card per wrecking ball with its name, rarity, tier, luck, size and an
--     Equip or price button. Any ball you can afford can be bought.
--   * "NEW BALL UNLOCKED!" at the top when you can afford the next ball
--   * "NEW EQUIPMENT!" with an Upgrade button when you can afford the next crank station
--   * hides the shop and UPGRADE prompts on other players' plots
-- The server decides every purchase; buttons only ask.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local BallModels = require(ReplicatedStorage:WaitForChild("BallModels"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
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
-- Ball Shop panel
----------------------------------------------------------------------
local HEADER = 64
local panel, _header, close = UiKit.panel(gui, "BallShop", "Ball Shop", HEADER, Vector2.new(640, 600))

local sub = label(panel, "Better balls = more luck = rarer critters!", Color3.fromRGB(255, 215, 80), UDim2.new(1, -28, 0, 26), UDim2.fromOffset(14, HEADER + 8), 2.5)
sub.ZIndex = 11

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 12, 0, HEADER + 42)
list.Size = UDim2.new(1, -24, 1, -(HEADER + 54))
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = 11
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local cards: { [number]: { button: TextButton, card: Frame } } = {}

local function ballIcon(parent: Instance, index: number)
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromOffset(84, 84)
	vp.Position = UDim2.fromOffset(10, 8)
	vp.BackgroundColor3 = Color3.fromRGB(200, 235, 255)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.Ambient = Color3.fromRGB(190, 190, 195)
	vp.ZIndex = 12
	vp.Parent = parent
	UiKit.corner(vp, 14)
	UiKit.stroke(vp, 3)
	local m = BallModels.build(Config, index)
	BallModels.place(m, CFrame.new() * CFrame.Angles(math.rad(-15), math.rad(30), 0))
	m.Parent = vp
	local d = m:GetAttribute("Diameter") :: number
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(Vector3.new(0, d * 0.35, d * 1.85), Vector3.new(0, d * 0.05, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
end

local function refreshButtons()
	local mine = owned()
	local eq = equipped()
	local cash = money()
	for i, c in cards do
		local def = Config.WreckingBalls[i]
		local b = c.button
		if i == eq then
			b.BackgroundColor3 = Color3.fromRGB(150, 150, 165)
			UiKit.setButtonText(b, "Equipped")
		elseif mine[i] then
			b.BackgroundColor3 = UI.Blue
			UiKit.setButtonText(b, "Equip")
		elseif cash >= def.Price then
			b.BackgroundColor3 = UI.Green
			UiKit.setButtonText(b, Format.money(def.Price))
		else
			b.BackgroundColor3 = Color3.fromRGB(120, 115, 135)
			UiKit.setButtonText(b, Format.money(def.Price))
		end
	end
end

local function buildCards()
	for i, def in Config.WreckingBalls do
		local card = Instance.new("Frame")
		card.Name = "Card" .. i
		card.LayoutOrder = i
		card.Size = UDim2.new(1, -10, 0, 100)
		card.BackgroundColor3 = UI.Row
		card.ZIndex = 11
		card.Parent = list
		UiKit.corner(card, 14 + (i % 3) * 3)
		local rarityColor = GameMath.rarityColor(Config, def.Rarity or "Common")
		UiKit.stroke(card, 3, rarityColor)

		ballIcon(card, i)

		local name = label(card, def.Name, Color3.new(1, 1, 1), UDim2.new(0.62, -110, 0, 32), UDim2.fromOffset(104, 8), 2.5)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.ZIndex = 12

		-- rarity pill + tier
		local pill = Instance.new("Frame")
		pill.BackgroundColor3 = rarityColor
		pill.Position = UDim2.fromOffset(104, 44)
		pill.Size = UDim2.fromOffset(96, 22)
		pill.ZIndex = 12
		pill.Parent = card
		UiKit.corner(pill, 11)
		UiKit.stroke(pill, 2)
		local pt = label(pill, def.Rarity or "Common", Color3.new(1, 1, 1), UDim2.new(1, -8, 1, -4), UDim2.fromOffset(4, 2), 2)
		pt.ZIndex = 13
		local tier = label(card, "Tier " .. i, Color3.fromRGB(255, 225, 120), UDim2.fromOffset(70, 20), UDim2.fromOffset(208, 45), 2)
		tier.TextXAlignment = Enum.TextXAlignment.Left
		tier.ZIndex = 12

		local stats = label(card, "Luck x" .. tostring(def.Luck) .. "   Size x" .. tostring(def.Size), Color3.fromRGB(120, 235, 90), UDim2.new(0.62, -110, 0, 22), UDim2.fromOffset(104, 70), 2)
		stats.TextXAlignment = Enum.TextXAlignment.Left
		stats.ZIndex = 12

		local b = button(card, "", UI.Green, UDim2.new(0.34, -14, 0, 60), UDim2.new(0.66, 0, 0, 20), 14)
		b.ZIndex = 12;
		(b:FindFirstChild("Label") :: TextLabel).ZIndex = 13
		b.Activated:Connect(function()
			if not canPress() then
				return
			end
			if owned()[i] then
				if i ~= equipped() then
					gameRemote:FireServer("EquipBall", i)
				end
			else
				gameRemote:FireServer("BuyBall", i)
			end
		end)
		cards[i] = { button = b, card = card }
	end
	refreshButtons()
end
buildCards()

local function openPanel(on: boolean)
	panel.Visible = on
	if on then
		refreshButtons()
		UiKit.popIn(panel)
	end
end
close.Activated:Connect(function()
	openPanel(false)
end)

for _, attr in { "Money", "OwnedBalls", "BallIndex" } do
	me:GetAttributeChangedSignal(attr):Connect(function()
		if panel.Visible then
			refreshButtons()
		end
	end)
end

----------------------------------------------------------------------
-- Prompts: the Ball Shop opens the panel; prompts on other players' plots are hidden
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
		if panel.Visible then
			local plotId = me:GetAttribute("PlotId")
			local plot = plotId and plotsFolder:FindFirstChild("Plot" .. tostring(plotId))
			local stall = plot and plot:FindFirstChild("BallShop")
			local char = me.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if stall and stall:IsA("Model") and root and root:IsA("BasePart") then
				if (stall:GetPivot().Position - root.Position).Magnitude > 40 then
					openPanel(false)
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Toasts at the top: NEW BALL UNLOCKED! / NEW EQUIPMENT!
----------------------------------------------------------------------
local toast = Instance.new("Frame")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, -140)
toast.Size = UDim2.new(0.64, 0, 0, 104)
toast.BackgroundColor3 = Color3.new(1, 1, 1)
toast.ZIndex = 30
toast.Parent = gui
UiKit.corner(toast, 20)
UiKit.stroke(toast, 4)
local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(520, 104)
toastLimit.Parent = toast
local toastGrad = Instance.new("UIGradient")
toastGrad.Rotation = 90
toastGrad.Parent = toast
local toastTitle = label(toast, "", Color3.fromRGB(255, 230, 70), UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 8), 3.5)
toastTitle.ZIndex = 31
local toastSub = label(toast, "", Color3.new(1, 1, 1), UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 50), 2.5)
toastSub.ZIndex = 31
local toastButton = button(toast, "Upgrade", UI.Green, UDim2.fromOffset(150, 56), UDim2.new(1, -164, 0, 24), 14)
toastButton.ZIndex = 32;
(toastButton:FindFirstChild("Label") :: TextLabel).ZIndex = 33
toastButton.Visible = false

type Toast = { title: string, sub: string, color: Color3, upgrade: boolean }
local toastQueue: { Toast } = {}
local toasting = false
local toastCancel = false

local function runToasts()
	if toasting then
		return
	end
	toasting = true
	while #toastQueue > 0 do
		local t = table.remove(toastQueue, 1) :: Toast
		toastTitle.Text = t.title
		toastSub.Text = t.sub
		toastGrad.Color = ColorSequence.new(t.color:Lerp(Color3.new(1, 1, 1), 0.25), t.color)
		toastButton.Visible = t.upgrade
		local textWidth = if t.upgrade then UDim2.new(1, -184, 0, 40) else UDim2.new(1, -24, 0, 40)
		toastTitle.Size = textWidth
		toastSub.Size = UDim2.new(textWidth.X.Scale, textWidth.X.Offset, 0, 28)
		toastCancel = false
		TweenService:Create(toast, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 64) }):Play()
		local started = os.clock()
		while os.clock() - started < Config.Shop.ToastSeconds and not toastCancel do
			task.wait(0.1)
		end
		TweenService:Create(toast, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -140) }):Play()
		task.wait(0.4)
	end
	toasting = false
end

local function pushToast(t: Toast)
	table.insert(toastQueue, t)
	task.spawn(runToasts)
end

toastButton.Activated:Connect(function()
	if canPress() then
		gameRemote:FireServer("BuyStation")
		toastCancel = true
	end
end)

local toastedBall = 0
local toastedStation = 0
local function checkToasts()
	if not me:GetAttribute("DataReady") or me:GetAttribute("OwnedBalls") == nil then
		return
	end
	local cash = money()
	local nb = GameMath.nextBall(Config, owned())
	if nb and nb ~= toastedBall and cash >= Config.WreckingBalls[nb].Price then
		toastedBall = nb
		local def = Config.WreckingBalls[nb]
		pushToast({
			title = "NEW BALL UNLOCKED!",
			sub = def.Name .. " (Luck x" .. tostring(def.Luck) .. ") at your Ball Shop",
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
local big = label(gui, "", Color3.fromRGB(255, 230, 70), UDim2.fromScale(0.8, 0.09), UDim2.fromScale(0.1, 0.22), 4)
big.ZIndex = 25
big.Visible = false
local bigToken = 0
local function bigWord(text: string, color: Color3)
	bigToken += 1
	local token = bigToken
	big.Text = text
	big.TextColor3 = color
	big.Visible = true
	UiKit.popIn(big, 0.5)
	task.delay(2, function()
		if bigToken == token then
			big.Visible = false
		end
	end)
end

local function burstAt(pos: Vector3, color: Color3)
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
		local def = Config.WreckingBalls[data]
		if def then
			bigWord(string.upper(def.Name) .. "!", GameMath.rarityColor(Config, def.Rarity or "Common"))
			refreshButtons()
		end
	elseif action == "StationUpgraded" then
		local def = Config.CrankStations[data]
		if def then
			bigWord(string.upper(def.Name) .. "!", def.Ring)
			local plotId = me:GetAttribute("PlotId")
			local plot = plotId and plotsFolder:FindFirstChild("Plot" .. tostring(plotId))
			local station = plot and plot:WaitForChild("CrankStation", 3)
			if station and station:IsA("Model") then
				burstAt(station:GetPivot().Position, def.Ring)
			end
		end
	end
end)
