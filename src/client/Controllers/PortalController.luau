--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local PortalController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset

function PortalController.start()
	local panel = Ui.screen("ui_portal_recommended", at(0.5, -240, 0.5, -148), size(480, 296))
	panel.Visible = false
	local title = Ui.text(panel, "Title", "", size(20, 12), size(396, 35), 27)
	local target = Ui.text(panel, "Recommended", "", size(22, 67), size(436, 27), 22)
	target.TextColor3 = color.yellow
	local current = Ui.text(panel, "Current", "", size(22, 98), size(436, 27), 24)
	local fill = Ui.bar(panel, "StrengthBar", size(24, 137), size(432, 32), color.orange)
	local percentage = Ui.text(panel, "Percentage", "", size(24, 134), size(432, 37), 18)
	local status = Ui.text(panel, "Status", "", size(21, 177), size(438, 30), 18)
	local zoneIndex: number? = nil
	local atRisk = 0
	local guide: Highlight? = nil

	local function render()
		local state = ClientState.data
		local zone = zoneIndex and Balance.zones[zoneIndex]
		if not (panel.Visible and zone and state) then
			return
		end
		local fraction = state.infectionStrength / math.max(zone.recommendedIS, 1)
		local ready = fraction >= 1
		title.Text = string.upper(`{zoneIndex} · {zone.name}`)
		target.Text = `RECOMMENDED IS  {Ui.short(zone.recommendedIS)}`
		current.Text = `YOUR IS  {Ui.short(state.infectionStrength)}`
		fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		fill.BackgroundColor3 = if ready then color.green else color.orange
		percentage.Text = `{math.round(fraction * 100)}% OF RECOMMENDED`
		status.Text = if atRisk > 0
			then `{Ui.short(atRisk)} COINS AT RISK · {if ready
				then "READY"
				else "BELOW RECOMMENDED"}`
			else (if ready then "READY" else "BELOW RECOMMENDED")
		status.TextColor3 = if ready then color.green else color.orange
	end

	local enter = Ui.button(panel, "Enter", "ENTER ZONE", size(22, 224), size(206, 56), function()
		if zoneIndex then
			Net.send("EnterZone", zoneIndex)
			panel.Visible = false
		end
	end, color.green)
	local alternative = Ui.button(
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
	local offer = Net.client("PortalOffer")
	if offer then
		offer.OnClientEvent:Connect(function(index: number, stake: number)
			if Balance.zones[index] then
				zoneIndex, atRisk = index, stake
				enter.Text = if stake > 0 then "RISK IT & ENTER" else "ENTER ZONE"
				alternative.Text = if stake > 0 then "BACK TO CASH OUT" else "GO TRAIN"
				HudController.open("portal")
			end
		end)
	end
	for _, event in { "FightStart", "FightEnd" } do
		local remote = Net.client(event)
		if remote then
			remote.OnClientEvent:Connect(function()
				panel.Visible = false
			end)
		end
	end
end

return PortalController
