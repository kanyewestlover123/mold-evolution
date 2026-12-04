--!strict
-- GameConfig: tunables that are NOT in balance/balance.xlsx yet.
--
-- CLAUDE.md rule 2 says numbers live in the sheet. These are here only because
-- the sheet has no rows for them yet. TODO(Lord): add them to the Params tab,
-- extend scripts/export_balance.py, and delete them from this file.
-- Everything here is a placeholder.

local GameConfig = {}

-- Player (same for everyone, never upgradable; the aura radius grows with mold tier, Core/Aura)
GameConfig.player = {
	maxHealth = 100, -- the bar; unit hits are a share of this
	walkSpeed = 20,
	cameraMaxZoom = 48, -- keep perimeter scenery behind the camera
	minAuraRadius = 7.5,
	auraRadius = 23, -- maximum radius, in studs
	bodyRadius = 1.5, -- studs, for collision with units
	invulnerableSeconds = 1.0, -- after each collision hit
	spawnProtectSeconds = 2.0, -- after entering a zone and after being disinfected
	-- Trained IS for a new player and after each rebirth. Must be above 0 or
	-- the aura drains nothing ("training is recommended, never required").
	startingTrained = 10,
}

-- Unit bodies (collision radius in studs) and base move speed (arena widths per second)
GameConfig.units = {
	radius = { small = 2, medium = 3, boss = 5 },
	speed = { small = 0.18, medium = 0.13, boss = 0.09 },
	-- How units chase and attack (Core/Chase). Chase speeds stay under
	-- player.walkSpeed even in the fastest zone (x1.5), so backing off always
	-- works. Wind-up and recover shrink by sqrt(zone speed).
	ai = {
		small = {
			chaseSpeed = 11,
			lungeRange = 9,
			windup = 0.65,
			lungeSpeed = 42,
			lungeDistance = 13,
			recover = 0.8,
		},
		medium = {
			chaseSpeed = 9.5,
			lungeRange = 11,
			windup = 0.8,
			lungeSpeed = 40,
			lungeDistance = 15,
			recover = 1.0,
		},
		boss = {
			chaseSpeed = 8,
			lungeRange = 14,
			windup = 1.0,
			lungeSpeed = 38,
			lungeDistance = 18,
			recover = 1.3,
		},
		returnSpeed = 18, -- walking back to the pattern
		aggroRadius = 32,
		maxEngaged = 3, -- attackers at once; the rest keep the zone pattern
		aimLock = 0.25, -- the aim stops following you for the end of the wind-up
		engagePad = 4, -- you can be chased this far outside the unit area
		giveUpSeconds = 1.0,
		retreatSeconds = 3,
		separation = 1,
		calmAfterDisinfect = 3, -- seconds nobody chases after you respawn
	},
	-- Chasing units may use the arena up to this close to the side and far walls.
	-- The entrance side keeps unitMargin (see world.unitMargin).
	wallMargin = 7,
}

-- World layout. The hub is at the origin; zones are laid out along -Z.
GameConfig.world = {
	hubSize = 148, -- studs across
	hubDepth = 122,
	wallHeight = 32,
	gateWidth = 76,
	arenaSize = 90, -- studs, square, every zone
	zoneSpacing = 102, -- studs between zone centres
	-- Patrol patterns use this inset on all sides of the arena.
	-- Chase bounds also leave room for the maximum aura at the entrance.
	unitMargin = 25,
	entranceInset = 3, -- studs from the edge where players arrive
	zoneOriginZ = -118, -- Z of zone 1 centre
	groundY = 0,
}

-- Fight loop
GameConfig.fight = {
	tickRate = 20, -- server simulation steps per second
	auraDamageMultiplier = 1.45, -- damage per second per point of IS
	recommendedContactFraction = 0.35, -- time inside aura while kiting and switching targets
	recommendedBossContactSeconds = 8,
	zonesPerMoldStep = 2,
	underTierDamageFactor = 0.5, -- aura damage x this per missing mold tier (never a cap)
	clientStateRate = 10, -- unit health updates sent to the owner per second
	-- The client draws units this far in the past so it always has two
	-- snapshots to blend. The server checks hits against the same moment
	-- (this delay + the player's ping), so what you see is what hits you.
	interpDelay = 0.1,
	maxRewind = 0.35, -- cap on that look-back, so high ping cannot dodge forever
}

-- Standing on a pad earns a bundle every second. Taps add a smaller bonus.
GameConfig.training = {
	passiveRepsPerSecond = 4,
	maxBonusTapsPerSecond = 2,
	padSize = 12,
}

-- Molds in the game right now (Core/Molds). The sheet keeps all 20; molds past
-- this count are parked for later (Lord, 4 December 2026).
GameConfig.molds = {
	activeCount = 10,
}

-- Hub layout pieces that are tuned by eye (WorldService.buildHub).
GameConfig.hub = {
	-- Mold shop: rows of `perRow` along the left deck, read left to right from the
	-- main walk (cheapest nearest spawn). Later rows stand behind, raised.
	moldShop = {
		perRow = 5,
		frontX = -37,
		rowSpacing = 16,
		firstZ = 12,
		columnSpacing = 13,
		backRowLift = 2,
		yaw = 0,
	},
	-- Teleport Station in the back-left corner (where the VIP stand was).
	teleport = { x = -61, z = 44, yaw = math.rad(-50) }, -- turned toward the plaza
}

-- Interaction distance for hub stands (mold shop, eggs, fuse, rebirth)
GameConfig.interactDistance = 14

-- Teleport Station: pay coins to start a run at a later zone. Only zones whose
-- previous zone the player has cleared before are open. Price of zone N =
-- priceFactor x the base clear payout of zone N-1 (see Economy.teleportPrice).
GameConfig.teleport = {
	priceFactor = 1, -- placeholder, Lord to tune
}

-- Spore slots (design contract: start 3, VIP +1, cap 6)
GameConfig.slots = {
	start = 3,
	vipBonus = 1,
	cap = 6,
}

-- Hatching
GameConfig.hatch = {
	multiCount = 3, -- the 3x hatch gamepass
	autoHatchInterval = 1.5, -- seconds between auto hatches
	revealFrom = "Legendary", -- Legendary and above get a reveal
	fuseCost = 5, -- 5 identical -> 1 of the next variant
}

-- Boosts: each purchase adds +1x, additive, up to this many steps (1x + 5 = 6x)
GameConfig.boosts = {
	maxSteps = 5,
}

-- Attack pattern per zone. Pattern names are implemented in Core/Patterns.
-- `speed` scales the base unit speed for that zone.
GameConfig.zonePatterns = {
	{ pattern = "lines", speed = 1.0 }, -- 1 Bread Box: soap bars slide in straight lines
	{ pattern = "sweep", speed = 1.0 }, -- 2 Fridge: spray cones sweep side to side
	{ pattern = "lob", speed = 1.0 }, -- 3 Bathroom: bottles lob splash arcs
	{ pattern = "pulse", speed = 1.05 }, -- 4 Laundry Room: steam jets pulse on a rhythm
	{ pattern = "drift", speed = 1.05 }, -- 5 Basement: powder clouds drift
	{ pattern = "rings", speed = 1.1 }, -- 6 Attic: bubbles rise and pop into rings
	{ pattern = "lines", speed = 1.25 }, -- 7 Garage: water beams sweep in lines
	{ pattern = "rotate", speed = 1.1 }, -- 8 Garden: rotating sprinklers
	{ pattern = "volley", speed = 1.1 }, -- 9 Backyard Pond: crystals fall and spread ripples
	{ pattern = "lanes", speed = 1.2 }, -- 10 Street: street sweepers cross in lanes
	{ pattern = "drift", speed = 1.3 }, -- 11 School Cafeteria: foam blobs split
	{ pattern = "rotate", speed = 1.25 }, -- 12 Supermarket: rotating light beams
	{ pattern = "conveyor", speed = 1.2 }, -- 13 Cheese Factory: conveyor-carried steam bursts
	{ pattern = "pulse", speed = 1.3 }, -- 14 Subway Tunnels: ozone waves pulse down the tunnel
	{ pattern = "drift", speed = 1.35 }, -- 15 Greenhouse: mist banks expand and drift
	{ pattern = "lanes", speed = 1.4 }, -- 16 Skyscraper: drones dive in straight lines
	{ pattern = "volley", speed = 1.35 }, -- 17 Arctic Lab: ice shards drop in volleys
	{ pattern = "lob", speed = 1.4 }, -- 18 Volcano: vents erupt on timers
	{ pattern = "rings", speed = 1.45 }, -- 19 Moon Base: rotating radiation rings
	{ pattern = "combined", speed = 1.5 }, -- 20 Cosmic Sterilizer HQ: all patterns
}

-- Persistence
GameConfig.data = {
	storeName = "PlayerData_v1",
	autosaveSeconds = 60,
	-- A lock older than this is treated as abandoned (e.g. the server crashed).
	-- Autosave renews the lock every autosaveSeconds, so a few intervals is enough;
	-- longer only locks players out after a crash.
	sessionLockSeconds = 5 * 60,
	maxRetries = 5,
	retryBaseSeconds = 1,
}

return GameConfig
