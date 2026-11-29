-- Exercise real reward handlers and the trainer's arm arbitration.
local h = require('./s5_ui_test')
local rb = require('@lune/roblox')
local anim, motion, pose = h.load('ThrowAnimation'), h.load('TrainerMotion'), h.load('InteractionPose')
local playing, throwing, calls = false, false, {}
anim.IsEmoting = function() return playing end
anim.IsThrowing = function() return throwing end
anim.Emote = function(char,name,speed)
 table.insert(calls,{char=char,name=name,speed=speed});playing=true;return true
end
local remote, me, cfg = h.remote, h.me, h.cfg
local function event(action,data,name,speed)
 playing=false
 local before=#calls
 remote.OnClientEvent:Fire(action,data)
 assert(#calls==before+1 and calls[#calls].name==name and calls[#calls].speed==speed,action..' animates its confirmed reward')
end
event('BallBought',2,'Pump',cfg.Emotes.BuyPumpSpeed)
event('Sold',{amount=30},'Pump',cfg.Emotes.SellPumpSpeed)
-- S22: the cheer only plays on milestone level-ups (every Training.MilestoneEvery levels)
event('LevelUp',{gained=5,milestone=true},'Cheer',cfg.Emotes.TrainingCheerSpeed)
do local b=#calls; remote.OnClientEvent:Fire('LevelUp',{gained=5}); assert(#calls==b,'plain level-up has no cheer') end
local before=#calls
throwing=true
remote.OnClientEvent:Fire('LevelUp',{gained=5,milestone=true})
assert(#calls==before,'level-up never clears a throw pose')
throwing=false
cfg.Emotes.BuyPumpSpeed=0
remote.OnClientEvent:Fire('BallBought',2)
assert(#calls==before,'disabled buy emote stays disabled')

local plot=h.child(h.ws.Map.Plots,'Model','Plot1')
local station=h.child(plot,'Model','CrankStation')
local reach, steps, stops=0,0,0
pose.reach=function() reach+=1;return rb.Vector3.zero end
motion.start=function(s) return {station=s} end
motion.hands=function() return rb.Vector3.zero,rb.Vector3.zero end
motion.step=function() steps+=1 end
motion.stop=function() stops+=1 end
me:SetAttribute('PlotId',1);me:SetAttribute('Training',true)
playing=false
h.services.RunService.PreSimulation:Fire(1/60)
assert(reach==2 and steps==1,'normal trainer owns both arms')
playing=true
for i=1,3 do h.services.RunService.PreSimulation:Fire(1/60) end
assert(reach==2 and steps==1 and stops==1,'emote pauses the trainer once and yields both arms')
playing=false
h.services.RunService.PreSimulation:Fire(1/60)
assert(reach==4 and steps==2,'training resumes after the cheer')
me:SetAttribute('Training',false)
h.services.RunService.PreSimulation:Fire(1/60)
assert(stops==2,'exiting training still cleans up its motion')
print('PASS S14 reward emotes, disabled settings, throw priority and trainer pause/resume.')
