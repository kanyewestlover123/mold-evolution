--!strict
-- CritterUi: everything on screen about critters.
--   * S2 growth reveal: where the seed stops a plant grows in 3 stages, wakes,
--     shows its name card and transfers to your hands; then the camera
--     comes back on its own (a tap once the card is up skips the rest)
--   * carrying: "Plant your garden", a yellow marker over your pen, and once
--     you're inside it "TAP TO PLACE!": tap a spot in the pen to put it there
--   * the Animals button (paw, right side) and the My Critters panel:
--     slot count, Equip Best, and Pick Up / Place / Sell on each critter
--   * the Sell stall opens My Critters
--   * "Welcome back" card with offline earnings, server-wide rare catch banner,
--     and short notices ("Pen full!")
-- The server decides everything; buttons only ask.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Popup = require(ReplicatedStorage:WaitForChild("PopupPresentation"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local SeedEffects = require(ReplicatedStorage:WaitForChild("SeedEffects"))
local PlantModels = require(ReplicatedStorage:WaitForChild("PlantModels"))
local UiKit = require(ReplicatedStorage:WaitForChild("UiKit"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))
local Hype = require(ReplicatedStorage:WaitForChild("Hype")) -- S16
local RevealSignature = require(ReplicatedStorage:WaitForChild("RevealSignature")) -- S21
local ThrowAnimationForEmotes = require(ReplicatedStorage:WaitForChild("ThrowAnimation"))
-- One-shot character emote for reward moments. Speeds live in Config.Emotes (0 = off).
local function playEmote(name: string, speed: number?, near: Vector3?)
	local char = game:GetService("Players").LocalPlayer.Character
	if not char or not speed or speed <= 0 then
		return
	end
	if near then
		-- only when it is my own character standing at the spot
		local root = char:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) or (root.Position - near).Magnitude > Config.Emotes.PlantNearDistance then
			return
		end
	end
	ThrowAnimationForEmotes.Emote(char, name, speed)
end
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local gameRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game") :: RemoteEvent

local me = Players.LocalPlayer
-- S18: camera comfort (the SHAKE button): share of every camera shake you get
local function shakeComfort(): number
	local level = me:GetAttribute("ShakeLevel")
	local levels = Config.CameraComfort and Config.CameraComfort.Levels
	return if typeof(level) == "number" and levels and levels[level] then levels[level] else 1
end
local map = Workspace:WaitForChild("Map")
local FONT = Font.fromEnum(Enum.Font[Config.UI.TextFont])
local OUTLINE = Config.Colors.TextOutline
local UI = Config.UI
local G = Config.Growth
local V = Config.RevealArt

local function now(): number
	return Workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- Small UI helpers
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "CritterGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
gui.Parent = me:WaitForChild("PlayerGui")

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or OUTLINE
	s.Parent = parent
	return s
end

local function label(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?, outline: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Size = size
	t.Position = pos or UDim2.new()
	if outline ~= 0 then
		stroke(t, outline or 3)
	end
	t.Parent = parent
	return t
end

local button = UiKit.button

-- S12: shared Figma header and the red X that pokes out of the corner.
local function headerBar(parent: Instance, title: string, height: number, color: Color3?): Frame
	return UiKit.header(parent :: GuiObject, title, height, color)
end

local function closeButton(parent: Instance, _height: number): TextButton
	return UiKit.closeButton(parent.Parent :: GuiObject)
end

-- Things that should pause throwing (cards, the panel)
local busy: { [string]: boolean } = {}
local function setBusy(key: string, on: boolean)
	busy[key] = if on then true else nil
	me:SetAttribute("UiBusy", next(busy) ~= nil or me:GetAttribute("IndexOpen") == true or me:GetAttribute("ShopOpen") == true or me:GetAttribute("StoreOpen") == true or me:GetAttribute("AdminOpen") == true) -- 2026-11-19: + the admin panel
end

----------------------------------------------------------------------
-- Notices and banners
----------------------------------------------------------------------
local function showNotice(text: string)
 Popup.Push({ title = text, priority = Config.PopupArt.NormalPriority })
end
local function showAnnounce(a: any)
 local names = {}
 for _, id in {a.mutation or "", a.weather or ""} do
  local m = GameMath.mutation(Config, id)
  if m then table.insert(names, m.Name or m.Id) end
 end
 local mut = if #names > 0 then table.concat(names, " + ") .. " " else ""
 -- S12: no rarity words or rarity colours; mutation names only.
 Popup.Push({title = a.text or (a.player .. " grew a " .. mut .. a.name .. "!"),
  color = UI.Gold, priority = Config.PopupArt.AnnouncePriority})
end

----------------------------------------------------------------------
-- Modal card (critter card, welcome back)
----------------------------------------------------------------------
local cardQueue: { () -> () } = {}
local cardOpen = false
local revealEpoch = 0
local cancelActiveReveal: (() -> ())? = nil

local function nextCard()
	if cardOpen then
		return
	end
	local show = table.remove(cardQueue, 1)
	if show then
		cardOpen = true
		setBusy("Card", true)
		show()
	else
		setBusy("Card", false)
	end
end

local function queueCard(show: () -> ())
	table.insert(cardQueue, show)
	nextCard()
end

-- A bright full-screen overlay with a card in the middle. Returns the card
-- frame and a function that closes it.
local function modal(title: string, headerColor: Color3?): (Frame, (() -> ()) -> ())
	local overlay = Instance.new("TextButton")
	overlay.Name = "Overlay"
	overlay.AutoButtonColor = false
	overlay.Text = ""
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(150, 210, 255)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 30
	overlay.Parent = gui

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.5, 0.78)
	card.BackgroundColor3 = UI.Panel
	card.ZIndex = 31
	card.Parent = overlay
	corner(card, 26)
	stroke(card, 5)
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(280, 320)
	limit.MaxSize = Vector2.new(440, 520)
	limit.Parent = card
	local h = headerBar(card, title, 58, headerColor)
	for _, d in h:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 33
		end
	end
	h.ZIndex = 32
    if headerColor then
        h.BackgroundColor3 = headerColor
        local fill = h:FindFirstChild("HeaderFoot") :: Frame?
        if fill then fill.BackgroundColor3 = headerColor end
    end
	local titleLabel = h:FindFirstChild("Title") :: TextLabel
	titleLabel.Size = UDim2.new(1, -36, 0, 42)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = card
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local opened = os.clock()
	local closed = false
	local function close(after: () -> ())
		if closed then
			return
		end
		closed = true
		local tw = TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 0.7 })
		tw:Play()
		task.delay(0.15, function()
			overlay:Destroy()
			after()
		end)
	end
	-- tap anywhere (after a short moment, so a fire tap doesn't close it by accident)
	overlay.Activated:Connect(function()
		if os.clock() - opened > 0.45 then
			overlay:SetAttribute("Tapped", true)
		end
	end)
	return card, close
end
local function awayText(seconds: number): string
 local m = math.floor(seconds / 60)
 if m < 60 then return m .. " min" end
 local h = math.floor(m / 60)
 return h .. "h " .. (m % 60) .. "m"
end

local function showWelcomeBack(data: any)
 -- S23 (redone at Selim's request): the same panel as the Seed Shop and Index:
 -- green stud header, red X, dark body, a big green stud COLLECT button.
 -- The money counts up, and COLLECT sends coins into your money counter.
 local HA = Config.HudArt
 local amount = tonumber(data.amount) or 0
 local holder = Instance.new("Frame")
 holder.Name = "WelcomeBack"
 holder.BackgroundTransparency = 1
 holder.Size = UDim2.fromScale(1, 1)
 holder.ZIndex = 30
 holder.Parent = gui
 local panel, _header, x = UiKit.panel(holder, "Card", "Welcome back!", HA.WelcomeHeader, Vector2.new(HA.WelcomeWidth, HA.WelcomeHeight), UI.Green)
 panel.Position = UDim2.fromScale(0.5, 0.5)
 panel.Size = UDim2.fromScale(0.9, 0.8)
 panel.Visible = true
 local top = HA.WelcomeHeader + 10
 local away = label(panel, "Your garden grew for " .. awayText(tonumber(data.seconds) or 0) .. (if data.capped then " (max)" else ""), Config.Colors.TextWhite,
  UDim2.new(1, -40, 0, 28), UDim2.fromOffset(20, top), 2.5)
 away.Name = "AwayText"
 away.ZIndex = panel.ZIndex + 2
 -- the cash stack (same three green bills as the HUD) and the amount, centred together
 local row = Instance.new("Frame")
 row.Name = "AmountRow"
 row.BackgroundTransparency = 1
 row.Position = UDim2.fromOffset(0, top + 38)
 row.Size = UDim2.new(1, 0, 0, 72)
 row.ZIndex = panel.ZIndex + 2
 row.Parent = panel
 local list = Instance.new("UIListLayout")
 list.FillDirection = Enum.FillDirection.Horizontal
 list.HorizontalAlignment = Enum.HorizontalAlignment.Center
 list.VerticalAlignment = Enum.VerticalAlignment.Center
 list.Padding = UDim.new(0, 10)
 list.Parent = row
 local cash = Instance.new("Frame")
 cash.Name = "Cash"
 cash.BackgroundTransparency = 1
 cash.Size = UDim2.fromOffset(58, 58)
 cash.LayoutOrder = 1
 cash.Parent = row
 for i = 0, 2 do
  local bill = Instance.new("Frame")
  bill.Size = UDim2.fromOffset(50, 22)
  bill.Position = UDim2.fromOffset(4 - i * 2, 30 - i * 11)
  bill.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(110, 210, 80) else Color3.fromRGB(90, 190, 65)
  bill.BorderSizePixel = 0
  bill.ZIndex = row.ZIndex + i
  bill.Parent = cash
  corner(bill, 4)
  stroke(bill, 2.5)
 end
 local big = label(row, Format.money(0), UI.StatMoney, UDim2.fromOffset(0, 66), nil, 4)
 big.Name = "OfflineAmount"
 big.TextScaled = false
 big.TextSize = 58
 big.AutomaticSize = Enum.AutomaticSize.X
 big.LayoutOrder = 2
 big.ZIndex = row.ZIndex + 3
 local bigScale = Instance.new("UIScale"); bigScale.Parent = big
 Hype.countUp(big, 0, amount, HA.OfflineCountSeconds, function(v: number): string
  return Format.money(math.floor(v))
 end)
 task.delay(HA.OfflineCountSeconds, function()
  if not big.Parent then return end
  big.Text = Format.money(amount)
  bigScale.Scale = 1.2
  TweenService:Create(bigScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
 end)
 local collect = UiKit.button(panel, HA.CollectText, UI.Green, UDim2.new(0.62, 0, 0, 76), UDim2.new(0.19, 0, 1, -90)) -- 12+ px under the amount on a small phone
 collect.Name = "Collect"
 collect.ZIndex = panel.ZIndex + 3
 UiKit.popIn(panel)
 local done = false
 local opened = os.clock()
 local function finish()
  if done or os.clock() - opened < 0.45 then return end -- a stray tap can't close it at once
  done = true
  pcall(function()
   local hud = me.PlayerGui:FindFirstChild("HudGui")
   local target = hud and hud:FindFirstChild("Money", true)
   if target and target:IsA("GuiObject") and target.Visible then
    local inset = game:GetService("GuiService"):GetGuiInset()
    Hype.coinsTo(collect.AbsolutePosition + collect.AbsoluteSize / 2 + inset, target, HA.OfflineCoins)
   end
  end)
  local sc = panel:FindFirstChild("PopScale")
  if sc then TweenService:Create(sc, TweenInfo.new(0.15), { Scale = 0.7 }):Play() end
  task.delay(0.15, function()
   holder:Destroy()
   cardOpen = false
   nextCard()
  end)
 end
 collect.Activated:Connect(finish)
 x.Activated:Connect(finish)
end

----------------------------------------------------------------------
-- Your pen
----------------------------------------------------------------------
local function myPen(): Instance?
	local id = me:GetAttribute("PlotId")
	if typeof(id) ~= "number" then
		return nil
	end
	local plot = map:WaitForChild("Plots"):FindFirstChild("Plot" .. id)
	return plot and plot:FindFirstChild("Pen")
end

-- Is this spot inside your pen? (same slack as the server uses)
local function inMyPen(pos: Vector3): boolean
	local pen = myPen()
	local area = pen and pen:FindFirstChild("PenArea")
	if not (area and area:IsA("BasePart")) then
		return false
	end
	local rel = area.CFrame:PointToObjectSpace(pos)
	local half = area.Size / 2
	local slack = Config.Pen.PlaceSlack
	return math.abs(rel.X) <= half.X + slack and math.abs(rel.Z) <= half.Z + slack and math.abs(rel.Y) <= half.Y + 6
end

----------------------------------------------------------------------
-- Sparkles
----------------------------------------------------------------------
local revealFx = Instance.new("Folder")
revealFx.Name = "CritterReveal"
revealFx.Parent = Workspace

local function sparkle(at: Vector3, color: Color3, amount: number, size: number)
 -- Cut paper diamonds and voxel confetti, no default sparkle texture.
 local A=Config.VisualFinish.Reveal
 local holder=Instance.new("Folder");holder.Name="RewardConfetti";holder.Parent=revealFx
 for i=1,amount do
  local p=Instance.new("Part");p.Name="Diamond";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.Material=Enum.Material.SmoothPlastic;p.Color=if i%3==0 then Config.UI.Gold else color
  p.Size=Vector3.new(size,size,math.max(A.ShardWidth,size/4));p.CFrame=CFrame.new(at)*CFrame.Angles(0,0,math.pi/4);p.Parent=holder
  local a=i/math.max(1,amount)*math.pi*2
  local target=at+Vector3.new(math.cos(a)*size*6,math.sin(a)*size*4+size*3,math.sin(a*2)*size*4)
  TweenService:Create(p,TweenInfo.new(A.BurstSeconds,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{
   CFrame=CFrame.new(target)*CFrame.Angles(a,a,a),Size=p.Size*.2,Transparency=1}):Play()
 end
 task.delay(A.BurstSeconds,function()holder:Destroy()end)
end

----------------------------------------------------------------------
-- S2: the growth reveal (numbers in Config.Growth, timeline from
-- GameMath.growthTimes). Everything is drawn from t = server time - stopAt,
-- so a late or queued event simply starts further along, and one that is
-- already over just shows a short notice. In order:
--   pause: a soil mound rises, dirt bits shake, a crack opens
--   sprout, bud, full plant pop up (eyes shut); it opens its eyes and hops
--   the name card pops up (rarity, name, $/s, odds, NEW!, mutation)
--   the server delivers it into your hands
--   the camera and screen are given back on their own at walkEnd.
-- Once the card has been up TapAfter seconds a tap skips the rest (the server
-- is told, so you can throw again sooner). You are never moved.
----------------------------------------------------------------------
local UP = Vector3.new(0, 1, 0)

local launchRemote: RemoteEvent? = nil
local function skipRevealOnServer()
	if not launchRemote then
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local r = remotes and remotes:FindFirstChild("Launch")
		if r and r:IsA("RemoteEvent") then
			launchRemote = r
		end
	end
	if launchRemote then
		launchRemote:FireServer("SkipReveal")
	end
end

-- A stage's size u of the way through its pop (0..1 of PopSeconds): from
-- PopFrom up past full size to PopOvershoot, then settling at 1.
local function popScale(u: number): number
	if u >= 1 then
		return 1
	end
	u = math.max(0, u)
	if u < G.PopPeak then
		local k = u / G.PopPeak
		k = 1 - (1 - k) * (1 - k)
		return G.PopFrom + (G.PopOvershoot - G.PopFrom) * k
	end
	return G.PopOvershoot + (1 - G.PopOvershoot) * ((u - G.PopPeak) / (1 - G.PopPeak))
end

-- 0 -> 1 -> 0 arc for hops
local function arc(u: number): number
	if u <= 0 or u >= 1 then
		return 0
	end
	return 4 * u * (1 - u)
end

local function whereText(data: any): (string, Color3)
	if data.where == "Sold" or data.autoSold == true then
		return "No room! Sold for " .. Format.money(tonumber(data.sellPrice) or 0), Color3.fromRGB(255, 140, 110)
	elseif data.where == "Stored" then
		return "Saved safely in My Plants", Color3.fromRGB(255, 225, 120)
	end
	return "Yours to carry! Place it in your garden.", Color3.new(1, 1, 1)
end

local function giveCameraBack()
	local cam = Workspace.CurrentCamera
	if not cam then
		me:SetAttribute("CameraBusy", false)
		return
	end
	cam.CameraType = Enum.CameraType.Custom
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum then
		cam.CameraSubject = hum
	end
	if root then
		-- start behind the player, looking the way they face
		local back = root.CFrame * CFrame.new(0, 6, 14)
		cam.CFrame = CFrame.lookAt(back.Position, root.Position + Vector3.new(0, 2, 0))
	end
	me:SetAttribute("CameraBusy", false)
end

local function showReveal(data: any, epoch: number)
	if epoch ~= revealEpoch then
		cardOpen = false
		nextCard()
		return
	end
	local finished = false
	local tookCamera = false
	local conns: { RBXScriptConnection } = {}
	local stuff = Instance.new("Folder")
	stuff.Name = "Growth"
	local overlay: TextButton? = nil
 local suspense: TextLabel? = nil
	local odds: TextLabel? = nil -- S13: the "1 IN 45" counter
	local hugeStamp: Frame? = nil -- 2026-11-18: the HUGE! stamp (a mutated plant's pump-up)
	local sunburst: any = nil -- S13: the spinning rays behind the plant
	local lines: any = nil -- S16: speed lines around the screen edge at the payoff

	-- Ends the reveal exactly once: removes everything it made, gives the
	-- camera and screen back and lets the next queued card run.
	local function finish()
		if finished then
			return
		end
		finished = true
		if cancelActiveReveal == finish then
			cancelActiveReveal = nil
		end
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		stuff:Destroy()
  if suspense then suspense:Destroy(); suspense = nil end
		if odds then odds:Destroy(); odds = nil end
		if hugeStamp then
			hugeStamp:Destroy()
		end
		if sunburst then sunburst.destroy(); sunburst = nil end
		if lines then lines.stop(); lines = nil end
		Juice.clearFocus()
		if overlay then
			overlay:Destroy()
		end
		if tookCamera then
			giveCameraBack()
			local char = me.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if epoch == revealEpoch and hum and hum.Health > 0 then
				task.spawn(function()
					-- Camera return and the server's carry model can arrive on adjacent frames.
					if data.where == "Held" and not char:WaitForChild("CarriedCritter", Config.Emotes.DeliveryWaitSeconds) then return end
					if epoch == revealEpoch and me.Character == char and hum.Health > 0 and not me:GetAttribute("CameraBusy") and not me:GetAttribute("Training") then
						playEmote("Cheer", Config.Emotes.RevealCheerSpeed)
					end
				end)
			end
		end
		cardOpen = false
		nextCard()
	end
	cancelActiveReveal = finish

	local ok, err = pcall(function()
		local def = if typeof(data) == "table" then GameMath.critter(Config, data.species) else nil
		local stopAt = if typeof(data) == "table" then data.stopAt else nil
		local from = if typeof(data) == "table" then data.from else nil
		if not def or typeof(stopAt) ~= "number" or stopAt ~= stopAt or math.abs(stopAt) == math.huge or typeof(from) ~= "Vector3" then
			finish()
			return
		end
		local times = GameMath.growthTimes(Config, data.drama)
		local where = whereText(data)
		if now() - stopAt >= times.walkEnd then
			-- too late to watch it grow (another card was up): just say what it was
			showNotice(string.upper(def.Name) .. "! " .. where)
			finish()
			return
		end

		local mutation = GameMath.mutation(Config, data.mutation)
		local rarityColor = GameMath.rarityColor(Config, def.Rarity)
        local effect = V.RarityEffects[def.Rarity] or V.RarityEffects.Common
		local weatherMut = GameMath.mutation(Config, data.weather)
		local scale = GameMath.plantScale(Config, def, mutation, nil, weatherMut) -- S21: same size as PlantModels draws it (2026-11-18: + weather)
		-- 2026-11-18 HUGE MUTANTS: it grows at its normal size, then pumps up pumpK times bigger
		local HR = Config.HugeReveal
		local baseScale = GameMath.plantScale(Config, def)
		local pumpK = if HR and HR.Enabled and baseScale > 0 then math.max(1, scale / baseScale) else 1
		local huge = pumpK > 1.01
		local pumpFactor = if huge then 1 / pumpK else 1 -- share of its full mutated size it is drawn at now
		local pumpBeat = 0
		local auraPending = false
		local feet: Vector3 = from

		stuff.Parent = revealFx

		-- S13: the charge-up, silhouette and payoff (numbers in Config.RevealJuice)
		local RJ = Config.RevealJuice
		local WHITE = Color3.new(1, 1, 1)
		local dramaLevel = math.clamp(math.floor(tonumber(data.drama) or 0), 0, 5) -- S21: 5 = Secret
		local strikeColors = Config.LuckArt.Colors
		local RL = Config.RevealLevels -- S21
		local secretGold = Config.LuckyAura.Color
		local payTint = if dramaLevel >= 5 then secretGold elseif dramaLevel > 0 then strikeColors[math.min(dramaLevel, #strikeColors)] else WHITE
		local nextStrike = 1
		local nextPulse = 0
		local strikeTint: Color3? = nil
		local shade: Highlight? = nil
		local oneIn: number? = if typeof(data.oneIn) == "number" and data.oneIn > 1 then data.oneIn else nil
		local luckyResult = (tonumber(data.luckTier) or 0) > 0
		if oneIn and G.ShowOdds then
			local screenH = math.max(1, gui.AbsoluteSize.Y)
			local h = math.clamp(screenH * RJ.OddsHeight, RJ.OddsMin, RJ.OddsMax)
			local l = label(gui, "1 IN 1", WHITE, UDim2.new(0.9, 0, 0, h), UDim2.new(0.05, 0, RJ.OddsY, -h / 2), 5)
			l.Name = "OddsCount"
			l.ZIndex = 39
			odds = l
		end

		me:SetAttribute("CameraBusy", true)
		tookCamera = true
		-- S15 (TFFA): a quick dip to black, then a hard cut to a low ground-level
		-- camera inside a soft dark vignette that slowly pushes in
		local revealStartClock = os.clock()
		local DIP = Config.RevealCut
		local snapCamera = DIP.DipSeconds > 0
		local vignette: Frame? = nil
		do
			local dip = Instance.new("Frame")
			dip.Name = "RevealDip"
			dip.Size = UDim2.fromScale(1, 1)
			dip.BackgroundColor3 = DIP.DipColor
			dip.BackgroundTransparency = 1
			dip.BorderSizePixel = 0
			dip.ZIndex = 60
			dip.Parent = gui
			local v = Instance.new("Frame")
			v.Name = "RevealVignette"
			v.Size = UDim2.fromScale(1, 1)
			v.BackgroundTransparency = 1
			v.ZIndex = 1
			v.Parent = gui
			for i, e in { { 0, 0, 1, DIP.VignetteShare, 90 }, { 0, 1 - DIP.VignetteShare, 1, DIP.VignetteShare, -90 }, { 0, 0, DIP.VignetteShare * 0.8, 1, 0 }, { 1 - DIP.VignetteShare * 0.8, 0, DIP.VignetteShare * 0.8, 1, 180 } } do
				local f = Instance.new("Frame")
				f.Name = "V" .. i
				f.BorderSizePixel = 0
				f.BackgroundColor3 = DIP.VignetteColor
				f.Position = UDim2.fromScale(e[1], e[2])
				f.Size = UDim2.fromScale(e[3], e[4])
				f.Parent = v
				local g = Instance.new("UIGradient")
				g.Rotation = e[5]
				g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, DIP.VignetteStrength), NumberSequenceKeypoint.new(1, 1) })
				g.Parent = f
			end
			v.Visible = false
			vignette = v
			if snapCamera then
				local tin = TweenService:Create(dip, TweenInfo.new(DIP.DipSeconds * 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 0 })
				tin.Completed:Once(function()
					v.Visible = true
					task.wait(DIP.DipHold)
					TweenService:Create(dip, TweenInfo.new(DIP.DipSeconds * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
					task.delay(DIP.DipSeconds, function() dip:Destroy() end)
				end)
				tin:Play()
			else
				v.Visible = true
				dip:Destroy()
			end
			stuff.Destroying:Once(function()
				if dip.Parent then dip:Destroy() end
				v:Destroy()
			end)
		end
		local startCam = Workspace.CurrentCamera
		local camCF = if startCam then startCam.CFrame else CFrame.lookAt(feet + Vector3.new(0, 10, 20), feet)

		-- the plant faces back toward where the camera was (toward you)
		local look = camCF.Position - feet
		look = Vector3.new(look.X, 0, look.Z)
		local facing = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)

		local function piece(name: string, size: Vector3, color: Color3): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Size = size
			p.Color = color
			p.Material = Enum.Material.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.CFrame = CFrame.new(feet - Vector3.new(0, 50, 0)) -- out of sight until placed
			p.Parent = stuff
			return p
		end

		-- the soil mound (a flat cylinder) and the crack across its top
		local moundW = G.MoundSize * scale
		local moundH = G.MoundHeight * scale
		local mound = piece("Mound", Vector3.new(moundH, moundW, moundW), G.Soil)
		mound.Shape = Enum.PartType.Cylinder
		local crackLen = math.min(G.CrackLength, G.MoundSize * 0.95) * scale
		-- S21: the crack glows in the plant's REAL colour (the server already rolled it) and
		-- opens wider, with shafts of light, the bigger the reveal (Config.RevealLevels)
		local crackGlow = RL.CrackGlow[dramaLevel] or 0
		local crackWide = G.CrackWidth * scale * (RL.CrackWiden[dramaLevel] or 1)
		local crack = piece("Crack", Vector3.new(crackLen, 0.06, crackWide), G.Crack:Lerp(rarityColor, crackGlow))
		crack.Transparency = 1
		if crackGlow > 0 then
			crack.Material = Enum.Material.Neon
		end
		local crackRays: { Part } = {}
		for i = 1, RL.CrackRays[dramaLevel] or 0 do
			local ray = piece("CrackRay", Vector3.new(0.3, 1, 0.3) * scale, rarityColor:Lerp(WHITE, 0.35))
			ray.Material = Enum.Material.Neon
			ray.Transparency = 1
			ray:SetAttribute("Along", (i - 0.5) / (RL.CrackRays[dramaLevel] or 1) - 0.5)
			table.insert(crackRays, ray)
		end
		local dirt: { Part } = {}
		for _ = 1, math.max(0, math.floor(G.DirtBits)) do
			table.insert(dirt, piece("Dirt", Vector3.one * G.DirtBitSize * scale, G.Soil))
		end
		local rng = Random.new()
		local turnAcross = CFrame.fromAxisAngle(UP, rng:NextNumber(0, math.pi))

		local plant: Model? = nil
		local stage = 0
		local stageStart = 0
		local shown = 1 -- the plant's current ScaleTo
		local paint: { BasePart } = {}
		local glow: PointLight? = nil
		local eyesOpen = false
  local joints: { Weld } = {}
  local orbit: { Part } = {}
  for _ = 1, effect.Motes do
   table.insert(orbit, piece("SeedMote", Vector3.one * V.OrbitSize * scale, rarityColor))
  end
  local rings: { Part } = {}
  for _ = 1, effect.Rays do table.insert(rings, piece("PayoffRay", Vector3.one, rarityColor)) end
  local focusShown = PlantModels.StageHeight[1] * scale

		local function buildStage(n: number, startAt: number)
			if plant then
				plant:Destroy()
			end
			local m = PlantModels.build(Config, def, mutation, n, GameMath.mutation(Config, data.weather))
			table.clear(paint)
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("Paint") then
					table.insert(paint, p)
				end
			end
			glow = nil
			if mutation and m.PrimaryPart then
				local l = Instance.new("PointLight")
				l.Color = mutation.Color
				l.Range = G.GlowRange * scale
				l.Brightness = 0
				l.Parent = m.PrimaryPart
				glow = l
			end
			PlantModels.place(m, CFrame.new(feet - Vector3.new(0, 50, 0)))
			m.Parent = stuff
			plant = m
			-- S13: it grows as a black shape with a white outline until the payoff
			if shade then shade:Destroy(); shade = nil end
			for _, d in m:GetDescendants() do
				if d:IsA("Highlight") then d.Enabled = false end
			end
			local dark = Instance.new("Highlight")
			dark.Name = "Silhouette"
			dark.FillColor, dark.FillTransparency = RJ.Silhouette, 0
			dark.OutlineColor, dark.OutlineTransparency = RJ.SilhouetteOutline, 0
			dark.DepthMode = Enum.HighlightDepthMode.Occluded
			dark.Adornee, dark.Parent = m, m
			shade = dark
			Juice.ring(feet, WHITE, scale, (4 + n * 1.5) * scale, 0.4, 12)
			Juice.cubes(feet + UP * 0.5, G.Soil, 4 + n, 9 + n * 2, 0.3 * scale)
			joints = if n == 3 then PlantModels.preparePose(m) else {}
   sparkle(feet + UP * G.MoundHeight * scale, if n == 3 then rarityColor else G.Leaf, effect.Stage, V.BurstSize * scale)
   stage = n
			stageStart = startAt
			shown = 1
			eyesOpen = false
		end

		local function setSize(m: Model, s: number)
			if math.abs(s - shown) > 0.002 then
				shown = s
				pcall(function()
					(m :: any):ScaleTo(math.max(0.05, s))
				end)
			end
		end

        local rarityGeometry = SeedEffects.reveal(Config, mound.Parent, rarityColor, GameMath.rarityIndex(Config,def.Rarity))
		-- S10 feel fix: the TFFA-style payoff, no box and no rarity word.
		--   times.name: blank letter slots appear under the plant and fill in one
		--     letter at a time in a random order (slower the luckier, Config.Growth.Drama)
		--   times.card: the payoff. The full name pops, the screen flashes and the
		--     edges glow in the luck colour, the mutation names sit above the name,
		--     $/s below, the luck label and odds on top, NEW! as a sticker.
		local drama = math.clamp(tonumber(data.drama) or 0, 0, 5)
		local payoffShake = 0 -- set at the payoff, fades out each frame
		local function showCard(_t: number)
			local o = Instance.new("TextButton")
			o.Name = "GrowthReveal"
			o.AutoButtonColor = false
			o.Text = ""
			o.BackgroundTransparency = 1
			o.Size = UDim2.fromScale(1, 1)
			o.ZIndex = 40
			o.Parent = gui
			overlay = o
			local white = Color3.new(1, 1, 1)
			local PO = V.Payoff
			local tint = if drama >= 5 then secretGold elseif drama > 0 then Config.LuckArt.Colors[drama] else PO.CalmColor
			local screenH = math.max(1, gui.AbsoluteSize.Y)

			-- screen-edge glow (four gradient strips): fades in with the name and
			-- peaks at the payoff; stronger the luckier
			local edges: { Frame } = {}
			for i, e in { { 0, 0, 1, PO.EdgeShare, 90 }, { 0, 1 - PO.EdgeShare, 1, PO.EdgeShare, -90 }, { 0, 0, PO.EdgeShare * 0.6, 1, 0 }, { 1 - PO.EdgeShare * 0.6, 0, PO.EdgeShare * 0.6, 1, 180 } } do
				local f = Instance.new("Frame")
				f.Name = "Edge" .. i
				f.BorderSizePixel = 0
				f.BackgroundColor3 = tint
				f.Position = UDim2.fromScale(e[1], e[2])
				f.Size = UDim2.fromScale(e[3], e[4])
				f.BackgroundTransparency = 1
				f.ZIndex = 40
				f.Parent = o
				local g = Instance.new("UIGradient")
				g.Rotation = e[5]
				g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
				g.Parent = f
				table.insert(edges, f)
			end
			local edgePeak = PO.EdgeStrength[drama] or 0.5

			-- the name: big white letters with a thick dark outline, under the plant
			local full = string.upper(def.Name)
			local nameH = math.clamp(screenH * PO.NameHeight, PO.NameMin, PO.NameMax)
			local nameLabel = label(o, "", white, UDim2.new(0.9, 0, 0, nameH), UDim2.new(0.05, 0, PO.NameY, -nameH / 2), PO.NameOutline)
			nameLabel.Name = "PlantName"
			nameLabel.ZIndex = 43
			local nameScale = Instance.new("UIScale")
			nameScale.Parent = nameLabel
			local order = {}
			for i = 1, #full do
				if string.sub(full, i, i) ~= " " then
					table.insert(order, i)
				end
			end
			local shuffle = Random.new()
			for i = #order, 2, -1 do
				local j = shuffle:NextInteger(1, i)
				order[i], order[j] = order[j], order[i]
			end
			local rank = {}
			for k, i in order do
				rank[i] = k
			end

			local hint = label(o, V.ContinueText, white, UDim2.new(1, 0, 0, V.ContinueHeight), UDim2.new(0, 0, 1, -V.ContinueHeight - PO.ContinueBottom), 2)
			hint.ZIndex = 42
			hint.TextTransparency = 1
			hint.Visible = false

			local function payoff()
				-- flash, burst, shake: all bigger the luckier
				local flash = Instance.new("Frame")
				flash.Size = UDim2.fromScale(1, 1)
				flash.BackgroundColor3 = if drama > 0 then tint:Lerp(white, 0.55) else white
				flash.BackgroundTransparency = PO.FlashFrom[drama] or V.FlashTransparency
				flash.ZIndex = 41
				flash.Parent = o
				local flashSeconds = PO.FlashSeconds[drama] or V.FlashSeconds
				TweenService:Create(flash, TweenInfo.new(flashSeconds), { BackgroundTransparency = 1 }):Play()
				task.delay(flashSeconds, function() flash:Destroy() end)
				nameScale.Scale = PO.NamePop[drama] or V.NamePop
				TweenService:Create(nameScale, TweenInfo.new(V.SettleSeconds + drama * 0.08, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				nameLabel.TextColor3 = if drama >= 3 then tint:Lerp(white, 0.35) else white
				local burstAt = feet + UP * PlantModels.StageHeight[3] * scale * G.LookHeight
				sparkle(burstAt, rarityColor, effect.Wake + drama * PO.BurstPerDrama, V.BurstSize * scale * (1 + drama * 0.25))
				if drama > 0 then
					sparkle(burstAt, tint, drama * PO.BurstPerDrama, V.BurstSize * scale * 1.4)
				end
				payoffShake = PO.Shake[drama] or 0
				-- S13: the name landing gets its own burst, and confetti for the luckiest
				Juice.ring(feet, payTint, 2 * scale, RJ.PayoffRing * scale * 1.4, 0.6)
				Juice.cubes(burstAt, { payTint, WHITE, UI.Gold }, 8 + drama * 6, 14 + drama * 3, 0.36 * scale)
				if (RJ.Confetti[dramaLevel] or 0) > 0 then
					Juice.confetti({ payTint, WHITE, UI.Gold, UI.Green }, RJ.Confetti[dramaLevel])
				end
				Juice.punch(nameLabel, PO.NamePop[drama] or 1.2, 0.4)
				-- S16: stud squares blast out of the plant, TFFA speed lines frame the
				-- screen, and the camera punches in. All scale with the luck level.
				local HY = Config.Hype
				local burstScreen = Juice.onScreen(burstAt) or (gui.AbsoluteSize / 2)
				local burstColors = { payTint, rarityColor, WHITE }
				for _, c in HY.Candy do table.insert(burstColors, c) end
				Hype.burst(burstScreen, burstColors, HY.RevealBurst[drama + 1] or 24, 1 + drama * 0.15)
				if not lines then
					lines = Hype.speedLines(if drama > 0 then tint else HY.CalmRays, HY.RevealLines[drama + 1] or 0.5)
				end
				-- S21: big moments get a hard whip (a bigger FOV snap) instead of the small punch
				Hype.fovPunch(if drama >= RL.WhipFrom then (RL.WhipFov[drama] or HY.FovPunch) else HY.FovPunch + drama * 1.5)

				-- mutation names above the name ("GOLD", "WET")
				local weather = GameMath.mutation(Config, data.weather)
				local mutations = {}
				if mutation then table.insert(mutations, data.mutationName or mutation.Name or mutation.Id) end
				if weather then table.insert(mutations, data.weatherName or weather.Name or weather.Id) end
				if #mutations > 0 then
					local h = nameH * PO.MutationShare
					local mut = label(o, string.upper(table.concat(mutations, " + ")), (weather or mutation).Color, UDim2.new(0.9, 0, 0, h), UDim2.new(0.05, 0, PO.NameY, -nameH / 2 - h), 3)
					mut.Name, mut.ZIndex = "MutationName", 43
					local ms = Instance.new("UIScale"); ms.Scale = 0; ms.Parent = mut
					TweenService:Create(ms, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				end
				-- $/s, and what happened to it only if it didn't go into your hands
				local where, whereColor = whereText(data)
				local infoH = nameH * PO.InfoShare
				local info = label(o, Format.money(tonumber(data.income) or 0) .. "/s", PO.IncomeColor, UDim2.new(0.9, 0, 0, infoH), UDim2.new(0.05, 0, PO.NameY, nameH / 2), 3)
				info.ZIndex = 43
				-- S16: the income rolls up from $0 instead of just appearing
				local incomeValue = tonumber(data.income) or 0
				Hype.countUp(info, 0, incomeValue, Config.Hype.IncomeCountSeconds, function(v: number): string
					return Format.money(if v >= incomeValue then incomeValue else math.floor(v)) .. "/s"
				end)
				-- 2026-11-19 money fix: the zone it came from, small, under the $/s (Config.ZoneTag)
				local ZT = Config.ZoneTag
				local revealDef = GameMath.critter(Config, data.species)
				local zoneText, zoneColor = GameMath.zoneTag(Config, revealDef)
				local zoneH = if ZT and ZT.Reveal and zoneText ~= "" then infoH * (ZT.RevealShare or 0.7) else 0
				if zoneH > 0 then
					local zl = label(o, zoneText, zoneColor or white, UDim2.new(0.9, 0, 0, zoneH), UDim2.new(0.05, 0, PO.NameY, nameH / 2 + infoH), 2.5)
					zl.Name, zl.ZIndex = "Zone", 43
				end
				if data.where == "Sold" or data.where == "Stored" or data.autoSold == true then
					local w = label(o, where, whereColor, UDim2.new(0.9, 0, 0, infoH * 0.75), UDim2.new(0.05, 0, PO.NameY, nameH / 2 + infoH + zoneH), 2.5)
					w.ZIndex = 43
				end
				-- luck label + odds at the top, only when it was actually lucky
				local tier = math.clamp(tonumber(data.luckTier) or 0, 0, #Config.LuckArt.Colors)
				if tier > 0 then
					local luck = Instance.new("Frame")
					luck.Name = "LuckResult"
					luck.BackgroundTransparency = 1
					luck.AnchorPoint = Vector2.new(0.5, 0)
					luck.Position = UDim2.new(0.5, 0, 0, math.max(Config.LuckArt.SafeTop, screenH * Config.LuckArt.Y))
					luck.Size = UDim2.fromScale(Config.LuckArt.Width, Config.LuckArt.Height)
					luck.ZIndex = 42
					luck.Parent = o
					local luckLimit = Instance.new("UISizeConstraint")
					luckLimit.MaxSize = Vector2.new(Config.LuckArt.MaxWidth, Config.LuckArt.MaxHeight)
					luckLimit.Parent = luck
					local share = Config.LuckArt.LabelShare[tier]
					if type(data.luckText) == "string" then
						local title = label(luck, data.luckText, Config.LuckArt.Colors[tier], UDim2.fromScale(1, share), nil, 4)
						title.Name, title.ZIndex = "LuckLabel", 42
					end
					if G.ShowOdds and typeof(data.oneIn) == "number" then
						local odds = label(luck, "1 in " .. Format.short(data.oneIn), white, UDim2.fromScale(1, 1 - share), UDim2.fromScale(0, share), 5)
						odds.Name, odds.ZIndex = "ResultOdds", 42
					end
					local ls = Instance.new("UIScale"); ls.Scale = 1.6; ls.Parent = luck
					TweenService:Create(ls, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				end
				-- NEW! sticker, tilted, beside the name
				if data.isNew == true then
					local tag = Instance.new("Frame")
					tag.AnchorPoint = Vector2.new(0, 0.5)
					-- S16: sit just past the end of the real name (it used to cover short names)
					local nameHalf = if nameLabel.TextBounds.X > 0 then nameLabel.TextBounds.X / 2 else #full * nameH * 0.34
					tag.Position = UDim2.new(0.5, math.min(gui.AbsoluteSize.X * 0.5 - nameH * 1.8, nameHalf + nameH * 0.15), PO.NameY, -nameH * 0.75)
					tag.Size = UDim2.fromOffset(nameH * 1.7, nameH * 0.62)
					tag.BackgroundColor3 = PO.NewColor
					tag.Rotation = 12
					tag.ZIndex = 44
					tag.Parent = o
					corner(tag, 8)
					stroke(tag, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					local nt = label(tag, "NEW!", white, UDim2.new(1, -8, 1, -6), UDim2.fromOffset(4, 3), 3)
					nt.ZIndex = 45
					local ts = Instance.new("UIScale"); ts.Scale = 0; ts.Parent = tag
					TweenService:Create(ts, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				end
				task.delay(G.TapAfter, function()
					if hint.Parent then
						hint.Visible = true
						TweenService:Create(hint, TweenInfo.new(0.3), { TextTransparency = 0.15 }):Play()
					end
				end)
			end

			task.spawn(function()
				local shownCount = -1
				local done = false
				while not finished and nameLabel.Parent do
					local t = now() - stopAt
					local span = math.max(1e-3, times.card - times.name)
					local u = math.clamp((t - times.name) / span, 0, 1)
					-- letters come quicker at the start and slow down for the last few
					local eased = 1 - (1 - u) ^ PO.LetterEase
					local count = if u >= 1 then #order else math.min(#order - 1, math.floor(eased * #order))
					if count ~= shownCount then
						if count > shownCount and shownCount >= 0 then
							nameScale.Scale = PO.LetterPop
							TweenService:Create(nameScale, TweenInfo.new(0.12), { Scale = 1 }):Play()
						end
						shownCount = count
						local letters = {}
						for i = 1, #full do
							local letter = string.sub(full, i, i)
							table.insert(letters, if letter == " " then " " elseif (rank[i] or 0) <= count then letter else "_")
						end
						nameLabel.Text = table.concat(letters, V.LetterGap or "")
					end
					for _, f in edges do
						f.BackgroundTransparency = 1 - edgePeak * math.clamp(u * 0.6 + (if u >= 1 then 0.4 else 0), 0, 1)
					end
					if u >= 1 and not done then
						done = true
						payoff()
					end
					if done and t > times.card + 1 then
						break
					end
					task.wait()
				end
			end)

			-- a tap skips the rest, but only once the name is complete and TapAfter has passed
			table.insert(conns, o.Activated:Connect(function()
				if now() - stopAt >= times.card + G.TapAfter then
					skipRevealOnServer()
					finish()
				end
			end))
		end

		-- 2026-11-19: keep the camera out of walls. A full-power throw lands 12 studs from
		-- the end cliff of zone 20, and the big reveals swing the camera right round the
		-- plant, which put it inside that cliff with the plant hidden behind it.
		local wallParams = RaycastParams.new()
		wallParams.FilterType = Enum.RaycastFilterType.Exclude
		wallParams.IgnoreWater = true
		do
			local skip: { Instance } = { stuff }
			for _, p in Players:GetPlayers() do
				if p.Character then
					table.insert(skip, p.Character)
				end
			end
			wallParams.FilterDescendantsInstances = skip
		end
		local wallGap = G.CameraWallGap or 3
		local wallSteps = math.max(1, G.CameraWallSteps or 6)
		local turnCap = math.huge -- the swing round only ever shrinks once a wall stops it (no flicker)
		local liftFrom = 0 -- likewise the tilt up only ever grows
		-- the first solid, visible thing between the plant and the camera spot (plus a gap)
		local function wallHit(from: Vector3, to: Vector3): number?
			local delta = to - from
			local len = delta.Magnitude
			if len < 0.1 then
				return nil
			end
			local unit = delta / len
			local origin = from
			local gone = 0
			for _ = 1, 4 do
				local hit = Workspace:Raycast(origin, unit * (len + wallGap - gone), wallParams)
				if not hit then
					return nil
				end
				local part = hit.Instance
				gone += (hit.Position - origin).Magnitude
				if part:IsA("Terrain") or (part:IsA("BasePart") and part.CanCollide and part.Transparency < 0.5) then
					return gone
				end
				-- glass, effects and see-through bits don't count: look past them
				origin = hit.Position + unit * 0.05
				gone += 0.05
			end
			return nil
		end
		local function eyeFor(focus: Vector3, baseDir: Vector3, turn: number, lift: number, dist: number, camUp: number): Vector3
			local d = CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(baseDir)
			local off = d * dist + UP:Cross(d) * dist * G.CameraSide + UP * dist * camUp
			if lift > 0 then
				local axis = off:Cross(UP)
				if axis.Magnitude > 1e-3 then
					local tilt = math.min(lift, 1.35 - math.asin(math.clamp(off.Unit.Y, -1, 1)))
					if tilt > 0 then
						off = CFrame.fromAxisAngle(axis.Unit, tilt):VectorToWorldSpace(off)
					end
				end
			end
			return focus + off
		end
		local function clearEye(anchor: Vector3, focus: Vector3, baseDir: Vector3, turn: number, dist: number, camUp: number): Vector3
			-- 1. swing round less, stopping before the wall
			if liftFrom == 0 then
				local want = math.sign(turn) * math.min(math.abs(turn), turnCap)
				for i = 0, wallSteps do
					local a = want * (1 - i / wallSteps)
					local eye = eyeFor(focus, baseDir, a, 0, dist, camUp)
					if not wallHit(anchor, eye) then
						if i > 0 then
							turnCap = math.abs(a)
						end
						return eye
					end
					if math.abs(want) < 1e-3 then
						break
					end
				end
				turnCap = 0
				liftFrom = 1
			end
			-- 2. no swing; tilt up over the wall
			for i = liftFrom, wallSteps do
				local eye = eyeFor(focus, baseDir, 0, G.CameraWallLift * i / wallSteps, dist, camUp)
				if not wallHit(anchor, eye) then
					liftFrom = i
					return eye
				end
			end
			liftFrom = wallSteps
			-- 3. last resort: move in to just in front of the wall
			local eye = eyeFor(focus, baseDir, 0, G.CameraWallLift, dist, camUp)
			local at = wallHit(anchor, eye)
			if at then
				return anchor + (eye - anchor).Unit * math.max(1, at - wallGap)
			end
			return eye
		end

		local cardShown = false
		local function step(dt: number)
			if epoch ~= revealEpoch then
				finish()
				return
			end
			local t = now() - stopAt
			if t >= times.walkEnd then
				finish()
				return
			end
			-- the camera may have been replaced (respawn): keep the one in use
			local cam = Workspace.CurrentCamera
			if not cam then
				return
			end
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end

			-- S13 charge-up: the odds count up, and one strike lands per luck level
			local counter = odds
			if counter and oneIn then
				local u = math.clamp(t / math.max(1e-3, times.wake), 0, 1)
				local value = if u >= 1 then oneIn else math.max(1, math.exp(math.log(oneIn) * u ^ RJ.OddsEase))
				local txt = "1 IN " .. Format.short(math.floor(value + 0.5))
				if counter.Text ~= txt then counter.Text = txt end
				counter.Visible = t < times.card or not luckyResult
			end
			while nextStrike <= dramaLevel do
				local at = times.sprout * (nextStrike - 0.3) / dramaLevel
				if t < at then break end
				local k = nextStrike
				nextStrike += 1
				if t - at < 0.4 then
					local c = strikeColors[math.min(k, #strikeColors)]
					strikeTint = c
					Juice.lightning(feet, c)
					Juice.ring(feet, c, 2 * scale, RJ.StrikeRing * scale * (0.7 + k * 0.25))
					Juice.pillar(feet, c, 40, RJ.StrikePillar * scale * (0.7 + k * 0.2))
					Juice.cubes(feet + UP, { c, WHITE }, 6 + k * 3, 16 + k * 3, 0.35 * scale)
					Juice.flash(c, RJ.StrikeFlash, 0.3)
					Juice.focus(math.min(1, k * RJ.FocusPer), c)
					payoffShake = math.max(payoffShake, RJ.StrikeShake + RJ.StrikeShakePer * k)
					if counter then
						counter.TextColor3 = c
						Juice.punch(counter, 1.5, 0.35)
					end
				end
			end
			if strikeTint and t < times.wake and t >= nextPulse then
				nextPulse = t + RJ.PulseSeconds
				Juice.ring(feet, strikeTint, scale, 7 * scale, 0.5, 12)
			end

			-- 1. the pause: mound rises, dirt shakes, crack opens
			local rise = math.clamp(t / math.max(1e-3, G.CrackAt), 0, 1)
			local moundCenter = feet.Y - moundH / 2 + moundH * rise -- starts buried, ends sitting on the ground
			mound.CFrame = CFrame.new(feet.X, moundCenter, feet.Z) * CFrame.Angles(0, 0, math.pi / 2)
			local top = moundCenter + moundH / 2
			if t >= G.CrackAt then
				local k = math.clamp((t - G.CrackAt) / math.max(1e-3, times.sprout - G.CrackAt), 0, 1)
				crack.Transparency = 0
				crack.Size = Vector3.new(math.max(0.05, crackLen * k), 0.06, crackWide)
				crack.CFrame = CFrame.new(feet.X, top + 0.02, feet.Z) * turnAcross
				-- S21: light shafts climb out of the crack as it builds, and go out when it sprouts
				for _, ray in crackRays do
					local along = (ray:GetAttribute("Along") :: number?) or 0
					local h = math.max(0.1, RL.CrackRayHeight * scale * k * (0.7 + 0.3 * math.sin(t * 9 + along * 7)))
					ray.Size = Vector3.new(0.3 * scale, h, 0.3 * scale)
					ray.CFrame = CFrame.new(feet.X, top, feet.Z) * turnAcross * CFrame.new(along * crackLen * k, h / 2, 0)
					ray.Transparency = if t >= times.sprout then 1 else 0.35 + 0.4 * (1 - k)
				end
			end
			for i, d in dirt do
				local a = (i / #dirt) * math.pi * 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local rim = Vector3.new(feet.X, top, feet.Z) + out * moundW * 0.45
				if t < times.sprout then
					local j = G.DirtShake * scale
					d.CFrame = CFrame.new(rim + Vector3.new(rng:NextNumber(-j, j), rng:NextNumber(0, j), rng:NextNumber(-j, j)))
				else
					local k = (t - times.sprout) / math.max(1e-3, G.DirtFlySeconds)
					if k >= 1 then
						d.Transparency = 1
					else
						d.Transparency = k
						d.CFrame = CFrame.new(rim + out * moundW * k + UP * arc(k) * moundW * 0.5)
					end
				end
			end

			-- 2. the three stages, each popping up
			local want = if t >= times.wake then 3 elseif t >= times.bud then 2 elseif t >= times.sprout then 1 else 0
			if want > stage then
				buildStage(want, if want == 3 then times.wake elseif want == 2 then times.bud else times.sprout)
			end
			local base = Vector3.new(feet.X, top, feet.Z)
			local focusHeight = PlantModels.StageHeight[1] * scale
			local suspenseK = math.clamp((t - times.sprout) / math.max(0.001, times.wake - times.sprout), 0, 1)
   local buildK = math.clamp(t / math.max(1e-3, times.sprout), 0, 1)
   local shakeAmount = if t < times.sprout then V.AnticipationShake * buildK * buildK * drama * 1.5
    elseif t < times.wake then V.AnticipationShake * suspenseK * (1 + drama * 0.5) else 0
   if payoffShake > 0 then
    shakeAmount = math.max(shakeAmount, payoffShake)
    payoffShake = math.max(0, payoffShake - dt * 1.2)
   end
   if suspense then
    suspense.Text = V.SuspenseText .. string.rep(".", math.floor(math.max(0, t) / V.DotSeconds) % 4)
   end
   for i, ray in rings do
    local k = (t - times.wake) / V.RingLife
    ray.Transparency = if k < 0 or k > 1 then 1 else math.clamp(k, 0, 1)
    if k >= 0 and k <= 1 then
     local a = i / #rings * math.pi * 2
     local radius = V.RingRadius * scale * (1 + k)
     local at = base + Vector3.new(math.cos(a) * radius, V.RingWidth, math.sin(a) * radius)
     ray.Size = Vector3.new(V.RingWidth, V.RingWidth, math.max(V.RingWidth, V.RingRadius * scale * (1 - k)))
     ray.CFrame = CFrame.lookAt(at, base + UP * V.RingWidth)
    end
   end
			local m = plant
			local dir = facing
			if m then
				local u = (t - stageStart) / math.max(1e-3, G.PopSeconds)
				-- 2026-11-18 HUGE MUTANTS: normal size until the pump-up, then beat by beat to full size
				if huge then
					local beat
					if stage == 3 then
						pumpFactor, beat = GameMath.hugePump(Config, pumpK, t - (times.wake + HR.Delay))
					else
						pumpFactor, beat = 1 / pumpK, 0
					end
					if beat > pumpBeat and beat <= HR.Beats then
						-- a thump each beat: shake, a dust ring and soil thrown up
						pumpBeat = beat
						local grown = scale * math.min(1, pumpFactor * HR.BeatOvershoot)
						payoffShake = math.max(payoffShake, HR.Shake)
						Juice.ring(base, Config.Growth.Soil:Lerp(WHITE, 0.55), grown, HR.RingSize * grown, 0.45, 10)
						Juice.cubes(
							base + UP * 0.5,
							{ G.Soil, rarityColor, WHITE },
							HR.Cubes,
							14 + beat * 4,
							0.3 * grown
						)
						if beat == HR.Beats then
							-- the last beat: HUGE! slams on with how many times bigger it got
							local screenH = math.max(1, gui.AbsoluteSize.Y)
							local h = screenH * HR.StampHeight
							local f = Instance.new("Frame")
							f.Name = "HugeStamp"
							f.BackgroundTransparency = 1
							f.Size = UDim2.new(1, 0, 0, h * 1.55)
							f.Position = UDim2.new(0, 0, HR.StampY, -h / 2)
							f.ZIndex = 45
							f.Parent = gui
							local word =
								label(f, HR.Stamp, HR.StampColor, UDim2.new(0.8, 0, 0, h), UDim2.fromScale(0.1, 0), 5)
							word.ZIndex = 45
							local sizeLine = string.gsub(HR.SizeText, "{size}", string.format("%.1f", pumpK))
							local sub = label(
								f,
								sizeLine,
								WHITE,
								UDim2.new(0.6, 0, 0, h * 0.5),
								UDim2.new(0.2, 0, 0, h * 1.02),
								4
							)
							sub.ZIndex = 45
							word.Rotation = -4
							Juice.punch(word, 1.9, 0.35)
							Juice.punch(sub, 1.5, 0.4)
							hugeStamp = f
							task.delay(HR.StampSeconds, function()
								if hugeStamp == f then
									hugeStamp = nil
								end
								f:Destroy()
							end)
						end
					end
				end
				setSize(m, popScale(u) * pumpFactor)
				if auraPending and pumpFactor == 1 and pumpBeat >= HR.Beats then
					auraPending = false
					PlantModels.addAura(Config, def, m)
					PlantModels.addEffects(Config, m)
				end
				if u < 1 then
					shakeAmount = G.PopShake * (1 - math.max(0, u))
				end
				focusHeight = ((m:GetAttribute("Height") :: number?) or focusHeight) * pumpFactor

				-- 3. eyes open, then the little jump
				if stage == 3 and t >= times.wake and not eyesOpen then
					eyesOpen = true
					PlantModels.setEyes(m, true)
     sparkle(base + UP * focusHeight * G.LookHeight, rarityColor, effect.Wake, V.BurstSize * scale)
					-- S13 payoff: star flash, the real colours, rays, ring, cubes, glints
					if shade then shade:Destroy(); shade = nil end
					for _, d in m:GetDescendants() do
						if d:IsA("Highlight") then d.Enabled = true end
					end
					-- S20: the plant's permanent tier aura and its own particles arrive with the payoff
					-- 2026-11-18: a huge mutant gets them once it has pumped up (added while it's
					-- small, the pump would blow them up too)
					if huge then
						auraPending = true
					else
						PlantModels.addAura(Config, def, m)
						PlantModels.addEffects(Config, m)
					end
					local mid = base + UP * focusHeight * G.LookHeight
					Juice.release()
					Juice.flash(WHITE, RJ.StarStrength[dramaLevel] or 0.3, 0.35)
					Juice.starFlash(Juice.onScreen(mid))
					Juice.ring(base, payTint, 2 * scale, RJ.PayoffRing * scale * (1 + dramaLevel * 0.35))
					if dramaLevel >= 2 then
						Juice.ring(base, WHITE, scale, RJ.PayoffRing * scale * (1.6 + dramaLevel * 0.35), 0.8, 10)
					end
					-- S21 reveal levels: a light pillar (1+), a sky flash (4+), the tier's signature effect
					if dramaLevel >= RL.PillarFrom then
						Juice.pillar(base, payTint, RL.PillarHeight[dramaLevel] or 60, RL.PillarWidth * scale, 0.6 + dramaLevel * 0.15)
					end
					if dramaLevel >= RL.SkyFlashFrom then
						Juice.flash(payTint:Lerp(WHITE, 0.6), RL.SkyFlash[dramaLevel] or 0.5, 0.5 + dramaLevel * 0.1)
						Juice.shock(base, payTint, scale, RJ.PayoffRing * scale * 3, 0.9)
					end
					local stopSig = RevealSignature.play(Config, def.Rarity, base, scale, focusHeight, stuff)
					stuff.Destroying:Once(stopSig)
					Juice.cubes(mid, { WHITE, payTint, rarityColor }, RJ.Cubes[dramaLevel] or 12, 15 + dramaLevel * 4, 0.42 * scale)
					Juice.sparkles(mid, payTint, RJ.Glints[dramaLevel] or 12, 6 * scale, 1.2 * scale)
					-- S16: always a coloured sunburst (a plain one was white on a bright world)
					sunburst = Juice.rays(if dramaLevel > 0 then payTint else Config.Hype.CalmRays)
					if dramaLevel > 0 then -- S21: no shake at all on an ordinary result (comfort)
						payoffShake = math.max(payoffShake, 0.1 + dramaLevel * 0.06)
					end
					if odds then
						odds.TextColor3 = if dramaLevel > 0 then payTint else WHITE
						Juice.punch(odds, 1.6, 0.4)
					end
				end
				-- The awarded plant stays here until the server puts it in hand.
				local w = (t - times.wake) / math.max(1e-3, G.WakeSeconds)
				local jump = arc((w - G.JumpAt) / math.max(1e-3, 1 - G.JumpAt)) * G.JumpHeight * scale * pumpFactor
				local afterWake = math.max(0, t - times.wake)
    local sway = if stage == 3 and eyesOpen then math.sin(afterWake * V.SwayRate) * V.Sway else math.sin(t * V.AnticipationRate) * V.Sway * suspenseK
    PlantModels.pose(joints, sway + (if w > G.JumpAt and w < 1 then math.sin(math.clamp((w - G.JumpAt) / (1 - G.JumpAt), 0, 1) * math.pi) * V.LeafLift else 0), shown)
    local cf = (CFrame.lookAt(base, base + facing) + UP * jump) * CFrame.Angles(0, 0, sway)
				PlantModels.place(m, cf)
				PlantModels.animate(Config, m, t, 0, shown) -- S20: moving pieces and the aura

				-- mutation glow and rainbow colours
				local pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2 / math.max(1e-3, G.GlowSeconds))
				local l = glow
				if l then
					l.Brightness = G.GlowBrightness * pulse
				end
				if #paint > 0 then
					local c = Color3.fromHSV((t / math.max(1e-3, G.GlowSeconds * 3)) % 1, 0.65, 1)
					for _, p in paint do
						p.Color = c
					end
				end
			end

			-- Anticipation motes orbit the seed, then peel outward and fade.
   for i, mote in orbit do
    local a = i / #orbit * math.pi * 2 + t * V.OrbitSpeed
    local release = math.clamp((t - times.wake) / V.SettleSeconds, 0, 1)
    local radius = V.OrbitRadius * scale * (1 - V.MoteContraction * suspenseK) * (1 + release)
    mote.CFrame = CFrame.new(feet + Vector3.new(math.cos(a) * radius, (V.OrbitHeight + release * V.OrbitLift) * scale, math.sin(a) * radius)) * CFrame.Angles(a, a, a)
    mote.Transparency = V.OrbitFade + (1 - V.OrbitFade) * release
   end

   SeedEffects.updateReveal(Config,rarityGeometry,feet,focusHeight,scale,t,times.wake)
   -- 4. the card
			if t >= times.name and not cardShown then
				cardShown = true
				showCard(t)
			end

			-- the camera: low and close in front, gently pulling back before delivery
			local u = math.clamp((t - times.sprout) / math.max(1e-3, times.card - times.sprout), 0, 1)
			u = 1 - (1 - u) * (1 - u)
			-- 2026-11-18 HUGE MUTANTS: the camera backs off only part of the way as it pumps up
			local hugeK = if huge then math.clamp(math.log(pumpFactor * pumpK) / math.log(pumpK), 0, 1) else 0
			local camScale = if huge then baseScale * (pumpK * pumpFactor) ^ HR.CameraFollow else scale
			local dist = (G.CameraStart + (G.CameraEnd - G.CameraStart) * u) * camScale
			if t >= times.walk then
				dist *= 1 + (G.WalkCameraBack - 1) * math.clamp((t - times.walk) / math.max(1e-3, G.WalkSeconds), 0, 1)
			end
			-- Fit the whole silhouette on portrait and landscape screens.
   local aspect = cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
   local halfFov = math.rad(cam.FieldOfView / 2)
   local fullHeight = math.max(focusHeight, PlantModels.StageHeight[stage > 0 and stage or 1] * scale * pumpFactor)
   local fullWidth = if plant then (tonumber(plant:GetAttribute("Width")) or fullHeight) * math.max(pumpFactor, shown) else fullHeight
   local fill = if huge then 1 + (HR.ScreenFill - 1) * hugeK else 1 -- a huge plant may fill more of the screen
   dist = math.max(dist, fullHeight * V.CameraHeightFit * fill / (2 * math.tan(halfFov)), fullWidth * V.CameraMargin * fill / (2 * math.tan(halfFov) * math.max(0.1, aspect)))
   -- S21: from level 3 the camera swings right round the plant (Config.RevealLevels.OrbitTurn)
   local orbitAmount = if dramaLevel >= RL.OrbitFrom then (RL.OrbitTurn[dramaLevel] or V.CameraOrbit) else V.CameraOrbit
   local orbitTurn = orbitAmount * math.sin(math.min(1, math.max(0, t / times.card)) * math.pi / 2)
   focusShown += (focusHeight - focusShown) * (1 - math.exp(-V.CameraFocusGlide * dt))
   local focus = base + UP * (focusShown * G.LookHeight - dist * math.tan(halfFov) * (1 - 2 * V.PlantScreenY))
			local camUp = G.CameraUp * (if huge then 1 + (HR.CameraLow - 1) * hugeK else 1) -- lower = looking up at a huge one
			-- 2026-11-19: the swing round and the camera spot, kept clear of walls (see clearEye)
			local eye = clearEye(base + UP * math.max(2, focusShown * 0.5), focus, dir, orbitTurn, dist, camUp)
			if snapCamera and os.clock() - revealStartClock >= Config.RevealCut.DipSeconds * 0.35 then
				snapCamera = false
				camCF = CFrame.lookAt(eye, focus)
			elseif snapCamera then
				-- still dipping: hold the old view
			else
				camCF = camCF:Lerp(CFrame.lookAt(eye, focus), 1 - math.exp(-G.CameraGlide * dt))
			end
			local vg = vignette
			if vg and vg.Visible and t >= times.card then
				local k = math.clamp((t - times.card) / 0.4, 0, 1)
				for _, f in vg:GetChildren() do
					local g = f:FindFirstChildOfClass("UIGradient")
					if g then
						g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, Config.RevealCut.VignetteStrength + (1 - Config.RevealCut.VignetteStrength) * k), NumberSequenceKeypoint.new(1, 1) })
					end
				end
			end
			local shake = if shakeAmount > 0
				then Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * shakeAmount * shakeComfort() -- S18: the SHAKE button
				else Vector3.zero
			cam.CFrame = camCF * CFrame.new(shake)
			if sunburst then
				local center = base + UP * focusHeight * 0.55
				local away = center - cam.CFrame.Position
				local behind = if away.Magnitude > 0.1 then away.Unit else Vector3.zero
				sunburst.update(center + behind * math.max(2, fullWidth), fullHeight * RJ.RaySize, (RJ.RayStrength[dramaLevel] or 0.5) * math.clamp((t - times.wake) / 0.25, 0, 1))
			end
		end

		table.insert(conns, RunService.RenderStepped:Connect(function(dt: number)
			if finished then
				return
			end
			local stepOk, stepErr = pcall(step, dt)
			if not stepOk then
				warn("[CritterUi] growth reveal stopped: " .. tostring(stepErr))
				finish()
			end
		end))
		-- if anything goes wrong, give everything back a little after it should have ended
		task.delay(math.min(times.walkEnd + G.SafetySeconds, math.max(0, stopAt + times.walkEnd + G.SafetySeconds - now())), finish)
	end)
	if not ok then
		warn("[CritterUi] growth reveal failed: " .. tostring(err))
		finish()
	end
end

----------------------------------------------------------------------
-- A pending Caught event belongs to the body that threw the seed. A respawn
-- must not let its delayed card take over the new body's camera.
local function cancelCharacterReveal()
	revealEpoch += 1
	local cancel = cancelActiveReveal
	if cancel then
		cancel()
	end
end
me.CharacterRemoving:Connect(cancelCharacterReveal)
me.CharacterAdded:Connect(cancelCharacterReveal)

----------------------------------------------------------------------
-- Carrying: "Plant your garden", a marker over your pen, "TAP TO PLACE!" inside it
----------------------------------------------------------------------
local quest = label(gui, "Plant your garden", Color3.new(1, 1, 1), UDim2.fromScale(0.5, 0.055), UDim2.fromScale(0.25, 0.085), 3)
quest.Name = "Quest"
quest.Visible = false

-- After M4 (owner's request): no PLACE button. Once you're inside your own pen,
-- "TAP TO PLACE!" shows under the character (like "TAP TO THROW!") and you tap a
-- spot on the pen floor to put the critter there (tap anywhere else: where you stand).
local place = label(gui, Config.Pen.TapText, Color3.new(1, 1, 1), UDim2.fromScale(0.42, 0.075), UDim2.fromScale(Config.Launch.TapTextX, Config.Launch.TapTextY), 3.5)
place.Name = "TapToPlace"
place.AnchorPoint = Vector2.new(0.5, 0.5)
place.Visible = false
place.BackgroundTransparency = 0
place.BackgroundColor3 = UI.Green
UiKit.corner(place, UI.ButtonRadius)
UiKit.bevel(place)
local placeScale = Instance.new("UIScale")
placeScale.Parent = place
local lastPlace = 0
local tapParams = RaycastParams.new()
tapParams.FilterType = Enum.RaycastFilterType.Exclude
tapParams.RespectCanCollide = true -- go through the invisible pen box down to the floor

local function tapToPlace(screenPos: Vector2)
	if not place.Visible or me:GetAttribute("UiBusy") or me:GetAttribute("CameraBusy") then
		return
	end
	if os.clock() - lastPlace < UI.ActionCooldown then
		return
	end
	lastPlace = os.clock()
	-- where on the ground did the tap land? (the server checks it's inside your pen)
	local cam = Workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screenPos.X, screenPos.Y)
	local ignore: { Instance } = { revealFx }
	if me.Character then
		table.insert(ignore, me.Character)
	end
	tapParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, tapParams)
	gameRemote:FireServer("PlaceHeld", if hit then hit.Position else nil)
end

-- phones: a tap (not a camera drag) in the world
UserInputService.TouchTapInWorld:Connect(function(pos: Vector2, processedByUI: boolean)
	if not processedByUI then
		tapToPlace(pos)
	end
end)
-- computers: a left click
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		tapToPlace(Vector2.new(input.Position.X, input.Position.Y))
	end
end)

-- yellow floating marker over your pen (like the reference)
local markerAnchor = Instance.new("Part")
markerAnchor.Name = "PenMarker"
markerAnchor.Anchored = true
markerAnchor.CanCollide = false
markerAnchor.CanQuery = false
markerAnchor.CanTouch = false
markerAnchor.Transparency = 1
markerAnchor.Size = Vector3.new(1, 1, 1)
local markerGui = Instance.new("BillboardGui")
markerGui.Size = UDim2.fromOffset(64, 64)
markerGui.AlwaysOnTop = true
markerGui.LightInfluence = 0
markerGui.Enabled = false
markerGui.Parent = markerAnchor
local diamond = Instance.new("Frame")
diamond.AnchorPoint = Vector2.new(0.5, 0.5)
diamond.Position = UDim2.fromScale(0.5, 0.5)
diamond.Size = UDim2.fromScale(0.62, 0.62)
diamond.Rotation = 45
diamond.BackgroundColor3 = Color3.fromRGB(255, 215, 40)
diamond.Parent = markerGui
corner(diamond, 6)
stroke(diamond, 4)
markerAnchor.Parent = revealFx

RunService.Heartbeat:Connect(function()
	local carrying = ((me:GetAttribute("Carrying") :: string?) or "") ~= ""
	local busyNow = me:GetAttribute("CameraBusy") == true
	local throwState = me:GetAttribute("ThrowState")
	local show = carrying and not busyNow and throwState ~= "Aiming" and throwState ~= "Thrown" and me:GetAttribute("UiBusy") ~= true and me:GetAttribute("Training") ~= true
	quest.Visible = false
	local pen = myPen()
	local area = pen and pen:FindFirstChild("PenArea") :: BasePart?
	markerGui.Enabled = show and area ~= nil
	if area then
		markerAnchor.CFrame = CFrame.new(area.Position + Vector3.new(0, 9 + math.sin(os.clock() * 3) * 1, 0))
	end
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local inside = show and root ~= nil and inMyPen((root :: BasePart).Position)
	place.Visible = inside and not me:GetAttribute("UiBusy")
	if inside then
		placeScale.Scale = 1 + math.sin(os.clock() * 6) * 0.05
	end
	-- the pen marker hides once you're inside
	if inside then
		markerGui.Enabled = false
	end
end)

-- Placed: sparkles and a "+$2/s" rising from where it landed
local function onPlaced(data: any)
	local def = GameMath.critter(Config, data.species)
	local color = if def then GameMath.rarityColor(Config, def.Rarity) else Color3.new(1, 1, 1)
	sparkle(data.at + Vector3.new(0, 1.5, 0), color, 20, 1)
	Juice.pop(data.at, Config.UI.Green, Config.MomentJuice.PlaceSize)
	playEmote("Plant", Config.Emotes.PlantSpeed, data.at)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(data.at + Vector3.new(0, 5, 0))
	a.Parent = revealFx
	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.fromOffset(160, 50)
	bg.AlwaysOnTop = false -- S16: AlwaysOnTop labels never drew (checked live)
	bg.LightInfluence = 0
	bg.Parent = a
	label(bg, "+" .. Format.money(data.income) .. "/s", Color3.fromRGB(110, 235, 80), UDim2.fromScale(1, 1), nil, 3)
	TweenService:Create(a, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { CFrame = a.CFrame + Vector3.new(0, 6, 0) }):Play()
	task.delay(1.5, function()
		a:Destroy()
	end)
end


----------------------------------------------------------------------
-- Animals button (paw icon, right side)
----------------------------------------------------------------------
local animals = Instance.new("TextButton")
animals.Name = "AnimalsButton"
animals.AnchorPoint = Vector2.new(0, 0)
animals.Position = UDim2.new(0, 12, Config.ProgressArt.NavY, Config.ProgressArt.NavHeight/2 + Config.ProgressArt.NavGap)
animals.Size = UDim2.fromOffset(Config.ProgressArt.NavWidth, Config.ProgressArt.NavHeight)
animals.BackgroundColor3 = Color3.fromRGB(255, 165, 50)
animals.AutoButtonColor = true
animals.Text = ""
animals.Parent = gui
corner(animals, UI.ButtonRadius)
UiKit.bevel(animals)
stroke(animals, 4).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
-- A sprout icon, flat and readable at phone size.
local sprout = Instance.new("Frame")
sprout.BackgroundTransparency = 1
sprout.Size = UDim2.fromOffset(56, 52)
sprout.Position = UDim2.new(0.5, -28, 0, 6)
sprout.Parent = animals
sprout.Visible = false
local function leaf(x: number, y: number, w: number, h: number, turn: number)
 local f = Instance.new("Frame")
 f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
 f.BackgroundColor3 = Config.Growth.Leaf
 f.Rotation = turn
 f.Parent = sprout
 corner(f, 6)
 stroke(f, 2.5)
end
leaf(24, 20, 8, 30, 0)
leaf(5, 10, 25, 17, 25)
leaf(27, 4, 25, 17, -25)
local animalsText = label(animals, "My Plants", Color3.new(1, 1, 1), UDim2.new(1, -8, 1, -10), UDim2.fromOffset(4,5), 2.5)
animalsText.Name = "Label"
UiKit.navigation(animals,3) -- S10: after its label exists, so the tile can restyle it

----------------------------------------------------------------------
-- My Critters panel
----------------------------------------------------------------------
-- S15: laid out like Throw Food For Animals' "My Animals": a tall panel docked
-- on the right, a count pill in the header, "IN YOUR GARDEN x/y", one row per
-- plant (picture, name, $/s, EQUIP and SELL stacked) and a wide EQUIP BEST bar.
local PP = Config.PlantsPanel
local panel = Instance.new("Frame")
panel.Name = "MyCritters"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -PP.EdgeGap, 0.5, PP.DropY)
panel.Size = UDim2.fromScale(PP.Width, PP.Height)
panel.BackgroundColor3 = UI.Panel
panel.Visible = false
panel.ZIndex = 10
panel.Parent = gui
corner(panel, 12)
stroke(panel, 5)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MinSize = Vector2.new(PP.MinWidth, 320)
panelLimit.MaxSize = Vector2.new(PP.MaxWidth, PP.MaxHeight)
panelLimit.Parent = panel
local HEADER = PP.HeaderHeight
local header = headerBar(panel, "My Plants", HEADER, UI.HeaderPlants)
local close = closeButton(header, HEADER)

-- the count pill in the header: "2/6"
local countPill = Instance.new("Frame")
countPill.Name = "CountPill"
countPill.AnchorPoint = Vector2.new(1, 0.5)
countPill.Position = UDim2.new(1, -PP.PillRight, 0.5, -2)
countPill.Size = UDim2.fromOffset(PP.PillWidth, HEADER - 22)
countPill.BackgroundColor3 = UI.Panel
countPill.BackgroundTransparency = 0.25
countPill.ZIndex = header.ZIndex + 2
countPill.Parent = header
corner(countPill, 999)
stroke(countPill, 3)
local slots = label(countPill, "0/10", UI.Text, UDim2.new(1, -12, 1, -6), UDim2.fromOffset(6, 3), 3)
slots.Name = "GardenCount"
slots.ZIndex = countPill.ZIndex + 1
local incomeLine = label(header, "$0/s", UI.StatMoney, UDim2.fromOffset(1, 1), UDim2.fromOffset(-10, -10), 0)
incomeLine.Visible = false -- income is already on the HUD

local onPlot = label(panel, "IN YOUR GARDEN 0/10", UI.Text, UDim2.new(1, -28, 0, PP.SubHeight), UDim2.fromOffset(14, HEADER + 8), 2.5)
onPlot.Name = "InGarden"
onPlot.TextXAlignment = Enum.TextXAlignment.Left
onPlot.ZIndex = panel.ZIndex + 1

local equipBest = button(panel, "EQUIP BEST", PP.EquipBestColor, UDim2.new(1, -24, 0, PP.EquipBestHeight), UDim2.new(0, 12, 1, -PP.EquipBestHeight - 12), 12)
equipBest.Name = "EquipBest"
equipBest.ZIndex = panel.ZIndex + 2
-- Playtest 2026-11-18 (Selim: selling "has nothing to do with our backpack", plus a sell all):
-- the Sell stall opens this panel as "Sell Plants": only the plants NOT in your garden, a SELL
-- button on each and SELL ALL at the bottom. My Plants (the tile) is for equipping only.
local mode = "Plants" -- "Plants" (the tile) or "Sell" (the Sell stall)
local sellAll = button(
	panel,
	"SELL ALL",
	PP.SellAllColor,
	UDim2.new(1, -24, 0, PP.EquipBestHeight),
	UDim2.new(0, 12, 1, -PP.EquipBestHeight - 12),
	12
)
sellAll.Name = "SellAll"
sellAll.ZIndex = panel.ZIndex + 2
sellAll.Visible = false
local sellAllArmed = 0
local sellAllTotal, sellAllCount = 0, 0
local function setHeader(title: string, color: Color3)
	local t = header:FindFirstChild("Title") :: TextLabel?
	if t then
		t.Text = title
	end
	header.BackgroundColor3 = color
	local foot = header:FindFirstChild("HeaderFoot") :: Frame?
	if foot then
		foot.BackgroundColor3 = color
	end
	local lip = header:FindFirstChild("HeaderLip") :: Frame?
	if lip then
		lip.BackgroundColor3 = color:Lerp(UI.Ink, UI.ButtonShade)
	end
end

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 10, 0, HEADER + PP.SubHeight + 14)
list.Size = UDim2.new(1, -20, 1, -(HEADER + PP.SubHeight + PP.EquipBestHeight + 34))
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = UI.Muted
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = panel.ZIndex
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, PP.RowGap)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 4)
listPad.PaddingBottom = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 8)
listPad.Parent = list

local empty = label(panel, "Throw a seed to find your first plant!", UI.Text, UDim2.new(1, -40, 0, 60), UDim2.new(0, 20, 0, HEADER + PP.SubHeight + 40), 2.5)
empty.ZIndex = panel.ZIndex + 1
empty.LayoutOrder = 0

local lastPress = 0
local function canPress(): boolean
	local t = os.clock()
	if t - lastPress < UI.ActionCooldown then
		return false
	end
	lastPress = t
	return true
end

local STATE_ORDER = { Held = 0, Pen = 1, Stored = 3 }
local STATE_TEXT = { Held = "In your hands", Pen = "In garden", Stored = "Picked up" }

local function critterIcon(parent: Instance, def: any, mutation: any)
	-- a tiny drawn critter face: body colour square with eyes and a snout
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(56, 56)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.BackgroundColor3 = if mutation and mutation.Id == "Golden" then mutation.Color else def.Body
	box.Parent = parent
	corner(box, 12)
	stroke(box, 3)
	if mutation and mutation.Id == "Rainbow" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 120)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 100)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 140, 190)),
		})
		g.Rotation = 45
		g.Parent = box
		box.BackgroundColor3 = Color3.new(1, 1, 1)
	end
	for _, x in { 14, 34 } do
		local e = Instance.new("Frame")
		e.Size = UDim2.fromOffset(8, 11)
		e.Position = UDim2.fromOffset(x, 16)
		e.BackgroundColor3 = Color3.fromRGB(35, 30, 45)
		e.BorderSizePixel = 0
		e.Parent = box
		corner(e, 3)
	end
	local s = Instance.new("Frame")
	s.Size = UDim2.fromOffset(20, 10)
	s.Position = UDim2.fromOffset(18, 34)
	s.BackgroundColor3 = def.Belly or def.Accent
	s.BorderSizePixel = 0
	s.Parent = box
	corner(s, 4)
	if mutation and mutation.Id == "Giant" then
		local g = label(box, "XL", Color3.new(1, 1, 1), UDim2.fromOffset(26, 18), UDim2.fromOffset(32, -6), 2)
		g.Rotation = 10
	end
end

-- S22 (Selim): the real 3D plant in each My Plants row, like the Index, with its
-- mutation and weather looks. Falls back to the drawn face for non-plants.
local function buildPortrait(parent: Instance, def: any, mutation: any, weather: any): boolean
	if not PP.Portrait3D or def.Shape ~= "Plant" then
		return false
	end
	local ok, model = pcall(PlantModels.build, Config, def, mutation, 3, weather)
	if not ok or not model then
		return false
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "PlantPreview"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.4, -1, 0.6)
	vp.Ambient = PP.PortraitAmbient or Color3.fromRGB(205, 213, 218)
	vp.Parent = parent
	local world = Instance.new("WorldModel")
	world.Parent = vp
	PlantModels.setEyes(model, true)
	model.Parent = world
	PlantModels.addAura(Config, def, model, false, false) -- halo and stars of rarer plants (no particles or outline here)
	PlantModels.animate(Config, model, 0)
	local cf, size = model:GetBoundingBox()
	local extent = math.max(size.X, size.Y, size.Z)
	local camera = Instance.new("Camera")
	camera.FieldOfView = PP.PortraitFov or 36
	local center = cf.Position
	camera.CFrame = CFrame.lookAt(center + Vector3.new(extent * 0.35, extent * (PP.PortraitLift or 0.12), -extent * (PP.PortraitDistance or 1.9)), center)
	camera.Parent = vp
	vp.CurrentCamera = camera
	-- pre-S24 fix S20-3: the outline can't draw in here, so the tile gets a ring in the aura's colour
	local auraColor = PlantModels.auraColor(Config, def)
	if auraColor and parent:IsA("GuiObject") then
		local TR = Config.PlantAuras.TileRing
		UiKit.ring(parent, auraColor, TR.Thickness, TR.Inset, 10)
	end
	return true
end
-- a failed 3D portrait falls back to the flat icon instead of breaking the panel
local function plantPortrait(parent: Instance, def: any, mutation: any, weather: any): boolean
	local ok, made = pcall(buildPortrait, parent, def, mutation, weather)
	if ok and made then
		return true
	end
	for _, name in { "PlantPreview", "AuraRing" } do
		local left = parent:FindFirstChild(name)
		if left then
			left:Destroy()
		end
	end
	return false
end

local function myFolder(): Instance?
	return me:FindFirstChild("Critters")
end

local function buildRows()
	sellAllTotal, sellAllCount = 0, 0
	for _, c in list:GetChildren() do
		if c:IsA("Frame") and c.Name == "Row" then
			c:Destroy()
		end
	end
	local folder = myFolder()
	local entries = if folder then folder:GetChildren() else {}
	table.sort(entries, function(a, b)
		local sa = STATE_ORDER[(a:GetAttribute("State") :: string?) or "Stored"] or 3
		local sb = STATE_ORDER[(b:GetAttribute("State") :: string?) or "Stored"] or 3
		if sa ~= sb then
			return sa < sb
		end
		local ia = (a:GetAttribute("Income") :: number?) or 0
		local ib = (b:GetAttribute("Income") :: number?) or 0
		if ia ~= ib then
			return ia > ib
		end
		return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
	end)
	for order, e in entries do
		local def = GameMath.critter(Config, e:GetAttribute("Species") :: string)
		if def then
			local mutationId = e:GetAttribute("Mutation") :: string?
			local mutation = GameMath.mutation(Config, mutationId)
			local state = (e:GetAttribute("State") :: string?) or "Stored"
			local income = (e:GetAttribute("Income") :: number?) or 0
			local id = tonumber(e.Name) or 0

			if mode == "Sell" and state == "Pen" then
				continue -- playtest 2026-11-18: garden plants are never in the Sell menu
			end
			-- S15: one TFFA-style row per plant. No rarity colour or word.
			local row = Instance.new("Frame")
			row.Name = "Row"
			row.LayoutOrder = order
			row.Size = UDim2.new(1, -4, 0, PP.RowHeight)
			row.BackgroundColor3 = UI.Row
			row.ZIndex = list.ZIndex + 1
			row.Parent = list
			corner(row, 12)
			stroke(row, 3, if state == "Held" then UI.Green else UI.Ink)

			local portrait = Instance.new("Frame")
			portrait.Name = "Portrait"
			portrait.AnchorPoint = Vector2.new(0, 0.5)
			portrait.Position = UDim2.new(0, 8, 0.5, 0)
			local pSize = math.min(PP.RowHeight - 16, PP.PortraitMax or 84)
			portrait.Size = UDim2.fromOffset(pSize, pSize)
			portrait.BackgroundColor3 = PP.PortraitColor
			portrait.ZIndex = row.ZIndex + 1
			portrait.Parent = row
			corner(portrait, 10)
			stroke(portrait, 3)
			UiKit.studs(portrait, 16, 0.6)
			if not plantPortrait(portrait, def, mutation, GameMath.mutation(Config, e:GetAttribute("Weather") :: string?)) then
				critterIcon(portrait, def, mutation)
			end
			for _, d in portrait:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex = portrait.ZIndex + 1 end end

			local textLeft = pSize + 18
			local textTop = math.max(0, (PP.RowHeight - 84) / 2)
			local textRight = PP.ButtonWidth + 18
			local weatherId = e:GetAttribute("Weather") :: string?
			local weather = GameMath.mutation(Config, weatherId)
			local tags = {}
			for _, m in { mutation, weather } do
				if m then table.insert(tags, string.upper(m.Name or m.Id)) end
			end
			local tagSource = mutation or weather
			local tagColor = if tagSource then tagSource.Color else UI.Text
			-- 2026-11-19 money fix: the zone it came from leads the small top line (Config.ZoneTag)
			local zoneText, zoneColor = GameMath.zoneTag(Config, def)
			local showZone = Config.ZoneTag and Config.ZoneTag.MyPlants and zoneText ~= ""
			if #tags > 0 or showZone then
				local tag = label(row, table.concat(tags, " + "), tagColor, UDim2.new(1, -(textLeft + textRight), 0, 16), UDim2.fromOffset(textLeft, textTop + 8), 2)
				tag.Name = "Mutations"
				tag.TextXAlignment = Enum.TextXAlignment.Left
				tag.ZIndex = row.ZIndex + 2
				if showZone then
					local function hex(c: Color3): string
						return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
					end
					local zonePart = '<font color="' .. hex(zoneColor or UI.Text) .. '">' .. zoneText .. "</font>"
					local mutPart = if #tags > 0 then '  <font color="' .. hex(tagColor) .. '">' .. table.concat(tags, " + ") .. "</font>" else ""
					tag.RichText = true
					tag.Text = zonePart .. mutPart
					tags = { zoneText } -- (the name and $/s lines sit under the top line)
				end
			end
			local n = label(row, def.Name, UI.Text, UDim2.new(1, -(textLeft + textRight), 0, 26), UDim2.fromOffset(textLeft, textTop + (if #tags > 0 then 24 else 14)), 2.5)
			n.Name = "PlantName"
			n.TextXAlignment = Enum.TextXAlignment.Left
			n.ZIndex = row.ZIndex + 2
			local where = if state == "Held" then "  in hands" elseif state == "Stored" then "  picked up" else ""
			local info = label(row, Format.money(income) .. "/s" .. where, UI.StatMoney, UDim2.new(1, -(textLeft + textRight), 0, 20), UDim2.fromOffset(textLeft, textTop + (if #tags > 0 then 52 else 46)), 2.5)
			info.Name = "Income"
			info.TextXAlignment = Enum.TextXAlignment.Left
			info.ZIndex = row.ZIndex + 2

			local bh = (PP.RowHeight - 20) / 2 -- S15: two stacked buttons, each at least 44 px tall for thumbs
			-- playtest 2026-11-18: My Plants rows get EQUIP (and SELL only if PP.SellInPlants);
			-- Sell Plants rows get SELL. A lone button sits in the middle of the row.
			local showEquip = mode == "Plants"
			local showSell = mode == "Sell" or PP.SellInPlants == true
			local single = not (showEquip and showSell)
			local price = (e:GetAttribute("SellPrice") :: number?) or GameMath.sellPrice(Config, def.Id, mutationId, weatherId)
			sellAllTotal += price
			sellAllCount += 1
			if showEquip then
				local move = button(
					row,
					if state == "Held" then "UNEQUIP" else "EQUIP",
					if state == "Held" then UI.Grey else UI.Blue,
					UDim2.fromOffset(PP.ButtonWidth, bh),
					if single
						then UDim2.new(1, -PP.ButtonWidth - 8, 0.5, -bh / 2)
						else UDim2.new(1, -PP.ButtonWidth - 8, 0, 8),
					10
				)
				move.Name = "EquipPlant"
				move.ZIndex = row.ZIndex + 2
				move.Activated:Connect(function()
					if canPress() then
						gameRemote:FireServer(if state == "Held" then "Unequip" else "Equip", id)
					end
				end)
			end
			if not showSell then
				continue
			end
			local sellText = "SELL " .. Format.money(price)
			local sell = button(
				row,
				sellText,
				UI.Red,
				UDim2.fromOffset(PP.ButtonWidth, bh),
				if single
					then UDim2.new(1, -PP.ButtonWidth - 8, 0.5, -bh / 2)
					else UDim2.new(1, -PP.ButtonWidth - 8, 1, -bh - 8),
				10
			)
			sell.Name = "SellPlant"
			sell.ZIndex = row.ZIndex + 2
			local armed = 0
			sell.Activated:Connect(function()
				if not canPress() then
					return
				end
				-- two taps to sell, so nobody sells a plant by accident
				if os.clock() - armed < 2.5 then
					gameRemote:FireServer("Sell", id)
					armed = 0
				else
					armed = os.clock();
					(sell:FindFirstChild("Label") :: TextLabel).Text = "SURE?"
					task.delay(2.5, function()
						if sell.Parent and os.clock() - armed >= 2.4 then
							(sell:FindFirstChild("Label") :: TextLabel).Text = sellText
						end
					end)
				end
			end)
		end
	end
end

local function sellAllText(): string
	return if sellAllCount > 0 then "SELL ALL  " .. Format.money(sellAllTotal) else "SELL ALL"
end

local function refreshTop()
	local count = (me:GetAttribute("PenCount") :: number?) or 0
	local slotsN = (me:GetAttribute("PenSlots") :: number?) or Config.Pen.StartSlots
	-- playtest 2026-11-18: the Sell menu counts what it would sell; the garden is kept
	local selling = mode == "Sell"
	setHeader(if selling then PP.SellTitle else "My Plants", if selling then PP.SellHeaderColor else UI.HeaderPlants)
	equipBest.Visible = not selling
	sellAll.Visible = selling
	sellAllArmed = 0
	local sellLabel = sellAll:FindFirstChild("Label") :: TextLabel?
	if sellLabel then
		sellLabel.Text = sellAllText()
	end
	sellAll.BackgroundTransparency = if sellAllCount > 0 then 0 else 0.4
	local rows = 0
	for _, c in list:GetChildren() do
		if c:IsA("Frame") and c.Name == "Row" then
			rows += 1
		end
	end
	empty.Text = if selling then PP.SellEmpty else "Throw a seed to find your first plant!"
	empty.Visible = rows == 0
	if selling then
		slots.Text = tostring(sellAllCount)
		onPlot.Text = PP.SellNote
		return
	end
	slots.Text = count .. "/" .. slotsN
	onPlot.Text = "IN YOUR GARDEN " .. count .. "/" .. slotsN
	-- S17: +5% income for each zone whose 7 plants are all found (worked out by the server)
	local zonesDone = (me:GetAttribute("ZonesComplete") :: number?) or 0
	if zonesDone > 0 then
		local bonus = math.floor(zonesDone * ((Config.ZoneCompletion or {}).IncomeBonus or 0) * 100 + 0.5)
		onPlot.Text ..= "   ZONE BONUS +" .. bonus .. "%"
	end
	incomeLine.Text = Format.money((me:GetAttribute("Income") :: number?) or 0) .. "/s"
end

local rebuildQueued = false
local function queueRebuild()
	if not panel.Visible or rebuildQueued then
		return
	end
	rebuildQueued = true
	task.delay(0.1, function()
		rebuildQueued = false
		if panel.Visible then
			buildRows()
			refreshTop()
		end
	end)
end

local function hookFolder(f: Instance)
	f.ChildAdded:Connect(function(e)
		queueRebuild()
		e.AttributeChanged:Connect(queueRebuild)
	end)
	f.ChildRemoved:Connect(queueRebuild)
	for _, e in f:GetChildren() do
		e.AttributeChanged:Connect(queueRebuild)
	end
end
if me:FindFirstChild("Critters") then
	hookFolder(me:FindFirstChild("Critters") :: Instance)
end
me.ChildAdded:Connect(function(c)
	if c.Name == "Critters" then
		hookFolder(c)
	end
end)
for _, attr in { "PenCount", "PenSlots", "Income", "ZonesComplete" } do
	me:GetAttributeChangedSignal(attr):Connect(function()
		if panel.Visible then
			refreshTop()
		end
	end)
end

local function openPanel(on: boolean, newMode: string?)
	if newMode then
		mode = newMode
	end
	panel.Visible = on
	me:SetAttribute("PlantsOpen", on) -- sound pass: SoundClient plays Open / Close
	if on then me:SetAttribute("MenuRequested", "Plants") end
	setBusy("Panel", on)
	if on then
		buildRows()
		refreshTop()
		-- S15: slides in from the right edge with a little overshoot
		panel.Position = UDim2.new(1, PP.SlideFrom, 0.5, PP.DropY)
		TweenService:Create(panel, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -PP.EdgeGap, 0.5, PP.DropY) }):Play()
	end
end

for _, attr in {"IndexOpen", "ShopOpen", "StoreOpen", "AdminOpen"} do
 me:GetAttributeChangedSignal(attr):Connect(function() setBusy("Panel", panel.Visible) end)
end
me:GetAttributeChangedSignal("MenuRequested"):Connect(function()
 if me:GetAttribute("MenuRequested") ~= "Plants" and panel.Visible then openPanel(false) end
end)
local function navVisibility()
 animals.Visible = me:GetAttribute("CameraBusy") ~= true and me:GetAttribute("ThrowPresentationBusy") ~= true and me:GetAttribute("Training") ~= true and me:GetAttribute("UiBusy") ~= true
end
for _, attr in {"CameraBusy","Training","ThrowPresentationBusy","UiBusy"} do me:GetAttributeChangedSignal(attr):Connect(navVisibility) end
navVisibility()

animals.Activated:Connect(function()
	-- the tile opens My Plants (from the Sell menu it switches over instead of closing)
	openPanel(not (panel.Visible and mode == "Plants"), "Plants")
end)
sellAll.Activated:Connect(function()
	if sellAllCount <= 0 or not canPress() then
		return
	end
	-- two taps, so nobody sells everything by accident
	local lbl = sellAll:FindFirstChild("Label") :: TextLabel?
	if os.clock() - sellAllArmed < PP.SellAllConfirmSeconds then
		sellAllArmed = 0
		gameRemote:FireServer("SellAll")
	else
		sellAllArmed = os.clock()
		if lbl then
			lbl.Text = string.format("SURE? %d FOR %s", sellAllCount, Format.money(sellAllTotal))
		end
		local armedAt = sellAllArmed
		task.delay(PP.SellAllConfirmSeconds, function()
			if sellAllArmed == armedAt and lbl and sellAll.Parent then
				sellAllArmed = 0
				lbl.Text = sellAllText()
			end
		end)
	end
end)
close.Activated:Connect(function()
	openPanel(false)
end)
equipBest.Activated:Connect(function()
	if canPress() then
		gameRemote:FireServer("EquipBest")
	end
end)

-- the shared Sell stall opens the Sell Plants menu (playtest 2026-11-18)
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == me and prompt.Name == "SellPrompt" then
		openPanel(true, "Sell")
	end
end)

----------------------------------------------------------------------
-- 2026-11-19 (Selim: "+1 Seed only reveals one plant: reveal both or state it
-- clearly"). After the throw's reveal, the bonus plant gets its own card: 3D
-- picture, name, income and where it went. Admin gifts use the same card.
-- Plants of the same kind arriving together share one card ("x5").
-- It closes itself after Config.BonusCard.Seconds (tap or OK closes it sooner).
----------------------------------------------------------------------
local BC = Config.BonusCard
local function showBonusCard(batch: any)
	local data, count = batch.data, batch.count
	batch.shown = true
	local def = GameMath.critter(Config, data.species)
	if not def then
		cardOpen = false
		nextCard()
		return
	end
	local gift = data.source == "Gift"
	local title = (if gift then BC.GiftTitle else BC.ExtraTitle) .. (if count > 1 then "  x" .. count else "")
	local card, closeCard = modal(title, if gift then BC.GiftColor else BC.ExtraColor)
	card.Name = "BonusCard"
	local overlay = card.Parent :: GuiObject
	local line = label(card, if gift then BC.GiftLine:format(tostring(data.giftFrom or "Someone")) else BC.ExtraLine,
		Color3.fromRGB(215, 220, 230), UDim2.new(1, -40, 0, 26), UDim2.fromOffset(20, 68), 0)
	line.Name = "Line"
	line.ZIndex = card.ZIndex + 2
	local pic = Instance.new("Frame")
	pic.Name = "Picture"
	pic.BackgroundColor3 = Color3.fromRGB(205, 236, 255)
	pic.Position = UDim2.fromOffset(20, 100)
	pic.Size = UDim2.new(1, -40, 1, -292)
	pic.ZIndex = card.ZIndex + 1
	pic.Parent = card
	corner(pic, 16)
	stroke(pic, 3)
	plantPortrait(pic, def, GameMath.mutation(Config, data.mutation), GameMath.mutation(Config, data.weather))
	-- 2026-11-19 money fix: which zone it came from (Config.ZoneTag)
	local zoneText, zoneColor = GameMath.zoneTag(Config, def)
	if Config.ZoneTag and Config.ZoneTag.BonusCard and zoneText ~= "" then
		local zl = label(pic, zoneText, zoneColor or Color3.new(1, 1, 1), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(12, 8), 2.5)
		zl.Name = "Zone"
		zl.ZIndex = pic.ZIndex + 5
	end
	local names = {}
	for _, id in { data.mutation, data.weather } do
		local n = GameMath.mutationName(Config, id)
		if n ~= "" then
			table.insert(names, n)
		end
	end
	table.insert(names, def.Name)
	local nameLabel = label(card, table.concat(names, " "), Color3.new(1, 1, 1), UDim2.new(1, -30, 0, 44), UDim2.new(0, 15, 1, -186), 3.5)
	nameLabel.Name = "PlantName"
	nameLabel.ZIndex = card.ZIndex + 2
	local income = label(card, "+" .. Format.money(tonumber(data.income) or 0) .. "/s", UI.StatMoney or UI.Green,
		UDim2.new(1, -40, 0, 32), UDim2.new(0, 20, 1, -140), 3)
	income.Name = "Income"
	income.ZIndex = card.ZIndex + 2
	local whereLine, whereColor = whereText(data)
	local where = label(card, whereLine, whereColor, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 1, -104), 2.5)
	where.Name = "Where"
	where.ZIndex = card.ZIndex + 2
	local ok = UiKit.button(card, "OK", UI.Green, UDim2.new(0.6, 0, 0, 58), UDim2.new(0.2, 0, 1, -72))
	ok.Name = "Ok"
	ok.ZIndex = card.ZIndex + 3
	Juice.confetti({ UI.Gold, UI.Green, Color3.new(1, 1, 1) }, Config.MomentJuice.SellCubes, 1.1)
	local function done()
		closeCard(function()
			cardOpen = false
			nextCard()
		end)
	end
	ok.Activated:Connect(done)
	overlay:GetAttributeChangedSignal("Tapped"):Connect(done)
	task.delay(BC.Seconds, done)
end

local bonusBatches: { [string]: any } = {}
local function queueBonus(data: any)
	local key = table.concat({ data.source or "", data.species or "", data.mutation or "", data.weather or "", tostring(data.giftFrom or "") }, "|")
	local batch = bonusBatches[key]
	if batch and not batch.shown then
		batch.count += 1 -- arrived together: one card, "x2"
		return
	end
	batch = { data = data, count = 1, shown = false }
	bonusBatches[key] = batch
	-- after the throw's own reveal: same wait, so it queues right behind it
	local at = if typeof(data.stopAt) == "number" and data.stopAt == data.stopAt then data.stopAt else now()
	local wait = math.clamp(at - now(), 0, GameMath.growthTimes(Config).walkEnd) + BC.Stagger
	task.delay(wait, function()
		if bonusBatches[key] == batch then
			bonusBatches[key] = nil
		end
		queueCard(function()
			showBonusCard(batch)
		end)
	end)
end

----------------------------------------------------------------------
-- Server messages
----------------------------------------------------------------------
gameRemote.OnClientEvent:Connect(function(action: string, data: any)
	if action == "Caught" then
        -- Extra seeds and packs go straight to inventory, never into the growth camera.
        -- 2026-11-19: extra seeds and gifts get their own card after the reveal.
        if data.source == "Extra" or data.source == "Gift" then
            queueBonus(data)
            return
        end
        if data.source == "Pack" then return end
        if (data.swapped or 0) ~= 0 then
            local entries = me:FindFirstChild("Critters")
            local entry = entries and entries:FindFirstChild(tostring(data.swapped))
            local def = entry and GameMath.critter(Config, entry:GetAttribute("Species"))
            showNotice("Put away: " .. (if def then def.Name else "plant"))
        end
        local epoch = revealEpoch
		-- S2: the reveal starts when the seed stops (it arrives at the first
		-- touch). Never wait longer than a whole reveal on odd data.
		local at = if typeof(data) == "table" and typeof(data.stopAt) == "number" and data.stopAt == data.stopAt then data.stopAt else now()
		local wait = math.clamp(at - now(), 0, GameMath.growthTimes(Config).walkEnd)
		task.delay(wait, function()
			if epoch ~= revealEpoch then
				return
			end
			queueCard(function()
				task.spawn(showReveal, data, epoch)
			end)
		end)
	elseif action == "Placed" then
		onPlaced(data)
	elseif action == "Offline" then
		queueCard(function()
			showWelcomeBack(data)
		end)
	elseif action == "Announce" then
		showAnnounce(data)
	elseif action == "Sold" then
		local n = if typeof(data) == "table" and typeof(data.count) == "number" then data.count else 1
		Popup.Push({
			title = "+" .. Format.money(data.amount),
			sub = if n > 1 then n .. " plants sold" else "Plant sold",
			color = UI.Green,
			priority = Config.PopupArt.RewardPriority,
		})
		Juice.confetti({ UI.Gold, UI.Green, Color3.new(1, 1, 1) }, Config.MomentJuice.SellCubes, 1.3)
		playEmote("Pump", Config.Emotes.SellPumpSpeed)
	elseif action == "Notice" then
		showNotice(data)
	end
end)
