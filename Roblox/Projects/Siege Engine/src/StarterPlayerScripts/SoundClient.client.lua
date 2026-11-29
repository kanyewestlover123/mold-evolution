--!strict
-- SoundClient (S10, sound pass 2026-11-18): hears what the server says happened and
-- plays the matching sound cue (Config.Sounds). Which cue, and when, is
-- SoundCues.plan; this script only plays them. Reveal sounds are timed to the
-- growth reveal's clock (the seed's stopAt), so they line up with the plant on screen.
-- Also runs the music (SoundCues.musicNext: calm hub music, hype from the meter to
-- the landing, a hard cut for the reveal), the garden / weather / waterfall loops,
-- the menu open/close sounds, and the click when you're moved home.
-- Everything follows the Player attribute SoundOn (saved by the server; "SetSound").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local GameMath = require(ReplicatedStorage:WaitForChild("GameMath"))
local SoundCues = require(ReplicatedStorage:WaitForChild("SoundCues"))
local SoundSprites = require(ReplicatedStorage:WaitForChild("SoundSprites"))

local S = Config.Sounds
local me = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

SoundCues.Init(Config, { sprites = SoundSprites })

local function lengthOf(name: string): number
	return SoundCues.length(Config, SoundSprites, name)
end

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

-- Warm the audio files once while the player loads in.
-- Failure leaves Roblox's ordinary streaming/playback path intact.
task.spawn(function()
	local ids, seen = {}, {}
	local function want(id: string?)
		if id and not seen[id] then
			seen[id] = true
			table.insert(ids, id)
		end
	end
	for _, cue in S.Cues do
		want((SoundCues.source(Config, SoundSprites, cue)))
	end
	want((SoundCues.source(Config, SoundSprites, S.Music.Hub)))
	want((SoundCues.source(Config, SoundSprites, S.Music.Hype)))
	want((SoundCues.source(Config, SoundSprites, S.Ambient)))
	-- preload Sound instances, not bare ids: a bare id is fetched as an image and
	-- logs "Asset type does not match requested type" for every audio file
	local holders = {}
	for _, id in ids do
		local s = Instance.new("Sound")
		s.SoundId = id
		table.insert(holders, s)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(holders)
	end)
	for _, s in holders do
		s:Destroy()
	end
end)

----------------------------------------------------------------------
-- Loops (music, garden, weather, waterfalls): one fade helper
----------------------------------------------------------------------
local function fadeTo(s: Sound?, volume: number, seconds: number, after: (() -> ())?)
	if not s then
		return
	end
	local t = TweenService:Create(s, TweenInfo.new(math.max(0.01, seconds), Enum.EasingStyle.Sine), { Volume = volume })
	if after then
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				after()
			end
		end)
	end
	t:Play()
end

----------------------------------------------------------------------
-- Music
----------------------------------------------------------------------
local M = S.Music
local hub = SoundCues.LoopSound(M.Hub)
local hype = SoundCues.LoopSound(M.Hype)
if hub then
	hub.Name = "HubMusic"
end
if hype then
	hype.Name = "HypeMusic"
end
local musicState = "Hub"
local musicEpoch = 0 -- an aim cancels every change still waiting

local function musicOn(): boolean
	return M.Enabled ~= false
end

local function applyMusic(state: string, instant: boolean?)
	musicState = state
	local hubVol = if musicOn() then SoundCues.loopVolume(M.Hub) else 0
	local hypeVol = if musicOn() then SoundCues.loopVolume(M.Hype) else 0
	if state == "Hub" then
		if hype and hype.IsPlaying then
			fadeTo(hype, 0, M.HypeCut, function()
				if musicState ~= "Hype" and hype then
					hype:Stop()
				end
			end)
		end
		if hub then
			if hubVol > 0 then
				if not hub.IsPlaying then
					hub:Resume()
				end
				fadeTo(hub, hubVol, if instant then 0.05 else M.HubFadeIn)
			else
				hub:Pause()
			end
		end
	elseif state == "Hype" then
		if hub and hub.IsPlaying then
			fadeTo(hub, 0, M.HubFadeOut, function()
				if musicState ~= "Hub" and hub then
					hub:Pause()
				end
			end)
		end
		if hype then
			if hypeVol > 0 then
				if not hype.IsPlaying then
					if M.RestartHype ~= false then
						hype.TimePosition = if hype.PlaybackRegionsEnabled then hype.PlaybackRegion.Min else 0
					end
					hype:Play()
				end
				fadeTo(hype, hypeVol, M.HypeFadeIn)
			else
				hype:Stop()
			end
		end
	else -- "Quiet": the landing cuts the hype dead; only the garden is left
		if hype then
			fadeTo(hype, 0, M.HypeCut, function()
				if musicState == "Quiet" and hype then
					hype:Stop()
				end
			end)
		end
		if hub and hub.IsPlaying then
			fadeTo(hub, 0, M.HypeCut, function()
				if musicState == "Quiet" and hub then
					hub:Pause()
				end
			end)
		end
		local epoch = musicEpoch
		task.delay(M.QuietMaxSeconds or 16, function()
			if musicState == "Quiet" and musicEpoch == epoch then
				applyMusic("Hub")
			end
		end)
	end
end

local function musicStep(remoteName: string, action: any, data: any)
	local nxt = SoundCues.musicNext(Config, GameMath, musicState, remoteName, action, data, me.UserId)
	if not nxt then
		return
	end
	if nxt.state == "Hype" then
		musicEpoch += 1 -- a new throw: forget what the last one had scheduled
	end
	local epoch = musicEpoch
	local wait = if nxt.at then nxt.at - serverNow() else 0
	if wait <= 0 then
		applyMusic(nxt.state)
	else
		task.delay(wait, function()
			if musicEpoch == epoch then
				applyMusic(nxt.state)
			end
		end)
	end
end

----------------------------------------------------------------------
-- Cues from the server
----------------------------------------------------------------------
local function run(remoteName: string, action: any, data: any)
	if typeof(action) ~= "string" then
		return
	end
	for _, step in SoundCues.plan(Config, GameMath, remoteName, action, data, me.UserId, lengthOf) do
		if step.cancel then
			SoundCues.Cancel(step.cancel)
		elseif step.at then
			SoundCues.PlayAt(step.cue, step.at, step.group)
		else
			SoundCues.Play(step.cue)
		end
	end
	musicStep(remoteName, action, data)
	-- moved home after the reveal: the rising whoosh ends as you arrive (the click
	-- itself plays when the move is seen, below)
	if
		remoteName == "Game"
		and action == "Caught"
		and typeof(data) == "table"
		and (data.source or "Throw") == "Throw"
		and Config.Launch.SendHomeAfterThrow
		and S.Home.Whoosh
		and typeof(data.stopAt) == "number"
	then
		local T = GameMath.growthTimes(Config, if typeof(data.drama) == "number" then data.drama else 0)
		local homeAt = data.stopAt + T.walkEnd + (Config.Launch.SendHomeDelay or 0)
		SoundCues.Cancel("Home")
		SoundCues.PlayAt("SendHome", homeAt - lengthOf("SendHome"), "Home")
	end
end

local gameRemote = remotes:WaitForChild("Game") :: RemoteEvent
gameRemote.OnClientEvent:Connect(function(action: any, data: any)
	run("Game", action, data)
end)
local launchRemote = remotes:WaitForChild("Launch") :: RemoteEvent
launchRemote.OnClientEvent:Connect(function(action: any, data: any)
	run("Launch", action, data)
end)
me:GetAttributeChangedSignal("ThrowState"):Connect(function()
	musicStep("ThrowState", "ThrowState", me:GetAttribute("ThrowState"))
end)

----------------------------------------------------------------------
-- Garden ambience and weather loops
----------------------------------------------------------------------
local ambient = SoundCues.LoopSound(S.Ambient)
if ambient then
	ambient.Name = "GardenAmbience"
	ambient:Play()
end
local weatherLoops: { [string]: Sound } = {}
local weatherNow = ""

local function syncWeather()
	local id = Workspace:GetAttribute("Weather")
	weatherNow = if typeof(id) == "string" then id else ""
	for key, s in weatherLoops do
		if key ~= weatherNow then
			weatherLoops[key] = nil
			fadeTo(s, 0, S.WeatherFade, function()
				s:Destroy()
			end)
		end
	end
	local entry = S.WeatherLoops[weatherNow]
	if entry and not weatherLoops[weatherNow] then
		local s = SoundCues.LoopSound(entry)
		if s then
			s.Name = "Weather_" .. weatherNow
			weatherLoops[weatherNow] = s
			s:Play()
		end
	end
	local s = weatherLoops[weatherNow]
	if s then
		fadeTo(s, SoundCues.loopVolume(entry), S.WeatherFade)
	end
end
Workspace:GetAttributeChangedSignal("Weather"):Connect(syncWeather)

-- the waterfalls (built on this phone by HubLife): a loop you hear near them
local waterfalls: { Sound } = {}
local function addWaterfall(splash: Instance)
	if
		not (splash:IsA("BasePart") and splash.Name == "Splash" and splash.Parent and splash.Parent.Name == "Waterfall")
	then
		return
	end
	local W = S.Waterfall
	local s = SoundCues.LoopSound(W, splash)
	if not s then
		return
	end
	s.Name = "WaterfallLoop"
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = W.Near
	s.RollOffMaxDistance = W.Far
	s.Volume = SoundCues.loopVolume(W)
	s:Play()
	table.insert(waterfalls, s)
end
for _, d in Workspace:GetDescendants() do
	addWaterfall(d)
end
Workspace.DescendantAdded:Connect(addWaterfall)

local function syncLoops()
	if ambient then
		fadeTo(ambient, SoundCues.loopVolume(S.Ambient), 0.5)
	end
	for _, s in waterfalls do
		if s.Parent then
			s.Volume = SoundCues.loopVolume(S.Waterfall)
		end
	end
	syncWeather()
end

----------------------------------------------------------------------
-- Menus: Open / Close when a screen shows or hides
----------------------------------------------------------------------
for _, attr in S.MenuAttributes do
	local was = me:GetAttribute(attr) == true
	me:GetAttributeChangedSignal(attr):Connect(function()
		local now = me:GetAttribute(attr) == true
		if now ~= was then
			SoundCues.Play(if now then "Open" else "Close")
		end
		was = now
	end)
end

----------------------------------------------------------------------
-- Moved home (the server counts up HomeArrival each time): the click as you arrive
----------------------------------------------------------------------
me:GetAttributeChangedSignal("HomeArrival"):Connect(function()
	SoundCues.Cancel("Home")
	SoundCues.Play("Arrive")
end)

----------------------------------------------------------------------
-- Sounds on / off
----------------------------------------------------------------------
-- turning sounds off stops waiting reveal cues, the music and the loops
me:GetAttributeChangedSignal("SoundOn"):Connect(function()
	if me:GetAttribute("SoundOn") == false then
		SoundCues.Cancel("Reveal")
		SoundCues.Cancel("Home")
	end
	applyMusic(musicState, true)
	syncLoops()
end)
syncLoops()
applyMusic("Hub", true)
