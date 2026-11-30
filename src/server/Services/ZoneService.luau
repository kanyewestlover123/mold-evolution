--!strict
-- ZoneService: per-player fights (CLAUDE.md "Core fight rules").
--
-- Every player has their OWN units. Units are not Instances on the server:
-- they are data in a Core/Fight state (health) and a Core/Chase field
-- (movement: zone pattern, chase, wind-up, lunge). The owning client gets
-- FightStart (unit list), then a small FightUnits snapshot every tick, and
-- draws the units itself, so other players never see or touch your units.
--
-- The server ticks each fight at GameConfig.fight.tickRate: unit movement,
-- aura drain, collisions, rewards, disinfect and clear, all decided here.
-- Aura and collisions are checked against where the client was showing the
-- units (interpDelay + ping ago, capped), so hits match what the player saw.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Monetization = require(Shared.Config.Monetization)
local Fight = require(Shared.Core.Fight)
local Chase = require(Shared.Core.Chase)
local Patterns = require(Shared.Core.Patterns)
local Economy = require(Shared.Core.Economy)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local ZoneService = {}

local P = GameConfig.player
local AI = GameConfig.units.ai
local W = GameConfig.world

local unitBounds =
	Chase.arenaBounds(W.arenaSize, W.unitMargin, GameConfig.units.wallMargin, Patterns.LIMIT)
-- Enough ticks to look back maxRewind seconds, plus slack.
local HISTORY_TICKS = math.ceil(GameConfig.fight.maxRewind * GameConfig.fight.tickRate) + 4

type Active = {
	zone: number,
	state: Fight.State,
	field: Chase.Field,
	history: Chase.History,
	alive: { boolean },
	start: number, -- server time the attempt started (pattern clock zero)
	center: Vector3,
	payout: number?,
	stake: number,
	lastSent: number,
}

local fights: { [Player]: Active } = {}
type Offer = { zone: number, trigger: BasePart, character: Model, source: Active? }
local offers: { [Player]: Offer } = {}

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
		local brain = a.field.brains[i]
		units[i] = {
			kind = u.kind,
			id = z.unitIds[u.kind],
			maxHealth = u.maxHealth,
			radius = u.radius,
			windup = brain.tuning.windup,
			lungeDistance = brain.tuning.lungeDistance,
		}
	end
	Net.server("FightStart"):FireClient(player, {
		zone = a.zone,
		stake = a.stake,
		finalZone = a.zone == #Balance.zones,
		name = z.name,
		start = a.start,
		center = a.center,
		interpDelay = GameConfig.fight.interpDelay,
		aimLock = AI.aimLock,
		units = units,
		maxHealth = a.state.maxHealth,
		auraRadius = P.auraRadius,
		attackFxId = z.attackFxId,
	})
end

function ZoneService.leave(player: Player, toHub: boolean)
	local current = fights[player]
	offers[player] = nil
	if current then
		fights[player] = nil
		Net.server("FightEnd"):FireClient(player)
	end
	if toHub then
		WorldService.teleport(player, WorldService.hubSpawn())
	end
end

local function enter(player: Player, zone: number, stake: number)
	local z = Balance.zones[zone]
	local zp = GameConfig.zonePatterns[zone]
	local state = Fight.new(z, counts, GameConfig.units.radius, P.maxHealth)
	local start = now()
	state.invulnerableUntil = start + P.spawnProtectSeconds

	-- Patrol: the zone's pattern, on the pattern clock, in studs.
	local n = #state.units
	local speeds: { number } = {}
	local specs = {}
	for i, u in state.units do
		speeds[i] = GameConfig.units.speed[u.kind] * zp.speed
		specs[i] = { kind = u.kind, radius = u.radius }
	end
	local patrolHalf = W.arenaSize / 2 - W.unitMargin
	local pattern = zp.pattern
	local function patrol(i: number, t: number): (number, number)
		local x, zz = Patterns.position(pattern, i, n, t - start, speeds[i])
		return x * patrolHalf, zz * patrolHalf
	end
	local field = Chase.new(patrol, unitBounds, AI, specs, zp.speed, start)
	Chase.calm(field, start, P.spawnProtectSeconds)

	local a: Active = {
		zone = zone,
		state = state,
		field = field,
		history = Chase.newHistory(HISTORY_TICKS),
		alive = table.create(n, true),
		start = start,
		center = WorldService.arenaCenter(zone),
		stake = stake,
		lastSent = 0,
	}
	Chase.record(a.history, field, start)
	fights[player] = a
	WorldService.teleport(player, WorldService.arenaEntrance(zone))
	sendStart(player, a)
end

local function rewardXp(player: Player, a: Active, unitIndex: number)
	local d = DataService.get(player)
	if not d then
		return
	end
	local u = a.state.units[unitIndex]
	local _, xp = Economy.unitReward(
		a.zone,
		u.kind,
		u.maxHealth,
		Balance.params,
		1,
		1,
		if d.purchases.vip then Monetization.vip.xpMultiplier else 1
	)
	PlayerService.addXp(player, xp)
end

local function exitRun(player: Player)
	local a = fights[player]
	if a then
		local amount = a.payout or a.stake
		ZoneService.leave(player, true)
		if amount > 0 then
			PlayerService.notify(
				player,
				`Run ended. You lost {WorldService.short(amount)} coins you had not cashed out.`
			)
		end
	end
end

local xs: { number } = {}
local zs: { number } = {}

-- How far back the player's screen is: the client's interpolation delay plus
-- the trip of the player's own position to the server.
local function rewindFor(player: Player): number
	local ok, ping = pcall(function()
		return player:GetNetworkPing()
	end)
	local latency = if ok and typeof(ping) == "number" then ping else 0
	return math.clamp(GameConfig.fight.interpDelay + latency, 0, GameConfig.fight.maxRewind)
end

local function tick(player: Player, a: Active, t: number, dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	if a.payout ~= nil then
		local pad = WorldService.cashPads[a.zone]
		local delta = root.Position - pad.Position
		if
			math.abs(delta.X) <= pad.Size.X / 2
			and math.abs(delta.Z) <= pad.Size.Z / 2
			and math.abs(delta.Y) <= 5
			and DataService.get(player)
		then
			local amount = a.payout
			ZoneService.leave(player, true)
			PlayerService.addCoins(player, amount)
			PlayerService.notify(player, `Banked {WorldService.short(amount)} coins.`)
		end
		return
	end
	local half = W.arenaSize / 2
	local n = #a.state.units
	local px = root.Position.X - a.center.X
	local pz = root.Position.Z - a.center.Z
	if math.abs(px) > half + 5 or math.abs(pz) > half + 5 then
		return -- not in the arena (mid-teleport); do nothing this tick
	end

	-- Move the units, then judge against what the client is showing.
	for i, u in a.state.units do
		a.alive[i] = not u.infected
	end
	Chase.step(a.field, t, dt, px, pz, a.alive, true)
	Chase.record(a.history, a.field, t)
	Net.serverUnreliable("FightUnits"):FireClient(player, Chase.encode(a.field, t))
	Chase.sample(a.history, t - rewindFor(player), xs, zs)

	local damage = PlayerService.infectionStrength(player) * GameConfig.fight.auraDamageMultiplier
	local events = Fight.step(a.state, t, dt, px, pz, xs, zs, damage, rules)
	local fightEvent = Net.server("FightEvent")
	for _, e in events do
		if e.kind == "infected" then
			rewardXp(player, a, e.unit)
			fightEvent:FireClient(player, "infected", e.unit)
		elseif e.kind == "hit" then
			fightEvent:FireClient(player, "hit", e.unit)
		elseif e.kind == "disinfected" then
			Chase.calm(a.field, t, AI.calmAfterDisinfect)
			fightEvent:FireClient(player, "disinfected", a.stake)
			if a.stake > 0 then
				ZoneService.leave(player, true)
				PlayerService.notify(
					player,
					`Disinfected! You lost {WorldService.short(a.stake)} coins you had not cashed out.`
				)
				return
			end
			WorldService.teleport(player, WorldService.arenaEntrance(a.zone))
		elseif e.kind == "cleared" then
			local d = DataService.get(player)
			if not d then
				ZoneService.leave(player, true)
				return
			end
			local boost = Economy.boostMultiplier(d.purchases.coinBoostSteps)
			local vip = if d.purchases.vip then Monetization.vip.coinMultiplier else 1
			a.payout = Economy.zonePayout(Balance.zones[a.zone].coinsPerClear, boost, vip)
			if a.zone > d.zonesCleared then
				d.zonesCleared = a.zone
				DataService.changed(player)
			end
			fightEvent:FireClient(player, "cleared", a.payout)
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
	WorldService.onPortal(function(player, zone, trigger, inArena)
		local character = player.Character
		if not DataService.get(player) or not character then
			return
		end
		local source = fights[player]
		if inArena then
			if not source or source.zone + 1 ~= zone then
				return
			end
			if source.payout == nil then
				PlayerService.notify(player, "Infect every enemy in this zone to open the gate.")
				return
			end
		elseif source then
			return
		end
		offers[player] = { zone = zone, trigger = trigger, character = character, source = source }
		Net.server("PortalOffer")
			:FireClient(player, zone, if source then source.payout else 0, trigger.Position)
	end)
	Net.onServer("EnterZone", 0.5, function(player, zone)
		local offer = offers[player]
		if not offer or zone ~= offer.zone or fights[player] ~= offer.source then
			return
		end
		offers[player] = nil
		local character = player.Character
		local root = character and character.PrimaryPart
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			character ~= offer.character
			or not root
			or not humanoid
			or humanoid.Health <= 0
			or not DataService.get(player)
		then
			return
		end
		if (root.Position - offer.trigger.Position).Magnitude > GameConfig.interactDistance then
			PlayerService.notify(player, "Walk back to the gate to go in.")
			return
		end
		enter(player, offer.zone, if offer.source then offer.source.payout or 0 else 0)
	end)
	-- Teleport menu: pay coins to start a fresh run at a later zone. Only from
	-- outside a run, and only to a zone whose previous zone was cleared before.
	Net.onServer("TeleportZone", 1, function(player, zone)
		if typeof(zone) ~= "number" or zone ~= zone or fights[player] then
			return
		end
		local d = DataService.get(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not d or not humanoid or humanoid.Health <= 0 then
			return
		end
		local factor = GameConfig.teleport.priceFactor
		local ok, why = Economy.canTeleport(zone, d.zonesCleared, d.coins, Balance.zones, factor)
		if not ok then
			if why == "locked" then
				PlayerService.notify(player, `Clear Zone {zone - 1} first to unlock this teleport.`)
			elseif why == "coins" then
				local price = Economy.teleportPrice(zone, Balance.zones, factor) :: number
				PlayerService.notify(
					player,
					`You need {WorldService.short(price)} coins to teleport to Zone {zone}.`
				)
			end
			return
		end
		local price = Economy.teleportPrice(zone, Balance.zones, factor) :: number
		d.coins -= price
		DataService.changed(player)
		offers[player] = nil
		enter(player, zone, 0)
	end)
	WorldService.onExit(exitRun)
	Net.onServer("LeaveZone", 0.5, exitRun)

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
		offers[p] = nil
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
