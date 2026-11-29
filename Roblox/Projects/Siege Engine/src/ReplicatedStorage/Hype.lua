--!strict
-- Hype (S16): the "dopamine" layer on top of Juice. Client only; it shows
-- things and never decides anything. Every number is in Config.Hype.
--   burst        chunky outlined squares blast out of a point on screen and fall
--   speedLines   TFFA-style radial lines around the screen edge (reveal, flight)
--   fovPunch     the camera zooms in a touch and springs back
--   countUp      a number label rolls up to its value
--   coinsTo      cash bits fly from a point into a HUD element, which then bounces
--   worldPop     a "+$12" pops up over something in the world and floats away
--   sunburst     a spinning ray image behind a UI element
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent:WaitForChild("Config")) :: any
local H = Config.Hype
local TEX = Config.Tex
local INK = Config.UI.Ink
local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])

local Hype = {}

local screen: ScreenGui? = nil
local function overlay(): ScreenGui
	local s = screen
	if not s or not s.Parent then
		s = Instance.new("ScreenGui")
		s.Name = "HypeScreen"
		s.ResetOnSpawn = false
		s.IgnoreGuiInset = true
		s.DisplayOrder = 61
		s.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		screen = s
	end
	return s :: ScreenGui
end
Hype.overlay = overlay

local function tween(obj: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- Squares (and a few glints) fly out of `at` (screen pixels), tumble and fall.
-- Driven by one Heartbeat loop for all pieces, so it is cheap on phones.
type Piece = { gui: GuiObject, x: number, y: number, vx: number, vy: number, spin: number, rot: number, life: number, age: number, size: number }
local pieces: { Piece } = {}
local loop: RBXScriptConnection? = nil
local function run(dt: number)
	local g = H.BurstGravity
	for i = #pieces, 1, -1 do
		local p = pieces[i]
		p.age += dt
		if p.age >= p.life or not p.gui.Parent then
			p.gui:Destroy()
			table.remove(pieces, i)
		else
			p.vy += g * dt
			p.vx *= (1 - H.BurstDrag * dt)
			p.x += p.vx * dt
			p.y += p.vy * dt
			p.rot += p.spin * dt
			local k = p.age / p.life
			local s = p.size * (if k < 0.1 then k / 0.1 else 1 - math.max(0, k - 0.7) / 0.3)
			p.gui.Position = UDim2.fromOffset(p.x, p.y)
			p.gui.Size = UDim2.fromOffset(s, s)
			p.gui.Rotation = p.rot
		end
	end
	if #pieces == 0 and loop then
		loop:Disconnect()
		loop = nil
	end
end
function Hype.burst(at: Vector2, colors: { Color3 }, count: number, power: number?)
	local s = overlay()
	local pow = power or 1
	local n = math.min(count, H.BurstMax)
	for i = 1, n do
		local glint = i % 5 == 0
		local f: GuiObject
		if glint then
			local img = Instance.new("ImageLabel")
			img.Image = TEX.Glint
			img.BackgroundTransparency = 1
			img.ImageColor3 = Color3.new(1, 1, 1)
			f = img
		else
			local fr = Instance.new("Frame")
			fr.BorderSizePixel = 0
			fr.BackgroundColor3 = colors[(i - 1) % #colors + 1]
			local st = Instance.new("UIStroke")
			st.Thickness = 2.5
			st.Color = INK
			st.Parent = fr
			local stud = Instance.new("Frame") -- a lighter stud on top, like a LEGO tile
			stud.BorderSizePixel = 0
			stud.AnchorPoint = Vector2.new(0.5, 0.5)
			stud.Position = UDim2.fromScale(0.5, 0.5)
			stud.Size = UDim2.fromScale(0.5, 0.5)
			stud.BackgroundColor3 = fr.BackgroundColor3:Lerp(Color3.new(1, 1, 1), 0.35)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = stud
			stud.Parent = fr
			f = fr
		end
		f.Name = "Burst"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = 70
		f.Active = false
		local a = math.random() * math.pi * 2
		local speed = (H.BurstSpeed * 0.45 + math.random() * H.BurstSpeed) * pow
		local size = (H.BurstSize * 0.6 + math.random() * H.BurstSize * 0.8) * (if glint then 1.6 else 1)
		f.Size = UDim2.fromOffset(1, 1)
		f.Position = UDim2.fromOffset(at.X, at.Y)
		f.Parent = s
		table.insert(pieces, {
			gui = f, x = at.X, y = at.Y,
			vx = math.cos(a) * speed, vy = math.sin(a) * speed - H.BurstLift * pow,
			spin = (math.random() - 0.5) * 900, rot = math.random() * 90,
			life = H.BurstSeconds * (0.7 + math.random() * 0.5), age = 0, size = size,
		})
	end
	if not loop then
		loop = RunService.Heartbeat:Connect(run)
	end
end

-- Radial speed lines around the screen edge (built from thin frames, so no
-- texture is needed). Returns a handle: set(strength 0..1, color?) and stop().
function Hype.speedLines(color: Color3, strength: number): { set: (number, Color3?) -> (), stop: () -> () }
	-- its own screen layer under every menu and label, so it never covers text
	local s = Instance.new("ScreenGui")
	s.Name = "HypeLines"
	s.ResetOnSpawn = false
	s.IgnoreGuiInset = true
	s.DisplayOrder = -1
	s.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local holder = Instance.new("Frame")
	holder.Name = "SpeedLines"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 5
	holder.Active = false
	holder.ClipsDescendants = true
	holder.Parent = s
	local spin = Instance.new("Frame")
	spin.BackgroundTransparency = 1
	spin.AnchorPoint = Vector2.new(0.5, 0.5)
	spin.Position = UDim2.fromScale(0.5, 0.5)
	spin.Parent = holder
	local lines: { { f: Frame, base: number } } = {}
	local rng = Random.new(16)
	for i = 1, H.SpeedLineCount do
		local arm = Instance.new("Frame")
		arm.BackgroundTransparency = 1
		arm.AnchorPoint = Vector2.new(0.5, 0.5)
		arm.Position = UDim2.fromScale(0.5, 0.5)
		arm.Size = UDim2.fromScale(1, 1)
		arm.Rotation = (i - 1) / H.SpeedLineCount * 360 + rng:NextNumber(-3, 3)
		arm.Parent = spin
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.AnchorPoint = Vector2.new(0.5, 0)
		local inner = rng:NextNumber(H.SpeedLineInner, H.SpeedLineInner + 0.12)
		f.Position = UDim2.fromScale(0.5, 0)
		f.Size = UDim2.new(0, rng:NextInteger(H.SpeedLineWidth, H.SpeedLineWidth * 3), 0.5 - inner * 0.5, 0)
		local g = Instance.new("UIGradient") -- solid at the screen edge, gone toward the middle
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.4), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		f.Parent = arm
		table.insert(lines, { f = f, base = rng:NextNumber(0, 0.5) })
	end
	local want = strength
	local alive = true
	local born = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local size = holder.AbsoluteSize
		local d = math.sqrt(size.X * size.X + size.Y * size.Y)
		spin.Size = UDim2.fromOffset(d, d)
		local t = os.clock() - born
		local tick = math.floor(t * H.SpeedLinesFlicker)
		spin.Rotation = (tick * 7) % 360 -- jumps a little each tick: reads as rushing motion
		local k = math.clamp(want, 0, 1) * H.SpeedLinesStrength
		for j, l in lines do
			local flick = ((j * 31 + tick * 17) % 7) / 7 -- some lines blink out each tick
			l.f.BackgroundTransparency = 1 - k * (if flick < 0.25 then 0.15 else 1 - l.base * 0.6)
		end
	end)
	local handle = {}
	function handle.set(k: number, c: Color3?)
		want = k
		if c then
			for _, l in lines do
				l.f.BackgroundColor3 = c
			end
		end
	end
	function handle.stop()
		if not alive then
			return
		end
		alive = false
		want = 0
		task.delay(0.05, function()
			conn:Disconnect()
			s:Destroy()
		end)
	end
	return handle
end

-- The camera zooms in a few degrees and springs back.
function Hype.fovPunch(amount: number?, seconds: number?)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local base = cam:GetAttribute("HypeBaseFov") :: number?
	if not base then
		base = cam.FieldOfView
		cam:SetAttribute("HypeBaseFov", base)
	end
	local d = amount or H.FovPunch
	cam.FieldOfView = (base :: number) - d
	local t = tween(cam, seconds or H.FovSeconds, { FieldOfView = base }, Enum.EasingStyle.Back)
	t.Completed:Once(function()
		cam:SetAttribute("HypeBaseFov", nil)
	end)
end

-- A number label rolls up from `from` to `to` (format turns a number into text).
function Hype.countUp(label: TextLabel, from: number, to: number, seconds: number, format: (number) -> string)
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not label.Parent then
			conn:Disconnect()
			return
		end
		local u = math.clamp((os.clock() - start) / seconds, 0, 1)
		local e = 1 - (1 - u) ^ 3
		label.Text = format(from + (to - from) * e)
		if u >= 1 then
			conn:Disconnect()
		end
	end)
end

-- Little cash bits fly from `from` (screen pixels) into `target`, which bounces
-- when they arrive. onArrive runs once, when the first bit lands.
function Hype.coinsTo(from: Vector2, target: GuiObject, count: number, color: Color3?, onArrive: (() -> ())?)
	local s = overlay()
	local inset = game:GetService("GuiService"):GetGuiInset()
	local dest = target.AbsolutePosition + target.AbsoluteSize / 2 + inset
	local arrived = false
	for i = 1, math.min(count, H.CoinMax) do
		local f = Instance.new("Frame")
		f.Name = "Coin"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color or Config.UI.StatMoney
		f.Size = UDim2.fromOffset(H.CoinSize, H.CoinSize)
		f.Position = UDim2.fromOffset(from.X, from.Y)
		f.Rotation = math.random(0, 90)
		f.ZIndex = 72
		local st = Instance.new("UIStroke")
		st.Thickness = 2.5
		st.Color = INK
		st.Parent = f
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 4)
		c.Parent = f
		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Text = "$"
		lbl.TextScaled = true
		lbl.FontFace = FONT
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.ZIndex = 73
		lbl.Parent = f
		f.Parent = s
		-- first fling outward, then home into the counter
		local a = math.random() * math.pi * 2
		local r = H.CoinSpread * (0.4 + math.random() * 0.6)
		local mid = from + Vector2.new(math.cos(a) * r, math.sin(a) * r - H.CoinSpread * 0.3)
		local delay = (i - 1) * H.CoinStagger
		task.delay(delay, function()
			if not f.Parent then
				return
			end
			tween(f, H.CoinOut, { Position = UDim2.fromOffset(mid.X, mid.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.wait(H.CoinOut)
			tween(f, H.CoinIn, { Position = UDim2.fromOffset(dest.X, dest.Y), Size = UDim2.fromOffset(H.CoinSize * 0.6, H.CoinSize * 0.6), Rotation = f.Rotation + 180 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(H.CoinIn)
			f:Destroy()
			if not arrived then
				arrived = true
				if onArrive then
					onArrive()
				end
			end
			local sc = target:FindFirstChild("HypeScale") :: UIScale?
			if not sc then
				local n = Instance.new("UIScale")
				n.Name = "HypeScale"
				n.Parent = target
				sc = n
			end
			if sc then
				sc.Scale = H.CoinBounce
				tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	end
end

-- "+$12" floats up over a spot in the world (BillboardGui; always faces you).
function Hype.worldPop(at: Vector3, text: string, color: Color3, size: number?)
	local anchor = Instance.new("Part")
	anchor.Name = "HypePop"
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new(at)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(H.PopWidth * (size or 1), H.PopHeight * (size or 1))
	-- AlwaysOnTop labels did not draw at all in this game (checked live), so plain ones
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = H.PopDistance
	bb.Parent = anchor
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextScaled = true
	l.FontFace = FONT
	l.TextColor3 = color
	l.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = INK
	st.Parent = l
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = l
	anchor.Parent = Workspace
	tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(anchor, H.PopSeconds, { CFrame = CFrame.new(at + Vector3.new(0, H.PopRise, 0)) }, Enum.EasingStyle.Quad)
	task.delay(H.PopSeconds * 0.6, function()
		tween(l, H.PopSeconds * 0.4, { TextTransparency = 1 })
		tween(st, H.PopSeconds * 0.4, { Transparency = 1 })
	end)
	task.delay(H.PopSeconds + 0.05, function()
		anchor:Destroy()
	end)
end

-- A spinning sunburst image under `parent` (behind its other children).
function Hype.sunburst(parent: GuiObject, color: Color3, scale: number?, alpha: number?): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = "Sunburst"
	img.Image = TEX.Sunburst
	img.BackgroundTransparency = 1
	img.ImageColor3 = color
	img.ImageTransparency = 1 - (alpha or 0.6)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(scale or 2, scale or 2)
	img.ZIndex = math.max(1, parent.ZIndex - 1)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = img
	img.Parent = parent
	local born = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not img.Parent then
			conn:Disconnect()
			return
		end
		img.Rotation = (os.clock() - born) * H.SunburstSpin
	end)
	return img
end

return Hype
