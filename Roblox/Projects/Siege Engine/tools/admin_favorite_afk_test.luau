-- 2026-11-19 (Selim):
--   1. An admin panel, an OWNER sign above the owner's head, and gifting plants.
--   2. "+1 Seed only reveals one plant": the bonus plant gets its own card after the reveal.
--   3. A favorite popup 5 minutes in: free 25x LUCK on the next throw.
--   4. Training is idle: AFK trainers are never stopped or disconnected.
-- Usage (from "Projects/Siege Engine"): lune run tools/admin_favorite_afk_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local env = setmetatable({ Vector3 = roblox.Vector3, Color3 = roblox.Color3, CFrame = roblox.CFrame }, { __index = _G })
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Config = load("src/ReplicatedStorage/Config.lua")
local GM = load("src/ReplicatedStorage/GameMath.lua")
local function src(path: string): string
	return (string.gsub(fs.readFile(path), string.char(13), "")) -- (the files use Windows line endings)
end

local failures = 0
local function check(ok: boolean, what: string)
	print((if ok then "  ok   " else "  FAIL ") .. what)
	if not ok then
		failures += 1
	end
end
local function has(text: string, needle: string): boolean
	return string.find(text, needle, 1, true) ~= nil
end

----------------------------------------------------------------------
print("1. Admins, the owner and gifts:")
local A = Config.Admin
check(A ~= nil and A.Enabled == true, "Config.Admin is on")
check(GM.isOwner(Config, 111, "User", 111, nil), "the game's creator is the owner")
check(not GM.isOwner(Config, 222, "User", 111, nil), "another player is not the owner")
check(GM.isOwner(Config, 222, "Group", 9, 255), "a group game: the group's owner (rank 255) is the owner")
check(not GM.isOwner(Config, 222, "Group", 9, 254), "a group game: rank 254 is not the owner")
check(not GM.isOwner(Config, 0, "User", 0, nil), "no creator (unpublished): nobody is the owner")
check(GM.isAdmin(Config, 111, true, false), "the owner is an admin")
check(not GM.isAdmin(Config, 222, false, false), "a normal player in the real game is NOT an admin")
check(GM.isAdmin(Config, 222, false, true) == (A.StudioAdmin == true), "Studio test players follow Config.Admin.StudioAdmin")
local saved = A.UserIds
A.UserIds = { 222 }
check(GM.isAdmin(Config, 222, false, false), "a user id in Config.Admin.UserIds is an admin")
A.UserIds = saved
A.Enabled = false
check(not GM.isAdmin(Config, 111, true, true), "Enabled = false: no admins at all")
A.Enabled = true

local def, m, w, why = GM.giftPlant(Config, "Honeywheel", "Golden", "Wet")
check(def ~= nil and def.Id == "Honeywheel" and m and m.Id == "Golden" and w and w.Id == "Wet" and why == nil, "a valid gift: plant + mutation + weather mutation")
def = GM.giftPlant(Config, "Honeywheel", "", "")
check(def ~= nil, "a gift with no mutations")
def, _, _, why = GM.giftPlant(Config, "NotAPlant", nil, nil)
check(def == nil and why ~= nil, "an unknown plant is refused")
def = GM.giftPlant(Config, "Honeywheel", "Wet", nil)
check(def == nil, "a weather mutation in the mutation slot is refused")
def = GM.giftPlant(Config, "Honeywheel", nil, "Golden")
check(def == nil, "a normal mutation in the weather slot is refused")
def = GM.giftPlant(Config, 5, nil, nil)
check(def == nil, "a number instead of a plant id is refused")
local legacy = Config.LegacyCritters and Config.LegacyCritters[1]
if legacy then
	check(GM.giftPlant(Config, legacy.Id, nil, nil) == nil, "an old saved-only critter can't be gifted")
end
check(GM.giftCount(Config, 5) == 5, "gift count 5 = 5")
check(GM.giftCount(Config, 9999) == A.GiftMax, "gift count is capped at Config.Admin.GiftMax")
check(GM.giftCount(Config, 0) == 1 and GM.giftCount(Config, -3) == 1, "gift count is at least 1")
check(GM.giftCount(Config, 0 / 0) == 1 and GM.giftCount(Config, "7") == 1, "odd gift counts become 1")
check(GM.giftCount(Config, 2.7) == 2, "gift counts are whole numbers")
for _, n in A.GiftCounts do
	check(n >= 1 and n <= A.GiftMax, "count button x" .. n .. " is allowed by the server")
end

local server = src("src/ServerScriptService/AdminServer.lua")
local onAdmin = string.match(server, "local function onAdmin.-\nend\n") or ""
check(onAdmin ~= "", "AdminServer has its request handler")
local guard = string.find(onAdmin, "if not isAdmin(player)", 1, true)
local firstGive = string.find(onAdmin, "services.", 1, true)
check(guard ~= nil and firstGive ~= nil and guard < firstGive, "the server checks the player is an admin before giving anything")
check(has(onAdmin, "contains(A.MoneyAmounts, arg.amount)"), "money is only one of the panel's amounts")
check(has(onAdmin, "contains(A.LuckyThrowAmounts, arg.count)"), "lucky throws are only one of the panel's amounts")
check(has(onAdmin, "A.Cooldown"), "admin presses have a cooldown on the server")
check(has(server, "AlwaysOnTop = false"), "the owner sign isn't drawn through walls")
check(has(src("src/ServerScriptService/Main.server.lua"), "AdminServer.Start("), "Main starts AdminServer")
local critter = src("src/ServerScriptService/CritterServer.lua")
check(has(critter, "function CritterServer.Gift("), "CritterServer can give a chosen plant")
check(has(critter, "if opts.quiet then"), "a gift doesn't light the sky beam or the server chat line")
local adminUi = src("src/StarterPlayerScripts/AdminUi.client.lua")
check(has(adminUi, 'remote:FireServer("Admin", arg)'), "the panel sends \"Admin\" requests (the name the server listens for)")
check(has(adminUi, 'GetAttribute("IsAdmin") == true'), "only admins see the panel")
for _, op in { '"Gift"', '"Money"', '"LuckyThrows"', '"ServerLuck"', '"Weather"', '"ResetFavorite"' } do
	local sent = string.find(adminUi, "send%(%s*" .. op:gsub("%p", "%%%0")) ~= nil -- (stylua may wrap the call)
	check(sent and has(onAdmin, "op == " .. op), "panel and server agree on " .. op)
end

----------------------------------------------------------------------
print("2. +1 Seed: the second plant gets its own card")
local ui = src("src/StarterPlayerScripts/CritterUi.client.lua")
check(string.find(ui, 'if data.source == "Extra" or data.source == "Gift" then%s+queueBonus%(data%)%s+return') ~= nil, "extra and gifted plants go to the bonus card")
check(not has(ui, 'if data.source == "Extra" or data.source == "Pack" then return end'), "the extra plant is no longer skipped without a reveal")
check(has(ui, "local function showBonusCard("), "the bonus card exists")
check(Config.BonusCard and Config.BonusCard.Seconds > 0 and Config.BonusCard.Seconds <= 10, "the card closes itself (never blocks the next throw for long)")
check(has(ui, "task.delay(BC.Seconds, done)"), "the card's own timer closes it")
check(not has(src("src/StarterPlayerScripts/StoreUi.client.lua"), '"+1 plant: "'), "the old easy-to-miss +1 toast is gone")
check(has(critter, "giftFrom = opts.giftFrom"), "the server says who gave a gift")
check(has(critter, "from = opts.spot"), "the landing spot field is untouched")

----------------------------------------------------------------------
print("3. Favorite popup and the free 25x LUCK:")
local F = Config.Favorite
check(F and F.Enabled and F.ShowAfterMinutes == 5 and F.Luck == 25 and F.Throws == 1, "5 minutes in, 25x LUCK, one throw")
check(not GM.favoriteDue(Config, 4 * 60 + 59, false, nil, false), "not before 5 minutes")
check(GM.favoriteDue(Config, 5 * 60, false, nil, false), "at 5 minutes")
check(not GM.favoriteDue(Config, 99 * 60, true, nil, false), "never once claimed")
check(not GM.favoriteDue(Config, 6 * 60, false, 5 * 60, false), "closed: not again straight away")
check(GM.favoriteDue(Config, 5 * 60 + F.RemindMinutes * 60, false, 5 * 60, false), "closed: again after RemindMinutes")
if (F.StudioShowAfterSeconds or 0) > 0 then
	check(GM.favoriteDue(Config, F.StudioShowAfterSeconds, false, nil, true), "Studio: shows quickly for testing")
	check(not GM.favoriteDue(Config, F.StudioShowAfterSeconds, false, nil, false), "...but only in Studio")
end
local kind, luck = GM.nextLuckThrow(Config, 1, 1, 1)
check(kind == "Favorite" and luck == 25, "the free favorite throw is used first")
kind, luck = GM.nextLuckThrow(Config, 0, 1, 1)
check(kind == "Mega" and luck == Config.Monetization.MegaLuck, "then 500x")
kind, luck = GM.nextLuckThrow(Config, 0, 0, 2)
check(kind == "Lucky" and luck == Config.Monetization.LuckyThrowLuck, "then 100x")
kind, luck = GM.nextLuckThrow(Config, nil, nil, nil)
check(kind == nil and luck == 0, "nothing saved: no luck throw")
local money = src("src/ServerScriptService/MonetizationServer.lua")
check(has(money, 'elseif action == "Favorited" then'), "the server listens for \"Favorited\"")
check(has(src("src/StarterPlayerScripts/FavoriteOffer.client.lua"), 'remote:FireServer("Favorited")'), "the popup sends \"Favorited\"")
local fav = string.match(money, "local function onFavorited.-\nend\n") or ""
check(has(fav, "profile.FavoriteRewarded then") and has(fav, "profile.FavoriteRewarded = true"), "the reward is given once ever")
check(has(money, "GameMath.nextLuckThrow("), "throws use the free favorite luck")

----------------------------------------------------------------------
print("4. Idle training:")
local T = Config.Training
check(T.AfkMinutes == 0, "training never stops for being away")
check(not GM.trainingAfkStop(Config, 10 * 3600), "10 hours away: still training")
T.AfkMinutes = 15
check(GM.trainingAfkStop(Config, 16 * 60) and not GM.trainingAfkStop(Config, 14 * 60), "AfkMinutes = 15 still works if turned back on")
T.AfkMinutes = 0
check(T.AntiIdle == true and T.RejoinIdleMinutes < 20, "AFK trainers move servers before Roblox's 20 minute kick")
check(not GM.afkRejoinDue(Config, 16 * 60, true), "16 minutes idle: not yet")
check(GM.afkRejoinDue(Config, 18 * 60, true), "18 minutes idle while training: move")
check(not GM.afkRejoinDue(Config, 18 * 60, false), "idle but not training: never moved")
check(not GM.afkRejoinDue(Config, "lots", true), "an odd idle time is ignored")
-- Roblox's Player.Idled comes about every 2 minutes; one must land before 20
local firstDue = nil
for minutes = 2, 20, 2 do
	if GM.afkRejoinDue(Config, minutes * 60, true) then
		firstDue = minutes
		break
	end
end
check(firstDue ~= nil and firstDue < 20, "with Idled every 2 minutes the move happens at " .. tostring(firstDue) .. " min (< 20)")
local training = src("src/ServerScriptService/TrainingServer.lua")
check(has(training, "GameMath.trainingAfkStop(Config, t - state.lastActive)"), "the server uses the AFK rule")
check(has(training, 'elseif action == "AfkRejoin" then'), "the server listens for \"AfkRejoin\"")
check(has(training, "Data.SaveNow(player)"), "saved before moving servers")
check(has(src("src/StarterPlayerScripts/TrainingUi.client.lua"), 'gameRemote:FireServer("AfkRejoin", idle)'), "the phone sends \"AfkRejoin\" with the idle time")

print(if failures == 0 then "\nAll checks passed" else ("\n" .. failures .. " FAILED"))
if failures > 0 then
	error("admin/favorite/afk test failed")
end
