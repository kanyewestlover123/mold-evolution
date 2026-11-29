-- Real HUD against replicated records and Tools. Native CoreGui still needs Studio.
local fs=require('@lune/fs')
local rb=require('@lune/roblox')
local h=require('./s5_ui_test')
-- playtest 2026-11-18: the phone layout is for touch screens only; these sizes are phones
h.services.UserInputService.TouchEnabled=true
local me,gui=h.me,h.pg.HudGui
local label=gui.EquippedPlant
local function tick() h.services.RunService.Heartbeat:Fire(0.1) end
me:SetAttribute('UiBusy',false)
me:SetAttribute('CameraBusy',false)
me:SetAttribute('ThrowPresentationBusy',false)
me:SetAttribute('Training',false)
local rec=me.Critters:FindFirstChild('1')
rec:SetAttribute('State','Stored')
local tool=h.child(me.Character,'Tool','Gold Wet Sunflower')
tool:SetAttribute('PlantTool',true);tool:SetAttribute('PlantId',1)
tick();assert(not label.Visible,'optimistic tool movement does not confirm an equip')
rec:SetAttribute('State','Held')
tick();assert(label.Visible and label.Text=='Equipped: Gold Wet Sunflower')
me:SetAttribute('ThrowState','Aiming');tick();assert(label.Visible,'selection remains clear on throw pad')
for _,attr in {'UiBusy','CameraBusy','Training','ThrowPresentationBusy'} do
 me:SetAttribute(attr,true);tick();assert(not label.Visible,'clears busy presentation: '..attr)
 me:SetAttribute(attr,false);tick();assert(label.Visible,'restores: '..attr)
end
rec:SetAttribute('State','Stored');tick();assert(not label.Visible,'unequip clears confirmation')
rec:SetAttribute('State','Held');tool.Parent=nil;tick();assert(not label.Visible,'missing tool/respawn clears confirmation')
tool.Parent=me.Character
-- Check the scaled HUD's real rectangle, including short phone landscape.
for _,size in {rb.Vector2.new(320,568),rb.Vector2.new(390,844),rb.Vector2.new(844,390),rb.Vector2.new(1440,900)} do
 h.setViewport(size);gui:GetPropertyChangedSignal('AbsoluteSize'):Fire();tick()
 local stats=gui.Stats;local scale=stats:FindFirstChildOfClass('UIScale').Scale
 local w,ht=stats.Size.X.Offset*scale,stats.Size.Y.Offset*scale
 local right=size.X*stats.Position.X.Scale+stats.Position.X.Offset
 local bottom=size.Y+stats.Position.Y.Offset
 local left=right-stats.AnchorPoint.X*w
 assert(left>=0 and left+w<=size.X and bottom-ht>=0,'stats stay within viewport')
 local statusLeft=(size.X-label.AbsoluteSize.X)/2
 local statusBottom=size.Y+label.Position.Y.Offset
 assert(bottom<=statusBottom-label.AbsoluteSize.Y or left+w<statusLeft or left>statusLeft+label.AbsoluteSize.X,'stats clear equipment label and native hotbar')
 if size.X<h.cfg.HotbarArt.CompactWidth then
  assert(stats.Position.X.Scale==0 and left==h.cfg.HotbarArt.Margin,'cash and power stay on the left')
  local reserve=if size.Y<h.cfg.HotbarArt.ShortHeight then h.cfg.HotbarArt.ShortHudBottom else h.cfg.HotbarArt.HudBottom
  assert(bottom<=size.Y-reserve,'stats retain the native movement-control reserve')
  local nav=h.pg.ProgressGui and h.pg.ProgressGui.IndexButton
  if nav then
   local top=bottom-ht
   assert(top>=nav.AbsolutePosition.Y+nav.AbsoluteSize.Y or left+w<=nav.AbsolutePosition.X,'stats clear left navigation')
  end
 end
 assert(label.AbsoluteSize.X<=size.X and label.AbsoluteSize.Y>=38)
 local tapTop=size.Y*h.cfg.Launch.TapTextY-size.Y*0.075/2
 assert(statusBottom<tapTop or statusBottom-label.AbsoluteSize.Y>tapTop+size.Y*0.075,'confirmation clears throw/place prompt')
end
print('PASS hotbar presentation: server-confirmed names, aiming visibility, busy/unequip/respawn cleanup, four viewport bounds/navigation/native control reserves.')
