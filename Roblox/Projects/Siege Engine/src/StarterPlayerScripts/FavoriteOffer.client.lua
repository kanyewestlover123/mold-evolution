--!strict
-- FavoriteOffer (2026-11-19, Selim): "Popup to favorite the game for a free 25x luck
-- boost on their next throw (5 minutes into play)".
--   * After Config.Favorite.ShowAfterMinutes of play this session, a small card in
--     the luck popups' TFFA look asks you to favorite the game. Closed or ignored:
--     it comes back every RemindMinutes. Once you got the reward it never shows again.
--   * ⭐ FAVORITE opens Roblox's own "Favorite this experience?" box. When it says done, the phone
--     tells the server, which gives the free 25x throw once ever (MonetizationServer).
--   * Already a favorite: the button says CLAIM and gives it straight away.
-- No dark overlay: tapping anywhere else still plays the game.
local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Config = require(RS:WaitForChild("Config"))
local GM = require(RS:WaitForChild("GameMath"))
local Ui = require(RS:WaitForChild("UiKit"))
local Look = require(RS:WaitForChild("ShopLook"))
local Popup = require(RS:WaitForChild("PopupPresentation"))
local Juice = require(RS:WaitForChild("Juice"))
local me = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent
local F, L = Config.Favorite, Config.ShopLook
local WHITE = Color3.new(1, 1, 1)
local W, H, BAR = 360, 170, 36 -- full size (px); phones scale it down a little
local studio = RunService:IsStudio()

if not (F and F.Enabled) then
	return
end

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "FavoriteOfferGui", false, true, 9
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local win = Instance.new("Frame")
win.Name = "FavoriteOffer"
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.4)
win.Size = UDim2.fromOffset(W, H)
win.BackgroundColor3 = L.Panel
win.Visible = false
win.ZIndex = 10
win.Parent = gui
Look.corner(win, 14)
Look.stroke(win, L.Stroke, L.PanelEdge, true)
local fitScale = Instance.new("UIScale")
fitScale.Name = "FitScale"
fitScale.Parent = win

local bar = Instance.new("Frame")
bar.Name = "Header"
bar.BackgroundColor3 = WHITE
bar.BorderSizePixel = 0
bar.Size = UDim2.new(1, 0, 0, BAR)
bar.ZIndex = 20
bar.Parent = win
Look.corner(bar, 14)
Look.gradient(bar, F.Bar, 0)
Look.shine(bar, 14)
local foot = Instance.new("Frame") -- squares the bar's bottom corners
foot.Name = "HeaderFoot"
foot.BorderSizePixel = 0
foot.BackgroundColor3 = WHITE
foot.AnchorPoint = Vector2.new(0, 1)
foot.Position = UDim2.fromScale(0, 1)
foot.Size = UDim2.fromScale(1, 0.4)
foot.ZIndex = 20
foot.Parent = bar
Look.gradient(foot, F.Bar, 0)
local heading = Look.text(bar, "Title", F.Title, UDim2.new(1, -64, 1, -8), UDim2.fromOffset(12, 4), WHITE, 3)
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.ZIndex = 23
local close = Look.button(win, "Close", "X", L.Close, UDim2.fromOffset(44, 44), UDim2.new(1, -46, 0, -6))
close.ZIndex = 24
(close:FindFirstChild("Label") :: TextLabel).ZIndex = 26

local star = Look.icon(win, "⭐", 92, UDim2.fromOffset(12, BAR + 12))
star.Name = "Star"
local kicker =
	Look.text(win, "Line", F.Line, UDim2.fromOffset(W - 128, 18), UDim2.fromOffset(116, BAR + 10), L.PopupKicker, 0)
kicker.TextXAlignment = Enum.TextXAlignment.Left
local big = Look.text(
	win,
	"Luck",
	F.Luck .. "x LUCK",
	UDim2.fromOffset(W - 128, 34),
	UDim2.fromOffset(116, BAR + 28),
	L.Gold,
	3
)
big.TextXAlignment = Enum.TextXAlignment.Left
local go = Look.button(win, "Favorite", F.Button, L.Buy, UDim2.fromOffset(W - 128, 58), UDim2.fromOffset(116, BAR + 68))
go.ZIndex = 14

local track = Instance.new("Frame")
track.Name = "Timer"
track.BackgroundColor3 = L.PanelEdge
track.BorderSizePixel = 0
track.Position = UDim2.fromOffset(14, H - 9)
track.Size = UDim2.fromOffset(W - 28, 5)
track.ZIndex = 14
track.Parent = win
Look.corner(track, 3)
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.BackgroundColor3 = L.PopupTimer
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(1, 1)
fill.ZIndex = 15
fill.Parent = track
Look.corner(fill, 3)

-- full size on tall screens, a little smaller on short phones (the 58 px button stays a thumb's size)
local function fit()
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	fitScale.Scale = math.min(math.clamp(view.Y / L.PopupFitHeight, 0.76, 1), (view.X - 16) / W)
end

----------------------------------------------------------------------
-- Showing and claiming
----------------------------------------------------------------------
local alreadyFavorite = false
local token = 0
local running: Tween? = nil
local function hide()
	token += 1
	win.Visible = false
	if running then
		running:Cancel()
		running = nil
	end
end

local function isFavorite(): boolean
	local ok, fav = pcall(function()
		return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset)
	end)
	return ok and fav == true
end

local function show()
	token += 1
	local mine = token
	alreadyFavorite = isFavorite();
	(go:FindFirstChild("Label") :: TextLabel).Text = if alreadyFavorite then F.ClaimButton else F.Button
	fit()
	win.Visible = true
	Ui.popIn(win)
	fill.Size = UDim2.fromScale(1, 1)
	running =
		TweenService:Create(fill, TweenInfo.new(F.Seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) });
	(running :: Tween):Play()
	task.delay(F.Seconds, function()
		if token == mine then
			hide()
		end
	end)
end

local canPress = Ui.cooldown()
go.Activated:Connect(function()
	if not canPress() then
		return
	end
	if alreadyFavorite then
		remote:FireServer("Favorited") -- already a favorite: nothing to ask
		return
	end
	-- Roblox's own "Favorite this experience?" box; PromptSetFavoriteCompleted says how it went
	local ok, err = pcall(function()
		AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		warn("[Launch a Seed] favorite prompt: " .. tostring(err))
		if studio and F.StudioFake then
			remote:FireServer("Favorited") -- Studio couldn't open the box: count it, for testing
		end
	end
end)
close.Activated:Connect(hide)
AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(result: Enum.AvatarPromptResult)
	if result == Enum.AvatarPromptResult.Success then
		remote:FireServer("Favorited")
	end
end)
remote.OnClientEvent:Connect(function(kind: string)
	if kind == "FavoriteRewarded" then
		hide()
		Popup.Push({ title = F.Thanks, color = L.Gold, priority = Config.PopupArt.RewardPriority })
		Juice.confetti({ L.Gold, Color3.fromRGB(255, 150, 28), WHITE }, Config.MomentJuice.LevelUpConfetti)
	end
end)
local camera = Workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if win.Visible then
			fit()
		end
	end)
end

-- the clock: minutes played this session; waits for menus, reveals and the throw camera
local joined = os.clock()
local lastShown: number? = nil
local function busy(): boolean
	return me:GetAttribute("UiBusy") == true
		or me:GetAttribute("CameraBusy") == true
		or me:GetAttribute("ThrowPresentationBusy") == true
		or me:GetAttribute("PopupActive") == true
end
task.spawn(function()
	while true do
		task.wait(2)
		local played = os.clock() - joined
		local claimed = me:GetAttribute("FavoriteDone") == true
		if not win.Visible and not busy() and GM.favoriteDue(Config, played, claimed, lastShown, studio) then
			lastShown = played
			show()
		end
	end
end)
