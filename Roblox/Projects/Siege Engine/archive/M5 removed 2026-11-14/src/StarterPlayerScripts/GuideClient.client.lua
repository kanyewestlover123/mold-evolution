--!strict
-- GuideClient (M5): draws the onboarding guide, like Throw Food For Animals.
--   * the quest line at the top middle ("Fire your slingshot! (0/2)")
--   * yellow chevron arrows on the ground, sliding from you toward the target
--   * a floating yellow marker over the target
-- No pop-ups. The server works out the step ("GuideText", "GuideTarget");
-- this script only draws it. While you carry a critter the critter screen shows
-- "Place your critter" and its pen marker; this script adds the arrows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))

local me = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local G = Config.Guide

local gui = Instance.new("ScreenGui")
gui.Name = "GuideGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 4
gui.Parent = me:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- Quest line (top middle, same spot as "Place your critter")
----------------------------------------------------------------------
local quest = UiKit.label(gui, "", Color3.new(1, 1, 1), UDim2.fromScale(0.56, 0.055), UDim2.fromScale(0.22, G.TextY), 3)
quest.Name = "Quest"
quest.Visible = false
local questScale = Instance.new("UIScale")
questScale.Parent = quest
local shownText = ""

----------------------------------------------------------------------
-- Marker over the target (yellow diamond with a pointer, bobbing)
----------------------------------------------------------------------
local fx = Instance.new("Folder")
fx.Name = "GuideFx"
fx.Parent = Workspace

local markerAnchor = Instance.new("Part")
markerAnchor.Name = "GuideMarker"
markerAnchor.Anchored = true
markerAnchor.CanCollide = false
markerAnchor.CanQuery = false
markerAnchor.CanTouch = false
markerAnchor.Transparency = 1
markerAnchor.Size = Vector3.new(1, 1, 1)
markerAnchor.Parent = fx
local markerGui = Instance.new("BillboardGui")
markerGui.Size = UDim2.fromOffset(70, 90)
markerGui.AlwaysOnTop = true
markerGui.LightInfluence = 0
markerGui.Enabled = false
markerGui.Parent = markerAnchor
local diamond = Instance.new("Frame")
diamond.AnchorPoint = Vector2.new(0.5, 0.5)
diamond.Position = UDim2.fromScale(0.5, 0.35)
diamond.Size = UDim2.fromOffset(40, 40)
diamond.Rotation = 45
diamond.BackgroundColor3 = G.Color
diamond.Parent = markerGui
UiKit.corner(diamond, 7)
UiKit.stroke(diamond, 4)
local bang = UiKit.label(markerGui, "!", Color3.new(1, 1, 1), UDim2.fromOffset(30, 34), UDim2.new(0.5, -15, 0.35, -17), 2.5)
bang.ZIndex = 2
local pointer = UiKit.label(markerGui, "V", G.Color, UDim2.fromOffset(34, 28), UDim2.new(0.5, -17, 1, -30), 3)
pointer.ZIndex = 2

----------------------------------------------------------------------
-- Chevron arrows on the ground
----------------------------------------------------------------------
local chevrons: { Model } = {}
local function makeChevron(): Model
	local m = Instance.new("Model")
	m.Name = "GuideArrow"
	local s = G.ArrowSize
	local arms: { BasePart } = {}
	for i, side in { -1, 1 } do
		local p = Instance.new("Part")
		p.Name = if i == 1 then "Left" else "Right"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = G.Color
		p.Size = Vector3.new(s * 0.32, 0.25, s * 0.85)
		p.Parent = m
		p:SetAttribute("Side", side)
		table.insert(arms, p)
	end
	m.PrimaryPart = arms[1]
	m.Parent = fx
	return m
end
for _ = 1, G.ArrowCount do
	table.insert(chevrons, makeChevron())
end

-- Put one chevron flat on the ground at `pos`, pointing along `dir` (both arms meet at the tip)
local function placeChevron(m: Model, pos: Vector3, dir: Vector3, show: boolean)
	local s = G.ArrowSize
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			if not show then
				p.Transparency = 1
			else
				p.Transparency = 0
				local side = p:GetAttribute("Side") :: number
				local base = CFrame.lookAt(pos, pos + dir)
				-- each arm leans back from the tip at 45 degrees: a ">" pointing forward
				p.CFrame = base * CFrame.new(side * s * 0.28, 0, s * 0.1) * CFrame.Angles(0, side * math.rad(45), 0)
			end
		end
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true -- skip invisible zone boxes (the pad and pen areas)

local function groundAt(x: number, z: number, aboveY: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, aboveY + 8, z), Vector3.new(0, -60, 0), rayParams)
	return if hit then hit.Position.Y else nil
end

----------------------------------------------------------------------
-- Where is the target?
----------------------------------------------------------------------
local function myPlot(): Instance?
	local id = me:GetAttribute("PlotId")
	if typeof(id) ~= "number" then
		return nil
	end
	local plots = map:FindFirstChild("Plots")
	return plots and plots:FindFirstChild("Plot" .. id)
end

-- Returns: where the arrows lead (on the ground), where the marker floats, and
-- whether you're already there (arrows and marker hide).
local function targetOf(kind: string, root: BasePart): (Vector3?, Vector3?, boolean)
	local function boxOf(obj: Instance?): (Vector3?, Vector3?)
		if not obj then
			return nil, nil
		end
		if obj:IsA("BasePart") then
			return obj.Position, obj.Position + Vector3.new(0, obj.Size.Y / 2 + G.MarkerHeight, 0)
		elseif obj:IsA("Model") then
			local cf, size = obj:GetBoundingBox()
			return cf.Position, cf.Position + Vector3.new(0, size.Y / 2 + G.MarkerHeight, 0)
		end
		return nil, nil
	end
	local function near(pos: Vector3?): boolean
		if not pos then
			return false
		end
		local flat = Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z)
		return flat.Magnitude <= G.ArriveDistance
	end

	if kind == "Pad" then
		local launch = map:FindFirstChild("Launch")
		local zone = launch and launch:FindFirstChild("PadZone") :: BasePart?
		if not zone then
			return nil, nil, false
		end
		local rel = zone.CFrame:PointToObjectSpace(root.Position)
		local half = zone.Size / 2
		local onPad = math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z
		-- no extra marker: the pad already has its own "LAUNCH" marker (Hud)
		return zone.Position, nil, onPad
	end
	local plot = myPlot()
	if not plot then
		return nil, nil, false
	end
	if kind == "Pen" then
		local pen = plot:FindFirstChild("Pen")
		local area = pen and pen:FindFirstChild("PenArea") :: BasePart?
		if not area then
			return nil, nil, false
		end
		local rel = area.CFrame:PointToObjectSpace(root.Position)
		local half = area.Size / 2
		local inside = math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z
		-- lead to the gate first, then the critter screen's own marker takes over
		local gate = pen and pen:FindFirstChild("GateSpot") :: BasePart?
		return if gate then gate.Position else area.Position, nil, inside
	elseif kind == "Crank" then
		local station = plot:FindFirstChild("CrankStation")
		local ground, marker = boxOf(station)
		local training = me:GetAttribute("Training") == true
		return ground, marker, training or near(ground)
	elseif kind == "BallShop" then
		local stall = plot:FindFirstChild("BallShop")
		local ground, marker = boxOf(stall)
		return ground, marker, near(ground)
	elseif kind == "Upgrade" then
		-- arrows to the station, marker over the UPGRADE banner
		local station = plot:FindFirstChild("CrankStation")
		local ground = boxOf(station)
		local _, marker = boxOf(plot:FindFirstChild("UpgradeBanner"))
		return ground, marker, near(ground)
	end
	return nil, nil, false
end

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
local function hideArrows()
	for _, c in chevrons do
		placeChevron(c, Vector3.zero, Vector3.zAxis, false)
	end
end

RunService.Heartbeat:Connect(function()
	local text = (me:GetAttribute("GuideText") :: string?) or ""
	local kind = (me:GetAttribute("GuideTarget") :: string?) or ""
	local busy = me:GetAttribute("UiBusy") == true or me:GetAttribute("CameraBusy") == true
	local aiming = (me:GetAttribute("SlingState") :: string?) ~= nil and me:GetAttribute("SlingState") ~= "Idle"

	-- quest line (steps aside while a "NEW BALL UNLOCKED!" / "NEW EQUIPMENT!" toast is down)
	local shopGui = me.PlayerGui:FindFirstChild("ShopGui")
	local toast = shopGui and shopGui:FindFirstChild("Toast") :: GuiObject?
	local toastDown = toast ~= nil and toast.Position.Y.Offset > 0
	quest.Visible = text ~= "" and not busy and not toastDown
	if text ~= shownText then
		shownText = text
		quest.Text = text
		if text ~= "" then
			UiKit.popIn(quest, 1.25)
		end
	end

	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if kind == "" or busy or aiming or not root then
		markerGui.Enabled = false
		hideArrows()
		return
	end
	local goal, markerAt, arrived = targetOf(kind, root :: BasePart)
	if not goal or arrived then
		markerGui.Enabled = false
		hideArrows()
		return
	end

	-- marker
	if markerAt then
		markerGui.Enabled = true
		markerAnchor.CFrame = CFrame.new(markerAt + Vector3.new(0, math.sin(os.clock() * 3) * 0.8, 0))
	else
		markerGui.Enabled = false
	end

	-- arrows: from just in front of you toward the target, sliding forward
	local from = (root :: BasePart).Position
	local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	local length = flat.Magnitude
	if length < 0.1 then
		hideArrows()
		return
	end
	local dir = flat.Unit
	rayParams.FilterDescendantsInstances = { fx, char :: Model }
	local slide = (os.clock() * G.ArrowSpeed) % G.ArrowSpacing
	for i, c in chevrons do
		local along = G.ArrowStart + (i - 1) * G.ArrowSpacing + slide
		if along > length - 2 then
			placeChevron(c, Vector3.zero, Vector3.zAxis, false)
		else
			local x, z = from.X + dir.X * along, from.Z + dir.Z * along
			local y = groundAt(x, z, from.Y)
			if y then
				placeChevron(c, Vector3.new(x, y + 0.15, z), dir, true)
			else
				placeChevron(c, Vector3.zero, Vector3.zAxis, false)
			end
		end
	end
end)
