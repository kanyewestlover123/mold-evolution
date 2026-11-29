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

type Active = {
	zone: number,
	state: Fight.State,
	start: number, -- server time the attempt started (pattern clock zero)
	center: Vector3,
	pattern: string,
	speeds: { number }, -- per unit, arena widths per second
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
		units[i] =
			{ kind = u.kind, id = z.unitIds[u.kind], maxHealth = u.maxHealth, speed = a.speeds[i] }
	end
	Net.server("FightStart"):FireClient(player, {
		zone = a.zone,
		stake = a.stake,
		finalZone = a.zone == #Balance.zones,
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
	local a: Active = {
		zone = zone,
		state = state,
		start = start,
		center = WorldService.arenaCenter(zone),
		pattern = zp.pattern,
		speeds = {},
		stake = stake,
		lastSent = 0,
	}
	for i, u in state.units do
		a.speeds[i] = GameConfig.units.speed[u.kind] * zp.speed
	end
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
				`Run ended. Lost {WorldService.short(amount)} unbanked coins.`
			)
		end
	end
end

local xs: { number } = {}
local zs: { number } = {}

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
			fightEvent:FireClient(player, "disinfected", a.stake)
			if a.stake > 0 then
				ZoneService.leave(player, true)
				PlayerService.notify(
					player,
					`Disinfected. Lost {WorldService.short(a.stake)} unbanked coins.`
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
				PlayerService.notify(player, "Infect every enemy to open the next zone.")
				return
			end
		elseif source then
			return
		end
		offers[player] = { zone = zone, trigger = trigger, character = character, source = source }
		Net.server("PortalOffer"):FireClient(player, zone, if source then source.payout else 0)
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
			PlayerService.notify(player, "Walk back to the gate to enter.")
			return
		end
		enter(player, offer.zone, if offer.source then offer.source.payout or 0 else 0)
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
