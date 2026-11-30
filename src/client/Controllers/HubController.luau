--!strict
-- HubController: hub feedback that only this player sees.
--
-- * Mold ladder: a bouncing NEXT marker over the cheapest mold you do not own
--   yet (InventoryController marks owned / equipped on each price plate).
-- * Training: a pulsing ring on the pad you are training on, a pop when
--   training starts and stops, and a rising +N over your character for every
--   passive gain and every accepted bonus input.
-- Display only: every number here comes from the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Core.Economy)
local Net = require(Shared.Net)

local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)

local HubController = {}

local player = Players.LocalPlayer
local colors = Ui.colors

local function hubFolder(name: string): Instance?
	local world = workspace:WaitForChild("World", 30)
	local hub = world and world:WaitForChild("Hub", 30)
	return hub and hub:WaitForChild(name, 30)
end

local function root(): BasePart?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- A short rising number or word over the character.
local function floater(text: string, color: Color3, size: number, rise: number)
	local r = root()
	if not r then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Floater"
	gui.Size = UDim2.fromOffset(220, size + 10)
	gui.StudsOffset = Vector3.new((math.random() - 0.5) * 1.6, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = colors.ink
	label.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = label
	gui.Parent = r
	TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffset = gui.StudsOffset + Vector3.new(0, rise, 0) })
		:Play()
	TweenService:Create(
		label,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	task.delay(1, function()
		gui:Destroy()
	end)
end

---------------------------------------------------------------- training ---

local activeRing: Part? = nil

local function padByKey(key: string): BasePart?
	local training = hubFolder("Training")
	if not training then
		return nil
	end
	for _, d in training:GetChildren() do
		if d:IsA("BasePart") and d.Name == "TrainingPad" .. key then
			return d
		end
	end
	return nil
end

local function setActivePad(key: string?)
	if activeRing then
		activeRing:Destroy()
		activeRing = nil
	end
	if not key then
		return
	end
	local pad = padByKey(key)
	if not pad then
		return
	end
	local r = GameConfig.training.padRadius
	local ring = Instance.new("Part")
	ring.Name = "ActiveTrainingRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.06, r * 2 + 1.2, r * 2 + 1.2)
	ring.CFrame = CFrame.new(pad.Position + Vector3.new(0, pad.Size.X / 2 + 0.03, 0))
		* CFrame.Angles(0, 0, math.pi / 2)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Plastic
	ring.TopSurface = Enum.SurfaceType.Studs
	ring.Color = colors.green
	ring.Transparency = 0.5
	ring.Parent = workspace
	activeRing = ring
end

local function startTraining()
	local wasTraining = false
	local function refresh()
		local rate = player:GetAttribute("TrainingRate")
		local key = player:GetAttribute("TrainingPad")
		local training = typeof(rate) == "number" and typeof(key) == "string"
		if training and not wasTraining then
			floater("TRAINING!", colors.green, 30, 2.5)
		elseif not training and wasTraining then
			floater("STOPPED", colors.grey, 22, 1.5)
		end
		wasTraining = training
		setActivePad(if training then key :: string else nil)
	end
	player:GetAttributeChangedSignal("TrainingRate"):Connect(refresh)
	player:GetAttributeChangedSignal("TrainingPad"):Connect(refresh)
	refresh()

	local gain = Net.client("TrainingGain")
	if gain then
		gain.OnClientEvent:Connect(function(amount: number, bonus: boolean)
			if bonus then
				floater(`+{Ui.short(amount)}`, colors.yellow, 30, 3.5)
				if activeRing then
					activeRing.Transparency = 0.05
				end
			else
				floater(`+{Ui.short(amount)}`, colors.green, 24, 2.5)
			end
		end)
	end

	RunService.RenderStepped:Connect(function(dt)
		local ring = activeRing
		if ring then
			local pulse = 0.45 + 0.2 * math.sin(os.clock() * 5)
			ring.Transparency += (pulse - ring.Transparency) * math.min(dt * 8, 1)
		end
	end)
end

-------------------------------------------------------------- mold ladder ---

local function startLadder()
	local shop = hubFolder("MoldShop")
	if not shop then
		return
	end
	local stands: { [number]: Model } = {}
	for i, m in Balance.molds do
		local stand = shop:WaitForChild(m.id, 30)
		if stand and stand:IsA("Model") then
			stands[i] = stand
		end
	end

	-- One NEXT marker, moved to whichever mold is next.
	local marker = Instance.new("BillboardGui")
	marker.Name = "NextMold"
	marker.Size = UDim2.fromOffset(150, 66)
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.MaxDistance = 140
	local markerText = Instance.new("TextLabel")
	markerText.Size = UDim2.fromScale(1, 1)
	markerText.BackgroundTransparency = 1
	markerText.Font = Enum.Font.FredokaOne
	markerText.TextSize = 24
	markerText.TextStrokeTransparency = 0
	markerText.TextStrokeColor3 = colors.ink
	markerText.Parent = marker
	local markerHeight = 0
	marker.Parent = player:WaitForChild("PlayerGui")

	RunService.RenderStepped:Connect(function()
		if marker.Adornee then
			marker.StudsOffsetWorldSpace =
				Vector3.new(0, markerHeight + 0.6 * math.abs(math.sin(os.clock() * 3)), 0)
		end
	end)

	ClientState.onChange(function(s)
		local owned: { [string]: boolean } = {}
		for _, id in s.ownedMolds do
			owned[id] = true
		end
		local nextIndex: number? = nil
		for i, m in Balance.molds do
			if not owned[m.id] then
				nextIndex = i
				break
			end
		end
		local stand = nextIndex and stands[nextIndex]
		if not nextIndex or not stand or not stand.PrimaryPart then
			marker.Adornee = nil
			marker.Enabled = false
			return
		end
		local mold = Balance.molds[nextIndex]
		local price = Economy.moldPrice(mold.price, s.vip, Balance.params.vipMoldDiscount)
		local canBuy = s.coins >= price
		marker.Adornee = stand.PrimaryPart
		marker.Enabled = true
		markerHeight = stand.PrimaryPart.Size.Y / 2 + 3
		markerText.Text = if canBuy then "BUY NEXT!\n▼" else `NEXT · {Ui.short(price)}\n▼`
		markerText.TextColor3 = if canBuy then colors.green else colors.yellow
	end)
end

function HubController.start()
	task.spawn(startTraining)
	task.spawn(startLadder)
end

return HubController
