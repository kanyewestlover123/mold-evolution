--!strict
-- GameConfig: tunables that are NOT in balance/balance.xlsx yet.
--
-- CLAUDE.md rule 2 says numbers live in the sheet. These are here only because
-- the sheet has no rows for them yet. TODO(Lord): add them to the Params tab,
-- extend scripts/export_balance.py, and delete them from this file.
-- Everything here is a placeholder.

local GameConfig = {}

-- Player (same for everyone, never upgradable)
GameConfig.player = {
	maxHealth = 100, -- the bar; unit hits are a share of this
	walkSpeed = 20,
	cameraMaxZoom = 48, -- keep perimeter scenery behind the camera
	auraRadius = 16, -- studs, measured flat (XZ) from the character root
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
	speed = { small = 0.18, medium = 0.13, boss = 0.09 }, -- patrol pattern speed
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
	hubSize = 136, -- studs, square (the walls; hub_ground art may extend past them)
	arenaSize = 90, -- studs, square, every zone
	zoneSpacing = 256, -- studs between zone centres
	-- Units stay this far inside the arena edge, so the entrance strip is safe:
	-- no unit can come within aura range of a player standing at the entrance
	-- (checked by tests/Balance.spec). Raise it if auraRadius grows.
	unitMargin = 20,
	entranceInset = 3, -- studs from the edge where players arrive
	zoneOriginZ = -345, -- Z of zone 1 centre
	groundY = 0,
}

-- Fight loop
GameConfig.fight = {
	tickRate = 20, -- server simulation steps per second
	auraDamageMultiplier = 4, -- damage per second per point of IS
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
	padRadius = 3.5, -- studs; the round spot you stand on, in front of the object
}

-- Hub layout (studs). Spawn faces -Z: zone gate ahead, training to the left
-- (-X), the hatch garden to the right (+X), the mold ladder behind.
GameConfig.hub = {
	spawnZ = 16,
	gateZ = -46,
	walkWidth = 14, -- main walk, spawn to gate
	crossWidth = 10, -- the training path (west) and garden path (east)
	-- Mold ladder: 4 steps of 5 molds, rising away from spawn, cheapest in front.
	ladder = {
		frontZ = 28,
		stepDepth = 8,
		stepRise = 1.6, -- keep under ~2: Roblox auto-steps about 2 studs
		perStep = 5,
		spacing = 9.5,
		facadeScale = 0.5, -- hub_mold_shop backdrop behind the top step
	},
	-- Training: two rows facing the west path, tier 1 nearest spawn, VIP at the end.
	training = {
		firstX = -18,
		pitch = 9,
		rowZ = 9, -- pad centres at z = +rowZ (tiers 1-5) and -rowZ (tiers 6-10)
		objectBack = 5.5, -- object stands this far behind its pad, away from the path
		vipX = -58,
	},
	eggs = {
		gardenX = 38,
		eggX = 40,
		spacing = 10,
		promptDistance = 7, -- under the spacing, so neighbouring prompts never overlap
	},
	stations = {
		rebirth = { x = -26, z = -36 },
		fuse = { x = 26, z = -34 },
		vip = { x = 47, z = -40 },
	},
}

-- Interaction distance for hub stands (mold shop, eggs, fuse, rebirth)
GameConfig.interactDistance = 14

-- A zone gate's popup closes once the player walks this far from the gate.
GameConfig.portalCloseDistance = 18

-- Zone gates: a doorway with a see-through screen showing the next zone.
GameConfig.gate = {
	width = 12, -- studs, the screen between the pillars
	height = 10,
	wallInset = 1.5, -- the arena gate's screen sits this far inside the far wall
}

-- Teleport menu: pay coins to start a run at a later zone. Only zones whose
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

-- Equipped spores trailing behind the player (Core/Follow, client only)
GameConfig.sporeFollow = {
	rowBack = 5, -- studs behind the player to the first row
	rowGap = 3.5,
	spacing = 3.4,
	perRow = 3,
	smoothTime = 0.14, -- seconds; the first spore
	smoothPerSlot = 0.05, -- each later spore lags this much more (the trail)
	verticalSmooth = 0.08,
	turnRate = math.rad(320), -- the formation swings round at most this fast
	snapDistance = 40, -- farther from its slot than this = teleport (respawn, zone entry)
	hover = 0.4, -- studs above the ground at rest
}

-- Hatching
GameConfig.hatch = {
	multiCount = 3, -- the 3x hatch gamepass
	autoHatchInterval = 1.5, -- seconds between auto hatches
	revealFrom = "Legendary", -- Legendary and above get a reveal
	fuseCost = 5, -- 5 identical -> 1 of the next variant
	-- The hatch animation (HatchAnimation, timing in Core/Hatch.timeline):
	-- egg drops in, shakes harder three times, cracks, then shows the spore.
	animation = {
		full = { intro = 0.35, shake = 1.35, crack = 0.25, hold = 1.7, outro = 0.25 },
		-- While more hatches wait (repeat or auto-hatch). Must stay under
		-- autoHatchInterval so auto-hatch never piles up (tests/Hatch.spec).
		fast = { intro = 0.12, shake = 0.35, crack = 0.13, hold = 0.65, outro = 0.1 },
		revealHold = 3.0, -- Legendary and above: always the full build-up, then this long
		multiStagger = 0.18, -- eggs in a multi-hatch crack one after another
		multiHoldExtra = 0.6, -- three names take longer to read
		minRead = 0.5, -- a tap cannot skip a reveal sooner than this
		maxQueue = 2, -- older waiting hatches beyond this skip straight to the results list
	},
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
