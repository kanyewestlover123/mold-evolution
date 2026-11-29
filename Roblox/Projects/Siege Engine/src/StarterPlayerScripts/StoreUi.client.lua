--!strict
-- Store (S9; rebuilt 2026-11-18 to look like TFFA's Shop, no studs).
-- Presentation and requests only. Roblox prompts and every grant are server owned.
-- Sections, top to bottom (like TFFA): Featured (the lucky throws: 500x, 3 x 100x,
-- 100x), Boosts (Server Luck, Summon Rain, Seed Pack), Gamepasses. Every paid
-- random item has an ODDS button. Look and sizes: Config.ShopLook.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(RS:WaitForChild("Config"))
local Popup = require(RS:WaitForChild("PopupPresentation"))
local GM = require(RS:WaitForChild("GameMath"))
local LM = require(RS:WaitForChild("LaunchMath"))
local Ui = require(RS:WaitForChild("UiKit"))
local Look = require(RS:WaitForChild("ShopLook"))
local Juice = require(RS:WaitForChild("Juice"))
local Plants = require(RS:WaitForChild("PlantModels"))
local Seeds = require(RS:WaitForChild("SeedModels"))
local me = Players.LocalPlayer
local remotes = RS:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Game")
local A, UI, L, M = Config.StoreArt, Config.UI, Config.ShopLook, Config.Monetization
local WHITE = Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "StoreGui", false, true, 8
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local panel, body, close = Look.window(gui, "Store", "Store", Vector2.new(L.Width, L.Height), Vector2.new(0.92, 0.86))
local list = Instance.new("ScrollingFrame")
list.Name, list.BackgroundTransparency, list.BorderSizePixel = "List", 1, 0
list.Position, list.Size = UDim2.fromOffset(L.Pad, L.Pad), UDim2.new(1, -L.Pad * 2 + 6, 1, -L.Pad * 2)
list.CanvasSize, list.ScrollBarThickness, list.ScrollingDirection = UDim2.new(), 6, Enum.ScrollingDirection.Y
list.ScrollBarImageColor3 = L.SectionLine
list.ZIndex, list.Parent = 11, body

-- the menu tile on the left of the screen stays the HUD's stud tile
local nav = Ui.button(
	gui,
	"Store",
	A.Color,
	UDim2.fromOffset(Config.ProgressArt.NavWidth, Config.ProgressArt.NavHeight),
	UDim2.new(0, 12, Config.ProgressArt.NavY, Config.ProgressArt.NavHeight * 1.5 + Config.ProgressArt.NavGap * 2)
)
nav.Name = "StoreButton"
Ui.navigation(nav, 4)

local buttons: { [string]: GuiObject } = {}
local canPress = Ui.cooldown()
local oddsKey: string? = nil
local selectedBand, bestCase = 1, false
local builtWidth = -1
local readyLabel: TextLabel? = nil

-- the lucky throw offers in the Featured card, in order: LUCK, throws per purchase
local LUCKY = {
	{ key = "MegaLuckThrow", luck = M.MegaLuck, throws = M.MegaLuckThrowsPerPurchase },
	{ key = "LuckyThrowBundle", luck = M.LuckyThrowLuck, throws = M.LuckyBundleThrows },
	{ key = "LuckyThrow", luck = M.LuckyThrowLuck, throws = M.LuckyThrowsPerPurchase },
}
local function luckOf(key: string?): number
	return if key == "MegaLuckThrow" then M.MegaLuck else M.LuckyThrowLuck
end
local function isLucky(key: string?): boolean
	return key == "MegaLuckThrow" or key == "LuckyThrowBundle" or key == "LuckyThrow"
end
local function furthest()
	return GM.rollBand(Config, LM.bandAt(Config.Bands, tonumber(me:GetAttribute("BestThrow")) or 0))
end
local function plural(n: number): string
	return tostring(n) .. (if n == 1 then " throw" else " throws")
end
local function readyText(): string
	local mega = tonumber(me:GetAttribute("MegaLuckThrows")) or 0
	local lucky = tonumber(me:GetAttribute("LuckyThrows")) or 0
	if mega + lucky == 0 then
		return "No lucky throws ready"
	end
	local parts = {}
	if mega > 0 then
		table.insert(parts, M.MegaLuck .. "x: " .. mega)
	end
	if lucky > 0 then
		table.insert(parts, M.LuckyThrowLuck .. "x: " .. lucky)
	end
	return "Ready  " .. table.concat(parts, "  ·  ")
end

local rebuild: () -> ()

local function buyRequest(kind: string, key: string)
	if me:GetAttribute("Pass_" .. key) == true then
		return
	end
	if canPress() then
		remote:FireServer("Buy", { kind = kind, key = key })
	end
end

local function refresh()
	for key, b in buttons do
		local owned = me:GetAttribute("Pass_" .. key) == true
		local def = GM.pass(Config, key) or GM.product(Config, key)
		Look.setPrice(b, def.Robux, owned)
	end
	if readyLabel and readyLabel.Parent then
		readyLabel.Text = readyText()
	end
end

local function openOdds(key: string)
	oddsKey = key
	selectedBand = furthest()
	bestCase = false
	rebuild()
	list.CanvasPosition = Vector2.new()
end

----------------------------------------------------------------------
-- Odds (every paid random item)
----------------------------------------------------------------------
local function oddsView()
	local key = oddsKey :: string
	local pack = key == "SeedPack"
	local band = if pack then furthest() else selectedBand
	local zone = Config.Bands[band]
	local half = UDim2.new(0.5, -6, 0, L.ButtonHeight)
	Look.button(
		list,
		"Back",
		"< Store",
		L.Cards.WeatherSummon,
		UDim2.fromOffset(130, L.ButtonHeight),
		UDim2.fromOffset(2, 2)
	).Activated
		:Connect(function()
			oddsKey = nil
			rebuild()
		end)
	local seed = tonumber(me:GetAttribute("BallIndex")) or 1
	local seedDef = Config.Seeds[seed] or Config.Seeds[1]
	local def = GM.product(Config, key)
	local title = if pack
		then "Seed Pack: each of " .. M.PackPlants .. " plants"
		else luckOf(key) .. "x Luck: " .. seedDef.Name
	Look.text(list, "OddsTitle", title, UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 60), L.Gold, 2.5)
	Look.text(
		list,
		"OddsZone",
		(if zone.Emoji then zone.Emoji .. " " else "") .. zone.Name,
		UDim2.new(1, -8, 0, 28),
		UDim2.fromOffset(4, 96)
	)
	local y = 132
	if not pack then
		Look.button(list, "PreviousZone", "< Zone", L.Cards.WeatherSummon, half, UDim2.fromOffset(2, y)).Activated
			:Connect(function()
				selectedBand = math.max(1, selectedBand - 1)
				rebuild()
			end)
		Look.button(list, "NextZone", "Zone >", L.Cards.WeatherSummon, half, UDim2.new(0.5, 4, 0, y)).Activated
			:Connect(function()
				selectedBand = math.min(#Config.Bands, selectedBand + 1)
				selectedBand = GM.rollBand(Config, selectedBand)
				rebuild()
			end)
		y += L.ButtonHeight + 8
		Look.button(
			list,
			"OddsConditions",
			if bestCase then "Perfect + zone end" else "Normal + zone start",
			L.Cards.DoubleTraining,
			half,
			UDim2.fromOffset(2, y)
		).Activated
			:Connect(function()
				bestCase = not bestCase
				rebuild()
			end)
		-- which lucky throw: 500x / 3 x 100x / 100x
		Look.button(list, "OddsLuck", def.Name, L.Cards.Featured, half, UDim2.new(0.5, 4, 0, y)).Activated
			:Connect(function()
				for i, offer in LUCKY do
					if offer.key == key then
						oddsKey = LUCKY[i % #LUCKY + 1].key
						break
					end
				end
				rebuild()
			end)
		y += L.ButtonHeight + 8
	end
	local serverLuck = tonumber(Workspace:GetAttribute("ServerLuck")) or 1
	local odds
	if pack then
		odds = GM.packOdds(Config, band)
	elseif bestCase then
		local finish = LM.bandEnd(Config.Bands, band, Config.Map.ValleyLength) - 0.01
		odds = GM.seedOdds(Config, seed, band, LM.zoneLuck(Config, finish), true, luckOf(key) * serverLuck)
	else
		odds = GM.seedOdds(Config, seed, band, 1, false, luckOf(key) * serverLuck)
	end
	local context = if pack
		then "Furthest zone from your best throw. " .. M.PackLuck .. "x luck per plant."
		else "Current server luck: " .. serverLuck .. "x. Actual odds depend on your landing and Perfect."
	Look.text(list, "OddsContext", context, UDim2.new(1, -8, 0, 46), UDim2.fromOffset(4, y), L.Note, 0)
	y += 54
	for _, entry in odds.plants do
		local row = Look.text(
			list,
			entry.id,
			entry.name .. "  " .. string.format("%.4f%%", entry.chance * 100),
			UDim2.new(1, -8, 0, A.OddsLineHeight),
			UDim2.fromOffset(4, y)
		)
		row.TextXAlignment = Enum.TextXAlignment.Left
		y += A.OddsLineHeight + 4
	end
	Look.text(
		list,
		"MutationNote",
		"Plant odds only. Cosmetic and weather mutations roll separately. Luck changes plants, never distance.",
		UDim2.new(1, -8, 0, 60),
		UDim2.fromOffset(4, y),
		L.Note,
		0
	)
	y += 70
	local buy = Look.buy(list, def.Robux, UDim2.new(1, -8, 0, L.ButtonHeight + 4), UDim2.fromOffset(4, y))
	buy.Name = "BuyFromOdds"
	buy.Activated:Connect(function()
		buyRequest("Product", key)
	end)
	list.CanvasSize = UDim2.fromOffset(0, y + L.ButtonHeight + L.Gap + 8)
end

----------------------------------------------------------------------
-- The main page
----------------------------------------------------------------------
local function featured(y: number): number
	local h = L.FeaturedHeight
	local card = Look.card(list, "Featured", L.Cards.Featured, UDim2.new(1, -4, 0, h), UDim2.fromOffset(2, y))
	Look.sparkles(card)
	local title =
		Look.text(card, "Title", "LUCKY THROWS", UDim2.new(1, -140, 0, 36), UDim2.fromOffset(16, 12), L.Gold, 3)
	title.TextXAlignment = Enum.TextXAlignment.Left
	Look.pill(card, "Odds", "ODDS", L.DarkPill, UDim2.fromOffset(96, 34), UDim2.new(1, -110, 0, 14), true).Activated
		:Connect(function()
			openOdds("MegaLuckThrow")
		end)
	Look.seedPicture(card, Seeds, #Config.Seeds, UDim2.fromOffset(118, 118), UDim2.fromOffset(10, 52))
	local blurb = Look.text(
		card,
		"Blurb",
		"Rarer plants on your next throws!",
		UDim2.new(1, -148, 0, 52),
		UDim2.fromOffset(138, 58)
	)
	blurb.TextXAlignment = Enum.TextXAlignment.Left
	readyLabel =
		Look.text(card, "LuckyCount", readyText(), UDim2.new(1, -148, 0, 30), UDim2.fromOffset(138, 116), WHITE, 2);
	(readyLabel :: TextLabel).TextXAlignment = Enum.TextXAlignment.Left
	local top = h - 106
	for i, offer in LUCKY do
		local def = GM.product(Config, offer.key)
		local col = Instance.new("Frame")
		col.Name = offer.key
		col.BackgroundTransparency = 1
		col.Size = UDim2.new(1 / 3, -12, 0, 98)
		col.Position = UDim2.new((i - 1) / 3, 8, 0, top)
		col.ZIndex = card.ZIndex + 1
		col.Parent = card
		Look.text(col, "Luck", offer.luck .. "x", UDim2.new(1, 0, 0, 28), UDim2.new(), L.Gold, 2.5)
		Look.text(col, "Throws", plural(offer.throws), UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 28), WHITE, 2)
		local b = Look.buy(col, def.Robux, UDim2.new(1, 0, 0, L.ButtonHeight), UDim2.fromOffset(0, 50))
		b.Activated:Connect(function()
			buyRequest("Product", offer.key)
		end)
		buttons[offer.key] = b
	end
	return y + h + L.Gap
end

local function passCard(def: any, size: UDim2, pos: UDim2)
	local h = L.PassHeight
	local card = Look.card(list, def.Key, L.Cards[def.Key] or L.Cards.DoubleMoney, size, pos)
	local name = Look.text(card, "Name", def.Name, UDim2.new(1, -28, 0, 30), UDim2.fromOffset(14, 10), WHITE, 3)
	name.TextXAlignment = Enum.TextXAlignment.Left
	Look.icon(card, L.Icons[def.Key] or "⭐", 92, UDim2.fromOffset(12, 48))
	if L.Chips[def.Key] then
		Look.pill(card, "Chip", L.Chips[def.Key], L.DarkPill, UDim2.fromOffset(48, 26), UDim2.fromOffset(62, 120))
	end
	Look.text(card, "Description", def.Text, UDim2.new(1, -130, 0, 60), UDim2.fromOffset(116, 46))
	local b = Look.buy(card, def.Robux, UDim2.new(1, -130, 0, 44), UDim2.fromOffset(116, h - 56))
	b.Activated:Connect(function()
		buyRequest("Pass", def.Key)
	end)
	buttons[def.Key] = b
end

local function boostCard(def: any, size: UDim2, pos: UDim2)
	local h = L.BoostHeight
	local card = Look.card(list, def.Key, L.Cards[def.Key] or L.Cards.ServerLuck, size, pos)
	Look.pill(card, "Tag", L.Tags[def.Key] or def.Name, L.DarkPill, UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 10))
	Look.text(card, "Name", def.Name, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 44), WHITE, 2.5)
	Look.icon(card, L.Icons[def.Key] or "⭐", 84, UDim2.new(0.5, -42, 0, 76))
	if def.Key == "SeedPack" then
		Look.pill(card, "Odds", "ODDS", L.DarkPill, UDim2.fromOffset(64, 28), UDim2.new(1, -72, 0, 78), true).Activated
			:Connect(function()
				openOdds("SeedPack")
			end)
	end
	local b =
		Look.buy(card, def.Robux, UDim2.new(1, -16, 0, L.ButtonHeight), UDim2.fromOffset(8, h - L.ButtonHeight - 10))
	b.Activated:Connect(function()
		buyRequest("Product", def.Key)
	end)
	buttons[def.Key] = b
end

-- lays cards out in rows of `columns`; returns the y under the last row
local function grid(defs: { any }, columns: number, height: number, y: number, make: (any, UDim2, UDim2) -> ()): number
	for i, def in defs do
		local col = (i - 1) % columns
		local row = math.floor((i - 1) / columns)
		make(
			def,
			UDim2.new(1 / columns, -L.Gap + L.Gap / columns - 3, 0, height),
			UDim2.new(col / columns, 2 + col * L.Gap / columns, 0, y + row * (height + L.Gap))
		)
	end
	return y + math.ceil(#defs / columns) * (height + L.Gap)
end

rebuild = function()
	list:ClearAllChildren()
	table.clear(buttons)
	readyLabel = nil
	builtWidth = list.AbsoluteSize.X
	if oddsKey then
		oddsView()
		refresh()
		return
	end
	local width = list.AbsoluteSize.X
	local y = 2
	y = Look.section(list, "Featured", y)
	y = featured(y)
	y = Look.section(list, "Boosts", y)
	local boosts = {}
	for _, def in M.Products do
		if not isLucky(def.Key) then
			table.insert(boosts, def)
		end
	end
	y = grid(boosts, if width > L.ThreeColumns then 3 else 2, L.BoostHeight, y, boostCard)
	y = Look.section(list, "Gamepasses", y)
	y = grid(M.Passes, if width > L.TwoColumns then 2 else 1, L.PassHeight, y, passCard)
	Look.text(
		list,
		"FairPlay",
		"Paid luck changes plants, never distance. Purchases are optional.",
		UDim2.new(1, -8, 0, 40),
		UDim2.fromOffset(4, y),
		L.Note,
		0
	)
	list.CanvasSize = UDim2.fromOffset(0, y + 52)
	refresh()
end

local function open(on: boolean, key: string?)
	panel.Visible = on
	me:SetAttribute("StoreOpen", on)
	if on then
		me:SetAttribute("MenuRequested", "Store")
		oddsKey = nil
		if key then
			openOdds(key)
		else
			rebuild()
		end
		Ui.popIn(panel)
	end
end
nav.Activated:Connect(function()
	open(not panel.Visible)
end)
close.Activated:Connect(function()
	open(false)
end)
me:GetAttributeChangedSignal("MenuRequested"):Connect(function()
	if me:GetAttribute("MenuRequested") ~= "Store" and panel.Visible then
		open(false)
	end
end)
-- the luck popups' ODDS button opens the Store on that offer's odds
me:GetAttributeChangedSignal("StoreOddsKey"):Connect(function()
	local key = me:GetAttribute("StoreOddsKey")
	if typeof(key) == "string" and GM.product(Config, key) then
		me:SetAttribute("StoreOddsKey", nil)
		open(true, key)
	end
end)
for _, attr in
	{
		"LuckyThrows",
		"MegaLuckThrows",
		"FavoriteLuckThrows",
		"BallIndex",
		"BestThrow",
		"Pass_DoubleMoney",
		"Pass_DoubleTraining",
		"Pass_ExtraThrow",
		"Pass_ExtraSlots",
	}
do
	me:GetAttributeChangedSignal(attr):Connect(function()
		if panel.Visible then
			if oddsKey then
				rebuild()
			else
				refresh()
			end
		end
	end)
end
Workspace:GetAttributeChangedSignal("ServerLuck"):Connect(function()
	if panel.Visible and oddsKey then
		rebuild()
	end
end)

----------------------------------------------------------------------
-- Status lines: server luck boost and lucky throws ready
----------------------------------------------------------------------
local function status(name: string, top: number, height: number, color: Color3): TextLabel
	local t = Ui.label(gui, "", color, UDim2.new(1, -24, 0, height), UDim2.new(0.5, 0, 0, top), 2)
	t.Name, t.ZIndex, t.TextWrapped = name, 12, true
	t.AnchorPoint = Vector2.new(0.5, 0)
	return t
end
local boost = status("ServerBoost", Config.PopupArt.StatusTop, Config.PopupArt.StatusHeight, Config.Colors.TextWhite)
boost.BackgroundColor3, boost.BackgroundTransparency = UI.Green, 1
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(Config.WeatherArt.BannerWidth, A.BoostHeight)
limit.Parent = boost
Ui.corner(boost, UI.ButtonRadius)
local ready = status("LuckyReady", A.StatusTop, A.StatusHeight, A.Gold)
ready.Size = UDim2.new(0.7, 0, 0, A.StatusHeight)
local luckyUntil, luckyShown = 0, M.LuckyThrowLuck
local function enqueue(value)
	Popup.Push({ title = value, priority = Config.PopupArt.RewardPriority })
end
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Purchased" then
		enqueue("Purchased: " .. data.name)
		Juice.confetti({ UI.Gold, UI.Green, Color3.new(1, 1, 1), UI.Blue }, Config.MomentJuice.LevelUpConfetti)
		Juice.flash(UI.Gold, 0.3, 0.35)
	end -- 2026-11-19: the +1 Seed plant gets its own card after the reveal (CritterUi)
end)

----------------------------------------------------------------------
-- Seed packs show the three plants the server grew (no extra reveal or roll)
----------------------------------------------------------------------
local packPanel, packBody, packClose =
	Look.window(gui, "SeedPackResults", "Seed Pack", Vector2.new(L.Width, L.Height), Vector2.new(0.92, 0.86))
local packList = Instance.new("ScrollingFrame")
packList.Name, packList.BackgroundTransparency, packList.BorderSizePixel = "Results", 1, 0
packList.Position, packList.Size = UDim2.fromOffset(L.Pad, L.Pad), UDim2.new(1, -L.Pad * 2 + 6, 1, -L.Pad * 2)
packList.ScrollingDirection, packList.ScrollBarThickness, packList.ZIndex = Enum.ScrollingDirection.Y, 6, 11
packList.Parent = packBody
local packCount = 0
local function showPack(data)
	if not packPanel.Visible then
		open(false)
		me:SetAttribute("MenuRequested", "Store")
		me:SetAttribute("StoreOpen", true)
		packPanel.Visible = true
		packList:ClearAllChildren()
		packCount = 0
	end
	local def = GM.critter(Config, data.species)
	if not def then
		return
	end
	local rowHeight = A.RowHeight - 60
	local row = Look.card(
		packList,
		"Plant" .. data.id,
		L.Cards.SeedPack,
		UDim2.new(1, -4, 0, rowHeight),
		UDim2.fromOffset(2, packCount * (rowHeight + L.Gap))
	)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(130, rowHeight - 8)
	vp.Position = UDim2.fromOffset(4, 4)
	vp.ZIndex = row.ZIndex + 1
	vp.Parent = row
	local world = Instance.new("WorldModel")
	world.Parent = vp
	local model = Plants.build(Config, def, GM.mutation(Config, data.mutation), 3, GM.mutation(Config, data.weather))
	Plants.setEyes(model, true)
	model.Parent = world
	local cf, size = model:GetBoundingBox()
	local extent = math.max(size.X, size.Y, size.Z)
	local camera = Instance.new("Camera")
	camera.FieldOfView = Config.ProgressArt.PreviewFov
	camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(extent * 0.3, extent * 0.12, -extent * 1.9), cf.Position)
	camera.Parent = vp
	vp.CurrentCamera = camera
	local name = Look.text(
		row,
		"PlantName",
		GM.mutationName(Config, data.mutation) .. " " .. GM.mutationName(Config, data.weather) .. " " .. def.Name,
		UDim2.new(1, -150, 0, 56),
		UDim2.fromOffset(140, 18),
		WHITE,
		3
	)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local where = Look.text(
		row,
		"Rarity",
		if data.where == "Sold" then "Sold: inventory full" else "In My Plants",
		UDim2.new(1, -150, 0, 40),
		UDim2.fromOffset(140, 84),
		WHITE,
		2.5
	) -- S10: no rarity words shown
	where.TextXAlignment = Enum.TextXAlignment.Left
	packCount += 1
	packList.CanvasSize = UDim2.fromOffset(0, packCount * (rowHeight + L.Gap))
end
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Caught" and data.source == "Pack" then
		showPack(data)
	end
end)
local function closePack()
	packPanel.Visible = false
	packList:ClearAllChildren()
	me:SetAttribute("StoreOpen", panel.Visible)
end
packClose.Activated:Connect(closePack)
me:GetAttributeChangedSignal("MenuRequested"):Connect(function()
	if me:GetAttribute("MenuRequested") ~= "Store" and packPanel.Visible then
		closePack()
	end
end)
remotes:WaitForChild("Launch").OnClientEvent:Connect(function(kind, data)
	if kind == "Shot" and data.userId == me.UserId and data.lucky then
		luckyUntil = Workspace:GetServerTimeNow() + A.LuckySeconds
		luckyShown = tonumber(data.luckyLuck) or M.LuckyThrowLuck
		if luckyShown <= 0 then
			luckyShown = M.LuckyThrowLuck
		end
	end
end)

RunService.Heartbeat:Connect(function()
	local busy = me:GetAttribute("CameraBusy") == true
		or me:GetAttribute("ThrowPresentationBusy") == true
		or me:GetAttribute("Training") == true
	nav.Visible = not busy and me:GetAttribute("UiBusy") ~= true
	-- phone turned or window resized: lay the cards out again for the new width
	if panel.Visible and math.abs(list.AbsoluteSize.X - builtWidth) > 2 then
		rebuild()
	end
	local time = Workspace:GetServerTimeNow()
	local popupOn = me:GetAttribute("PopupActive") == true
	boost.Size = UDim2.new(
		1,
		if Ui.shortScreen(gui.AbsoluteSize.Y) then -Config.PopupArt.ShortStatusMargin else -24,
		0,
		Config.PopupArt.StatusHeight
	)
	local ends = tonumber(Workspace:GetAttribute("ServerLuckEnds")) or 0
	local multiplier = tonumber(Workspace:GetAttribute("ServerLuck")) or 1
	boost.Visible = multiplier > 1 and ends > time and me:GetAttribute("UiBusy") ~= true and not busy and not popupOn
	local seconds = math.max(0, math.ceil(ends - time))
	boost.Text = multiplier
		.. "x SERVER LUCK by "
		.. tostring(Workspace:GetAttribute("ServerLuckBy") or "")
		.. "  "
		.. string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	ready.Position =
		UDim2.new(0.5, 0, 0, Config.ProgressArt.QuestTop + Config.ProgressArt.QuestHeight + Config.PopupArt.LuckyGap)
	local mega = tonumber(me:GetAttribute("MegaLuckThrows")) or 0
	local lucky = tonumber(me:GetAttribute("LuckyThrows")) or 0
	local fav = tonumber(me:GetAttribute("FavoriteLuckThrows")) or 0 -- 2026-11-19: the free Favorite throw
	ready.Visible = (mega + lucky + fav > 0 or luckyUntil > time)
		and me:GetAttribute("UiBusy") ~= true
		and not busy
		and not popupOn
	if luckyUntil > time then
		ready.Text = luckyShown .. "x LUCK!"
	elseif fav > 0 then
		ready.Text = "Next throw: " .. Config.Favorite.Luck .. "x LUCK (FREE)"
	elseif mega > 0 then
		ready.Text = "Next throw: " .. M.MegaLuck .. "x LUCK (" .. mega .. " ready)"
	else
		ready.Text = "Next throw: " .. M.LuckyThrowLuck .. "x LUCK (" .. lucky .. " ready)"
	end
end)
