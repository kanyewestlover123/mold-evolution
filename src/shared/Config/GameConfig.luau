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
	auraRadius = 10, -- studs, measured flat (XZ) from the character root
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
}

-- World layout. The hub is at the origin; zones are laid out along +X.
GameConfig.world = {
	hubSize = 220, -- studs, square
	arenaSize = 90, -- studs, square, every zone
	zoneSpacing = 160, -- studs between zone centres
	-- Units stay this far inside the arena edge, so the entrance strip is safe:
	-- no unit can come within aura range of a player standing at the entrance
	-- (checked by tests/Balance.spec). Raise it if auraRadius grows.
	unitMargin = 13,
	entranceInset = 3, -- studs from the edge where players arrive
	zoneOriginX = 300, -- X of zone 1 centre
	groundY = 0,
}

-- Fight loop
GameConfig.fight = {
	tickRate = 20, -- server simulation steps per second
	clientStateRate = 10, -- unit health updates sent to the owner per second
}

-- Training input: the server accepts at most this many reps per second.
-- The sheet's Params "Reps per second (assumed)" is the expected rate; this is
-- the anti-cheat ceiling, a little above it to absorb network jitter.
GameConfig.training = {
	maxRepsPerSecond = 4,
	maxDistance = 14, -- studs from the training object
}

-- Interaction distance for hub stands (mold shop, eggs, fuse, rebirth)
GameConfig.interactDistance = 14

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
