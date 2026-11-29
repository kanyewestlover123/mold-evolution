--!strict
-- ZoneService: per-player fights (CLAUDE.md "Core fight rules").
--
-- Every player has their OWN units. Units are not Instances on the server:
-- they are data in a Core/Fight state, moved by Core/Patterns from the shared
-- server clock. The owning client gets FightStart (pattern, start time, unit
-- list) and draws the units itself from the same pattern maths, so other
-- players never see or touch your units, and no positions go over the wire.
--
-- The server ticks each fight at GameConfig.fight.tickRate: aura drain,
-- collisions, rewards, disinfect and clear, all decided here.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Fight = require(Shared.Core.Fight)
local Patterns = require(Shared.Core.Patterns)
local Economy = require(Shared.Core.Economy)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local ZoneService = {}

local P = GameConfig.player
local CLEAR_PAUSE = 4 -- seconds between a clear and the next attempt

type Active = {
	zone: number,
	state: Fight.State,
	start: number, -- server time the attempt started (pattern clock zero)
	center: Vector3,
	pattern: string,
	speeds: { number }, -- per unit, arena widths per second
	pausedUntil: number?,
	lastSent: number,
}

local fights: { [Player]: Active } = {}

local counts = {
	small = Balance.params.smallPerZone,
	medium = Balance.params.mediumPerZone,
	boss = Balance.params.bossPerZone,
}

local rules = {
	auraRadius = P.auraRadius,
	bodyRadius = P.bodyRadius,
	invulnerableSeconds = P.invulnerableSeconds,
	spawnProtectSeconds = P.spawnProtectSeconds,
}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function sendStart(player: Player, a: Active)
	local z = Balance.zones[a.zone]
	local units = {}
	for i, u in a.state.units do
		units[i] =
			{ kind = u.kind, id = z.unitIds[u.kind], maxHealth = u.maxHealth, speed = a.speeds[i] }
	end
	Net.server("FightStart"):FireClient(player, {
		zone = a.zone,
		name = z.name,
		start = a.start,
		center = a.center,
		half = GameConfig.world.arenaSize / 2 - GameConfig.world.unitMargin, -- unit area
		pattern = a.pattern,
		units = units,
		maxHealth = a.state.maxHealth,
		auraRadius = P.auraRadius,
		attackFxId = z.attackFxId,
	})
end

local function newAttempt(a: Active)
	local z = Balance.zones[a.zone]
	a.state = Fight.new(z, counts, GameConfig.units.radius, P.maxHealth)
	a.start = now()
	a.state.invulnerableUntil = a.start + P.spawnProtectSeconds
	a.pausedUntil = nil
	local zp = GameConfig.zonePatterns[a.zone]
	a.speeds = {}
	for i, u in a.state.units do
		a.speeds[i] = GameConfig.units.speed[u.kind] * zp.speed
	end
end

function ZoneService.leave(player: Player, toHub: boolean)
	if fights[player] then
		fights[player] = nil
		Net.server("FightEnd"):FireClient(player)
	end
	if toHub then
		WorldService.teleport(player, WorldService.hubSpawn())
	end
end

function ZoneService.enter(player: Player, zone: number)
	local d = DataService.get(player)
	local z = Balance.zones[zone]
	if not d or not z then
		return
	end
	if not Economy.zoneUnlocked(zone, d.zonesCleared) then
		local prev = Balance.zones[zone - 1]
		PlayerService.notify(player, `Clear {prev.name} first.`)
		return
	end
	local current = fights[player]
	if current and current.zone == zone then
		return
	end
	local zp = GameConfig.zonePatterns[zone]
	local a: Active = {
		zone = zone,
		state = nil :: any,
		start = 0,
		center = WorldService.arenaCenter(zone),
		pattern = zp.pattern,
		speeds = {},
		lastSent = 0,
	}
	newAttempt(a)
	fights[player] = a
	WorldService.teleport(player, WorldService.arenaEntrance(zone))
	sendStart(player, a)
end

local function reward(player: Player, a: Active, unitIndex: number)
	local d = DataService.get(player)
	if not d then
		return
	end
	local u = a.state.units[unitIndex]
	local vip = d.purchases.vip
	local coins, xp = Economy.unitReward(
		a.zone,
		u.kind,
		u.maxHealth,
		Balance.params,
		Economy.boostMultiplier(d.purchases.coinBoostSteps),
		if vip then Monetization.vip.coinMultiplier else 1,
		if vip then Monetization.vip.xpMultiplier else 1
	)
	PlayerService.addCoins(player, coins)
	PlayerService.addXp(player, xp)
end

local xs: { number } = {}
local zs: { number } = {}

local function tick(player: Player, a: Active, t: number, dt: number)
	if a.pausedUntil then
		if t < a.pausedUntil then
			return
		end
		newAttempt(a)
		sendStart(player, a)
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local half = GameConfig.world.arenaSize / 2
	local unitHalf = half - GameConfig.world.unitMargin
	local n = #a.state.units
	local elapsed = t - a.start
	for i = 1, n do
		local ux, uz = Patterns.position(a.pattern, i, n, elapsed, a.speeds[i])
		xs[i] = ux * unitHalf
		zs[i] = uz * unitHalf
	end
	local px = root.Position.X - a.center.X
	local pz = root.Position.Z - a.center.Z
	if math.abs(px) > half + 5 or math.abs(pz) > half + 5 then
		return -- not in the arena (mid-teleport); do nothing this tick
	end

	local is = PlayerService.infectionStrength(player)
	local events = Fight.step(a.state, t, dt, px, pz, xs, zs, is, rules)
	local fightEvent = Net.server("FightEvent")
	for _, e in events do
		if e.kind == "infected" then
			reward(player, a, e.unit)
			fightEvent:FireClient(player, "infected", e.unit)
		elseif e.kind == "hit" then
			fightEvent:FireClient(player, "hit", e.unit)
		elseif e.kind == "disinfected" then
			fightEvent:FireClient(player, "disinfected")
			WorldService.teleport(player, WorldService.arenaEntrance(a.zone))
		elseif e.kind == "cleared" then
			local d = DataService.get(player)
			if d and a.zone > d.zonesCleared then
				d.zonesCleared = a.zone
				DataService.changed(player)
			end
			fightEvent:FireClient(player, "cleared", a.zone)
			a.pausedUntil = t + CLEAR_PAUSE
		end
	end

	if t - a.lastSent >= 1 / GameConfig.fight.clientStateRate or #events > 0 then
		a.lastSent = t
		local hp = table.create(n, 0)
		for i, u in a.state.units do
			hp[i] = if u.infected then 0 else u.health
		end
		Net.server("FightUpdate"):FireClient(player, a.state.health, hp)
	end
end

function ZoneService.start()
	local offers: { [Player]: { zone: number, trigger: BasePart, character: Model } } = {}
	WorldService.onPortal(function(player, zone, trigger, inArena)
		local data = DataService.get(player)
		local character = player.Character
		if not data or not character then
			return
		end
		if not Economy.zoneUnlocked(zone, data.zonesCleared) then
			PlayerService.notify(player, `Clear {Balance.zones[zone - 1].name} first.`)
			return
		end
		offers[player] = { zone = zone, trigger = trigger, character = character }
		Net.server("PortalOffer"):FireClient(player, zone, inArena)
	end)
	Net.onServer("EnterZone", 0.5, function(player, zone)
		local offer = offers[player]
		if not offer or zone ~= offer.zone then
			return
		end
		offers[player] = nil
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character ~= offer.character or not root or not root:IsA("BasePart") then
			return
		end
		if (root.Position - offer.trigger.Position).Magnitude > GameConfig.interactDistance then
			PlayerService.notify(player, "Walk back to the portal to enter.")
			return
		end
		ZoneService.enter(player, offer.zone)
	end)
	Players.PlayerRemoving:Connect(function(player)
		offers[player] = nil
	end)
	WorldService.onExit(function(player)
		ZoneService.leave(player, true)
	end)
	Net.onServer("LeaveZone", 0.5, function(player)
		ZoneService.leave(player, true)
	end)

	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			-- A new character spawns in the hub, so any fight is over.
			ZoneService.leave(player, false)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Connect(function()
					ZoneService.leave(player, false)
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		fights[p] = nil
	end)

	local step = 1 / GameConfig.fight.tickRate
	local acc = 0
	local last = now()
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < step then
			return
		end
		acc = 0
		local t = now()
		local realDt = math.min(t - last, 0.25)
		last = t
		for player, a in fights do
			local ok, err = pcall(tick, player, a, t, realDt)
			if not ok then
				warn(`[ZoneService] tick for {player.Name} failed: {err}`)
			end
		end
	end)
end

return ZoneService
