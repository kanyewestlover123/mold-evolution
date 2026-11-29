-- Headless execution of the real shop, stands and other UI builders.
-- Signals and layout are stand-ins; this is not a Roblox renderer/playtest.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local serde = require('@lune/serde')
local viewport = rb.Vector2.new(390, 844)
local clock = 10
local function signal()
 local s = { fns = {} }
 function s:Connect(fn) table.insert(self.fns, fn); return { Disconnect = function() end } end
 function s:Once(fn) return self:Connect(fn) end
 function s:Fire(...) for _, fn in table.clone(self.fns) do fn(...) end end
 return s
end
local methods, mt = {}, {}
local function new(class)
 return setmetatable({ p = { ClassName=class, Name=class, Size=rb.UDim2.new(), Position=rb.UDim2.new(),
  AnchorPoint=rb.Vector2.zero, BackgroundColor3=rb.Color3.new(1,1,1), ZIndex=1, Visible=true,
  CFrame=rb.CFrame.new(), Transparency=0, Text='', BackgroundTransparency=0 }, children={}, attrs={}, signals={} }, mt)
end
function methods:IsA(class)
 return self.ClassName == class or (class=='BasePart' and self.ClassName=='Part') or
  (class=='GuiObject' and table.find({'Frame','TextButton','TextLabel','ScrollingFrame','ViewportFrame'},self.ClassName)~=nil)
end
function methods:Clone()
 local copy=new(self.ClassName)
 for k,v in self.p do if k~='Parent' then copy.p[k]=v end end
 for _,child in self.children do local c=child:Clone();c.Parent=copy end
 return copy
end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants()
 local out={}; for _,c in self.children do table.insert(out,c); for _,d in c:GetDescendants() do table.insert(out,d) end end; return out
end
function methods:FindFirstChild(name,recursive)
 for _,c in self.children do if c.Name==name then return c end end
 if recursive then for _,c in self.children do local d=c:FindFirstChild(name,true); if d then return d end end end
 return nil
end
function methods:WaitForChild(name) return assert(self:FindFirstChild(name),self.Name..' missing '..name) end
function methods:FindFirstChildOfClass(class) for _,c in self.children do if c:IsA(class) then return c end end; return nil end
function methods:GetPropertyChangedSignal(name)
 local key='property:'..name; self.signals[key]=self.signals[key] or signal(); return self.signals[key]
end
function methods:GetAttributeChangedSignal(name)
 local key='attribute:'..name; self.signals[key]=self.signals[key] or signal(); return self.signals[key]
end
function methods:SetAttribute(name,value)
 self.attrs[name]=value
 if self.signals['attribute:'..name] then self.signals['attribute:'..name]:Fire() end
end
function methods:GetAttribute(name) return self.attrs[name] end
function methods:GetAttributes() return table.clone(self.attrs) end
function methods:GetScale() return 1 end
function methods:ClearAllChildren() for _,c in self:GetChildren() do c:Destroy() end end
function methods:Destroy() self.Parent=nil; self:ClearAllChildren() end
function methods:Emit() end
function methods:WorldToScreenPoint() return rb.Vector3.new(0,0,1),true end
function methods:GetPivot() return if self.PrimaryPart then self.PrimaryPart.CFrame else rb.CFrame.new() end
function methods:FireServer(...) table.insert(self.sent,{...}) end
local events={Activated=true,MouseEnter=true,MouseLeave=true,MouseButton1Down=true,MouseButton1Up=true,ChildAdded=true,ChildRemoved=true,DescendantAdded=true,AttributeChanged=true,
 CharacterAdded=true,CharacterRemoving=true,CharacterRemoving=true,OnClientEvent=true}
local function absoluteSize(obj)
 if obj.ClassName=='ScreenGui' or obj.ClassName=='PlayerGui' then return viewport end
 if not obj.Parent or typeof(obj.Size)~='UDim2' then return viewport end
 local ps=absoluteSize(obj.Parent)
 local size=rb.Vector2.new(ps.X*obj.Size.X.Scale+obj.Size.X.Offset,ps.Y*obj.Size.Y.Scale+obj.Size.Y.Offset)
 local limit=obj:FindFirstChildOfClass('UISizeConstraint')
 if limit then
  if limit.MaxSize then size=rb.Vector2.new(math.min(size.X,limit.MaxSize.X),math.min(size.Y,limit.MaxSize.Y)) end
  if limit.MinSize then size=rb.Vector2.new(math.max(size.X,limit.MinSize.X),math.max(size.Y,limit.MinSize.Y)) end
 end
 return size
end
function mt.__index(self,key)
 if methods[key] then return methods[key] end
 if key=='AbsoluteSize' then return absoluteSize(self) end
 if (key=='AbsolutePosition' or key=='TextBounds') and self.p[key]==nil then return rb.Vector2.zero end -- S16 (not modelled)
 if key=='Position' and self.ClassName=='Part' then return self.p.CFrame.Position end
 if events[key] then self.signals[key]=self.signals[key] or signal(); return self.signals[key] end
 if self.p[key]~=nil then return self.p[key] end
 return self:FindFirstChild(key)
end
function mt.__newindex(self,key,value)
 if key=='Parent' then
  local old=self.p.Parent
  if old then local i=table.find(old.children,self); if i then table.remove(old.children,i) end end
  self.p.Parent=value
  if value then table.insert(value.children,self) end
 else self.p[key]=value end
 if self.signals['property:'..key] then self.signals['property:'..key]:Fire() end
end
local function child(parent,class,name) local c=new(class);c.Name=name;c.Parent=parent;return c end
local services={}
local rs=new('ReplicatedStorage'); services.ReplicatedStorage=rs
local me=new('Player'); me.UserId=1
me.Idled=signal() -- 2026-11-19: TrainingUi listens for Player.Idled (idle training)
local pg=child(me,'PlayerGui','PlayerGui')
local critters=child(me,'Folder','Critters')
local character=new('Model'); local root=child(character,'Part','HumanoidRootPart');me.Character=character
services.Players={LocalPlayer=me,GetPlayers=function() return {me} end,PlayerRemoving=signal()}
services.ProximityPromptService={PromptTriggered=signal()}
services.RunService={Heartbeat=signal(),RenderStepped=signal(),PreSimulation=signal(),IsStudio=function()return false end}
-- S16: keep bound render steps so tests can drive per-frame code (weather follows the camera)
services.RunService.renderSteps={}
services.RunService.BindToRenderStep=function(_,name,_,fn) services.RunService.renderSteps[name]=fn end
services.RunService.UnbindFromRenderStep=function(_,name) services.RunService.renderSteps[name]=nil end
services.GuiService={GetGuiInset=function() return rb.Vector2.zero, rb.Vector2.zero end} -- S16: cash bits fly to the money counter
services.UserInputService={JumpRequest=signal(),InputBegan=signal(),TouchTapInWorld=signal()}
services.TweenService={Create=function(_,obj,info,props) return {Completed=signal(),Cancel=function()end,Play=function()for k,v in props do obj[k]=v end end} end}
local ws=new('Workspace');services.Workspace=ws
ws.GetServerTimeNow=function()return clock end
ws.CurrentCamera=new('Camera');ws.CurrentCamera.ViewportSize=viewport;ws.CurrentCamera.FieldOfView=70
local map=child(ws,'Model','Map');local launch=child(map,'Model','Launch');local stands=child(launch,'Model','SeedStands')
local plots=child(map,'Folder','Plots')
local remote=child(child(rs,'Folder','Remotes'),'RemoteEvent','Game');remote.sent={}
local env={Instance={new=new},Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=rb.CFrame,Color3=rb.Color3,
 UDim=rb.UDim,UDim2=rb.UDim2,Enum=rb.Enum,Font=rb.Font,NumberRange=rb.NumberRange,NumberSequence=rb.NumberSequence,
 ColorSequence=rb.ColorSequence,ColorSequenceKeypoint=rb.ColorSequenceKeypoint,NumberSequenceKeypoint=rb.NumberSequenceKeypoint,
 RaycastParams={new=function()return {}end},TweenInfo={new=function(...)return {...}end},game={GetService=function(_,n)return assert(services[n],n)end},
 os={clock=function()return clock end},task={spawn=function()end,delay=function()end,defer=function(fn,...)fn(...)end,wait=function()end}}
-- S16: Hype's speed lines use a seeded Random
env.Random={new=function() local r={} function r:NextInteger(a,b) return math.random(a,b) end function r:NextNumber(a,b) a=a or 0;b=b or 1;return a+(b-a)*math.random() end return r end}
local modules={}
local function load(name)
 if modules[name] then return modules[name] end
 env.script={Parent=rs}
 modules[name]=luau.load(fs.readFile('src/ReplicatedStorage/'..name..'.lua'),{debugName=name,environment=env})()
 return modules[name]
end
env.require=function(obj)return load(obj.Name)end
for _,name in {'Config','GameMath','Format','UiKit','SeedModels','SeedEffects','SeedShopPresentation','LaunchMath','PlantModels','InteractionPose','TrainingView','TrainerMotion','SoundCues','PopupQueue','PopupPresentation','Juice','ThrowAnimation','Hype','FlightFlair','RevealSignature','ShopLook'} do child(rs,'ModuleScript',name) end
local cfg,gm,view=load('Config'),load('GameMath'),load('SeedShopPresentation')
load('SoundCues').Init(cfg,{clock=function()return clock end,makeSound=function(_,_,_,_,finish) finish();return {} end})
for band=1,7 do for index=1,#cfg.Seeds do
 local o=view.odds(cfg,gm,index,band)
 local truth=gm.seedOdds(cfg,index,band,1,false)
 assert(o.band==truth.band and #o.rows==#truth.rarities)
 for i,row in o.rows do assert(row.normal==view.percent(cfg,truth.rarities[i].chance)) end
end end
assert(view.percent(cfg,0)=='0%' and view.percent(cfg,0.00001)=='<0.01%')
assert(view.state(cfg,2,{[1]=true},1,59)=='LOCKED')
assert(view.state(cfg,2,{[1]=true},1,60)=='BUY!')
assert(view.state(cfg,2,{[1]=true,[2]=true},1,0)=='OWNED')
assert(view.state(cfg,2,{[1]=true,[2]=true},2,0)=='EQUIPPED')
me:SetAttribute('OwnedBalls','1');me:SetAttribute('BallIndex',1);me:SetAttribute('Money',0);me:SetAttribute('NextSeed',2)
for _,name in {'ShopUi','SeedStands','CritterUi','Hud','TrainingUi','ValleyTour'} do
 luau.load(fs.readFile('src/StarterPlayerScripts/'..name..'.client.lua'),{debugName=name,environment=env})()
 print('PASS initial UI builder: '..name)
end
local shop=pg.ShopGui.BallShop
assert(#shop.List:GetChildren()==#cfg.Seeds+1,'one card per seed + layout (S17: 15)')
assert(shop.List.ScrollingDirection==rb.Enum.ScrollingDirection.X and shop.List.AutomaticCanvasSize==rb.Enum.AutomaticSize.X,'shop scrolls sideways')
assert(shop.List:FindFirstChildOfClass('UIListLayout').FillDirection==rb.Enum.FillDirection.Horizontal,'single horizontal row')
assert(shop.List.Seed1.Size.X.Offset==cfg.SeedShopArt.CardWidth,'fixed card width for swiping')
local prompt=new('ProximityPrompt');prompt.Name='BallShopPrompt'
services.ProximityPromptService.PromptTriggered:Fire(prompt,me)
assert(shop.Visible)
local function buttonByText(parent,text)
 for _,d in parent:GetDescendants() do if d:IsA('TextButton') and d:FindFirstChild('Label') and d.Label.Text==text then return d end end
 error('button missing '..text)
end
local card=shop.List.Seed2
buttonByText(card,'$60').Activated:Fire()
assert(remote.sent[#remote.sent][1]=='BuyBall' and remote.sent[#remote.sent][2]==2)
me:SetAttribute('Money',60)
assert(buttonByText(card,'$60'))
me:SetAttribute('OwnedBalls','1,2');me:SetAttribute('BallIndex',2);me:SetAttribute('NextSeed',3)
assert(buttonByText(card,'EQUIPPED'))
services.RunService.Heartbeat:Fire(0.2)
assert(not shop:FindFirstChild('ZoneSelector'),'simple shop has no zone selector')
for _,d in shop.List:GetDescendants() do
 if d:IsA('TextLabel') then assert(not d.Text:find('NORMAL') and not d.Text:find('UP TO') and not d.Text:find('Luck') and not d.Text:find('%%'),'no odds or stat clutter') end
end
local def=cfg.Critters[1];local plant=child(critters,'Folder','1')
plant:SetAttribute('Species',def.Id);plant:SetAttribute('State','Pen');plant:SetAttribute('Income',def.Income)
pg.CritterGui.AnimalsButton.Activated:Fire()
local inventory=pg.CritterGui.MyCritters
assert(inventory.Visible)
local row=inventory.List:FindFirstChild('Row');assert(row)
clock+=1;buttonByText(row,'EQUIP').Activated:Fire()
assert(remote.sent[#remote.sent][1]=='Equip' and remote.sent[#remote.sent][2]==1)
-- playtest 2026-11-18: selling is at the Sell stall's own menu, not in My Plants
assert(not pcall(buttonByText,row,'SELL $30'),'My Plants has no SELL button any more')
local plant2=child(critters,'Folder','2')
plant2:SetAttribute('Species',def.Id);plant2:SetAttribute('State','Stored');plant2:SetAttribute('Income',def.Income)
local sellPrompt=new('ProximityPrompt');sellPrompt.Name='SellPrompt'
services.ProximityPromptService.PromptTriggered:Fire(sellPrompt,me)
assert(inventory.Visible and inventory.Header.Title.Text==cfg.PlantsPanel.SellTitle,'the Sell stall opens Sell Plants')
local rows,srow=0,nil
for _,c in inventory.List:GetChildren() do if c.Name=='Row' then rows+=1;srow=c end end
assert(rows==1,'the Sell menu lists only plants not in the garden')
assert(not pcall(buttonByText,srow,'EQUIP'),'no EQUIP in the Sell menu')
clock+=1;buttonByText(srow,'SELL $30').Activated:Fire()
assert(buttonByText(srow,'SURE?'),'sell still needs confirmation')
clock+=0.5;buttonByText(srow,'SURE?').Activated:Fire()
assert(remote.sent[#remote.sent][1]=='Sell' and remote.sent[#remote.sent][2]==2)
clock+=1;buttonByText(inventory,'SELL ALL  $30').Activated:Fire()
assert(remote.sent[#remote.sent][1]~='SellAll','SELL ALL needs a second tap')
clock+=0.5;buttonByText(inventory,'SURE? 1 FOR $30').Activated:Fire()
assert(remote.sent[#remote.sent][1]=='SellAll','second tap sells all')
pg.CritterGui.AnimalsButton.Activated:Fire()
assert(inventory.Visible and inventory.Header.Title.Text=='My Plants' and inventory.EquipBest.Visible and not inventory.SellAll.Visible,'the Plants tile switches back to My Plants')
pg.CritterGui.AnimalsButton.Activated:Fire()
assert(not inventory.Visible)
-- S6 server-owned boost countdown, refresh and expiry.
me:SetAttribute('Boost',2);me:SetAttribute('BoostEnds',clock+3)
services.RunService.Heartbeat:Fire(0.1)
local function findText(parent,text)
 for _,d in parent:GetDescendants() do if d.Text==text then return d end end
end
assert(findText(pg.TrainingGui,'2x XP  3s'))
clock+=2;services.RunService.Heartbeat:Fire(0.1)
assert(findText(pg.TrainingGui,'2x XP  1s'))
me:SetAttribute('BoostEnds',clock+3);remote.OnClientEvent:Fire('Boosted',{boost=2,ends=clock+3})
services.RunService.Heartbeat:Fire(0.1)
local countdown=assert(findText(pg.TrainingGui,'2x XP  3s'))
clock+=3.1;services.RunService.Heartbeat:Fire(0.1);assert(not countdown.Visible)
remote.OnClientEvent:Fire('Rep',{gain=3,boost=1})
remote.OnClientEvent:Fire('Rep',{gain=6,boost=2})
local pops=0
for _,d in pg.TrainingGui.TrainingBar:GetChildren() do if d.Text and d.Text:find(' XP') and d~=countdown then pops+=1 end end
assert(pops==1,'rapid reps replace the XP pop')
remote.OnClientEvent:Fire('LevelUp',{gained=5})
assert(fs.readFile('src/StarterPlayerScripts/TrainingUi.client.lua'):find('Throw Power +',1,true),'level feedback uses shared popup')
me:SetAttribute('Training',true)
assert(not pg.HudGui.Stats.Money.Visible and pg.TrainingGui.TrainingBar.Visible,'training clears the HUD overlap')
services.UserInputService.JumpRequest:Fire()
assert(remote.sent[#remote.sent][1]=='StopTraining','native jump asks server to stop')
me:SetAttribute('Training',false)
assert(pg.HudGui.Stats.Money.Visible and not pg.TrainingGui.TrainingBar.Visible,'HUD restores after training')
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 viewport=size
 assert(shop.List.Seed1.AbsoluteSize.Y > 200,'tall seed cards fit even in phone landscape')
 local preview=shop.List.Seed1:FindFirstChildOfClass('ViewportFrame')
 assert(preview.AbsoluteSize.Y >= 96,'large seed preview stays visible')
 assert(shop.BackgroundColor3==cfg.SeedShopArt.ShopBackground and shop.Header:FindFirstChildOfClass('UIGradient')==nil and shop.Header.BackgroundColor3==cfg.UI.HeaderSeeds and shop.Header:FindFirstChild('StudPattern')~=nil,'shop uses a flat stud header (S13: no gradients)')
 for _,p in {shop,inventory} do
  assert(p.AbsoluteSize.X<=size.X and p.AbsoluteSize.Y<=size.Y,'panel fits viewport')
 end
 for _,b in row:GetChildren() do if b:IsA('TextButton') then assert(b.AbsoluteSize.X>=100 and b.AbsoluteSize.Y>=44,'plant buttons readable and tappable') end end
 for _,d in shop.List:GetDescendants() do
  if d:IsA('TextLabel') then assert(d.AbsoluteSize.X>35 and d.AbsoluteSize.Y>=17,'shop text has usable room') end
 end
end
viewport=rb.Vector2.new(390,844)
-- Serialize actual instantiated layout for offline inspection, not a Studio screenshot.
local function snapshot(obj)
 local p=obj.Position; local z=obj.Size;local color=obj.BackgroundColor3
 local item={class=obj.ClassName,name=obj.Name,text=obj.Text,visible=obj.Visible,z=obj.ZIndex,
  horizontal=obj.ClassName=='ScrollingFrame' and obj.ScrollingDirection==rb.Enum.ScrollingDirection.X,
  position={p.X.Scale,p.X.Offset,p.Y.Scale,p.Y.Offset},size={z.X.Scale,z.X.Offset,z.Y.Scale,z.Y.Offset},
  color={color.R,color.G,color.B},transparency=obj.BackgroundTransparency,children={}}
 item.anchor={obj.AnchorPoint.X,obj.AnchorPoint.Y}
 if obj.TextXAlignment then item.align=obj.TextXAlignment.Name end
 item.scaled=obj.TextScaled
 item.textSize=obj.TextSize
 item.wrapped=obj.TextWrapped
 if obj.TextColor3 then item.textColor={obj.TextColor3.R,obj.TextColor3.G,obj.TextColor3.B} end
 if obj:IsA('GuiObject') or obj.ClassName=='ScreenGui' then item.absolute={obj.AbsoluteSize.X,obj.AbsoluteSize.Y} end
 for _,c in obj:GetChildren() do
  if c:IsA('GuiObject') then table.insert(item.children,snapshot(c)) end
 end
 return item
end
fs.writeFile('build/s5-ui-layout.json',serde.encode('json',{shop=snapshot(shop),inventory=snapshot(inventory)}))
print('PASS: simple seed shop, buy requests, equip updates, no odds/zone/stats, inventory requests and sell confirmation, native jump stop request, training HUD cleanup and four viewport sizes.')

return {env=env, services=services, cfg=cfg, gm=gm, load=load, pg=pg, me=me, ws=ws, rs=rs, remote=remote, child=child, new=new, signal=signal, snapshot=snapshot, setClock=function(t)clock=t end, setViewport=function(v)viewport=v end}
