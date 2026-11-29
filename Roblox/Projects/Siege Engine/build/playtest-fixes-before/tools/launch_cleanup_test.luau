-- Execute the actual hold functions and server-message handler. The regression
-- was Ready -> Idle -> Carrying/UiBusy, which left AlignPosition active forever.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local source = fs.readFile('src/StarterPlayerScripts/LaunchClient.client.lua')
local holdAt = assert(source:find('local hold:',1,true))
local holdEnd = assert(source:find('local function setReady',holdAt,true))
local eventAt = assert(source:find('remote.OnClientEvent:Connect',1,true))
local eventEnd = assert(source:find('-- Live counters during flight',eventAt,true))
local callback
local root = rb.Instance.new('Part')
root.Name = 'HumanoidRootPart'
root.Position = rb.Vector3.new(0,5,-5)
local hum = rb.Instance.new('Humanoid')
hum.JumpPower = 50
hum.JumpHeight = 7.2
hum.AutoRotate = true
local camera, aiming, ui
local env = setmetatable({
    Instance=rb.Instance, Vector3=rb.Vector3, CFrame=rb.CFrame, Enum=rb.Enum,
    remote={OnClientEvent={Connect=function(_,fn) callback=fn end}},
    character=function() return nil,root,hum end,
    throwSpot=function(pos) return pos end,
    setReady=function(on) aiming=on end,
    setCamera=function(mode) camera=mode end,
    showAimUI=function(on) ui=on end,
    stopFlightHype=function() end, -- S16: flight speed lines (defined outside the extracted code)
}, {__index=_G})
local api = luau.load('local phase="Idle"; local shot=nil\n'..
    source:sub(holdAt,holdEnd-1)..source:sub(eventAt,eventEnd-1)..
    '\nreturn {start=startHold, held=function() return hold~=nil end, phase=function(p) phase=p end, getPhase=function() return phase end}',
    {environment=env})()
for _,phase in {'Flying','Landed'} do
    api.start(root,hum)
    assert(api.held() and root:FindFirstChild('ThrowHoldPos'))
    assert(hum.JumpPower==0)
    api.phase(phase)
    callback('Ready')
    assert(api.getPhase()=='Idle' and not api.held())
    assert(not root:FindFirstChild('ThrowHoldPos') and not root:FindFirstChild('ThrowHoldRot') and not root:FindFirstChild('ThrowHold'))
    assert(hum.AutoRotate and hum.JumpPower==50 and math.abs(hum.JumpHeight-7.2)<0.001)
    assert(camera=='Off' and aiming==false and ui==false)
    -- Repeated completion cannot corrupt restored movement.
    callback('Ready')
    assert(hum.JumpPower==50 and not api.held())
end
api.start(root,hum)
api.phase('Aiming')
callback('Ready')
assert(api.held() and api.getPhase()=='Aiming', 'stale Ready must not cancel a new aim')
print('PASS: completed/skipped throws release all hold constraints, restore jumping/rotation/camera, tolerate duplicate Ready, and preserve new aiming.')
