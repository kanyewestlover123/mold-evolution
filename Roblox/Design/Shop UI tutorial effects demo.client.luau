--!strict
-- Shop UI tutorial effects demo (2026-12-02)
-- The reference shop from [[Animated Shop UI tutorial]] copied 1:1 in layout and motion, rewritten for
-- +1 Mold Evolution: Exclusive Egg instead of the lucky block, spore odds tiles, egg packs and coin packs.
-- Effects come from the notes only. No plugin. Placeholders named by manifest ID stand in for art.
-- Use: put this in StarterPlayer > StarterPlayerScripts as a LocalScript and press Play.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "ShopEffectsDemo"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local PIXEL = Font.new("rbxasset://fonts/families/PressStart2P.json")

-- Values from the notes (estimated ones marked in the notes)
local V = {
	smoothHover = 1.08,
	smoothPress = 0.9,
	burstCount = 12,
	burstTime = 0.6,
	burstReach = 0.6, -- button heights
	burstMin = 40,
	burstMax = 66,
	gleamSweepButton = 1.8,
	gleamSweepTitle = 3,
	gleamPause = 2,
	gleamWidth = 0.22,
	jumpHeight = 8,
	spinDegPerSec = 50, -- estimated
	springTilt = 10,
	wiggleAngle = 12,
	wiggleRest = 2, -- estimated
	fallCount = 12,
	fallTime = 6,
	fallTransparency = 0.75,
}

local function tween(
	obj: Instance,
	t: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function frame(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number, color: Color3, mode: Enum.ApplyStrokeMode?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function vgradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
	return g
end

local function label(parent: Instance, text: string, size: number, pos: UDim2, box: UDim2): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.FontFace = PIXEL
	t.TextSize = size
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Size = box
	t.Position = pos
	t.Parent = parent
	stroke(t, 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Contextual)
	return t
end

-- Gleam: white band in a UIGradient, Offset swept from -1 to 1, then a pause
local function gleam(target: GuiObject, sweep: number, pause: number, width: number)
	local g = Instance.new("UIGradient")
	local half = width / 2
	-- White text can't get brighter, so the band is a warm tint that slides across
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5 - half, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 236, 120)),
		ColorSequenceKeypoint.new(0.5 + half, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
	})
	g.Rotation = 20
	g.Offset = Vector2.new(-1, 0)
	g.Parent = target
	task.spawn(function()
		while g.Parent do
			g.Offset = Vector2.new(-1, 0)
			tween(g, sweep, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear).Completed:Wait()
			task.wait(pause)
		end
	end)
end

-- Smooth: UIScale grow on hover, shrink on press
local function smooth(button: GuiButton)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local hovered = false
	button.MouseEnter:Connect(function()
		hovered = true
		tween(scale, 0.12, { Scale = V.smoothHover })
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		tween(scale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	button.MouseButton1Down:Connect(function()
		tween(scale, 0.08, { Scale = V.smoothPress })
	end)
	button.MouseButton1Up:Connect(function()
		tween(scale, 0.15, { Scale = if hovered then V.smoothHover else 1 }, Enum.EasingStyle.Back)
	end)
end

-- Burst: particles fly out from behind the button on click
local function burst(button: GuiButton, layer: Instance)
	button.Activated:Connect(function()
		local centre = button.AbsolutePosition + button.AbsoluteSize / 2
		local reach = button.AbsoluteSize.Y * V.burstReach + button.AbsoluteSize.X / 2
		for i = 1, V.burstCount do
			local angle = math.rad((i - 1) * 360 / V.burstCount)
			local size = math.random(V.burstMin, V.burstMax)
			local p = frame(
				layer,
				"Particle",
				UDim2.fromOffset(size, size),
				UDim2.fromOffset(centre.X, centre.Y),
				Color3.fromRGB(235, 40, 70)
			)
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Rotation = math.random(0, 90)
			p.ZIndex = 0
			corner(p, 6)
			local target = centre + Vector2.new(math.cos(angle), math.sin(angle)) * reach
			-- Fly out fast, but shrink and fade late so the cubes stay big and solid most of the way
			tween(p, V.burstTime, {
				Position = UDim2.fromOffset(target.X, target.Y),
				Rotation = p.Rotation + 180,
			})
			tween(p, V.burstTime, {
				Size = UDim2.fromOffset(0, 0),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(V.burstTime, function()
				p:Destroy()
			end)
		end
	end)
end

-- Jump: hop up once on hover, above clipping (reparented to an overlay while hopping)
local function jump(icon: GuiObject, trigger: GuiButton, overlay: Instance)
	local busy = false
	trigger.MouseEnter:Connect(function()
		if busy then
			return
		end
		busy = true
		local home = icon.Parent
		local homePos = icon.Position
		local abs = icon.AbsolutePosition
		icon.Parent = overlay
		icon.Position = UDim2.fromOffset(abs.X, abs.Y)
		tween(icon, 0.12, { Position = UDim2.fromOffset(abs.X, abs.Y - V.jumpHeight) }).Completed:Wait()
		tween(icon, 0.2, { Position = UDim2.fromOffset(abs.X, abs.Y) }, Enum.EasingStyle.Bounce).Completed:Wait()
		icon.Parent = home
		icon.Position = homePos
		busy = false
	end)
end

-- Spin: continuous rotation
local function spin(obj: GuiObject)
	RunService.RenderStepped:Connect(function(dt)
		obj.Rotation = (obj.Rotation + dt * V.spinDegPerSec) % 360
	end)
end

-- Spring: lean toward the cursor with damping, grow on hover
local function spring(obj: GuiObject)
	local scale = Instance.new("UIScale")
	scale.Parent = obj
	local rot, off = 0, Vector2.zero
	RunService.RenderStepped:Connect(function(dt)
		local mouse = UserInputService:GetMouseLocation()
		local centre = obj.AbsolutePosition + obj.AbsoluteSize / 2
		local d = mouse - centre
		local near = math.abs(d.X) < obj.AbsoluteSize.X and math.abs(d.Y) < obj.AbsoluteSize.Y
		local targetRot = if near then math.clamp(d.X / (obj.AbsoluteSize.X / 2), -1, 1) * V.springTilt else 0
		local targetOff = if near then d.Unit * math.min(d.Magnitude, 6) else Vector2.zero
		local k = 1 - math.exp(-12 * dt)
		rot += (targetRot - rot) * k
		off = off:Lerp(targetOff, k)
		obj.Rotation = rot
		obj.Position = UDim2.new(obj.Position.X.Scale, off.X, obj.Position.Y.Scale, off.Y)
		scale.Scale += ((if near then 1.05 else 1) - scale.Scale) * k
	end)
end

-- Wiggle: swing, settle, rest, repeat
local function wiggle(obj: GuiObject)
	task.spawn(function()
		local a = V.wiggleAngle
		while obj.Parent do
			for _, deg in { a, -a * 0.8, a * 0.5, -a * 0.25, 0 } do
				tween(obj, 0.1, { Rotation = deg }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut).Completed:Wait()
			end
			task.wait(V.wiggleRest)
		end
	end)
end

-- Fall: copies of a picture rain down behind everything inside a clipped card
local function fall(card: GuiObject, make: (parent: Instance, size: number) -> GuiObject)
	card.ClipsDescendants = true
	for i = 1, V.fallCount do
		task.spawn(function()
			task.wait((i - 1) * V.fallTime / V.fallCount)
			while card.Parent do
				local size = math.random(34, 52)
				local b = make(card, size)
				b.Position = UDim2.new(math.random(), -size / 2, 0, -size)
				b.ZIndex = 0
				b.Rotation = math.random(-20, 20)
				local t = V.fallTime * (0.85 + math.random() * 0.3)
				tween(b, t, {
					Position = UDim2.new(b.Position.X.Scale, b.Position.X.Offset, 1, size),
					Rotation = b.Rotation + 40,
				}, Enum.EasingStyle.Linear).Completed:Wait()
				b:Destroy()
			end
		end)
	end
end

------------------------------------------------------------------ content
-- Mold Evolution content for the copied layout. Every price and odd is a placeholder:
-- in the game they come from Config, never from this script.
local SHOP = {
	title = "EXCLUSIVE SHOP",
	egg = { id = "egg_exclusive", name = "EXCLUSIVE EGG" }, -- not in the manifest yet (needs Lord's OK)
	odds = { -- the six spores the egg can hatch; same 20/20/20/20/15/5 layout as the reference
		{ id = "spore_l16_frost_bloom", pct = 20 },
		{ id = "spore_l17_lava_puff", pct = 20 },
		{ id = "spore_l18_mycelian", pct = 20 },
		{ id = "spore_m19_moon_dust", pct = 20 },
		{ id = "spore_m20_starling", pct = 15 },
		{ id = "spore_s23_void_sporeling", pct = 5 },
	},
	packs = { { count = "10x", robux = "2,999" }, { count = "3x", robux = "999" }, { count = "1x", robux = "350" } },
	coins = {
		{ amount = "+100,000 COINS", robux = "99" },
		{ amount = "+200,000 COINS", robux = "199" },
		{ amount = "+500,000 COINS", robux = "299" },
	},
}

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

-- Placeholder art: a labelled frame named exactly the manifest ID (the game swaps in the real
-- picture through Assets.get(id), so nothing here changes when the art lands)
local function art(parent: Instance, id: string, size: UDim2, pos: UDim2, color: Color3): Frame
	local f = frame(parent, id, size, pos, color)
	f.BackgroundTransparency = 0.2
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = id
	t.TextScaled = true
	t.TextWrapped = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = WHITE
	t.Parent = f
	return f
end

local function rainbow(parent: Instance, rotation: number)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 40, 40)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 150, 0)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 235, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(60, 230, 60)),
		ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 220, 255)),
		ColorSequenceKeypoint.new(0.83, Color3.fromRGB(70, 90, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 40, 220)),
	})
	g.Rotation = rotation
	g.Parent = parent
end

local function lime(parent: Instance)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(109, 255, 46)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(216, 255, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 230, 0)),
	})
	g.Parent = parent
end

local function button(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Parent = parent
	return b
end

------------------------------------------------------------------ build
local overlay = frame(gui, "Overlay", UDim2.fromScale(1, 1), UDim2.new(), BLACK)
overlay.BackgroundTransparency = 1
overlay.ZIndex = 10

-- Panel 820x530
local panel = frame(gui, "Panel", UDim2.fromOffset(820, 530), UDim2.new(0.5, 0, 0.5, -60), Color3.fromRGB(43, 43, 43))
panel.AnchorPoint = Vector2.new(0.5, 0.5)
stroke(panel, 6, BLACK)

local header = frame(panel, "Header", UDim2.fromOffset(712, 96), UDim2.new(), WHITE)
stroke(header, 4, BLACK)
rainbow(header, 0)
label(header, SHOP.title, 40, UDim2.new(), UDim2.fromScale(1, 1))

local close = button(panel, "Close", UDim2.fromOffset(96, 96), UDim2.fromOffset(712, 0), Color3.fromRGB(255, 108, 245))
stroke(close, 4, BLACK)
vgradient(close, Color3.fromRGB(255, 108, 245), Color3.fromRGB(212, 0, 212))
label(close, "X", 48, UDim2.new(), UDim2.fromScale(1, 1))
smooth(close)

-- Wiggle basket badge (121x121 over the panel corner)
local basket =
	art(panel, "ui_store", UDim2.fromOffset(121, 121), UDim2.fromOffset(-44, -50), Color3.fromRGB(255, 70, 130))
basket.ZIndex = 5
wiggle(basket)

-- Featured card: Exclusive Egg
local card = frame(panel, "Featured", UDim2.fromOffset(792, 222), UDim2.fromOffset(8, 106), WHITE)
stroke(card, 4, BLACK)
rainbow(card, 30)
fall(card, function(parent, size)
	local mini = art(parent, SHOP.egg.id, UDim2.fromOffset(size, size), UDim2.new(), Color3.fromRGB(255, 200, 40))
	mini.BackgroundTransparency = V.fallTransparency
	local text = mini:FindFirstChildOfClass("TextLabel")
	if text then
		text.TextTransparency = V.fallTransparency
	end
	return mini
end)
local title = label(card, SHOP.egg.name, 28, UDim2.fromOffset(186, 8), UDim2.fromOffset(400, 30))
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 4
gleam(title, V.gleamSweepTitle, V.gleamPause, V.gleamWidth)

-- Spring egg (163x164), inside a slot so the spring offset is relative to its home
local eggSlot = frame(card, "EggSlot", UDim2.fromOffset(163, 164), UDim2.fromOffset(10, 34), BLACK)
eggSlot.BackgroundTransparency = 1
local egg = art(eggSlot, SHOP.egg.id, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 190, 40))
egg.ZIndex = 5
stroke(egg, 3, BLACK)
spring(egg)

-- Odds tiles: four small, one medium, one big with spinning rays (bottoms line up)
local TILE = { { 186, 80, 70 }, { 264, 80, 70 }, { 342, 80, 70 }, { 420, 80, 70 }, { 508, 50, 100 }, { 636, 24, 126 } }
for i, o in SHOP.odds do
	local x, y, s = TILE[i][1], TILE[i][2], TILE[i][3]
	local big = i == #SHOP.odds
	local tile = frame(
		card,
		"Odds" .. i,
		UDim2.fromOffset(s, s),
		UDim2.fromOffset(x, y),
		if big then WHITE elseif i == 5 then Color3.fromRGB(30, 40, 120) else Color3.fromRGB(20, 70, 40)
	)
	tile.BackgroundTransparency = if big then 0 else 0.35
	tile.ClipsDescendants = true
	tile.ZIndex = 3
	stroke(tile, 3, BLACK)
	if big then
		rainbow(tile, 45)
		local rays = frame(tile, "Rays", UDim2.fromOffset(174, 174), UDim2.fromScale(0.5, 0.5), WHITE)
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.BackgroundTransparency = 1
		rays.ZIndex = 3
		for k = 0, 7 do
			local ray = frame(rays, "Ray", UDim2.fromOffset(14, 174), UDim2.fromScale(0.5, 0.5), WHITE)
			ray.AnchorPoint = Vector2.new(0.5, 0.5)
			ray.Rotation = k * 22.5
			ray.BackgroundTransparency = 0.45
			ray.ZIndex = 3
		end
		spin(rays)
	end
	local pic = art(tile, o.id, UDim2.fromScale(0.85, 0.85), UDim2.fromScale(0.075, 0.12), Color3.fromRGB(230, 200, 40))
	pic.BackgroundTransparency = 1
	pic.ZIndex = 4
	local pct =
		label(card, o.pct .. "%", if big then 15 else 11, UDim2.fromOffset(x + 2, y - 6), UDim2.fromOffset(50, 14))
	pct.TextXAlignment = Enum.TextXAlignment.Left
	pct.ZIndex = 6
end

-- Buy row: [gift][price] x3. Gift: smooth on the button, jump on the icon (above clipping)
local BUY = { 186, 392, 598 }
for i, p in SHOP.packs do
	local x, y = BUY[i], 164
	local gift =
		button(card, "Gift" .. i, UDim2.fromOffset(40, 40), UDim2.fromOffset(x, y), Color3.fromRGB(255, 0, 230))
	gift.ClipsDescendants = true
	gift.ZIndex = 5
	stroke(gift, 3, BLACK)
	local icon = art(gift, "ui_store", UDim2.fromOffset(26, 26), UDim2.fromOffset(7, 7), WHITE)
	icon.BackgroundTransparency = 0
	icon.ZIndex = 6
	smooth(gift)
	jump(icon, gift, overlay)

	local price = button(card, "Buy" .. i, UDim2.fromOffset(150, 40), UDim2.fromOffset(x + 46, y), WHITE)
	price.ZIndex = 5
	stroke(price, 3, BLACK)
	lime(price)
	label(price, "R$ " .. p.robux, 16, UDim2.new(), UDim2.fromScale(1, 1)).ZIndex = 6
	smooth(price)
	local tag = label(card, p.count, 11, UDim2.fromOffset(x + 168, y - 10), UDim2.fromOffset(30, 12))
	tag.ZIndex = 6
end

-- Coin packs
for i, c in SHOP.coins do
	local k = button(panel, "Coins" .. i, UDim2.fromOffset(258, 176), UDim2.fromOffset(8 + (i - 1) * 266, 338), WHITE)
	k.ClipsDescendants = true
	stroke(k, 4, BLACK)
	rainbow(k, ({ 30, 150, 240 })[i])
	label(k, c.amount, 17, UDim2.fromOffset(0, 10), UDim2.new(1, 0, 0, 18))
	art(k, "ui_coins", UDim2.fromOffset(116, 86), UDim2.fromOffset(71, 36), Color3.fromRGB(255, 190, 40))
	local bar = frame(k, "Price", UDim2.fromOffset(222, 38), UDim2.fromOffset(18, 126), WHITE)
	stroke(bar, 3, BLACK)
	lime(bar)
	label(bar, "R$ " .. c.robux, 17, UDim2.new(), UDim2.fromScale(1, 1))
	smooth(k)
end

-- Stud SHOP button with smooth + burst + gleam (from the stud button note)
local shop =
	button(gui, "StudShopButton", UDim2.fromOffset(300, 100), UDim2.new(0.5, -150, 1, -130), Color3.fromRGB(90, 4, 8))
corner(shop, 15)
stroke(shop, 4, BLACK)
local face = frame(shop, "Face", UDim2.new(1, 0, 0, 95), UDim2.new(), WHITE)
corner(face, 15)
vgradient(face, Color3.fromRGB(255, 20, 20), Color3.fromRGB(255, 147, 147))
local rim = stroke(face, 3, WHITE)
vgradient(rim, Color3.fromRGB(255, 201, 201), Color3.fromRGB(255, 0, 0))
local shopText = label(face, "SHOP", 48, UDim2.fromOffset(0, -3), UDim2.fromScale(1, 1))
gleam(shopText, V.gleamSweepButton, V.gleamPause, 0.2)
smooth(shop)
burst(shop, gui)
