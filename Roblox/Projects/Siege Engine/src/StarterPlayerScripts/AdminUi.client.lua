--!strict
-- AdminUi (2026-11-19, Selim): the admin panel. Only admins see the ADMIN button
-- (the server sets IsAdmin; it checks again on every press, so this script can't
-- give anything by itself).
--   PLAYERS (left): who gets it. You by default.
--   GIFT: pick a zone, a plant, a mutation, a weather mutation and how many, then GIFT.
--     The player gets a GIFT! card with the plant and it goes into their My Plants.
--   MONEY & LUCK: add money, add 100x Lucky Throws, reset the favorite reward (testing).
--   SERVER: start a Server Luck Boost or any weather event for everyone.
-- Chunky stud buttons, phones first (every button at least 52 px tall).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Config"))
local GM = require(RS:WaitForChild("GameMath"))
local Ui = require(RS:WaitForChild("UiKit"))
local Format = require(RS:WaitForChild("Format"))
local me = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent
local A, UI = Config.Admin, Config.UI
local WHITE = Color3.new(1, 1, 1)
local ROW = 56 -- button height (px)

if not (A and A.Enabled) then
	return
end

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "AdminGui", false, true, 12
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = me:WaitForChild("PlayerGui")

local canPress = Ui.cooldown()

-- the ADMIN button on the left edge
local open = Ui.button(gui, "ADMIN", A.ButtonColor, UDim2.fromOffset(A.ButtonSize, A.ButtonSize * 0.72))
open.Name = "AdminButton"
open.AnchorPoint = Vector2.new(0, 0.5)
open.Position = UDim2.new(0, Config.ProgressArt.NavMargin, A.ButtonTop, 0)

local panel, _header, close =
	Ui.panel(gui, "AdminPanel", "👑 ADMIN", A.HeaderHeight, Vector2.new(A.Width, A.Height), A.Header)
local body = Instance.new("Frame")
body.Name = "Body"
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(12, A.HeaderHeight + 10)
body.Size = UDim2.new(1, -24, 1, -A.HeaderHeight - 22)
body.Parent = panel

-- left: players
local left = Instance.new("ScrollingFrame")
left.Name = "Players"
left.BackgroundTransparency = 1
left.BorderSizePixel = 0
left.Size = UDim2.new(0.3, -6, 1, 0)
left.ScrollBarThickness = 6
left.AutomaticCanvasSize = Enum.AutomaticSize.Y
left.CanvasSize = UDim2.new()
left.Parent = body
-- right: tabs and the tab's page
local right = Instance.new("Frame")
right.Name = "Right"
right.BackgroundTransparency = 1
right.Position = UDim2.new(0.3, 6, 0, 0)
right.Size = UDim2.new(0.7, -6, 1, 0)
right.Parent = body
local tabs = Instance.new("Frame")
tabs.Name = "Tabs"
tabs.BackgroundTransparency = 1
tabs.Size = UDim2.new(1, 0, 0, ROW)
tabs.Parent = right
local page = Instance.new("ScrollingFrame")
page.Name = "Page"
page.BackgroundTransparency = 1
page.BorderSizePixel = 0
page.Position = UDim2.fromOffset(0, ROW + 10)
page.Size = UDim2.new(1, 0, 1, -ROW - 10)
page.ScrollBarThickness = 6
page.AutomaticCanvasSize = Enum.AutomaticSize.Y
page.CanvasSize = UDim2.new()
page.Parent = right

local function list(parent: Instance, gap: number)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	local pad = Instance.new("UIPadding") -- room for the button lips and outlines
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 8)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 4), UDim.new(0, 10)
	pad.Parent = parent
end
list(left, 8)
list(page, 10)

----------------------------------------------------------------------
-- What's picked
----------------------------------------------------------------------
local MUTS = { "" }
local WEATHERS = { "" }
for i = #Config.Mutations, 1, -1 do -- commonest first
	local m = Config.Mutations[i]
	if not m.Weather then
		table.insert(MUTS, m.Id)
	end
end
for _, m in Config.Mutations do
	if m.Weather then
		table.insert(WEATHERS, m.Id)
	end
end
local state = { tab = "Gift", target = me.UserId, zone = 1, species = nil :: string?, mut = 1, weather = 1, count = 1 }

local render: () -> ()

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local order = 0
local function item(parent: Instance, text: string, color: Color3, onPress: (() -> ())?, height: number?): TextButton
	order += 1
	local b = Ui.button(parent, text, color, UDim2.new(1, 0, 0, height or ROW))
	b.LayoutOrder = order
	if onPress then
		b.Activated:Connect(function()
			if canPress() then
				onPress()
			end
		end)
	end
	return b
end

-- a row of buttons side by side (each `onPress(i)`), the picked one green
local function row(parent: Instance, labels: { string }, picked: number?, onPress: (i: number) -> ())
	order += 1
	local r = Instance.new("Frame")
	r.Name = "Row"
	r.BackgroundTransparency = 1
	r.Size = UDim2.new(1, 0, 0, ROW)
	r.LayoutOrder = order
	r.Parent = parent
	local n = #labels
	for i, text in labels do
		local b = Ui.button(
			r,
			text,
			if i == picked then UI.Green else UI.Blue,
			UDim2.new(1 / n, -8, 1, 0),
			UDim2.new((i - 1) / n, 4, 0, 0)
		)
		b.Activated:Connect(function()
			if canPress() then
				onPress(i)
			end
		end)
	end
end

local function heading(parent: Instance, text: string)
	order += 1
	local t = Ui.label(parent, text, WHITE, UDim2.new(1, 0, 0, 26))
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.LayoutOrder = order
end

local function send(op: string, extra: { [string]: any })
	local arg: { [string]: any } = { op = op, target = state.target }
	for k, v in extra do
		arg[k] = v
	end
	remote:FireServer("Admin", arg)
end

----------------------------------------------------------------------
-- Pages
----------------------------------------------------------------------
local function giftPage()
	local zones = #Config.Bands
	local band = Config.Bands[state.zone]
	row(page, { "◀", (band.Emoji or "") .. " " .. state.zone .. ". " .. band.Name, "▶" }, nil, function(i)
		if i == 1 then
			state.zone = if state.zone <= 1 then zones else state.zone - 1
		elseif i == 3 then
			state.zone = if state.zone >= zones then 1 else state.zone + 1
		end
		state.species = nil
		render()
	end)
	-- the zone's plants, two to a row (blue; the picked one green. No rarity colours: Epic is purple)
	order += 1
	local grid = Instance.new("Frame")
	grid.Name = "Plants"
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Size = UDim2.fromScale(1, 0)
	grid.LayoutOrder = order
	grid.Parent = page
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.new(0.5, -6, 0, ROW)
	g.CellPadding = UDim2.fromOffset(8, 8)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = grid
	local k = 0
	for _, def in Config.Critters do
		if def.Band == state.zone then
			k += 1
			local picked = state.species == def.Id
			local b = Ui.button(
				grid,
				(if picked then "✓ " else "") .. def.Name,
				if picked then UI.Green else UI.Blue,
				UDim2.new()
			)
			b.LayoutOrder = k
			b.Activated:Connect(function()
				if canPress() then
					state.species = def.Id
					render()
				end
			end)
		end
	end
	local m = GM.mutation(Config, MUTS[state.mut])
	item(page, "Mutation: " .. (if m then m.Name or m.Id else "None"), if m then m.Color else UI.Blue, function()
		state.mut = state.mut % #MUTS + 1
		render()
	end)
	local w = GM.mutation(Config, WEATHERS[state.weather])
	item(page, "Weather: " .. (if w then w.Name or w.Id else "None"), if w then w.Color else UI.Blue, function()
		state.weather = state.weather % #WEATHERS + 1
		render()
	end)
	local counts = {}
	local pickedCount = 1
	for i, n in A.GiftCounts do
		counts[i] = "x" .. n
		if n == state.count then
			pickedCount = i
		end
	end
	row(page, counts, pickedCount, function(i)
		state.count = A.GiftCounts[i]
		render()
	end)
	local def = state.species and GM.critter(Config, state.species)
	local text = if def
		then "🎁 GIFT " .. state.count .. " x " .. (if m then (m.Name or m.Id) .. " " else "") .. (if w
			then (w.Name or w.Id) .. " "
			else "") .. def.Name
		else "Pick a plant"
	item(page, text, if def then UI.Green else UI.Muted, function()
		if def then
			send(
				"Gift",
				{ species = def.Id, mutation = MUTS[state.mut], weather = WEATHERS[state.weather], count = state.count }
			)
		end
	end, ROW + 8)
end

local function moneyPage()
	heading(page, "MONEY")
	local labels = {}
	for i, n in A.MoneyAmounts do
		labels[i] = "+" .. Format.money(n)
	end
	row(page, labels, nil, function(i)
		send("Money", { amount = A.MoneyAmounts[i] })
	end)
	heading(page, "100x LUCKY THROWS")
	local throws = {}
	for i, n in A.LuckyThrowAmounts do
		throws[i] = "+" .. n
	end
	row(page, throws, nil, function(i)
		send("LuckyThrows", { count = A.LuckyThrowAmounts[i] })
	end)
	heading(page, "TESTING")
	item(page, "RESET FAVORITE REWARD", UI.Red, function()
		send("ResetFavorite", {}) -- the favorite popup can be claimed again
	end)
end

local function serverPage()
	heading(page, "FOR EVERYONE IN THIS SERVER")
	item(page, "🍀 SERVER LUCK BOOST", UI.Green, function()
		send("ServerLuck", {})
	end)
	heading(page, "START WEATHER")
	for _, e in Config.Weather.Events do
		item(page, (e.Emoji or "") .. " " .. e.Name, UI.Blue, function()
			send("Weather", { event = e.Id })
		end)
	end
end

render = function()
	order = 0
	-- players (a player who left falls back to you)
	clear(left)
	heading(left, "PLAYERS")
	if not Players:GetPlayerByUserId(state.target) then
		state.target = me.UserId
	end
	for _, p in Players:GetPlayers() do
		local picked = p.UserId == state.target
		item(left, (if picked then "✓ " else "") .. p.DisplayName, if picked then UI.Green else UI.Blue, function()
			state.target = p.UserId
			render()
		end)
	end
	clear(tabs)
	local names = { "Gift", "Money", "Server" }
	local picked = table.find(names, state.tab)
	row(tabs, { "GIFT", "MONEY & LUCK", "SERVER" }, picked, function(i)
		state.tab = names[i]
		page.CanvasPosition = Vector2.zero
		render()
	end)
	clear(page)
	if state.tab == "Gift" then
		giftPage()
	elseif state.tab == "Money" then
		moneyPage()
	else
		serverPage()
	end
end

----------------------------------------------------------------------
-- Open / close
----------------------------------------------------------------------
local function setOpen(on: boolean)
	panel.Visible = on
	me:SetAttribute("AdminOpen", on) -- pauses throwing like the other menus
	if on then
		me:SetAttribute("MenuRequested", "Admin")
		render()
		Ui.popIn(panel)
	end
end
open.Activated:Connect(function()
	if canPress() then
		setOpen(not panel.Visible)
	end
end)
close.Activated:Connect(function()
	setOpen(false)
end)
me:GetAttributeChangedSignal("MenuRequested"):Connect(function()
	if me:GetAttribute("MenuRequested") ~= "Admin" and panel.Visible then
		setOpen(false)
	end
end)
Players.PlayerAdded:Connect(function()
	if panel.Visible then
		render()
	end
end)
Players.PlayerRemoving:Connect(function()
	if panel.Visible then
		task.defer(render)
	end
end)

-- only admins see any of it; the button hides during the throw camera and reveals
local function refresh()
	gui.Enabled = me:GetAttribute("IsAdmin") == true
	open.Visible = me:GetAttribute("CameraBusy") ~= true
		and me:GetAttribute("ThrowPresentationBusy") ~= true
		and (panel.Visible or me:GetAttribute("UiBusy") ~= true) -- hides behind cards and other menus
	if not gui.Enabled and panel.Visible then
		setOpen(false)
	end
end
for _, attr in { "IsAdmin", "CameraBusy", "ThrowPresentationBusy", "UiBusy" } do
	me:GetAttributeChangedSignal(attr):Connect(refresh)
end
refresh()
