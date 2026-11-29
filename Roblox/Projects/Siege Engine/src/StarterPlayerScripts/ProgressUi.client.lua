--!strict
-- S8: server-owned quest strip, queued reward/zone feedback and collectible Index.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(RS:WaitForChild("Config"))
local Popup = require(RS:WaitForChild("PopupPresentation"))
local GM = require(RS:WaitForChild("GameMath"))
local Ui = require(RS:WaitForChild("UiKit"))
local Format = require(RS:WaitForChild("Format"))
local Plants = require(RS:WaitForChild("PlantModels"))
local View = require(RS:WaitForChild("ProgressPresentation"))
local Juice = require(RS:WaitForChild("Juice")) -- S23
local me = Players.LocalPlayer
local A, UI = Config.ProgressArt, Config.UI
local remotes = RS:WaitForChild("Remotes")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ProgressGui", false, 7
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local quest = Instance.new("Frame")
quest.Name = "QuestBar"
quest.AnchorPoint = Vector2.new(0.5, 0)
quest.Position = UDim2.new(0.5, 0, 0, A.QuestTop)
quest.Size = UDim2.new(1, -A.Margin*2, 0, A.QuestHeight)
-- S12: a slim dark pill (Figma "Quest"): task on top, progress bar under it, reward on the right.
quest.BackgroundColor3, quest.BorderSizePixel, quest.BackgroundTransparency = UI.Ink, 0, 1
quest.Parent = gui
-- Passive quest words float over the world; retain the small progress indicator.
local qlimit = Instance.new("UISizeConstraint")
qlimit.MaxSize = Vector2.new(A.QuestWidth, A.QuestHeight); qlimit.Parent = quest
local text = Ui.label(quest, "Loading your next quest...", Config.Colors.TextWhite, UDim2.new(1,-120,0,22), UDim2.fromOffset(18,5),2)
text.Name, text.ZIndex, text.TextXAlignment = "QuestText", 2, Enum.TextXAlignment.Left
local reward = Ui.label(quest, "", UI.StatMoney, UDim2.new(0,92,0,26), UDim2.new(1,-104,0.5,-13),2.5)
reward.Name, reward.TextXAlignment, reward.ZIndex = "Reward", Enum.TextXAlignment.Right, 2
local track = Instance.new("Frame")
track.Name, track.Size, track.Position = "Track", UDim2.new(1,-130,0,10), UDim2.fromOffset(18,32)
track.BackgroundColor3, track.BackgroundTransparency, track.BorderSizePixel = Color3.new(1,1,1), 0.8, 0
track.Parent = quest; Ui.corner(track,5)
local fill = Instance.new("Frame")
fill.Name, fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = "Fill", UDim2.fromScale(0,1), UI.StatMoney, 0
fill.Parent = track; Ui.corner(fill,5)
local count = Ui.label(track,"",Config.Colors.TextWhite,UDim2.fromScale(1,1),nil,0)
count.Name, count.Visible = "Count", false -- the count is shown in the quest words instead
-- S23: the pill slides its bar, and celebrates a finished quest before the toast
local questScale = Instance.new("UIScale"); questScale.Parent = quest
local check = Ui.label(quest, "✓", UI.Gold, UDim2.fromOffset(40, 40), UDim2.new(1, -150, 0.5, -20), 3)
check.Name, check.ZIndex, check.Visible = "Check", 4, false
local checkScale = Instance.new("UIScale"); checkScale.Parent = check
local celebrating = false
local shownFill = -1
local function questCelebrate(data: any)
 local TS = game:GetService("TweenService")
 local function toast()
  Popup.Push({title="QUEST COMPLETE!  +"..Format.money(tonumber(data.reward) or 0),sub=data.text or "",color=UI.Green,style="quest",priority=Config.PopupArt.RewardPriority})
 end
 if not quest.Visible or celebrating then toast(); return end
 celebrating = true
 text.Text = data.text or text.Text
 TS:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
 fill.BackgroundColor3 = UI.Gold
 check.Visible = true
 checkScale.Scale = 2.2
 TS:Create(checkScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
 questScale.Scale = A.CelebratePunch
 TS:Create(questScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
 pcall(function()
  local Hype = require(RS:WaitForChild("Hype"))
  local at = quest.AbsolutePosition + quest.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset()
  Hype.burst(at, { UI.Gold, UI.Green, Config.Colors.TextWhite }, 16, 0.5)
 end)
 task.delay(A.CelebrateSeconds, function()
  celebrating = false
  check.Visible = false
  fill.BackgroundColor3 = UI.StatMoney
  fill.Size = UDim2.fromScale(0, 1)
  shownFill = -1
  Ui.popIn(quest, 0.8) -- the next quest pops in
  toast()
 end)
end

local indexButton = Ui.button(gui,"Index",A.IndexColor,UDim2.fromOffset(A.NavWidth,A.NavHeight),UDim2.new(0,12,A.NavY,-A.NavHeight/2))
indexButton.Name = "IndexButton"
Ui.navigation(indexButton,2)
local panel, header, close = Ui.panel(gui,"PlantIndex","Plant Index",A.HeaderHeight,Vector2.new(A.IndexWidth,A.IndexHeight),Config.UI.HeaderIndex)
-- S12: shared header; the found count sits in it.
local found = Ui.label(header,"Found 0/42",UI.Text,UDim2.fromOffset(170,28),UDim2.new(1,-230,0,math.floor((A.HeaderHeight-28)/2)),3)
found.Name, found.TextXAlignment, found.ZIndex = "Found", Enum.TextXAlignment.Right, header.ZIndex + 2
-- S23: one tab per zone along the top, then that zone's banner (name, progress bar,
-- completion bonus or COMPLETE stamp), then its plants. Only the open zone's plants
-- are built, so the Index stays light on phones.
local LM = require(RS:WaitForChild("LaunchMath"))
local TweenService = game:GetService("TweenService")
local tabs = Instance.new("ScrollingFrame")
tabs.Name, tabs.BackgroundTransparency, tabs.BorderSizePixel = "ZoneTabs", 1, 0
tabs.Position = UDim2.fromOffset(12, A.HeaderHeight + 10)
tabs.Size = UDim2.new(1, -24, 0, A.TabHeight + 10)
tabs.ScrollingDirection, tabs.ScrollBarThickness = Enum.ScrollingDirection.X, 4
tabs.AutomaticCanvasSize, tabs.CanvasSize = Enum.AutomaticSize.X, UDim2.new()
tabs.ZIndex = 11; tabs.Parent = panel
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection, tabLayout.Padding = Enum.FillDirection.Horizontal, UDim.new(0, A.TabGap)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder; tabLayout.Parent = tabs
local tabPad = Instance.new("UIPadding")
tabPad.PaddingLeft, tabPad.PaddingTop = UDim.new(0, 4), UDim.new(0, 4); tabPad.Parent = tabs
local bannerTop = A.HeaderHeight + 20 + A.TabHeight
local banner = Instance.new("Frame")
banner.Name, banner.BackgroundColor3, banner.BorderSizePixel = "ZoneBanner", UI.Row, 0
banner.Position, banner.Size = UDim2.fromOffset(12, bannerTop), UDim2.new(1, -24, 0, A.BannerHeight)
banner.ZIndex = 11; banner.Parent = panel
Ui.corner(banner, UI.ButtonRadius); Ui.stroke(banner, 3, UI.Ink)
local zoneName = Ui.label(banner, "", Config.Colors.TextWhite, UDim2.new(0.55, -12, 0, 30), UDim2.fromOffset(12, 5), 2.5)
zoneName.Name, zoneName.TextXAlignment, zoneName.ZIndex = "ZoneName", Enum.TextXAlignment.Left, 12
local bonus = Ui.label(banner, "", UI.StatMoney, UDim2.new(0.45, -12, 0, 24), UDim2.new(0.55, 0, 0, 8), 2)
bonus.Name, bonus.TextXAlignment, bonus.ZIndex = "Bonus", Enum.TextXAlignment.Right, 12
local bar = Instance.new("Frame")
bar.Name, bar.BackgroundColor3, bar.BorderSizePixel = "ZoneBar", UI.Ink, 0
bar.Position, bar.Size = UDim2.fromOffset(12, 40), UDim2.new(1, -24, 0, A.BarHeight)
bar.ZIndex = 12; bar.Parent = banner; Ui.corner(bar, A.BarHeight // 2)
local barFill = Instance.new("Frame")
barFill.Name, barFill.BackgroundColor3, barFill.BorderSizePixel = "Fill", UI.Green, 0
barFill.Size, barFill.ZIndex = UDim2.fromScale(0, 1), 13; barFill.Parent = bar; Ui.corner(barFill, A.BarHeight // 2)
local barText = Ui.label(bar, "", Config.Colors.TextWhite, UDim2.fromScale(1, 1.4), UDim2.fromScale(0, -0.2), 2)
barText.Name, barText.ZIndex = "Count", 14
local stamp = Ui.label(banner, "COMPLETE!", A.CompleteColor, UDim2.fromOffset(210, 52), UDim2.new(0.5, 0, 0.5, 0), 4)
stamp.Name, stamp.AnchorPoint, stamp.Rotation, stamp.ZIndex, stamp.Visible = "Stamp", Vector2.new(0.5, 0.5), -10, 16, false
local stampScale = Instance.new("UIScale"); stampScale.Parent = stamp
local list = Instance.new("ScrollingFrame")
list.Name, list.BackgroundTransparency, list.BorderSizePixel = "List", 1, 0
local listTop = bannerTop + A.BannerHeight + 10
list.Position = UDim2.fromOffset(12, listTop)
list.Size = UDim2.new(1, -24, 1, -listTop - 12)
list.CanvasSize, list.ScrollingDirection, list.ScrollBarThickness = UDim2.new(), Enum.ScrollingDirection.Y, 6
list.ZIndex = 11; list.Parent = panel
local groups = View.groups(Config, GM)
local dirty, lastColumns = true, 0
local selected = 0 -- the zone tab that's open (0 = pick one when the Index opens)
local spinning: { any } = {}
local completeSeen: { [number]: boolean } = {} -- zones already complete when we last looked
local stampPending: { [number]: boolean } = {} -- zones completed this visit: the stamp slams in when viewed
local scanned = false

local function foundSet(): { [string]: boolean }
 local out = {}
 local folder = me:FindFirstChild("Index")
 if folder then for id, v in folder:GetAttributes() do if v == true then out[id] = true end end end
 return out
end

local function zoneKnown(band: number): boolean
 return band == 1 or LM.zoneFound(me:GetAttribute("ZonesFound") :: number?, band)
end

-- remember which zones are complete, and queue a stamp for any that just became complete
local function scanComplete()
 local done = {}
 for _, b in GM.completedZones(Config, foundSet()) do done[b] = true end
 for b in done do
  if scanned and not completeSeen[b] then stampPending[b] = true end
 end
 completeSeen = done
 scanned = true
end

local function preview(parent: Instance, def: any, known: boolean)
 local vp = Instance.new("ViewportFrame")
 vp.Name, vp.BackgroundTransparency = "PlantPreview",1
 vp.Position, vp.Size = UDim2.fromOffset(4,4),UDim2.new(1,-8,1,-50)
 vp.LightColor = Config.Colors.TextWhite
 vp.Ambient = if known then Color3.fromRGB(205,213,218) else A.Silhouette
 vp.ZIndex = 12; vp.Parent = parent
 local world = Instance.new("WorldModel"); world.Parent = vp
 local model = Plants.build(Config,def,nil,3)
 Plants.setEyes(model,true)
 model.Parent = world
 if known and Plants.addAura(Config,def,model,false,false) then
  Plants.animate(Config,model,0) -- S20: found rare plants show their halo and stars here too
 end
 if not known then
  for _, part in model:GetDescendants() do
   if part:IsA("BasePart") and part.Transparency < 1 then
    part.Color, part.Material, part.Reflectance = A.Silhouette,Enum.Material.SmoothPlastic,0
   end
  end
 end
 local cf, size = model:GetBoundingBox()
 local extent = math.max(size.X,size.Y,size.Z)
 local camera = Instance.new("Camera")
 camera.FieldOfView = A.PreviewFov
 local center = cf.Position
 camera.CFrame = CFrame.lookAt(center + Vector3.new(extent*0.3,extent*A.PreviewLift,-extent*A.PreviewDistance),center)
 camera.Parent, vp.CurrentCamera = vp,camera
 if known and A.SpinSpeed > 0 then
  -- S23: found plants turn slowly on the spot (round the middle of their box)
  table.insert(spinning, { model = model, base = model:GetPivot(), center = center, phase = #spinning * 0.9 })
 end
end

local function slamStamp()
 stamp.Visible = true
 stampScale.Scale = A.StampFrom
 stamp.TextTransparency = 1
 TweenService:Create(stampScale, TweenInfo.new(A.StampSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
 TweenService:Create(stamp, TweenInfo.new(A.StampSeconds * 0.5), { TextTransparency = 0 }):Play()
 task.delay(A.StampSeconds * 0.8, function()
  pcall(function()
   local Hype = require(RS:WaitForChild("Hype"))
   local at = banner.AbsolutePosition + banner.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset()
   Hype.burst(at, { A.CompleteColor, UI.Green, Config.Colors.TextWhite }, 26, 0.7)
   Juice.punch(panel, 1.03, 0.2)
  end)
 end)
end

local function rebuildTabs(found: { [string]: boolean })
 for _, c in tabs:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
 for _, group in groups do
  local f, t = GM.zoneProgress(Config, group.band, found)
  local known = zoneKnown(group.band)
  local complete = t > 0 and f == t
  local color = if complete then A.CompleteColor elseif known then Config.Bands[group.band].Label else A.LockedTab
  local text = (Config.Bands[group.band].Emoji or "") .. " " .. (if complete then "✓" elseif known then f .. "/" .. t else "?")
  local tab = Ui.button(tabs, text, color, UDim2.fromOffset(A.TabWidth, A.TabHeight), nil, UI.ButtonRadius)
  tab.Name, tab.LayoutOrder, tab.ZIndex = "Zone" .. group.band, group.band, 12
  local st = tab:FindFirstChildOfClass("UIStroke")
  if st and group.band == selected then st.Thickness = 5; st.Color = Config.Colors.TextWhite end
  tab.Activated:Connect(function()
   if group.band ~= selected then selected = group.band; dirty = true end
  end)
 end
end

local function rebuild()
 list:ClearAllChildren(); table.clear(spinning)
 local found = foundSet()
 if selected == 0 then
  -- open on your furthest discovered zone
  selected = 1
  for b = #Config.Bands, 1, -1 do if zoneKnown(b) then selected = b break end end
 end
 local group = groups[1]
 for _, g in groups do if g.band == selected then group = g end end
 if not group then return end
 selected = group.band
 rebuildTabs(found)
 local f, t = GM.zoneProgress(Config, group.band, found)
 local complete = t > 0 and f == t
 local bonusPct = math.floor(((Config.ZoneCompletion or {}).IncomeBonus or 0) * 100 + 0.5)
 zoneName.Text = group.name
 barFill.Size = UDim2.fromScale(if t > 0 then f / t else 0, 1)
 barFill.BackgroundColor3 = if complete then A.CompleteColor else UI.Green
 barText.Text = f .. " / " .. t .. " found"
 bonus.Text = if complete then "+" .. bonusPct .. "% income forever!"
  elseif zoneKnown(group.band) then "Find all " .. t .. ": +" .. bonusPct .. "% income"
  else "Discover this zone first"
 stamp.Visible = complete
 stampScale.Scale = 1
 stamp.TextTransparency = 0
 if complete and stampPending[group.band] then
  stampPending[group.band] = nil
  slamStamp()
 end
 local width = list.AbsoluteSize.X - 10
 local columns = View.columns(Config,width)
 lastColumns = columns
 local cellWidth = (width-(columns-1)*A.CellGap)/columns
 for i, def in group.plants do
  local known = found[def.Id] == true
  local cell = Instance.new("Frame")
  cell.Name = def.Id
  cell.Size = UDim2.fromOffset(cellWidth,A.CellHeight)
  cell.Position = UDim2.fromOffset(((i-1)%columns)*(cellWidth+A.CellGap),math.floor((i-1)/columns)*(A.CellHeight+A.CellGap))
  cell.BackgroundColor3 = if known then UI.Row else A.UnknownCard
  cell.BorderSizePixel, cell.ZIndex = 0,12
  cell.Parent = list; Ui.corner(cell,UI.ButtonRadius)
  Ui.stroke(cell,3,UI.Ink) -- S12: no rarity colours
  preview(cell,def,known)
  -- pre-S24 fix S20-3: found plants with an aura get a ring in its colour (the outline can't draw in here)
  local auraColor = if known then Plants.auraColor(Config,def) else nil
  if auraColor then
   local TR = Config.PlantAuras.TileRing
   Ui.ring(cell,auraColor,TR.Thickness,TR.Inset,UI.ButtonRadius)
  end
  local name = Ui.label(cell,if known then def.Name else "???",Config.Colors.TextWhite,UDim2.new(1,-8,0,24),UDim2.new(0,4,1,-46),2)
  name.Name, name.ZIndex = "PlantName",13
  -- S10: no rarity words; found plants show their income instead
  local rarity = Ui.label(cell,if known then Format.money(def.Income).."/s" else "",Color3.fromRGB(140,255,110),UDim2.new(1,-8,0,18),UDim2.new(0,4,1,-22),1.5)
  rarity.ZIndex = 13
 end
 list.CanvasSize = UDim2.fromOffset(0,math.ceil(#group.plants/columns)*(A.CellHeight+A.CellGap))
 dirty = false
 task.defer(pcall, function()
  local tab = tabs:FindFirstChild("Zone" .. selected)
  if tab and tab:IsA("GuiObject") then
   local x = tab.AbsolutePosition.X - tabs.AbsolutePosition.X + tabs.CanvasPosition.X
   if x < tabs.CanvasPosition.X or x + A.TabWidth > tabs.CanvasPosition.X + tabs.AbsoluteSize.X then
    tabs.CanvasPosition = Vector2.new(math.max(0, x - 40), 0)
   end
  end
 end)
end

RunService.RenderStepped:Connect(function()
 if not panel.Visible or #spinning == 0 then return end
 local t = os.clock() * A.SpinSpeed
 for _, s in spinning do
  if s.model.Parent then
   local turn = CFrame.new(s.center) * CFrame.Angles(0, t + s.phase, 0) * CFrame.new(-s.center)
   s.model:PivotTo(turn * s.base)
  end
 end
end)

local function open(on: boolean)
 panel.Visible = on
 me:SetAttribute("IndexOpen",on)
 if on then
  me:SetAttribute("MenuRequested","Index")
  -- a zone finished since last time opens on its tab, so its stamp slams in
  for b in stampPending do selected = b break end
  rebuild(); Ui.popIn(panel)
 else
  list:ClearAllChildren(); table.clear(spinning); dirty = true
 end
end
indexButton.Activated:Connect(function() open(not panel.Visible) end)
close.Activated:Connect(function() open(false) end)
me:GetAttributeChangedSignal("MenuRequested"):Connect(function()
 if me:GetAttribute("MenuRequested") ~= "Index" and panel.Visible then open(false) end
end)
local function hook(folder: Instance)
 folder.AttributeChanged:Connect(function() dirty = true; scanComplete() end)
 dirty = true
 task.defer(scanComplete)
end
local folder = me:FindFirstChild("Index")
if folder then hook(folder) end
me.ChildAdded:Connect(function(c) if c.Name == "Index" then hook(c) end end)
me.ChildRemoved:Connect(function(c) if c.Name == "Index" then dirty = true end end)

remotes.Game.OnClientEvent:Connect(function(action: string,data: any)
 if action == "QuestDone" and typeof(data) == "table" then
  questCelebrate(data) -- S23: the pill fills and flashes first, then the QUEST COMPLETE! toast
 elseif action == "Caught" and typeof(data) == "table" and typeof(data.zoneComplete) == "number" and data.zoneComplete > 0 then
  -- S23: this plant finished its zone in the Index (shown after the reveal; the Index stamps it)
  local band = data.zoneComplete
  local pct = math.floor(((Config.ZoneCompletion or {}).IncomeBonus or 0) * 100 + 0.5)
  Popup.Push({title="ZONE COMPLETE!",sub=GM.zoneTitle(Config,band).."  +"..pct.."% income forever",color=A.CompleteColor,style="complete",priority=Config.PopupArt.RewardPriority + 5})
  stampPending[band] = true
 end
end)
local discoveryCash = {} -- S17: zone discovery cash (arrives just before "Landed")
remotes.Launch.OnClientEvent:Connect(function(action: string,data: any)
 if action == "ZoneDiscovered" and typeof(data) == "table" and data.userId == me.UserId and typeof(data.band) == "number" then
  discoveryCash[data.band] = tonumber(data.reward) or 0
 elseif action == "Landed" and typeof(data) == "table" and data.userId == me.UserId and data.newZone == true and not (Config.ZoneDiscovery and Config.ZoneDiscovery.On) then -- S19: ZoneDiscovery plays a flyover instead
  local cash = if typeof(data.band) == "number" then discoveryCash[data.band] else nil
  if typeof(data.band) == "number" then discoveryCash[data.band] = nil end
  local sub = data.zoneName or ""
  if cash and cash > 0 then sub = sub.."  +"..Format.money(cash) end
  Popup.Push({title="NEW ZONE DISCOVERED!",sub=sub,color=UI.Blue,style="zone",priority=Config.PopupArt.RewardPriority}) -- S23: was NEW ZONE REACHED!
 end
end)
local function sync()
 local busy = me:GetAttribute("CameraBusy") == true or me:GetAttribute("ThrowPresentationBusy") == true or me:GetAttribute("Training") == true
 -- the weather banner owns the top edge while it is up; the quest pill moves under it
 local weatherOn = (Workspace:GetAttribute("Weather") or "") ~= "" and (tonumber(Workspace:GetAttribute("WeatherEnds")) or 0) > Workspace:GetServerTimeNow()
 quest.Position = UDim2.new(0.5,0,0,if weatherOn then A.QuestWeatherTop else A.QuestTop)
 quest.Visible = not busy and me:GetAttribute("UiBusy") ~= true and not (me:GetAttribute("PopupActive") == true)
 indexButton.Visible = not busy and me:GetAttribute("UiBusy") ~= true
 local goal = math.max(1,tonumber(me:GetAttribute("QuestGoal")) or 1)
 local progress = math.clamp(tonumber(me:GetAttribute("QuestProgress")) or 0,0,goal)
 if not celebrating then
  text.Text = (me:GetAttribute("QuestText") :: string?) or "Loading your next quest..."
  reward.Text = "+"..Format.money(tonumber(me:GetAttribute("QuestReward")) or 0)
  local share = progress/goal
  if share ~= shownFill then
   -- S23: the bar slides to new progress instead of jumping
   if shownFill < 0 or share < shownFill then fill.Size = UDim2.fromScale(share,1)
   else game:GetService("TweenService"):Create(fill, TweenInfo.new(A.FillSeconds, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(share,1) }):Play() end
   shownFill = share
  end
  count.Text = if goal > 1 then progress.." / "..goal else ""
  local kind = me:GetAttribute("QuestKind")
  local counted = if typeof(kind) == "string" then A.CountKinds[kind] == true else true
  if counted and goal > 1 and not string.find(text.Text, "%d+/%d+") then text.Text ..= "  "..progress.."/"..goal end
 end
 found.Text = "Found "..tostring(me:GetAttribute("IndexFound") or 0).."/"..tostring(me:GetAttribute("IndexTotal") or #GM.indexList(Config))
 if panel.Visible and (dirty or View.columns(Config,list.AbsoluteSize.X-10) ~= lastColumns) then rebuild() end

end
for _, attr in {"QuestText","QuestProgress","QuestGoal","QuestReward","QuestKind","IndexFound","IndexTotal","CameraBusy","ThrowPresentationBusy","Training","UiBusy","Carrying","PopupActive"} do
 me:GetAttributeChangedSignal(attr):Connect(sync)
end
local elapsed = 0
RunService.Heartbeat:Connect(function(dt: number)
 elapsed += dt
 if elapsed >= A.GuideRefresh then elapsed = 0; sync() end
end)
sync()
