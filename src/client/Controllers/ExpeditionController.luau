--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aura = require(Shared.Core.Aura)
local Molds = require(Shared.Core.Molds)
local Worlds = require(Shared.Core.Worlds)
local StudStyle = require(Shared.StudStyle)
local Ui = require(script.Parent.Parent.Ui)
local StudMotion = require(script.Parent.Parent.StudMotion)
local ClientState = require(script.Parent.Parent.ClientState)

local ExpeditionController = {}
local size = UDim2.fromOffset
-- How close (studs) the player must be to an open gate for its popup to show.
local POPUP_RANGE = 22

-- Portal Recommended IS popup (UI remake 2026-12-02, FigCraft "11 Zone screens"). Client only:
-- it reads the gate's attributes and the player's displayed strength, and never blocks the gate.
local function buildPopup(): (Frame, (gate: BasePart?) -> ())
	local panel =
		Ui.layer(Ui.root(), "ui_portal_recommended", UDim2.new(1, -110, 0, 66), size(340, 200))
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Visible = false
	panel.ZIndex = 6
	StudStyle.panel(panel)
	-- Header: purple > magenta > cyan with studs, like the FigCraft frame.
	local header = Ui.layer(panel, "Header", UDim2.new(), UDim2.new(1, 0, 0, 46))
	StudStyle.plate(header, "Purple", { radius = 6, lip = 0 })
	local face = header:FindFirstChild("Face")
	local fill = face and face:FindFirstChild("Fill")
	if fill and fill:IsA("UIGradient") then
		fill.Rotation = 0
		fill.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("7A22F0")),
			ColorSequenceKeypoint.new(0.5, Color3.fromHex("FF28DC")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("00DCFF")),
		})
	end
	local title = Ui.text(header, "Title", "", size(10, 8), size(320, 28), 25)
	StudMotion.gleam(title, 3)
	local caption = Ui.text(panel, "Caption", "RECOMMENDED", size(16, 54), size(200, 12), 14)
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextColor3 = Ui.colors.muted
	local need = Ui.text(panel, "Recommended", "", size(16, 70), size(308, 26), 35)
	need.TextXAlignment = Enum.TextXAlignment.Left
	need.TextColor3 = Color3.fromHex("FFE27A")
	local bar = StudStyle.bar(panel, "You", size(16, 104), size(230, 28), "Lime")
	local you = Ui.text(bar.Parent :: Instance, "YouText", "", size(6, 2), size(218, 22), 18)
	you.ZIndex = 3
	local tierLine = Ui.text(panel, "Tier", "", size(16, 146), size(150, 18), 21)
	tierLine.TextXAlignment = Enum.TextXAlignment.Left
	local tip =
		Ui.text(panel, "Tip", "TRAINING IS A TIP, NOT A LOCK", size(16, 174), size(308, 12), 12)
	tip.TextXAlignment = Enum.TextXAlignment.Left
	tip.TextColor3 = Ui.colors.sky
	local tierIcon = Ui.layer(panel, "TierMold", size(172, 136), size(40, 40))
	tierIcon.ZIndex = 3
	local shownTier: number? = nil
	local shownZone: number? = nil
	local function show(gate: BasePart?)
		local zone = gate and gate:GetAttribute("GateZone")
		if not gate or typeof(zone) ~= "number" then
			panel.Visible = false
			shownZone = nil
			return
		end
		local recommended = Aura.recommendedStrength(zone)
		local tier = Aura.recommendedTier(zone)
		local state = ClientState.data
		local strength = if state and typeof(state.infectionStrength) == "number"
			then state.infectionStrength
			else 0
		local name = gate:GetAttribute("ZoneName")
		title.Text = `ZONE {zone} - {string.upper(if typeof(name) == "string" then name else "")}`
		need.Text = `{Ui.short(recommended)} STRENGTH`
		local ratio = if recommended > 0 then math.clamp(strength / recommended, 0, 1) else 1
		bar.Size = UDim2.fromScale(math.max(ratio, 0.04), 1)
		StudStyle.setBarVariant(
			bar,
			if ratio >= 1 then "Lime" elseif ratio >= 0.5 then "Gold" else "Red"
		)
		you.Text = `YOU {Ui.short(strength)}`
		tierLine.Text = if tier > 1 then `MOLD TIER {tier}+` else "ANY MOLD"
		local tierMold = Molds.list[math.clamp(tier, 1, Molds.count)]
		if shownTier ~= tier and tierMold then
			shownTier = tier
			tierIcon:ClearAllChildren()
			Ui.preview(tierIcon, tierMold.id, UDim2.new(), UDim2.fromScale(1, 1))
		end
		if shownZone ~= zone then
			shownZone = zone
			panel.Visible = true
			StudMotion.pop(panel, 0.7)
		end
	end
	return panel, show
end

function ExpeditionController.start()
	local player = Players.LocalPlayer
	local openGates: { [BasePart]: boolean } = {}
	local function update(gate: Instance)
		if not gate:IsA("BasePart") then
			return
		end
		local index = gate:GetAttribute("GateZone")
		local zone = player:GetAttribute("ActiveZone") or 0
		-- Each world's first gate (zone 1, zone 21) stands in its hub and is open
		-- from the hub and from inside that first zone.
		local first = typeof(index) == "number" and Worlds.isFirstZone(index)
		local open = first and (zone == 0 or zone == index)
			or index == zone + 1 and player:GetAttribute("ZoneExitOpen") == true
		openGates[gate] = open or nil
		gate.CanCollide = not open
		local passed = typeof(index) == "number"
			and index <= zone
			and Worlds.ofZone(index) == Worlds.ofZone(zone)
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
					then `{strength} STRENGTH - TIER {tier}+ MOLD`
					else `{strength} STRENGTH SUGGESTED`)
				else "INFECT ALL ENEMIES TO PASS"
			status.TextColor3 = if open then Color3.fromHex("FFE27A") else Color3.fromHex("FF9393")
		end
	end
	local function refresh()
		for _, gate in CollectionService:GetTagged("ExpeditionGate") do
			update(gate)
		end
	end
	CollectionService:GetInstanceAddedSignal("ExpeditionGate"):Connect(update)
	CollectionService:GetInstanceRemovedSignal("ExpeditionGate"):Connect(function(gate)
		if gate:IsA("BasePart") then
			openGates[gate] = nil
		end
	end)
	player:GetAttributeChangedSignal("ActiveZone"):Connect(refresh)
	player:GetAttributeChangedSignal("ZoneExitOpen"):Connect(refresh)
	refresh()

	-- World signs float up and down a little (UI remake, FigCraft "12 World signs").
	local function bob(board: Instance)
		if board:IsA("BillboardGui") then
			StudMotion.bob(board)
		end
	end
	CollectionService:GetInstanceAddedSignal("StudSign"):Connect(bob)
	for _, board in CollectionService:GetTagged("StudSign") do
		bob(board)
	end

	local _, show = buildPopup()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.2 then
			return
		end
		elapsed = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local nearest: BasePart? = nil
		if root and root:IsA("BasePart") then
			local best = POPUP_RANGE
			for gate in openGates do
				local d = (gate.Position - root.Position).Magnitude
				if gate.Parent and d < best then
					nearest, best = gate, d
				end
			end
		end
		show(nearest)
	end)
end

return ExpeditionController
