-- Execute the actual weather client lifecycle and reveal card builder headlessly.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local serde = require('@lune/serde')
local h = require('./s5_ui_test')
local cfg, env = h.cfg, h.env
h.me:SetAttribute("MenuRequested","None")
local lighting = h.new('Lighting')
h.services.Lighting = lighting
local atm = h.child(lighting,'Atmosphere','Atmosphere')
atm.Color, atm.Decay, atm.Density = rb.Color3.fromRGB(220,230,250), rb.Color3.fromRGB(210,220,240), 0.17
local clear = {atm.Color, atm.Decay, atm.Density}
h.child(h.rs,'ModuleScript','WeatherScene')
local client = h.new('LocalScript'); client.Destroying=h.signal(); env.script=client
h.setClock(100)
h.ws:SetAttribute('Weather','Rain');h.ws:SetAttribute('WeatherEnds',160)
luau.load(fs.readFile('src/StarterPlayerScripts/WeatherClient.client.lua'),{environment=env})()
local banner = h.pg.WeatherGui.EventBanner
assert(banner.Visible and banner.EventText.Text:find('1:00'),'late join gets banner/countdown')
h.ws:SetAttribute('WeatherBy','Selim');h.ws:SetAttribute('WeatherQueued',1)
h.services.RunService.Heartbeat:Fire(0.1)
assert(banner.Invitation.Text:find('By Selim') and banner.Invitation.Text:find('Rain coming next'),'summoner and queued rain')
h.ws:SetAttribute('WeatherQueued',0);h.services.RunService.Heartbeat:Fire(0.1)
assert(not banner.Invitation.Text:find('coming next'),'empty queue does not show a false rain promise')
h.ws:SetAttribute('WeatherBy','')
-- S16: rain/meteors are particles and trails in boxes that follow the camera every frame
local cam=h.ws.CurrentCamera;cam.CFrame=rb.CFrame.new(0,30,0)
h.ws.Raycast=function() return {Position=rb.Vector3.new(0,20,0)} end -- a flat floor under the camera
local FX=cfg.WeatherFx
local function frame() local fn=h.services.RunService.renderSteps.WeatherScene;assert(fn,'weather is bound to render step');fn() end
local function live(name) local p=h.ws.WeatherScene:FindFirstChild(name);return p~=nil and p.Parent~=nil end
local function enabledEmitters() local n=0;for _,d in h.ws.WeatherScene:GetDescendants() do if d.ClassName=='ParticleEmitter' and d.Enabled~=false and d.Parent and d.Parent.Parent then n+=1 end end;return n end
frame()
assert(live('RainFar') and live('RainNear') and live('RainGround'),'late join rain builds its far, near and ground layers')
-- the clock only moves forward (meteors are scheduled on it) and stays before the 160 expiry
local t=100
for _,id in {'Rain','Thunderstorm','MeteorShower','Rain','Thunderstorm','MeteorShower'} do
 h.ws:SetAttribute('Weather',id)
 local meteors=0
 for f=1,50 do
  t+=0.02;h.setClock(t);h.services.RunService.Heartbeat:Fire(0.1);frame()
  local n=0;for _,c in h.ws.WeatherScene:GetChildren() do if c.Name=='Meteor' and c.Parent then n+=1 end end
  meteors=math.max(meteors,n)
 end
 if id=='MeteorShower' then
  assert(meteors>0,'meteor shower spawns shooting stars')
  assert(meteors<=math.ceil(FX.MeteorRate*2*(FX.MeteorLife+FX.MeteorTrailSeconds))+2,'shooting stars stay bounded')
 end
 for _,p in h.ws.WeatherScene:GetDescendants() do
  if p.ClassName=='Part' and p.Parent then
   assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow,'weather parts never touch gameplay')
   assert((p.CFrame.Position-cam.CFrame.Position).Magnitude<350,'effects stay near camera')
  end
 end
 if id~='MeteorShower' then
  local far=h.ws.WeatherScene.RainFar
  local near=h.ws.WeatherScene.RainNear
  local ahead=(near.CFrame.Position-cam.CFrame.Position)*rb.Vector3.new(1,0,1)
  assert(ahead.Magnitude-FX.NearBox/2>=4 and (far.CFrame.Position-cam.CFrame.Position)*rb.Vector3.new(1,0,1)~=rb.Vector3.zero,'no rain falls right past the lens')
 end
end
h.setClock(161);h.services.RunService.Heartbeat:Fire(0.1)
assert(not banner.Visible,'expiry hides the banner before replication catches up')
-- shooting stars already in the air finish their flight, then everything is off
for f=1,40 do h.setClock(161+f*0.05);frame() end
assert(enabledEmitters()==0,'expiry stops every emitter')
assert(atm.Color==clear[1] and atm.Decay==clear[2] and atm.Density==clear[3],'original atmosphere restored')
assert(lighting.WeatherTint.TintColor==rb.Color3.new(1,1,1))
h.ws:SetAttribute('Weather','Unknown');h.services.RunService.Heartbeat:Fire(0.1)
assert(not banner.Visible,'unknown weather fails clear')
h.setClock(100);h.ws:SetAttribute("WeatherEnds",160);h.ws:SetAttribute("Weather","Thunderstorm")
local entry=h.me.Critters:FindFirstChild('1')
entry:SetAttribute('Mutation','Giant');entry:SetAttribute('Weather','Shocked');entry:SetAttribute('Income',30);entry:SetAttribute('SellPrice',9876)
-- playtest 2026-11-18: sell prices show in the Sell stall's menu (plants not in the garden)
entry:SetAttribute('State','Stored')
do local sp=h.new('ProximityPrompt');sp.Name='SellPrompt';h.services.ProximityPromptService.PromptTriggered:Fire(sp,h.me) end
local inventory=h.pg.CritterGui.MyCritters
local foundName,foundPrice=false,false
local chips={}
-- S15: TFFA-style rows: one coloured tag line ("BIG + SHOCKED") above the name
for _,d in inventory:GetDescendants() do if d.Name=='Mutations' then for w in d.Text:gmatch('%a+') do chips[w]=true end end end
for _,d in inventory:GetDescendants() do
 if d.Text==cfg.Critters[1].Name and chips.BIG and chips.SHOCKED then foundName=true end
 if d.Text=='SELL '..h.load('Format').money(9876) then foundPrice=true end
end
assert(foundName and foundPrice,'inventory displays stacked names and authoritative sell price')
local pictures={}
-- Run the actual showCard function with its surrounding reveal state.
local source=fs.readFile('src/StarterPlayerScripts/CritterUi.client.lua')
local first=assert(source:find('local function showCard',1,true))
local last=assert(source:find('local cardShown = false',first,true))
local block=source:sub(first,last-1)..' return showCard'
assert(source:find('times.card',1,true) and source:find('local cardShown = false',1,true),'card remains gated by the reveal beat (S10 tiered timing)')
local function label(parent,text,color,size,pos,outline)
 local t=h.new('TextLabel');t.Text=text;t.TextColor3=color;t.TextScaled=true;t.BackgroundTransparency=1;t.Size=size;t.Position=pos or rb.UDim2.new();t.Parent=parent;return t
end
local cardEnv=setmetatable({label=label,Config=cfg,GameMath=h.gm,Format=h.load('Format'),G=cfg.Growth,V=cfg.RevealArt,
 gui=h.pg.CritterGui,conns={},where='Yours to carry!',whereColor=cfg.Colors.TextWhite,
 rarityColor=h.gm.rarityColor(cfg,cfg.Critters[1].Rarity),def=cfg.Critters[1],stopAt=100,
 times=h.gm.growthTimes(cfg),finished=false,corner=function()end,
 stroke=function()return {}end,now=function()return 100 end,
 TweenService=h.services.TweenService,finish=function()end,skipRevealOnServer=function()end}, {__index=env})
cardEnv.now=function() return 100+cardEnv.times.card+cfg.RevealArt.NameSeconds+1 end
cardEnv.effect=cfg.RevealArt.RarityEffects.Common
cardEnv.PlantModels=h.load("PlantModels")
cardEnv.sparkle=function()end
cardEnv.whereText=function() return 'Yours to carry!', cfg.Colors.TextWhite end -- lives outside showCard in CritterUi
cardEnv.feet=rb.Vector3.zero;cardEnv.UP=rb.Vector3.yAxis;cardEnv.scale=1
cardEnv.Juice=h.load('Juice');cardEnv.RJ=cfg.RevealJuice;cardEnv.dramaLevel=0;cardEnv.payTint=rb.Color3.new(1,1,1);cardEnv.WHITE=rb.Color3.new(1,1,1);cardEnv.UI=cfg.UI
cardEnv.Hype=h.load('Hype');cardEnv.HY=cfg.Hype -- S16 dopamine layer
cardEnv.RL=cfg.RevealLevels;cardEnv.secretGold=cfg.LuckyAura.Color -- S21 reveal levels
cardEnv.task=table.clone(env.task)
cardEnv.task.spawn=function(fn,...) fn(...) end
setmetatable(cardEnv,nil)
for key,value in env do if cardEnv[key]==nil then cardEnv[key]=value end end
-- S10's tiered reveal uses more Roblox datatypes; give the card every one Lune has.
for k,v in rb do if cardEnv[k]==nil then cardEnv[k]=v end end
if cardEnv.Random==nil then cardEnv.Random={new=function(seed) local r={} function r:NextInteger(a,b) return math.random(a,b) end function r:NextNumber(a,b) a=a or 0;b=b or 1;return a+(b-a)*math.random() end return r end} end
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 h.setViewport(size)
 for tier=0,4 do
  cardEnv.data={mutation='Giant',mutationName='Big',weather='Shocked',weatherName='Shocked',oneIn=220,luckTier=tier,luckText=if tier==0 then '' else cfg.LuckLabels.Tiers[tier].Text,income=30,isNew=true}
  cardEnv.mutation=h.gm.mutation(cfg,'Giant')
  cardEnv.drama=math.min(tier,#cfg.LuckArt.Colors) -- S10 tiered reveal
  luau.load(block,{environment=cardEnv})()(0)
  local o=assert(h.pg.CritterGui.GrowthReveal)
  -- S15+: the luck banner and odds only show on a lucky throw
  local luck=o:FindFirstChild('LuckResult')
  assert((luck~=nil)==(tier>0),'luck banner only when lucky')
  local mutation=o:FindFirstChild('MutationName',true)
  assert(mutation and mutation.Text:gsub('!','')=='BIG + SHOCKED','mutation line names both')
  if luck then
   assert(luck:FindFirstChild('LuckLabel')~=nil,'lucky throws name their luck')
   assert(luck.ResultOdds.Text=='1 in 220','uses server whole-result odds')
   assert(luck.Position.Y.Offset>=cfg.LuckArt.SafeTop,'luck below event banner')
   assert(luck.AbsoluteSize.X<=size.X and luck.AbsoluteSize.Y<=cfg.LuckArt.MaxHeight)
  end
  if tier==4 then table.insert(pictures,{size={size.X,size.Y},reveal=h.snapshot(o),weather=h.snapshot(h.pg.WeatherGui)}) end
  o:Destroy()
 end
end
fs.writeFile('build/s7-ui-layout.json',serde.encode('json',pictures))
client.Destroying:Fire()
assert(not h.ws:FindFirstChild('WeatherScene') and not lighting:FindFirstChild('WeatherTint') and not h.pg:FindFirstChild('WeatherGui'),'destroy cleans owned instances')
print('PASS S7: late join, all weather transitions, bounded effects, expiry, atmosphere restoration, cleanup, actual reveal builder across four viewports and all luck tiers')
