-- Exercise presentation scheduling and actual UI across simultaneous events.
local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('@lune/roblox')
local serde=require('@lune/serde')
local h=require('./s5_ui_test')
local cfg,me,env=h.cfg,h.me,h.env
-- playtest 2026-11-18: the phone layout is for touch screens only; these sizes are phones
h.services.UserInputService.TouchEnabled=true
local A=cfg.PopupArt
local Q=h.load('PopupQueue')
local q=Q.new(A)
q:Push({title='hint',key='hint',priority=A.HintPriority})
q:Push({title='new hint',key='hint',priority=A.HintPriority})
assert(#q.pending==1 and q.pending[1].title=='new hint','superseded hints merge')
q:Push({title='reward',priority=A.RewardPriority})
q:Push({title='reward',priority=A.RewardPriority})
assert(#q.pending==3,'identical actual rewards retain distinct entries')
assert(q:Step(0,false,false).title=='reward','rewards precede hints')
local left=q.remaining
assert(q:Step(20,true,false)==nil and q.remaining==left,'hidden presentation does not consume display duration')
assert(q:Step(0,false,false).title=='reward')
assert(q:Step(A.Seconds,false,false).title=='reward','second reward survives a long cinematic')
assert(q:Step(A.Seconds,false,false)==nil,'stale affordability hint disappears')
q=Q.new(A)
for i=1,A.MaxPending+10 do q:Push({title='hint '..i,priority=A.HintPriority}) end
q:Push({title='important',priority=A.RewardPriority})
assert(#q.pending==A.MaxPending and q:Step(0,false,false).title=='important','bounded overload keeps the highest priority')
q=Q.new(A)
q:Push({title='quest',priority=A.RewardPriority})
assert(q:Step(0,false,false).title=='quest')
q:Step(.5,false,false)
q:Push({title='LEVEL UP!',training=true,priority=A.RewardPriority})
assert(q:Step(0,false,true).title=='LEVEL UP!','training-safe feedback bypasses waiting world notifications')
assert(q:Step(A.Seconds,false,true)==nil)
assert(q:Step(0,false,false).title=='quest','training exit restores waiting reward')
-- Instantiate the real setting and check that only server attributes change its label.
me:SetAttribute('MenuRequested','None');me:SetAttribute('SoundOn',true)
luau.load(fs.readFile('src/StarterPlayerScripts/SoundSettings.client.lua'),{environment=env})()
local toggle=h.pg.SoundSettingsGui.SoundToggle
local before=me:GetAttribute('SoundOn')
h.setClock(100);toggle.Activated:Fire()
assert(h.remote.sent[#h.remote.sent][1]=='SetSound' and h.remote.sent[#h.remote.sent][2]==false)
assert(me:GetAttribute('SoundOn')==before and toggle.Label.Text=='SOUND','toggle waits for server confirmation')
me:SetAttribute('SoundOn',false);assert(toggle.Label.Text=='MUTED')
h.setClock(101);toggle.Activated:Fire();assert(h.remote.sent[#h.remote.sent][2]==true)
for _,attr in {'Training','UiBusy','CameraBusy','ThrowPresentationBusy'} do
 me:SetAttribute(attr,true);assert(not toggle.Visible);me:SetAttribute(attr,false)
end
-- Real producers share one queue and one surface, including large wrapped notices.
local launch=h.child(h.rs.Remotes,'RemoteEvent','Launch')
h.child(h.rs,'ModuleScript','ProgressPresentation')
luau.load(fs.readFile('src/StarterPlayerScripts/ProgressUi.client.lua'),{environment=env})()
luau.load(fs.readFile('src/StarterPlayerScripts/StoreUi.client.lua'),{environment=env})()
local Popup=h.load('PopupPresentation')
for i=1,30 do h.services.RunService.Heartbeat:Fire(A.Seconds) end
local message=h.pg.PopupGui.Message
-- S23: the quest pill celebrates first, then the toast follows (run that wait now)
local realDelay=env.task.delay;env.task.delay=function(_,fn,...) fn(...) end
h.remote.OnClientEvent:Fire('QuestDone',{reward=25,text='Grow another plant'})
env.task.delay=realDelay
h.remote.OnClientEvent:Fire('LevelUp',{gained=5})
h.remote.OnClientEvent:Fire('Notice','Garden full! Buy more garden space, or swap plants in My Plants.')
h.services.RunService.Heartbeat:Fire(.1)
assert(message.Visible and message.Title.Text:find('QUEST COMPLETE'))
me:SetAttribute('UiBusy',true);h.services.RunService.Heartbeat:Fire(10);assert(not message.Visible)
me:SetAttribute('UiBusy',false);h.services.RunService.Heartbeat:Fire(.1);assert(message.Title.Text:find('QUEST COMPLETE'))
h.services.RunService.Heartbeat:Fire(A.Seconds);assert(message.Title.Text=='LEVEL UP!')
h.services.RunService.Heartbeat:Fire(A.Seconds);assert(message.Title.Text:find('Garden full!'))
local pictures={}
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 h.setViewport(size)
 for _,gui in h.pg:GetChildren() do gui:GetPropertyChangedSignal('AbsoluteSize'):Fire() end
 h.services.RunService.Heartbeat:Fire(.01)
 local box=message.AbsoluteSize
 assert(box.X<=size.X-A.Margin*2 and box.Y==A.Height,'message fits narrowest phone')
 assert(message.Title.TextWrapped and message.Detail.TextWrapped,'long names and notices wrap')
 assert(toggle.AbsoluteSize.Y>=44)
 local function rect(obj,inset)
  local w,ht=obj.AbsoluteSize.X,obj.AbsoluteSize.Y
  local x=size.X*obj.Position.X.Scale+obj.Position.X.Offset-obj.AnchorPoint.X*w
  local y=size.Y*obj.Position.Y.Scale+obj.Position.Y.Offset-obj.AnchorPoint.Y*ht+(inset or 0)
  return {x,y,x+w,y+ht}
 end
 local function separate(a,b) return a[3]<=b[1] or b[3]<=a[1] or a[4]<=b[2] or b[4]<=a[2] end
 local bounds=rect(message,36)
 for _,nav in {h.pg.ShopGui.SeedShopButton,h.pg.ProgressGui.IndexButton,h.pg.CritterGui.AnimalsButton,h.pg.StoreGui.StoreButton,toggle} do
  assert(separate(bounds,rect(nav)), 'message clears every navigation and sound control')
 end

 if size.Y<A.ShortHeight then
  -- S12 (Figma): two tiles on the left edge, two on the right, sound tile under the right pair
  assert(toggle.AnchorPoint.X==1 and toggle.Position.X.Scale==1)
  assert(h.pg.ShopGui.SeedShopButton.Position.Y.Offset==cfg.ProgressArt.NavShortTop)
  assert(h.pg.CritterGui.AnimalsButton.Position.X.Scale>h.pg.ProgressGui.IndexButton.Position.X.Scale,'navigation has separate columns')
  assert(not h.pg.ProgressGui.QuestBar.Visible,'short landscape gives messages a clear lane')
 end
 table.insert(pictures,{size={size.X,size.Y},popup=h.snapshot(h.pg.PopupGui),sound=h.snapshot(h.pg.SoundSettingsGui),shop=h.snapshot(h.pg.ShopGui.SeedShopButton),plants=h.snapshot(h.pg.CritterGui.AnimalsButton),index=h.snapshot(h.pg.ProgressGui.IndexButton),store=h.snapshot(h.pg.StoreGui.StoreButton)})
end
for i=1,30 do h.services.RunService.Heartbeat:Fire(A.Seconds) end
Popup.Push({title='NEW EQUIPMENT!',sub='Sunflower trainer',action=function()h.remote:FireServer('BuyStation')end,priority=A.HintPriority})
h.services.RunService.Heartbeat:Fire(.01)
assert(message.Action.Visible and message.Action.AbsoluteSize.Y>=44)
message.Action.Activated:Fire();assert(h.remote.sent[#h.remote.sent][1]=='BuyStation' and not message.Visible)
fs.writeFile('build/s10-ui-layout.json',serde.encode('json',pictures))
print('PASS S10 visuals: bounded prioritized queue, hints merge/expire, reward retention, cinematic/menu/training pause, authoritative sound requests, shared event burst, four viewport layouts and upgrade action.')
