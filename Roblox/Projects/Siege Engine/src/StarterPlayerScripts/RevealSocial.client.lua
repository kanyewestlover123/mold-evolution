--!strict
-- S21: what the rest of the server sees when someone gets a big reveal.
--   * "Beam" (reveal level Config.RevealSocial.BeamFrom+): a beam of light climbs into
--     the sky over the spot, visible down the valley and from the hub, plus a line in chat
--   * "LuckyAura" (a Secret plant): a gold flash and banner on every screen, a timer pill,
--     and golden sparkles on every player while the server-wide luck lasts
-- The server decides all of it (CritterServer); this only draws it. Every piece is
-- pcall-wrapped: a cosmetic failure never touches gameplay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Popup = require(ReplicatedStorage:WaitForChild("PopupPresentation"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))

local me = Players.LocalPlayer
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent
local RS = Config.RevealSocial
local LA = Config.LuckyAura
local UP = Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function safe(label: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn("[RevealSocial] " .. label .. ": " .. tostring(err))
	end
end

local fxFolder = Instance.new("Folder")
fxFolder.Name = "RevealSocialFx"
fxFolder.Parent = Workspace

local function part(size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.Neon
	p.Size = size
	p.Color = color
	p.Parent = fxFolder
	return p
end

----------------------------------------------------------------------
-- The sky beam
----------------------------------------------------------------------
local function beam(at: Vector3, color: Color3, drama: number)
	local seconds = RS.BeamSeconds[drama] or RS.BeamSeconds[4] or 8
	local width = RS.BeamWidth[drama] or RS.BeamWidth[4] or 6
	local height = RS.BeamHeight
	-- close by (the grower watching their own reveal) the beam starts above the plant
	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - at).Magnitude < (RS.BeamNear or 0) then
		at += UP * (RS.BeamLift or 0)
	end
	local outer = part(Vector3.new(height, width, width), color)
	outer.Shape = Enum.PartType.Cylinder
	outer.Transparency = 0.45
	local core = part(Vector3.new(height, width * 0.4, width * 0.4), color:Lerp(WHITE, 0.75))
	core.Shape = Enum.PartType.Cylinder
	core.Transparency = 0.1
	local rings = {}
	for i = 1, RS.BeamRings[drama] or 3 do
		local r = part(Vector3.new(1.2, width * 2.2, width * 2.2), color:Lerp(WHITE, 0.4))
		r.Shape = Enum.PartType.Cylinder
		r.Transparency = 0.3
		table.insert(rings, { part = r, offset = (i - 1) / (RS.BeamRings[drama] or 3) })
	end
	local start = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		local u = t / seconds
		if u >= 1 then
			if conn then
				conn:Disconnect()
			end
			outer:Destroy()
			core:Destroy()
			for _, r in rings do
				r.part:Destroy()
			end
			return
		end
		local grow = math.clamp(t / 0.6, 0, 1) -- shoots up into the sky
		local h = math.max(1, height * (1 - (1 - grow) ^ 3))
		local fade = math.clamp((u - 0.75) * 4, 0, 1)
		local pulse = 1 + 0.12 * math.sin(t * 6)
		local turn = CFrame.Angles(0, 0, math.pi / 2)
		outer.Size = Vector3.new(h, width * pulse, width * pulse)
		outer.CFrame = CFrame.new(at + UP * h / 2) * turn
		outer.Transparency = 0.45 + 0.55 * fade
		core.Size = Vector3.new(h, width * 0.4, width * 0.4)
		core.CFrame = outer.CFrame
		core.Transparency = 0.1 + 0.9 * fade
		for _, r in rings do
			local k = (t * 0.35 + r.offset) % 1
			r.part.CFrame = CFrame.new(at + UP * k * h) * turn
			r.part.Transparency = 0.3 + 0.7 * math.max(k, fade)
		end
	end)
end

local function chatLine(text: string)
	safe("chat", function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local system = channels and channels:FindFirstChild("RBXSystem")
		if system and system:IsA("TextChannel") then
			local c = RS.ChatColor
			local hex = string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
			local clean = string.gsub(text, "[<>&]", "")
			system:DisplaySystemMessage(`<font color="{hex}"><b>{clean}</b></font>`)
		end
	end)
end

local function atServerTime(at: number?, fn: () -> ())
	local wait = if typeof(at) == "number" then math.clamp(at - now(), 0, 12) else 0
	task.delay(wait, function()
		safe("timed", fn)
	end)
end

----------------------------------------------------------------------
-- Lucky Aura: timer pill + golden sparkles on every player
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LuckyAuraUi"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 12
gui.Parent = me:WaitForChild("PlayerGui")

local PA = Config.PopupArt
local pill = UiKit.label(gui, "", Color3.new(1, 1, 1), UDim2.new(1, -24, 0, PA.StatusHeight), nil, 3)
pill.Name = "LuckyAuraPill"
pill.AnchorPoint = Vector2.new(0.5, 0)
pill.Position = UDim2.new(0.5, 0, 0, PA.StatusTop + PA.StatusHeight + 6)
pill.BackgroundColor3 = LA.Color
pill.BackgroundTransparency = 0.1
pill.Visible = false
UiKit.corner(pill, 12)
UiKit.stroke(pill, 3, Color3.fromRGB(150, 95, 10))
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(420, PA.StatusHeight)
limit.Parent = pill

local sparkles: { [Model]: ParticleEmitter } = {}
local function setSparkles(on: boolean)
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if on and char and root and not sparkles[char] and (LA.CharacterSparkles or 0) > 0 then
			local e = Instance.new("ParticleEmitter")
			e.Name = "LuckyAuraFx"
			e.Color = ColorSequence.new(LA.Color, WHITE)
			e.LightEmission = 0.4
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(0.8, 1.4)
			e.Speed = NumberRange.new(1.5, 3)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Rate = LA.CharacterSparkles
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Parent = root
			sparkles[char] = e
		end
	end
	if not on then
		for char, e in sparkles do
			e:Destroy()
			sparkles[char] = nil
		end
	end
	for char, e in sparkles do
		if not char.Parent or not e.Parent then
			sparkles[char] = nil
		end
	end
end

local lastCheck = 0
RunService.Heartbeat:Connect(function()
	local t = now()
	local ends = tonumber(Workspace:GetAttribute("LuckyAuraEnds")) or 0
	local on = LA.Enabled and ends > t
	local busy = me:GetAttribute("CameraBusy") == true or me:GetAttribute("UiBusy") == true
	pill.Visible = on and not busy
	if on then
		local left = math.max(0, math.ceil(ends - t))
		local luck = tonumber(Workspace:GetAttribute("LuckyAura")) or LA.Luck
		pill.Text = string.gsub(LA.PillText, "{luck}", tostring(luck)) .. string.format("  %d:%02d", math.floor(left / 60), left % 60)
	end
	if os.clock() - lastCheck > 0.5 then -- characters come and go; check twice a second
		lastCheck = os.clock()
		safe("sparkles", function()
			setSparkles(on)
		end)
	end
end)

local function luckyAura(data: any)
	atServerTime(data.startAt, function()
		local mine = data.userId == me.UserId
		-- everyone else gets the gold flash now; the grower sees it inside their own reveal
		if not mine then
			Juice.flash(LA.Color:Lerp(WHITE, 0.4), RS.SecretFlash, 0.8)
			Juice.confetti({ LA.Color, WHITE, Color3.fromRGB(255, 245, 190) }, 40, 1.6)
		end
		local text = string.gsub(string.gsub(LA.Banner, "{player}", tostring(data.player or "Someone")), "{luck}", tostring(data.luck or LA.Luck))
		task.delay(if mine then 2.5 else 0, function()
			Popup.Push({ title = text, color = LA.Color, priority = Config.PopupArt.AnnouncePriority })
		end)
		chatLine(text)
	end)
end

gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if typeof(data) ~= "table" then
		return
	end
	if action == "Beam" then
		safe("beam", function()
			local at = data.at
			local drama = tonumber(data.drama) or 4
			if typeof(at) ~= "Vector3" then
				return
			end
			atServerTime(data.startAt, function()
				beam(at, if typeof(data.color) == "Color3" then data.color else LA.Color, drama)
				if drama >= RS.ChatFrom and typeof(data.text) == "string" then
					chatLine(data.text)
				end
			end)
		end)
	elseif action == "LuckyAura" then
		safe("lucky aura", function()
			luckyAura(data)
		end)
	end
end)
