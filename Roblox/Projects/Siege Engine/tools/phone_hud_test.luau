-- Phone HUD layout (2026-11-18). Selim's phone screenshot showed the menu tiles
-- on top of the money/zone lines, the right column running into the jump button
-- and TOUR hidden behind Plants. Cause: each tile had TWO UIScales (press bounce
-- + phone shrink) and Roblox only uses one, so most tiles never shrank.
-- This builds the real HUD scripts at real phone sizes and checks, on the drawn
-- rectangles: one UIScale per tile, nothing overlapping, the thumbstick, jump
-- and Roblox top-bar corners kept clear, and every tap target at least 44 px.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('@lune/roblox')
local h = require('./s5_ui_test')
local cfg, me, env = h.cfg, h.me, h.env
for _, attr in { 'UiBusy', 'CameraBusy', 'ThrowPresentationBusy', 'Training' } do me:SetAttribute(attr, false) end
me:SetAttribute('SoundOn', true); me:SetAttribute('ShakeLevel', 1)
h.child(h.rs, 'ModuleScript', 'ProgressPresentation')
if not h.rs.Remotes:FindFirstChild('Launch') then h.child(h.rs.Remotes, 'RemoteEvent', 'Launch') end
for _, name in { 'SoundSettings', 'ProgressUi', 'StoreUi' } do
	luau.load(fs.readFile('src/StarterPlayerScripts/' .. name .. '.client.lua'), { debugName = name, environment = env })()
end
-- TOUR only exists in Studio: build it as Studio would.
local realStudio = h.services.RunService.IsStudio
h.services.RunService.IsStudio = function() return true end
if cfg.Testing and cfg.Testing.ValleyTour then
	luau.load(fs.readFile('src/StarterPlayerScripts/ValleyTour.client.lua'), { debugName = 'ValleyTour', environment = env })()
end
h.services.RunService.IsStudio = realStudio

local P, H = cfg.ProgressArt, cfg.HotbarArt
local pg = h.pg

-- The one UIScale an object has (Roblox ignores any second one).
local function scaleOf(obj): number
	local found = {}
	for _, c in obj:GetChildren() do if c.ClassName == 'UIScale' then table.insert(found, c) end end
	assert(#found <= 1, obj.Name .. ' has ' .. #found .. ' UIScales; Roblox uses only one, so the phone size would be ignored')
	return if found[1] and found[1].Scale ~= nil then found[1].Scale else 1
end

-- Drawn rectangle on a screen of this size (UIScale shrinks around the AnchorPoint).
local function rect(obj, size)
	local s = scaleOf(obj)
	local w, ht = obj.Size.X.Offset * s, obj.Size.Y.Offset * s
	local ax = size.X * obj.Position.X.Scale + obj.Position.X.Offset
	local ay = size.Y * obj.Position.Y.Scale + obj.Position.Y.Offset
	return { ax - obj.AnchorPoint.X * w, ay - obj.AnchorPoint.Y * ht, ax + (1 - obj.AnchorPoint.X) * w, ay + (1 - obj.AnchorPoint.Y) * ht, name = obj.Name }
end

-- The money / Throw Power / zone block: union of its parts inside the scaled Stats frame.
local function statsRect(size)
	local stats = pg.HudGui.Stats
	local s = scaleOf(stats)
	local fw, fh = stats.Size.X.Offset, stats.Size.Y.Offset
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local parts = {}
	for _, c in { stats.Money, stats.CrankPower, stats.ZoneStrip, stats.Income } do
		local w, ht = c.Size.X.Offset, c.Size.Y.Offset
		local cx = fw * c.Position.X.Scale + c.Position.X.Offset - c.AnchorPoint.X * w
		local cy = fh * c.Position.Y.Scale + c.Position.Y.Offset - c.AnchorPoint.Y * ht
		x0, y0, x1, y1 = math.min(x0, cx), math.min(y0, cy), math.max(x1, cx + w), math.max(y1, cy + ht)
		table.insert(parts, { cx, cy, cx + w, cy + ht, name = c.Name })
	end
	-- the lines inside the block must not sit on each other either ("+$/s" was on top of "Zone N/20")
	for i = 1, #parts do
		for j = i + 1, #parts do
			local a, b = parts[i], parts[j]
			assert(a[3] <= b[1] or b[3] <= a[1] or a[4] <= b[2] or b[4] <= a[2], a.name .. ' and ' .. b.name .. ' overlap at ' .. tostring(size))
		end
	end
	local frame = rect(stats, size)
	return { frame[1] + x0 * s, frame[2] + y0 * s, frame[1] + x1 * s, frame[2] + y1 * s, name = 'Money/Zone lines' }
end

local function apart(a, b, gap)
	return a[3] + gap <= b[1] or b[3] + gap <= a[1] or a[4] + gap <= b[2] or b[4] + gap <= a[2]
end

local checked = 0
-- Landscape phones: iPhone 14, Studio's emulator in Selim's screenshot, iPhone 8, small Android.
-- Playtest 2026-11-18 (Selim on a PC got the phone layout): phones have touch and no keyboard;
-- PCs have a keyboard and always get the PC layout, even in a small window.
local uis = h.services.UserInputService
local cases = {
	{ rb.Vector2.new(844, 390), true }, { rb.Vector2.new(750, 381), true }, { rb.Vector2.new(667, 375), true },
	{ rb.Vector2.new(640, 360), true }, { rb.Vector2.new(1440, 900), false },
	{ rb.Vector2.new(1100, 620), false }, { rb.Vector2.new(1280, 640), false },
}
for _, case in cases do
	local size, touch = case[1], case[2]
	uis.TouchEnabled, uis.KeyboardEnabled = touch, not touch
	h.setViewport(size)
	h.ws.CurrentCamera.ViewportSize = size
	for _, gui in pg:GetChildren() do gui:GetPropertyChangedSignal('AbsoluteSize'):Fire() end
	h.services.RunService.Heartbeat:Fire(0.01)
	local short = touch and size.Y < cfg.PopupArt.ShortHeight
	if not touch then
		-- a PC window: the PC sizes, never the phone ones
		assert(scaleOf(pg.ShopGui.SeedShopButton) == 1, 'PC window ' .. tostring(size) .. ' shrinks the menu tiles like a phone')
		assert(scaleOf(pg.HudGui.Stats) == 1 or pg.HudGui.Stats.Size.X.Offset * scaleOf(pg.HudGui.Stats) >= size.X - 2 * H.Margin - 1, 'PC window ' .. tostring(size) .. ' shrinks the money lines like a phone')
		assert(pg.HudGui.Stats.Size.Y.Offset == 154, 'PC window ' .. tostring(size) .. ' uses the one-row phone money lines')
	end
	local taps = {
		rect(pg.ShopGui.SeedShopButton, size), rect(pg.ProgressGui.IndexButton, size),
		rect(pg.CritterGui.AnimalsButton, size), rect(pg.StoreGui.StoreButton, size),
		rect(pg.SoundSettingsGui.SoundToggle, size), rect(pg.SoundSettingsGui.ShakeToggle, size),
	}
	if pg:FindFirstChild('ValleyTour') then
		-- Selim (2026-11-18): no TOUR button and no tour on phones; on a PC it stays
		local tour = pg.ValleyTour:FindFirstChildOfClass('TextButton')
		if short then
			assert(not pg.ValleyTour.Enabled, 'TOUR is hidden on a phone at ' .. tostring(size))
			h.setClock(1000 + size.X); tour.Activated:Fire()
			assert(tour.Label.Text == 'TOUR', 'TOUR does nothing on a phone at ' .. tostring(size))
		else
			assert(pg.ValleyTour.Enabled, 'TOUR still shows on a PC')
			local r = rect(tour, size); r.name = 'TOUR'
			table.insert(taps, r)
		end
	end
	local pieces = table.clone(taps)
	table.insert(pieces, statsRect(size))
	-- the "3 LUCKY THROWS!" card that pops up top right when you walk off the throw strip
	-- (same sizing as LuckOffers.client.lua fit(); it must not cover any button)
	local L = cfg.ShopLook
	local kc = math.min(math.clamp(size.Y / L.PopupFitHeight, L.PopupMinScale, 1), (size.X - 16) / L.PopupWidth)
	local right = math.max(8, math.min(L.PopupRight, size.X - L.PopupWidth * kc - 8))
	table.insert(pieces, { size.X - right - L.PopupWidth * kc, L.PopupTop, size.X - right, L.PopupTop + L.PopupHeight * kc, name = 'Leave luck card' })
	if short then
		local eq = rect(pg.HudGui.EquippedPlant, size); eq.name = 'Equipped line'
		table.insert(pieces, eq)
	end
	for _, r in taps do
		assert(r[3] - r[1] >= 44 - 0.01 and r[4] - r[2] >= 44 - 0.01, r.name .. ' is under 44 px at ' .. tostring(size))
	end
	for i = 1, #pieces do
		local a = pieces[i]
		assert(a[1] >= 0 and a[2] >= 0 and a[3] <= size.X and a[4] <= size.Y, a.name .. ' leaves the screen at ' .. tostring(size))
		for j = i + 1, #pieces do
			local b = pieces[j]
			assert(apart(a, b, 6), a.name .. ' and ' .. b.name .. ' overlap or touch at ' .. tostring(size))
			checked += 1
		end
		if short then
			-- Roblox's own phone controls (small-screen sizes, measured in Studio's emulator):
			-- thumbstick bottom-left, jump button bottom-right, Roblox menu buttons top-left.
			local thumb = { 0, size.Y - 95, 135, size.Y }
			local jump = { size.X - 100, size.Y - 95, size.X, size.Y }
			local topbar = { 0, 0, 200, 60 }
			assert(apart(a, thumb, 0), a.name .. ' covers the thumbstick at ' .. tostring(size))
			assert(apart(a, jump, 0), a.name .. ' covers the jump button at ' .. tostring(size))
			assert(apart(a, topbar, 0), a.name .. " covers Roblox's menu buttons at " .. tostring(size))
		end
	end
end
assert(checked > 100)
uis.TouchEnabled, uis.KeyboardEnabled = nil, nil
print('PASS phone HUD: one UIScale per tile, no overlaps, thumbstick/jump/top bar clear, taps >= 44 px at 4 phone sizes; PC layout on 3 PC windows (' .. checked .. ' pairs)')
