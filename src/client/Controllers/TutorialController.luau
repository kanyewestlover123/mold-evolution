--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Config = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local TutorialController = {}

type Step = "train" | "trained" | "gate" | "fight" | "cash" | "shop" | "done"

function TutorialController.start()
	local player = Players.LocalPlayer
	local step: Step = "train"
	local zone = 1
	local stateReady = false
	local panel = Instance.new("Frame")
	panel.Name = "Tutorial"
	panel.BackgroundTransparency = 1
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 68)
	panel.Size = UDim2.fromOffset(430, 51)
	panel.Visible = false
	panel.Parent = Ui.root()
	local title = Ui.text(panel, "Direction", "", UDim2.new(), UDim2.fromOffset(383, 27), 23)
	title.TextColor3 = Ui.colors.yellow
	local detail =
		Ui.text(panel, "Instruction", "", UDim2.fromOffset(0, 25), UDim2.fromOffset(383, 23), 17)
	Ui.button(panel, "Skip", "×", UDim2.fromOffset(369, 5), UDim2.fromOffset(43, 37), function()
		step = "done"
	end, Ui.colors.well)

	local marker = Instance.new("BillboardGui")
	marker.Name = "TutorialArrow"
	marker.Size = UDim2.fromOffset(45, 50)
	marker.AlwaysOnTop = true
	marker.Enabled = false
	marker.Parent = player:WaitForChild("PlayerGui")
	local down = Ui.text(marker, "Arrow", "▼", UDim2.new(), UDim2.fromScale(1, 1), 39)
	down.TextColor3 = Ui.colors.yellow
	local edge =
		Ui.text(Ui.root(), "TutorialDirection", "▲", UDim2.new(), UDim2.fromOffset(52, 48), 38)
	edge.TextColor3 = Ui.colors.yellow
	edge.AnchorPoint = Vector2.new(0.5, 0.5)
	edge.Visible = false

	local function findLandmark(): BasePart?
		local world = workspace:FindFirstChild("World")
		local hub = world and world:FindFirstChild("Hub")
		local target: Instance? = nil
		if step == "train" or step == "trained" then
			local training = hub and hub:FindFirstChild("Training")
			target = training and training:FindFirstChild("TrainingPad1")
		elseif step == "gate" then
			local entry = hub and hub:FindFirstChild("hub_bread_box_entry")
			target = entry and entry:FindFirstChild("ZoneScreen")
		elseif step == "cash" then
			local arena = world and world:FindFirstChild(string.format("Zone%02d", zone))
			target = arena and arena:FindFirstChild("CashOut")
		elseif step == "shop" then
			local shop = hub and hub:FindFirstChild("MoldShop")
			local stand = shop and shop:FindFirstChild(Balance.molds[2].id)
			target = if stand and stand:IsA("Model") then stand.PrimaryPart else nil
		end
		return if target and target:IsA("BasePart") then target else nil
	end

	local copy: { [string]: { string } } = {
		train = { "TRAIN AT THE PETRI DISH", "Stand on the marked pad to gain strength." },
		trained = { "YOU'RE TRAINING", "Step off the pad when you're ready to fight." },
		gate = { "ENTER THE BREAD BOX", "Walk to the gate, then choose Enter Zone." },
		fight = { "INFECT EVERY ENEMY", "Keep enemies inside your ring. Dodge their bodies." },
		cash = { "TAKE YOUR COINS", "Step onto the gold Cash Out pad." },
		shop = { "UPGRADE YOUR MOLD", "Check the price and strength multiplier at the shop." },
	}

	ClientState.onChange(function(s)
		if not stateReady then
			stateReady = true
			if s.zonesCleared > 0 or s.rebirths > 0 then
				step = "done"
			elseif s.trainedIS > Config.player.startingTrained then
				step = "gate"
			end
		end
		if step == "train" and s.trainedIS > Config.player.startingTrained then
			step = if player:GetAttribute("TrainingPad") then "trained" else "gate"
		end
	end)
	player:GetAttributeChangedSignal("TrainingRate"):Connect(function()
		if step == "trained" and not player:GetAttribute("TrainingRate") then
			step = "gate"
		end
	end)
	local start = Net.client("FightStart")
	if start then
		start.OnClientEvent:Connect(function(payload)
			if step ~= "done" and step ~= "shop" then
				zone = payload.zone
				step = "fight"
			end
		end)
	end
	local event = Net.client("FightEvent")
	if event then
		event.OnClientEvent:Connect(function(kind)
			if step == "fight" and kind == "cleared" then
				step = "cash"
			elseif step == "cash" and kind == "banked" then
				step = "shop"
			end
		end)
	end
	local finish = Net.client("FightEnd")
	if finish then
		finish.OnClientEvent:Connect(function()
			if step == "fight" or step == "cash" then
				step = "gate"
			end
		end)
	end

	local current: BasePart? = nil
	local previous: Step? = nil
	local clock = 0
	RunService.RenderStepped:Connect(function(dt)
		if step == "done" then
			panel.Visible = false
			marker.Enabled = false
			edge.Visible = false
			return
		end
		clock += dt
		if previous ~= step then
			previous = step
			local words = copy[step]
			title.Text, detail.Text = words[1], words[2]
			current = nil
		end
		if not current or not current.Parent then
			current = findLandmark()
		end
		local target = current
		local root = player.Character and player.Character.PrimaryPart
		local camera = workspace.CurrentCamera
		local show = stateReady and not HudController.isScreenOpen()
		panel.Visible = show
		if
			step == "shop"
			and target
			and root
			and (root.Position - target.Position).Magnitude < 12
		then
			step = "done"
		end
		marker.Enabled = false
		edge.Visible = false
		if not (show and target and camera) then
			return
		end
		local lift = target.ExtentsSize.Y / 2 + 3.05 + math.sin(clock * 4) * 0.4
		local point, visible =
			camera:WorldToViewportPoint(target.Position + Vector3.new(0, lift, 0))
		if
			visible
			and point.X > camera.ViewportSize.X * 0.23
			and point.X < camera.ViewportSize.X * 0.77
		then
			marker.Adornee = target
			marker.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
			marker.Enabled = true
			return
		end
		local center = camera.ViewportSize / 2
		local delta = (Vector2.new(point.X, point.Y) - center) * (if point.Z < 0 then -1 else 1)
		local unit = if delta.Magnitude > 0.01 then delta.Unit else Vector2.new(0, 1)
		edge.Position = UDim2.fromScale(0.5 + unit.X * 0.24, 0.51 + unit.Y * 0.26)
		edge.Rotation = math.deg(math.atan2(unit.Y, unit.X)) + 90
		edge.Visible = true
	end)
end

return TutorialController
