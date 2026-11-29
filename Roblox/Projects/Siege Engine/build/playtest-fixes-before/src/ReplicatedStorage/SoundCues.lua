--!strict
-- SoundCues (S10, sound pass 2026-11-18): plays the sounds named in Config.Sounds.Cues
-- on this phone. Client only. The server never plays sounds; it only says what happened.
--
--   SoundCues.Init(Config)                  once, from SoundClient
--   SoundCues.Play("Throw")                 play a cue now (-> the Sound, or nil if skipped)
--   SoundCues.Play("Click", { volume = 0.5, speed = 1.1 })   scale volume / pitch
--   SoundCues.PlayAt("Sprout", serverTime, "Reveal")         play at a server time (Workspace:GetServerTimeNow())
--   SoundCues.Cancel("Reveal")              drop every cue still waiting in that group
--   SoundCues.CanPlay("Throw") -> ok, why   (why: "off", "muted", "unknown", "silent", "cooldown", "busy")
--   SoundCues.LoopSound(entry, parent)      a looped Sound for music / ambience (not playing yet)
--
-- Sounds come from a few packed audio files (Config.Sounds.Sheets, asset ids).
-- A cue names a Slice: where it sits in its file (SoundSprites, made by
-- tools/sound_pack.py). The phone plays just that part (Sound.PlaybackRegion).
-- A cue with no Slice (or whose file has no id yet) falls back to its Id.
--
-- A cue is skipped (never an error) when sounds are off for the game or for this
-- player (Player attribute SoundOn == false), it has nothing to play, it played
-- less than its Cooldown ago, or MaxPlaying sounds are already going.
-- Screens (menus, buttons) can require this module and call Play("Click") etc.

local SoundCues = {}

local Config: any = nil
local Sprites: any = nil
local deps: any = {}
local lastPlayed: { [string]: number } = {}
local groups: { [string]: number } = {}
local playing = 0

local function clock(): number
	return if deps.clock then deps.clock() else os.clock()
end

local function serverNow(): number
	if deps.serverNow then
		return deps.serverNow()
	end
	return game:GetService("Workspace"):GetServerTimeNow()
end

local function soundOn(): boolean
	if deps.isOn then
		return deps.isOn()
	end
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	return not (me and me:GetAttribute("SoundOn") == false)
end

-- 123 or "123" or "rbxassetid://123" -> "rbxassetid://123"; 0 / "" / junk -> nil
function SoundCues.assetId(id: any): string?
	if typeof(id) == "number" then
		if id > 0 and id == math.floor(id) then
			return "rbxassetid://" .. string.format("%d", id)
		end
		return nil
	end
	if typeof(id) == "string" then
		local digits = string.match(id, "^rbxassetid://(%d+)$") or string.match(id, "^(%d+)$")
		if digits and tonumber(digits) and (tonumber(digits) :: number) > 0 then
			return "rbxassetid://" .. digits
		end
	end
	return nil
end

-- What a cue (or loop entry) plays: soundId, then the part of the file (from, to) or nil.
-- Pure: cfg = Config, sprites = SoundSprites.
function SoundCues.source(cfg: any, sprites: any, entry: any): (string?, number?, number?)
	if typeof(entry) ~= "table" then
		return nil, nil, nil
	end
	local S = cfg and cfg.Sounds
	local slice = entry.Slice and sprites and sprites[entry.Slice]
	if slice and S and S.Sheets then
		local id = SoundCues.assetId(S.Sheets[slice.Sheet])
		if id then
			return id, slice.From, slice.To
		end
	end
	return SoundCues.assetId(entry.Id), nil, nil
end

-- seconds a cue lasts at its Speed (0 = unknown / plays the whole file)
function SoundCues.length(cfg: any, sprites: any, name: string): number
	local cue = cfg.Sounds.Cues[name]
	local slice = cue and cue.Slice and sprites and sprites[cue.Slice]
	if not slice then
		return 0
	end
	return (slice.To - slice.From) / math.max(0.05, cue.Speed or 1)
end

local function sprites(): any
	if Sprites == nil then
		local ok, mod = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("SoundSprites", 5) :: any)
		end)
		Sprites = if ok and typeof(mod) == "table" then mod else {}
	end
	return Sprites
end

-- opts (tests only): clock, serverNow, isOn, makeSound(cue, soundId, volume, speed, finish, from, to) -> sound,
-- delay(seconds, fn), sprites (the SoundSprites table)
function SoundCues.Init(config: any, opts: any?)
	Config = config
	deps = opts or {}
	Sprites = deps.sprites
	lastPlayed = {}
	groups = {}
	playing = 0
end

function SoundCues.CanPlay(name: string): (boolean, string?)
	if not Config then -- a screen played a cue before SoundClient started
		SoundCues.Init(require(game:GetService("ReplicatedStorage"):WaitForChild("Config")) :: any)
	end
	local S = Config and Config.Sounds
	if not S or S.Enabled == false then
		return false, "off"
	end
	if not soundOn() then
		return false, "muted"
	end
	local cue = S.Cues and S.Cues[name]
	if not cue then
		return false, "unknown"
	end
	if not SoundCues.source(Config, sprites(), cue) then
		return false, "silent"
	end
	local last = lastPlayed[name]
	if last and clock() - last < (cue.Cooldown or 0) then
		return false, "cooldown"
	end
	if playing >= (S.MaxPlaying or 8) then
		return false, "busy"
	end
	return true, nil
end

local function makeSound(soundId: string, volume: number, speed: number, from: number?, to: number?): Sound
	local SoundService = game:GetService("SoundService")
	local s = Instance.new("Sound")
	s.Name = "Cue"
	s.SoundId = soundId
	s.Volume = volume
	s.PlaybackSpeed = speed
	if from and to then
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(from, to)
	end
	s.Parent = SoundService
	return s
end

function SoundCues.Play(name: string, opts: any?): any
	local ok = SoundCues.CanPlay(name)
	if not ok then
		return nil
	end
	local S = Config.Sounds
	local cue = S.Cues[name]
	local soundId, from, to = SoundCues.source(Config, sprites(), cue)
	local volume = math.clamp(
		(cue.Volume or 0.5) * (S.MasterVolume or 1) * (if opts and opts.volume then opts.volume else 1),
		0,
		10
	)
	local speed = math.max(0.05, (cue.Speed or 1) * (if opts and opts.speed then opts.speed else 1))
	lastPlayed[name] = clock()
	playing += 1
	if deps.makeSound then
		return deps.makeSound(name, soundId, volume, speed, function()
			playing = math.max(0, playing - 1)
		end, from, to)
	end
	local ok2, s = pcall(makeSound, soundId :: string, volume, speed, from, to)
	if not ok2 then
		warn("SoundCues: couldn't play " .. name .. ": " .. tostring(s))
		playing = math.max(0, playing - 1)
		return nil
	end
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		playing = math.max(0, playing - 1)
		s:Destroy()
	end
	s.Ended:Connect(finish)
	-- never count a sound forever (it failed to load, or Ended never came)
	local long = if from and to then (to - from) / speed + 0.5 else 12 / speed
	task.delay(math.max(1, long), finish)
	s:Play()
	return s
end

-- Play at a server time. Late by more than RevealLateSeconds (lag, rejoin): skipped.
function SoundCues.PlayAt(name: string, at: number, group: string?, opts: any?)
	local g = group or ""
	local epoch = groups[g] or 0
	local wait = at - serverNow()
	local late = Config.Sounds.RevealLateSeconds or 0.6
	if wait < -late then
		return
	end
	local function fire()
		if (groups[g] or 0) == epoch then
			SoundCues.Play(name, opts)
		end
	end
	if wait <= 0 then
		fire()
	elseif deps.delay then
		deps.delay(wait, fire)
	else
		task.delay(wait, fire)
	end
end

function SoundCues.Cancel(group: string)
	groups[group] = (groups[group] or 0) + 1
end

-- A looped Sound for a music / ambience entry ({ Slice, Volume }), at Volume 0 and not
-- playing: the caller fades it. nil when there's nothing to play.
function SoundCues.LoopSound(entry: any, parent: Instance?): Sound?
	if not Config then
		SoundCues.Init(require(game:GetService("ReplicatedStorage"):WaitForChild("Config")) :: any)
	end
	local soundId, from, to = SoundCues.source(Config, sprites(), entry)
	if not soundId then
		return nil
	end
	local ok, s = pcall(function()
		local snd = Instance.new("Sound")
		snd.Name = "Loop"
		snd.SoundId = soundId
		snd.Looped = true
		snd.Volume = 0
		if from and to then
			snd.PlaybackRegionsEnabled = true
			snd.PlaybackRegion = NumberRange.new(from, to)
			snd.LoopRegion = NumberRange.new(from, to)
		end
		snd.Parent = parent or game:GetService("SoundService")
		return snd
	end)
	return if ok then s else nil
end

-- the volume a loop entry should sit at (0 when sounds are off)
function SoundCues.loopVolume(entry: any): number
	local S = Config and Config.Sounds
	if not S or S.Enabled == false or not soundOn() or typeof(entry) ~= "table" then
		return 0
	end
	return (entry.Volume or 0.3) * (S.MasterVolume or 1)
end

-- the distance blip's pitch: rises as the seed gets further (progress 0..1)
function SoundCues.blipSpeed(cfg: any, progress: number): number
	local B = cfg.Sounds.Blip
	local k = math.clamp(if progress == progress then progress else 0, 0, 1)
	return B.SpeedFrom + (B.SpeedTo - B.SpeedFrom) * k
end

----------------------------------------------------------------------
-- Which cues a server message plays (pure: no sounds, easy to test).
-- remote = "Game" or "Launch". Returns a list of { cue, at?, group?, cancel? }:
-- at = server time to play (nil = now); cancel = drop that group's waiting cues first.
-- lengthOf(cueName) -> seconds (optional): lets the riser end right on time.
----------------------------------------------------------------------
local function num(v: any): number?
	return if typeof(v) == "number" and v == v then v else nil
end

function SoundCues.plan(
	cfg: any,
	gameMath: any,
	remote: string,
	action: string,
	data: any,
	myUserId: number,
	lengthOf: ((string) -> number)?
): { any }
	local out = {}
	local d = if typeof(data) == "table" then data else {}
	local function add(cue: string, at: number?, group: string?)
		table.insert(out, { cue = cue, at = at, group = group })
	end
	local R = cfg.Sounds.Reveal or {}
	if remote == "Launch" then
		local mine = d.userId == myUserId
		if action == "AimStarted" then
			add("AimStart")
		elseif action == "Shot" and mine then
			add("Throw", num(d.releaseAt))
			if d.perfect == true then
				add("PerfectThrow", num(d.releaseAt))
			end
			add("SeedWhoosh", num(d.flyAt))
		elseif action == "FastForward" and mine then
			add("FastForward")
		elseif action == "Landed" and mine then
			local at = if d.skipped == true then nil else num(d.touchAt)
			add("SeedLand", at)
			if d.newZone == true then
				add("NewZone", at)
			elseif d.newBest == true then
				add("NewBest", at)
			end
		elseif action == "Ready" then
			add("Ready")
		end
		return out
	end

	if action == "Caught" then
		local source = d.source or "Throw"
		if source == "Pack" then
			add("PackOpen")
			return out
		end
		local stopAt = num(d.stopAt)
		local drama = num(d.drama) or 0
		local T = gameMath.growthTimes(cfg, drama)
		if source == "Extra" then
			add("ExtraPlant", if stopAt then stopAt + T.card + 0.6 else nil)
			return out
		end
		if not stopAt then
			return out
		end
		table.insert(out, { cancel = "Reveal" }) -- a new reveal replaces any old one
		-- TFFA: a rising build, a short silence, a low boom as it appears, then the name's chime
		if drama >= (R.RiserFromDrama or 1) then
			local len = if lengthOf then lengthOf("GrowRiser") else 0
			add("GrowRiser", stopAt + math.max(0, T.wake - (R.RiserGap or 0.2) - len), "Reveal")
		end
		add("Sprout", stopAt + T.sprout, "Reveal")
		add("Bud", stopAt + T.bud, "Reveal")
		add("Wake", stopAt + T.wake, "Reveal")
		if drama >= (R.BoomFromDrama or 0) then
			add("RevealBoom", stopAt + T.wake, "Reveal")
		end
		local def = gameMath.critter(cfg, d.species)
		local rarity = def and def.Rarity or "Common"
		local alias = cfg.RarityAliases and cfg.RarityAliases[rarity]
		local card = cfg.Sounds.RarityCue[alias or rarity] or "RevealCommon"
		add(card, stopAt + T.card, "Reveal")
		-- one extra sting at most, so the card never turns into noise
		local mutation = if (d.mutation or "") ~= "" then d.mutation else d.weather
		local extra = if (num(d.luckTier) or 0) > 0
			then "Lucky"
			elseif d.isNew == true then "NewPlant"
			elseif (mutation or "") ~= "" then (
				cfg.Sounds.MutationCue and cfg.Sounds.MutationCue[mutation] or "Mutation"
			)
			else nil
		if extra then
			add(extra, stopAt + T.card + (R.StingDelay or 0.35), "Reveal")
		end
		if (num(d.zoneComplete) or 0) > 0 then
			add("ZoneComplete", stopAt + T.card + (R.ZoneCompleteDelay or 0.9), "Reveal")
		end
		return out
	end
	if action == "Announce" then
		if d.userId ~= myUserId then -- your own plays with your reveal, not before it
			add("Announce")
		end
		return out
	end
	if action == "Beam" then
		-- the beam of light goes up at the payoff; yours is part of your reveal already
		add("SkyBeam", num(d.startAt), if d.userId == myUserId then "Reveal" else nil)
		return out
	end
	if action == "LuckyAura" then
		add("LuckyAura", num(d.startAt))
		return out
	end
	if action == "Boosted" then
		if (num(d.boost) or 1) > 1 then
			add("BubblePop")
		end
		return out
	end
	if action == "Rep" then
		add(if d.crit == true then "TrainCrit" else "TrainRep")
		return out
	end
	if action == "LevelUp" then
		add(if d.milestone == true then "MilestoneLevel" else "LevelUp")
		return out
	end
	if action == "Notice" then
		-- the plain messages: a "no" sound for the ones that mean no, a building sound for more space
		local text = if typeof(data) == "string" then data else ""
		local N = cfg.Sounds.NoticeCue or {}
		for _, rule in N do
			if string.find(string.lower(text), rule.Has, 1, true) then
				add(rule.Cue)
				return out
			end
		end
		add("Notice")
		return out
	end
	local simple = {
		Delivered = "Delivered",
		Placed = "Planted",
		Sold = "Sold",
		Offline = "WelcomeBack",
		BallBought = "SeedBought",
		SeedEquipped = "SeedEquipped",
		SeedTooExpensive = "NotEnoughMoney",
		StationUpgraded = "TrainerUpgraded",
		Bubble = "BubbleAppear",
		TrainingStopped = "TrainingStop",
		QuestDone = "QuestDone",
		WeatherStart = "WeatherStart",
		WeatherEnd = "WeatherEnd",
		ServerBoost = "ServerBoost",
		Purchased = "Purchased",
		ZoneDiscovered = "CoinShower",
	}
	local cue = simple[action]
	if cue then
		add(cue)
	end
	return out
end

----------------------------------------------------------------------
-- Music (pure). TFFA: calm music in the hub; hype music from the moment the
-- meter shows until the seed lands; on landing it CUTS to near silence so the
-- reveal feels big; the calm music fades back once the reveal is over.
-- Returns { state = "Hub" | "Hype" | "Quiet", at = server time? } or nil (no change).
----------------------------------------------------------------------
function SoundCues.musicNext(
	cfg: any,
	gameMath: any,
	current: string,
	remote: string,
	action: string,
	data: any,
	myUserId: number
): any
	local d = if typeof(data) == "table" then data else {}
	if remote == "ThrowState" then
		-- your Player's ThrowState attribute: back to "Idle" while the hype is on = you
		-- stepped off the pad without throwing
		if data == "Idle" and current == "Hype" then
			return { state = "Hub" }
		end
		return nil
	end
	if remote == "Launch" then
		if action == "AimStarted" then
			return { state = "Hype" }
		elseif action == "Landed" and d.userId == myUserId then
			return { state = "Quiet", at = if d.skipped == true then nil else num(d.touchAt) }
		elseif action == "Ready" and current == "Quiet" then
			return { state = "Hub" } -- you can throw again: the reveal is surely over
		end
		return nil
	end
	if action == "Caught" and (d.source or "Throw") == "Throw" and num(d.stopAt) then
		local T = gameMath.growthTimes(cfg, num(d.drama) or 0)
		return { state = "Hub", at = (d.stopAt :: number) + T.walkEnd }
	end
	if action == "Delivered" and current == "Quiet" then
		return { state = "Hub" }
	end
	return nil
end

return SoundCues
