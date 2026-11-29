-- S10 checks outside Studio (Lune): the sound cues in Config.Sounds, SoundCues
-- (playing, cooldowns, mute, timing, which server message plays which cue) and
-- SoundServer's saved on/off setting. Also the popup wording fixes.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s10_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok   " else "  FAIL ") .. msg)
	if not ok then
		failures += 1
	end
end

local baseEnv = { Instance = Instance, CFrame = CFrame, Vector3 = Vector3, Color3 = Color3, Enum = roblox.Enum }
local function loadWith(path: string, env: any): any
	return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = _G }) })()
end
local Config = loadWith("src/ReplicatedStorage/Config.lua", table.clone(baseEnv))
local GM = loadWith("src/ReplicatedStorage/GameMath.lua", table.clone(baseEnv))
local SC = loadWith("src/ReplicatedStorage/SoundCues.lua", table.clone(baseEnv))
local SPR = loadWith("src/ReplicatedStorage/SoundSprites.lua", table.clone(baseEnv))
local S = Config.Sounds
local T = GM.growthTimes(Config)

----------------------------------------------------------------------
print("Config.Sounds:")
local allOk, allSilent = true, true
for name, cue in S.Cues do
	if typeof(cue.Volume) ~= "number" or typeof(cue.Cooldown) ~= "number" or cue.Id == nil then
		allOk = false
		print("    bad cue " .. name)
	end
	if cue.Id ~= 0 then
		allSilent = false
	end
end
check(allOk, "every cue has Id, Volume and Cooldown")
check(not allSilent, "S10 audio palette is configured")
local rarityOk = true
for _, r in Config.Rarities do
	local cue = S.RarityCue[r.Id]
	if not (cue and S.Cues[cue]) then
		rarityOk = false
		print("    no card cue for " .. r.Id)
	end
end
check(rarityOk, "every rarity has a card cue")

print("Sound sheets (sound pass 2026-11-18):")
local sliceOk = true
local function wantSlice(what, entry)
	if typeof(entry) ~= "table" or typeof(entry.Slice) ~= "string" then
		sliceOk = false
		print("    no Slice for " .. what)
		return
	end
	local sl = SPR[entry.Slice]
	if not sl or typeof(sl.From) ~= "number" or typeof(sl.To) ~= "number" or sl.To <= sl.From or S.Sheets[sl.Sheet] == nil then
		sliceOk = false
		print("    " .. what .. " names a missing or bad slice " .. tostring(entry.Slice))
	end
end
for name, cue in S.Cues do
	wantSlice(name, cue)
end
wantSlice("Music.Hub", S.Music.Hub)
wantSlice("Music.Hype", S.Music.Hype)
wantSlice("Ambient", S.Ambient)
wantSlice("Waterfall", S.Waterfall)
for id, entry in S.WeatherLoops do
	wantSlice("WeatherLoops." .. id, entry)
end
check(sliceOk, "every cue, music track and loop points at a real part of a sound sheet")
local cueRefsOk = true
for _, map in { S.RarityCue, S.MutationCue } do
	for k, cue in map do
		if not S.Cues[cue] then
			cueRefsOk = false
			print("    " .. k .. " -> missing cue " .. cue)
		end
	end
end
for _, rule in S.NoticeCue do
	if not S.Cues[rule.Cue] then
		cueRefsOk = false
		print("    notice rule -> missing cue " .. rule.Cue)
	end
end
check(cueRefsOk, "rarity, mutation and notice rules only name cues that exist")
check(S.Cues.Open ~= nil and S.Cues.Close ~= nil and #S.MenuAttributes >= 4, "menus have Open / Close cues")
local hubSl, hypeSl = SPR[S.Music.Hub.Slice], SPR[S.Music.Hype.Slice]
check(hubSl.Sheet == "HubMusic" and hubSl.From == 0 and hypeSl.Sheet == "HypeMusic" and hypeSl.From == 0, "each music track is its own file, looped from the start")
local fakeCfg = { Sounds = { Sheets = { Sfx = 0 }, Cues = { A = { Slice = "aim_start", Id = 77, Speed = 2 } } } }
local id0 = SC.source(fakeCfg, SPR, fakeCfg.Sounds.Cues.A)
check(id0 == "rbxassetid://77", "sheet not uploaded yet (id 0): the cue's own Id plays instead")
fakeCfg.Sounds.Sheets.Sfx = 999
local id1, from1, to1 = SC.source(fakeCfg, SPR, fakeCfg.Sounds.Cues.A)
check(id1 == "rbxassetid://999" and from1 == SPR.aim_start.From and to1 == SPR.aim_start.To, "sheet uploaded: the cue plays just its part of the sheet")
check(math.abs(SC.length(fakeCfg, SPR, "A") - (SPR.aim_start.To - SPR.aim_start.From) / 2) < 1e-9 and SC.length(fakeCfg, SPR, "Nope") == 0, "a cue's length follows its slice and Speed")
check(SC.source(fakeCfg, SPR, { Slice = "nope", Id = 0 }) == nil and SC.source(fakeCfg, SPR, nil) == nil, "a missing slice with no Id is silent")
check(SC.blipSpeed(Config, 0) == S.Blip.SpeedFrom and SC.blipSpeed(Config, 1) == S.Blip.SpeedTo and SC.blipSpeed(Config, 5) == S.Blip.SpeedTo
	and SC.blipSpeed(Config, 0 / 0) == S.Blip.SpeedFrom and SC.blipSpeed(Config, 0.5) > S.Blip.SpeedFrom, "distance ticks rise in pitch with distance (clamped)")

----------------------------------------------------------------------
print("Asset ids:")
check(SC.assetId(0) == nil and SC.assetId("") == nil and SC.assetId(-5) == nil and SC.assetId(1.5) == nil, "0, empty, negative, fractions are silent")
check(SC.assetId(12345) == "rbxassetid://12345", "number id")
check(SC.assetId("12345") == "rbxassetid://12345" and SC.assetId("rbxassetid://987") == "rbxassetid://987", "string ids")
check(SC.assetId("http://evil/1") == nil and SC.assetId("rbxassetid://abc") == nil, "junk strings are silent")

----------------------------------------------------------------------
print("Playing:")
local cfg = table.clone(Config)
cfg.Sounds = table.clone(S)
cfg.Sounds.Cues = table.clone(S.Cues)
cfg.Sounds.Sheets = { Sfx = 0, Loops = 0, HubMusic = 0, HypeMusic = 0 } -- these checks use each cue's own Id
for name, cue in S.Cues do
	cfg.Sounds.Cues[name] = table.clone(cue)
end
cfg.Sounds.Cues.Notice.Id = 0
cfg.Sounds.Cues.Throw.Speed = 1
cfg.Sounds.Cues.Throw.Id = 111
cfg.Sounds.Cues.SeedLand.Id = 222
cfg.Sounds.Cues.Sprout.Id = 333
local t, serverT, on = 100, 1000, true
local played, finishers, delayed = {}, {}, {}
SC.Init(cfg, {
	clock = function() return t end,
	serverNow = function() return serverT end,
	isOn = function() return on end,
	sprites = SPR,
	makeSound = function(name, id, volume, speed, finish, from, to)
		table.insert(played, { name = name, id = id, volume = volume, speed = speed, from = from, to = to })
		table.insert(finishers, finish)
		return {}
	end,
	delay = function(seconds, fn) table.insert(delayed, { at = serverT + seconds, fn = fn }) end,
})
check(SC.Play("Notice") == nil and select(2, SC.CanPlay("Notice")) == "silent", "an Id 0 cue is skipped quietly")
check(select(2, SC.CanPlay("Nope")) == "unknown" and SC.Play("Nope") == nil, "an unknown cue is skipped quietly")
SC.Play("Throw")
check(#played == 1 and played[1].id == "rbxassetid://111" and played[1].from == nil, "a cue with an Id plays (whole file while its sheet has no id)")
check(math.abs(played[1].volume - cfg.Sounds.Cues.Throw.Volume * cfg.Sounds.MasterVolume) < 1e-9, "volume = cue x master")
SC.Play("Throw")
check(#played == 1 and select(2, SC.CanPlay("Throw")) == "cooldown", "cooldown stops a repeat")
t += cfg.Sounds.Cues.Throw.Cooldown + 0.01
SC.Play("Throw", { volume = 0.5, speed = 1.2 })
check(#played == 2 and math.abs(played[2].speed - 1.2) < 1e-9, "plays again after its cooldown, with speed scaled")
on = false
t += 5
check(SC.Play("Throw") == nil and select(2, SC.CanPlay("Throw")) == "muted", "SoundOn = false: no sounds")
on = true
cfg.Sounds.Enabled = false
check(select(2, SC.CanPlay("Throw")) == "off", "Enabled = false: no sounds for anyone")
cfg.Sounds.Enabled = true
-- MaxPlaying
for name, cue in cfg.Sounds.Cues do
	cue.Id = 5
	cue.Cooldown = 0
end
played, finishers = {}, {}
local names = {}
for name in cfg.Sounds.Cues do
	table.insert(names, name)
end
for i = 1, cfg.Sounds.MaxPlaying + 3 do
	SC.Play(names[i])
end
-- two already counted from before (never finished): fewer get through
check(#played <= cfg.Sounds.MaxPlaying, "never more than MaxPlaying at once")
for _, f in finishers do
	f()
end
SC.Init(cfg, {
	clock = function() return t end,
	serverNow = function() return serverT end,
	isOn = function() return on end,
	sprites = SPR,
	makeSound = function(name, id, volume, speed, finish, from, to)
		table.insert(played, { name = name, id = id, from = from, to = to })
		table.insert(finishers, finish)
		return {}
	end,
	delay = function(seconds, fn) table.insert(delayed, { at = serverT + seconds, fn = fn }) end,
})
played, finishers = {}, {}
for i = 1, cfg.Sounds.MaxPlaying do
	SC.Play(names[i])
end
check(SC.Play(names[cfg.Sounds.MaxPlaying + 1]) == nil, "the next one is skipped while full")
finishers[1]()
check(SC.Play(names[cfg.Sounds.MaxPlaying + 1]) ~= nil, "a finished sound frees a place")
for _, f in finishers do
	f()
end

cfg.Sounds.Sheets = table.clone(S.Sheets)
cfg.Sounds.Sheets.Sfx = 4242
played = {}
t += 10
SC.Play("Sprout")
check(#played == 1 and played[1].id == "rbxassetid://4242" and played[1].from == SPR[cfg.Sounds.Cues.Sprout.Slice].From
	and played[1].to == SPR[cfg.Sounds.Cues.Sprout.Slice].To, "with the sheet uploaded a cue plays its slice of the sheet")
cfg.Sounds.Sheets.Sfx = 0
for _, f in finishers do
	f()
end

print("Timing:")
played, delayed = {}, {}
SC.PlayAt("Sprout", serverT + 2, "Reveal")
check(#played == 0 and #delayed == 1 and math.abs(delayed[1].at - (serverT + 2)) < 1e-9, "a future cue waits for its server time")
delayed[1].fn()
check(#played == 1, "and plays then")
played, delayed = {}, {}
SC.PlayAt("Bud", serverT - (cfg.Sounds.RevealLateSeconds + 0.1), "Reveal")
check(#played == 0 and #delayed == 0, "a cue that's too late is skipped")
SC.PlayAt("Wake", serverT - 0.1, "Reveal")
check(#played == 1, "a cue a little late plays now")
played, delayed = {}, {}
SC.PlayAt("Wake", serverT + 1, "Reveal")
SC.Cancel("Reveal")
delayed[1].fn()
check(#played == 0, "Cancel drops waiting cues in that group")
SC.PlayAt("Wake", serverT + 1, "Reveal")
delayed[2].fn()
check(#played == 1, "new cues after Cancel still play")

----------------------------------------------------------------------
print("Which message plays which cue:")
local ME = 42
local function cues(remote, action, data)
	local list = SC.plan(Config, GM, remote, action, data, ME)
	local byName = {}
	for _, step in list do
		if step.cue then
			byName[step.cue] = step
			if not Config.Sounds.Cues[step.cue] then
				print("    plan names a missing cue " .. step.cue)
				failures += 1
			end
		end
	end
	return byName, list
end
local function speciesOf(rarity)
	for _, p in Config.Critters do
		if p.Rarity == rarity then
			return p.Id
		end
	end
	return nil
end
local divine, common = speciesOf("Divine"), speciesOf("Common")
check(divine ~= nil and common ~= nil and GM.critter(Config, divine) ~= nil, "found a Divine and a Common plant to test with")

local c, list = cues("Game", "Caught", { source = "Throw", species = divine, stopAt = 500, luckTier = 0, isNew = false, mutation = "", weather = "" })
check(list[1].cancel == "Reveal", "a new reveal cancels the old reveal's cues first")
check(c.Sprout and math.abs(c.Sprout.at - (500 + T.sprout)) < 1e-9, "Sprout at stage 1")
check(c.Bud and math.abs(c.Bud.at - (500 + T.bud)) < 1e-9, "Bud at stage 2")
check(c.Wake and math.abs(c.Wake.at - (500 + T.wake)) < 1e-9, "Wake when the eyes open")
check(c.RevealDivine and math.abs(c.RevealDivine.at - (500 + T.card)) < 1e-9 and c.RevealDivine.group == "Reveal", "Divine plays the Divine card cue when the card pops")
check(c.Lucky == nil and c.NewPlant == nil and c.Mutation == nil, "no sting for a plain result")
c = cues("Game", "Caught", { source = "Throw", species = common, stopAt = 500 })
check(c.RevealCommon ~= nil, "Common plays the Common card cue")
c = cues("Game", "Caught", { source = "Throw", species = common, stopAt = 500, luckTier = 2, isNew = true, mutation = "Golden" })
check(c.Lucky ~= nil and c.NewPlant == nil and c.Mutation == nil, "luck label wins: only one sting")
c = cues("Game", "Caught", { source = "Throw", species = common, stopAt = 500, isNew = true, mutation = "Golden" })
check(c.NewPlant ~= nil and c.Mutation == nil, "then a new plant")
c = cues("Game", "Caught", { source = "Throw", species = common, stopAt = 500, weather = "Wet" })
check(c.Mutation ~= nil and c.Mutation.at > 500 + T.card, "then a mutation, just after the card")
c, list = cues("Game", "Caught", { source = "Extra", species = common, stopAt = 500 })
check(c.ExtraPlant ~= nil and c.Sprout == nil and list[1].cancel == nil, "+1 Seed plant: one cue, and it doesn't cancel the main reveal")
c = cues("Game", "Caught", { source = "Pack", species = common, stopAt = 500 })
check(c.PackOpen ~= nil and c.Sprout == nil, "Seed Pack: pack cue only")
c = cues("Game", "Caught", "junk")
check(next(c) == nil, "junk data plays nothing")

c = cues("Launch", "Shot", { userId = ME, releaseAt = 10, flyAt = 10.4, perfect = true })
check(c.Throw and c.Throw.at == 10 and c.PerfectThrow and c.SeedWhoosh and c.SeedWhoosh.at == 10.4, "your throw: Throw + PERFECT + whoosh, on time")
c = cues("Launch", "Shot", { userId = 7, releaseAt = 10, flyAt = 10.4 })
check(next(c) == nil, "someone else's throw is silent for you")
c = cues("Launch", "Landed", { userId = ME, touchAt = 20, newZone = true, newBest = true })
check(c.SeedLand and c.SeedLand.at == 20 and c.NewZone and c.NewBest == nil, "landing: thud + NEW ZONE (not both stings)")
c = cues("Launch", "Landed", { userId = ME, touchAt = 20, skipped = true, newBest = true })
check(c.SeedLand and c.SeedLand.at == nil and c.NewBest, "skipped flight: thud right away + new best")
c = cues("Game", "Announce", { userId = ME, rarity = "Divine" })
check(next(c) == nil, "your own server message doesn't spoil your reveal")
c = cues("Game", "Announce", { userId = 7, rarity = "Divine" })
check(c.Announce ~= nil, "someone else's server message plays")
check(next((cues("Game", "Boosted", { boost = 1 }))) == nil and cues("Game", "Boosted", { boost = 2 }).BubblePop ~= nil, "2x bubble pop only when the boost starts")
local simple = { Delivered = "Delivered", Placed = "Planted", Sold = "Sold", Offline = "WelcomeBack", BallBought = "SeedBought",
	SeedEquipped = "SeedEquipped", SeedTooExpensive = "NotEnoughMoney", StationUpgraded = "TrainerUpgraded", Rep = "TrainRep",
	LevelUp = "LevelUp", Bubble = "BubbleAppear", TrainingStopped = "TrainingStop", QuestDone = "QuestDone",
	WeatherStart = "WeatherStart", WeatherEnd = "WeatherEnd", ServerBoost = "ServerBoost", Purchased = "Purchased", Notice = "Notice", ZoneDiscovered = "CoinShower" }
local simpleOk = true
for action, cue in simple do
	if not cues("Game", action, {})[cue] then
		simpleOk = false
		print("    " .. action .. " didn't play " .. cue)
	end
end
check(simpleOk, "every other server message plays its cue")
check(cues("Launch", "AimStarted", {}).AimStart and cues("Launch", "Ready", nil).Ready, "aim and ready cues")

print("The reveal, TFFA style (sound pass):")
local R = S.Reveal
local function lenOf(name) return SC.length(Config, SPR, name) end
local function revealCues(drama, extra)
	local d = { source = "Throw", species = common, stopAt = 500, drama = drama }
	for k, v in extra or {} do d[k] = v end
	local byName = {}
	for _, step in SC.plan(Config, GM, "Game", "Caught", d, ME, lenOf) do
		if step.cue then byName[step.cue] = step end
	end
	return byName, GM.growthTimes(Config, drama)
end
local rc, T0 = revealCues(0)
check(rc.GrowRiser == nil and rc.RevealBoom and math.abs(rc.RevealBoom.at - (500 + T0.wake)) < 1e-9, "an ordinary reveal: no build-up, the boom lands as it wakes")
local T3
rc, T3 = revealCues(3)
check(T3.card > T0.card, "a bigger result has a longer reveal (drama)")
check(rc.GrowRiser ~= nil and math.abs(rc.GrowRiser.at + lenOf("GrowRiser") + R.RiserGap - (500 + T3.wake)) < 1e-6 and rc.GrowRiser.group == "Reveal",
	"a big reveal: the build-up ends RiserGap seconds before the boom (a beat of silence)")
check(rc.RevealCommon and math.abs(rc.RevealCommon.at - (500 + T3.card)) < 1e-9, "the card cue follows the longer reveal's clock")
rc = revealCues(0, { mutation = "Golden" })
check(rc.MutationGold ~= nil and rc.Mutation == nil and math.abs(rc.MutationGold.at - (500 + T0.card + R.StingDelay)) < 1e-9, "a Golden plant gets the gold sting, StingDelay after the card")
rc = revealCues(0, { mutation = "Rainbow" })
check(rc.MutationRainbow ~= nil, "a Rainbow plant gets the rainbow sting")
rc = revealCues(0, { zoneComplete = 1 })
check(rc.ZoneComplete and math.abs(rc.ZoneComplete.at - (500 + T0.card + R.ZoneCompleteDelay)) < 1e-9, "finishing a zone's plants plays its fanfare after the card")
check(cues("Game", "Rep", { crit = true }).TrainCrit and cues("Game", "Rep", { crit = false }).TrainRep, "a critical rep sounds different")
check(cues("Game", "LevelUp", { milestone = true }).MilestoneLevel and cues("Game", "LevelUp", { milestone = false }).LevelUp, "milestone levels get the big fanfare")
check(cues("Game", "Notice", "Not enough money!").NotEnoughMoney and cues("Game", "Notice", "Garden expanded!").GardenExpand
	and cues("Game", "Notice", "Hands full! Put your plant away to train.").Denied and cues("Game", "Notice", "Hello").Notice, "popups: a 'no' sound for the ones that mean no")
local bm = cues("Game", "Beam", { userId = ME, startAt = 77 })
local bo = cues("Game", "Beam", { userId = 7, startAt = 77 })
check(bm.SkyBeam and bm.SkyBeam.at == 77 and bm.SkyBeam.group == "Reveal" and bo.SkyBeam and bo.SkyBeam.group == nil, "sky beams: on time, yours belongs to your reveal")
check(cues("Game", "LuckyAura", { startAt = 9 }).LuckyAura.at == 9, "lucky aura on time")
check(cues("Launch", "FastForward", { userId = ME }).FastForward and next((cues("Launch", "FastForward", { userId = 7 }))) == nil, "speed-up whoosh only for your own seed")

print("Music (sound pass):")
local function mus(current, remote, action, data)
	return SC.musicNext(Config, GM, current, remote, action, data, ME)
end
check(mus("Hub", "Launch", "AimStarted", {}).state == "Hype", "the meter shows: hype music")
local q = mus("Hype", "Launch", "Landed", { userId = ME, touchAt = 33 })
check(q.state == "Quiet" and q.at == 33, "your seed lands: the music cuts right on the touchdown")
check(mus("Hype", "Launch", "Landed", { userId = 7, touchAt = 33 }) == nil, "someone else's landing doesn't touch your music")
check(mus("Hype", "Launch", "Landed", { userId = ME, touchAt = 33, skipped = true }).at == nil, "a skipped flight cuts now")
local back = mus("Quiet", "Game", "Caught", { source = "Throw", stopAt = 500, drama = 2 })
check(back.state == "Hub" and math.abs(back.at - (500 + GM.growthTimes(Config, 2).walkEnd)) < 1e-9, "calm music comes back as the reveal ends")
check(mus("Quiet", "Game", "Caught", { source = "Pack", stopAt = 500 }) == nil, "a Seed Pack doesn't change the music")
check(mus("Hype", "ThrowState", "ThrowState", "Idle").state == "Hub" and mus("Hub", "ThrowState", "ThrowState", "Idle") == nil
	and mus("Hype", "ThrowState", "ThrowState", "Thrown") == nil, "stepping off the pad without throwing: back to calm")
check(mus("Quiet", "Game", "Delivered", {}).state == "Hub" and mus("Hub", "Game", "Delivered", {}) == nil, "reveal skipped (plant delivered): calm music")
check(mus("Quiet", "Launch", "Ready", nil).state == "Hub" and mus("Hype", "Launch", "Ready", nil) == nil, "ready to throw again: calm music (backstop)")
local M = S.Music
check(M.HypeCut <= 0.1 and M.HubFadeIn >= 1 and M.Hub.Volume < M.Hype.Volume and M.QuietMaxSeconds > 0, "hard cut, slow calm fade-in, hype louder than the hub")

----------------------------------------------------------------------
print("SoundServer (saved on/off):")
local SoundServer = loadWith("src/ServerScriptService/SoundServer.lua", table.clone(baseEnv))
local profiles = {}
local readyFns = {}
local fakeData = {
	Get = function(p) return profiles[p] end,
	OnReady = function(fn) table.insert(readyFns, fn) end,
}
local handlers = {}
local fakeRemote = { OnServerEvent = { Connect = function(_, fn) table.insert(handlers, fn) end } }
SoundServer.Start(fakeRemote, fakeData)
local p = Instance.new("Folder") -- stands in for the Player (attributes)
profiles[p] = {}
readyFns[1](p, profiles[p])
check(p:GetAttribute("SoundOn") == true, "old saves (no setting) start with sounds on")
for _, h in handlers do h(p, "SetSound", false) end
check(profiles[p].SoundOn == false and p:GetAttribute("SoundOn") == false, "SetSound false: saved and attribute off")
for _, h in handlers do h(p, "SetSound", "yes") end
check(profiles[p].SoundOn == false, "junk values are ignored")
for _, h in handlers do h(p, "SetSound", true) end
check(profiles[p].SoundOn == true and p:GetAttribute("SoundOn") == true, "SetSound true turns them back on")
local p2 = Instance.new("Folder")
profiles[p2] = { SoundOn = false }
readyFns[1](p2, profiles[p2])
check(p2:GetAttribute("SoundOn") == false, "a saved 'off' is kept on rejoin")
check(SoundServer.Set(Instance.new("Folder"), true) == false, "a player whose save hasn't loaded is ignored")

----------------------------------------------------------------------
print("Popup wording and new messages:")
local server = ""
for _, f in fs.readDir("src/ServerScriptService") do
	server ..= fs.readFile("src/ServerScriptService/" .. f)
end
local stale = false
for line in string.gmatch(server, "[^\n]+") do
	if line:find('"Notice"', 1, true) and (line:lower():find("planter box") or line:lower():find("critter") or line:lower():find(" pen")) then
		stale = true
		print("    " .. line:gsub("^%s+", ""))
	end
end
check(not stale, "no popup says planter boxes, critter or pen any more")
local critterSrc = fs.readFile("src/ServerScriptService/CritterServer.lua")
check(critterSrc:find('FireClient(player, "Sold", { id = r.i, species = r.s, amount = amount })', 1, true) ~= nil, "selling tells the owner \"Sold\" with the amount")
local mainSrc = fs.readFile("src/ServerScriptService/Main.server.lua")
check(mainSrc:find("SoundServer.Start(gameRemote, PlayerData)", 1, true) ~= nil, "Main starts SoundServer")
check(fs.isFile("src/StarterPlayerScripts/SoundClient.client.lua"), "SoundClient is in StarterPlayerScripts")
local scSrc = fs.readFile("src/StarterPlayerScripts/SoundClient.client.lua")
check(scSrc:find("SoundCues.musicNext", 1, true) ~= nil and scSrc:find("HomeArrival", 1, true) ~= nil and scSrc:find("WeatherLoops", 1, true) ~= nil
	and scSrc:find("MenuAttributes", 1, true) ~= nil and scSrc:find("SyncAmbient", 1, true) == nil, "SoundClient runs music, home, weather loops and menu sounds")
local lcSrc = fs.readFile("src/StarterPlayerScripts/LaunchClient.client.lua")
check(lcSrc:find('SoundCues.Play, "ZoneCross"', 1, true) ~= nil and lcSrc:find('SoundCues.Play, "DistanceBlip"', 1, true) ~= nil, "the flight plays zone gate and distance ticks")
local wcSrc = fs.readFile("src/StarterPlayerScripts/WeatherClient.client.lua")
local wsSrc = fs.readFile("src/ReplicatedStorage/WeatherScene.lua")
check(wcSrc:find('"Thunder"', 1, true) ~= nil and wcSrc:find('"Meteor"', 1, true) ~= nil and wsSrc:find("onBolt", 1, true) ~= nil and wsSrc:find("onMeteor", 1, true) ~= nil, "thunder after each bolt, a whoosh per shooting star")
check(fs.readFile("src/StarterPlayerScripts/CritterUi.client.lua"):find('SetAttribute("PlantsOpen", on)', 1, true) ~= nil, "My Plants tells SoundClient when it opens")
for _, attr in S.MenuAttributes do
	local found = false
	for _, f in fs.readDir("src/StarterPlayerScripts") do
		local src = fs.readFile("src/StarterPlayerScripts/" .. f)
		if src:find('SetAttribute("' .. attr .. '"', 1, true) then found = true end
	end
	check(found, "a screen sets " .. attr)
end

----------------------------------------------------------------------
print("Training while holding a plant (Selim, 2026-11-16):")
local function trainingRun(allow: boolean)
	local tcfg = table.clone(Config)
	tcfg.Training = table.clone(Config.Training)
	tcfg.Training.AllowWhileHolding = allow
	local clockT = 1000
	local loop: thread? = nil
	local env = table.clone(baseEnv)
	env.Random = roblox.Random or { new = function() return { NextNumber = function(_, a, b) return (a + b) / 2 end, NextInteger = function(_, a) return a end } end }
	env.game = { GetService = function(_, name)
		if name == "Players" then
			return { PlayerRemoving = { Connect = function() end } }
		end
		return { GetServerTimeNow = function() return clockT end }
	end }
	env.task = {
		spawn = function(fn) loop = coroutine.create(fn) end,
		wait = function() coroutine.yield() end,
	}
	env.warn = function(msg) print("    warn: " .. tostring(msg)) failures += 1 end
	local TS = loadWith("src/ServerScriptService/TrainingServer.lua", env)
	local plot = Instance.new("Model")
	local station = Instance.new("Model")
	station.Name = "CrankStation"
	station:SetAttribute("StationIndex", 1)
	station.Parent = plot
	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Position = Vector3.new(0, 0, 0)
	platform.Parent = station
	local pl = Instance.new("Folder")
	pl.Parent = Instance.new("Folder")
	local char = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Position = Vector3.new(0, 3, 0) -- standing on the trainer
	root.Parent = char
	pl:SetAttribute("Carrying", "sunflower") -- holding a plant
	local prof = { CrankLevel = 1, CrankXp = 0, Station = 1 }
	local sent = {}
	local ready
	TS.SetProgress({ Note = function() end })
	TS.Start(tcfg, GM, {
		FireClient = function(_, _, action, data) table.insert(sent, { action = action, data = data }) end,
		OnServerEvent = { Connect = function() end },
	}, { Get = function() return prof end, OnReady = function(fn) ready = fn end },
		{ Get = function() return plot end })
	-- the module reads player.Character: give the stand-in one
	local proxy = setmetatable({}, { __index = function(_, k)
		if k == "Character" then return char end
		local v = (pl :: any)[k]
		if type(v) == "function" then return function(_, ...) return v(pl, ...) end end
		return v
	end })
	ready(proxy, prof)
	for _ = 1, 40 do -- 4 seconds of server ticks
		clockT += 0.1
		coroutine.resume(loop :: thread)
	end
	local reps, notices = 0, {}
	for _, m in sent do
		if m.action == "Rep" then reps += 1 end
		if m.action == "Notice" then table.insert(notices, m.data) end
	end
	return pl:GetAttribute("Training") == true, reps, notices
end
check(Config.Training.AllowWhileHolding == true, "Config.Training.AllowWhileHolding is on")
local trainingOn, reps, notices = trainingRun(true)
check(trainingOn and reps > 0 and #notices == 0, ("holding a plant on the trainer: trains (%d reps), no popup"):format(reps))
trainingOn, reps, notices = trainingRun(false)
check(not trainingOn and reps == 0 and #notices == 1 and notices[1] == "Hands full! Put your plant away to train.", "AllowWhileHolding = false: the old rule, one 'Hands full!' popup")

----------------------------------------------------------------------
print("Last-second PERFECT (Selim, 2026-11-16):")
local LM = loadWith("src/ReplicatedStorage/LaunchMath.lua", table.clone(baseEnv))
local L = Config.Launch
local cycle = L.MeterCycleSeconds
local peak = cycle / 2 -- the marker reaches the top here
check(L.Perfect.To == 1 and L.MeterValueMax == 20, "Perfect ends at the very top; the meter counts to +20")
local function perfectAt(elapsed)
	local _, p = LM.zoneAt(L, LM.markerAt(L, elapsed))
	return p
end
check(perfectAt(peak), "released right at the top: PERFECT")
local half = (1 - L.Perfect.From) * cycle / 2 -- seconds from the window's edge to the top
check(perfectAt(peak - half + 0.002) and perfectAt(peak + half - 0.002), "the last moments up, and the first moments down from the top: PERFECT")
check(not perfectAt(peak - half - 0.005) and not perfectAt(peak + half + 0.005), "just outside the window: not PERFECT")
local z = LM.zoneAt(L, 0.80)
local zOld, pOld = LM.zoneAt(L, 0.89) -- the middle of the old Perfect band
check(z.Name == "Green" and zOld.Name == "Green" and not pOld, "an early green hit (even the old sweet spot) is GREAT!, not PERFECT")
local _, pEdge = LM.zoneAt(L, L.Perfect.From)
local _, pUnder = LM.zoneAt(L, L.Perfect.From - 0.001)
check(pEdge and not pUnder, "exact boundary: From counts, just under doesn't")
-- playtest 2026-11-18 (Selim: "too easy to get a perfect +20, in TFFA it's harder"): 0.126 s -> 0.072 s
check(math.abs(2 * half - 0.072) < 0.01, ("window is %.3f s per pass (S10's was 0.126 s, the first one 0.144 s)"):format(2 * half))
-- the shown number and the accepted result agree everywhere
local agree, rising, lastV = true, true, -1
for i = 0, 2000 do
	local e = i / 2000 * cycle
	local pos = LM.markerAt(L, e)
	local v = LM.meterValue(L, pos)
	local _, p = LM.zoneAt(L, pos)
	if (v == L.MeterValueMax) ~= p or v < 0 or v > L.MeterValueMax or v ~= math.floor(v) then
		agree = false
	end
	if e <= peak then
		if v < lastV then rising = false end
		lastV = v
	end
end
check(agree, "+20 shows exactly when the throw is PERFECT (2,001 samples over a full cycle)")
check(rising and LM.meterValue(L, 0) == 0 and LM.meterValue(L, L.Perfect.From - 0.001) == 19, "the number climbs from +0 to +19 on the way up, then +20 at the top")
local launchSrc = fs.readFile("src/ServerScriptService/LaunchServer.lua")
check(launchSrc:find("meterValue = LaunchMath.meterValue(L, marker)", 1, true) ~= nil, "the server sends the accepted meterValue with each throw")
check(launchSrc:find("marker = (L.Perfect.From + L.Perfect.To) / 2", 1, true) ~= nil and LM.meterValue(L, (L.Perfect.From + L.Perfect.To) / 2) == 20, "a new player's free PERFECTs show +20 too")

print(if failures == 0 then "\nAll S10 checks passed." else ("\n" .. failures .. " S10 check(s) FAILED."))
if failures > 0 then
	error("S10 checks failed")
end
