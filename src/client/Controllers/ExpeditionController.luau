--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local ExpeditionController = {}

function ExpeditionController.start()
	local player = Players.LocalPlayer
	local function update(gate: Instance)
		if not gate:IsA("BasePart") then
			return
		end
		local index = gate:GetAttribute("GateZone")
		local zone = player:GetAttribute("ActiveZone") or 0
		local open = index == 1 and zone <= 1
			or index == zone + 1 and player:GetAttribute("ZoneExitOpen") == true
		gate.CanCollide = not open
		local passed = typeof(index) == "number" and index <= zone
		gate.Color = if open or passed then Color3.fromHex("B5DFFF") else Color3.fromHex("F27679")
		gate.Transparency = if open or passed then 0.88 else 0.69
		local sign = gate:FindFirstChild("StageSign")
		if sign and sign:IsA("SurfaceGui") then
			sign.Enabled = not passed
		end
		local status = sign and sign:FindFirstChild("Status")
		if status and status:IsA("TextLabel") then
			local strength = gate:GetAttribute("RecommendedStrength")
			local tier = gate:GetAttribute("RecommendedMoldTier") or 1
			status.Text = if open
				then (if tier > 1
					then `{strength} STRENGTH  ·  TIER {tier}+ MOLD`
					else `{strength} STRENGTH SUGGESTED`)
				else "INFECT ALL ENEMIES TO PASS"
			status.TextColor3 = if open then Color3.fromHex("BCEAFF") else Color3.fromHex("FFBCB4")
		end
	end
	local function refresh()
		for _, gate in CollectionService:GetTagged("ExpeditionGate") do
			update(gate)
		end
	end
	CollectionService:GetInstanceAddedSignal("ExpeditionGate"):Connect(update)
	player:GetAttributeChangedSignal("ActiveZone"):Connect(refresh)
	player:GetAttributeChangedSignal("ZoneExitOpen"):Connect(refresh)
	refresh()
end

return ExpeditionController
