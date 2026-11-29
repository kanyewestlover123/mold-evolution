--!strict
-- WeatherServer (S7): server-wide weather events (Rain, Thunderstorm, Meteor Shower;
-- S24: Bloom Festival, Candy Rain, Aurora Day, Golden Hour).
-- Every Config.Weather.GapMin..GapMax seconds one event starts and lasts
-- Config.Weather.Seconds. While it's on, plants that grow can get that event's
-- mutation (CritterServer asks WeatherServer.EventAt for the time the seed stopped).
--
-- What phones can read (Workspace attributes, so players who join late see it too):
--   Weather      = the event's Id ("" = clear sky)
--   WeatherEnds  = server time it ends (0 = clear)
--   WeatherNext  = server time the next event starts (0 while one is on)
--   WeatherBy    = S9: name of the player who summoned the event on now ("" = natural)
--   WeatherQueued = S9: summoned events waiting for the current one to end
-- Messages on the Game remote, to everyone:
--   "WeatherStart" {id, name, mutation, banner, ends}
--   "WeatherEnd"   {id}

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local WeatherServer = {}

local Config: any
local GameMath: any
local remote: RemoteEvent?
local rng = Random.new()

local current: { id: string, ends: number, token: number }? = nil
local lastEvent: { id: string, ends: number }? = nil -- for the grace window after it ends
local token = 0
local queue: { { id: string, by: string } } = {} -- S9: summoned events waiting their turn

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function fast(): boolean
	return Config.Weather.StudioFast == true and RunService:IsStudio()
end

local function gap(): number
	local W = Config.Weather
	if fast() then
		return rng:NextNumber(W.StudioGapMin, W.StudioGapMax)
	end
	return rng:NextNumber(W.GapMin, W.GapMax)
end

local function length(): number
	return if fast() then Config.Weather.StudioSeconds else Config.Weather.Seconds
end

local studioTurn = 0 -- S24: where Studio is in Config.Weather.StudioOrder

local function pickEvent(): any
	-- S24: in Studio (fast mode) events can come in a set order so each can be playtested
	local order = Config.Weather.StudioOrder
	if fast() and typeof(order) == "table" and #order > 0 then
		studioTurn = studioTurn % #order + 1
		local e = GameMath.weatherEvent(Config, order[studioTurn])
		if e then
			return e
		end
	end
	local total = 0
	for _, e in Config.Weather.Events do
		total += math.max(0, e.Weight or 1)
	end
	local r = rng:NextNumber() * total
	for _, e in Config.Weather.Events do
		r -= math.max(0, e.Weight or 1)
		if r < 0 then
			return e
		end
	end
	return Config.Weather.Events[#Config.Weather.Events]
end

local scheduleNext: (seconds: number) -> ()

local function finish(t: number)
	local c = current
	if not c or c.token ~= t then
		return
	end
	current = nil
	lastEvent = { id = c.id, ends = c.ends }
	Workspace:SetAttribute("Weather", "")
	Workspace:SetAttribute("WeatherEnds", 0)
	Workspace:SetAttribute("WeatherBy", "")
	if remote then
		remote:FireAllClients("WeatherEnd", { id = c.id })
	end
	-- S9: a summoned event waiting its turn starts now
	local nextUp = table.remove(queue, 1)
	Workspace:SetAttribute("WeatherQueued", #queue)
	if nextUp and WeatherServer.Begin(nextUp.id, nil, nextUp.by) then
		return
	end
	scheduleNext(gap())
end

-- Start weather event `id` now (S9's Weather Summon can use this too).
-- seconds: how long (default Config). Returns false if one is already on or the id is unknown.
-- S9: by = the player who summoned it (shown with the banner; nil = natural).
function WeatherServer.Begin(id: string, seconds: number?, by: string?): boolean
	local e = GameMath.weatherEvent(Config, id)
	if not e or current then
		return false
	end
	token += 1
	local t = token
	local ends = now() + (seconds or length())
	current = { id = e.Id, ends = ends, token = t }
	Workspace:SetAttribute("Weather", e.Id)
	Workspace:SetAttribute("WeatherEnds", ends)
	Workspace:SetAttribute("WeatherNext", 0)
	Workspace:SetAttribute("WeatherBy", by or "")
	if remote then
		remote:FireAllClients("WeatherStart", {
			id = e.Id,
			name = e.Name,
			mutation = e.Mutation,
			banner = e.Banner,
			ends = ends,
			by = by or "", -- S9: "" = natural, else who summoned it
		})
	end
	task.delay(ends - now(), function()
		finish(t)
	end)
	return true
end

scheduleNext = function(seconds: number)
	token += 1
	local t = token
	Workspace:SetAttribute("WeatherNext", now() + seconds)
	task.delay(seconds, function()
		if token == t and not current and Config.Weather.Enabled then
			WeatherServer.Begin(pickEvent().Id)
		end
	end)
end

-- The event that counts for a seed that stopped at server time `t` (nil = none).
-- An event still counts for GraceSeconds after it ends.
function WeatherServer.EventAt(t: number): string?
	local grace = Config.Weather.GraceSeconds or 0
	local c = current
	if c and t <= c.ends + grace then
		return c.id
	end
	local l = lastEvent
	if l and t <= l.ends + grace then
		return l.id
	end
	return nil
end

-- S9 (Summon Rain): start event `id` for player name `by` now, or right after the
-- event that's on. Always succeeds for a known event (a paid summon is never lost).
-- Returns "Started", "Queued" or nil (unknown id).
function WeatherServer.Summon(id: string, by: string): string?
	if not GameMath.weatherEvent(Config, id) then
		return nil
	end
	if WeatherServer.Begin(id, nil, by) then
		return "Started"
	end
	table.insert(queue, { id = id, by = by })
	Workspace:SetAttribute("WeatherQueued", #queue)
	return "Queued"
end

-- The event on right now (nil = clear sky)
function WeatherServer.Current(): string?
	local c = current
	return if c then c.id else nil
end

function WeatherServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent?)
	Config = config
	GameMath = gameMath
	remote = gameRemote
	Workspace:SetAttribute("Weather", "")
	Workspace:SetAttribute("WeatherEnds", 0)
	Workspace:SetAttribute("WeatherNext", 0)
	Workspace:SetAttribute("WeatherBy", "")
	Workspace:SetAttribute("WeatherQueued", 0)
	if not (Config.Weather and Config.Weather.Enabled) then
		return
	end
	scheduleNext(if fast() then Config.Weather.FirstSeconds else gap())
end

return WeatherServer
