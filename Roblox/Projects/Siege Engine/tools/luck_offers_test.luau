-- 2026-11-18: the two luck popups (LuckOffers.client.lua), run headless against
-- the real Config, GameMath and Store. Not a Roblox renderer: Studio is the truth
-- for how they look.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local h = require('./s5_ui_test')
local me, env, cfg = h.me, h.env, h.cfg
local O, M = cfg.LuckOffers, cfg.Monetization
local R = utf8.char(0xE002) .. ' '
local passed = 0
local function check(ok, what)
 assert(ok, 'FAIL: ' .. what)
 passed += 1
 print('  ok   ' .. what)
end
local mt = getmetatable(h.new('Model')); local oldIndex = mt.__index
mt.__index = function(self, key)
 if key == 'GetBoundingBox' then return function() return rb.CFrame.new(0, 3, 0), rb.Vector3.new(6, 6, 6) end end
 return oldIndex(self, key)
end
h.child(h.rs.Remotes,'RemoteEvent','Launch')
h.setClock(1000)
me:SetAttribute('MenuRequested', 'None')
me:SetAttribute('UiBusy', false)
me:SetAttribute('LuckyThrows', 0)
me:SetAttribute('MegaLuckThrows', 0)
luau.load(fs.readFile('src/StarterPlayerScripts/StoreUi.client.lua'), { environment = env })()
local delayed = {}
env.task.delay = function(_, fn) table.insert(delayed, fn) end
luau.load(fs.readFile('src/StarterPlayerScripts/LuckOffers.client.lua'), { environment = env })()
local function runOut() local list = delayed; delayed = {}; for _, fn in list do fn() end end
local gui = h.pg.LuckOfferGui
local throwWin, leaveWin = gui.ThrowOffer, gui.LeaveOffer
local function state(s) me:SetAttribute('ThrowState', s) end

check(not throwWin.Visible and not leaveWin.Visible, 'no popup at the start')
check(throwWin.Body.Offer.Buy.Label.Text == R .. '28' and throwWin.Body.Offer.Luck.Text == '500x LUCK', 'throw popup: 500x LUCK for 28')
check(leaveWin.Body.Offer.Buy.Label.Text == R .. '38' and leaveWin.Body.Offer.Luck.Text == '100x LUCK' and leaveWin.Body.Offer.Line.Text:lower():find('3 throws', 1, true), 'leave popup: 100x LUCK for 3 throws, 38')
for _, d in gui:GetDescendants() do assert(d.Name ~= 'Studs', 'no studs') end

state('Idle'); state('Aiming')
check(throwWin.Visible and not leaveWin.Visible, 'stepping onto the strip shows the 500x popup')
check(throwWin.AnchorPoint.X == 1 and throwWin.AnchorPoint.Y == 0 and throwWin.Position.X.Scale == 1 and throwWin.Position.Y.Offset == cfg.ShopLook.PopupTop, 'the throw card sits a little to the top right')
check(throwWin.AbsoluteSize.X <= cfg.ShopLook.PopupWidth and throwWin.AbsoluteSize.Y <= cfg.ShopLook.PopupHeight, 'the card is small')
check(throwWin.Body.Offer:FindFirstChild('Odds') == nil and throwWin:FindFirstChild('Timer') ~= nil, 'one button, no ODDS, and a time-left bar like TFFA')
h.setClock(1001)
throwWin.Body.Offer.Buy.Activated:Fire()
local sent = h.remote.sent[#h.remote.sent]
check(sent[1] == 'Buy' and sent[2].kind == 'Product' and sent[2].key == 'MegaLuckThrow', 'BUY asks the server for the 500x Luck Throw')
state('Thrown')
check(not throwWin.Visible and not leaveWin.Visible, 'throwing closes it, and a throw is not "leaving"')
state('Idle')
check(not leaveWin.Visible, 'after a throw: no leave popup')

state('Aiming'); state('Idle')
check(leaveWin.Visible and not throwWin.Visible, 'walking off without throwing shows the 3-throw popup')
h.setClock(1002)
leaveWin.Body.Offer.Buy.Activated:Fire()
sent = h.remote.sent[#h.remote.sent]
check(sent[2].key == 'LuckyThrowBundle', 'BUY asks for 3 Lucky Throws')
h.remote.OnClientEvent:Fire('Purchased', { kind = 'Product', key = 'LuckyThrowBundle', name = '3 Lucky Throws' })
check(not leaveWin.Visible, 'buying closes the popup')

state('Aiming')
check(throwWin.Visible, 'every time: the 500x popup again on the next step onto the strip')
throwWin.Close.Activated:Fire()
check(not throwWin.Visible, 'the X closes it')
state('Idle')
check(leaveWin.Visible, 'every time: the leave popup again')
runOut()
check(not leaveWin.Visible, 'ignored: the card goes away by itself')
state('Aiming')
local staleTimer = delayed[#delayed]
state('Thrown'); state('Idle'); state('Aiming')
staleTimer()
check(throwWin.Visible, 'an old timer never closes a newer card')
state('Thrown'); state('Idle')

me:SetAttribute('LuckyThrows', 3)
state('Aiming')
check(not throwWin.Visible, 'a lucky throw already ready: no 500x popup')
state('Idle')
check(not leaveWin.Visible, 'a lucky throw already ready: no leave popup')
me:SetAttribute('LuckyThrows', 0)
me:SetAttribute('MegaLuckThrows', 1)
state('Aiming')
check(not throwWin.Visible, 'a 500x throw ready: no popup either')
me:SetAttribute('MegaLuckThrows', 0)
state('Idle')

me:SetAttribute('UiBusy', true)
state('Aiming')
check(not throwWin.Visible, 'a menu is open: no popup')
me:SetAttribute('UiBusy', false)
state('Idle')
state('Aiming')
check(throwWin.Visible, 'shown again once the menu closes')
me:SetAttribute('Training', true)
check(not throwWin.Visible, 'training takes the screen: popup goes')
me:SetAttribute('Training', false)
state('Idle')

for _, size in { rb.Vector2.new(320, 568), rb.Vector2.new(390, 844), rb.Vector2.new(844, 390), rb.Vector2.new(1274, 635), rb.Vector2.new(1440, 900) } do
 h.setViewport(size)
 h.ws.CurrentCamera.ViewportSize = size
 state('Aiming'); state('Idle') -- the throw card, then the leave card, each fitted to this screen
 for _, win in { throwWin, leaveWin } do
  local right = -win.Position.X.Offset
  check(win.AbsoluteSize.X + right <= size.X and right >= 8 and win.AbsoluteSize.Y * 3 <= size.Y, win.Name .. ' fits small at the top right on ' .. size.X .. 'x' .. size.Y)
  if win == throwWin and size.X > size.Y then
   local meter = cfg.Launch.Meter
   local left = size.X - right - win.AbsoluteSize.X
   check(left >= meter.X * size.X + meter.Width / 2 + cfg.ShopLook.PopupMeterGap - 1, 'the throw card never covers the power bar or its +20 on ' .. size.X .. 'x' .. size.Y)
  end
  local buy = win.Body.Offer.Buy
  check(buy.AbsoluteSize.Y >= 44 and win.Close.AbsoluteSize.Y >= 40 and buy.Position.X.Offset + buy.AbsoluteSize.X <= win.AbsoluteSize.X and buy.Position.Y.Offset + buy.AbsoluteSize.Y <= win.Body.AbsoluteSize.Y, win.Name .. ' buttons are thumb sized and inside the card')
 end
end
leaveWin.Close.Activated:Fire()
O.Enabled = false
state('Aiming')
check(not throwWin.Visible, 'Config.LuckOffers.Enabled = false turns them off')
O.Enabled = true
print('PASS luck popups: ' .. passed .. ' checks.')
