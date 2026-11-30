--!strict
-- PortalController: the zone gate popup and the look of every zone screen.
--
-- The popup opens when the server offers a gate (PortalOffer) and closes on
-- its own once the player walks away from that gate. Zone screens are built
-- by WorldService and tagged "ZoneScreen"; here each player sees them locked
-- (red) until every enemy in the zone before is infected, then open (blue).
-- Display only: the server decides who may go through.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local PortalController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset

local OPEN_COLOR = Color3.fromHex("2FB2FF")
local LOCKED_COLOR = Color3.fromHex("FF4D4D")

--- How the player's strength compares with the recommendation, in words a
--- player can read at a glance ("10375%" is not one of them).
local function comparison(fraction: number): string
	if fraction >= 2 then
		local times = if fraction >= 10
			then string.format("%d", math.floor(fraction))
			else string.format("%.1f", math.floor(fraction * 10) / 10)
		return `You are {times} times stronger than recommended`
	end
	return `You have {math.round(fraction * 100)}% of the recommended strength`
end

-- Zone screens ---------------------------------------------------------------

local fightZone: number? = nil
local fightCleared = false

local function screenOpen(zone: number): boolean
	if zone == 1 then
		return true -- the hub gate is always open
	end
	return fightZone == zone - 1 and fightCleared
end

local function paintScreen(screen: Instance)
	if not screen:IsA("BasePart") then
		return
	end
	local zone = screen:GetAttribute("Zone")
	if typeof(zone) ~= "number" then
		return
	end
	local open = screenOpen(zone)
	screen.Color = if open then OPEN_COLOR else LOCKED_COLOR
	local gui = screen:FindFirstChild("ScreenGui")
	local status = gui and gui:FindFirstChild("Status")
	if status and status:IsA("TextLabel") then
		status.Text = if open then "Walk in to enter" else `Infect every enemy in Zone {zone - 1}`
		status.TextColor3 = if open then color.green else color.text
	end
end

local function paintAll()
	for _, screen in CollectionService:GetTagged("ZoneScreen") do
		paintScreen(screen)
	end
end

-- Gate popup -----------------------------------------------------------------

function PortalController.start()
	CollectionService:GetInstanceAddedSignal("ZoneScreen"):Connect(paintScreen)
	paintAll()

	local panel = Ui.screen("ui_portal_recommended", at(0.5, -240, 0.5, -148), size(480, 296))
	panel.Visible = false
	local title = Ui.text(panel, "Title", "", size(20, 12), size(396, 35), 27)
	local target = Ui.text(panel, "Recommended", "", size(22, 67), size(436, 27), 22)
	target.TextColor3 = color.yellow
	local current = Ui.text(panel, "Current", "", size(22, 98), size(436, 27), 24)
	local fill = Ui.bar(panel, "StrengthBar", size(24, 137), size(432, 32), color.orange)
	local percentage = Ui.text(panel, "Percentage", "", size(24, 134), size(432, 37), 18)
	local status = Ui.text(panel, "Status", "", size(21, 177), size(438, 30), 16)
	local zoneIndex: number? = nil
	local atRisk = 0
	local gatePosition: Vector3? = nil
	local guide: Highlight? = nil

	local enter: TextButton
	local alternative: TextButton

	local function render()
		local state = ClientState.data
		local zone = zoneIndex and Balance.zones[zoneIndex]
		if not (panel.Visible and zone and state) then
			return
		end
		local fraction = state.infectionStrength / math.max(zone.recommendedIS, 1)
		local ready = fraction >= 1
		title.Text = `Zone {zoneIndex}: {zone.name}`
		target.Text = `Recommended strength: {Ui.short(zone.recommendedIS)}`
		current.Text = `Your strength: {Ui.short(state.infectionStrength)}`
		fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		fill.BackgroundColor3 = if ready then color.green else color.orange
		percentage.Text = comparison(fraction)
		local coins = Ui.short(atRisk)
		if atRisk > 0 then
			status.Text = if ready
				then `You're strong enough. If you get disinfected, you lose {coins} coins.`
				else `Below the recommendation. If you get disinfected, you lose {coins} coins.`
		else
			status.Text = if ready
				then "You're strong enough for this zone."
				else "Training first is recommended."
		end
		status.TextColor3 = if ready then color.green else color.orange
		-- Only a gamble when the player is under-strength.
		enter.Text = if ready
			then "ENTER ZONE"
			elseif atRisk > 0 then "RISK IT & ENTER"
			else "ENTER ANYWAY"
		enter.BackgroundColor3 = if ready then color.green else color.orange
		alternative.Text = if atRisk > 0 then "GO CASH OUT" else "GO TRAIN"
	end

	enter = Ui.button(panel, "Enter", "ENTER ZONE", size(22, 224), size(206, 56), function()
		if zoneIndex then
			Net.send("EnterZone", zoneIndex)
			panel.Visible = false
		end
	end, color.green)
	alternative = Ui.button(
		panel,
		"Alternative",
		"GO TRAIN",
		size(252, 224),
		size(206, 56),
		function()
			panel.Visible = false
			if atRisk > 0 then
				return -- Keep the run open so the player can step onto Cash Out.
			end
			local world = workspace:FindFirstChild("World")
			local hub = world and world:FindFirstChild("Hub")
			local training = hub and hub:FindFirstChild("Training")
			local first = training and training:FindFirstChild("TrainingPad1")
			if first then
				if guide then
					guide:Destroy()
				end
				local marker = Instance.new("Highlight")
				marker.Name = "TrainingGuide"
				marker.Adornee = first
				marker.FillTransparency = 0.5
				marker.FillColor = color.green
				marker.OutlineColor = color.green
				marker.Parent = first
				guide = marker
				task.delay(12, function()
					if guide == marker then
						guide = nil
						marker:Destroy()
					end
				end)
			end
		end,
		color.blue
	)
	Ui.button(panel, "Close", "X", size(434, 11), size(35, 40), function()
		panel.Visible = false
	end)
	HudController.registerScreen("portal", function()
		if not panel.Visible then
			panel.Visible = true
			Ui.pop(panel)
		end
		render()
	end, panel)
	ClientState.onChange(render)

	-- Walking away from the gate closes the popup.
	local player = Players.LocalPlayer
	RunService.Heartbeat:Connect(function()
		if not panel.Visible or not gatePosition then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local offset = root.Position - gatePosition
		if Vector3.new(offset.X, 0, offset.Z).Magnitude > GameConfig.portalCloseDistance then
			panel.Visible = false
		end
	end)

	local offer = Net.client("PortalOffer")
	if offer then
		offer.OnClientEvent:Connect(function(index: number, stake: number, gate: Vector3?)
			if Balance.zones[index] then
				zoneIndex, atRisk = index, stake
				gatePosition = if typeof(gate) == "Vector3" then gate else nil
				HudController.open("portal")
			end
		end)
	end

	local started = Net.client("FightStart")
	if started then
		started.OnClientEvent:Connect(function(info: any)
			panel.Visible = false
			fightZone, fightCleared = info.zone, false
			paintAll()
		end)
	end
	local ended = Net.client("FightEnd")
	if ended then
		ended.OnClientEvent:Connect(function()
			panel.Visible = false
			fightZone, fightCleared = nil, false
			paintAll()
		end)
	end
	local event = Net.client("FightEvent")
	if event then
		event.OnClientEvent:Connect(function(kind: string)
			if kind == "cleared" then
				fightCleared = true
				paintAll()
			end
		end)
	end
end

return PortalController
