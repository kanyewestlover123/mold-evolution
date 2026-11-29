--!strict
-- ZoneDiscovery (S19): the first time your seed lands in a new zone, a 2.5 s flyover of
-- that zone with its name stamped big, the discovery cash counting up and the 20-zone
-- strip stamping the new one. It plays after the plant reveal (the reveal is shared
-- timing, so it goes first). Tap to skip. Numbers in Config.ZoneDiscovery.
-- The server already paid the cash and saved the zone; this only shows it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local LaunchMath = require(ReplicatedStorage:WaitForChild("LaunchMath"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local Ui = require(ReplicatedStorage:WaitForChild("UiKit"))
local Popup = require(ReplicatedStorage:WaitForChild("PopupPresentation"))
local ZoneArt = require(ReplicatedStorage:WaitForChild("ZoneArt"))
local ZoneArtData = require(ReplicatedStorage:WaitForChild("ZoneArtData"))

local D = Config.ZoneDiscovery
if not D or D.On == false then
	return -- ProgressUi shows the old toast instead
end
local me = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local M = Config.Map
local WHITE = Color3.new(1, 1, 1)

-- where each zone's landmark stands (zones 7-20); zones 2-6 look down the zone instead
local landmarkOf: { [number]: any } = {}
for _, item in ZoneArt.fixedItems(Config, ZoneArtData) do
	if item.kind == "Landmark" then
		landmarkOf[item.band] = item
	end
end

local function fallback(band: number, cash: number)
	local zb = Config.Bands[band]
	local name = if zb then (if zb.Emoji then zb.Emoji .. " " else "") .. zb.Name else ""
	local sub = name
	if cash > 0 then
		sub ..= "  +" .. Format.money(cash)
	end
	Popup.Push({ title = "NEW ZONE DISCOVERED!", sub = sub, color = Config.UI.Blue, style = "zone", priority = Config.PopupArt.RewardPriority }) -- S23: was NEW ZONE REACHED!
end

local function screenBusy(): boolean
	return me:GetAttribute("CameraBusy") == true or me:GetAttribute("Training") == true
end

-- the camera path: from above the zone line, out to a view of the landmark
local function path(band: number): (Vector3, Vector3, Vector3, Vector3)
	local b = Config.Bands[band]
	local z0 = b.Start
	local z1 = ZoneArt.bandEnd(Config, band)
	local lm = landmarkOf[band]
	local look: Vector3
	if lm then
		local def = ZoneArtData[lm.model]
		look = lm.pos + Vector3.new(0, def.max[2] * lm.scale * 0.45, 0)
	else
		look = Vector3.new(0, M.TopHeight * 0.5, z0 + math.min(320, (z1 - z0) * 0.45))
	end
	local fromPos = Vector3.new(0, D.StartHeight, z0 - D.StartBack)
	local fromLook = Vector3.new(0, M.TopHeight * 0.5, z0 + 200)
	local side = if math.abs(look.X) > 1 then -math.sign(look.X) else 1
	local toPos = Vector3.new(look.X + side * D.EndSide, look.Y + D.EndHeight, look.Z - D.EndBack)
	-- never end the flyover inside the cliff: keep the camera over the channel or above the top level
	if math.abs(toPos.X) > (b.ChannelHalf or M.ChannelHalf) and toPos.Y < M.TopHeight + 10 then
		toPos = Vector3.new(toPos.X, M.TopHeight + 10, toPos.Z)
	end
	return fromPos, fromLook, toPos, look
end

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function giveCameraBack()
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = D.ReturnFov
		local char = me.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hum then
			cam.CameraSubject = hum
		end
		if root then
			local back = root.CFrame * CFrame.new(0, D.ReturnUp, D.ReturnBack)
			cam.CFrame = CFrame.lookAt(back.Position, root.Position + Vector3.new(0, D.ReturnLookUp, 0))
		end
	end
	me:SetAttribute("CameraBusy", false)
end

local function tween(obj: Instance, seconds: number, goal: any, style: Enum.EasingStyle?)
	TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Back, Enum.EasingDirection.Out), goal):Play()
end

-- the 20-zone strip under the name
local function pips(parent: Instance, mask: number, band: number): Frame?
	local count = #Config.Bands
	local row = Instance.new("Frame")
	row.Name = "Zones"
	row.AnchorPoint = Vector2.new(0.5, 0)
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0.5, 0.72)
	row.Size = UDim2.new(0.9, 0, 0.045, 0)
	row.Parent = parent
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(720, 36)
	limit.Parent = row
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.006, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder -- zone 1 to 20, not "Zone1, Zone10, Zone11..."
	layout.Parent = row
	local newPip: Frame? = nil
	for i = 1, count do
		local p = Instance.new("Frame")
		p.Name = "Zone" .. i
		p.LayoutOrder = i
		p.Size = UDim2.fromScale(0.04, 1)
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.DominantAxis = Enum.DominantAxis.Height
		square.Parent = p
		local found = LaunchMath.zoneFound(mask, i) or i == 1
		p.BackgroundColor3 = if found and i ~= band then Config.Bands[i].Label else Config.ZoneMap.Locked
		p.BorderSizePixel = 0
		Ui.corner(p, 6)
		Ui.stroke(p, 2.5, Config.UI.Ink)
		p.Parent = row
		if i == band then
			newPip = p
		end
	end
	return newPip
end

local queue: { { band: number, cash: number } } = {}
local running = false

local function play(band: number, cash: number)
	local b = Config.Bands[band]
	local cam = Workspace.CurrentCamera
	if not b or not cam then
		return
	end
	local fromPos, fromLook, toPos, look = path(band)
	me:SetAttribute("CameraBusy", true)
	-- the ground there streams in while the screen flashes white
	task.spawn(function()
		pcall(function()
			me:RequestStreamAroundAsync(look, 2)
		end)
	end)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = D.Fov
	cam.CFrame = CFrame.lookAt(fromPos, fromLook)
	Juice.flash(WHITE, 1, D.FlashSeconds)

	local gui = Instance.new("ScreenGui")
	gui.Name = "ZoneDiscovery"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.Parent = me:WaitForChild("PlayerGui")
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = ""
	skip.BackgroundTransparency = 1
	skip.Size = UDim2.fromScale(1, 1)
	skip.AutoButtonColor = false
	skip.Parent = gui

	local title = Ui.label(gui, D.Title, WHITE, UDim2.fromScale(0.8, 0.05), UDim2.fromScale(0.1, 0.36), 3)
	title.Name = "Title"
	title.Visible = false -- hidden with its outline until the stamp (pre-S24 fix: was only the letters)
	local nameH = D.NameSize
	local name = Ui.label(gui, (if b.Emoji then b.Emoji .. " " else "") .. string.upper(b.Name), b.Label, UDim2.fromScale(0.94, nameH), UDim2.fromScale(0.03, 0.42), 5)
	name.Name = "ZoneName"
	name.Visible = false
	local nameCap = name:FindFirstChildOfClass("UITextSizeConstraint")
	if nameCap then
		nameCap.MaxTextSize = D.NameMaxText -- the name stamps BIG (UiKit caps normal labels lower)
	end
	local nameScale = Instance.new("UIScale")
	nameScale.Parent = name
	local money = Ui.label(gui, "", Config.UI.StatMoney or Config.UI.Gold, UDim2.fromScale(0.6, 0.07), UDim2.fromScale(0.2, 0.42 + nameH + 0.01), 4)
	money.Name = "Cash"
	money.Visible = false
	local cashCap = money:FindFirstChildOfClass("UITextSizeConstraint")
	if cashCap then
		cashCap.MaxTextSize = math.floor(D.NameMaxText * 0.6)
	end
	local mask = tonumber(me:GetAttribute("ZonesFound")) or 0
	local newPip = pips(gui, mask, band)

	local t0 = os.clock()
	local stamped, cashShown, pipped = false, false, false
	local done = false
	local skipConn = skip.Activated:Connect(function()
		if os.clock() - t0 >= D.SkipAfter then
			done = true
		end
	end)
	local stepName = "ZoneDiscoveryCamera"
	local function frame()
		local t = os.clock() - t0
		local u = smooth(t / D.Seconds)
		-- a gentle arc: higher in the middle of the move
		local pos = fromPos:Lerp(toPos, u) + Vector3.new(0, math.sin(u * math.pi) * D.StartHeight * 0.2, 0)
		local at = fromLook:Lerp(look, smooth(t / (D.Seconds * 0.7)))
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(pos, at)
		if not stamped and t >= D.StampAt then
			stamped = true
			title.Visible = true
			name.Visible = true
			nameScale.Scale = 2.4
			tween(nameScale, 0.35, { Scale = 1 })
			Juice.flash(WHITE, 0.45, 0.2)
		end
		if t >= D.CashAt and cash > 0 then
			if not cashShown then
				cashShown = true
				money.Visible = true
				Juice.punch(money, 1.3, 0.3)
			end
			local k = math.clamp((t - D.CashAt) / D.CashSeconds, 0, 1)
			money.Text = "+" .. Format.money(math.floor(cash * k + 0.5))
		end
		if not pipped and t >= D.PipsAt and newPip then
			pipped = true
			newPip.BackgroundColor3 = b.Label
			Juice.punch(newPip, 2.2, 0.4)
		end
		if t >= D.Seconds then
			done = true
		end
	end
	-- pre-S24 fix: a frame that errors ends the flyover instead of freezing the camera
	RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 2, function()
		if done then
			return
		end
		local ok, err = pcall(frame)
		if not ok then
			warn("ZoneDiscovery frame: " .. tostring(err))
			done = true
		end
	end)
	-- ...and a safety timer always ends it, even if the frames stop running
	local deadline = t0 + D.Seconds + D.SafetySeconds
	while not done and os.clock() < deadline do
		task.wait()
	end
	RunService:UnbindFromRenderStep(stepName)
	skipConn:Disconnect()
	gui:Destroy()
	pcall(Juice.flash, WHITE, 0.6, D.FlashSeconds)
	giveCameraBack()
end

local function runQueue()
	if running then
		return
	end
	running = true
	while #queue > 0 do
		local job = table.remove(queue, 1) :: any
		local started = os.clock()
		-- 1. let the plant reveal start (it comes right after landing) ...
		while not screenBusy() and os.clock() - started < D.WaitForReveal do
			task.wait(0.1)
		end
		-- 2. ... and finish
		while screenBusy() and os.clock() - started < D.WaitMax do
			task.wait(0.1)
		end
		if screenBusy() then
			fallback(job.band, job.cash)
		else
			local ok, err = pcall(play, job.band, job.cash)
			if not ok then
				warn("ZoneDiscovery: " .. tostring(err))
				pcall(function()
					RunService:UnbindFromRenderStep("ZoneDiscoveryCamera")
				end)
				local left = me:FindFirstChild("PlayerGui") and (me :: any).PlayerGui:FindFirstChild("ZoneDiscovery")
				if left then
					left:Destroy()
				end
				giveCameraBack()
				fallback(job.band, job.cash)
			end
		end
	end
	running = false
end

local cashFor: { [number]: number } = {}
remotes:WaitForChild("Launch").OnClientEvent:Connect(function(action: string, data: any)
	if typeof(data) ~= "table" or data.userId ~= me.UserId or typeof(data.band) ~= "number" then
		return
	end
	if action == "ZoneDiscovered" then
		cashFor[data.band] = tonumber(data.reward) or 0
	elseif action == "Landed" and data.newZone == true then
		local cash = cashFor[data.band] or 0
		cashFor[data.band] = nil
		table.insert(queue, { band = data.band, cash = cash })
		task.spawn(runQueue)
	end
end)

-- Studio only: Workspace attribute "TestZoneFlyover" = a zone number plays its flyover
if RunService:IsStudio() then
	Workspace:GetAttributeChangedSignal("TestZoneFlyover"):Connect(function()
		local n = tonumber(Workspace:GetAttribute("TestZoneFlyover"))
		if n and Config.Bands[n] then
			table.insert(queue, { band = n, cash = 12500 }) -- a made-up amount, so the count-up shows
			task.spawn(runQueue)
		end
	end)
end
