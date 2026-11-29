-- Execute S9 UI against real Config/GameMath and test replicated state plus requests.
local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('@lune/roblox')
local serde=require('@lune/serde')
local h=require('./s5_ui_test')
local me,env,cfg=h.me,h.env,h.cfg
local launch=h.child(h.rs.Remotes,'RemoteEvent','Launch')
local mt=getmetatable(h.new('Model'));local oldIndex=mt.__index
mt.__index=function(self,key)
 if key=='GetBoundingBox' then return function() return rb.CFrame.new(0,3,0),rb.Vector3.new(6,6,6) end end
 return oldIndex(self,key)
end
h.setClock(100)
me:SetAttribute('MenuRequested','None')
luau.load(fs.readFile('src/StarterPlayerScripts/StoreUi.client.lua'),{environment=env})()
local gui=h.pg.StoreGui
local store=gui.Store
local R=utf8.char(0xE002)..' ' -- 2026-11-18: TFFA-style Robux price buttons
local function tick() h.services.RunService.Heartbeat:Fire(0.2) end
local function open() gui.StoreButton.Activated:Fire();assert(store.Visible and me:GetAttribute('UiBusy')) end
open()
assert(store.Body.List.Featured.LuckyThrow.Buy.Label.Text==R..'8')
assert(store.Body.List.Featured.MegaLuckThrow.Buy.Label.Text==R..'28' and store.Body.List.Featured.LuckyThrowBundle.Buy.Label.Text==R..'38','500x for 28, 3 x 100x for 38')
for _,d in store:GetDescendants() do assert(d.Name~='Studs' and d.Name~='StudPicture','no studs on the Store') end
for passIndex,def in cfg.Monetization.Passes do
 h.setClock(110+passIndex)
 local b=store.Body.List[def.Key].Buy
 b.Activated:Fire()
 local sent=h.remote.sent[#h.remote.sent]
 assert(sent[1]=='Buy' and sent[2].kind=='Pass' and sent[2].key==def.Key)
 me:SetAttribute('Pass_'..def.Key,true)
 assert(b.Label.Text=='OWNED' and not b.Active)
 local n=#h.remote.sent;b.Activated:Fire();assert(#h.remote.sent==n,'owned pass sends no second request')
end
h.setClock(500)
for i,key in {'LuckyThrow','MegaLuckThrow','LuckyThrowBundle'} do
 h.setClock(500+i)
 store.Body.List.Featured[key].Buy.Activated:Fire()
 local sent=h.remote.sent[#h.remote.sent];assert(sent[2].key==key and sent[2].kind=='Product','buys '..key)
end
h.setClock(500)
store.Body.List.Featured.Odds.Activated:Fire()
assert(store.Body.List.BuyFromOdds.Label.Text==R..'28','ODDS opens on the 500x offer')
for seed=1,#cfg.Seeds do
 me:SetAttribute('BallIndex',seed)
 local truth=h.gm.seedOdds(cfg,seed,1,1,false,cfg.Monetization.MegaLuck)
 for _,entry in truth.plants do assert(store.Body.List:FindFirstChild(entry.id).Text:find(string.format('%.4f%%',entry.chance*100),1,true),'exact 500x odds') end
end
store.Body.List.OddsLuck.Activated:Fire();assert(store.Body.List.BuyFromOdds.Label.Text==R..'38')
store.Body.List.OddsLuck.Activated:Fire();assert(store.Body.List.BuyFromOdds.Label.Text==R..'8')
assert(store.Body.List:FindFirstChild('OddsConditions'))
local pictures={}
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 h.setViewport(size);tick()
 assert(store.AbsoluteSize.X<=size.X and store.AbsoluteSize.Y<=size.Y)
 assert(store.Body.List.BuyFromOdds.AbsoluteSize.Y>=44,'thumb sized purchase')
 for seed=1,#cfg.Seeds do
  me:SetAttribute('BallIndex',seed)
  -- S9 baseline for the selected first zone exactly matches server odds.
  local truth=h.gm.luckyThrowOdds(cfg,seed,1)
  for _,entry in truth.plants do
   assert(store.Body.List:FindFirstChild(entry.id).Text:find(string.format('%.4f%%',entry.chance*100),1,true),'exact per-plant odds')
  end
 end
 table.insert(pictures,{size={size.X,size.Y},index=h.snapshot(store)})
end
store.Body.List.OddsConditions.Activated:Fire();assert(store.Body.List.OddsConditions.Label.Text=='Perfect + zone end')
for i=2,6 do store.Body.List.NextZone.Activated:Fire();assert(store.Body.List.OddsZone.Text==cfg.Bands[i].Emoji..' '..cfg.Bands[i].Name) end -- S21: zone names carry their emoji
store.Body.List.Back.Activated:Fire()
me:SetAttribute('BestThrow',1900)
store.Body.List.SeedPack.Odds.Activated:Fire();assert(store.Body.List.OddsZone.Text==cfg.Bands[4].Emoji..' '..cfg.Bands[4].Name)
local truth=h.gm.packOdds(cfg,4)
for _,entry in truth.plants do assert(store.Body.List:FindFirstChild(entry.id).Text:find(string.format('%.4f%%',entry.chance*100),1,true)) end
store.Close.Activated:Fire();assert(not store.Visible and not me:GetAttribute('UiBusy'))
for i=1,30 do h.services.RunService.Heartbeat:Fire(cfg.PopupArt.Seconds) end
me:SetAttribute('LuckyThrows',2);tick();assert(gui.LuckyReady.Visible and gui.LuckyReady.Text:find('2 ready'))
launch.OnClientEvent:Fire('Shot',{userId=me.UserId,lucky=true});tick();assert(gui.LuckyReady.Text=='100x LUCK!')
h.setClock(503);tick();assert(gui.LuckyReady.Text:find('Next throw'))
h.ws:SetAttribute('ServerLuck',2);h.ws:SetAttribute('ServerLuckEnds',563);h.ws:SetAttribute('ServerLuckBy','Selim');tick()
assert(gui.ServerBoost.Visible and gui.ServerBoost.Text:find('Selim') and gui.ServerBoost.Text:find('1:00'))
h.setClock(564);tick();assert(not gui.ServerBoost.Visible)
-- Three pack results use supplied plants, rendered once each, with no reveal busy flag.
me:SetAttribute('CameraBusy',false)
for i=1,3 do h.remote.OnClientEvent:Fire('Caught',{source='Pack',id=i,species=cfg.Critters[i].Id,mutation='',weather='',where='Stored'}) end
assert(gui.SeedPackResults.Visible and me:GetAttribute('UiBusy') and me:GetAttribute('CameraBusy')==false)
local count=0
for _,d in gui.SeedPackResults:GetDescendants() do if d.ClassName=='ViewportFrame' then count+=1 end end
assert(count==3,'three actual plant previews')
gui.SeedPackResults.Close.Activated:Fire();assert(not me:GetAttribute('UiBusy'))
for i=1,30 do h.services.RunService.Heartbeat:Fire(cfg.PopupArt.Seconds) end
h.remote.OnClientEvent:Fire('Caught',{source='Extra',species=cfg.Critters[1].Id})
-- 2026-11-19 (admin/favorite session): +1 Seed plants get the +1 SEED BONUS! card after the reveal, not the old toast
tick();assert(not (h.pg.PopupGui.Message.Visible and h.pg.PopupGui.Message.Title.Text:find('+1 plant:')), 'no old +1 plant toast')
me:SetAttribute('CameraBusy',true);tick();assert(not h.pg.PopupGui.Message.Visible and not gui.StoreButton.Visible)
me:SetAttribute('CameraBusy',false)
-- Equip held plant now produces Unequip, with server still deciding the result.
local entry=me.Critters:FindFirstChild('1');entry:SetAttribute('State','Held')
h.pg.CritterGui.AnimalsButton.Activated:Fire()
local row=h.pg.CritterGui.MyCritters.List:FindFirstChild('Row')
assert(row.EquipPlant.Label.Text=='UNEQUIP')
h.setClock(600);row.EquipPlant.Activated:Fire();assert(h.remote.sent[#h.remote.sent][1]=='Unequip')
me:SetAttribute('MenuRequested','None');open()
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 h.setViewport(size);tick()
 for _,def in cfg.Monetization.Passes do assert(store.Body.List[def.Key].Buy.AbsoluteSize.Y>=44) end
 table.insert(pictures,{size={size.X,size.Y},index=h.snapshot(store)})
end
fs.writeFile('build/s9-ui-layout.json',serde.encode('json',pictures))
print('PASS S9 Store: all purchase requests/owned states, exact paid odds, conditions/zones, countdowns, 3 pack previews, no extra reveals, Unequip, busy cleanup, four viewports.')
