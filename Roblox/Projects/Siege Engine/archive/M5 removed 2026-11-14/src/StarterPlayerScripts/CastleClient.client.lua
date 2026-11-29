--!strict
-- CastleClient: draws YOUR castles in the valley. Nobody else sees them.
-- Since the M3 playtest: one castle per band, no HP. Every shot that reaches
-- a band smashes that band's castle.
--   * builds your castles when the server sends the list
--   * smash: the castle's chunks fly apart and fade
--   * respawn: the castle pops back
-- Nothing here decides anything; the server says what happened.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local CastleModels = require(ReplicatedStorage:WaitForChild("CastleModels"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local gameRemote = remotes:WaitForChild("Game") :: RemoteEvent
local launchRemote = remotes:WaitForChild("Launch") :: RemoteEvent

local me = Players.LocalPlayer
local CC = Config.Castles

local folder = Instance.new("Folder")
folder.Name = "MyCastles"
folder.Parent = Workspace

type Entry = { id: string, band: number, model: Model? }
local entries: { [string]: Entry } = {}

----------------------------------------------------------------------
-- Building
----------------------------------------------------------------------
local function spotCFrame(e: Entry): CFrame
	local spot = GameMath.castleSpot(Config, e.band)
	-- face back toward the launch pad (door toward the player)
	return CFrame.lookAt(spot, Vector3.new(spot.X * 0.5, 0, spot.Z - 100))
end

local function build(e: Entry, pop: boolean)
	if e.model then
		e.model:Destroy()
	end
	local cf = spotCFrame(e)
	local m = CastleModels.build(Config, e.band, cf)
	m.Parent = folder
	e.model = m
	if pop then
		-- pop back up out of the ground
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Name == "Chunk" then
				local final = p.CFrame
				p.CFrame = final - Vector3.new(0, 3, 0)
				p.Transparency = 0.6
				TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = final, Transparency = 0 }):Play()
			end
		end
	end
end

----------------------------------------------------------------------
-- Effects
----------------------------------------------------------------------
local function fadeOut(parts: { BasePart }, after: number, seconds: number)
	task.delay(after, function()
		local info = TweenInfo.new(seconds)
		for _, p in parts do
			if p.Parent then
				TweenService:Create(p, info, { Transparency = 1 }):Play()
			end
		end
		task.wait(seconds)
		for _, p in parts do
			p:Destroy()
		end
	end)
end

local function looseBall(pos: Vector3, velocity: Vector3, ballIndex: number, life: number)
	local def = Config.WreckingBalls[ballIndex] or Config.WreckingBalls[1]
	local d = Config.Map.BallBaseDiameter * def.Size
	local b = Instance.new("Part")
	b.Name = "LooseBall"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(d, d, d)
	b.Color = def.Color
	b.TopSurface = Enum.SurfaceType.Smooth
	b.BottomSurface = Enum.SurfaceType.Smooth
	b.CFrame = CFrame.new(pos)
	b.CanQuery = false
	b.CanTouch = false
	b.Parent = folder
	b.AssemblyLinearVelocity = velocity
	b.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
	fadeOut({ b }, life, 0.4)
end

local function smash(e: Entry, data: any)
	local m = e.model
	if not m then
		return
	end
	e.model = nil
	local root = m.PrimaryPart :: BasePart
	local center = root.Position
	local pieces: { BasePart } = {}
	local fling = CC.PieceFling * (if data.perfect then 1.4 else 1)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "Chunk" then
				p.Anchored = false
				p.CanCollide = true
				local out = p.Position - center
				out = Vector3.new(out.X, 0, out.Z)
				out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
				-- pieces fly outward and up, a bit away from the ball's direction (down the valley)
				p.AssemblyLinearVelocity = out * fling * (0.6 + math.random() * 0.6) + Vector3.new(0, fling * (0.7 + math.random() * 0.8), fling * 0.35)
				p.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
				table.insert(pieces, p)
			else
				p:Destroy()
			end
		end
	end
	fadeOut(pieces, CC.PieceFadeAfter, 0.5)
	task.delay(CC.PieceFadeAfter + 0.6, function()
		m:Destroy()
	end)
	-- the ball smashes straight through and rolls on
	looseBall(data.position, Vector3.new(0, 12, 45), data.ball, 1.2)
end

----------------------------------------------------------------------
-- Server messages
----------------------------------------------------------------------
gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Castles" then
		folder:ClearAllChildren()
		table.clear(entries)
		for _, c in data do
			local e: Entry = { id = c.id, band = c.band, model = nil }
			entries[c.id] = e
			if c.alive then
				build(e, false)
			end
		end
	elseif action == "CastleRespawn" then
		local e = entries[data]
		if e then
			build(e, true)
		end
	end
end)

launchRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action ~= "Landed" or data.userId ~= me.UserId or not data.castle then
		return
	end
	local e = entries[data.castle.id]
	if not e then
		return
	end
	smash(e, data)
end)

gameRemote:FireServer("Hello")
