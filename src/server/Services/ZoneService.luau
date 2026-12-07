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
--
-- Worlds (Core/Worlds): every world's gates, runs, cash-outs and deaths work the
-- same way, inside that world. Being disinfected or cashing out returns the player
-- to the hub of the world the zone is in (D7). A server-set player attribute
-- "World" says which world the player is in, so a respawn lands in that world's
-- hub too. Moving between worlds goes through the World Portal (a world's last
-- zone, D1) or the Teleport Station's world switch (TravelWorld), both checked here.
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
local Format = require(Shared.Format)
local Aura = require(Shared.Core.Aura)
local Fight = require(Shared.Core.Fight)
local Chase = require(Shared.Core.Chase)
local Patterns = require(Shared.Core.Patterns)
local Boosts = require(Shared.Core.Boosts)
local Economy = require(Shared.Core.Economy)
local Worlds = require(Shared.Core.Worlds)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local WorldService = require(script.Parent.WorldService)

local ZoneService = {}

local P = GameConfig.player
local AI = GameConfig.units.ai
local W = GameConfig.world

local unitBounds = Chase.arenaBounds(
	W.arenaSize,
	W.unitMargin,
	GameConfig.units.wallMargin,
	Patterns.LIMIT,
	W.entranceInset
		+ AI.engagePad
		+ P.auraRadius
		+ math.max(
			GameConfig.units.radius.small,
			GameConfig.units.radius.medium,
			GameConfig.units.radius.boss
		)
)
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
local previousPosition: { [Player]: Vector3 } = {}

local counts = {
	small = Balance.params.smallPerZone,
	medium = Balance.params.mediumPerZone,
	boss = Balance.params.bossPerZone,
}

local rules = {
	auraRadius = P.minAuraRadius,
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
		finalZone = Worlds.isLastZone(a.zone),
		name = z.name,
		start = a.start,
		center = a.center,
		interpDelay = GameConfig.fight.interpDelay,
		aimLock = AI.aimLock,
		initialSnapshot = Chase.encode(a.field, a.start),
		units = units,
		maxHealth = a.state.maxHealth,
		attackFxId = z.attackFxId,
	})
end

-- The world the player is in: their run's world, else the server's record.
local function worldOf(player: Player): number
	local current = fights[player]
	if current then
		return Worlds.ofZone(current.zone) or 1
	end
	local w = player:GetAttribute("World")
	return if typeof(w) == "number" and Worlds.get(w) then w else 1
end

local function setWorld(player: Player, world: number)
	player:SetAttribute("World", world)
	player.RespawnLocation = WorldService.spawns[world]
end

local function moveToHub(player: Player, world: number)
	setWorld(player, world)
	WorldService.teleport(player, WorldService.hubSpawn(world))
end

function ZoneService.leave(player: Player, toHub: boolean)
	local current = fights[player]
	local world = worldOf(player)
	previousPosition[player] = nil
	player:SetAttribute("ActiveZone", nil)
	player:SetAttribute("ZoneExitOpen", nil)
	if current then
		fights[player] = nil
		Net.server("FightEnd"):FireClient(player)
	end
	if toHub then
		moveToHub(player, world)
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
	setWorld(player, Worlds.ofZone(zone) or 1)
	player:SetAttribute("ActiveZone", zone)
	player:SetAttribute("ZoneExitOpen", nil)
	sendStart(player, a)
end

-- Studio QA only (DevService): start a fresh run in any zone at its entrance.
function ZoneService.devEnter(player: Player, zone: number)
	ZoneService.leave(player, false)
	enter(player, zone, 0)
	previousPosition[player] = nil
	WorldService.teleport(player, WorldService.arenaEntrance(zone))
end

local function rewardXp(player: Player, a: Active, unitIndex: number)
	local d = DataService.get(player)
	if not d then
		return
	end
	local vipXp = if d.purchases.vip then Monetization.vip.xpMultiplier else 1
	local boost = Boosts.multiplier(d.boosts, "xp")
	local kind = a.state.units[unitIndex].kind
	PlayerService.addXp(player, Economy.unitXp(a.zone, kind, Balance.params, vipXp * boost))
end

local function exitRun(player: Player)
	local a = fights[player]
	if a then
		local amount = a.payout or a.stake
		ZoneService.leave(player, true)
		if amount > 0 then
			PlayerService.notify(
				player,
				`Run ended. You lost {Format.short(amount)} coins you had not cashed out.`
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
			PlayerService.notify(player, `Banked {Format.short(amount)} coins.`)
		end
		return
	end
	local half = W.arenaSize / 2
	local n = #a.state.units
	local px = root.Position.X - a.center.X
	local pz = root.Position.Z - a.center.Z
	if math.abs(px) > half + 5 or math.abs(pz) > half + 5 then
		return -- The entry walkway is outside the combat area.
	end

	local data = DataService.get(player)
	if not data then
		return
	end
	-- Move the units, then judge against what the client is showing.
	for i, u in a.state.units do
		a.alive[i] = not u.infected
	end
	Chase.step(a.field, t, dt, px, pz, a.alive, true)
	Chase.record(a.history, a.field, t)
	Net.serverUnreliable("FightUnits"):FireClient(player, Chase.encode(a.field, t))
	Chase.sample(a.history, t - rewindFor(player), xs, zs)

	local tier = Aura.tier(data.equippedMold)
	rules.auraRadius = Aura.radius(tier)
	local damage = Aura.damage(PlayerService.infectionStrength(player), tier, a.zone)
	local events = Fight.step(a.state, t, dt, px, pz, xs, zs, damage, rules)
	local fightEvent = Net.server("FightEvent")
	for _, e in events do
		if e.kind == "infected" then
			rewardXp(player, a, e.unit)
			fightEvent:FireClient(player, "infected", e.unit)
		elseif e.kind == "hit" then
			fightEvent:FireClient(player, "hit", e.unit)
		elseif e.kind == "disinfected" then
			-- Disinfected always ends the run and sends the player back to the hub
			-- (Lord, 4 December). Coins not cashed out are lost.
			fightEvent:FireClient(player, "disinfected", a.stake)
			ZoneService.leave(player, true)
			if a.stake > 0 then
				PlayerService.notify(
					player,
					`Disinfected! You lost {Format.short(a.stake)} coins you had not cashed out.`
				)
			end
			return
		elseif e.kind == "cleared" then
			local d = DataService.get(player)
			if not d then
				ZoneService.leave(player, true)
				return
			end
			local boost = Economy.boostMultiplier(d.purchases.coinBoostSteps)
				* Boosts.multiplier(d.boosts, "coins")
			local vip = if d.purchases.vip then Monetization.vip.coinMultiplier else 1
			player:SetAttribute("ZoneExitOpen", true)
			a.payout = Economy.zonePayout(Balance.zones[a.zone].coinsPerClear, boost, vip)
			-- Only the next zone raises the record: runs start at a zone whose
			-- previous zone is cleared, so anything else is not a legitimate run.
			if a.zone > d.zonesCleared and a.zone <= d.zonesCleared + 1 then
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

local function crossesOpening(from: Vector3, to: Vector3, gate: BasePart): boolean
	local fraction = (gate.Position.Z - from.Z) / (to.Z - from.Z)
	if fraction ~= fraction or fraction < 0 or fraction > 1 or (to - from).Magnitude > 12 then
		return false
	end
	local crossing = from:Lerp(to, fraction)
	-- Relative to the gate: every world's gates stand at that world's origin X.
	return math.abs(crossing.X - gate.Position.X) < gate.Size.X / 2
		and math.abs(crossing.Y - (GameConfig.world.groundY + 4)) < 8
end

local function walkGates(player: Player)
	local character = player.Character
	local root = character and character.PrimaryPart
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or not DataService.get(player) then
		previousPosition[player] = nil
		return
	end

	local pos = root.Position
	local previous = previousPosition[player]
	local active = fights[player]
	local zone = if active then active.zone else 0
	-- In a hub (no run) the world is the hub the player stands in; worlds sit
	-- thousands of studs apart along X.
	local world = if active then Worlds.ofZone(zone) or 1 else Worlds.atX(pos.X)
	local def = Worlds.list[world]
	local data = DataService.get(player)
	if not active and data and not Worlds.unlocked(world, data.zonesCleared) then
		-- Standing in a world the player has not opened (the client moved its own
		-- character there): back to World 1's hub.
		previousPosition[player] = nil
		moveToHub(player, 1)
		return
	end
	local entry = if active then WorldService.gates[zone] else nil
	local nextZone = if active then zone + 1 else def.firstZone
	local exit = if nextZone <= def.lastZone then WorldService.gates[nextZone] else nil
	if exit and pos.Z < exit.Position.Z then
		local open = not active or active.payout ~= nil
		if
			open
			and previous
			and previous.Z >= exit.Position.Z
			and crossesOpening(previous, pos, exit)
		then
			enter(player, nextZone, if active then active.payout or 0 else 0)
		else
			-- Catch crossings missed by the player's local collision prediction.
			local safeZ = exit.Position.Z + 3
			local gx = exit.Position.X
			local safeX = gx + math.clamp(pos.X - gx, -exit.Size.X / 2 + 2, exit.Size.X / 2 - 2)
			WorldService.teleport(
				player,
				CFrame.new(safeX, GameConfig.world.groundY + 4, safeZ) * root.CFrame.Rotation
			)
			previousPosition[player] = nil
			return
		end
	elseif entry and pos.Z > entry.Position.Z then
		if
			zone == def.firstZone
			and previous
			and previous.Z <= entry.Position.Z
			and crossesOpening(previous, pos, entry)
		then
			ZoneService.leave(player, false)
			if active and (active.payout or active.stake) > 0 then
				PlayerService.notify(player, "Run ended. Unbanked coins were lost.")
			end
		else
			WorldService.teleport(player, WorldService.arenaEntrance(zone) * root.CFrame.Rotation)
			previousPosition[player] = nil
			return
		end
	end
	previousPosition[player] = pos
end

-- Teleport Station: pay coins to start a fresh run at a later zone. Only from
-- outside a run, and only to a zone whose previous zone was cleared before.
-- The run starts with nothing at stake. Being disinfected there ends the run
-- and returns the player to the hub, like everywhere else.
local function teleportZone(player: Player, zone: unknown)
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
				`You need {Format.short(price)} coins to teleport to Zone {zone}.`
			)
		end
		return
	end
	local price = Economy.teleportPrice(zone, Balance.zones, factor) :: number
	d.coins -= price
	DataService.changed(player)
	enter(player, zone, 0)
	previousPosition[player] = nil
	WorldService.teleport(player, WorldService.arenaEntrance(zone))
end

-- Teleport Station world switch (D7): go to another world's hub. Free, only from
-- outside a run, and only to a world the player has opened (Worlds.unlocked).
local function travelWorld(player: Player, world: unknown)
	if typeof(world) ~= "number" or world % 1 ~= 0 or not Worlds.get(world) or fights[player] then
		return
	end
	local d = DataService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not d or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not Worlds.unlocked(world, d.zonesCleared) then
		local gate = Worlds.list[world - 1].lastZone
		PlayerService.notify(player, `Clear Zone {gate} to open {Worlds.list[world].name}.`)
		return
	end
	previousPosition[player] = nil
	moveToHub(player, world)
end

-- World Portal (D1) in a world's last zone: walking in moves the player to the
-- next world's hub once that zone has been cleared in any run. A cleared run's
-- payout is banked first, exactly as the gold cash-out pad would bank it (cashing
-- out also ends the run and returns the player to a hub). Coins still at stake in
-- an uncleared run are lost, as with EXIT RUN.
local function enterWorldPortal(player: Player, zone: number)
	local d = DataService.get(player)
	local from = Worlds.ofZone(zone)
	local target = from and from + 1
	if not d or not target or not Worlds.get(target) then
		return
	end
	if not Worlds.unlocked(target, d.zonesCleared) then
		PlayerService.notify(player, `Clear Zone {zone} to open the portal.`)
		return
	end
	local a = fights[player]
	if a then
		local payout = a.payout
		ZoneService.leave(player, false)
		if payout and payout > 0 then
			PlayerService.addCoins(player, payout)
			PlayerService.notify(player, `Banked {Format.short(payout)} coins.`)
		elseif a.stake > 0 then
			PlayerService.notify(
				player,
				`Run ended. You lost {Format.short(a.stake)} coins you had not cashed out.`
			)
		end
	end
	previousPosition[player] = nil
	moveToHub(player, target)
	PlayerService.notify(player, `Welcome to {Worlds.list[target].name}!`)
end

-- Studio QA only (DevService): go to a world's hub, ending any run.
function ZoneService.devWorld(player: Player, world: number)
	ZoneService.leave(player, false)
	moveToHub(player, world)
end

function ZoneService.start()
	WorldService.onExit(exitRun)
	Net.onServer("LeaveZone", 0.5, exitRun)
	Net.onServer("TeleportZone", 1, teleportZone)
	Net.onServer("TravelWorld", 1, travelWorld)
	WorldService.onWorldPortal(enterWorldPortal)
	for _, station in WorldService.stations.teleport do
		WorldService.prompt(station, "Open", "Teleport Station", "ui_teleport")
	end

	local function watch(player: Player)
		setWorld(player, 1)
		player.CharacterAdded:Connect(function(character)
			-- A new character spawns in the hub, so any fight is over. Roblox spawns
			-- it in World 1's hub (the only SpawnLocation); a player who was in
			-- another world goes back to that world's hub (D7).
			local world = worldOf(player)
			ZoneService.leave(player, false)
			-- RespawnLocation already spawned the character in its world's hub. If
			-- the spawn still landed elsewhere, move it once it is in the workspace.
			task.spawn(function()
				if not character:IsDescendantOf(workspace) then
					character.AncestryChanged:Wait()
				end
				task.wait()
				local root = character:FindFirstChild("HumanoidRootPart")
				if
					root
					and root:IsA("BasePart")
					and player.Character == character
					and Worlds.atX(root.Position.X) ~= world
				then
					moveToHub(player, world)
				end
			end)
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
		previousPosition[p] = nil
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
		for _, player in Players:GetPlayers() do
			walkGates(player)
		end
		for player, a in fights do
			local ok, err = pcall(tick, player, a, t, realDt)
			if not ok then
				warn(`[ZoneService] tick for {player.Name} failed: {err}`)
			end
		end
	end)
end

return ZoneService
