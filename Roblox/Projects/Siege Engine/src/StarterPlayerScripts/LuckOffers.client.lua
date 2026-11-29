--!strict
-- LuckOffers (2026-11-18, Selim, like TFFA): two small luck cards, a little to the
-- top right, in the shape of TFFA's "NEW FOOD UNLOCKED!" card. Small and easy to
-- ignore: tapping anywhere else still throws, and each card goes away by itself
-- after Config.ShopLook.PopupSeconds (the bar along its bottom runs down).
--   * You step onto the throw strip: 500x LUCK on your next throw
--     (Config.LuckOffers.ThrowOffer, 28 Robux).
--   * You walk off the strip without throwing: 100x LUCK for your next 3 throws
--     (Config.LuckOffers.LeaveOffer, 38 Robux).
-- Both show every time, except when you already have a lucky throw ready
-- (SkipWhenReady). They follow the server's ThrowState: Idle -> Aiming when you
-- step on the strip, and Aiming -> Idle only when you leave without throwing
-- (a throw goes Aiming -> Thrown). Buy requests only; the server gives.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Config = require(RS:WaitForChild("Config"))
local GM = require(RS:WaitForChild("GameMath"))
local Ui = require(RS:WaitForChild("UiKit"))
local Look = require(RS:WaitForChild("ShopLook"))
local Seeds = require(RS:WaitForChild("SeedModels"))
local me = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Game")
local L, O, M = Config.ShopLook, Config.LuckOffers, Config.Monetization
local WHITE = Color3.new(1, 1, 1)
local W, H = L.PopupWidth, L.PopupHeight
local BAR = 34 -- title bar height at full size
local MIN_TAP = 44 -- the BUY button never gets shorter than this (phones first)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "LuckOfferGui", false, true, 9
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local canPress = Ui.cooldown()

-- Every piece is laid out at full size (W x H) and scaled by k in fit(), so the
-- card shrinks on short screens without its buttons dropping under thumb size.
type Piece = { obj: GuiObject, x: number, y: number, w: number, h: number, min: number? }
type Card = {
	win: Frame,
	pieces: { Piece },
	body: Frame,
	hint: TextLabel,
	buy: TextButton,
	track: Frame,
	fill: Frame,
	token: number,
	tween: Tween?,
}

local function put(pieces: { Piece }, obj: GuiObject, x: number, y: number, w: number, h: number, min: number?)
	table.insert(pieces, { obj = obj, x = x, y = y, w = w, h = h, min = min })
end

local function card(name: string, key: string, title: string, line: string, luck: number): Card
	local def = GM.product(Config, key)
	local pieces: { Piece } = {}
	local win = Instance.new("Frame")
	win.Name = name
	win.AnchorPoint = Vector2.new(1, 0)
	win.BackgroundColor3 = L.Panel
	win.Visible = false
	win.ZIndex = 10
	win:SetAttribute("Offer", key)
	win.Parent = gui
	Look.corner(win, 14)
	Look.stroke(win, L.Stroke, L.PanelEdge, true)

	local bar = Instance.new("Frame")
	bar.Name = "Header"
	bar.BackgroundColor3 = WHITE
	bar.BorderSizePixel = 0
	bar.ZIndex = 20
	bar.Parent = win
	Look.corner(bar, 14)
	Look.gradient(bar, L.PopupBars[name], 0)
	Look.shine(bar, 14)
	put(pieces, bar, 0, 0, W, BAR)
	local foot = Instance.new("Frame") -- squares the bar's bottom corners
	foot.Name = "HeaderFoot"
	foot.BorderSizePixel = 0
	foot.BackgroundColor3 = WHITE
	foot.AnchorPoint = Vector2.new(0, 1)
	foot.Position = UDim2.fromScale(0, 1)
	foot.Size = UDim2.fromScale(1, 0.4)
	foot.ZIndex = 20
	foot.Parent = bar
	Look.gradient(foot, L.PopupBars[name], 0)
	local heading = Look.text(bar, "Title", title, UDim2.new(), nil, WHITE, 3)
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.ZIndex = 23
	put(pieces, heading, 12, 4, W - 64, BAR - 8)

	-- the X pokes out of the bar's corner a little, like TFFA's
	local close = Look.button(win, "Close", "X", L.Close, UDim2.new(), nil)
	close.ZIndex = 24
	(close:FindFirstChild("Label") :: TextLabel).ZIndex = 26
	put(pieces, close, W - 44, -4, 40, 40, 40)

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.ZIndex = 10
	body.Parent = win
	put(pieces, body, 0, BAR, W, H - BAR)
	local offer = Instance.new("Frame")
	offer.Name = "Offer"
	offer.BackgroundTransparency = 1
	offer.Size = UDim2.fromScale(1, 1)
	offer.ZIndex = 10
	offer.Parent = body
	-- (positions below are inside the body, which starts under the bar)
	local pic = Instance.new("Frame")
	pic.Name = "Picture"
	pic.BackgroundColor3 = WHITE
	pic.ZIndex = 11
	pic.Parent = offer
	Look.corner(pic, 12)
	Look.gradient(pic, L.Cards.Featured, 135)
	put(pieces, pic, 10, 10, 88, 88)
	local seed = Look.seedPicture(pic, Seeds, #Config.Seeds, UDim2.fromScale(1, 1), UDim2.new())
	seed.ZIndex = 13
	local kicker = Look.text(offer, "Line", line, UDim2.new(), nil, L.PopupKicker, 0)
	kicker.TextXAlignment = Enum.TextXAlignment.Left
	put(pieces, kicker, 108, 8, W - 118, 18)
	local big = Look.text(offer, "Luck", luck .. "x LUCK", UDim2.new(), nil, L.Gold, 3)
	big.TextXAlignment = Enum.TextXAlignment.Left
	put(pieces, big, 108, 26, W - 118, 32)
	local hint = Look.text(offer, "Hint", "Rarer plants!", UDim2.new(), nil, L.PopupHint, 2)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	put(pieces, hint, 108, 66, W - 244, 26)
	local buy = Look.buy(offer, def.Robux, UDim2.new(), nil)
	put(pieces, buy, W - 124, 56, 114, 50, MIN_TAP)
	buy.Activated:Connect(function()
		if canPress() then
			remote:FireServer("Buy", { kind = "Product", key = key })
		end
	end)

	-- the time-left bar along the bottom (runs down, then the card goes)
	local track = Instance.new("Frame")
	track.Name = "Timer"
	track.BackgroundColor3 = L.PanelEdge
	track.BorderSizePixel = 0
	track.ZIndex = 14
	track.Parent = win
	Look.corner(track, 3)
	put(pieces, track, 14, H - 9, W - 28, 5)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = L.PopupTimer
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 15
	fill.Parent = track
	Look.corner(fill, 3)

	local c: Card = {
		win = win,
		pieces = pieces,
		body = body,
		hint = hint,
		buy = buy,
		track = track,
		fill = fill,
		token = 0,
		tween = nil,
	}
	close.Activated:Connect(function()
		win.Visible = false
	end)
	return c
end

local throwCard = card(
	"ThrowOffer",
	O.ThrowOffer,
	"LUCKY THROW!",
	"ON YOUR NEXT THROW",
	if O.ThrowOffer == "MegaLuckThrow" then M.MegaLuck else M.LuckyThrowLuck
)
local leaveCard = card(
	"LeaveOffer",
	O.LeaveOffer,
	M.LuckyBundleThrows .. " LUCKY THROWS!",
	"FOR YOUR NEXT " .. M.LuckyBundleThrows .. " THROWS",
	M.LuckyThrowLuck
)

-- Size the card for this screen: full size on tall screens, smaller on short
-- ones (never under PopupMinScale), and never wider than the screen.
local function fit(c: Card)
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local k = math.clamp(view.Y / L.PopupFitHeight, L.PopupMinScale, 1)
	k = math.min(k, (view.X - 16) / W)
	local right = L.PopupRight
	if c.win.Name == "ThrowOffer" then
		-- in the corner, clear of the power bar and the "+20" beside it
		right = L.PopupThrowRight
		local meter = Config.Launch.Meter
		local room = view.X - right - (meter.X * view.X + meter.Width / 2 + L.PopupMeterGap)
		if room >= W * L.PopupAimMinScale then -- (a tall portrait screen has no room: keep the size)
			k = math.min(k, room / W)
		end
	end
	for _, p in c.pieces do
		local w, h = p.w * k, p.h * k
		if p.min then
			w, h = math.max(w, p.min), math.max(h, p.min)
		end
		p.obj.Size = UDim2.fromOffset(math.floor(w), math.floor(h))
		p.obj.Position = UDim2.fromOffset(math.floor(p.x * k), math.floor(p.y * k))
	end
	-- keep the button's right edge inside the card when its minimum size wins
	for _, p in c.pieces do
		if p.min and p.obj.Name == "Buy" then
			local over = (p.x * k + p.obj.Size.X.Offset) - (W - 10) * k
			if over > 0 then
				p.obj.Position = UDim2.fromOffset(math.floor(p.x * k - over), math.floor(p.y * k))
			end
		end
	end
	local height = H * k
	-- squeezed beside the power bar (a phone): the BUY button goes under the
	-- LUCK line, full width, and the card grows just enough to hold it
	local compact = k < L.PopupMinScale
	c.hint.Visible = not compact
	if compact then
		local buyH = math.max(50 * k, MIN_TAP)
		c.buy.Size = UDim2.fromOffset(math.floor((W - 118) * k), math.floor(buyH))
		c.buy.Position = UDim2.fromOffset(math.floor(108 * k), math.floor(62 * k))
		height = (BAR + 62 + 16) * k + buyH
		c.body.Size = UDim2.fromOffset(math.floor(W * k), math.floor(height - BAR * k))
		c.track.Position = UDim2.fromOffset(math.floor(14 * k), math.floor(height - 9 * k))
	end
	c.win.Size = UDim2.fromOffset(math.floor(W * k), math.floor(height))
	right = math.max(8, math.min(right, view.X - W * k - 8))
	c.win.Position = UDim2.new(1, -right, 0, L.PopupTop)
end

local function luckReady(): boolean
	return (tonumber(me:GetAttribute("MegaLuckThrows")) or 0)
			+ (tonumber(me:GetAttribute("LuckyThrows")) or 0)
			+ (tonumber(me:GetAttribute("FavoriteLuckThrows")) or 0) -- 2026-11-19
		> 0
end
local function busy(): boolean
	return me:GetAttribute("UiBusy") == true
		or me:GetAttribute("Training") == true
		or me:GetAttribute("CameraBusy") == true
end
local function hide(c: Card)
	c.token += 1
	c.win.Visible = false
	if c.tween then
		c.tween:Cancel()
		c.tween = nil
	end
end
local function hideAll()
	hide(throwCard)
	hide(leaveCard)
end
local function show(c: Card)
	if not O.Enabled or (O.SkipWhenReady and luckReady()) or busy() then
		return
	end
	hideAll()
	c.token += 1
	local token = c.token
	fit(c)
	c.win.Visible = true
	Ui.popIn(c.win)
	c.fill.Size = UDim2.fromScale(1, 1)
	local run = TweenService:Create(
		c.fill,
		TweenInfo.new(L.PopupSeconds, Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(0, 1) }
	)
	c.tween = run
	run:Play()
	task.delay(L.PopupSeconds, function()
		if c.token == token then
			hide(c) -- ignored: it goes by itself
		end
	end)
end

local last = me:GetAttribute("ThrowState")
me:GetAttributeChangedSignal("ThrowState"):Connect(function()
	local state = me:GetAttribute("ThrowState")
	if state == "Aiming" then
		show(throwCard)
	else
		hide(throwCard)
		if last == "Aiming" and state == "Idle" then
			show(leaveCard) -- walked off the strip without throwing
		end
	end
	last = state
end)
-- a menu, training or a reveal takes the screen: the cards go
for _, attr in { "UiBusy", "Training", "CameraBusy" } do
	me:GetAttributeChangedSignal(attr):Connect(function()
		if me:GetAttribute(attr) == true then
			hideAll()
		end
	end)
end
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Purchased" and typeof(data) == "table" then
		if data.key == O.ThrowOffer then
			hide(throwCard)
		elseif data.key == O.LeaveOffer then
			hide(leaveCard)
		end
	end
end)
local camera = Workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		for _, c in { throwCard, leaveCard } do
			if c.win.Visible then
				fit(c)
			end
		end
	end)
end
