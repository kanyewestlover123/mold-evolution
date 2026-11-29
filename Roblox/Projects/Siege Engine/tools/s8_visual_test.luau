-- Execute actual S8 clients with replicated attributes, events and phone viewports.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local serde = require('@lune/serde')
local h = require('./s5_ui_test')
local env, me, cfg = h.env,h.me,h.cfg
h.child(h.rs,'ModuleScript','ProgressPresentation')
local view = h.load('ProgressPresentation')
local launch = h.child(h.rs.Remotes,'RemoteEvent','Launch')
local mt = getmetatable(h.new('Model'))
local previous = mt.__index
mt.__index = function(self,key)
 if key == 'GetBoundingBox' then return function() return rb.CFrame.new(0,3,0),rb.Vector3.new(6,6,6) end end
 return previous(self,key)
end
local groups = view.groups(cfg,h.gm)
assert(#groups==#cfg.Bands) -- S17: one Index group per zone (20)
local perZone={7,7,8,9,10,11,12,13,14,15,15,15,15,15,15,15,15,15,15,15} -- 2026-11-18 more plants
for z,g in groups do assert(#g.plants==perZone[z]); for i=2,#g.plants do assert(h.gm.rarityIndex(cfg,g.plants[i-1].Rarity)<=h.gm.rarityIndex(cfg,g.plants[i].Rarity)) end end
me:SetAttribute('MenuRequested','None')
me:SetAttribute('QuestText','Throw your first seed!'); me:SetAttribute('QuestProgress',0)
me:SetAttribute('QuestGoal',1);me:SetAttribute('QuestReward',10)
me:SetAttribute('IndexFound',1);me:SetAttribute('IndexTotal',42)
local index=h.child(me,'Folder','Index');index:SetAttribute(groups[1].plants[1].Id,true)
local scriptInstance=h.new('LocalScript');scriptInstance.Destroying=h.signal();env.script=scriptInstance
luau.load(fs.readFile('src/StarterPlayerScripts/ProgressUi.client.lua'),{environment=env})()
local gui=h.pg.ProgressGui
assert(gui.QuestBar.QuestText.Text=='Throw your first seed!')
assert(gui.QuestBar.Track.Count.Text=='','single goals hide count')
me:SetAttribute('QuestGoal',5);me:SetAttribute('QuestProgress',4)
assert(math.abs(gui.QuestBar.Track.Fill.Size.X.Scale-0.8)<0.00001 and gui.QuestBar.Track.Count.Text=='4 / 5')
me:SetAttribute('QuestProgress',8);assert(gui.QuestBar.Track.Fill.Size.X.Scale==1,'clamp progress')
local panel=gui.PlantIndex
-- Close any earlier panel, then use actual navigation buttons.
me:SetAttribute('MenuRequested','None')
h.pg.ShopGui.SeedShopButton.Activated:Fire()
assert(h.pg.ShopGui.BallShop.Visible and me:GetAttribute('UiBusy')==true)
gui.IndexButton.Activated:Fire()
assert(panel.Visible and me:GetAttribute('UiBusy')==true and not h.pg.ShopGui.BallShop.Visible)
assert(panel.Header.Found.Text=='Found 1/42')
local known=panel.List:FindFirstChild(groups[1].plants[1].Id)
local unknown=panel.List:FindFirstChild(groups[1].plants[2].Id)
assert(known.PlantName.Text==groups[1].plants[1].Name and unknown.PlantName.Text=='???')
local models=0
for _,d in panel.List:GetDescendants() do
 if d.ClassName=='ViewportFrame' then models+=1 end
end
local listed=0;for _,g in groups do listed+=#g.plants end
assert(listed==#cfg.Critters,'exactly the Index plant list (S17: all 140)')
-- S23: one tab per zone, and only the open zone's plants are built
local tabs=0;for _,c in panel.ZoneTabs:GetChildren() do if c.ClassName=='TextButton' then tabs+=1 end end
assert(tabs==#groups and tabs==20,'20 zone tabs')
assert(models==#groups[1].plants,'only the open zone builds its plants')
for _,d in unknown:GetDescendants() do if d:IsA('BasePart') and d.Transparency<1 then assert(d.Color==cfg.ProgressArt.Silhouette,'unknown models are silhouettes') end end
index:SetAttribute(groups[1].plants[2].Id,true);index.AttributeChanged:Fire(groups[1].plants[2].Id);h.services.RunService.Heartbeat:Fire(0.2)
assert(panel.List:FindFirstChild(groups[1].plants[2].Id).PlantName.Text==groups[1].plants[2].Name,'Index updates live')
local pictures={}
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 h.setViewport(size);h.services.RunService.Heartbeat:Fire(0.2)
 assert(panel.AbsoluteSize.X<=size.X and panel.AbsoluteSize.Y<=size.Y)
 for _,def in groups[1].plants do -- S23: the open zone's plants
  local cell=assert(panel.List:FindFirstChild(def.Id))
  assert(cell.AbsoluteSize.X>=86 and cell.AbsoluteSize.Y==cfg.ProgressArt.CellHeight,'phone cells readable')
 end
 table.insert(pictures,{size={size.X,size.Y},index=h.snapshot(panel),quest=h.snapshot(gui.QuestBar)})
end
h.setViewport(rb.Vector2.new(390,844))
-- Switching to Plants closes the Index and releases every preview.
h.pg.CritterGui.AnimalsButton.Activated:Fire()
assert(not panel.Visible and #panel.List:GetChildren()==0 and h.pg.CritterGui.MyCritters.Visible)
me:SetAttribute('MenuRequested','None');assert(me:GetAttribute('UiBusy')==false)
for i=1,30 do h.services.RunService.Heartbeat:Fire(cfg.PopupArt.Seconds) end
-- Burst rewards are queued in order. Other players never trigger our zone toast.
local realDelay=h.env.task.delay;h.env.task.delay=function(_,fn,...) fn(...) end -- S23: the pill's celebration wait
for step=1,3 do h.remote.OnClientEvent:Fire('QuestDone',{reward=step*10,text='Quest '..step}) end
h.env.task.delay=realDelay
h.services.RunService.Heartbeat:Fire(0.2)
assert(h.pg.PopupGui.Message.Visible and h.pg.PopupGui.Message:GetChildren()[3].Text~=nil)
local function hasText(parent,text)
 for _,d in parent:GetDescendants() do if d.Text==text then return true end end
 return false
end
assert(hasText(h.pg.PopupGui.Message,'QUEST COMPLETE!  +$10'))
me:SetAttribute('CameraBusy',true);h.services.RunService.Heartbeat:Fire(20)
assert(not h.pg.PopupGui.Message.Visible and not gui.QuestBar.Visible and not gui.IndexButton.Visible)
me:SetAttribute('CameraBusy',false);h.services.RunService.Heartbeat:Fire(0.2)
assert(hasText(h.pg.PopupGui.Message,'QUEST COMPLETE!  +$10'),'reveal pauses queue duration')
h.services.RunService.Heartbeat:Fire(cfg.ProgressArt.ToastSeconds)
assert(hasText(h.pg.PopupGui.Message,'QUEST COMPLETE!  +$20'))
h.services.RunService.Heartbeat:Fire(cfg.ProgressArt.ToastSeconds)
assert(hasText(h.pg.PopupGui.Message,'QUEST COMPLETE!  +$30'))
-- S19: with the zone flyover on, ProgressUi leaves the new-zone moment to ZoneDiscovery
cfg.ZoneDiscovery.On=true
launch.OnClientEvent:Fire('Landed',{userId=1,newZone=true,zoneName='Berry Forest'})
h.services.RunService.Heartbeat:Fire(cfg.ProgressArt.ToastSeconds)
assert(not hasText(h.pg.PopupGui.Message,'NEW ZONE DISCOVERED!'),'S19: the flyover replaces the toast')
-- ...and with it off, the S8 toast is back
cfg.ZoneDiscovery.On=false
launch.OnClientEvent:Fire('Landed',{userId=2,newZone=true,zoneName='Wrong player'})
launch.OnClientEvent:Fire('Landed',{userId=1,newZone=true,zoneName='Berry Forest'})
h.services.RunService.Heartbeat:Fire(cfg.ProgressArt.ToastSeconds)
assert(hasText(h.pg.PopupGui.Message,'Berry Forest') and hasText(h.pg.PopupGui.Message,'NEW ZONE DISCOVERED!'))
cfg.ZoneDiscovery.On=true
h.ws:SetAttribute('Weather','Rain');h.ws:SetAttribute('WeatherEnds',1000);h.services.RunService.Heartbeat:Fire(0.2)
assert(gui.QuestBar.Position.Y.Offset==cfg.ProgressArt.QuestWeatherTop)
-- Resolve every target from the real contract, including the removed-stand fallback.
local map=h.ws.Map;local plot=h.child(map.Plots,'Model','Plot1');me:SetAttribute('PlotId',1)
local pen=h.child(plot,'Model','Pen');local trainer=h.child(plot,'Model','CrankStation')
local shop=h.child(plot,'Model','BallShop');local pad=h.child(map.Launch,'Model','LaunchPad')
for kind,target in {Garden=pen,Trainer=trainer,SeedStands=shop,ThrowSpot=pad} do
 me:SetAttribute('QuestTarget',kind);assert(view.target(map,me)==target)
end
me:SetAttribute('QuestTarget','SeedStands');me:SetAttribute('QuestTargetIndex',2)
local stand=h.child(map.Launch.SeedStands,'Model','Stand2');stand:SetAttribute('BallIndex',2)
assert(view.target(map,me)==stand)
me:SetAttribute('ShowGuide',true);assert(view.guideVisible(me))
for _,attr in {'CameraBusy','Training','UiBusy','ThrowPresentationBusy'} do me:SetAttribute(attr,true);assert(not view.guideVisible(me));me:SetAttribute(attr,false) end
me:SetAttribute('Carrying','1');assert(view.guideVisible(me));me:SetAttribute('Carrying','')
-- The actual guide client creates a fixed pool, hugs raycast ground and cleans up.
h.ws.Raycast=function(_,origin) return {Position=rb.Vector3.new(origin.X,0,origin.Z)} end
me.Character.HumanoidRootPart.CFrame=rb.CFrame.new(0,3,100)
env.script=scriptInstance
luau.load(fs.readFile('src/StarterPlayerScripts/GuideClient.client.lua'),{environment=env})()
h.services.RunService.Heartbeat:Fire(0.2)
assert(#h.ws.QuestGuide:GetChildren()==cfg.ProgressArt.GuideCount*2)
local visible=0
for _,p in h.ws.QuestGuide:GetChildren() do
 if p.Transparency==0 then visible+=1;assert(math.abs(p.Position.Y-cfg.ProgressArt.GuideHeight)<0.001) end
 assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
end
assert(visible>0)
me:SetAttribute('Carrying','1');h.services.RunService.Heartbeat:Fire(0.2)
local stillVisible=0;for _,p in h.ws.QuestGuide:GetChildren() do if p.Transparency==0 then stillVisible+=1 end end;assert(stillVisible>0,'carrying keeps current quest guide')
scriptInstance.Destroying:Fire();assert(not h.ws:FindFirstChild('QuestGuide'))
-- Announcements now enter the same actual shared queue, preserving supplied copy.
h.services.RunService.Heartbeat:Fire(cfg.PopupArt.Seconds)
h.remote.OnClientEvent:Fire('Announce',{text='Selim grew a DIVINE Dawn Duchess! (Gold + Shocked)',rarity='Divine'})
h.remote.OnClientEvent:Fire('Announce',{text='Second rare plant',rarity='Prismatic'})
h.services.RunService.Heartbeat:Fire(cfg.PopupArt.Seconds)
assert(hasText(h.pg.PopupGui.Message,'Selim grew a DIVINE Dawn Duchess! (Gold + Shocked)'))
h.services.RunService.Heartbeat:Fire(cfg.PopupArt.Seconds)
assert(hasText(h.pg.PopupGui.Message,'Second rare plant'))
fs.writeFile('build/s8-ui-layout.json' ,serde.encode('json',pictures))
print('PASS S8 visuals: actual Index and quest clients, four viewports, silhouettes, late/live discovery, menu exclusion/busy state, queued rewards and own-zone toast, guide targets/ground/pool/cleanup.')
