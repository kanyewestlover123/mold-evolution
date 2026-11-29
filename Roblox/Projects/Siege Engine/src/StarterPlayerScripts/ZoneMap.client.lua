--!strict
-- ZoneMap (S19): the Zone Map board on the back cliff, over the leaderboards.
-- 20 tiles, 5 x 4: zones you've found show in their colour with their name,
-- the rest are grey "?". A newly found zone stamps onto the board the next
-- time the board is in view. It reads the "ZonesFound" attribute the server
-- sets; it only shows things. Numbers in Config.ZoneMap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local Ui = require(ReplicatedStorage:WaitForChild("UiKit"))

local Z = Config.ZoneMap
if not Z or Z.On == false then
	return
end
local me = Players.LocalPlayer
local M = Config.Map
local count = #Config.Bands
local cols = Z.Columns
local rows = math.ceil(count / cols)
local titleH = Z.Tile * 0.8
local w = cols * Z.Tile + (cols + 1) * Z.Gap
local h = rows * Z.Tile + (rows + 1) * Z.Gap + titleH

-- same spot rule MapBuilder uses for the leaderboards (back cliff, facing the valley)
local ridgeDepth = M.FrontAreaDepth + (M.PlotCount / 2) * M.PlotWidth + M.BackAreaDepth
local bottom = M.RidgeHeight + M.LeaderboardBottom + M.LeaderboardHeight + Z.Above
local center = Vector3.new(Z.X, bottom + h / 2, -ridgeDepth + 0.5)
local cf = CFrame.new(center) * CFrame.Angles(0, math.pi, 0) -- its front faces down the valley

local model = Instance.new("Model")
model.Name = "ZoneMapBoard"
local function block(name: string, size: Vector3, at: CFrame, color: Color3, studs: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = at
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Plastic
	p.TopSurface = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end
block("Frame", Vector3.new(w + 2.4, h + 2.4, 1), cf * CFrame.new(0, 0, 0.6), Z.Frame, true)
block("Cap", Vector3.new(w + 3.6, 1.2, 2.4), cf * CFrame.new(0, h / 2 + 1.6, 0.2), Z.Frame, true)
local body = block("Body", Vector3.new(w, h, 0.4), cf, Z.Body, false)
for _, sx in { -1, 1 } do
	block("Post", Vector3.new(2.4, Z.Above + 1, 2.4), cf * CFrame.new(sx * (w / 2 - 3), -h / 2 - (Z.Above + 1) / 2, 0.8), Z.Frame, true)
end

local gui = Instance.new("SurfaceGui")
gui.Name = "Board"
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 12
gui.LightInfluence = 0
gui.MaxDistance = Z.MaxDistance
gui.Adornee = body
gui.Parent = body

local px = gui.PixelsPerStud
-- board text is read from across the hub: let it grow past UiKit's normal screen cap
local function uncap(label: TextLabel)
	local cap = label:FindFirstChildOfClass("UITextSizeConstraint")
	if cap then
		cap.MaxTextSize = 100
	end
end
local title = Ui.label(gui, Z.Title, Color3.new(1, 1, 1), UDim2.fromOffset(w * px, titleH * px * 0.9), UDim2.fromOffset(0, Z.Gap * px * 0.6), 4)
title.Name = "Title"
uncap(title)
local tiles: { { frame: Frame, scale: UIScale, name: TextLabel, mark: TextLabel } } = {}
for i = 1, count do
	local c = (i - 1) % cols
	local r = math.floor((i - 1) / cols)
	local f = Instance.new("Frame")
	f.Name = "Zone" .. i
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(Z.Tile * px, Z.Tile * px)
	f.Position = UDim2.fromOffset((Z.Gap + c * (Z.Tile + Z.Gap) + Z.Tile / 2) * px, (titleH + Z.Gap + r * (Z.Tile + Z.Gap) + Z.Tile / 2) * px)
	f.BorderSizePixel = 0
	Ui.corner(f, 14)
	Ui.stroke(f, 4, Config.UI.Ink)
	local scale = Instance.new("UIScale")
	scale.Parent = f
	local mark = Ui.label(f, "?", Color3.new(1, 1, 1), UDim2.fromScale(0.8, 0.5), UDim2.fromScale(0.1, 0.08), 3)
	mark.Name = "Mark"
	uncap(mark)
	local name = Ui.label(f, "", Color3.new(1, 1, 1), UDim2.fromScale(0.92, 0.32), UDim2.fromScale(0.04, 0.6), 2.5)
	name.Name = "ZoneName"
	uncap(name)
	f.Parent = gui
	tiles[i] = { frame = f, scale = scale, name = name, mark = mark }
end

local shown = 0 -- the mask the board is showing
local ready = false -- true once your save has loaded (the first mask just shows, no stamps)
local function paint(mask: number)
	local n = 0
	for i, t in tiles do
		local found = i == 1 or LaunchMath.zoneFound(mask, i)
		if found then
			n += 1
		end
		t.frame.BackgroundColor3 = if found then Config.Bands[i].Label else Z.Locked
		t.mark.Text = if found then tostring(i) else "?"
		t.name.Text = if found then (if Config.Bands[i].Emoji then Config.Bands[i].Emoji .. " " else "") .. string.upper(Config.Bands[i].Name) else ""
	end
	title.Text = Z.Title .. "  " .. n .. "/" .. count
end

local function boardInView(): boolean
	local cam = Workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - center).Magnitude > Z.MaxDistance then
		return false
	end
	local _, onScreen = cam:WorldToViewportPoint(center)
	return onScreen
end

local function stamp(i: number)
	local t = tiles[i]
	if not t then
		return
	end
	t.scale.Scale = 2.6
	TweenService:Create(t.scale, TweenInfo.new(Z.StampSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- a new zone on the board waits until you can see it, then stamps in
local pending = false
local function refresh()
	local raw = me:GetAttribute("ZonesFound")
	if raw == nil then
		return
	end
	local mask = tonumber(raw) or 0
	if not ready then
		ready = true
		shown = mask -- the first time: just show what you have
		paint(mask)
		return
	end
	if mask ~= shown then
		pending = true
	end
end
me:GetAttributeChangedSignal("ZonesFound"):Connect(refresh)
paint(0)
refresh()
model.Parent = Workspace

local since = 0
RunService.Heartbeat:Connect(function(dt: number)
	if not pending then
		return
	end
	since += dt
	if since < 0.25 then
		return
	end
	since = 0
	if boardInView() then
		pending = false
		local mask = tonumber(me:GetAttribute("ZonesFound")) or 0
		local old = shown
		shown = mask
		paint(mask)
		for i = 2, count do
			if LaunchMath.zoneFound(mask, i) and not LaunchMath.zoneFound(old, i) then
				stamp(i)
			end
		end
	end
end)
