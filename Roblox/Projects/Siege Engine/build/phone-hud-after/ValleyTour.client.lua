--!strict
-- ValleyTour (Addendum 1, A1): a Studio-only testing button.
-- "TOUR" (top right) flies the camera from the throw spot down the whole valley
-- to the end and back, showing how far along it is and which zone it's in, so
-- you can check the long valley looks right and stays smooth on a phone
-- (streaming loads the ground ahead of the camera). Tap STOP to end it early.
-- Turn it off with Config.Testing.ValleyTour = false. Never shows in the real game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))

local T = Config.Testing
if not RunService:IsStudio() or not T or not T.ValleyTour then
	return
end

local me = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "ValleyTour"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = me:WaitForChild("PlayerGui")

local button = UiKit.button(gui, "TOUR", Config.UI.Blue, UDim2.fromOffset(110, 56), UDim2.new(1, -122, 0, 12), 14)
local readout = UiKit.label(gui, "", Color3.new(1, 1, 1), UDim2.fromOffset(360, 44), UDim2.new(0.5, -180, 0, 64), 3)
readout.Visible = false

-- Phone fix (2026-11-18): on a short screen the top-right corner belongs to the
-- Plants tile, so TOUR moves just left of it (same row, full size).
local function placeButton()
	local P = Config.ProgressArt
	local screenY = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.Y or 1000
	local short, k, top = UiKit.navLayout(screenY)
	if short then
		local inset = game:GetService("GuiService"):GetGuiInset()
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, -P.NavMargin - (P.NavWidth + P.NavGap) * k, 0, top - inset.Y)
	else
		button.AnchorPoint = Vector2.new(0, 0)
		button.Position = UDim2.new(1, -122, 0, 12)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeButton)
placeButton()

local touring = false
local cooldown = UiKit.cooldown()

-- pre-S24 fix: hide the button while another camera move (the new-zone flyover) has the screen
local function syncShown()
	gui.Enabled = touring or me:GetAttribute("CameraBusy") ~= true
end
me:GetAttributeChangedSignal("CameraBusy"):Connect(syncShown)
syncShown()

local function streamAround(pos: Vector3)
	if Workspace.StreamingEnabled then
		task.spawn(function()
			pcall(function()
				me:RequestStreamAroundAsync(pos, 2)
			end)
		end)
	end
end

local function tour()
	touring = true
	UiKit.setButtonText(button, "STOP")
	readout.Visible = true
	local cam = Workspace.CurrentCamera
	local oldType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable

	local length = Config.Map.ValleyLength - 20
	local h = T.TourHeight
	local started = os.clock()
	local lastStream = -1
	local frames, slow = 0, 0
	while touring do
		local dt = RunService.RenderStepped:Wait()
		frames += 1
		if dt > 1 / 30 then
			slow += 1
		end
		local u = (os.clock() - started) / T.TourSeconds -- 0..2: out and back
		if u >= 2 then
			break
		end
		local along = if u < 1 then u else 2 - u
		-- ease at both ends
		along = along * along * (3 - 2 * along)
		local z = -20 + (length + 20) * along
		local dir = if u < 1 then 1 else -1
		local pos = Vector3.new(0, h, z)
		cam.CFrame = CFrame.lookAt(pos, pos + Vector3.new(0, -0.25, dir))
		if os.clock() - lastStream > Config.Streaming.RequestEvery then
			lastStream = os.clock()
			streamAround(Vector3.new(0, 0, z + dir * Config.Streaming.AheadOfBall))
		end
		local band = Config.Bands[math.max(1, LaunchMath.bandAt(Config.Bands, math.max(0, z)))]
		readout.Text = string.format("%s  %d studs", band.Name, math.max(0, math.floor(z)))
	end

	touring = false
	cam.CameraType = oldType
	readout.Visible = false
	UiKit.setButtonText(button, "TOUR")
	if frames > 0 then
		print(string.format("[Siege Engine] Valley tour: %d frames, %d%% slower than 30 FPS", frames, math.floor(slow / frames * 100 + 0.5)))
	end
end

button.Activated:Connect(function()
	if not cooldown() then
		return
	end
	if touring then
		touring = false
	else
		task.spawn(tour)
	end
end)
