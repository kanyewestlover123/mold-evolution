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

-- Absorb animation (Core/Absorb, client AbsorbController): looks only, never strength.
-- One wave of orbs per gain the server confirms. The VIP altar looks like the top tier.
GameConfig.absorb = {
	orbs = { 2, 3, 5, 6, 7, 8, 9, 10, 12, 14 }, -- per tier
	orbSize = { 0.45, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75, 0.95, 1.05, 1.15 }, -- studs
	trailTier = 4, -- orbs leave trails from this tier
	bigTier = 8, -- ring flash and screen shake from this tier
	maxInFlight = 24,
	-- Gains closer together than this share one wave's worth of orbs. Just under the
	-- passive second, so standing still always gets the full wave.
	busySeconds = 0.9,
	launchDelay = 0.06, -- after the object starts to squash
	stagger = 0.13, -- longest gap between two orbs of a wave
	streamSeconds = 0.5, -- the whole wave leaves within this
	flightSeconds = 0.42,
	swell = 0.06, -- the mold grows by this share when an orb lands
	swellRise = 0.04,
	swellFall = 0.12,
	mergeSeconds = 0.09, -- landings closer than this share one pulse and one blip
	squash = 0.2, -- how far the object flattens
	squashSeconds = 0.4,
	shakeStuds = 0.07,
	shakeSeconds = 0.16,
	pitchLow = 0.9, -- blip playback speed at tier 1
	pitchHigh = 1.7, -- and at the top tier
}

-- Worlds (CLAUDE.md "World 2: Planet Sterilia", approved by Lord 4 December 2026).
-- Every world copies World 1's structure: a hub with the same layout and 20 zones
-- of 7 units. Zones are numbered globally (World 2 is zones 21-40, the sheet's
-- World column) and each world sells its own 10 molds. A world's hub and zones sit
-- at its origin; zones run along -Z from there (GameConfig.world). `hubPrefix`
-- names the world's hub art (hub_fuse_station, hub2_fuse_station...). The molds of
-- every world listed here are in the game (Core/Molds).
GameConfig.worlds = {
	{
		name = "Mold World",
		firstZone = 1,
		lastZone = 20,
		firstMold = 1,
		lastMold = 10,
		originX = 0,
		originZ = 0,
		hubPrefix = "hub_",
	},
	{
		name = "Planet Sterilia",
		firstZone = 21,
		lastZone = 40,
		firstMold = 11,
		lastMold = 20,
		originX = 4000,
		originZ = 0,
		hubPrefix = "hub2_",
	},
}

-- World Portal (D1): clearing a world's last zone opens a portal in that zone's far
-- wall to the next world's hub. Placed by WorldService, checked by ZoneService.
GameConfig.worldPortal = {
	id = "hub_world_portal",
	triggerSize = { x = 12, y = 14, z = 3 }, -- studs, walk-in volume in front of the arch
	wallInset = 1.5, -- studs in from the arena's far edge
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
	-- A teleport to your frontier costs about a third of that zone's payout
	-- (coins grow x1.6 per zone), so it saves time without eating the run.
	priceFactor = 0.5, -- placeholder, tuned 11 December 2026 with the progression sim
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
	-- World 2: Planet Sterilia (theme note, approved 4 December 2026)
	{ pattern = "lines", speed = 1.0 }, -- 21 Crash Crater: vacuum critters zip in straight lines
	{ pattern = "lob", speed = 1.0 }, -- 22 Suds Swamp: toads hop and lob suds arcs
	{ pattern = "pulse", speed = 1.05 }, -- 23 Bleach Falls: geysers pulse on a rhythm
	{ pattern = "drift", speed = 1.05 }, -- 24 Bubble Reef: jellies drift toward you
	{ pattern = "sweep", speed = 1.1 }, -- 25 Sponge Jungle: sponges sweep side to side
	{ pattern = "lanes", speed = 1.1 }, -- 26 Mop Marsh: golems wade across in lanes
	{ pattern = "volley", speed = 1.15 }, -- 27 Citrus Grove: citrus drops fall in volleys
	{ pattern = "rotate", speed = 1.15 }, -- 28 Wax Peaks: polisher discs rotate
	{ pattern = "conveyor", speed = 1.2 }, -- 29 Rinse River: jets ride the current
	{ pattern = "drift", speed = 1.25 }, -- 30 Sanitizer Dunes: scrubbers drift with the dunes
	{ pattern = "rings", speed = 1.25 }, -- 31 Steam Springs: steam rings pop out from vents
	{ pattern = "sweep", speed = 1.3 }, -- 32 Filter Forest: purifier fans sweep side to side
	{ pattern = "lanes", speed = 1.3 }, -- 33 Squeegee Glassworks: squeegees slide in lanes
	{ pattern = "lines", speed = 1.35 }, -- 34 Chrome Canyon: scrubbers race in straight lines
	{ pattern = "pulse", speed = 1.35 }, -- 35 Ion Storm Plains: ion pulses ripple outward
	{ pattern = "lob", speed = 1.4 }, -- 36 Antiseptic Abyss: eels lob acid arcs from the dark
	{ pattern = "rotate", speed = 1.4 }, -- 37 Plasma Fields: plasma beams rotate
	{ pattern = "volley", speed = 1.45 }, -- 38 Laser Maze: laser bolts fire in volleys
	{ pattern = "rings", speed = 1.45 }, -- 39 Sterile Citadel: knights march in rings
	{ pattern = "combined", speed = 1.5 }, -- 40 Queen Cleanser's Throne: all earlier patterns combined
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
