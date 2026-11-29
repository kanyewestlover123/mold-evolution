--!strict
-- Throw Seeds for Plants config (started as Siege Engine).
-- Every number you might want to tune lives in this one file.
-- Change a value, press Play, and the game uses the new value.

local Config = {}

----------------------------------------------------------------------
-- MAP
-- Layout (compact, like Throw Food For Animals):
--   * ONE shared throw spot (the orange and yellow pad) at the valley edge, in the middle.
--     Everyone throws from it; players on the pad can't see each other.
--   * ONE shared Sell stall next to the launch pad.
--   * A walkway runs from the spawn (at the back) to the launch pad.
--   * Plots line both sides of the walkway, 2 left and 2 right, facing it.
--     Each plot has a front yard (its own trainer (crank station until S6) with an UPGRADE
--     banner, and its own Seed Shop stall) and a fenced pen behind that.
-- The valley runs straight out in front (+Z). All sizes are in studs.
----------------------------------------------------------------------
Config.Map = {
	Seed = 7, -- change to reshuffle cliffs, trees and clouds

	PlotCount = 4, -- max players per server too (playtest 4: 4, was 6). Must be even (half on each side of the walkway)
	PlotWidth = 96, -- size of a plot along the walkway. S10 fix: was 62; gardens now have a wide grass gap between them
	WalkwayWidth = 48, -- open path down the middle, from spawn to the launch pad (S10 fix: was 30)
	FrontAreaDepth = 34, -- space between the valley edge and the first plots (launch pad + Sell stall)
	BackAreaDepth = 34, -- space behind the last plots (spawn + leaderboards)

	RidgeHeight = 20, -- how high the ridge sits above the valley floor
	RidgeTileSize = 8, -- checker tile size on the hub (playtest 4: was 16; small tiles like the reference)

	ValleyLength = 45000, -- S17: 20 zones (was 5,500, the end of Lava Gardens)
	ValleyTileSize = 14, -- checker tile size in the valley's channel (playtest 4: was 32)

	-- Playtest 4: the valley is a stepped canyon like the reference, with three levels:
	-- a narrow channel down the middle (where seeds fly and land), a middle ledge
	-- on each side, and a wide top level outside that. A zone can set its own
	-- ChannelHalf / LedgeWidth in Config.Bands (Sunflower Fields is wide and open).
	ChannelHalf = 28, -- half the channel's width (28 = a channel 56 studs wide)
	LedgeWidth = 22, -- how wide the middle ledge is
	LedgeHeight = 18, -- how high the middle ledge is above the channel floor
	TopHeight = 40, -- how high the top level is above the channel floor
	OuterDepth = 56, -- how far the top level reaches out past the hub's width
	EndCliffExtra = 24, -- the far end of the valley is this much higher than the top level
	LedgeTile = 11, -- checker tile size on the middle ledge
	TopTile = 28, -- checker tile size on the top level
	CheckerShade = 0.09, -- how much darker every other grass tile is on ledges and tops (0 = no checker)
	DirtBlock = 12, -- size of the two-tone blocks on the cliff faces
	DirtShade = 0.1, -- how much darker every other dirt block is
	ToothUnit = 6, -- size of the stepped grass teeth hanging over cliff edges
	ToothMaxSteps = 2, -- how many steps deep a tooth can be
	TerrainChunk = 120, -- the ground is cut into pieces this long so phones load it bit by bit
	MidLineWidth = 1, -- the white line down the middle of the channel

	-- The hub's surroundings: two low grassy steps up each side (open sky, not a box
	-- canyon), and a tall back cliff that the leaderboards hang on.
	HubStepWidth = 18, -- width of the first step beside the hub
	HubStepHeight = 9, -- its height above the hub ground (the second step is level with the valley's top level)
	BackCliffHeight = 72, -- the back cliff's height above the hub ground (the leaderboards need about 52)
	BackStepDepth = 24, -- depth of the back cliff's first step
	BackStepHeight = 14, -- the step behind it is this much higher

	-- Addendum 1: distance signs on both valley walls ("100", "200" ...)
	DistanceSignEvery = 100, -- studs between signs
	DistanceSignEveryFar = 500, -- S17: past FarSignsFrom the signs are this far apart (long throws fly fast there)
	FarSignsFrom = 5500,
	PlaceholderTile = 60, -- S17: checker tile size on zones with PlainGround = true (big tiles = few parts)
	FarGround = true, -- S18: big always-loaded blocks under the whole valley so far zones never look cut off (false = off)
	FarGroundInset = 0.3, -- they sit this far inside the real ground, so they are hidden once it loads
	FarGroundPiece = 2000, -- longest piece (a Roblox part can't be longer than 2,048)
	PlaceholderChunk = 360, -- S17: PlainGround zones are cut into pieces this long (TerrainChunk is for zones 1-6)
	DistanceSignInset = 3, -- how far in from the channel's edge the signs stand
	DistanceSignSize = 7, -- board width in studs
	DistanceSignHeight = 6, -- board bottom above the ground
	DistanceSignTurn = 35, -- degrees the boards turn toward the middle of the valley (0 = face the throw spot)

	-- Props down the valley (playtest 4: four lanes on each side, so no stretch looks empty).
	-- Smaller numbers = more props. Each zone's lists are in Config.Bands.
	PropSpacing = 26, -- along the channel's edges: about one every this many studs on each side
	ScatterSpacing = 12, -- tiny things (grass, flowers, pebbles) scattered over the channel floor
	ScatterClearOfMiddle = 5, -- ...but never this close to the middle line
	LedgePropSpacing = 30, -- on the middle ledge
	TopPropSpacing = 38, -- big things on the top level
	PropClearOfSigns = 9, -- edge props keep this far (studs along the valley) from distance signs

	-- Invisible wall along the ridge edge so players can't fall in
	EdgeBarrierHeight = 60,

	-- The throw strip (valley edge = Z 0, middle = X 0). S1 fix: it runs along the
	-- WHOLE valley edge, where the fence used to be, so you can throw from anywhere along it.
	LaunchPadSize = 24, -- (old one-spot pad; only the Sell stall layout still uses this)
	LaunchPadTile = 6, -- checker tile size on the strip
	ThrowStripDepth = 10, -- how deep the strip is (studs back from the valley edge)
	ThrowSpotZ = -5, -- where you stand to throw (studs from the valley edge; negative = on the ridge)
	ThrowLineZ = -1.5, -- the white throw line painted along the front of the strip
	LandingSideClear = 10, -- seeds land at least this far in from the channel's edges (throws from the strip's ends drift in to the channel)

	-- Shared Sell stall (in the front area, beside the walkway)
	SellStallX = -36, -- negative = left of the walkway (looking down the valley)
	SellStallZ = -18,
	SellStallSize = 14, -- S10: the one Sell shop is bigger than the garden Seed stalls (was 8)
	SellSignText = "$ SELL $", -- big floating sign above the Sell shop
	SellSignWidth = 10, -- studs (S15: was 18 x 6, it shouted over the whole hub)
	SellSignHeight = 3.4,
	SellSignAbove = 4.5, -- studs above the shop's name board
	SellSignDistance = 260, -- seen from this far away

	-- One plot. "Across" = sideways along the walkway (0 = plot middle),
	-- "In" = how far in from the walkway edge.
	PlotYardDepth = 18, -- front yard between the walkway and the pen
	StallSize = 7.5, -- Seed Shop stall (playtest 4: was 10)
	BallShopAcross = 21, -- playtest 4: spread out (was 16)
	BallShopIn = 8,
	PedestalAcross = 11, -- next seed on its pedestal, beside the Seed Shop
	PedestalIn = 8,
	CrankAcross = -19, -- the player's crank station
	CrankIn = 9,
	CrankRingRadius = 5, -- glowing ring under the station (times the station's Scale)
	UpgradeBannerHeight = 14, -- the UPGRADE banner over the station
	UpgradeBannerBehind = 4.5, -- banner posts stand this far behind the station
	UpgradeAcross = -36, -- S15: the trainer UPGRADE ring's own spot, on the far side of the trainer past its
	UpgradeIn = 9, --        target (it used to sit right in front of the Expand Garden sign). Same "Across"/"In" as above.
	PenSize = 60, -- pen is PenSize x PenSize, behind the yard. S21: was 34 (Selim: bigger gardens for bigger plants)
	PenGateWidth = 8,
	ExpandSignAcross = -10, -- the "Expand Pen" sign on the pen's front fence (M3)

	SpawnFromBack = 16, -- spawn sits this far in front of the back cliff
	GardenSpawnIn = 7, -- S10 fix: players appear this far inside their own garden gate (join and respawn)
	CalmHub = true, -- S10: open grass in the hub (fewer flowers/hedges, no seed monuments); false = the old busy hub

	-- Leaderboards on the back cliff
	LeaderboardWidth = 32,
	LeaderboardHeight = 44,
	LeaderboardSpacing = 40,
	LeaderboardBottom = 6, -- above ridge top

	-- Valley band labels: one floating label per band at each of these X spots
	BandLabelXs = { 0 },
	BandLabelHeight = 34, -- S15: was 26 (it sat on the player's head from the throw strip)
	BandLabelWidth = 22, BandLabelTall = 5, -- size of the floating zone names (studs; S15: was 40 x 10; S21: was 28 x 7)
	FirstBandLabelOut = 60, -- Sunflower Fields starts at the ridge edge, so its name floats this far out instead

	CloudCount = 120, -- spread over the whole (long) valley (S17: was 30 for 5,500 studs)
	CloudHeight = { 170, 230 },

	PedestalBallMax = 6, -- the seed on the pedestal is never bigger than this (studs)

	-- S1: base seed size in studs (Basic Seed). Each seed's Size multiplies this.
	BallBaseDiameter = 3,
}

-- Addendum 1: Roblox streaming keeps the long valley smooth on phones. Each
-- phone only loads the map near its player; the hub (launch pad, plots,
-- ridge, leaderboards) and the zone lines and names are always loaded.
-- Streaming itself is switched on in default.project.json (StreamingEnabled,
-- and how far around the player the map loads: StreamingTargetRadius).
-- S23: how fast players walk (studs per second). Roblox's normal speed is 16.
-- Raised so walking to a far garden isn't a chore. Training still stands you still.
Config.Player = {
	WalkSpeed = 22,
}

Config.Streaming = {
	RequestEvery = 0.25, -- during a throw, ask for the map around the seed this often (seconds). S18: was 0.4
	AheadOfBall = 250, -- ...at least this many studs ahead of the seed, so the ground is there before the camera
	AheadSeconds = 0.6, -- S18: ...or as far as the seed flies in this many seconds, if that is further (fast flights)
}

Config.Colors = {
	Grass = Color3.fromRGB(86, 214, 44), -- S15: deeper, purer green like TFFA (was 110, 222, 52: read as pale yellow-lime)
	GrassAlt = Color3.fromRGB(64, 186, 34), -- S15: stronger checker contrast (was 95, 205, 42)
	CliffGrass = Color3.fromRGB(78, 206, 40),
	Dirt = Color3.fromRGB(139, 92, 52),
	Wood = Color3.fromRGB(196, 140, 78),
	WoodDark = Color3.fromRGB(150, 98, 52),
	FenceWood = Color3.fromRGB(222, 176, 104), -- S15: warmer, lighter tan like TFFA's pens (was 205,160,96)
	FencePost = Color3.fromRGB(200, 148, 84), -- S15: posts a shade darker than the rails
	PadOrange = Color3.fromRGB(255, 145, 30),
	PadYellow = Color3.fromRGB(255, 210, 50),
	Band = Color3.fromRGB(220, 50, 50),
	Pouch = Color3.fromRGB(110, 70, 40),
	AwningA = Color3.fromRGB(40, 140, 240),
	AwningB = Color3.fromRGB(255, 255, 255),
	Leaves = Color3.fromRGB(90, 200, 50),
	LeavesDark = Color3.fromRGB(70, 175, 45),
	Trunk = Color3.fromRGB(130, 85, 45),
	Cloud = Color3.fromRGB(255, 255, 255),
	Line = Color3.fromRGB(255, 255, 255),
	Spawn = Color3.fromRGB(255, 210, 50),
	Pedestal = Color3.fromRGB(235, 235, 240),
	TextWhite = Color3.fromRGB(255, 255, 255),
	TextOutline = Color3.fromRGB(30, 25, 45),
	PriceGreen = Color3.fromRGB(120, 255, 90),
	BoardBody = Color3.fromRGB(38, 82, 178), -- S15: brighter blue, like TFFA's boards (was 28,36,80: read as a dark hole)
	BoardRow = Color3.fromRGB(64, 112, 210),
	UpgradeBanner = Color3.fromRGB(235, 55, 60),
	SellAwning = Color3.fromRGB(235, 55, 60),
}

-- Look of the day. Always sunny.
Config.Lighting = {
	ClockTime = 14,
	Brightness = 2.4, -- S15: was 3 (the ground glared)
	Ambient = Color3.fromRGB(110, 112, 118), -- S15: was 130 grey
	OutdoorAmbient = Color3.fromRGB(128, 132, 128), -- S15: was 175 grey, which washed every colour toward pale
	EnvironmentDiffuseScale = 0.6,
	EnvironmentSpecularScale = 0.3,
	ShadowSoftness = 0.3,
	AtmosphereDensity = 0.2,
	AtmosphereColor = Color3.fromRGB(200, 230, 255),
	Saturation = 0.12, -- S15: rich but not glaring (S10 was 0.05, before that 0.15)
	Contrast = 0.06, -- S15: a little depth (S10: 0.02)
	ColorBrightness = -0.02, -- S15: overall brightness of the colour filter (0 = none)
}

----------------------------------------------------------------------
-- ZONES down the valley. S1: repainted for Throw Seeds for Plants.
-- Start = studs from the throw spot. GroundA/GroundB = checker colours.
-- CliffTop / CliffDirt = the valley walls beside this zone.
-- Label = colour of the zone's floating name, and of its flash banner during a throw.
-- Decorations, each list used in turn down the valley:
--   Props   = along the channel's edges     Scatter = tiny things all over the channel floor
--   Ledge   = on the middle ledge           Top     = big things on the top level
--   Big:   Tree, TallTree, JungleTree, Palm, Pine, Mesa, LavaRock, Cactus, Sunflower, Waterfall
--   Small: Bush, BerryBush, FlowerBed, FenceBit, Stump, Mushroom, Fern, DesertRock, SmallCactus,
--          DryBush, IceSpike, IceChunk, SnowPile, LavaPool, EmberRock, GrassTuft, Flower, Pebble
-- ChannelHalf / LedgeWidth (optional) = this zone's own channel and ledge size.
-- LavaRivers = how many bright lava strips cross the ground (Lava Gardens).
-- The last zone ends at Config.Map.ValleyLength.
-- PlainGround = true (S17): the server builds this zone's ground in big plain pieces (few parts).
-- S19: its trees, props, landmark and skyline are added on each phone by ZoneArt (Config.ZoneArt).
----------------------------------------------------------------------
Config.Bands = {
	-- S21: Emoji = shown next to the zone's name everywhere it appears (GameMath.zoneTitle).
	{ Name = "Sunflower Fields", Emoji = "🌻", Start = 0,    GroundA = Color3.fromRGB(86, 214, 44),   GroundB = Color3.fromRGB(64, 186, 34),   CliffTop = Color3.fromRGB(78, 206, 40),   CliffDirt = Color3.fromRGB(139, 92, 52),   Label = Color3.fromRGB(255, 225, 60),  ChannelHalf = 57, LedgeWidth = 12, Props = { "Sunflower", "FenceBit", "Bush", "FlowerBed" }, Scatter = { "GrassTuft", "Flower", "GrassTuft", "Pebble" }, Ledge = { "Bush", "Sunflower", "Bush" }, Top = { "Tree", "Tree", "Bush" } },
	{ Name = "Berry Forest", Emoji = "🍓",     Start = 400,  GroundA = Color3.fromRGB(80, 196, 60),   GroundB = Color3.fromRGB(68, 180, 52),   CliffTop = Color3.fromRGB(70, 190, 60),   CliffDirt = Color3.fromRGB(130, 85, 50),   Label = Color3.fromRGB(130, 170, 255), Props = { "BerryBush", "Stump", "Mushroom", "Bush" }, Scatter = { "GrassTuft", "Mushroom", "Flower", "Fern" }, Ledge = { "TallTree", "BerryBush", "Tree" }, Top = { "TallTree", "Tree" } },
	{ Name = "Cactus Desert", Emoji = "🌵",    Start = 1000, GroundA = Color3.fromRGB(255, 195, 105), GroundB = Color3.fromRGB(248, 178, 88),  CliffTop = Color3.fromRGB(255, 205, 125), CliffDirt = Color3.fromRGB(230, 140, 75),  Label = Color3.fromRGB(255, 150, 60),  Props = { "Cactus", "DesertRock", "SmallCactus" }, Scatter = { "DryBush", "Pebble", "SmallCactus" }, Ledge = { "Cactus", "DesertRock", "Cactus" }, Top = { "Mesa", "Cactus", "Mesa" } },
	{ Name = "Tropic Jungle", Emoji = "🌴",    Start = 1800, GroundA = Color3.fromRGB(60, 205, 110),  GroundB = Color3.fromRGB(45, 188, 95),   CliffTop = Color3.fromRGB(50, 200, 90),   CliffDirt = Color3.fromRGB(125, 95, 60),   Label = Color3.fromRGB(80, 235, 150),  Props = { "Fern", "Bush", "Waterfall", "Fern", "Bush", "Fern" }, Scatter = { "Fern", "Flower", "GrassTuft" }, Ledge = { "Palm", "JungleTree", "Bush" }, Top = { "JungleTree", "Palm" } },
	{ Name = "Frost Peaks", Emoji = "⛄",      Start = 2800, GroundA = Color3.fromRGB(245, 250, 255), GroundB = Color3.fromRGB(215, 235, 250), CliffTop = Color3.fromRGB(250, 252, 255), CliffDirt = Color3.fromRGB(165, 200, 235), Label = Color3.fromRGB(150, 220, 255), Props = { "IceSpike", "SnowPile", "IceChunk" }, Scatter = { "SnowPile", "IceChunk", "Pebble" }, Ledge = { "Pine", "IceSpike", "Pine" }, Top = { "Pine", "Pine", "IceSpike" } },
	{ Name = "Lava Gardens", Emoji = "🌋",     Start = 4000, GroundA = Color3.fromRGB(130, 115, 125), GroundB = Color3.fromRGB(115, 100, 112), CliffTop = Color3.fromRGB(145, 125, 135), CliffDirt = Color3.fromRGB(120, 100, 110), Label = Color3.fromRGB(255, 120, 60),  Props = { "LavaPool", "EmberRock", "LavaRock" }, Scatter = { "EmberRock", "Pebble" }, Ledge = { "LavaRock", "EmberRock" }, Top = { "LavaRock", "LavaPool" }, LavaRivers = 5 },
	-- S17: Sky Garden opens and 13 new zones follow (20 in all). Each new zone starts
	-- 200 studs further after the last one than the zone before it did. Until S19
	-- builds their art they are plain ground in their own colours (Placeholder = true:
	-- big checker tiles, plain cliffs, no props), so the long valley stays light.
	{ Name = "Sky Garden", Emoji = "🎈",       Start = 5500,  GroundA = Color3.fromRGB(246, 250, 255), GroundB = Color3.fromRGB(226, 238, 252),  CliffTop = Color3.fromRGB(245, 250, 255), CliffDirt = Color3.fromRGB(200, 220, 245), Label = Color3.fromRGB(140, 200, 255), PlainGround = true },
	{ Name = "Autumn Orchard", Emoji = "🍂",   Start = 7000,  GroundA = Color3.fromRGB(235, 170, 70),  GroundB = Color3.fromRGB(220, 150, 58),  CliffTop = Color3.fromRGB(240, 120, 50),  CliffDirt = Color3.fromRGB(160, 100, 58),  Label = Color3.fromRGB(255, 140, 40),  PlainGround = true },
	{ Name = "Coral Lagoon", Emoji = "🐚",     Start = 8700,  GroundA = Color3.fromRGB(255, 235, 190), GroundB = Color3.fromRGB(246, 220, 172), CliffTop = Color3.fromRGB(90, 220, 220),  CliffDirt = Color3.fromRGB(240, 200, 150), Label = Color3.fromRGB(60, 220, 230),  PlainGround = true },
	{ Name = "Candy Canyon", Emoji = "🍭",     Start = 10600, GroundA = Color3.fromRGB(255, 190, 220), GroundB = Color3.fromRGB(250, 172, 210), CliffTop = Color3.fromRGB(255, 240, 250), CliffDirt = Color3.fromRGB(190, 120, 90),  Label = Color3.fromRGB(255, 120, 200), PlainGround = true },
	{ Name = "Blossom Hills", Emoji = "🌸",    Start = 12700, GroundA = Color3.fromRGB(130, 215, 110), GroundB = Color3.fromRGB(115, 200, 95),  CliffTop = Color3.fromRGB(255, 190, 215), CliffDirt = Color3.fromRGB(150, 110, 80),  Label = Color3.fromRGB(255, 160, 200), PlainGround = true },
	{ Name = "Crystal Cliffs", Emoji = "💎",   Start = 15000, GroundA = Color3.fromRGB(235, 240, 255), GroundB = Color3.fromRGB(215, 225, 250), CliffTop = Color3.fromRGB(190, 225, 255), CliffDirt = Color3.fromRGB(185, 208, 240), Label = Color3.fromRGB(160, 210, 255), PlainGround = true }, -- pre-S24 S19-3: cliff dirt was lilac (205, 195, 235)
	{ Name = "Rainbow Falls", Emoji = "🌈",    Start = 17500, GroundA = Color3.fromRGB(110, 220, 200), GroundB = Color3.fromRGB(95, 205, 185),  CliffTop = Color3.fromRGB(120, 230, 140), CliffDirt = Color3.fromRGB(130, 170, 210), Label = Color3.fromRGB(120, 255, 200), PlainGround = true },
	{ Name = "Clockwork Garden", Emoji = "⏰", Start = 20200, GroundA = Color3.fromRGB(170, 210, 120), GroundB = Color3.fromRGB(152, 195, 105), CliffTop = Color3.fromRGB(230, 190, 90),  CliffDirt = Color3.fromRGB(170, 120, 70),  Label = Color3.fromRGB(255, 200, 80),  PlainGround = true },
	{ Name = "Storm Plateau", Emoji = "⚡",    Start = 23100, GroundA = Color3.fromRGB(205, 205, 155), GroundB = Color3.fromRGB(188, 188, 138), CliffTop = Color3.fromRGB(225, 195, 145), CliffDirt = Color3.fromRGB(190, 140, 100), Label = Color3.fromRGB(255, 240, 90),  PlainGround = true },
	{ Name = "Golden Ruins", Emoji = "👑",     Start = 26200, GroundA = Color3.fromRGB(120, 200, 90),  GroundB = Color3.fromRGB(105, 185, 80),  CliffTop = Color3.fromRGB(240, 215, 150), CliffDirt = Color3.fromRGB(210, 170, 110), Label = Color3.fromRGB(255, 215, 60),  PlainGround = true },
	{ Name = "Moon Meadow", Emoji = "🌙",      Start = 29500, GroundA = Color3.fromRGB(205, 215, 232), GroundB = Color3.fromRGB(188, 200, 220), CliffTop = Color3.fromRGB(232, 238, 248), CliffDirt = Color3.fromRGB(160, 174, 196), Label = Color3.fromRGB(170, 215, 255), PlainGround = true }, -- pre-S24 S19-3: silver-blue moon ground instead of lavender
	{ Name = "Asteroid Reef", Emoji = "🪐",    Start = 33000, GroundA = Color3.fromRGB(130, 220, 130), GroundB = Color3.fromRGB(115, 205, 115), CliffTop = Color3.fromRGB(180, 200, 255), CliffDirt = Color3.fromRGB(140, 160, 190), Label = Color3.fromRGB(130, 190, 255), PlainGround = true }, -- pre-S24 S19-3: cliff dirt was lilac (150, 140, 190)
	{ Name = "Dreamland", Emoji = "💤",        Start = 36700, GroundA = Color3.fromRGB(175, 238, 185), GroundB = Color3.fromRGB(158, 226, 170), CliffTop = Color3.fromRGB(255, 238, 170), CliffDirt = Color3.fromRGB(250, 170, 130), Label = Color3.fromRGB(255, 150, 200), PlainGround = true }, -- pre-S24 S19-6: pastel mint ground, yellow and peach cliffs (was pale pink-lavender) so the blue Sleeping Creature stands out
	{ Name = "Genesis Grove", Emoji = "🌳",    Start = 40600, GroundA = Color3.fromRGB(120, 225, 90),  GroundB = Color3.fromRGB(100, 210, 75),  CliffTop = Color3.fromRGB(255, 225, 120), CliffDirt = Color3.fromRGB(160, 120, 70),  Label = Color3.fromRGB(255, 235, 120), PlainGround = true },
}

----------------------------------------------------------------------
-- SEEDS (S1: replaced the wrecking balls). Bought at the Seed Shop stall on your plot.
-- Luck makes rarer plants more likely. S3: the throw's luck is this Luck x the
-- Perfect bonus x the zone LUCK on screen; how much that helps is in Config.Rolls.
-- You can buy any seed you can afford, without buying the one before it.
-- Size = how big it is (times Config.Map.BallBaseDiameter).
-- Rarity = the colour tag on its shop card (uses Config.Rarities).
-- Look = how it's drawn: "Plain", "Sprout", "Golden", "Crystal", "Cosmic".
-- Trail = colour of the streak behind it in flight.
-- S5: every seed also stands on its own stand beside the throw strip
-- (Config.SeedStands), and the Seed Shop shows its plant odds (Config.SeedShop).
----------------------------------------------------------------------
-- Playtest 2026-11-18 (Selim: "the prices for seeds jump up in a crazy manner"): the old
-- prices jumped x17, x30, x40, x158,000, x460, x1,500, x3.9M, x10 ... at random. Now each
-- seed costs a bigger step than the one before, and the step always grows:
-- x17, x25, x28, x86, x500, x1.3K, x3K, x7.9K, x21K, x55K, x109K, x417K, x1.5M
-- (later zones pay about 1,000x more each, so late seeds need big steps). The pretend
-- player buys them at about 1, 2, 3.5, 7, 16, 34, 60, 90, 133, 194, 275, 461, 692 and
-- 1,208 minutes: each wait about 1.4x to 2.3x the one before (tools/playtest_fixes_test.luau).
-- If you change a price, keep each step bigger than the one before it.
Config.Seeds = {
	{ Name = "Basic Seed",   Luck = 1,   Size = 1,    Price = 0,      Rarity = "Common",    Look = "Plain",   Color = Color3.fromRGB(165, 110, 65),  Trail = Color3.fromRGB(255, 255, 255) },
	{ Name = "Sprouty Seed", Luck = 1.5, Size = 1.1,  Price = 60,     Rarity = "Uncommon",  Look = "Sprout",  Color = Color3.fromRGB(125, 205, 75),  Trail = Color3.fromRGB(200, 255, 160) },
	{ Name = "Golden Seed",  Luck = 2,   Size = 1.2,  Price = 1000,   Rarity = "Rare",      Look = "Golden",  Color = Color3.fromRGB(255, 200, 50),  Trail = Color3.fromRGB(255, 235, 130) },
	{ Name = "Crystal Seed", Luck = 3,   Size = 1.35, Price = 25e3,  Rarity = "Epic",      Look = "Crystal", Color = Color3.fromRGB(140, 215, 255), Trail = Color3.fromRGB(205, 240, 255) },
	{ Name = "Cosmic Seed",  Luck = 5,   Size = 1.5,  Price = 700e3, Rarity = "Legendary", Look = "Cosmic",  Color = Color3.fromRGB(165, 115, 255), Trail = Color3.fromRGB(255, 175, 240) },
	-- S17: ten more seeds. S23: each has its own Look (drawn in SeedLooks)
	{ Name = "Ember Seed", Luck = 8, Size = 1.6, Price = 60e6, Rarity = "Mythical", Look = "Ember", Color = Color3.fromRGB(255, 110, 50), Trail = Color3.fromRGB(255, 180, 90) },
	{ Name = "Frostbite Seed", Luck = 12, Size = 1.65, Price = 30e9, Rarity = "Mythical", Look = "Frostbite", Color = Color3.fromRGB(150, 220, 255), Trail = Color3.fromRGB(230, 250, 255) },
	{ Name = "Harvest Seed", Luck = 18, Size = 1.7, Price = 40e12, Rarity = "Divine", Look = "Harvest", Color = Color3.fromRGB(240, 150, 50), Trail = Color3.fromRGB(255, 210, 120) },
	{ Name = "Pearl Seed", Luck = 27, Size = 1.75, Price = 120e15, Rarity = "Divine", Look = "Pearl", Color = Color3.fromRGB(240, 240, 255), Trail = Color3.fromRGB(150, 230, 240) },
	{ Name = "Candy Seed", Luck = 40, Size = 1.8, Price = 950e18, Rarity = "Prismatic", Look = "Candy", Color = Color3.fromRGB(255, 130, 200), Trail = Color3.fromRGB(255, 220, 240) },
	{ Name = "Geode Seed", Luck = 60, Size = 1.85, Price = 20e24, Rarity = "Cosmic", Look = "Geode", Color = Color3.fromRGB(170, 120, 230), Trail = Color3.fromRGB(220, 200, 255) },
	{ Name = "Thunder Seed", Luck = 90, Size = 1.9, Price = 1.1e30, Rarity = "Celestial", Look = "Thunder", Color = Color3.fromRGB(255, 230, 80), Trail = Color3.fromRGB(255, 250, 190) },
	{ Name = "Moon Seed", Luck = 135, Size = 1.95, Price = 120e33, Rarity = "Eternal", Look = "Moon", Color = Color3.fromRGB(210, 210, 240), Trail = Color3.fromRGB(240, 240, 255) },
	{ Name = "Dream Seed", Luck = 200, Size = 2.0, Price = 50e39, Rarity = "Infinite", Look = "Dream", Color = Color3.fromRGB(255, 170, 230), Trail = Color3.fromRGB(200, 220, 255) },
	{ Name = "Genesis Seed", Luck = 300, Size = 2.05, Price = 75e45, Rarity = "Secret", Look = "Genesis", Color = Color3.fromRGB(255, 225, 110), Trail = Color3.fromRGB(255, 255, 220) },
}

-- Seed Shop, pedestal and toasts (M4, renamed in S1)
Config.Shop = {
	PedestalDim = 0.55, -- how see-through the next seed on its pedestal is while you can't afford it (0 = solid)
	ToastSeconds = 6, -- "NEW SEED UNLOCKED!" and "NEW EQUIPMENT!" stay on screen this long
	PromptDistance = 12, -- how close you must be to open the Seed Shop or use the UPGRADE banner
}

-- S5: SEED STANDS. One stand per seed in a row beside the throw strip (right of
-- the walkway, looking down the valley), so the next seed is always in sight.
-- Walk up to a stand and press its prompt: a seed you own gets equipped, one
-- you can afford gets bought (and equipped), otherwise it tells you the price.
-- Positions are studs from the middle of the valley edge (X = sideways, Z = negative is back from the edge).
Config.SeedStands = {
	FirstX = 22, -- the Basic Seed's stand
	Spacing = 8, -- studs between stands (keep >= TopSize + 2 so they don't touch)
	Z = -17, -- how far back from the valley edge the row stands (the throw strip ends at -10)
	BaseSize = 5, -- stand width
	BaseHeight = 3, -- stand height (the seed floats just above)
	SeedMaxSize = 4, -- the seed on a stand is never bigger than this (studs)
	PromptDistance = 9, -- how close you must be to use a stand
	LockedDim = 0.55, -- how see-through a seed you can't afford yet looks (0 = solid)
}

-- S5: SEED SHOP ODDS. The shop shows, for every seed, the chance of each plant
-- and rarity in a zone (GameMath.seedOdds). The server uses exactly the same
-- maths for the real roll. Odds are shown for a normal throw that stops at the
-- start of the zone (LUCK 1.00X), and "up to" for a Perfect throw at the end of
-- the zone (Config.Flight.LuckEnd).
Config.SeedShop = {
	ShowBestCase = true, -- also show the "up to" odds (Perfect + end of zone)
	MinShownChance = 0.0001, -- chances below this show as "<0.01%"
}

-- S5 presentation only. Prices, rewards and real roll weights remain above.
Config.SeedShopArt = {
	UpdateSeconds = 0.12,
	AnimateDistance = 100,
	BobHeight = 0.22,
	BobSpeed = 2.4,
	TurnSpeed = 0.35,
	NextLift = 0.3,
	LabelDistance = 85,
	NextDistance = 150,
	FeedbackSeconds = 2,
	LockedColor = Color3.fromRGB(157, 171, 153),
	OwnedColor = Color3.fromRGB(87, 180, 221),
	EquippedColor = Color3.fromRGB(106, 203, 69),
	NextColor = Color3.fromRGB(255, 209, 67),
	StandWood = Color3.fromRGB(186, 126, 65),
	StandSoil = Color3.fromRGB(111, 75, 47),
	StandTrim = Color3.fromRGB(245, 218, 156),
	RingExtra = 1.4,
	RimExtra = 0.5,
	RimHeight = 0.45,
	LabelWidth = 146,
	LabelHeight = 25,
	NextLabelWidth = 154,
	CardTop = 88, CardWidth = 230,
	OddsHeadingHeight = 24,
	OddsRowHeight = 25,
	ActionHeight = 48,
	CardBottom = 16,
	PanelHeader = 56,
	ZoneHeight = 48,
	HelpHeight = 38,
	PanelMaxWidth = 620,
	PanelMaxHeight = 560,
 ShopBackground = Color3.fromRGB(31, 29, 37),
 ShopHeader = Color3.fromRGB(203, 37, 205),
 ShopCard = Color3.fromRGB(179, 178, 190),
 ShopOutline = Color3.fromRGB(24, 22, 29),
 ShopText = Color3.fromRGB(255, 252, 255),
 ShopBuy = Color3.fromRGB(99, 242, 35),
 ShopLocked = Color3.fromRGB(221, 27, 49),
 ShopEquipped = Color3.fromRGB(82, 80, 91),
 ShopSelected = Color3.fromRGB(169, 255, 101),
 CardTitleHeight = 36, CardPreviewTop = 54, CardPreviewBottom = 126,
 CardScrollInset = 14, CardActionInset = 12,
	CloseDistance = 40,
	-- S23: every seed card moves its own way (by seed number). Styles: "Float" (slow bob
	-- and turn), "Hop" (bounces and squashes), "Spin" (turns fast), "Wobble" (rocks side
	-- to side), "Flip" (a full flip now and then).
	Idle = { "Float", "Hop", "Spin", "Wobble", "Float", "Hop", "Wobble", "Flip", "Float", "Hop", "Spin", "Flip", "Float", "Wobble", "Spin" },
	IdleSpeed = 1, -- 2 = everything moves twice as fast
	-- trail preview: dots in the seed's Trail colour streaming out behind it
	TrailDots = 7, TrailSize = 18, TrailSpeed = 0.7, TrailLength = 0.55, -- length = share of the card's width
	-- the next seed to buy: a gold glow that pulses, a NEXT! tag and a bigger hop
	NextGlow = Color3.fromRGB(255, 210, 60), NextGlowPulse = 2.4, NextHop = 0.18, NextTag = "NEXT!",
	-- odds browser (the ODDS button on each card)
	OddsButtonWidth = 72, OddsButtonHeight = 44,
	OddsChipWidth = 150, OddsChipHeight = 44, OddsListRowHeight = 46,
	OddsUnknownName = "???", -- plants you haven't found show this instead of their name
}

----------------------------------------------------------------------
-- SEED TOSS TRAINERS (distance training; M4 crank stations, renamed in S6).
-- Like TFFA's pull-up bar: each plot has ONE trainer that upgrades in place
-- (no row of locked trainers). The next one's name, price and XP per rep float
-- on the UPGRADE sign beside it, and "NEW EQUIPMENT!" pops up once you can
-- afford it. Each one throws a bigger seed at a bigger dummy (Scale).
-- XpPerRep = XP for every seed you toss. Wheel / Frame / Ring = colours.
----------------------------------------------------------------------
Config.CrankStations = {
	{ Name = "Acorn Toss",       XpPerRep = 1,  Price = 0,       Scale = 1,    Wheel = Color3.fromRGB(196, 140, 78),  Frame = Color3.fromRGB(150, 98, 52),   Ring = Color3.fromRGB(120, 230, 90) },
	{ Name = "Pinecone Toss",    XpPerRep = 3,  Price = 50,      Scale = 1.1,  Wheel = Color3.fromRGB(170, 175, 185), Frame = Color3.fromRGB(120, 125, 135), Ring = Color3.fromRGB(90, 200, 255) },
	{ Name = "Coconut Toss",     XpPerRep = 8,  Price = 2000,    Scale = 1.2,  Wheel = Color3.fromRGB(215, 225, 240), Frame = Color3.fromRGB(80, 140, 220),  Ring = Color3.fromRGB(150, 130, 255) },
	{ Name = "Pumpkin Toss",     XpPerRep = 20, Price = 90000,   Scale = 1.35, Wheel = Color3.fromRGB(255, 205, 60),  Frame = Color3.fromRGB(230, 150, 40),  Ring = Color3.fromRGB(255, 200, 60) },
	{ Name = "Giant Melon Toss", XpPerRep = 50, Price = 14e6, Scale = 1.5,  Wheel = Color3.fromRGB(245, 240, 225), Frame = Color3.fromRGB(220, 60, 60),   Ring = Color3.fromRGB(255, 90, 90) },
	-- S17: ten more trainers (they reuse the five trainer seed models until S22 builds each one)
	{ Name = "Pineapple Toss", XpPerRep = 82, Price = 3.8e9, Scale = 1.55, Wheel = Color3.fromRGB(255, 215, 70), Frame = Color3.fromRGB(140, 170, 50), Ring = Color3.fromRGB(255, 230, 90) },
	{ Name = "Jackfruit Toss", XpPerRep = 134, Price = 46e9, Scale = 1.6, Wheel = Color3.fromRGB(180, 210, 80), Frame = Color3.fromRGB(110, 150, 50), Ring = Color3.fromRGB(190, 255, 110) },
	{ Name = "Ice Boulder Toss", XpPerRep = 219, Price = 42e12, Scale = 1.65, Wheel = Color3.fromRGB(210, 240, 255), Frame = Color3.fromRGB(120, 180, 230), Ring = Color3.fromRGB(150, 230, 255) },
	{ Name = "Lava Rock Toss", XpPerRep = 358, Price = 62e15, Scale = 1.7, Wheel = Color3.fromRGB(140, 110, 110), Frame = Color3.fromRGB(230, 90, 50), Ring = Color3.fromRGB(255, 140, 60) },
	{ Name = "Giant Gumball Toss", XpPerRep = 820, Price = 670e18, Scale = 1.75, Wheel = Color3.fromRGB(255, 120, 190), Frame = Color3.fromRGB(240, 240, 255), Ring = Color3.fromRGB(255, 150, 220) },
	{ Name = "Geode Toss", XpPerRep = 1120, Price = 1.1e27, Scale = 1.8, Wheel = Color3.fromRGB(175, 130, 235), Frame = Color3.fromRGB(110, 80, 170), Ring = Color3.fromRGB(200, 160, 255) },
	{ Name = "Gear Toss", XpPerRep = 1250, Price = 14e30, Scale = 1.85, Wheel = Color3.fromRGB(225, 180, 90), Frame = Color3.fromRGB(150, 110, 60), Ring = Color3.fromRGB(255, 215, 110) },
	{ Name = "Meteor Toss", XpPerRep = 1500, Price = 17e33, Scale = 1.9, Wheel = Color3.fromRGB(160, 150, 170), Frame = Color3.fromRGB(255, 150, 70), Ring = Color3.fromRGB(255, 190, 110) },
	{ Name = "Moon Rock Toss", XpPerRep = 2050, Price = 35e39, Scale = 1.95, Wheel = Color3.fromRGB(225, 225, 240), Frame = Color3.fromRGB(160, 160, 200), Ring = Color3.fromRGB(220, 220, 255) },
	{ Name = "World Seed Toss", XpPerRep = 2810, Price = 53e42, Scale = 2.0, Wheel = Color3.fromRGB(130, 220, 100), Frame = Color3.fromRGB(255, 215, 90), Ring = Color3.fromRGB(255, 240, 140) },
}

----------------------------------------------------------------------
-- CRANK POWER (distance), trained at your crank station (M4).
-- Max range in studs = RangeBase + Crank Power x RangePerPower.
-- Crank Power = StartPower + (Level - 1) x PowerPerLevel.
-- XP to go from level N to N+1 = XpBase x XpGrowth^(N-1) + XpPerLevel x (N-1)
--   + XpQuad x (N-1)^2, rounded.
-- S22 targets (tools/s17_test.luau checks them, +-20%; Selim 2026-11-17: slower start,
-- each zone a bit longer than the one before): Berry 1:30, Cactus 5:30, Jungle 12:30,
-- Frost 22, Lava 34, Sky 49, then 67 / 90 min, 2 / 2.7 / 3.5 / 4.5 / 6 / 8 / 11 / 15 /
-- 20 / 28 / 40 hours to zones 8-20. (S17 was Berry 0:45, Cactus 2:30, Jungle 5, Frost 9.) The pacing simulator (tools/pacing.luau)
-- plays a normal player: train, throw, place the plant, buy upgrades.
-- To make zones come later, raise XpPerLevel or XpQuad; sooner, lower them.
-- Each level adds 20 studs of max range up to level 283, then 8, then 4 (PowerSteps).
----------------------------------------------------------------------
Config.Crank = {
	StartPower = 20, -- Crank Power every new player starts with (level 1)
	RangeBase = 80, -- A1: was 120
	RangePerPower = 4, -- A1: was 5. Max range at the start: 80 + 20 x 4 = 160 studs
	PowerPerLevel = 5, -- "LEVEL UP! Crank Power +5"
	XpBase = 6, -- S22: was 5 (S6), 20 (A1). x1.2 with XpPerLevel and XpQuad to make up for crit reps (Config.Training.CritChance)
	XpGrowth = 1.00076, -- S17: was 1.04 (A1). Each level needs this many times more XP than the one before
	XpPerLevel = 1.308, -- S22: was 1.09 (S17), 4 (S6). Plus this much more XP per level. Main pacing knob
	MaxLevel = 7600, -- S17: was 300. About level 7,300 throws past the end of the 45,000-stud valley with a Green shot
	-- S17: from FromLevel on, each level adds PerLevel Throw Power instead of PowerPerLevel
	-- (Sky Garden and later zones are long, so more, smaller levels keep training lively).
	PowerSteps = { { FromLevel = 284, PerLevel = 2 }, { FromLevel = 3441, PerLevel = 1 } }, -- S17: Sky Garden on, levels come faster but add less range
	XpQuad = 0.01068, -- S22: was 0.0089 (S17). + this x (level - 1)^2 more XP per level
	-- S22 (Selim: early zones came too fast): early levels need more XP. Level 1 needs
	-- (1 + Extra) times the XP above; the extra fades away evenly and is gone at FadeLevel
	-- (Curve 1 = evenly; above 1 fades faster at first). Pretend player with these numbers:
	-- Berry 1:40, Cactus 5:30, Jungle 12, Frost 22, Lava 30, Sky 42, Autumn 66 min,
	-- then zones 9-20 as before (about 1.5 h, 2.2 h ... 43 h). More Extra = early zones later.
	XpEarly = { Extra = 1.45, FadeLevel = 500, Curve = 1 },
}

-- Training at your crank station (M4). Walk onto the ring to start; STOP or walk off to end.
Config.Training = {
	-- One rep = one seed tossed at the dummy. S6: about 2 reps a second like TFFA's
	-- pull-up bar (was 1 per second), and faster as Throw Power rises.
	RepSecondsSlow = 0.5, -- seconds per rep at the starting Throw Power
	RepSecondsFast = 0.3, -- seconds per rep at FastAtPower Throw Power or more
	FastAtPower = 330,
	-- S10: true = you can train while holding a plant (Selim, 2026-11-16).
	-- false = the old rule: put your plant away first ("Hands full!").
	AllowWhileHolding = true,
	RingSlack = 1.5, -- you still count as on the station this many studs outside its ring
	-- 2026-11-19 (Selim: "make training idle so players who AFK on it don't get disconnected"):
	-- 0 = training never stops for being away (was 15 minutes). Any other number = it
	-- stops after that many minutes with no touches or key presses.
	AfkMinutes = 0,
	-- 2026-11-19: keep AFK trainers in the game. Roblox kicks anyone idle for 20 minutes
	-- and games can't stop that, so (AntiIdle) once Roblox has counted a trainer idle for
	-- RejoinIdleMinutes, the server saves and moves them to a fresh server, straight back
	-- onto their trainer, where training starts again by itself.
	AntiIdle = true,
	RejoinIdleMinutes = 17, -- under Roblox's 20 minute kick
	RejoinNotice = "Still training while you're away!",

	-- 2x boost bubbles
	-- S6 (Selim): shorter boosts that come much more often, and they never stack.
	BubbleEveryMin = 3, -- a bubble pops up every 3 to 5 seconds while training (was 8 to 15)
	BubbleEveryMax = 5,
	BubbleSeconds = 3, -- tap it within this long, then it fades
	BubbleSize = 124, -- pixels
	BoostMultiplier = 2, -- tapping one doubles XP per rep...
	BoostSeconds = 3, -- ...for this long (was 10). Tapping another while 2x runs keeps 2x
	-- and restarts this timer; it never goes to 4x.
	TapTolerance = 0.4, -- extra seconds allowed for lag when tapping a bubble

	LevelUpSeconds = 2.2, -- the "LEVEL UP!" popup stays this long

	-- S22: CRIT REPS. The server rolls each rep: this share of reps give CritMultiplier x XP
	-- and show "x5 REP!" with a burst. (The pacing simulator counts them in.)
	CritChance = 0.05,
	CritMultiplier = 5,
	-- S22: MILESTONE LEVELS. Every this many levels: a big banner, confetti and a cheer.
	MilestoneEvery = 25,
}

----------------------------------------------------------------------
-- THE THROW (M2, reworked in S1: thrown by hand, free flight, live counters)
----------------------------------------------------------------------
Config.Launch = {
	-- The meter. Positions go from 0 (bottom) to 1 (top).
	MeterCycleSeconds = 1.65, -- one full trip bottom -> top -> bottom. Playtest 2026-11-18 (Selim: a touch faster, harder): was 1.8.
	MinAimSeconds = 0.35, -- can't throw sooner than this after the meter appears
	-- Playtest 2026-11-19 (Selim: "non-Perfect throws are too unforgiving, at my level you throw
	-- a whole zone less far; Perfect is for max luck, not max distance" and "anything below a
	-- GREAT should decrease the distance and luck, but not by a HUGE margin"): GREAT and PERFECT
	-- go the full range; below GREAT loses a little distance AND a little luck. Perfect is the
	-- luck shot (Perfect.LuckMultiplier). Power = share of max range; the full range is GREAT's
	-- 0.95 (kept, so pacing is unchanged), and below it 0.80 / 0.87 / 0.93 of that. Was Red 0.30,
	-- Orange 0.55, Yellow 0.75, Green 0.95, Perfect 1.10. LuckMultiplier = x the throw's luck.
	Zones = { -- bottom to top.
		{ Name = "Red",    From = 0,    To = 0.35, Power = 0.76, LuckMultiplier = 0.7, Word = "WEAK",  Color = Color3.fromRGB(235, 60, 60) },
		{ Name = "Orange", From = 0.35, To = 0.60, Power = 0.83, LuckMultiplier = 0.8, Word = "OKAY",  Color = Color3.fromRGB(255, 150, 40) },
		{ Name = "Yellow", From = 0.60, To = 0.78, Power = 0.88, LuckMultiplier = 0.9, Word = "GOOD",  Color = Color3.fromRGB(255, 220, 50) },
		{ Name = "Green",  From = 0.78, To = 1.00, Power = 0.95, LuckMultiplier = 1,   Word = "GREAT!", Color = Color3.fromRGB(90, 220, 70) },
	},
	-- Perfect: S10 (Selim): only the very top of the meter, the last moment before
	-- the marker turns back down (TFFA style). An earlier green hit is GREAT!, never
	-- PERFECT. From = how far up it starts (To stays 1 = the top); 0.93 keeps the
	-- window about as long as the old one (0.13 s per pass). Power 1.10 = 110% of
	-- max range; "PERFECT! +X POWER" shows how many studs that adds over a Green throw.
	-- LuckMultiplier: a Perfect throw's luck is the seed's Luck x this.
	-- Playtest 2026-11-18 (Selim: "too easy to get a perfect +20, in TFFA it's harder"): From
	-- 0.93 -> 0.96, so the window is 0.072 s per pass (was 0.126 s), about 4 frames at 60 fps.
	-- 0.97 = harder still (0.054 s), 0.95 = a little easier (0.09 s).
	-- Then the meter got a touch faster (MeterCycleSeconds 1.8 -> 1.65): 0.066 s per pass.
	Perfect = { From = 0.96, To = 1.00, Power = 0.95, LuckMultiplier = 1.5, Word = "PERFECT!", Color = Color3.fromRGB(255, 200, 30) },
	-- 2026-11-19: the line that slides off the marker after the tap. A Perfect shows its luck
	-- ("x1.5 LUCK", %s = Perfect.LuckMultiplier); other throws show nothing (no "+N POWER" any
	-- more: the meter doesn't change the distance). PowerText = true brings "+N POWER" back.
	PerfectLuckText = "x%s LUCK",
	PowerText = false,
	-- S10: the meter's number, +0 at the bottom up to +MeterValueMax. It shows
	-- MeterValueMax (+20) only inside the Perfect window, so "+20" and PERFECT always
	-- agree (LaunchMath.meterValue; the server sends it with each throw).
	MeterValueMax = 20,
	GuaranteedPerfectShots = 2, -- a new player's first throws always land Perfect
	PerfectShake = 0.5, -- S1: small screen shake (studs) the moment you hit PERFECT

	-- No throw button: "TAP TO THROW!" shows under the character and you tap anywhere.
	TapText = "TAP TO THROW!",
	TapTextX = 0.5, TapTextY = 0.72, -- where on screen (0..1 across, 0..1 down)

	-- How the meter looks (copied from Throw Food For Animals after the M3 playtest)
	Meter = { -- S15: drawn like Throw Food For Animals (clean soft pill). Timing is in Zones/Perfect.
		X = 0.62, Y = 0.44, -- where on screen (0..1 across, 0..1 down)
		Width = 54, -- pixels
		Height = 0.5, -- share of the screen height
		MaxHeight = 400, -- ...but never taller than this (pixels)
		Outline = 5, -- thickness of the dark outline
		Segments = 6, -- equal segments split by dark lines (TFFA: 6)
		LineThickness = 4,
		LineTransparency = 0,
		-- the soft fade, top (0) to bottom (1): { where, colour }
		Fade = {
			{ 0, Color3.fromRGB(118, 232, 72) },
			{ 0.3, Color3.fromRGB(190, 236, 70) },
			{ 0.55, Color3.fromRGB(255, 212, 70) },
			{ 0.78, Color3.fromRGB(255, 150, 62) },
			{ 1, Color3.fromRGB(236, 78, 64) },
		},
		FillTransparency = 0,
		GlossX = 0.14, GlossWidth = 0.16, GlossTransparency = 0.7, -- the light stripe down the left side
		CapTransparency = 0.72, -- the lighter top segment
		PerfectTransparency = 1, -- the gold Perfect band: 1 = hidden (like the video), 0 = solid gold
		MarkerHeight = 18,
		MarkerOverhang = 11, -- how far the white marker sticks out on each side
		MarkerOutline = 4,
		BonusWidth = 96, BonusHeight = 40, BonusGap = 12, BonusOutline = 3.5, -- the "+13" beside the marker
		-- after the tap: "+19 POWER" slides off the marker and fades, then the meter shrinks away
		PowerColor = Color3.fromRGB(140, 255, 90),
		PowerWidth = 220, PowerHeight = 34,
		PowerSeconds = 0.75, PowerRise = 26, PowerDrift = 18,
		ShrinkSeconds = 0.22,
		-- the zone word after the tap ("PERFECT!", "GREAT!") sits small under the character and rises
		WordWidth = 0.3, WordHeight = 0.06, WordRise = 0.03, WordSeconds = 0.9,
	},

	-- Lag fairness: the server trusts the phone's tap time only if it is
	-- within this many seconds of what the server expects.
	TapTimeTolerance = 0.15,

	-- S1: the hand throw (playtest 3: rebuilt from the Throw Food For Animals videos).
	-- While aiming you hold the seed ready. Tapping: a white flash, then a beat of
	-- stillness (PERFECT shows, you brace), then a fast snap: twist back, the arm
	-- over the top, lunge and release. The spin is the follow-through after release.
	-- Tap to release takes ThrowPauseSeconds + WindupSeconds.
	-- You can walk along the strip while aiming; only stepping off it cancels.
	-- Playtest 4: after the pause comes a fast spin into a deep crouch, the coil
	-- with the arm stretched back, then the overarm throw (posed against the reference).
	ThrowPauseSeconds = 0.5, -- the still beat after the tap (0 = no pause). The reference holds about 0.6 to 0.9 s.
	WindupSeconds = 0.6, -- the spin, coil and throw, from the end of the pause to the seed leaving your hand. Smaller = faster (try 0.5 to 0.75).
	TapFlash = 0.55, -- how strong the white flash is when you tap (0 = off, 1 = fully white)
	TapFlashSeconds = 0.15, -- how fast it fades
	Slash = { Width = 3, Lifetime = 0.25 }, -- the white slash from your hand: how far past the hand it reaches (studs), how long it lingers (s)
	HeldSeedScale = 0.35, -- size of the seed in your hand (times its full model size). Playtest fix: it was full size, bigger than your head
	-- Playtest 2026-11-18 (Selim: "the seed looks too heavy being thrown"):
	FlightSeedScale = 0.6, -- the seed in the air is this much of its full model size (was 1: a 3 to 6 stud ball, like a boulder)
	ArcFloat = 0.72, -- the arc's shape. Below 1 the seed pops up fast, floats at the top, and glides down
	-- at a shallow angle instead of dropping like a rock (the peak comes at about 38% of the way).
	-- 1 = an even arc; nil = the old drop.
	SeedGrowSeconds = 0.25, -- after it leaves your hand, the seed grows to its flying size over this long (0 = pops straight to full size)
	HideOthersWithin = 6, -- other players closer than this to you on the strip are hidden, so they never block your throw

	-- Flight
	FlightBaseSeconds = 1.3,
	FlightSecondsPerStud = 1 / 320,
	MaxFlightSeconds = 7, -- S1: long throws fly faster so no flight takes longer than this
	-- S17: a throw past zone FlightCapFromZone may fly FlightCapPerZone seconds longer
	-- per extra zone, up to FlightCapMax (zone 20: about 12 s). Server and phones agree
	-- (LaunchMath.flightDuration with Config.Bands).
	FlightCapFromZone = 6,
	FlightCapPerZone = 0.4,
	FlightCapMax = 12,
	-- S17: a tap during a long flight fast-forwards it: once the seed has flown
	-- FastForwardAfter seconds, the server lands it FastForwardSeconds later. The result is the same.
	FastForwardAfter = 2,
	FastForwardSeconds = 0.8,
	ApexBase = 14, -- arc height (studs) = ApexBase + distance x ApexPerStud
	ApexPerStud = 0.14,
	ApexMax = 75, -- playtest 4: long throws never arc higher than this, so the seed skims over the canyon like the reference (was up to 770 studs up, with the valley a thin ribbon far below). A big number = the old high arcs.
	SkipAfterSeconds = 1, -- flight can be skipped after this, if you've reached that zone before
	LandingHoldSeconds = 1.3, -- the distance/LUCK counters stay up this long after the first touch (S2: the camera now stays for the growth reveal, Config.Growth)
	ReloadSeconds = 0.6, -- after the camera comes back, pause before you can throw again
	SendHomeAfterThrow = true, -- S22 (Selim): when the reveal ends you're moved back to your garden gate, plant in hand. false = stay at the throw spot
	SendHomeDelay = 0, -- S22: seconds after the reveal ends (the camera coming back) before the move
	SendHomeIn = 12, -- S22: you land this many studs further into the garden than the join spot, facing in (so the gate sign isn't in the camera's way)

	-- Landing (S2: the bounces and roll are in Config.Landing, the plant growing in Config.Growth)
	CraterSeconds = 3, -- the little dirt patch stays at least this long (and always until the plant has walked off)
	DirtPatch = false, -- S15: the brown dirt square where the seed lands (TFFA has none; true = bring it back)
	CraterSize = 6, -- dirt patch width for the Basic Seed (bigger seeds make bigger patches)
	ShakeNormal = 0.25, -- camera shake when the seed first hits the ground (studs). Playtest 2026-11-18: was 0.5 (a heavy thud)
	ShakePerfect = 0.6, -- playtest 2026-11-18: was 1.2
	ShakeSeconds = 0.5,

	-- Shared throw spot: show other players' seeds?
	-- false = you only ever see your own throws (players on the pad are always hidden from each other).
	ShowOtherPlayersShots = false,

	-- Camera
	-- S1 fix: close over-the-shoulder view while aiming, like the reference (no more slingshot zoom-out)
	AimCameraBack = 9, -- studs behind the player while aiming
	AimCameraUp = 3, -- studs above the player's middle
	AimCameraSide = 1, -- studs to the right
	AimLookAhead = 40, -- looks this far down the valley
	AimLookUp = 1,
	-- The throw camera (playtest 3, from the reference): it stays behind you through
	-- the pause and the snap, creeping in a little (PausePushIn). The moment the seed
	-- leaves your hand it CUTS (no swing) to a close, low, wide shot in front of you,
	-- looking back at you as you follow through, with wind streaks on screen.
	-- After FrontShot.Seconds it cuts straight to chasing the seed.
	PausePushIn = 1.5, -- studs the aim camera creeps closer during the pause
	FrontShot = {
		-- Playtest 4: the front shot cuts in DURING the spin, so you watch the coil and
		-- the throw from the front like the reference, and it holds until a moment
		-- after the seed leaves your hand.
		On = true, -- false = no front shot: go straight from behind you to chasing the seed
		CutAt = 0.24, -- seconds into the spin when the camera cuts to the front
		AfterRelease = 0.22, -- seconds the front shot holds after the seed leaves your hand
		RushBack = 2.5, -- before the cut the camera rushes in to this far behind you...
		RushUp = 2, -- ...and this high (over your shoulder as you sink into the crouch)
		Distance = 7.5, -- studs in front of you when it cuts in (smaller = closer)
		Drift = 1.5, -- studs it slides back while holding, so it's never a still picture
		Up = 1, -- height above your middle (low = more heroic)
		LookUp = 0.3, -- how high on your body it looks (you're crouched, so low)
		Side = -1.5, -- studs to the side, so you're a little off-centre
		Fov = 10, -- how much wider the view is than normal (degrees)
	},
	WindStreaks = 10, -- white wind streaks across the screen during the front shot (0 = off)
	WindStreakSeconds = 0.2, -- how fast each streak flies across
	WindHaze = 0.45, -- the bright white haze at the bottom of the screen in the front shot (0 = off, 1 = solid)
	ThrowFovKick = 10, -- when the camera cuts to chasing the seed, the view starts this much wider (degrees), then settles
	FollowCameraBack = 24, -- studs behind the seed in flight
	FollowCameraUp = 9,
	CameraPerBallSize = 6, -- bigger seeds push the camera back this many studs per extra seed size
}

-- S1: the live counters during a throw (top center), the zone flash, the
-- "Best" flag and the "Next zone in X studs" line after landing.
Config.Flight = {
	LuckStart = 1.00, -- LUCK shown at the start of each zone ("1.00X")...
	LuckEnd = 3.00, -- ...climbing to this at the end of the zone. S3: where the seed stops, this counts in the roll (Config.Rolls).
	LuckCarries = true, -- S10 feel fix: true = luck keeps climbing through every zone (1-3X, then 3-5X, 5-7X ... like TFFA). false = it starts over at LuckStart in each zone (the old way). Counts in the roll too.
	-- S21 (Selim: big numbers, "luck caps at 40 in zone 20, TFFA is hundreds more"):
	-- the LUCK at the END of each zone (zone 1, 2, 3 ...). Each zone climbs evenly from
	-- the end of the one before (zone 1 starts at LuckStart). Used when LuckCarries is on;
	-- remove this list to go back to the old even +2X per zone (41X at zone 20).
	-- How much LUCK really helps the roll is set by Config.Rolls.LuckPower.
	ZoneLuckEnd = { 3, 5, 8, 12, 18, 27, 40, 60, 90, 140, 210, 320, 480, 720, 1100, 1700, 2600, 4000, 6000, 10000 },
	ZoneFlashSeconds = 1.6, -- the big zone name ("BERRY FOREST!") when the seed crosses a zone line
	NextZoneSeconds = 3.5, -- "Next zone in 380 studs" stays this long after landing
	BestFlagHeight = 16, -- the "Best: 2,140" flag at your best throw (only you see it)
	BestFlagSide = 10, -- studs to the side of the seed's path, so it never blocks the view
	BestFlagColor = Color3.fromRGB(255, 215, 50),
}

----------------------------------------------------------------------
-- CRITTERS (M3) / PLANTS (S3)
-- Rarity colours, lowest to highest (the brief's eight). Later worlds add Cosmic, Celestial, Eternal.
----------------------------------------------------------------------
Config.Rarities = {
	{ Id = "Common",    Color = Color3.fromRGB(190, 190, 200) },
	{ Id = "Uncommon",  Color = Color3.fromRGB(100, 220, 80) },
	{ Id = "Rare",      Color = Color3.fromRGB(60, 160, 255) },
	{ Id = "Epic",      Color = Color3.fromRGB(180, 90, 255) },
	{ Id = "Legendary", Color = Color3.fromRGB(255, 190, 40) },
	{ Id = "Mythical",  Color = Color3.fromRGB(255, 70, 110) },
	{ Id = "Divine",    Color = Color3.fromRGB(255, 245, 160) },
	{ Id = "Prismatic", Color = Color3.fromRGB(90, 235, 255) },
	-- S17: five more, used inside the game only (odds, reveal size, luck words).
	-- Players never see these names (S10 rule).
	{ Id = "Cosmic",    Color = Color3.fromRGB(70, 140, 255) },  -- bright blue with star flecks
	{ Id = "Celestial", Color = Color3.fromRGB(255, 240, 200) }, -- warm white and gold halo
	{ Id = "Eternal",   Color = Color3.fromRGB(240, 160, 150) }, -- rose gold
	{ Id = "Infinite",  Color = Color3.fromRGB(255, 130, 230) }, -- colour-cycling (this is its starting colour)
	-- 2026-11-18 more plants: eight more, so every plant in a 15-plant zone has its own.
	-- Players still see only colours and "1 in X" (S10 rule). No purple.
	{ Id = "Luminous",     Color = Color3.fromRGB(255, 170, 50) }, -- blazing orange (not "Radiant": that is a mutation)
	{ Id = "Stellar",      Color = Color3.fromRGB(110, 210, 255) }, -- bright star blue
	{ Id = "Ethereal",     Color = Color3.fromRGB(200, 255, 240) }, -- pearl mint
	{ Id = "Primordial",   Color = Color3.fromRGB(110, 225, 90) }, -- living green
	{ Id = "Supreme",      Color = Color3.fromRGB(255, 80, 80) }, -- ruby red
	{ Id = "Transcendent",  Color = Color3.fromRGB(255, 245, 130) }, -- lemon light
	{ Id = "Godly",        Color = Color3.fromRGB(40, 230, 210) }, -- turquoise
	{ Id = "Omega",        Color = Color3.fromRGB(255, 255, 255) }, -- white, colour-cycling
	{ Id = "Secret",    Color = Color3.fromRGB(255, 215, 40) },  -- gold shatter on white
}
-- Old names that still mean a rarity above (saves and the old critters say "Mythic")
Config.RarityAliases = {
	Mythic = "Mythical",
}

-- S7: MUTATIONS, rolled by the server when a plant grows.
-- Multiplier multiplies the plant's income and sell price.
-- Name is what the card says ("GOLD!"). Id is the saved name: don't change an Id,
-- or plants people already have would lose their mutation.
--
-- The first three can happen on any throw. A plant gets at most one of them
-- (so Gold and Rainbow never stack). Chance is 0..1 (0.1 = 1 in 10).
-- The last three only happen during their weather event (see Config.Weather; the
-- event's Chance decides how often). A weather mutation comes ON TOP of the first
-- kind and both multiply: a Big + Shocked plant earns x2 x x15 = x30.
-- Scale = the plant is drawn this much bigger.
-- S24: RevealLevel = the reveal is at least this big (Config.Growth.Drama levels; 4 =
-- sky flash, a beam everyone sees and a chat line). Look = which permanent plant effect
-- it gets (Config.MutationLooks). Diamond and Galaxy are in the same one-roll group as
-- Rainbow, Gold and Big, so they never stack with them.
Config.Mutations = {
	-- 2026-11-18 economy (Selim: "rare plants and mutations should show a LOT more, like TFFA";
	-- "mutated plants have to feel and look HUGE", picked Giant 3x-5x). Chances raised
	-- (were 1 in 50,000 / 10,000 / 1,000 / 100 / 10) and every mutation is drawn
	-- Scale times bigger (was 1.2x-2x, weather ones none). With a weather mutation on top
	-- the bigger one counts, plus Config.PlantSize.MutationStack.
	-- RevealLevel = the reveal is at least this level, so there's time for the pump-up.
	{ Id = "Galaxy",  Name = "Galaxy",  Multiplier = 100, Chance = 0.0003,  Color = Color3.fromRGB(70, 125, 255), Scale = 5.0, RevealLevel = 4, Look = "Galaxy" }, -- 1 in 3,333 (S24: 1 in 50,000)
	{ Id = "Diamond", Name = "Diamond", Multiplier = 50,  Chance = 0.0015,  Color = Color3.fromRGB(130, 225, 255), Scale = 4.5, RevealLevel = 4, Look = "Diamond" }, -- 1 in 667 (S24: 1 in 10,000)
	{ Id = "Rainbow", Name = "Rainbow", Multiplier = 25, Chance = 0.01, Color = Color3.fromRGB(255, 120, 220), Scale = 4.0, RevealLevel = 2 }, -- 1 in 100 (was 1 in 1,000)
	{ Id = "Golden",  Name = "Gold",    Multiplier = 10, Chance = 0.05,  Color = Color3.fromRGB(255, 200, 40), Scale = 3.4, RevealLevel = 1 }, -- 1 in 20 (was 1 in 100)
	{ Id = "Giant",   Name = "Big",     Multiplier = 2,  Chance = 0.22,  Color = Color3.fromRGB(120, 200, 255), Scale = 3.0, RevealLevel = 1 }, -- about 1 in 5 (was 1 in 10)
	-- weather only
	{ Id = "Wet",     Name = "Wet",     Multiplier = 2,  Weather = "Rain",         Color = Color3.fromRGB(80, 170, 255), Scale = 3.0, RevealLevel = 1 },
	{ Id = "Shocked", Name = "Shocked", Multiplier = 15, Weather = "Thunderstorm", Color = Color3.fromRGB(255, 235, 60), Scale = 3.6, RevealLevel = 1 },
	{ Id = "Starry",  Name = "Starry",  Multiplier = 30, Weather = "MeteorShower", Color = Color3.fromRGB(170, 140, 255), Scale = 4.2, RevealLevel = 2 },
	-- S24: the four new weather events
	{ Id = "Blooming", Name = "Blooming", Multiplier = 8,  Weather = "BloomFestival", Color = Color3.fromRGB(120, 215, 80), Look = "Blooming", Scale = 3.3, RevealLevel = 1 },
	{ Id = "Sugared",  Name = "Sugared",  Multiplier = 20, Weather = "CandyRain",     Color = Color3.fromRGB(255, 110, 175), Look = "Sugared", Scale = 3.8, RevealLevel = 1 },
	{ Id = "Aurora",   Name = "Aurora",   Multiplier = 50, Weather = "AuroraDay",     Color = Color3.fromRGB(60, 215, 185), Look = "Aurora", Scale = 4.5, RevealLevel = 2 },
	{ Id = "Radiant",  Name = "Radiant",  Multiplier = 60, Weather = "GoldenHour",    Color = Color3.fromRGB(255, 165, 35), Look = "Radiant", Scale = 4.7, RevealLevel = 2 },
}

-- S7: WEATHER EVENTS. One at a time, for the whole server. Every GapMin to GapMax
-- seconds one starts (Weight picks which: bigger = more often) and lasts Seconds.
-- While it's on, every plant that grows has a Chance (0..1) of its mutation.
-- A seed thrown during the event still counts if it stops up to GraceSeconds
-- after the event ends (so a throw at the last second isn't wasted).
Config.Weather = {
	Enabled = true,
	GapMin = 12 * 60, -- seconds between events. S24 (Selim): 12 to 18 minutes (was 20 to 30) now there are 7 events
	GapMax = 18 * 60,
	Seconds = 3 * 60, -- how long each event lasts (the brief: 3 minutes)
	GraceSeconds = 8,
	-- Emoji: shown before the name on the countdown banner (S24)
	Events = {
		{ Id = "Rain",         Name = "RAIN",          Emoji = "🌧️", Mutation = "Wet",     Chance = 0.25, Weight = 3, Banner = "RAIN! Throw now for Wet plants!" },
		{ Id = "Thunderstorm", Name = "THUNDERSTORM",  Emoji = "⚡", Mutation = "Shocked", Chance = 0.25, Weight = 2, Banner = "THUNDERSTORM! Throw now for Shocked plants!" },
		{ Id = "MeteorShower", Name = "METEOR SHOWER", Emoji = "☄️", Mutation = "Starry",  Chance = 0.25, Weight = 1, Banner = "METEOR SHOWER! Throw now for Starry plants!" },
		-- S24 (Selim: rarer events give bigger mutations)
		{ Id = "BloomFestival", Name = "BLOOM FESTIVAL", Emoji = "🌸", Mutation = "Blooming", Chance = 0.25, Weight = 3, Banner = "BLOOM FESTIVAL! Throw now for Blooming plants!" },
		{ Id = "CandyRain",     Name = "CANDY RAIN",     Emoji = "🍬", Mutation = "Sugared",  Chance = 0.25, Weight = 2, Banner = "CANDY RAIN! Throw now for Sugared plants!" },
		{ Id = "AuroraDay",     Name = "AURORA DAY",     Emoji = "✨", Mutation = "Aurora",   Chance = 0.25, Weight = 1, Banner = "AURORA DAY! Throw now for Aurora plants!" },
		{ Id = "GoldenHour",    Name = "GOLDEN HOUR",    Emoji = "🌅", Mutation = "Radiant",  Chance = 0.25, Weight = 1, Banner = "GOLDEN HOUR! Throw now for Radiant plants!" },
	},
	-- S24, Studio only: events come in this order (then repeat) so each one can be
	-- playtested. {} = random by Weight, like the real game.
	StudioOrder = { "BloomFestival", "CandyRain", "AuroraDay", "GoldenHour" },
	-- In Roblox Studio only (never in the real game), events come quickly so you can
	-- playtest them: the first one FirstSeconds after you press Play, then a new one
	-- every StudioGapMin to StudioGapMax seconds, each lasting StudioSeconds.
	-- StudioFast = false: Studio uses the real timings above.
	StudioFast = true,
	FirstSeconds = 20,
	StudioGapMin = 60,
	StudioGapMax = 90,
	StudioSeconds = 60,
}

-- S7: LUCK LABELS. The big words over the "1 in 220" when a plant grows (like
-- TFFA's "INSANE LUCK! 1 in 220"). The highest label whose OneIn your odds reach
-- is shown; odds below the first one show no label.
-- IncludeMutations = true: a mutation makes the odds longer (Gold is 1 in 100, so a
-- 1 in 5 plant that comes out Gold shows 1 in 500).
Config.LuckLabels = {
	IncludeMutations = true,
	Tiers = {
		{ Text = "LUCKY!",       OneIn = 10 },
		{ Text = "SUPER LUCKY!", OneIn = 30 },
		{ Text = "MEGA LUCKY!",  OneIn = 80 },
		{ Text = "INSANE LUCK!", OneIn = 200 },
		-- S17: new top labels
		{ Text = "LEGENDARY LUCK!", OneIn = 1000 },
		{ Text = "GODLY LUCK!",     OneIn = 10000 },
		{ Text = "IMPOSSIBLE!",     OneIn = 100000 },
		{ Text = "SECRET!!",        OneIn = 1, Rarity = "Secret" }, -- only ever for a Secret plant (whatever its odds)
	},
}

----------------------------------------------------------------------
-- S3: THE PLANTS. Seven plants in every zone (Band 1 = Sunflower Fields ...
-- 6 = Lava Gardens, 7 = Sky Garden, which is still locked: its seven are ready
-- but never rolled until it opens, see Config.Rolls.LockedBands).
-- Seven plants can't cover eight rarities, so zones 1-3 go Common -> Divine and
-- zones 4-7 go Uncommon -> Prismatic (one plant of each rarity per zone).
-- Income = coins per second while in your garden.
-- Odds = roll weight when a seed stops in that zone (bigger number = more likely).
--   Luck makes the rarer ones more likely (see Config.Rolls).
-- Size = how big the plant is (rarer = a little bigger).
-- Look (drawn by PlantModels): Shape = "Plant", PlantKind = the silhouette,
--   Crown = what's on its head, Body / Accent = its two colours.
----------------------------------------------------------------------
Config.Critters = {
	-- Sunflower Fields
	{ Id = "Piproot", Name = "Piproot", Band = 1, Rarity = "Common", Income = 1, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Carrot", Crown = "Sprig", Body = Color3.fromRGB(255, 150, 40), Accent = Color3.fromRGB(90, 200, 60) },
	{ Id = "Butterbutton", Name = "Butterbutton", Band = 1, Rarity = "Uncommon", Income = 2, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Flower", Crown = "Buttons", Body = Color3.fromRGB(255, 225, 50), Accent = Color3.fromRGB(255, 245, 215) },
	{ Id = "RosyNibble", Name = "Rosy Nibble", Band = 1, Rarity = "Rare", Income = 4, Odds = 80, Size = 1, Shape = "Plant", PlantKind = "Berry", Crown = "Seeds", Body = Color3.fromRGB(240, 60, 85), Accent = Color3.fromRGB(255, 240, 150) },
	{ Id = "CloverCaptain", Name = "Clover Captain", Band = 1, Rarity = "Epic", Income = 8, Odds = 20, Size = 1.1, Shape = "Plant", PlantKind = "Clover", Crown = "Cap", Body = Color3.fromRGB(40, 190, 100), Accent = Color3.fromRGB(150, 240, 190) },
	{ Id = "Honeywheel", Name = "Honeywheel", Band = 1, Rarity = "Legendary", Income = 20, Odds = 4, Size = 1.2, Shape = "Plant", PlantKind = "Sunflower", Crown = "Rays", Body = Color3.fromRGB(255, 200, 30), Accent = Color3.fromRGB(140, 90, 45) },
	{ Id = "TulipTumbler", Name = "Tulip Tumbler", Band = 1, Rarity = "Mythical", Income = 50, Odds = 0.8, Size = 1.3, Shape = "Plant", PlantKind = "Tulip", Crown = "Ribbon", Body = Color3.fromRGB(255, 130, 185), Accent = Color3.fromRGB(190, 160, 255) },
	{ Id = "DawnDuchess", Name = "Dawn Duchess", Band = 1, Rarity = "Divine", Income = 150, Odds = 0.12, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 190, 150), Accent = Color3.fromRGB(255, 205, 60) },
	-- Berry Forest
	{ Id = "BilberryBuddy", Name = "Bilberry Buddy", Band = 2, Rarity = "Common", Income = 10, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Berry", Crown = "Sprig", Body = Color3.fromRGB(80, 100, 230), Accent = Color3.fromRGB(40, 190, 180) },
	{ Id = "ButtonBonnet", Name = "Button Bonnet", Band = 2, Rarity = "Uncommon", Income = 20, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Mushroom", Crown = "Spots", Body = Color3.fromRGB(255, 120, 100), Accent = Color3.fromRGB(255, 245, 215) },
	{ Id = "AcornScout", Name = "Acorn Scout", Band = 2, Rarity = "Rare", Income = 40, Odds = 80, Size = 1, Shape = "Plant", PlantKind = "Acorn", Crown = "Cap", Body = Color3.fromRGB(215, 175, 120), Accent = Color3.fromRGB(160, 90, 50) },
	{ Id = "FernFiddler", Name = "Fern Fiddler", Band = 2, Rarity = "Epic", Income = 80, Odds = 20, Size = 1.1, Shape = "Plant", PlantKind = "Fern", Crown = "Spiral", Body = Color3.fromRGB(170, 235, 60), Accent = Color3.fromRGB(40, 190, 100) },
	{ Id = "BrambleBunch", Name = "Bramble Bunch", Band = 2, Rarity = "Legendary", Income = 200, Odds = 4, Size = 1.2, Shape = "Plant", PlantKind = "Cluster", Crown = "Thorns", Body = Color3.fromRGB(150, 70, 210), Accent = Color3.fromRGB(255, 105, 150) },
	{ Id = "LanternMorel", Name = "Lantern Morel", Band = 2, Rarity = "Mythical", Income = 500, Odds = 0.8, Size = 1.3, Shape = "Plant", PlantKind = "Mushroom", Crown = "Lattice", Body = Color3.fromRGB(255, 175, 40), Accent = Color3.fromRGB(255, 240, 150) },
	{ Id = "ElderbloomSage", Name = "Elderbloom Sage", Band = 2, Rarity = "Divine", Income = 1500, Odds = 0.12, Size = 1.4, Shape = "Plant", PlantKind = "Tree", Crown = "Antlers", Body = Color3.fromRGB(140, 80, 230), Accent = Color3.fromRGB(210, 170, 255) },
	-- Cactus Desert
	{ Id = "PebblePrickle", Name = "Pebble Prickle", Band = 3, Rarity = "Uncommon", Income = 150, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Cactus", Crown = "Thorns", Body = Color3.fromRGB(150, 195, 130), Accent = Color3.fromRGB(255, 245, 215) },
	{ Id = "PearPaddle", Name = "Pear Paddle", Band = 3, Rarity = "Rare", Income = 300, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Paddle", Crown = "Blossom", Body = Color3.fromRGB(50, 215, 200), Accent = Color3.fromRGB(255, 130, 185) },
	{ Id = "DuneDancer", Name = "Dune Dancer", Band = 3, Rarity = "Epic", Income = 600, Odds = 80, Size = 1, Shape = "Plant", PlantKind = "Tumble", Crown = "Ribbon", Body = Color3.fromRGB(240, 210, 150), Accent = Color3.fromRGB(255, 150, 40) },
	{ Id = "AloeAdmiral", Name = "Aloe Admiral", Band = 3, Rarity = "Legendary", Income = 1200, Odds = 17, Size = 1.1, Shape = "Plant", PlantKind = "Aloe", Crown = "Cap", Body = Color3.fromRGB(150, 240, 190), Accent = Color3.fromRGB(50, 180, 130) },
	{ Id = "BarrelBaron", Name = "Barrel Baron", Band = 3, Rarity = "Mythical", Income = 3000, Odds = 4.6, Size = 1.2, Shape = "Plant", PlantKind = "Barrel", Crown = "Ribs", Body = Color3.fromRGB(40, 190, 100), Accent = Color3.fromRGB(255, 225, 50) },
	{ Id = "OasisOracle", Name = "Oasis Oracle", Band = 3, Rarity = "Divine", Income = 7500, Odds = 1.2, Size = 1.3, Shape = "Plant", PlantKind = "Palm", Crown = "Droplets", Body = Color3.fromRGB(40, 170, 120), Accent = Color3.fromRGB(90, 230, 240) },
	{ Id = "SunspineSovereign", Name = "Sunspine Sovereign", Band = 3, Rarity = "Prismatic", Income = 22500, Odds = 0.31, Size = 1.4, Shape = "Plant", PlantKind = "Agave", Crown = "Crown", Body = Color3.fromRGB(255, 205, 60), Accent = Color3.fromRGB(255, 120, 100) },
	{ Id = "MirageMarigold", Name = "Mirage Marigold", Band = 3, Rarity = "Cosmic", Income = 31000, Odds = 0.06, Size = 1.4, Shape = "Plant", PlantKind = "Sunflower", Crown = "Prism", Body = Color3.fromRGB(255, 200, 80), Accent = Color3.fromRGB(60, 220, 210) }, -- 2026-11-18 new (on top)
	-- Tropic Jungle
	{ Id = "CocoCaper", Name = "Coco Caper", Band = 4, Rarity = "Rare", Income = 3000, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Coconut", Crown = "Sprig", Body = Color3.fromRGB(160, 90, 50), Accent = Color3.fromRGB(255, 245, 215) },
	{ Id = "MangoMambo", Name = "Mango Mambo", Band = 4, Rarity = "Epic", Income = 6000, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Mango", Crown = "Ribbon", Body = Color3.fromRGB(255, 150, 40), Accent = Color3.fromRGB(255, 105, 150) },
	{ Id = "Snapleaf", Name = "Snapleaf", Band = 4, Rarity = "Legendary", Income = 12000, Odds = 80, Size = 1, Shape = "Plant", PlantKind = "Flytrap", Crown = "Teeth", Body = Color3.fromRGB(170, 235, 60), Accent = Color3.fromRGB(255, 130, 185) },
	{ Id = "PapayaPaddle", Name = "Papaya Paddle", Band = 4, Rarity = "Mythical", Income = 24000, Odds = 19, Size = 1.1, Shape = "Plant", PlantKind = "Papaya", Crown = "Seeds", Body = Color3.fromRGB(255, 135, 30), Accent = Color3.fromRGB(95, 60, 35) },
	{ Id = "PineapplePirate", Name = "Pineapple Pirate", Band = 4, Rarity = "Divine", Income = 38000, Odds = 5.8, Size = 1.15, Shape = "Plant", PlantKind = "Cone", Crown = "Spikes", Body = Color3.fromRGB(255, 205, 50), Accent = Color3.fromRGB(60, 190, 80) }, -- 2026-11-18 new (in between)
	{ Id = "BromeliaBelle", Name = "Bromelia Belle", Band = 4, Rarity = "Prismatic", Income = 60000, Odds = 1.7, Size = 1.2, Shape = "Plant", PlantKind = "Bromeliad", Crown = "Blossom", Body = Color3.fromRGB(235, 50, 180), Accent = Color3.fromRGB(50, 215, 200) },
	{ Id = "MonsteraMonarch", Name = "Monstera Monarch", Band = 4, Rarity = "Cosmic", Income = 150000, Odds = 0.5, Size = 1.3, Shape = "Plant", PlantKind = "Monstera", Crown = "Crown", Body = Color3.fromRGB(40, 190, 100), Accent = Color3.fromRGB(255, 205, 60) },
	{ Id = "DragonfruitDuke", Name = "Dragonfruit Duke", Band = 4, Rarity = "Celestial", Income = 450000, Odds = 0.16, Size = 1.4, Shape = "Plant", PlantKind = "Dragonfruit", Crown = "Spikes", Body = Color3.fromRGB(255, 130, 185), Accent = Color3.fromRGB(170, 235, 60) },
	{ Id = "RafflesiaRajah", Name = "Rafflesia Rajah", Band = 4, Rarity = "Eternal", Income = 630000, Odds = 0.03, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Spots", Body = Color3.fromRGB(235, 70, 60), Accent = Color3.fromRGB(255, 235, 200) }, -- 2026-11-18 new (on top)
	-- Frost Peaks
	{ Id = "SnowbellSprite", Name = "Snowbell Sprite", Band = 5, Rarity = "Epic", Income = 75000, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Bell", Crown = "Droplets", Body = Color3.fromRGB(250, 252, 255), Accent = Color3.fromRGB(180, 225, 255) },
	{ Id = "IcicleIris", Name = "Icicle Iris", Band = 5, Rarity = "Legendary", Income = 150000, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Iris", Crown = "Spikes", Body = Color3.fromRGB(70, 140, 255), Accent = Color3.fromRGB(210, 170, 255) },
	{ Id = "PinePompom", Name = "Pine Pompom", Band = 5, Rarity = "Mythical", Income = 300000, Odds = 80, Size = 1, Shape = "Plant", PlantKind = "Pine", Crown = "Snow", Body = Color3.fromRGB(40, 190, 180), Accent = Color3.fromRGB(250, 252, 255) },
	{ Id = "CranberryCozy", Name = "Cranberry Cozy", Band = 5, Rarity = "Divine", Income = 600000, Odds = 21, Size = 1.1, Shape = "Plant", PlantKind = "Cluster", Crown = "Scarf", Body = Color3.fromRGB(215, 30, 60), Accent = Color3.fromRGB(255, 130, 185) },
	{ Id = "HollyHopper", Name = "Holly Hopper", Band = 5, Rarity = "Prismatic", Income = 950000, Odds = 6.9, Size = 1.15, Shape = "Plant", PlantKind = "Cluster", Crown = "Sprig", Body = Color3.fromRGB(40, 170, 90), Accent = Color3.fromRGB(235, 50, 60) }, -- 2026-11-18 new (in between)
	{ Id = "GlacierRosette", Name = "Glacier Rosette", Band = 5, Rarity = "Cosmic", Income = 1.5e6, Odds = 2.2, Size = 1.2, Shape = "Plant", PlantKind = "Rosette", Crown = "Crystal", Body = Color3.fromRGB(90, 230, 240), Accent = Color3.fromRGB(250, 252, 255) },
	{ Id = "AuroraOrchid", Name = "Aurora Orchid", Band = 5, Rarity = "Celestial", Income = 3.75e6, Odds = 0.69, Size = 1.3, Shape = "Plant", PlantKind = "Orchid", Crown = "Ribbon", Body = Color3.fromRGB(190, 160, 255), Accent = Color3.fromRGB(150, 240, 190) },
	{ Id = "RimeRegent", Name = "Rime Regent", Band = 5, Rarity = "Eternal", Income = 11.25e6, Odds = 0.24, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crystal", Body = Color3.fromRGB(175, 215, 255), Accent = Color3.fromRGB(140, 80, 230) },
	{ Id = "NorthstarNarcissus", Name = "Northstar Narcissus", Band = 5, Rarity = "Infinite", Income = 16e6, Odds = 0.087, Size = 1.4, Shape = "Plant", PlantKind = "Star", Crown = "Crystal", Body = Color3.fromRGB(230, 245, 255), Accent = Color3.fromRGB(120, 200, 255) }, -- 2026-11-18 new (on top)
	{ Id = "BlizzardBaroness", Name = "Blizzard Baroness", Band = 5, Rarity = "Luminous", Income = 22e6, Odds = 0.015, Size = 1.4, Shape = "Plant", PlantKind = "Orchid", Crown = "Crown", Body = Color3.fromRGB(190, 235, 255), Accent = Color3.fromRGB(255, 255, 255) }, -- 2026-11-18 new (on top)
	-- Lava Gardens
	{ Id = "PepperPeppy", Name = "Pepper Peppy", Band = 6, Rarity = "Legendary", Income = 2.5e6, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Pepper", Crown = "Sprig", Body = Color3.fromRGB(240, 40, 40), Accent = Color3.fromRGB(170, 235, 60) },
	{ Id = "CinderCone", Name = "Cinder Cone", Band = 6, Rarity = "Mythical", Income = 5e6, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Cone", Crown = "Ribs", Body = Color3.fromRGB(210, 105, 70), Accent = Color3.fromRGB(255, 150, 40) },
	{ Id = "AshenArtichoke", Name = "Ashen Artichoke", Band = 6, Rarity = "Divine", Income = 7.1e6, Odds = 80, Size = 0.975, Shape = "Plant", PlantKind = "Rosette", Crown = "Thorns", Body = Color3.fromRGB(150, 150, 140), Accent = Color3.fromRGB(255, 140, 40) }, -- 2026-11-18 new (in between)
	{ Id = "SaffronSpark", Name = "Saffron Spark", Band = 6, Rarity = "Prismatic", Income = 10e6, Odds = 23, Size = 1, Shape = "Plant", PlantKind = "Flower", Crown = "Rays", Body = Color3.fromRGB(255, 150, 40), Accent = Color3.fromRGB(255, 225, 50) },
	{ Id = "MagmaMaraca", Name = "Magma Maraca", Band = 6, Rarity = "Cosmic", Income = 20e6, Odds = 8.2, Size = 1.1, Shape = "Plant", PlantKind = "Melon", Crown = "Lattice", Body = Color3.fromRGB(255, 120, 100), Accent = Color3.fromRGB(255, 200, 30) },
	{ Id = "ObsidianOkra", Name = "Obsidian Okra", Band = 6, Rarity = "Celestial", Income = 50e6, Odds = 2.8, Size = 1.2, Shape = "Plant", PlantKind = "Okra", Crown = "Spikes", Body = Color3.fromRGB(140, 60, 130), Accent = Color3.fromRGB(255, 190, 150) },
	{ Id = "LavaburstLychee", Name = "Lavaburst Lychee", Band = 6, Rarity = "Eternal", Income = 79e6, Odds = 0.98, Size = 1.25, Shape = "Plant", PlantKind = "Berry", Crown = "Droplets", Body = Color3.fromRGB(240, 60, 50), Accent = Color3.fromRGB(255, 220, 80) }, -- 2026-11-18 new (in between)
	{ Id = "PhoenixPetal", Name = "Phoenix Petal", Band = 6, Rarity = "Infinite", Income = 125e6, Odds = 0.38, Size = 1.3, Shape = "Plant", PlantKind = "Lily", Crown = "Wings", Body = Color3.fromRGB(255, 150, 40), Accent = Color3.fromRGB(215, 30, 60) },
	{ Id = "SolsticeSultan", Name = "Solstice Sultan", Band = 6, Rarity = "Luminous", Income = 375e6, Odds = 0.15, Size = 1.4, Shape = "Plant", PlantKind = "Sunflower", Crown = "Crown", Body = Color3.fromRGB(255, 205, 60), Accent = Color3.fromRGB(235, 50, 180) },
	{ Id = "GeyserGourd", Name = "Geyser Gourd", Band = 6, Rarity = "Stellar", Income = 520e6, Odds = 0.056, Size = 1.4, Shape = "Plant", PlantKind = "Melon", Crown = "Cloud", Body = Color3.fromRGB(255, 120, 30), Accent = Color3.fromRGB(250, 250, 250) }, -- 2026-11-18 new (on top)
	{ Id = "MagmaheartMonarch", Name = "Magmaheart Monarch", Band = 6, Rarity = "Ethereal", Income = 730e6, Odds = 0.0076, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Wings", Body = Color3.fromRGB(255, 80, 40), Accent = Color3.fromRGB(255, 215, 60) }, -- 2026-11-18 new (on top)
	-- Sky Garden (S17: open)
	{ Id = "Cloudcot", Name = "Cloudcot", Band = 7, Rarity = "Mythical", Income = 100e6, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Cotton", Crown = "Cloud", Body = Color3.fromRGB(250, 252, 255), Accent = Color3.fromRGB(70, 140, 255) },
	{ Id = "CometCarambola", Name = "Comet Carambola", Band = 7, Rarity = "Divine", Income = 200e6, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Star", Crown = "Ribbon", Body = Color3.fromRGB(255, 225, 50), Accent = Color3.fromRGB(255, 190, 150) },
	{ Id = "KiteKiwi", Name = "Kite Kiwi", Band = 7, Rarity = "Prismatic", Income = 280e6, Odds = 80, Size = 0.975, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(140, 210, 70), Accent = Color3.fromRGB(255, 110, 90) }, -- 2026-11-18 new (in between)
	{ Id = "Moonmallow", Name = "Moonmallow", Band = 7, Rarity = "Cosmic", Income = 400e6, Odds = 24, Size = 1, Shape = "Plant", PlantKind = "Bell", Crown = "Crescent", Body = Color3.fromRGB(210, 170, 255), Accent = Color3.fromRGB(255, 245, 215) },
	{ Id = "NimbusNectar", Name = "Nimbus Nectar", Band = 7, Rarity = "Celestial", Income = 800e6, Odds = 8.9, Size = 1.1, Shape = "Plant", PlantKind = "Pitcher", Crown = "Droplets", Body = Color3.fromRGB(90, 230, 240), Accent = Color3.fromRGB(70, 140, 255) },
	{ Id = "OrbitOlive", Name = "Orbit Olive", Band = 7, Rarity = "Eternal", Income = 2e9, Odds = 3.2, Size = 1.2, Shape = "Plant", PlantKind = "Olive", Crown = "Orbit", Body = Color3.fromRGB(150, 240, 190), Accent = Color3.fromRGB(150, 70, 210) },
	{ Id = "BalloonBloom", Name = "Balloon Bloom", Band = 7, Rarity = "Infinite", Income = 3.2e9, Odds = 1.1, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 90, 90), Accent = Color3.fromRGB(255, 225, 60) }, -- 2026-11-18 new (in between)
	{ Id = "AsterAstronaut", Name = "Aster Astronaut", Band = 7, Rarity = "Luminous", Income = 5e9, Odds = 0.46, Size = 1.3, Shape = "Plant", PlantKind = "Aster", Crown = "Crystal", Body = Color3.fromRGB(190, 160, 255), Accent = Color3.fromRGB(255, 130, 185) },
	{ Id = "PrismParagon", Name = "Prism Paragon", Band = 7, Rarity = "Stellar", Income = 15e9, Odds = 0.18, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Prism", Body = Color3.fromRGB(255, 130, 185), Accent = Color3.fromRGB(70, 230, 255) },
	{ Id = "ZephyrZinnia", Name = "Zephyr Zinnia", Band = 7, Rarity = "Ethereal", Income = 21e9, Odds = 0.074, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 170, 60), Accent = Color3.fromRGB(130, 220, 255) }, -- 2026-11-18 new (on top)
	{ Id = "StratosStrelitzia", Name = "Stratos Strelitzia", Band = 7, Rarity = "Primordial", Income = 29e9, Odds = 0.03, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 140, 30), Accent = Color3.fromRGB(60, 160, 255) }, -- 2026-11-18 new (on top)
	{ Id = "SkyshipSovereign", Name = "Skyship Sovereign", Band = 7, Rarity = "Supreme", Income = 41e9, Odds = 0.0038, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 215, 90), Accent = Color3.fromRGB(90, 190, 255) }, -- 2026-11-18 new (on top)
	-- Autumn Orchard (S17)
	{ Id = "CrabappleCub", Name = "Crabapple Cub", Band = 8, Rarity = "Mythical", Income = 100e9, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Berry", Crown = "Sprig", Body = Color3.fromRGB(225, 50, 50), Accent = Color3.fromRGB(110, 200, 60) },
	{ Id = "MapleTwirl", Name = "Maple Twirl", Band = 8, Rarity = "Divine", Income = 200e9, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Star", Crown = "Wings", Body = Color3.fromRGB(240, 120, 40), Accent = Color3.fromRGB(255, 200, 60) },
	{ Id = "PersimmonPip", Name = "Persimmon Pip", Band = 8, Rarity = "Prismatic", Income = 280e9, Odds = 80, Size = 0.975, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 130, 40), Accent = Color3.fromRGB(90, 160, 60) }, -- 2026-11-18 new (in between)
	{ Id = "GourdGallant", Name = "Gourd Gallant", Band = 8, Rarity = "Cosmic", Income = 400e9, Odds = 24, Size = 1, Shape = "Plant", PlantKind = "Melon", Crown = "Spiral", Body = Color3.fromRGB(255, 170, 50), Accent = Color3.fromRGB(110, 170, 60) },
	{ Id = "ChestnutChamp", Name = "Chestnut Champ", Band = 8, Rarity = "Celestial", Income = 800e9, Odds = 9.4, Size = 1.1, Shape = "Plant", PlantKind = "Acorn", Crown = "Spikes", Body = Color3.fromRGB(150, 90, 50), Accent = Color3.fromRGB(240, 200, 140) },
	{ Id = "HaybaleHazel", Name = "Haybale Hazel", Band = 8, Rarity = "Eternal", Income = 1.3e12, Odds = 3.4, Size = 1.15, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(240, 200, 90), Accent = Color3.fromRGB(150, 95, 50) }, -- 2026-11-18 new (in between)
	{ Id = "PumpkinPaladin", Name = "Pumpkin Paladin", Band = 8, Rarity = "Infinite", Income = 2e12, Odds = 1.3, Size = 1.2, Shape = "Plant", PlantKind = "Melon", Crown = "Ribs", Body = Color3.fromRGB(255, 140, 30), Accent = Color3.fromRGB(255, 230, 110) },
	{ Id = "RussetRegent", Name = "Russet Regent", Band = 8, Rarity = "Luminous", Income = 5e12, Odds = 0.53, Size = 1.3, Shape = "Plant", PlantKind = "Tree", Crown = "Crown", Body = Color3.fromRGB(200, 90, 40), Accent = Color3.fromRGB(255, 205, 60) },
	{ Id = "CornucopiaCob", Name = "Cornucopia Cob", Band = 8, Rarity = "Stellar", Income = 8.7e12, Odds = 0.22, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 210, 60), Accent = Color3.fromRGB(200, 120, 50) }, -- 2026-11-18 new (in between)
	{ Id = "EquinoxElm", Name = "Equinox Elm", Band = 8, Rarity = "Ethereal", Income = 15e12, Odds = 0.09, Size = 1.4, Shape = "Plant", PlantKind = "Tree", Crown = "Orbit", Body = Color3.fromRGB(255, 150, 50), Accent = Color3.fromRGB(80, 140, 255) },
	{ Id = "LanternleafLord", Name = "Lanternleaf Lord", Band = 8, Rarity = "Primordial", Income = 21e12, Odds = 0.037, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 150, 30), Accent = Color3.fromRGB(255, 230, 120) }, -- 2026-11-18 new (on top)
	{ Id = "ScarecrowSunflower", Name = "Scarecrow Sunflower", Band = 8, Rarity = "Supreme", Income = 29e12, Odds = 0.015, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 200, 40), Accent = Color3.fromRGB(200, 90, 50) }, -- 2026-11-18 new (on top)
	{ Id = "HarvestHeartwood", Name = "Harvest Heartwood", Band = 8, Rarity = "Transcendent", Income = 41e12, Odds = 0.0019, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(230, 120, 40), Accent = Color3.fromRGB(255, 200, 60) }, -- 2026-11-18 new (on top)
	-- Coral Lagoon (S17)
	{ Id = "KelpKid", Name = "Kelp Kid", Band = 9, Rarity = "Mythical", Income = 100e12, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Fern", Crown = "Ribbon", Body = Color3.fromRGB(60, 190, 120), Accent = Color3.fromRGB(170, 240, 120) },
	{ Id = "AnemonePuff", Name = "Anemone Puff", Band = 9, Rarity = "Divine", Income = 200e12, Odds = 300, Size = 0.95, Shape = "Plant", PlantKind = "Cluster", Crown = "Spikes", Body = Color3.fromRGB(255, 120, 170), Accent = Color3.fromRGB(255, 220, 120) },
	{ Id = "UrchinBud", Name = "Urchin Bud", Band = 9, Rarity = "Prismatic", Income = 280e12, Odds = 80, Size = 0.975, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 110, 120), Accent = Color3.fromRGB(255, 220, 120) }, -- 2026-11-18 new (in between)
	{ Id = "Shellbloom", Name = "Shellbloom", Band = 9, Rarity = "Cosmic", Income = 400e12, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Bell", Crown = "Seeds", Body = Color3.fromRGB(255, 200, 190), Accent = Color3.fromRGB(250, 250, 255) },
	{ Id = "CoralCrowner", Name = "Coral Crowner", Band = 9, Rarity = "Celestial", Income = 800e12, Odds = 10, Size = 1.1, Shape = "Plant", PlantKind = "Cluster", Crown = "Antlers", Body = Color3.fromRGB(255, 110, 90), Accent = Color3.fromRGB(255, 190, 150) },
	{ Id = "StarfishSprout", Name = "Starfish Sprout", Band = 9, Rarity = "Eternal", Income = 1.3e15, Odds = 3.8, Size = 1.15, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 150, 60), Accent = Color3.fromRGB(255, 235, 180) }, -- 2026-11-18 new (in between)
	{ Id = "PearlpodEmpress", Name = "Pearlpod Empress", Band = 9, Rarity = "Infinite", Income = 2e15, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Pitcher", Crown = "Droplets", Body = Color3.fromRGB(240, 240, 255), Accent = Color3.fromRGB(120, 220, 230) },
	{ Id = "TidecrestMonarch", Name = "Tidecrest Monarch", Band = 9, Rarity = "Luminous", Income = 5e15, Odds = 0.62, Size = 1.3, Shape = "Plant", PlantKind = "Lily", Crown = "Crown", Body = Color3.fromRGB(60, 200, 230), Accent = Color3.fromRGB(250, 252, 255) },
	{ Id = "BubblekelpBard", Name = "Bubblekelp Bard", Band = 9, Rarity = "Stellar", Income = 8.7e15, Odds = 0.26, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(60, 200, 130), Accent = Color3.fromRGB(180, 240, 255) }, -- 2026-11-18 new (in between)
	{ Id = "NebulaNautilus", Name = "Nebula Nautilus", Band = 9, Rarity = "Ethereal", Income = 15e15, Odds = 0.11, Size = 1.4, Shape = "Plant", PlantKind = "Rosette", Crown = "Orbit", Body = Color3.fromRGB(90, 120, 255), Accent = Color3.fromRGB(255, 150, 230) },
	{ Id = "LighthouseLily", Name = "Lighthouse Lily", Band = 9, Rarity = "Primordial", Income = 21e15, Odds = 0.048, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 255, 255), Accent = Color3.fromRGB(240, 70, 70) }, -- 2026-11-18 new (on top)
	{ Id = "ClamshellCountess", Name = "Clamshell Countess", Band = 9, Rarity = "Supreme", Income = 29e15, Odds = 0.02, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 190, 200), Accent = Color3.fromRGB(255, 250, 230) }, -- 2026-11-18 new (on top)
	{ Id = "WhirlpoolWaterlily", Name = "Whirlpool Waterlily", Band = 9, Rarity = "Transcendent", Income = 41e15, Odds = 0.0087, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(40, 190, 220), Accent = Color3.fromRGB(255, 255, 255) }, -- 2026-11-18 new (on top)
	{ Id = "LeviathanLotus", Name = "Leviathan Lotus", Band = 9, Rarity = "Godly", Income = 57e15, Odds = 9.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(30, 170, 200), Accent = Color3.fromRGB(255, 215, 80) }, -- 2026-11-18 new (on top)
	-- Candy Canyon (S17)
	{ Id = "GumdropSprout", Name = "Gumdrop Sprout", Band = 10, Rarity = "Mythical", Income = 100e15, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Berry", Crown = "Sprig", Body = Color3.fromRGB(255, 110, 170), Accent = Color3.fromRGB(130, 230, 120) },
	{ Id = "JellybeanJumper", Name = "Jellybean Jumper", Band = 10, Rarity = "Divine", Income = 140e15, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 90, 120), Accent = Color3.fromRGB(120, 230, 120) }, -- 2026-11-18 new (in between)
	{ Id = "PeppermintPinwheel", Name = "Peppermint Pinwheel", Band = 10, Rarity = "Prismatic", Income = 200e15, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Flower", Crown = "Spiral", Body = Color3.fromRGB(250, 250, 255), Accent = Color3.fromRGB(235, 50, 60) },
	{ Id = "Flossbloom", Name = "Flossbloom", Band = 10, Rarity = "Cosmic", Income = 400e15, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Cotton", Crown = "Cloud", Body = Color3.fromRGB(255, 180, 220), Accent = Color3.fromRGB(170, 220, 255) },
	{ Id = "DonutDaisy", Name = "Donut Daisy", Band = 10, Rarity = "Celestial", Income = 570e15, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 200, 150), Accent = Color3.fromRGB(255, 120, 180) }, -- 2026-11-18 new (in between)
	{ Id = "LollipopLaird", Name = "Lollipop Laird", Band = 10, Rarity = "Eternal", Income = 800e15, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Lotus", Crown = "Spiral", Body = Color3.fromRGB(255, 90, 150), Accent = Color3.fromRGB(255, 230, 120) },
	{ Id = "RockCandyRex", Name = "Rock Candy Rex", Band = 10, Rarity = "Infinite", Income = 2e18, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Rosette", Crown = "Crystal", Body = Color3.fromRGB(150, 220, 255), Accent = Color3.fromRGB(255, 180, 230) },
	{ Id = "TaffyTwister", Name = "Taffy Twister", Band = 10, Rarity = "Luminous", Income = 3.2e18, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 170, 210), Accent = Color3.fromRGB(120, 220, 255) }, -- 2026-11-18 new (in between)
	{ Id = "SherbetComet", Name = "Sherbet Comet", Band = 10, Rarity = "Stellar", Income = 5e18, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Star", Crown = "Ribbon", Body = Color3.fromRGB(255, 170, 90), Accent = Color3.fromRGB(255, 240, 140) },
	{ Id = "CupcakeClover", Name = "Cupcake Clover", Band = 10, Rarity = "Ethereal", Income = 8.7e18, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 140, 180), Accent = Color3.fromRGB(255, 245, 230) }, -- 2026-11-18 new (in between)
	{ Id = "SugarstarSeraph", Name = "Sugarstar Seraph", Band = 10, Rarity = "Primordial", Income = 15e18, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Star", Crown = "Wings", Body = Color3.fromRGB(255, 240, 250), Accent = Color3.fromRGB(255, 205, 60) },
	{ Id = "GingerbreadGuardian", Name = "Gingerbread Guardian", Band = 10, Rarity = "Supreme", Income = 21e18, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(205, 130, 70), Accent = Color3.fromRGB(255, 255, 255) }, -- 2026-11-18 new (on top)
	{ Id = "SundaeSultan", Name = "Sundae Sultan", Band = 10, Rarity = "Transcendent", Income = 29e18, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 230, 200), Accent = Color3.fromRGB(240, 70, 90) }, -- 2026-11-18 new (on top)
	{ Id = "BonbonBaron", Name = "Bonbon Baron", Band = 10, Rarity = "Godly", Income = 41e18, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(150, 90, 60), Accent = Color3.fromRGB(255, 205, 60) }, -- 2026-11-18 new (on top)
	{ Id = "ConfectionColossus", Name = "Confection Colossus", Band = 10, Rarity = "Omega", Income = 57e18, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 130, 190), Accent = Color3.fromRGB(255, 225, 80) }, -- 2026-11-18 new (on top)
	-- Blossom Hills (S17)
	{ Id = "BambooBopper", Name = "Bamboo Bopper", Band = 11, Rarity = "Mythical", Income = 100e18, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Fern", Crown = "Sprig", Body = Color3.fromRGB(120, 200, 90), Accent = Color3.fromRGB(220, 240, 150) },
	{ Id = "MatchaMuffin", Name = "Matcha Muffin", Band = 11, Rarity = "Divine", Income = 140e18, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(140, 200, 100), Accent = Color3.fromRGB(255, 240, 220) }, -- 2026-11-18 new (in between)
	{ Id = "PlumPuff", Name = "Plum Puff", Band = 11, Rarity = "Prismatic", Income = 200e18, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Berry", Crown = "Blossom", Body = Color3.fromRGB(170, 90, 200), Accent = Color3.fromRGB(255, 190, 220) },
	{ Id = "WisteriaWaltz", Name = "Wisteria Waltz", Band = 11, Rarity = "Cosmic", Income = 400e18, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Cluster", Crown = "Ribbon", Body = Color3.fromRGB(180, 140, 255), Accent = Color3.fromRGB(240, 220, 255) },
	{ Id = "FanFern", Name = "Fan Fern", Band = 11, Rarity = "Celestial", Income = 570e18, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 140, 160), Accent = Color3.fromRGB(255, 230, 120) }, -- 2026-11-18 new (in between)
	{ Id = "CamelliaCountess", Name = "Camellia Countess", Band = 11, Rarity = "Eternal", Income = 800e18, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Rosette", Crown = "Crown", Body = Color3.fromRGB(240, 70, 110), Accent = Color3.fromRGB(255, 230, 200) },
	{ Id = "PetalstormSakura", Name = "Petalstorm Sakura", Band = 11, Rarity = "Infinite", Income = 2e21, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Tree", Crown = "Blossom", Body = Color3.fromRGB(255, 170, 200), Accent = Color3.fromRGB(255, 240, 245) },
	{ Id = "BonsaiBuddy", Name = "Bonsai Buddy", Band = 11, Rarity = "Luminous", Income = 3.2e21, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(90, 170, 80), Accent = Color3.fromRGB(170, 110, 70) }, -- 2026-11-18 new (in between)
	{ Id = "MoonpetalKoi", Name = "Moonpetal Koi", Band = 11, Rarity = "Stellar", Income = 5e21, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Lily", Crown = "Crescent", Body = Color3.fromRGB(255, 150, 90), Accent = Color3.fromRGB(250, 250, 255) },
	{ Id = "OrigamiOrchid", Name = "Origami Orchid", Band = 11, Rarity = "Ethereal", Income = 8.7e21, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 255, 255), Accent = Color3.fromRGB(255, 120, 140) }, -- 2026-11-18 new (in between)
	{ Id = "ThousandLanternLily", Name = "Thousand-Lantern Lily", Band = 11, Rarity = "Primordial", Income = 15e21, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Lily", Crown = "Lattice", Body = Color3.fromRGB(255, 90, 80), Accent = Color3.fromRGB(255, 215, 90) },
	{ Id = "PagodaPeony", Name = "Pagoda Peony", Band = 11, Rarity = "Supreme", Income = 21e21, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 150, 170), Accent = Color3.fromRGB(230, 60, 60) }, -- 2026-11-18 new (on top)
	{ Id = "ToriiTulip", Name = "Torii Tulip", Band = 11, Rarity = "Transcendent", Income = 29e21, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(240, 70, 50), Accent = Color3.fromRGB(255, 230, 220) }, -- 2026-11-18 new (on top)
	{ Id = "DragonKiteDahlia", Name = "Dragon Kite Dahlia", Band = 11, Rarity = "Godly", Income = 41e21, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 90, 60), Accent = Color3.fromRGB(255, 215, 60) }, -- 2026-11-18 new (on top)
	{ Id = "HanamiEmpress", Name = "Hanami Empress", Band = 11, Rarity = "Omega", Income = 57e21, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 180, 200), Accent = Color3.fromRGB(255, 235, 150) }, -- 2026-11-18 new (on top)
	-- Crystal Cliffs (S17)
	{ Id = "QuartzQuill", Name = "Quartz Quill", Band = 12, Rarity = "Mythical", Income = 100e21, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Iris", Crown = "Crystal", Body = Color3.fromRGB(240, 240, 255), Accent = Color3.fromRGB(200, 210, 255) },
	{ Id = "AmberAcorn", Name = "Amber Acorn", Band = 12, Rarity = "Divine", Income = 140e21, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 170, 40), Accent = Color3.fromRGB(150, 95, 50) }, -- 2026-11-18 new (in between)
	{ Id = "GeodeNugget", Name = "Geode Nugget", Band = 12, Rarity = "Prismatic", Income = 200e21, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Cone", Crown = "Crystal", Body = Color3.fromRGB(150, 110, 200), Accent = Color3.fromRGB(220, 200, 255) },
	{ Id = "TopazTulip", Name = "Topaz Tulip", Band = 12, Rarity = "Cosmic", Income = 400e21, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Tulip", Crown = "Crystal", Body = Color3.fromRGB(255, 200, 80), Accent = Color3.fromRGB(255, 240, 180) },
	{ Id = "RubyRadish", Name = "Ruby Radish", Band = 12, Rarity = "Celestial", Income = 570e21, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(230, 40, 70), Accent = Color3.fromRGB(100, 220, 120) }, -- 2026-11-18 new (in between)
	{ Id = "OpalOrchid", Name = "Opal Orchid", Band = 12, Rarity = "Eternal", Income = 800e21, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Orchid", Crown = "Prism", Body = Color3.fromRGB(230, 240, 255), Accent = Color3.fromRGB(255, 180, 230) },
	{ Id = "SapphireSentinel", Name = "Sapphire Sentinel", Band = 12, Rarity = "Infinite", Income = 2e24, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Agave", Crown = "Spikes", Body = Color3.fromRGB(60, 110, 240), Accent = Color3.fromRGB(190, 220, 255) },
	{ Id = "EmeraldElf", Name = "Emerald Elf", Band = 12, Rarity = "Luminous", Income = 3.2e24, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(40, 200, 110), Accent = Color3.fromRGB(220, 255, 240) }, -- 2026-11-18 new (in between)
	{ Id = "DiamondDahlia", Name = "Diamond Dahlia", Band = 12, Rarity = "Stellar", Income = 5e24, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Rosette", Crown = "Prism", Body = Color3.fromRGB(225, 245, 255), Accent = Color3.fromRGB(255, 255, 255) },
	{ Id = "JadeJuniper", Name = "Jade Juniper", Band = 12, Rarity = "Ethereal", Income = 8.7e24, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(90, 210, 150), Accent = Color3.fromRGB(255, 215, 90) }, -- 2026-11-18 new (in between)
	{ Id = "HeartstoneRose", Name = "Heartstone Rose", Band = 12, Rarity = "Primordial", Income = 15e24, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Rosette", Crown = "Crown", Body = Color3.fromRGB(255, 120, 150), Accent = Color3.fromRGB(255, 215, 190) },
	{ Id = "ChandelierChrysanthemum", Name = "Chandelier Chrysanthemum", Band = 12, Rarity = "Supreme", Income = 21e24, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(230, 250, 255), Accent = Color3.fromRGB(255, 215, 90) }, -- 2026-11-18 new (on top)
	{ Id = "KaleidoCrown", Name = "Kaleido Crown", Band = 12, Rarity = "Transcendent", Income = 29e24, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(90, 220, 255), Accent = Color3.fromRGB(255, 120, 160) }, -- 2026-11-18 new (on top)
	{ Id = "PrismPinnacle", Name = "Prism Pinnacle", Band = 12, Rarity = "Godly", Income = 41e24, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(200, 245, 255), Accent = Color3.fromRGB(255, 240, 120) }, -- 2026-11-18 new (on top)
	{ Id = "DiamondDynasty", Name = "Diamond Dynasty", Band = 12, Rarity = "Omega", Income = 57e24, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(240, 252, 255), Accent = Color3.fromRGB(120, 210, 255) }, -- 2026-11-18 new (on top)
	-- Rainbow Falls (S17)
	{ Id = "DrizzleDaisy", Name = "Drizzle Daisy", Band = 13, Rarity = "Mythical", Income = 100e24, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Flower", Crown = "Droplets", Body = Color3.fromRGB(250, 250, 255), Accent = Color3.fromRGB(255, 220, 80) },
	{ Id = "PuddlePansy", Name = "Puddle Pansy", Band = 13, Rarity = "Divine", Income = 140e24, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 210, 80), Accent = Color3.fromRGB(90, 190, 255) }, -- 2026-11-18 new (in between)
	{ Id = "Splashpetal", Name = "Splashpetal", Band = 13, Rarity = "Prismatic", Income = 200e24, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Bell", Crown = "Droplets", Body = Color3.fromRGB(90, 190, 255), Accent = Color3.fromRGB(220, 245, 255) },
	{ Id = "MistveilIris", Name = "Mistveil Iris", Band = 13, Rarity = "Cosmic", Income = 400e24, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Iris", Crown = "Cloud", Body = Color3.fromRGB(170, 200, 255), Accent = Color3.fromRGB(255, 255, 255) },
	{ Id = "RainbootRadish", Name = "Rainboot Radish", Band = 13, Rarity = "Celestial", Income = 570e24, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 90, 90), Accent = Color3.fromRGB(255, 225, 60) }, -- 2026-11-18 new (in between)
	{ Id = "RainbowRibbonleaf", Name = "Rainbow Ribbonleaf", Band = 13, Rarity = "Eternal", Income = 800e24, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Fern", Crown = "Ribbon", Body = Color3.fromRGB(120, 230, 150), Accent = Color3.fromRGB(255, 120, 200) },
	{ Id = "CascadeCrown", Name = "Cascade Crown", Band = 13, Rarity = "Infinite", Income = 2e27, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Lotus", Crown = "Droplets", Body = Color3.fromRGB(80, 210, 240), Accent = Color3.fromRGB(255, 255, 255) },
	{ Id = "DropletDaffodil", Name = "Droplet Daffodil", Band = 13, Rarity = "Luminous", Income = 3.2e27, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 230, 70), Accent = Color3.fromRGB(120, 210, 255) }, -- 2026-11-18 new (in between)
	{ Id = "HaloHydrangea", Name = "Halo Hydrangea", Band = 13, Rarity = "Stellar", Income = 5e27, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Cluster", Crown = "Orbit", Body = Color3.fromRGB(150, 170, 255), Accent = Color3.fromRGB(255, 240, 160) },
	{ Id = "SpectrumSprout", Name = "Spectrum Sprout", Band = 13, Rarity = "Ethereal", Income = 8.7e27, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 140, 60), Accent = Color3.fromRGB(90, 220, 140) }, -- 2026-11-18 new (in between)
	{ Id = "EverfallMonarch", Name = "Everfall Monarch", Band = 13, Rarity = "Primordial", Income = 15e27, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Pitcher", Crown = "Crown", Body = Color3.fromRGB(70, 180, 255), Accent = Color3.fromRGB(255, 205, 60) },
	{ Id = "GoldPotPoppy", Name = "Gold Pot Poppy", Band = 13, Rarity = "Supreme", Income = 21e27, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(240, 60, 50), Accent = Color3.fromRGB(255, 205, 40) }, -- 2026-11-18 new (on top)
	{ Id = "WaterwheelWillow", Name = "Waterwheel Willow", Band = 13, Rarity = "Transcendent", Income = 29e27, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(110, 200, 120), Accent = Color3.fromRGB(90, 190, 255) }, -- 2026-11-18 new (on top)
	{ Id = "SevenfoldSovereign", Name = "Sevenfold Sovereign", Band = 13, Rarity = "Godly", Income = 41e27, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 255, 255), Accent = Color3.fromRGB(255, 200, 60) }, -- 2026-11-18 new (on top)
	{ Id = "RainbowBridgeBloom", Name = "Rainbow Bridge Bloom", Band = 13, Rarity = "Omega", Income = 57e27, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 120, 140), Accent = Color3.fromRGB(120, 230, 255) }, -- 2026-11-18 new (on top)
	-- Clockwork Garden (S17)
	{ Id = "Cogsprout", Name = "Cogsprout", Band = 14, Rarity = "Mythical", Income = 100e27, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Carrot", Crown = "Ribs", Body = Color3.fromRGB(230, 180, 80), Accent = Color3.fromRGB(150, 110, 60) },
	{ Id = "BoltBud", Name = "Bolt Bud", Band = 14, Rarity = "Divine", Income = 140e27, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(200, 200, 210), Accent = Color3.fromRGB(255, 190, 60) }, -- 2026-11-18 new (in between)
	{ Id = "SpringstepTulip", Name = "Springstep Tulip", Band = 14, Rarity = "Prismatic", Income = 200e27, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Tulip", Crown = "Spiral", Body = Color3.fromRGB(255, 130, 90), Accent = Color3.fromRGB(220, 190, 110) },
	{ Id = "GearbloomGizmo", Name = "Gearbloom Gizmo", Band = 14, Rarity = "Cosmic", Income = 400e27, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Sunflower", Crown = "Ribs", Body = Color3.fromRGB(240, 195, 80), Accent = Color3.fromRGB(110, 100, 90) },
	{ Id = "WindupWallflower", Name = "Windup Wallflower", Band = 14, Rarity = "Celestial", Income = 570e27, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 150, 70), Accent = Color3.fromRGB(210, 170, 90) }, -- 2026-11-18 new (in between)
	{ Id = "PendulumPine", Name = "Pendulum Pine", Band = 14, Rarity = "Eternal", Income = 800e27, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Pine", Crown = "Lattice", Body = Color3.fromRGB(60, 170, 110), Accent = Color3.fromRGB(230, 190, 90) },
	{ Id = "BrassBellflower", Name = "Brass Bellflower", Band = 14, Rarity = "Infinite", Income = 2e30, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Bell", Crown = "Ribs", Body = Color3.fromRGB(235, 185, 80), Accent = Color3.fromRGB(255, 240, 190) },
	{ Id = "HourglassHosta", Name = "Hourglass Hosta", Band = 14, Rarity = "Luminous", Income = 3.2e30, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(90, 190, 110), Accent = Color3.fromRGB(255, 220, 120) }, -- 2026-11-18 new (in between)
	{ Id = "TickTockTitan", Name = "Tick-Tock Titan", Band = 14, Rarity = "Stellar", Income = 5e30, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Barrel", Crown = "Crown", Body = Color3.fromRGB(200, 150, 70), Accent = Color3.fromRGB(250, 250, 240) },
	{ Id = "CuckooClover", Name = "Cuckoo Clover", Band = 14, Rarity = "Ethereal", Income = 8.7e30, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(110, 200, 90), Accent = Color3.fromRGB(190, 130, 70) }, -- 2026-11-18 new (in between)
	{ Id = "PerpetualPrimrose", Name = "Perpetual Primrose", Band = 14, Rarity = "Primordial", Income = 15e30, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Flower", Crown = "Orbit", Body = Color3.fromRGB(255, 205, 90), Accent = Color3.fromRGB(130, 210, 255) },
	{ Id = "GyroGardenia", Name = "Gyro Gardenia", Band = 14, Rarity = "Supreme", Income = 21e30, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 250, 235), Accent = Color3.fromRGB(210, 170, 90) }, -- 2026-11-18 new (on top)
	{ Id = "SteamworkSunflower", Name = "Steamwork Sunflower", Band = 14, Rarity = "Transcendent", Income = 29e30, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 205, 50), Accent = Color3.fromRGB(200, 140, 70) }, -- 2026-11-18 new (on top)
	{ Id = "OrreryOak", Name = "Orrery Oak", Band = 14, Rarity = "Godly", Income = 41e30, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(90, 170, 80), Accent = Color3.fromRGB(230, 190, 100) }, -- 2026-11-18 new (on top)
	{ Id = "ChronoColossus", Name = "Chrono Colossus", Band = 14, Rarity = "Omega", Income = 57e30, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(230, 190, 100), Accent = Color3.fromRGB(120, 220, 255) }, -- 2026-11-18 new (on top)
	-- Storm Plateau (S17)
	{ Id = "StaticSprig", Name = "Static Sprig", Band = 15, Rarity = "Mythical", Income = 100e30, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Fern", Crown = "Spikes", Body = Color3.fromRGB(160, 230, 90), Accent = Color3.fromRGB(255, 240, 90) },
	{ Id = "SparkplugSprout", Name = "Sparkplug Sprout", Band = 15, Rarity = "Divine", Income = 140e30, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(230, 230, 240), Accent = Color3.fromRGB(255, 220, 60) }, -- 2026-11-18 new (in between)
	{ Id = "Thunderbud", Name = "Thunderbud", Band = 15, Rarity = "Prismatic", Income = 200e30, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Cone", Crown = "Cloud", Body = Color3.fromRGB(150, 170, 230), Accent = Color3.fromRGB(255, 235, 60) },
	{ Id = "VoltageVine", Name = "Voltage Vine", Band = 15, Rarity = "Cosmic", Income = 400e30, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Cluster", Crown = "Spiral", Body = Color3.fromRGB(90, 200, 255), Accent = Color3.fromRGB(255, 240, 90) },
	{ Id = "WindsockWildflower", Name = "Windsock Wildflower", Band = 15, Rarity = "Celestial", Income = 570e30, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 120, 60), Accent = Color3.fromRGB(255, 255, 255) }, -- 2026-11-18 new (in between)
	{ Id = "GaleGladiolus", Name = "Gale Gladiolus", Band = 15, Rarity = "Eternal", Income = 800e30, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Iris", Crown = "Ribbon", Body = Color3.fromRGB(240, 240, 255), Accent = Color3.fromRGB(120, 200, 255) },
	{ Id = "CycloneCyclamen", Name = "Cyclone Cyclamen", Band = 15, Rarity = "Infinite", Income = 2e33, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Orchid", Crown = "Spiral", Body = Color3.fromRGB(255, 120, 180), Accent = Color3.fromRGB(220, 230, 255) },
	{ Id = "HailstoneHops", Name = "Hailstone Hops", Band = 15, Rarity = "Luminous", Income = 3.2e33, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(160, 220, 120), Accent = Color3.fromRGB(230, 245, 255) }, -- 2026-11-18 new (in between)
	{ Id = "TempestThistle", Name = "Tempest Thistle", Band = 15, Rarity = "Stellar", Income = 5e33, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Agave", Crown = "Thorns", Body = Color3.fromRGB(170, 120, 240), Accent = Color3.fromRGB(255, 235, 60) },
	{ Id = "RaincoatRose", Name = "Raincoat Rose", Band = 15, Rarity = "Ethereal", Income = 8.7e33, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(240, 60, 70), Accent = Color3.fromRGB(255, 220, 60) }, -- 2026-11-18 new (in between)
	{ Id = "StormcrownColossus", Name = "Stormcrown Colossus", Band = 15, Rarity = "Primordial", Income = 15e33, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Monstera", Crown = "Cloud", Body = Color3.fromRGB(120, 140, 200), Accent = Color3.fromRGB(255, 240, 90) },
	{ Id = "LightningRodLily", Name = "Lightning Rod Lily", Band = 15, Rarity = "Supreme", Income = 21e33, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 240, 120), Accent = Color3.fromRGB(200, 140, 70) }, -- 2026-11-18 new (on top)
	{ Id = "TornadoTulip", Name = "Tornado Tulip", Band = 15, Rarity = "Transcendent", Income = 29e33, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(200, 225, 240), Accent = Color3.fromRGB(255, 230, 80) }, -- 2026-11-18 new (on top)
	{ Id = "SupercellSequoia", Name = "Supercell Sequoia", Band = 15, Rarity = "Godly", Income = 41e33, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(90, 160, 90), Accent = Color3.fromRGB(255, 240, 120) }, -- 2026-11-18 new (on top)
	{ Id = "StormeyeSovereign", Name = "Stormeye Sovereign", Band = 15, Rarity = "Omega", Income = 57e33, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(120, 200, 255), Accent = Color3.fromRGB(255, 235, 90) }, -- 2026-11-18 new (on top)
	-- Golden Ruins (S17)
	{ Id = "RelicRadish", Name = "Relic Radish", Band = 16, Rarity = "Mythical", Income = 100e33, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Carrot", Crown = "Sprig", Body = Color3.fromRGB(235, 90, 120), Accent = Color3.fromRGB(120, 200, 80) },
	{ Id = "CoinClover", Name = "Coin Clover", Band = 16, Rarity = "Divine", Income = 140e33, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(90, 190, 80), Accent = Color3.fromRGB(255, 205, 40) }, -- 2026-11-18 new (in between)
	{ Id = "Scarabloom", Name = "Scarabloom", Band = 16, Rarity = "Prismatic", Income = 200e33, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Rosette", Crown = "Buttons", Body = Color3.fromRGB(40, 180, 140), Accent = Color3.fromRGB(255, 210, 70) },
	{ Id = "PillarPalm", Name = "Pillar Palm", Band = 16, Rarity = "Cosmic", Income = 400e33, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Palm", Crown = "Lattice", Body = Color3.fromRGB(225, 200, 150), Accent = Color3.fromRGB(255, 210, 70) },
	{ Id = "AmphoraAloe", Name = "Amphora Aloe", Band = 16, Rarity = "Celestial", Income = 570e33, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(215, 120, 70), Accent = Color3.fromRGB(255, 220, 120) }, -- 2026-11-18 new (in between)
	{ Id = "IdolIvy", Name = "Idol Ivy", Band = 16, Rarity = "Eternal", Income = 800e33, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Fern", Crown = "Crown", Body = Color3.fromRGB(90, 190, 90), Accent = Color3.fromRGB(255, 205, 60) },
	{ Id = "SunstoneFig", Name = "Sunstone Fig", Band = 16, Rarity = "Infinite", Income = 2e36, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Olive", Crown = "Rays", Body = Color3.fromRGB(255, 170, 60), Accent = Color3.fromRGB(255, 230, 140) },
	{ Id = "MosaicMoss", Name = "Mosaic Moss", Band = 16, Rarity = "Luminous", Income = 3.2e36, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(110, 200, 140), Accent = Color3.fromRGB(255, 205, 60) }, -- 2026-11-18 new (in between)
	{ Id = "ObeliskOak", Name = "Obelisk Oak", Band = 16, Rarity = "Stellar", Income = 5e36, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Tree", Crown = "Spikes", Body = Color3.fromRGB(210, 180, 120), Accent = Color3.fromRGB(255, 205, 60) },
	{ Id = "TorchbearerTulip", Name = "Torchbearer Tulip", Band = 16, Rarity = "Ethereal", Income = 8.7e36, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 150, 40), Accent = Color3.fromRGB(255, 220, 100) }, -- 2026-11-18 new (in between)
	{ Id = "GildedGoliath", Name = "Gilded Goliath", Band = 16, Rarity = "Primordial", Income = 15e36, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Monstera", Crown = "Crown", Body = Color3.fromRGB(255, 200, 50), Accent = Color3.fromRGB(255, 250, 200) },
	{ Id = "PharaohFern", Name = "Pharaoh Fern", Band = 16, Rarity = "Supreme", Income = 21e36, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 210, 60), Accent = Color3.fromRGB(60, 140, 230) }, -- 2026-11-18 new (on top)
	{ Id = "SphinxSunflower", Name = "Sphinx Sunflower", Band = 16, Rarity = "Transcendent", Income = 29e36, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(240, 200, 120), Accent = Color3.fromRGB(255, 215, 40) }, -- 2026-11-18 new (on top)
	{ Id = "ThroneThistle", Name = "Throne Thistle", Band = 16, Rarity = "Godly", Income = 41e36, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 205, 40), Accent = Color3.fromRGB(230, 60, 70) }, -- 2026-11-18 new (on top)
	{ Id = "ElDoradoElder", Name = "El Dorado Elder", Band = 16, Rarity = "Omega", Income = 57e36, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 215, 60), Accent = Color3.fromRGB(90, 210, 150) }, -- 2026-11-18 new (on top)
	-- Moon Meadow (S17)
	{ Id = "CraterCress", Name = "Crater Cress", Band = 17, Rarity = "Mythical", Income = 100e36, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Fern", Crown = "Spots", Body = Color3.fromRGB(200, 200, 225), Accent = Color3.fromRGB(160, 230, 140) },
	{ Id = "MoondewMushroom", Name = "Moondew Mushroom", Band = 17, Rarity = "Divine", Income = 140e36, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(210, 225, 245), Accent = Color3.fromRGB(255, 240, 160) }, -- 2026-11-18 new (in between)
	{ Id = "LunarLupine", Name = "Lunar Lupine", Band = 17, Rarity = "Prismatic", Income = 200e36, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Iris", Crown = "Crescent", Body = Color3.fromRGB(170, 160, 240), Accent = Color3.fromRGB(250, 250, 255) },
	{ Id = "SilverbeamSprout", Name = "Silverbeam Sprout", Band = 17, Rarity = "Cosmic", Income = 400e36, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Carrot", Crown = "Rays", Body = Color3.fromRGB(220, 225, 240), Accent = Color3.fromRGB(150, 210, 255) },
	{ Id = "StardustSprout", Name = "Stardust Sprout", Band = 17, Rarity = "Celestial", Income = 570e36, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(180, 220, 255), Accent = Color3.fromRGB(255, 245, 180) }, -- 2026-11-18 new (in between)
	{ Id = "EclipseEchinacea", Name = "Eclipse Echinacea", Band = 17, Rarity = "Eternal", Income = 800e36, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Sunflower", Crown = "Crescent", Body = Color3.fromRGB(255, 205, 60), Accent = Color3.fromRGB(200, 205, 225) },
	{ Id = "SeleneStarflower", Name = "Selene Starflower", Band = 17, Rarity = "Infinite", Income = 2e39, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Star", Crown = "Crescent", Body = Color3.fromRGB(235, 235, 255), Accent = Color3.fromRGB(255, 230, 120) },
	{ Id = "CrescentClover", Name = "Crescent Clover", Band = 17, Rarity = "Luminous", Income = 3.2e39, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(140, 220, 170), Accent = Color3.fromRGB(255, 240, 150) }, -- 2026-11-18 new (in between)
	{ Id = "HalfmoonHydra", Name = "Halfmoon Hydra", Band = 17, Rarity = "Stellar", Income = 5e39, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Lily", Crown = "Crescent", Body = Color3.fromRGB(190, 180, 250), Accent = Color3.fromRGB(255, 245, 200) },
	{ Id = "NightlightLily", Name = "Nightlight Lily", Band = 17, Rarity = "Ethereal", Income = 8.7e39, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 245, 200), Accent = Color3.fromRGB(150, 210, 255) }, -- 2026-11-18 new (in between)
	{ Id = "HarvestMoonTitan", Name = "Harvest Moon Titan", Band = 17, Rarity = "Primordial", Income = 15e39, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Melon", Crown = "Crown", Body = Color3.fromRGB(255, 190, 90), Accent = Color3.fromRGB(245, 245, 255) },
	{ Id = "MoonwellMagnolia", Name = "Moonwell Magnolia", Band = 17, Rarity = "Supreme", Income = 21e39, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(245, 248, 255), Accent = Color3.fromRGB(130, 200, 255) }, -- 2026-11-18 new (on top)
	{ Id = "SilverglowSequoia", Name = "Silverglow Sequoia", Band = 17, Rarity = "Transcendent", Income = 29e39, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(200, 215, 235), Accent = Color3.fromRGB(255, 245, 200) }, -- 2026-11-18 new (on top)
	{ Id = "LunarLotus", Name = "Lunar Lotus", Band = 17, Rarity = "Godly", Income = 41e39, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 250, 230), Accent = Color3.fromRGB(120, 190, 255) }, -- 2026-11-18 new (on top)
	{ Id = "MoonforgeMonarch", Name = "Moonforge Monarch", Band = 17, Rarity = "Omega", Income = 57e39, Odds = 4.6e-4, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(230, 240, 255), Accent = Color3.fromRGB(255, 210, 80) }, -- 2026-11-18 new (on top)
	-- Asteroid Reef (S17)
	{ Id = "MeteorMint", Name = "Meteor Mint", Band = 18, Rarity = "Divine", Income = 100e39, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Fern", Crown = "Rays", Body = Color3.fromRGB(110, 220, 170), Accent = Color3.fromRGB(255, 160, 80) },
	{ Id = "RocketRhubarb", Name = "Rocket Rhubarb", Band = 18, Rarity = "Prismatic", Income = 140e39, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(240, 70, 90), Accent = Color3.fromRGB(120, 210, 120) }, -- 2026-11-18 new (in between)
	{ Id = "CometClover", Name = "Comet Clover", Band = 18, Rarity = "Cosmic", Income = 200e39, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Clover", Crown = "Ribbon", Body = Color3.fromRGB(80, 210, 130), Accent = Color3.fromRGB(170, 220, 255) },
	{ Id = "Saturnip", Name = "Saturnip", Band = 18, Rarity = "Celestial", Income = 400e39, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Carrot", Crown = "Orbit", Body = Color3.fromRGB(220, 170, 255), Accent = Color3.fromRGB(255, 230, 140) },
	{ Id = "SatelliteSunflower", Name = "Satellite Sunflower", Band = 18, Rarity = "Eternal", Income = 570e39, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 210, 50), Accent = Color3.fromRGB(200, 210, 225) }, -- 2026-11-18 new (in between)
	{ Id = "NovaNectarine", Name = "Nova Nectarine", Band = 18, Rarity = "Infinite", Income = 800e39, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Mango", Crown = "Rays", Body = Color3.fromRGB(255, 150, 90), Accent = Color3.fromRGB(255, 240, 150) },
	{ Id = "PulsarPeony", Name = "Pulsar Peony", Band = 18, Rarity = "Luminous", Income = 2e42, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Rosette", Crown = "Orbit", Body = Color3.fromRGB(255, 130, 200), Accent = Color3.fromRGB(170, 220, 255) },
	{ Id = "MoonrockMelon", Name = "Moonrock Melon", Band = 18, Rarity = "Stellar", Income = 3.2e42, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(160, 170, 185), Accent = Color3.fromRGB(100, 230, 160) }, -- 2026-11-18 new (in between)
	{ Id = "QuasarQuince", Name = "Quasar Quince", Band = 18, Rarity = "Ethereal", Income = 5e42, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Olive", Crown = "Prism", Body = Color3.fromRGB(255, 225, 90), Accent = Color3.fromRGB(130, 170, 255) },
	{ Id = "AstroAloe", Name = "Astro Aloe", Band = 18, Rarity = "Primordial", Income = 8.7e42, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(100, 220, 170), Accent = Color3.fromRGB(220, 235, 255) }, -- 2026-11-18 new (in between)
	{ Id = "GalaxyGardenia", Name = "Galaxy Gardenia", Band = 18, Rarity = "Supreme", Income = 12e42, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(60, 120, 230), Accent = Color3.fromRGB(255, 240, 180) }, -- 2026-11-18 new (on top)
	{ Id = "SupernovaSunflower", Name = "Supernova Sunflower", Band = 18, Rarity = "Transcendent", Income = 17e42, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 190, 40), Accent = Color3.fromRGB(255, 255, 255) }, -- 2026-11-18 new (on top)
	{ Id = "ConstellationCrown", Name = "Constellation Crown", Band = 18, Rarity = "Godly", Income = 24e42, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(90, 160, 255), Accent = Color3.fromRGB(255, 250, 210) }, -- 2026-11-18 new (on top)
	{ Id = "StarforgeSovereign", Name = "Starforge Sovereign", Band = 18, Rarity = "Omega", Income = 34e42, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 150, 50), Accent = Color3.fromRGB(120, 210, 255) }, -- 2026-11-18 new (on top)
	{ Id = "SingularitySprout", Name = "Singularity Sprout", Band = 18, Rarity = "Secret", Income = 48e42, Odds = 9.2e-5, Size = 1.4, Shape = "Plant", PlantKind = "Aster", Crown = "Orbit", Body = Color3.fromRGB(70, 90, 200), Accent = Color3.fromRGB(255, 215, 60) }, -- 2026-11-18 more plants: Odds 0.0003 = 1/5 of a normal top plant, as before (old Secret 0.025 vs 0.12): about 1 in 2.8 million, under 0.5% at the strongest luck
	-- Dreamland (S17)
	{ Id = "Snoozebud", Name = "Snoozebud", Band = 19, Rarity = "Divine", Income = 100e42, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Bell", Crown = "Cloud", Body = Color3.fromRGB(200, 190, 255), Accent = Color3.fromRGB(255, 240, 250) },
	{ Id = "TeddyTulip", Name = "Teddy Tulip", Band = 19, Rarity = "Prismatic", Income = 140e42, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(210, 150, 100), Accent = Color3.fromRGB(255, 200, 210) }, -- 2026-11-18 new (in between)
	{ Id = "PillowPoppy", Name = "Pillow Poppy", Band = 19, Rarity = "Cosmic", Income = 200e42, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Flower", Crown = "Cloud", Body = Color3.fromRGB(255, 160, 170), Accent = Color3.fromRGB(255, 250, 250) },
	{ Id = "BubbleBellflower", Name = "Bubble Bellflower", Band = 19, Rarity = "Celestial", Income = 400e42, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Bell", Crown = "Droplets", Body = Color3.fromRGB(170, 220, 255), Accent = Color3.fromRGB(255, 200, 240) },
	{ Id = "SheepcountSprout", Name = "Sheepcount Sprout", Band = 19, Rarity = "Eternal", Income = 570e42, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(250, 250, 250), Accent = Color3.fromRGB(255, 200, 120) }, -- 2026-11-18 new (in between)
	{ Id = "LullabyLilac", Name = "Lullaby Lilac", Band = 19, Rarity = "Infinite", Income = 800e42, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Cluster", Crown = "Crescent", Body = Color3.fromRGB(200, 160, 255), Accent = Color3.fromRGB(255, 240, 200) },
	{ Id = "DaydreamDandelion", Name = "Daydream Dandelion", Band = 19, Rarity = "Luminous", Income = 2e45, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Cotton", Crown = "Rays", Body = Color3.fromRGB(255, 250, 220), Accent = Color3.fromRGB(255, 200, 120) },
	{ Id = "NightcapNettle", Name = "Nightcap Nettle", Band = 19, Rarity = "Stellar", Income = 3.2e45, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(120, 200, 255), Accent = Color3.fromRGB(255, 230, 100) }, -- 2026-11-18 new (in between)
	{ Id = "WishingWillow", Name = "Wishing Willow", Band = 19, Rarity = "Ethereal", Income = 5e45, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Tree", Crown = "Ribbon", Body = Color3.fromRGB(170, 230, 200), Accent = Color3.fromRGB(255, 220, 240) },
	{ Id = "MusicboxMarigold", Name = "Music Box Marigold", Band = 19, Rarity = "Primordial", Income = 8.7e45, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 190, 80), Accent = Color3.fromRGB(255, 140, 170) }, -- 2026-11-18 new (in between)
	{ Id = "DreamcatcherDahlia", Name = "Dreamcatcher Dahlia", Band = 19, Rarity = "Supreme", Income = 12e45, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 170, 190), Accent = Color3.fromRGB(130, 220, 255) }, -- 2026-11-18 new (on top)
	{ Id = "CradleMagnolia", Name = "Cradle Magnolia", Band = 19, Rarity = "Transcendent", Income = 17e45, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 235, 210), Accent = Color3.fromRGB(255, 200, 90) }, -- 2026-11-18 new (on top)
	{ Id = "StorybookSequoia", Name = "Storybook Sequoia", Band = 19, Rarity = "Godly", Income = 24e45, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(110, 200, 130), Accent = Color3.fromRGB(255, 225, 120) }, -- 2026-11-18 new (on top)
	{ Id = "SandmanSovereign", Name = "Sandman Sovereign", Band = 19, Rarity = "Omega", Income = 34e45, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 220, 120), Accent = Color3.fromRGB(120, 190, 255) }, -- 2026-11-18 new (on top)
	{ Id = "StarlitSlumberking", Name = "Starlit Slumberking", Band = 19, Rarity = "Secret", Income = 48e45, Odds = 9.2e-5, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(150, 140, 255), Accent = Color3.fromRGB(255, 225, 90) }, -- 2026-11-18 more plants: Odds 0.0003 = 1/5 of a normal top plant, as before (old Secret 0.025 vs 0.12): about 1 in 2.8 million, under 0.5% at the strongest luck
	-- Genesis Grove (S17)
	{ Id = "FirstleafSprout", Name = "Firstleaf Sprout", Band = 20, Rarity = "Divine", Income = 100e45, Odds = 1000, Size = 0.9, Shape = "Plant", PlantKind = "Carrot", Crown = "Sprig", Body = Color3.fromRGB(130, 220, 90), Accent = Color3.fromRGB(255, 230, 120) },
	{ Id = "Mossling", Name = "Mossling", Band = 20, Rarity = "Prismatic", Income = 140e45, Odds = 300, Size = 0.925, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(110, 200, 90), Accent = Color3.fromRGB(200, 170, 110) }, -- 2026-11-18 new (in between)
	{ Id = "RootlingElder", Name = "Rootling Elder", Band = 20, Rarity = "Cosmic", Income = 200e45, Odds = 80, Size = 0.95, Shape = "Plant", PlantKind = "Tree", Crown = "Antlers", Body = Color3.fromRGB(150, 110, 70), Accent = Color3.fromRGB(140, 220, 100) },
	{ Id = "Seedkeeper", Name = "Seedkeeper", Band = 20, Rarity = "Celestial", Income = 400e45, Odds = 25, Size = 1, Shape = "Plant", PlantKind = "Acorn", Crown = "Seeds", Body = Color3.fromRGB(210, 170, 100), Accent = Color3.fromRGB(255, 215, 80) },
	{ Id = "Dawnroot", Name = "Dawnroot", Band = 20, Rarity = "Eternal", Income = 570e45, Odds = 10, Size = 1.05, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(255, 180, 110), Accent = Color3.fromRGB(120, 210, 90) }, -- 2026-11-18 new (in between)
	{ Id = "BloomOfAges", Name = "Bloom of Ages", Band = 20, Rarity = "Infinite", Income = 800e45, Odds = 3.9, Size = 1.1, Shape = "Plant", PlantKind = "Lotus", Crown = "Blossom", Body = Color3.fromRGB(255, 190, 210), Accent = Color3.fromRGB(255, 230, 120) },
	{ Id = "WorldvineWarden", Name = "Worldvine Warden", Band = 20, Rarity = "Luminous", Income = 2e48, Odds = 1.5, Size = 1.2, Shape = "Plant", PlantKind = "Monstera", Crown = "Wings", Body = Color3.fromRGB(90, 200, 120), Accent = Color3.fromRGB(255, 215, 90) },
	{ Id = "SaplingSentinel", Name = "Sapling Sentinel", Band = 20, Rarity = "Stellar", Income = 3.2e48, Odds = 0.65, Size = 1.25, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(100, 200, 90), Accent = Color3.fromRGB(255, 215, 90) }, -- 2026-11-18 new (in between)
	{ Id = "GenesisBloom", Name = "Genesis Bloom", Band = 20, Rarity = "Ethereal", Income = 5e48, Odds = 0.28, Size = 1.3, Shape = "Plant", PlantKind = "Sunflower", Crown = "Prism", Body = Color3.fromRGB(255, 215, 90), Accent = Color3.fromRGB(130, 230, 255) },
	{ Id = "LifespringLily", Name = "Lifespring Lily", Band = 20, Rarity = "Primordial", Income = 8.7e48, Odds = 0.12, Size = 1.35, Shape = "Plant", PlantKind = "Flower", Crown = "Sprig", Body = Color3.fromRGB(130, 230, 200), Accent = Color3.fromRGB(255, 245, 200) }, -- 2026-11-18 new (in between)
	{ Id = "EdenEmpress", Name = "Eden Empress", Band = 20, Rarity = "Supreme", Income = 12e48, Odds = 0.051, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 200, 210), Accent = Color3.fromRGB(110, 210, 100) }, -- 2026-11-18 new (on top)
	{ Id = "SunseedSovereign", Name = "Sunseed Sovereign", Band = 20, Rarity = "Transcendent", Income = 17e48, Odds = 0.022, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 210, 60), Accent = Color3.fromRGB(255, 255, 230) }, -- 2026-11-18 new (on top)
	{ Id = "Grovefather", Name = "Grovefather", Band = 20, Rarity = "Godly", Income = 24e48, Odds = 0.0095, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(120, 180, 80), Accent = Color3.fromRGB(255, 215, 90) }, -- 2026-11-18 new (on top)
	{ Id = "CradleOfLife", Name = "Cradle of Life", Band = 20, Rarity = "Omega", Income = 34e48, Odds = 0.0041, Size = 1.4, Shape = "Plant", PlantKind = "Lotus", Crown = "Crown", Body = Color3.fromRGB(255, 230, 150), Accent = Color3.fromRGB(120, 230, 140) }, -- 2026-11-18 new (on top)
	{ Id = "TheFirstSeed", Name = "The First Seed", Band = 20, Rarity = "Secret", Income = 48e48, Odds = 9.2e-5, Size = 1.4, Shape = "Plant", PlantKind = "Aster", Crown = "Crown", Body = Color3.fromRGB(255, 225, 110), Accent = Color3.fromRGB(255, 255, 240) }, -- 2026-11-18 more plants: Odds 0.0003 = 1/5 of a normal top plant, as before (old Secret 0.025 vs 0.12): about 1 in 2.8 million, under 0.5% at the strongest luck
}

-- S21: PLANT SIZE AND BRIGHTNESS (Selim: "plants are a lot bigger on average, bigger and
-- brighter, especially rainbow ones; each garden is a flex"). Looks only.
--   StepScale: times its Size, by the plant's place in its zone (0 = commonest ... 6 = rarest)
--   Garden: garden plants are drawn this much bigger again (the reveal and your hands aren't)
--   Vivid: 0..1, pushes every plant colour towards full brightness and colour (0 = as authored)
-- 2026-11-18 MORE PLANTS: zones have 7 to 15 plants, so looks that go by "how rare is it in its
-- zone" use a TIER step: the plant's rarity step stretched onto 0..Top. In a 15-plant zone it
-- is the rarity step; a 7-plant zone's plants sit on 0, 2, 5, 7, 9, 12, 14 (GameMath.tierStep).
-- Used by PlantSize.StepScale, PlantAuras.Levels, Growth.DramaStep, GardenShow.PedestalFromStep
-- and CritterRelease.AnnounceMinStep. Odds still go by the plain step (Rolls.StepOdds).
Config.PlantTiers = { Top = 14 }

-- 2026-11-19 (Selim, like Throw Food For Animals): DEEPER INTO A ZONE OPENS RARER PLANTS.
-- Never shown to players. Where the seed lands inside its zone (0 = the zone's first stud,
-- 1 = its last) decides how many of that zone's plants can grow there, counting up from the
-- commonest. The rest open one by one, evenly, until AllOpenAt. Zone LUCK already climbs
-- through each zone too (Flight.ZoneLuckEnd), so landing deeper is better twice over.
-- Throws and their +1 Seed plants use it; Seed Packs, gifts and the odds shown in the seed
-- shop / Store / ODDS use the whole zone (every plant open). GameMath.openSteps does the maths.
Config.ZoneUnlock = {
	Enabled = true,
	OpenAtStart = 0.5, -- share of a zone's plants open right at its start (rounded up): 4 of 7, 8 of 15
	AllOpenAt = 0.85, -- this far into the zone every plant is open (the last 15% has them all)
}

-- 2026-11-19 money fix (Selim's friend: "a plant that pays 70k and one that pays 2.5m in the
-- same garden, and the 2.5m one isn't a high rarity"): gardens mix every zone, so each plant
-- says which zone it came from ("🌶 Ember Valley", in the zone's Label colour). Later zones
-- pay more. GameMath.zoneTag gives the words and colour.
Config.ZoneTag = {
	Garden = true, -- a small line under the $/s tag over garden plants
	GardenShare = 0.6, -- its height, times the $/s line's (Config.Pen.TagHeight)
	MyPlants = true, -- My Plants and Sell Plants rows (before any mutation words)
	Reveal = true, -- the throw's reveal, under the $/s line
	RevealShare = 0.7, -- its height, times the $/s line's
	BonusCard = true, -- the +1 SEED BONUS! and GIFT! cards, on the picture's top edge
}

Config.PlantSize = {
	-- 2026-11-18 more plants: keyed by TIER step 0..14 (Config.PlantTiers). A 7-plant zone's
	-- plants sit on tiers 0, 2, 5, 7, 9, 12, 14, which keep the old 1 / 1.05 / 1.12 / 1.22 / 1.35 / 1.55 / 1.8.
	StepScale = { [0] = 1, [1] = 1.02, [2] = 1.05, [3] = 1.07, [4] = 1.1, [5] = 1.12, [6] = 1.17, [7] = 1.22, [8] = 1.28, [9] = 1.35, [10] = 1.42, [11] = 1.48, [12] = 1.55, [13] = 1.67, [14] = 1.8 },
	Garden = 1.6,
	Vivid = 0.18,
	GardenMaxWidth = 15, -- studs: in the garden a plant wider than this is shrunk to fit (it stays tall)
	SoftCap = 3.5, OverCap = 0.35, -- past SoftCap, only OverCap of the extra size counts (rarest + garden stays sane)
	-- 2026-11-18 (Selim: mutated plants HUGE, 3x-5x): a mutation's Scale now multiplies AFTER
	-- the SoftCap above, so a mutated plant is always its full Scale times bigger than the
	-- same plant without one. Only past HugeCap does it grow slower (OverCap again).
	HugeCap = 10,
	MutationStack = 1.15, -- a plant with two mutations (one + weather): the bigger Scale, x this
	GardenMaxWidthMutated = 30, -- studs: a mutated garden plant may be this wide before it's shrunk (GardenMaxWidth is for the rest)
}

-- S3: how luck changes the roll. The luck of a throw is
--   seed Luck x Perfect bonus (Config.Launch.Perfect.LuckMultiplier) x the zone
--   LUCK shown on screen (Config.Flight, 1.00X at a zone line -> 3.00X at its end).
-- Each rarity step above the zone's commonest plant multiplies that plant's
-- Odds by (luck ^ LuckPower) once more. LuckPower below 1 keeps the top plants
-- rare even with the best seed, a Perfect throw and the end of a zone.
-- S17: luck now goes much higher (Genesis Seed 300 x Perfect 1.5 x zone 20's LUCK
-- 41X = about 18,450), so LuckPower is lower (was 0.3 with MaxLuck 25) to keep
-- every zone's rarest plant under TopTierMaxChance and every Secret plant under
-- SecretMaxChance at the strongest luck. tools/s17_test.luau checks both.
Config.Rolls = {
	-- 2026-11-18 economy: StepOdds makes every rarer plant more likely in every zone
	-- (index = rarity steps above the zone's commonest: 0 = commonest ... 6 = rarest).
	-- Its Odds x this. 1 everywhere = the old odds. LuckPower went 0.068 -> 0.055 with it,
	-- so the best-luck caps below are exactly what they were (s17_test checks).
	-- 2026-11-18 playtest ("the same plant 5 times in a row"): steps 1-3 went 1.4 / 2 / 2.6 ->
	-- 2.2 / 2.2 / 3, so a zone's commonest plant is about half of all throws (was 61%) and Rare
	-- or better stays about 13%. Steps 4-6 are unchanged (the rarest plants are no likelier), and
	-- at the very best luck no Rare-or-better plant passes the commonest (s3_rolls_test).
	StepOdds = { [0] = 1, [1] = 2.2, [2] = 2.2, [3] = 3, [4] = 3.2, [5] = 3.6, [6] = 4, [7] = 4, [8] = 4, [9] = 4, [10] = 4, [11] = 4, [12] = 4, [13] = 4, [14] = 4 }, -- 2026-11-18 more plants: steps 7-14 (zones of up to 15 plants) keep step 6's x4
	-- 2026-11-18 playtest: NO REPEATS. The plant you just got is less likely on your next
	-- throw, and after MaxInARow of the same plant in a row the next one is always different.
	-- Weight[n] = how likely that plant is after n in a row (1 = normal, 0.5 = half as likely).
	-- Only the throw's own plant counts (not +1 Seed or packs). The "1 in X" shown never changes.
	NoRepeat = {
		Enabled = true,
		MaxInARow = 3, -- 3 of the same plant in a row, then the 4th is always something else
		Weight = { 0.55, 0.3 }, -- after 1 in a row: 0.55x as likely; after 2: 0.3x
	},
	LuckPower = 0.055, -- bigger = luck matters more. 2026-11-18: was 0.068 (see StepOdds) (1 = the old M3 rule: luck 2 doubles each step). S17: was 0.3. S21: was 0.105 (zone LUCK now reaches 10,000X)
	BoostPower = 0.105, -- S21: how much paid/server boosts (100x Luck Throw, Server Luck, Lucky Aura) help. 0.105 = exactly as strong as before S21
	MaxLuck = 5e6, -- luck above this counts as this much (S17: was 25; S21: was 20,000, now the big zone LUCK fits)
	LockedBands = {}, -- zones whose plants are never rolled yet (S17: Sky Garden is open, so none)
	TopTierMaxChance = 0.02, -- design target the checks hold the odds to: a zone's rarest plant stays under 2% even at the strongest luck
	SecretMaxChance = 0.005, -- S17: ...and a Secret plant stays under 0.5%
}

-- 2026-11-18 economy (Selim: "players must feel rewarded ALL the time in the first 30
-- minutes, ESPECIALLY the first 5"). Decided on the server, never shown on screen.
-- BEGINNER LUCK: a player's first throws get extra luck that fades away evenly.
-- Throw 1 has Start x more luck per rarity step, gone by throw Throws + 1.
Config.BeginnerLuck = {
	Enabled = true,
	Start = 1.6, -- 1 = none. 1.6 makes a zone-1 Epic about 2.6x as likely on throw 1
	Throws = 30,
}

-- STARTER THROWS: a brand-new player's first throws are at least this good (throw
-- number = how many throws they have ever made). MinStep = the plant is at least this
-- many rarity steps above its zone's commonest (2 = Rare in zone 1, 3 = Epic, 4 = Legendary);
-- it is rolled fairly among the plants that good. Mutation = it gets at least this one
-- (a better rolled mutation is kept). Only the throw's own plant, never +1 Seed or packs.
Config.StarterThrows = {
	Enabled = true,
	[1] = { MinStep = 2, Mutation = "Giant" },
	[2] = { MinStep = 3 },
	[3] = { MinStep = 2, Mutation = "Golden" },
	[5] = { MinStep = 4 },
}

-- S21: LUCKY AURA. When anyone grows a Secret plant, everyone in the server gets
-- Luck x more luck for Seconds (decided on the server, at the throw, like the Server
-- Luck Boost; it multiplies with it). A second Secret during the aura starts the full
-- time again; it never stacks higher than Luck.
Config.LuckyAura = {
	Enabled = true,
	Rarity = "Secret", -- the rarity that starts it
	Seconds = 120,
	Luck = 5, -- "5x LUCK" (a boost: see Config.Rolls.BoostPower)
	Banner = "{player} grew a SECRET plant! LUCKY AURA: {luck}x LUCK for everyone!",
	PillText = "LUCKY AURA {luck}x", -- the timer pill on everyone's screen
	Color = Color3.fromRGB(255, 205, 40),
	CharacterSparkles = 6, -- golden sparkles per second on every player while it's on (0 = none)
}

-- Saved animals from before S3 (M3's placeholder critters). Players who caught
-- them keep them, with the same income and look; they are never rolled again.
-- Look: Shape = Quad (4 legs), Bird, Biped, Bug, Lizard. Body / Accent / Belly = colours.
--   Size = overall size. Extras: Ears ("Up", "Floppy", "Tufts"), Horns, Antlers, Hump,
--   Tail ("Short", "Bushy", "Long"), Wings, Fluffy, Legs = false (no legs), Stinger, Claws, Mane.
Config.LegacyCritters = {
	-- Sunflower Fields
	{ Id = "Chick",       Name = "Chick",           Band = 1, Rarity = "Common",    Income = 1,      Odds = 60, Shape = "Bird",   Size = 0.8, Body = Color3.fromRGB(255, 220, 60),  Accent = Color3.fromRGB(255, 140, 40) },
	{ Id = "Piglet",      Name = "Piglet",          Band = 1, Rarity = "Common",    Income = 2,      Odds = 40, Shape = "Quad",   Size = 0.9, Body = Color3.fromRGB(255, 170, 190), Accent = Color3.fromRGB(235, 120, 150), Ears = "Up", Tail = "Short" },
	{ Id = "Cow",         Name = "Cow",             Band = 1, Rarity = "Uncommon",  Income = 4,      Odds = 15, Shape = "Quad",   Size = 1.2, Body = Color3.fromRGB(250, 250, 250), Accent = Color3.fromRGB(70, 60, 60),    Belly = Color3.fromRGB(255, 180, 190), Horns = true, Ears = "Floppy", Tail = "Long" },
	{ Id = "Goat",        Name = "Goat",            Band = 1, Rarity = "Rare",      Income = 8,      Odds = 3, Shape = "Quad",   Size = 1,   Body = Color3.fromRGB(225, 215, 200), Accent = Color3.fromRGB(150, 140, 130), Horns = true, Ears = "Floppy", Tail = "Short" },
	-- Berry Forest
	{ Id = "Deer",        Name = "Deer",            Band = 2, Rarity = "Uncommon",  Income = 12,     Odds = 50, Shape = "Quad",   Size = 1.1, Body = Color3.fromRGB(200, 140, 80),  Accent = Color3.fromRGB(245, 230, 205), Antlers = true, Ears = "Up", Tail = "Short" },
	{ Id = "Fox",         Name = "Fox",             Band = 2, Rarity = "Uncommon",  Income = 16,     Odds = 40, Shape = "Quad",   Size = 0.9, Body = Color3.fromRGB(255, 130, 40),  Accent = Color3.fromRGB(255, 245, 235), Ears = "Up", Tail = "Bushy" },
	{ Id = "Owl",         Name = "Owl",             Band = 2, Rarity = "Rare",      Income = 28,     Odds = 10, Shape = "Bird",   Size = 1,   Body = Color3.fromRGB(165, 120, 80),  Accent = Color3.fromRGB(255, 200, 60),  Belly = Color3.fromRGB(240, 220, 185), Ears = "Tufts" },
	{ Id = "Bear",        Name = "Bear",            Band = 2, Rarity = "Epic",      Income = 60,     Odds = 2, Shape = "Quad",   Size = 1.4, Body = Color3.fromRGB(150, 95, 55),   Accent = Color3.fromRGB(215, 170, 120), Ears = "Up", Tail = "Short" },
	-- Cactus Desert
	{ Id = "Meerkat",     Name = "Meerkat",         Band = 3, Rarity = "Rare",      Income = 120,    Odds = 50, Shape = "Biped",  Size = 0.7, Body = Color3.fromRGB(225, 185, 125), Accent = Color3.fromRGB(150, 110, 70),  Ears = "Up" },
	{ Id = "Camel",       Name = "Camel",           Band = 3, Rarity = "Rare",      Income = 180,    Odds = 35, Shape = "Quad",   Size = 1.3, Body = Color3.fromRGB(225, 175, 105), Accent = Color3.fromRGB(180, 130, 75),  Hump = true, Ears = "Up", Tail = "Short" },
	{ Id = "Scorpion",    Name = "Scorpion",        Band = 3, Rarity = "Epic",      Income = 300,    Odds = 12, Shape = "Bug",    Size = 1,   Body = Color3.fromRGB(255, 120, 60),  Accent = Color3.fromRGB(255, 200, 80),  Claws = true, Stinger = true },
	{ Id = "SandSnake",   Name = "Sand Snake",      Band = 3, Rarity = "Epic",      Income = 450,    Odds = 3, Shape = "Lizard", Size = 1,   Body = Color3.fromRGB(240, 200, 90),  Accent = Color3.fromRGB(200, 120, 50),  Legs = false, Tail = "Long" },
	-- Tropic Jungle
	{ Id = "Penguin",     Name = "Penguin",         Band = 4, Rarity = "Rare",      Income = 1000,   Odds = 50, Shape = "Bird",   Size = 1,   Body = Color3.fromRGB(60, 70, 95),    Accent = Color3.fromRGB(255, 170, 40),  Belly = Color3.fromRGB(250, 250, 255) },
	{ Id = "Seal",        Name = "Seal",            Band = 4, Rarity = "Epic",      Income = 1500,   Odds = 35, Shape = "Lizard", Size = 1.1, Body = Color3.fromRGB(200, 210, 225), Accent = Color3.fromRGB(120, 130, 150), Tail = "Short" },
	{ Id = "PolarBear",   Name = "Polar Bear",      Band = 4, Rarity = "Epic",      Income = 2200,   Odds = 12, Shape = "Quad",   Size = 1.5, Body = Color3.fromRGB(250, 250, 255), Accent = Color3.fromRGB(60, 60, 70),    Ears = "Up", Tail = "Short" },
	{ Id = "Yeti",        Name = "Yeti",            Band = 4, Rarity = "Legendary", Income = 4000,   Odds = 3, Shape = "Biped",  Size = 1.5, Body = Color3.fromRGB(235, 245, 255), Accent = Color3.fromRGB(120, 190, 255), Horns = true, Fluffy = true },
	-- Frost Peaks
	{ Id = "Salamander",  Name = "Lava Salamander", Band = 5, Rarity = "Epic",      Income = 9000,   Odds = 50, Shape = "Lizard", Size = 1,   Body = Color3.fromRGB(255, 110, 50),  Accent = Color3.fromRGB(255, 220, 60),  Tail = "Long" },
	{ Id = "MagmaCrab",   Name = "Magma Crab",      Band = 5, Rarity = "Epic",      Income = 13000,  Odds = 35, Shape = "Bug",    Size = 1.1, Body = Color3.fromRGB(230, 80, 60),   Accent = Color3.fromRGB(255, 170, 50),  Claws = true },
	{ Id = "FireGolem",   Name = "Fire Golem",      Band = 5, Rarity = "Legendary", Income = 22000,  Odds = 12, Shape = "Biped",  Size = 1.6, Body = Color3.fromRGB(190, 100, 80),  Accent = Color3.fromRGB(255, 160, 40) },
	{ Id = "Phoenix",     Name = "Phoenix",         Band = 5, Rarity = "Mythic",    Income = 50000,  Odds = 1, Shape = "Bird",   Size = 1.3, Body = Color3.fromRGB(255, 120, 40),  Accent = Color3.fromRGB(255, 220, 60),  Wings = true, Tail = "Long" },
	-- Lava Gardens
	{ Id = "CloudSheep",  Name = "Cloud Sheep",     Band = 6, Rarity = "Legendary", Income = 90000,  Odds = 45, Shape = "Quad",   Size = 1.1, Body = Color3.fromRGB(255, 255, 255), Accent = Color3.fromRGB(150, 190, 255), Fluffy = true, Ears = "Floppy", Tail = "Short" },
	{ Id = "CloudBunny",  Name = "Cloud Bunny",     Band = 6, Rarity = "Legendary", Income = 120000, Odds = 35, Shape = "Quad",   Size = 0.9, Body = Color3.fromRGB(235, 245, 255), Accent = Color3.fromRGB(255, 170, 210), Ears = "Up", Tail = "Bushy" },
	{ Id = "ThunderBird", Name = "Thunder Bird",    Band = 6, Rarity = "Legendary", Income = 180000, Odds = 15, Shape = "Bird",   Size = 1.2, Body = Color3.fromRGB(90, 140, 255),  Accent = Color3.fromRGB(255, 230, 60),  Wings = true, Tail = "Long" },
	{ Id = "StarPony",    Name = "Star Pony",       Band = 6, Rarity = "Mythic",    Income = 300000, Odds = 4, Shape = "Quad",   Size = 1.2, Body = Color3.fromRGB(255, 200, 240), Accent = Color3.fromRGB(150, 110, 255), Mane = true, Horns = true, Tail = "Long" },
	{ Id = "SkyDragon",   Name = "Sky Dragon",      Band = 6, Rarity = "Mythic",    Income = 600000, Odds = 1, Shape = "Quad",   Size = 1.6, Body = Color3.fromRGB(120, 210, 255), Accent = Color3.fromRGB(255, 255, 255), Wings = true, Horns = true, Tail = "Long" },
}

----------------------------------------------------------------------
-- S2: THE LANDING. After the flight the seed bounces twice, rolls and stops.
-- The seed always STOPS at the same distance as before S2 (max range x the
-- meter zone's power), so nothing about how far you throw has changed: the
-- flight just comes down a little short and the bounces and roll cover the rest.
-- The spot where it stops decides the zone (and the plant).
----------------------------------------------------------------------
Config.Landing = {
	RunShare = 0.06, -- the bounces and roll together cover this share of the throw's distance...
	RunMin = 9, -- ...but never less than this many studs (short throws still bounce)...
	RunMax = 42, -- ...and never more than this (long throws don't slide forever)
	-- Each part: Share = its share of that run, Seconds = how long it takes.
	-- Height = how high the bounce goes (studs).
	-- playtest 2026-11-18 (too heavy): springier bounces, same timing. Heights were 5.5 and 2.4
	Bounce1 = { Share = 0.5, Height = 7.5, Seconds = 0.5 },
	Bounce2 = { Share = 0.3, Height = 3.4, Seconds = 0.34 },
	Roll = { Seconds = 0.5 }, -- then it rolls the rest of the way along the ground, slowing to a stop
	BounceShake = 0.1, -- small camera shake on the second and third touch (studs). The first uses Config.Launch.ShakeNormal. Playtest 2026-11-18: was 0.25
	BouncePuff = 0.6, -- size of the dirt puff on the later touches (1 = as big as the first)
	RollSpin = 1, -- how fast the seed tumbles while it rolls (1 = rolls without sliding, 0 = slides flat)
}

----------------------------------------------------------------------
-- S2: THE GROWTH REVEAL. The seed has stopped. Then, in order:
--   1. PauseSeconds: the seed sinks in, bits of dirt shake, a crack opens
--   2. three quick stages, each with a pop: sprout, bud, full plant (eyes shut)
--   3. WakeSeconds: it opens its eyes and does a little jump
--   4. the card pops up (name, rarity, $/s, odds, NEW!, and the mutation in big letters)
--   5. after CardHoldSeconds it pulls its roots out and walks off toward your garden
--   6. after WalkSeconds the camera snaps back to you, and the plant is in your garden
-- From the seed stopping to having the camera back takes
--   PauseSeconds + 3 x StageSeconds + WakeSeconds + CardHoldSeconds + WalkSeconds  (about 5.2 s).
-- Once the card is up you can tap to skip the rest.
-- The server rolls the plant and puts it straight into your garden (no carrying
-- any more); you can throw again ReloadSeconds after the camera is back.
-- (The plant is a placeholder until S3: one blocky flower creature, in the
-- colours of what you rolled, and bigger for bigger ones.)
----------------------------------------------------------------------
Config.Growth = {
	PauseSeconds = 0.5, -- the pause before anything grows (the brief: half a second)
	CrackAt = 0.15, -- seconds into the pause when the crack opens
	DirtBits = 8, -- little bits of dirt shaking around the seed (0 = none)
	DirtShake = 0.25, -- how far the dirt bits jitter (studs)
	SeedSink = 0.8, -- during the pause the seed sinks this far into the ground (times its size), then disappears
	MoundSize = 2.4, -- the soil mound the plant grows out of (studs, times the plant's size)
	CrackLength = 2.8, -- the crack across the mound (studs, times the plant's size)
	StageSeconds = 0.32, -- each of the 3 stages (sprout, bud, full plant) lasts this long
	PopSeconds = 0.24, -- the pop bounce at the start of each stage
	PopPeak = 0.6, -- fraction of the pop spent growing; the rest settles
	PopOvershoot = 1.25, -- how far past full size the pop goes before settling (1 = no bounce)
	PopShake = 0.18, -- tiny camera shake on each pop (studs, 0 = off)
	WakeSeconds = 0.6, -- eyes open, then the little jump
	JumpHeight = 1.8, -- how high the little jump is (studs, times the plant's size)
	JumpAt = 0.35, -- share of WakeSeconds spent with eyes open before it jumps
	MoundHeight = 0.5, -- how tall the soil mound is (studs, times the plant's size)
	CrackWidth = 0.2, -- how wide the crack is (studs, times the plant's size; never longer than the mound is wide)
	DirtBitSize = 0.35, -- size of each dirt bit (studs, times the plant's size)
	DirtFlySeconds = 0.35, -- when the sprout pops, the dirt bits fly out and vanish this fast
	PopFrom = 0.2, -- each stage pops up from this share of its full size
	LookHeight = 0.5, -- the camera aims at this share of the plant's height
	WalkBob = 0.2, -- how far it bobs with each step (studs, times the plant's size)
	Sparkles = 30, -- sparkle burst when the card pops up (0 = none)
	SparkleSize = 1.4, -- size of those sparkles (times the plant's size)
	GlowRange = 10, -- a mutated plant's glow reaches this far (studs, times the plant's size)
	GlowBrightness = 2, -- ...and pulses up to this bright

	TypeSeconds = 0.03, -- the name types in this fast (seconds per letter)
	CardHoldSeconds = 1.1, -- the card is up this long before the plant walks off
	-- S10 feel fix: the reveal gets longer and bigger the luckier the result.
	-- Level 0 = ordinary, 1 = LUCKY!, 2 = SUPER LUCKY!, 3 = MEGA LUCKY!, 4 = INSANE LUCK!
	-- (the luck label of the whole result's odds, Config.LuckLabels; top plants also
	-- get at least the level in DramaRarity). Seconds:
	--   Build = extra suspense before it sprouts (the ground shakes harder and harder)
	--   Name  = the name fills in letter by letter over this long
	--   Hold  = how long you get to enjoy it before it walks to you
	Drama = {
		[0] = { Build = 0.0, Name = 0.7, Hold = 1.6 },
		[1] = { Build = 0.5, Name = 1.1, Hold = 2.0 },
		[2] = { Build = 1.0, Name = 1.6, Hold = 2.4 },
		[3] = { Build = 1.6, Name = 2.2, Hold = 2.8 },
		[4] = { Build = 2.4, Name = 2.8, Hold = 3.4 },
		-- S21: the Secret moment (only Secret plants): the whole server stops to watch
		[5] = { Build = 3.4, Name = 3.4, Hold = 4.4 },
	},
	-- S21: luck label (Config.LuckLabels.Tiers, 0 = none) -> reveal level. LEGENDARY LUCK! and
	-- up stay at 4; only SECRET!! (8, Secret plants only) reaches 5.
	DramaFromLuck = { [0] = 0, [1] = 1, [2] = 2, [3] = 3, [4] = 4, [5] = 4, [6] = 4, [7] = 4, [8] = 5 },
	DramaRarity = { Legendary = 2, Mythical = 3, Divine = 4, Prismatic = 4, Cosmic = 4, Celestial = 4, Eternal = 4, Infinite = 4, Luminous = 4, Stellar = 4, Ethereal = 4, Primordial = 4, Supreme = 4, Transcendent = 4, Godly = 4, Omega = 4, Secret = 5 },
	-- S17: ...but a rarity only lifts the reveal when it's one of its zone's rarer plants.
	-- Key = how many rarity steps above the zone's commonest plant (0 = the commonest);
	-- the lift is the smaller of this and DramaRarity. Zones 1-7 work exactly as before;
	-- in zone 20 (where the commonest plant is Divine) a common plant stays quick.
	-- 2026-11-18 more plants: keyed by TIER step (Config.PlantTiers); was { [3] = 2, [4] = 3, [5] = 4, [6] = 5 },
	-- which a 7-plant zone's plants still get (their steps 3-6 sit on tiers 7, 9, 12, 14).
	DramaStep = { [7] = 2, [8] = 2, [9] = 3, [10] = 3, [11] = 3, [12] = 4, [13] = 4, [14] = 5 }, -- S21: the top was 4 (DramaRarity keeps everything but Secret at 4)
	WalkSeconds = 2, -- the camera snaps back to you this long after it starts walking (the brief: 2 seconds)
	WalkSpeed = 7, -- how fast it waddles off (studs per second)
	RootPullHop = 1.2, -- the little hop as it pulls its roots out (studs, times the plant's size)
	RootPullSeconds = 0.3, -- how long that hop takes
	WaddleRate = 9, -- steps per second while it walks
	WaddleTilt = 0.12, -- how far it rocks side to side while walking (radians)
	TapAfter = 0.6, -- once the name is complete, a tap skips the rest; but not sooner than this (no accidental skips)
	ShowOdds = true, -- show "1 in 40" on the card (your luck included)
	SafetySeconds = 3, -- if anything goes wrong, the camera and screen are given back at most this long after the reveal should have ended
	GardenMargin = 3, -- the plant is put this far inside the garden fence (studs)

	-- The name card (bottom middle of the screen), coloured by rarity
	Card = {
		Y = 0.8, -- where on screen (0 = top, 1 = bottom)
		Width = 0.46, -- share of the screen width...
		MaxWidth = 420, -- ...but never wider than this (pixels)
		Height = 150, -- pixels
		Outline = 5, -- thickness of the dark outline
		PopSeconds = 0.3, -- the card's pop-in
		MutationScale = 1.4, -- the mutation word ("GOLDEN!") is this much bigger than the name line
	},

	-- The camera: low and close in front of the plant, slowly pulling back.
	-- Distances are times the plant's size, so big plants still fit on screen.
	CameraStart = 11, -- S15 (TFFA): starts wide and low after the dip to black...
	CameraEnd = 6, -- ...and slowly pushes in to this by the time the card is up
	CameraSide = 0.3, -- how far to the side (share of the distance)
	CameraUp = 0.16, -- how high (share of the distance; small = low and heroic). S15: ground level like TFFA (was 0.28)
	CameraGlide = 6, -- how fast the camera glides in from the chase view (bigger = snappier)
	WalkCameraBack = 1.25, -- while it walks off the camera backs away in front of it, this many times further
	-- 2026-11-19: the camera never ends up behind a wall (the end cliff of zone 20, a canyon side).
	-- If a wall is in the way it first swings round less, then tilts up over the wall, and only
	-- as a last resort moves in to just in front of it.
	CameraWallSteps = 6, -- how many smaller swings / higher tilts it tries before the next fix
	CameraWallLift = 1.1, -- the most it tilts up over a wall (radians, about 63 degrees)
	CameraWallGap = 3, -- studs it keeps between the camera and a wall

	-- The placeholder plant's colours (S3 gives every plant its own look)
	Stem = Color3.fromRGB(95, 205, 70),
	Leaf = Color3.fromRGB(130, 225, 85),
	Root = Color3.fromRGB(190, 150, 100),
	Cheek = Color3.fromRGB(255, 150, 160),
	Soil = Color3.fromRGB(120, 78, 44), -- the mound the sprout comes out of
	Crack = Color3.fromRGB(70, 45, 28),
	GlowSeconds = 0.9, -- a mutated plant's glow pulses this fast (seconds per pulse)
}

-- (The old critter reveal's numbers were here until S2; Config.Growth replaced them.
-- What's left is used by the server: the old carrying pose (kept only as a
-- fallback; saves from before S2 with a critter in their hands are put into the
-- garden on load), and which rarity gets a server-wide message.)
Config.CritterRelease = {
	CarryScale = 0.6, -- size of the critter in your hands (times its normal size)
	CarryMaxSize = 1.1, -- ...but never bigger than this (Giant critters)
	AnnounceFrom = "Divine", -- this rarity and higher post a server-wide message: "Selim grew a DIVINE Dawn Duchess!" (S8: the brief says Divine or above; was Mythical)
	AnnounceMinStep = 12, -- S17: ...and only for one of its zone's two rarest plants (5+ rarity steps above the zone's commonest). Zones 1-7 are unchanged; without this, zones 18-20 (commonest plant = Divine) would post on every throw 2026-11-18: now a TIER step (Config.PlantTiers), 12 = a 7-plant zone's two rarest, as before
}

----------------------------------------------------------------------
-- GARDEN AND INCOME (M3, S4: the pen became the garden)
-- (The block keeps its old name, Config.Pen, so older code and saves keep working.)
----------------------------------------------------------------------
Config.Pen = {
	StartSlots = 8, -- S22: a new garden holds this many plants (S4: 6). Older saves keep the slots they had.
	ExpandSlots = 2, -- each "Expand Garden" buys room for this many more plants
	-- S22 (Selim: the garden was maxed in 10 minutes): one of the most expensive things
	-- in the game. Price of the 1st, 2nd, ... expansion. A normal player buys them at
	-- about 24 min, 53 min, 2.2 h, 4.7 h and 9 h (tools/pacing.luau).
	-- Delete this list to go back to the old rule (base x growth below).
	ExpandPrices = { 5e6, 250e9, 5e18, 20e27, 20e36 },
	ExpandBasePrice = 150, -- (old rule) first expansion
	ExpandPriceGrowth = 2.2, -- (old rule) each expansion costs this many times the last
	MaxSlots = 18, -- S22: most plants in a garden (8 + 5 expansions x 2). S4: 30. The Extra Garden Slots gamepass still adds its boxes on top
	MaxOwned = 60, -- most critters one player can own (pen + in hand + picked up).
	-- A catch beyond MaxOwned is sold straight away.
	SellSeconds = 30, -- selling a critter pays this many seconds of its income
	WalkSpeed = 4, -- critters wandering in the pen (studs per second)
	TagDistance = 90, -- how far away the "$X/s" tag over each critter shows (studs). S21: was 60 (bigger garden)
	PlaceSlack = 2, -- you can tap to place this many studs outside the fence and still count as inside
	TapText = "TAP TO PLACE!", -- shows once you walk into your pen carrying a critter; tap a spot to put it there
}

-- S4: the planter boxes in the garden. Each plant stands in its own box.
-- Boxes are laid out in rows across the garden, starting at the gate side:
-- box 1 to 6 is the front row, 7 to 12 the next row, and so on.
-- Columns x Rows must be at least Config.Pen.MaxSlots plus the Extra Garden Slots
-- gamepass (Config.Monetization.Passes, 30 + 6 = 36 = 6 x 6).
Config.Garden = {
	Columns = 6, -- boxes in each row
	Rows = 6, -- rows of boxes (S9: 6th row is for the Extra Garden Slots gamepass, boxes 31-36)
	ColumnSpacing = 8.5, -- studs from one box's centre to the next in a row. S21: was 4.5 (bigger garden)
	RowSpacing = 8.5, -- studs from one row to the next (S9: was 5.5; S21: was 5.0, bigger garden)
	AisleWidth = 5, -- extra studs of path down the middle (lines up with the gate). S21: was 3
	FrontGap = 8, -- studs from the gate fence to the middle of the front row. S21: was 5
}

-- S4 presentation only. Prices, ownership and slot selection stay on the server.
Config.GardenArt = {
 BoxWidth = 6.5, BoxHeight = 0.8, RimThickness = 0.35, -- S21: was 3.8 / 0.65 / 0.25 (bigger garden)
 PlateWidth = 1.05, PlateHeight = 0.45, PlateResolution = 48,
 Wood = Color3.fromRGB(192, 126, 65), Soil = Color3.fromRGB(112, 76, 44),
 LockedWood = Color3.fromRGB(170, 168, 134), LockedSoil = Color3.fromRGB(151, 139, 107),
 Plate = Color3.fromRGB(76, 130, 63),
 SoilTop = 0, BobHeight = 0.16, BobRate = 2.4, Sway = 0.055,
 WanderSpeed = 3.2, WanderRadius = 7, WanderPauseMin = 1, WanderPauseMax = 3.5, -- S22: was 2.4 studs/s, pauses 1-3 s
 RoamWholeGarden = true, -- S22 (Selim): plants walk anywhere in the garden. false = only WanderRadius studs from their spot (S4)
 RoamTries = 4, -- S22: each walk tries this many spots and takes the one furthest from the other plants
 WanderMargin = 2.5, WalkHop = 0.22, WalkRate = 8, TurnSpeed = 6,
 TurnMaxDegrees = 270, -- pre-S24 S20-4: plants never turn faster than this (degrees a second), so one facing away turns round in about 0.7 s instead of whipping. 0 = no limit (the old way)
 IdleLeaf = 0.3, WaveLeaf = 0.6, WaveSeconds = 1.5, WaveEvery = 7,
 VisitorDistance = 12,
 LandSeconds = 0.45, LandHeight = 0.8, CullDistance = 180,
 RareFrom = "Rare", RareOutline = 0.3, RareFill = 0.96,
 ParticleRate = 1.5, ParticleLife = 1.2, ParticleSize = 0.22,
 ParticleSpeed = 0.6, ParticleDistance = 65,
 TagWidth = 100, TagHeight = 28, ExpandDistance = 12, RefreshSeconds = 0.5,
}

-- S3 polish: no changes to reward timing, rolls or delivery.
Config.TrainerArt = {
 Release = 0.36, Impact = 0.78,
 ArcHeight = 2.6, Spin = 7, Recoil = 0.19, RecoilLift = 0.3,
 SeedSize = 1.5, DummySize = 3.4, TargetBack = 8, -- S22: seed was 2.3 (it hid the dummy), dummy 7 studs away
 Dummy = { SpinSeconds = 0.55, SpinTurns = 1, FallSeconds = 0.16, FallDegrees = 85, LieSeconds = 0.45, RiseSeconds = 0.4, OvershootDegrees = 14 }, -- S22: crit spin and level-up knock-down
 ThrowAlongWalkway = true,
 PowerCountSeconds = 0.6, PowerHoldSeconds = 0.9, CritPopSize = 1.6, -- S22: Throw Power count-up over the bar; size of "x5 REP!"  -- S22: you throw along the walkway toward the UPGRADE ring, not at your garden fence (false = S6)
 HandForward = 1.6, HandHeight = 0.75, HandSpacing = 0.65,
 WindBack = -0.65, WindHeight = 2.65, ReleaseForward = 2.35,
 ReleaseHeight = 1.35, FollowForward = 2.1, FollowHeight = -0.05,
 WindPhase = 0.2, RecoverPhase = 0.7, BodyLean = 0,
 TrailCount = 3, TrailWidth = 0.1, TrailLength = 1.3,
 ChipCount = 8, ChipSize = 0.22, ChipTravel = 2.8, ChipLift = 1.8,
 CullDistance = 160, XpSeconds = 0.28, XpRise = 48,
 Gold = Color3.fromRGB(255, 201, 51), Wood = Color3.fromRGB(165, 103, 57),
 Straw = Color3.fromRGB(242, 203, 115), Target = Color3.fromRGB(223, 72, 61),
 SeedColors = { Color3.fromRGB(176, 112, 56), Color3.fromRGB(122, 78, 44),
  Color3.fromRGB(139, 92, 60), Color3.fromRGB(241, 139, 37), Color3.fromRGB(95, 175, 66),
  -- S17: trainers 6-15
  Color3.fromRGB(255, 205, 50), Color3.fromRGB(150, 200, 60), Color3.fromRGB(190, 230, 255), Color3.fromRGB(110, 90, 90), Color3.fromRGB(255, 90, 160),
  Color3.fromRGB(170, 120, 230), Color3.fromRGB(220, 175, 80), Color3.fromRGB(150, 150, 170), Color3.fromRGB(215, 215, 235), Color3.fromRGB(120, 220, 100) },
 Leaf = Color3.fromRGB(65, 125, 52), Cream = Color3.fromRGB(255, 231, 177),
 UpgradeSide = 9, UpgradeHeight = 4.3, UpgradeRing = 3,
}
-- S11: world models authored in Blender (assets/s11/S11 world models.blend).
-- Enabled = false brings back the old code-built blocks.
Config.WorldArt = {
 Enabled = true,
 ScaleJitter = 0.12, -- props and trees vary up to 12% in size
 TurnProps = true, -- props and trees face random directions
 StallMinHeight = 0.72, -- small stalls never get lower than this share of full height
}
Config.InteractionArt = {
 CarryForward = 1.35, CarryBaseY = -0.35, CarrySide = 0.65, CarryMaxHeight = 2.6,
 CarryHandY = 0.22, CarryRock = 0.025, CarryRockRate = 2.4,
 TrainingCameraBack = 12, TrainingCameraSide = 7, TrainingCameraUp = 5,
 TrainingCameraFocusY = 1, TrainingCameraFov = 60, TrainingCameraPortraitFit = 0.8,
 TrainingHoldForce = 1e8, TrainingHoldResponse = 100, TrainingGroundClearance = 0,
 CrankOrbit = 0.85, CrankHeight = 0.65, CrankReach = 1.3, CrankHandSpacing = 0.2,
}
-- S10 feel fix: the flight HUD, like TFFA: one big luck number, LUCK under it,
-- the zone in a dark pill. Nothing else while the seed flies.
Config.FlightHud = {
 Top = 44, -- pixels from the top of the screen
 Width = 0.5, Height = 0.24, -- share of the screen
 LuckShare = 0.56, WordShare = 0.16, PillShare = 0.2, PillWidth = 0.62, -- shares of that box
 LuckOutline = 4.5,
 PillTransparency = 0.55,
 -- the number warms up as luck climbs: white -> yellow -> orange -> pink -> purple (reached at LuckColorTop)
 -- S18: no purple in the UI; the top is a hot red, then the rainbow (RainbowFrom)
 LuckColors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 230, 70), Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 60, 60) },
 LuckColorTop = 400, -- S21: log scale now (was 20 on an even scale); LUCK reaches 10,000X
 LuckPopStep = 1.15, -- S21: above 10X the number pops each time it grows this much (x1.15)
 WholePop = 1.25, -- the number bumps this much every time it passes a whole X (2X, 3X ...)
 ZonePop = 1.5, ZoneLuckPop = 1.55, -- crossing into a new zone
 HeatFrom = 2.5, HeatFull = 100, HeatMax = 0.45, -- S21: HeatFull was 12 -- screen edges glow from this luck, fullest at HeatFull
 -- S18: the number shakes at high luck (pixels), and past RainbowFrom it cycles through the rainbow
 ShakeFrom = 60, ShakeFull = 3000, ShakeMax = 5, -- S21: was 8 / 35
 RainbowFrom = 1000, RainbowSpeed = 0.5, -- S21: was 25 (Clockwork Garden and beyond now)
}
Config.FlightArt = {
 ChaseBack = 14, ChaseUp = 3.5, ChaseLook = 9, ChaseLookDown = 0.5,
 Fov = 7, FovGlide = 5, Bank = 0.018, BankRate = 1.8,
 SpeedStreaks = 14, StreakInset = 0.18, StreakLength = 0.12,
 StreakSeconds = 0.42, StreakOuter = 0.65, StreakWidth = 3, StreakTransparency = 0.55,
 ZoneKick = 4, ZoneKickSeconds = 0.45,
}
Config.RevealArt = {
 StageSparkles = 10, WakeSparkles = 24, BurstSize = 0.55,
 -- A gentle common reward leaves room for the rare payoff. Geometry stays bounded.
 RarityEffects = {
  Common = {Rays=4,Motes=2,Stage=4,Wake=8,Card=8},
  Uncommon = {Rays=6,Motes=3,Stage=5,Wake=10,Card=10},
  Rare = {Rays=8,Motes=4,Stage=6,Wake=14,Card=14},
  Epic = {Rays=10,Motes=5,Stage=8,Wake=18,Card=18},
  Legendary = {Rays=12,Motes=6,Stage=10,Wake=24,Card=24},
  Mythical = {Rays=12,Motes=6,Stage=10,Wake=24,Card=28},
  Divine = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Prismatic = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  -- S17: hidden top tiers (S21 gives each its own signature effect)
  Cosmic = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Celestial = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Eternal = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Infinite = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  -- 2026-11-18 more plants: the eight new top tiers (each has its own signature too)
  Luminous = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Stellar = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Ethereal = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Primordial = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Supreme = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Transcendent = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Godly = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Omega = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
  Secret = {Rays=12,Motes=6,Stage=10,Wake=24,Card=32},
 },
 SuspenseText = "WHAT WILL GROW?", SuspenseY = 0.18, SuspenseHeight = 40,
 NameSeconds = 0.95, NameStepSeconds = 0.075, NamePop = 1.15,
 AnticipationShake = 0.045, AnticipationRate = 22, MoteContraction = 0.32, DotSeconds = 0.25,
 RingCount = 12, RingRadius = 2.3, RingWidth = 0.12, RingLife = 0.5,
 OrbitBits = 6, OrbitRadius = 2.8, OrbitHeight = 0.7, OrbitSpeed = 2.4,
 OrbitSize = 0.18, OrbitFade = 0.35, OrbitLift = 3,
 Sway = 0.06, SwayRate = 2.8, LeafLift = 0.6, SettleSeconds = 0.45,
 CameraOrbit = 0.16, CameraHeightFit = 1.4, CameraMargin = 1.18,
 CameraFocusGlide = 7, PlantScreenY = 0.39,
 FlashSeconds = 0.22, FlashTransparency = 0.76,
 CardMinWidth = 270, CardMinHeight = 112, CardScreenHeight = 0.27,
 ContinueText = "Tap to continue", ContinueHeight = 20, ContinueGap = 5,
 -- S10 feel fix: the TFFA-style payoff (no card box, no rarity word). [0] = ordinary
 -- result ... [4] = INSANE LUCK! (Config.Growth.Drama picks the level).
 Payoff = {
  NameY = 0.8, -- the name sits this far down the screen (0 = top, 1 = bottom)
  NameHeight = 0.085, NameMin = 34, NameMax = 70, -- letter height: share of screen height, clamped (pixels)
  NameOutline = 5,
  MutationShare = 0.62, -- the mutation word above the name, times the name's height
  InfoShare = 0.5, -- the $/s line under the name, times the name's height
  IncomeColor = Color3.fromRGB(140, 255, 110),
  NewColor = Color3.fromRGB(255, 150, 40),
  CalmColor = Color3.fromRGB(255, 255, 255), -- edge glow colour for an ordinary result (lucky ones use Config.LuckArt.Colors)
  EdgeShare = 0.28, -- how far the edge glow reaches in from the screen edges
  EdgeStrength = { [0] = 0.0, [1] = 0.35, [2] = 0.5, [3] = 0.62, [4] = 0.75, [5] = 0.85 }, -- 0 = no glow. S21: [5] = Secret
  LetterEase = 1.6, -- bigger = the last letters take longer (suspense)
  LetterPop = 1.07, -- each new letter bumps the name this much
  NamePop = { [0] = 1.15, [1] = 1.3, [2] = 1.45, [3] = 1.6, [4] = 1.8, [5] = 2.1 },
  FlashFrom = { [0] = 0.8, [1] = 0.6, [2] = 0.45, [3] = 0.3, [4] = 0.15, [5] = 0.05 }, -- payoff flash (0 = solid)
  FlashSeconds = { [0] = 0.2, [1] = 0.3, [2] = 0.4, [3] = 0.55, [4] = 0.75, [5] = 1.1 },
  Shake = { [0] = 0, [1] = 0.08, [2] = 0.14, [3] = 0.22, [4] = 0.32, [5] = 0.42 }, -- camera shake at the payoff (studs)
  BurstPerDrama = 10, -- extra sparkles per level
  ContinueBottom = 18,
 },
}

----------------------------------------------------------------------
-- S21: LANDING AND REVEAL, 1000x. Presentation only: the server has already rolled
-- the plant; every effect shows that real result (no fake-outs, no near-misses).
----------------------------------------------------------------------
-- Reveal levels (Config.Growth.Drama picks one from the result's luck label and the
-- plant's place in its zone):
--   0 quick pop   1-2 + a light pillar   3 + sunburst and an orbiting camera
--   4 + a sky flash and a beam everyone in the server sees   5 (Secret) the whole server stops
-- 2026-11-18: HUGE MUTANTS (Selim: "mutated plants have to feel and look HUGE").
-- Looks only. A mutated plant grows at its normal size, then PUMPS UP to its full
-- mutated size (Config.Mutations Scale) in a few beats, with a ground thump each beat,
-- and the camera pulls back only part of the way, so it towers over the screen.
Config.HugeReveal = {
	Enabled = true,
	Delay = 0.3, -- seconds after its eyes open before the first beat
	Beats = 3, -- inflating beats...
	BeatSeconds = 0.2, -- ...each this long (fast swell, tiny settle)
	BeatOvershoot = 1.08, -- each beat swells this much past where it stops
	SettleSeconds = 0.3, -- after the last beat it bounces this long to its final size
	CameraFollow = 0.5, -- 0..1: the camera backs off only this share of the growth (smaller = it looks bigger)
	ScreenFill = 0.78, -- the camera lets a huge plant fill the screen this much more (1 = normal framing)
	CameraLow = 0.4, -- the camera sinks to this share of its usual height, looking up at it
	Shake = 0.45, -- screen shake each beat (studs)
	RingSize = 2.4, -- the dust ring each beat (times the plant's grown size)
	Cubes = 10, -- soil cubes thrown up each beat
	Stamp = "HUGE!", -- the stamp that slams on at the last beat
	SizeText = "x{size} SIZE", -- under it ({size} = how many times bigger)
	StampColor = Color3.fromRGB(255, 225, 60),
	StampY = 0.2, -- where on screen (0 = top)
	StampHeight = 0.11, -- share of the screen height
	StampSeconds = 1.6, -- how long it stays
}

Config.RevealLevels = {
	PillarFrom = 1, -- a pillar of light rises out of the ground at the payoff from this level
	PillarHeight = { [1] = 30, [2] = 45, [3] = 60, [4] = 90, [5] = 140 }, -- studs
	PillarWidth = 2.2, -- times the plant's size
	OrbitFrom = 3, -- the camera swings round the plant from this level...
	OrbitTurn = { [3] = 0.9, [4] = 1.5, [5] = 2.4 }, -- ...this many radians by the time the name is complete (0.16 below)
	SkyFlashFrom = 4, -- the sky flashes white-gold for a moment at the payoff
	SkyFlash = { [4] = 0.55, [5] = 0.8 }, -- how strong (1 = solid)
	WhipFrom = 3, -- a quick whip-pan (FOV snap) the moment the name completes
	WhipFov = { [3] = 10, [4] = 14, [5] = 20 }, -- degrees
	-- the crack in the mound glows in the plant's real colour; higher levels crack wider
	-- and shoot light out of it while it builds
	CrackGlow = { [0] = 0.0, [1] = 0.35, [2] = 0.5, [3] = 0.65, [4] = 0.8, [5] = 1 }, -- 0 = plain dark crack
	CrackRays = { [0] = 0, [1] = 0, [2] = 2, [3] = 3, [4] = 5, [5] = 8 }, -- light shafts out of the crack
	CrackRayHeight = 9, -- studs, times the plant's size, at full build
	CrackWiden = { [0] = 1, [1] = 1.2, [2] = 1.4, [3] = 1.7, [4] = 2, [5] = 2.6 }, -- the crack opens this much wider
}

-- S21: each of the five hidden top tiers has its own signature effect at the payoff
-- (Cosmic star swirl, Celestial halo rings, Eternal rose-gold petals, Infinite
-- colour-cycling aura, Secret golden shatter). Sizes are times the plant's size.
Config.RevealSignatures = {
	Cosmic = { Kind = "StarSwirl", Count = 18, Radius = 4.5, Height = 9, Seconds = 3, Colors = { Color3.fromRGB(70, 140, 255), Color3.fromRGB(150, 220, 255), Color3.fromRGB(255, 255, 255) } },
	Celestial = { Kind = "HaloRings", Count = 4, Radius = 3.4, Rise = 8, Seconds = 3, Colors = { Color3.fromRGB(255, 225, 120), Color3.fromRGB(255, 250, 230) } },
	Eternal = { Kind = "Petals", Count = 40, Radius = 7, Height = 12, Seconds = 3.5, Colors = { Color3.fromRGB(240, 160, 150), Color3.fromRGB(255, 205, 180), Color3.fromRGB(250, 220, 160) } },
	Infinite = { Kind = "ColourAura", Count = 3, Radius = 3.2, Height = 7, Seconds = 4, Speed = 0.6 },
	-- 2026-11-18 more plants: the eight new top tiers (RevealSignature.lua says what each looks like)
	Luminous = { Kind = "SunRays", Count = 16, Radius = 5, Seconds = 3, Colors = { Color3.fromRGB(255, 170, 50), Color3.fromRGB(255, 225, 120) } },
	Stellar = { Kind = "Constellation", Count = 7, Radius = 4.5, Height = 5, Seconds = 3.2, Colors = { Color3.fromRGB(110, 210, 255), Color3.fromRGB(230, 248, 255) } },
	Ethereal = { Kind = "Wisps", Count = 8, Radius = 3.5, Height = 9, Seconds = 3.4, Colors = { Color3.fromRGB(200, 255, 240), Color3.fromRGB(150, 240, 215), Color3.fromRGB(255, 255, 255) } },
	Primordial = { Kind = "Vines", Count = 5, Radius = 3.2, Height = 7, Seconds = 3.4, Colors = { Color3.fromRGB(80, 180, 60), Color3.fromRGB(130, 235, 100), Color3.fromRGB(255, 220, 90) } },
	Supreme = { Kind = "Crown", Radius = 1.6, Height = 12, Seconds = 3.2, Colors = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(255, 60, 70) } },
	Transcendent = { Kind = "Ascend", Count = 4, Radius = 2.6, Height = 26, Seconds = 3.5, Colors = { Color3.fromRGB(255, 245, 130), Color3.fromRGB(255, 255, 230) } },
	Godly = { Kind = "Wings", Count = 6, Radius = 4.2, Seconds = 3.4, Colors = { Color3.fromRGB(40, 230, 210), Color3.fromRGB(240, 255, 250), Color3.fromRGB(150, 245, 230) } },
	Omega = { Kind = "Nova", Count = 7, Radius = 8, Seconds = 3.8 }, -- Tiers (every rarity colour) is filled in just below
	Secret = { Kind = "GoldShatter", Count = 34, ScreenShards = 26, Radius = 9, Seconds = 3.5, Colors = { Color3.fromRGB(255, 215, 40), Color3.fromRGB(255, 245, 190), Color3.fromRGB(255, 255, 255) } },
}

do -- 2026-11-18: Omega's Nova runs through every rarity colour
	local tiers = {}
	for _, r in Config.Rarities do
		if r.Id ~= "Common" and r.Id ~= "Omega" then
			table.insert(tiers, r.Color)
		end
	end
	Config.RevealSignatures.Omega.Tiers = tiers
end

-- S21: what the rest of the server sees. Reveal level BeamFrom+ puts a beam of light in
-- the sky at the spot (visible down the valley and from the hub) and a line in chat.
Config.RevealSocial = {
	BeamFrom = 4,
	BeamSeconds = { [4] = 9, [5] = 16 },
	BeamHeight = 900, -- studs
	BeamLift = 45, -- studs: seen from close by (the grower), the beam starts this high so it never hides the plant
	BeamNear = 160, -- studs: "close by"
	BeamWidth = { [4] = 7, [5] = 14 },
	BeamRings = { [4] = 3, [5] = 6 }, -- rings climbing the beam
	ChatFrom = 4, -- a line in chat for reveal level 4+ ("Selim grew a Dawn Duchess!")
	ChatColor = Color3.fromRGB(255, 200, 40),
	-- Secret: everyone's screen gets a gold flash and a banner, even mid-throw
	SecretFlash = 0.5,
	SecretBannerSeconds = 4.5,
}

-- S21: tiered landing impact by seed (Config.Seeds index): the bigger the seed, the bigger the
-- hit. From = first seed index of each tier.
Config.LandingImpact = {
	Tiers = {
		{ From = 1, Kind = "Puff", Rings = 1, Cubes = 6, Shake = 0 },
		{ From = 4, Kind = "Crater", Rings = 2, Cubes = 12, Shake = 0.12, CraterSize = 7, CraterSeconds = 2.5 },
		{ From = 8, Kind = "Shockwave", Rings = 3, Cubes = 20, Shake = 0.22, CraterSize = 10, CraterSeconds = 3, Shock = 34 },
		{ From = 12, Kind = "Shockwave", Rings = 4, Cubes = 30, Shake = 0.3, CraterSize = 14, CraterSeconds = 3.5, Shock = 50, Pillar = true },
	},
	CraterColor = Color3.fromRGB(120, 82, 50),
	BounceMark = 0.7, -- each bounce leaves a flat dirt scuff this big (x the bounce puff; 0 = off)
	BounceMarkSeconds = 4, -- how long a scuff stays before it fades
}

-- S15: how the reveal starts (Throw Food For Animals): the screen dips to black,
-- the camera cuts to a low ground-level view of the seed, and a soft dark
-- vignette frames it until the name is complete.
-- S15: the My Plants panel, laid out like TFFA's "My Animals" (docked right).
Config.PlantsPanel = {
	Width = 0.3, Height = 0.8, -- share of the screen
	MinWidth = 300, MaxWidth = 380, MaxHeight = 620, -- pixels
	EdgeGap = 14, DropY = 10, -- gap from the right edge; nudge down (pixels)
	SlideFrom = 420, -- it slides in from this far off the right edge
	HeaderHeight = 56,
	PillWidth = 86, PillRight = 58, -- the "2/6" pill in the header
	SubHeight = 22, -- "IN YOUR GARDEN 2/6"
	RowHeight = 112, RowGap = 8, -- tall enough that EQUIP and SELL are each 46 px (thumb size)
	PortraitMax = 84, -- the plant picture's biggest size (pixels)
	Portrait3D = true, -- S22 (Selim): the picture is the real 3D plant (false = the S15 drawn face)
	PortraitFov = 34, PortraitDistance = 1.3, PortraitLift = 0.12, -- S22: 3D camera (smaller distance = plant fills more)
	PortraitAmbient = Color3.fromRGB(205, 213, 218),
	ButtonWidth = 104, -- EQUIP / SELL
	PortraitColor = Color3.fromRGB(127, 224, 255),
	EquipBestHeight = 56,
	EquipBestColor = Color3.fromRGB(255, 160, 40),
	-- Playtest 2026-11-18 (Selim): selling has its own menu at the Sell stall, with SELL ALL.
	SellInPlants = false, -- true = My Plants rows get their SELL button back too
	SellTitle = "Sell Plants",
	SellHeaderColor = Color3.fromRGB(90, 200, 70), -- green, like money
	SellAllColor = Color3.fromRGB(235, 70, 60),
	SellAllConfirmSeconds = 3, -- tap SELL ALL, then tap again within this long to sell
	SellNote = "Garden plants are kept",
	SellEmpty = "Nothing to sell! Plants in your garden are kept.",
}

Config.RevealCut = {
	DipSeconds = 0.42, -- the whole dip (in + out); 0 = no dip, glide like before
	DipHold = 0.06, -- seconds held fully dark
	DipColor = Color3.fromRGB(8, 12, 6),
	VignetteShare = 0.34, -- how far in from each edge the vignette reaches
	VignetteStrength = 0.35, -- 0 = solid at the very edge, 1 = invisible
	VignetteColor = Color3.fromRGB(10, 30, 8),
}

Config.Income = {
	TickSeconds = 1, -- pay income this often
	OfflineCapHours = 4, -- income keeps running while you're away, up to this long
	OfflineMinSeconds = 60, -- away for less than this: no "Welcome back" card
}

-- S17: ZONE DISCOVERY. The first time your seed stops in a zone you haven't
-- discovered, you discover it (and every zone before it you flew past) and get
-- cash: for each newly discovered zone, its commonest plant's income x RewardSeconds.
-- (Old saves start with every zone up to their best throw already discovered.)
Config.Discovery = {
	RewardSeconds = 300,
}

-- S17: ZONE COMPLETION. Find all of a zone's plants for the Index and your whole
-- garden earns IncomeBonus more, for good (+5% per completed zone, adding up).
Config.ZoneCompletion = {
	IncomeBonus = 0.05,
}

----------------------------------------------------------------------
-- S9: PLANTS IN YOUR HANDS (the inventory)
-- Plants in My Plants can be put in your hands (Equip) or put away (Unequip).
-- Carrying a plant never stops you throwing.
----------------------------------------------------------------------
Config.Inventory = {
	-- true: when a throw grows a new plant while you're holding one, the one you
	-- held goes back to My Plants and the new one goes into your hands.
	-- false: you keep holding the old one and the new one goes to My Plants.
	NewPlantToHand = true,
	-- true: Equip Best with a full garden puts the best plant that didn't fit
	-- into your hands (the rest go to My Plants).
	EquipBestFillsHand = true,
	-- S9 fix: every plant in your hands or in My Plants is also an item in the
	-- Roblox hotbar (bottom of the screen). Tap one to hold it, tap it again to
	-- put it away. Plants in the garden aren't in the hotbar.
	HotbarTools = true, -- false = no hotbar items (My Plants Equip still works)
}

----------------------------------------------------------------------
-- S9: GAMEPASSES AND DEV PRODUCTS
-- Id = the number Roblox gives the gamepass / product when you create it on the
-- Creator Dashboard (see the S9 milestone note). 0 = not set up yet: the button
-- says so and nothing can be bought (in Studio, Config.Testing.StudioFakePurchases
-- lets you test them for free).
-- Robux = the price, only used for the label on the button. The real price is
-- the one you set on the Creator Dashboard, so keep both the same.
-- Hard lines (from the brief): odds shown on every paid random item, no fake
-- timers or fake stock, no near-miss animations on paid rolls, and nothing paid
-- ever adds throw distance (the Longest Throw board stays Throw Power and skill).
----------------------------------------------------------------------
Config.Monetization = {
	Passes = {
		{ Key = "DoubleMoney",    Id = 2092671182, Robux = 199, Name = "2x Money",           Text = "Your garden earns twice as much (offline too)." },
		{ Key = "DoubleTraining", Id = 2092971101, Robux = 149, Name = "2x Training",        Text = "Seed Toss Trainers give twice the Throw Power XP." },
		{ Key = "ExtraThrow",     Id = 2092419085, Robux = 299, Name = "+1 Seed per Throw",  Text = "Every throw grows a second plant, straight into My Plants." },
		{ Key = "ExtraSlots",     Id = 2094417152, Robux = 99,  Name = "Extra Garden Slots", Text = "+6 planter boxes, on top of the ones you buy." },
	},
	Products = {
		{ Key = "LuckyThrow",    Id = 3733064351, Robux = 8,   Name = "100x Luck Throw",  Text = "Your next throw grows its plant with 100x LUCK." },
		-- 2026-11-18 (Selim): the two luck popups (Config.LuckOffers). Make both dev
		-- products on the Creator Dashboard and put their Ids here.
		{ Key = "MegaLuckThrow",    Id = 3733064886, Robux = 28, Name = "500x Luck Throw", Text = "Your next throw grows its plant with 500x LUCK." },
		{ Key = "LuckyThrowBundle", Id = 3733065037, Robux = 38, Name = "3 Lucky Throws",  Text = "Your next 3 throws grow their plants with 100x LUCK." },
		{ Key = "ServerLuck",    Id = 3733064470, Robux = 99,  Name = "Server Luck Boost", Text = "Everyone in this server gets 2x LUCK for 15 minutes." },
		{ Key = "WeatherSummon", Id = 3733064575, Robux = 49,  Name = "Summon Rain",      Text = "Starts a Rain event for the whole server." },
		{ Key = "SeedPack",      Id = 3733064679, Robux = 79,  Name = "Seed Pack",        Text = "Grows 3 plants from the furthest zone you've reached, with 10x LUCK." },
	},

	DoubleMoney = 2, -- 2x Money: garden income (and offline income) x this
	DoubleMoneySell = false, -- true: selling plants pays x DoubleMoney too
	DoubleTraining = 2, -- 2x Training: trainer XP x this
	ExtraSeeds = 1, -- +1 Seed per Throw: extra plants each throw grows (they go to My Plants)
	ExtraSlots = 6, -- Extra Garden Slots: planter boxes added (can go past Config.Pen.MaxSlots)

	-- 100x Luck Throw: each purchase = ONE throw. The next throw uses it up.
	-- LUCK multiplies only the plant roll (rarer plants), never distance or mutations.
	LuckyThrowLuck = 100,
	LuckyThrowsPerPurchase = 1,
	-- 500x Luck Throw (the popup when you step onto the throw strip): MegaLuck for
	-- MegaLuckThrowsPerPurchase throws. Used before any 100x throws you have.
	MegaLuck = 500,
	MegaLuckThrowsPerPurchase = 1,
	-- 3 Lucky Throws (the popup when you walk off the strip without throwing):
	-- this many 100x Luck Throws (LuckyThrowLuck) per purchase.
	LuckyBundleThrows = 3,

	-- Server Luck Boost: everyone in the server, for this long. Buying it while
	-- it's on adds the time on top (the boost itself never stacks).
	ServerLuck = 2,
	ServerLuckMinutes = 15,

	-- Summon Rain: if weather is already on, the summoned Rain starts right after it.
	SummonEvent = "Rain",

	-- Seed Pack: grows PackPlants plants from the furthest zone you've reached,
	-- with PackLuck. They go to My Plants (full = sold, like a normal throw).
	PackPlants = 3,
	PackLuck = 10,

	ReceiptMemory = 50, -- purchases remembered per player so one is never given twice
}

-- LUCK POPUPS (2026-11-18, Selim, like TFFA). Step onto the throw strip: a popup
-- offers ThrowOffer. Walk off the strip without throwing: a popup offers
-- LeaveOffer. Both show every time, except when you already have a lucky throw
-- ready (SkipWhenReady). Keys are dev products in Config.Monetization.Products.
Config.LuckOffers = {
	Enabled = true,
	ThrowOffer = "MegaLuckThrow", -- 500x LUCK, 1 throw, 28 Robux
	LeaveOffer = "LuckyThrowBundle", -- 100x LUCK, 3 throws, 38 Robux
	SkipWhenReady = true,
}

-- Saving (Roblox DataStores). In Studio this only works after the game is
-- published and "Enable Studio Access to API Services" is on (see Setup and tools).
Config.Save = {
	Enabled = true,
	StoreName = "SiegeEngine_v1", -- change the name to start everyone fresh
	AutosaveSeconds = 60,
}

-- Testing helpers (M4). These only work in Roblox Studio, never in the real game.
Config.Testing = {
	StudioMoney = 0, -- e.g. 10000000: in Studio, you start each Play with at least this much money (0 = off)
	-- S1: e.g. 1400: in Studio, every throw uses at least this much power (max range = 80 + power x 4),
	-- so you can throw down the whole valley without training. 0 = off.
	StudioThrowPower = 0,
	-- S9: true = in Studio the shop's gamepass / product buttons give them for
	-- free (gamepasses only until you stop Play), so you can test without Robux.
	StudioFakePurchases = false,
	-- S9 fix: true = in Studio, the Output window prints each plant a throw gives
	-- (the +1 Seed plant too) and each Equip / Unequip, to help find problems.
	StudioInventoryLog = true,
	-- A1: a "TOUR" button (Studio only) that flies the camera down the whole valley and back.
	ValleyTour = true, -- false = no button
	TourSeconds = 45, -- one way, from the throw spot to the end of the valley
	TourHeight = 35, -- camera height above the valley floor (studs)
	-- S10: preview the bigger reveals in Studio. 1-4 = every throw's reveal plays at
	-- least this luck level (4 = INSANE LUCK!). Only the show changes, not the plant. 0 = off.
	StudioRevealLevel = 0,
	-- S17: true = in Studio every throw has the strongest Throw Power (reaches the end
	-- of the 20th zone with a Green shot), so you can throw through every zone straight away.
	StudioMaxPower = false,
	-- S24: in Studio every throw's plant gets this any-throw mutation, e.g. "Galaxy" or
	-- "Diamond", so you can see it without waiting 1 in 50,000 throws. "" = off.
	StudioMutation = "",
	-- S24: in Studio every plant grown during a weather event gets its mutation (true),
	-- instead of the real 1 in 4 chance. false = the real chance.
	StudioWeatherMutation = false,
}

-- Screen panels (My Critters, critter card)
Config.UI = {
	HeaderA = Color3.fromRGB(95, 186, 222), -- solid studded sky-blue headers
	HeaderB = Color3.fromRGB(95, 186, 222), -- retained for old consumers
	Panel = Color3.fromRGB(255, 250, 240),
	-- Playtest 2026-11-18: "Auto" = the phone layout only on touch screens (a PC always gets
	-- the PC layout, whatever its window size). "Always" / "Never" force it, for testing.
	PhoneLayout = "Auto",
	Row = Color3.fromRGB(230, 241, 218),
	Close = Color3.fromRGB(235, 55, 60),
	Green = Color3.fromRGB(90, 210, 70),
	Blue = Color3.fromRGB(60, 160, 255),
	Red = Color3.fromRGB(235, 70, 60),
	ActionCooldown = 0.25, -- seconds between button presses (no tap spamming)
	Ink = Color3.fromRGB(52, 69, 48),
	Paper = Color3.fromRGB(255, 250, 240),
	Muted = Color3.fromRGB(151, 166, 147),
	Gold = Color3.fromRGB(255, 201, 64),
	ToastHeight = 104,
	UpgradeToastHeight = 160,
	PlantRowHeight = 142,
	PlantActionY = 82,
	PlantActionHeight = 48,
	ButtonRadius = 7,
	ButtonDepth = 5,
	ButtonShade = 0.22,
	StudSpacing = 24,
	StudSize = 6,
	StudTransparency = 0.84,
	MotionSeconds = 0.2,
}

----------------------------------------------------------------------
-- LEADERBOARDS (S8): three boards on the cliff behind the spawn.
-- Stat = what the board ranks (don't change these three words):
--   "BestThrow" = longest throw ever, in studs (Throw Power and skill only)
--   "Grown"     = plants grown ever (selling doesn't lower it)
--   "Money"     = money right now
-- Store = the saved name of the board's all-servers list. Changing a Store name
-- starts that board fresh. Id is the board's name in the map (keep it).
-- Suffix = text after the number on the board. Money shows as "$1.2M".
----------------------------------------------------------------------
Config.Leaderboards = {
	{ Id = "BiggestHit",   Title = "LONGEST THROW", Stat = "BestThrow", Store = "LB_LongestThrow_v1", Header = Color3.fromRGB(60, 170, 255), Suffix = " studs" }, -- S15: sky blue (was purple)
	{ Id = "MostCritters", Title = "MOST PLANTS",   Stat = "Grown",     Store = "LB_MostPlants_v1",   Header = Color3.fromRGB(255, 140, 40), Suffix = "" },
	-- S17: money now goes past what an all-servers list can hold (about 9 quintillion), so
	-- Richest saves floor(log10(money + 1) x 1,000,000) in a new list and turns it back into money to show it.
	-- Longest Throw (45,000 max) and Most Plants are small whole numbers and stay as they are.
	{ Id = "TopMoney",     Title = "RICHEST",       Stat = "Money",     Store = "LB_Richest_v2",      Header = Color3.fromRGB(80, 200, 70),  Suffix = "", Encode = "Log10" },
}
Config.LeaderboardRows = 10
-- S8: how the boards update. Every RefreshSeconds the server saves each player's
-- numbers to the all-servers lists and reads the top rows back. If the lists
-- can't be reached (Studio before the game is published, or Roblox is down) the
-- boards show the players in this server instead.
Config.LeaderboardUpdate = {
	RefreshSeconds = 60,
	FirstRefreshSeconds = 5, -- the first fill after the server starts
}
-- 2026-11-19 (Selim: "remove my name from the leaderboards and the podium"):
-- these people never show on the three boards or the winners' podium, so players
-- who don't have the admin panel only compete with each other. Their own saved
-- numbers stay safe in their save; they're just not listed. A hidden player's old
-- row is taken off the all-servers lists the next time they play (and comes back
-- by itself if this is turned off).
Config.LeaderboardHide = {
	Owner = true, -- the game's owner (a group game: the group's owner)
	Admins = true, -- everyone in Config.Admin.UserIds (they can give themselves money)
	UserIds = {}, -- more people to hide by Roblox user id, e.g. { 12345678 }
}

----------------------------------------------------------------------
-- INDEX (S8): every plant you've ever grown is "found" and stays found
-- (S9's rebirth keeps it). The Index shows each zone's plants as silhouettes
-- until found, and "Found: 12/42".
----------------------------------------------------------------------
Config.Index = {
	CountLockedZones = false, -- false: plants of zones not in the valley yet (Sky Garden) aren't counted or shown
}

----------------------------------------------------------------------
-- QUESTS (S8): one quest at a time, shown at the top of the screen.
-- Finish it and you get the Reward money, then the next one starts. After the
-- last one, the Repeat quests go round and round forever with bigger goals.
--
-- Kind = what to do. Goal = how many / how much.
--   Throw      throw Goal seeds
--   Grow       grow Goal plants (any)
--   GrowRarity grow Goal plants of Rarity or rarer
--   Plant      plant Goal plants in your garden
--   Sell       sell Goal plants
--   Zone       throw a seed into zone number Goal (2 = Berry Forest)
--   Seed       own seed number Goal (2 = Sprouty Seed)
--   Trainer    own trainer number Goal (2 = Pinecone Toss)
--   Power      reach Throw Power Goal
--   Find       find Goal plants for the Index
--   Boxes      have Goal planter boxes
--   Income     earn Goal $/s from your garden
--   Distance   throw a seed Goal studs
--   Discover   discover zone number Goal (S23)
--   CompleteZone  find every plant of zone number Band for the Index (S23; Goal is filled in)
--   Zones      have Goal zones complete in the Index (S23)
--   Perfect    throw Goal Perfects in a row (S23; a throw that isn't Perfect starts it again)
-- S23: a quest can pay RewardSeconds of your garden's income instead of a fixed
-- Reward, so the late quests keep up with late money.
-- Text = what the quest says. {goal}, {zone}, {seed}, {trainer} and {rarity} are
-- filled in for you. Target = where the yellow ground arrows point new players:
-- "ThrowSpot", "Garden", "Trainer", "SeedStands", "SellStall" ("" = no arrows).
-- Count quests (Throw, Grow, GrowRarity, Plant, Sell) count from when the quest
-- starts. The others are done as soon as they're true, even if you did it earlier.
----------------------------------------------------------------------
Config.Quests = {
	GuideUntil = 8, -- the yellow ground arrows show for quests 1 to this one (S22: was 9; the garden quest moved later)
	List = {
		{ Kind = "Throw",      Goal = 1,   Reward = 10,      Target = "ThrowSpot",  Text = "Throw your first seed!" },
		{ Kind = "Plant",      Goal = 1,   Reward = 15,      Target = "Garden",     Text = "Plant it in your garden" },
		{ Kind = "Power",      Goal = 30,  Reward = 20,      Target = "Trainer",    Text = "Train to {goal} Throw Power" },
		{ Kind = "Grow",       Goal = 5,   Reward = 30,      Target = "ThrowSpot",  Text = "Grow {goal} plants" },
		{ Kind = "Seed",       Goal = 2,   Reward = 40,      Target = "SeedStands", Text = "Buy the {seed}" },
		{ Kind = "Zone",       Goal = 2,   Reward = 100,     Target = "ThrowSpot",  Text = "Throw a seed into {zone}" },
		{ Kind = "Trainer",    Goal = 2,   Reward = 100,     Target = "Trainer",    Text = "Upgrade to the {trainer}" },
		{ Kind = "Find",       Goal = 8,   Reward = 200,     Target = "ThrowSpot",  Text = "Find {goal} plants for your Index" },
		{ Kind = "GrowRarity", Goal = 1,   Reward = 400,     Target = "", Rarity = "Epic",      Text = "Grow an {rarity} plant or rarer" },
		{ Kind = "Seed",       Goal = 3,   Reward = 500,     Target = "", Text = "Buy the {seed}" },
		{ Kind = "Zone",       Goal = 3,   Reward = 1500,    Target = "", Text = "Throw a seed into {zone}" },
		{ Kind = "Trainer",    Goal = 3,   Reward = 1500,    Target = "", Text = "Upgrade to the {trainer}" },
		{ Kind = "Income",     Goal = 100, Reward = 2000,    Target = "", Text = "Earn ${goal}/s from your garden" },
		{ Kind = "Find",       Goal = 15,  Reward = 3000,    Target = "", Text = "Find {goal} plants for your Index" },
		{ Kind = "Zone",       Goal = 4,   Reward = 8000,    Target = "", Text = "Throw a seed into {zone}" },
		{ Kind = "Seed",       Goal = 4,   Reward = 8000,    Target = "", Text = "Buy the {seed}" },
		{ Kind = "GrowRarity", Goal = 1,   Reward = 10000,   Target = "", Rarity = "Legendary", Text = "Grow a {rarity} plant or rarer" },
		{ Kind = "Trainer",    Goal = 4,   Reward = 20000,   Target = "", Text = "Upgrade to the {trainer}" },
		{ Kind = "Zone",       Goal = 5,   Reward = 40000,   Target = "", Text = "Throw a seed into {zone}" },
		{ Kind = "Boxes",      Goal = 10,  Reward = 50000,   Target = "Garden",     Text = "Expand your garden to {goal} plants" }, -- S22: was quest 9 (Goal 8); the first expansion now costs $5M
		{ Kind = "Find",       Goal = 25,  Reward = 50000,   Target = "", Text = "Find {goal} plants for your Index" },
		{ Kind = "Seed",       Goal = 5,   Reward = 100000,  Target = "", Text = "Buy the {seed}" },
		{ Kind = "GrowRarity", Goal = 1,   Reward = 100000,  Target = "", Rarity = "Mythical",  Text = "Grow a {rarity} plant or rarer" },
		{ Kind = "Trainer",    Goal = 5,   Reward = 300000,  Target = "", Text = "Upgrade to the {trainer}" },
		{ Kind = "Zone",       Goal = 6,   Reward = 500000,  Target = "", Text = "Throw a seed into {zone}" },
		{ Kind = "Find",       Goal = 35,  Reward = 1000000, Target = "", Text = "Find {goal} plants for your Index" },
		-- S23: the chain goes on to zone 20, in the order the test player gets there
		-- (tools/pacing_log.luau). Index goals come from tools/s23_index_sim.luau, so
		-- none of them should leave a player stuck on one quest for hours.
		{ Kind = "Perfect",      Goal = 3,  RewardSeconds = 120, Text = "Throw {goal} Perfects in a row" },
		{ Kind = "Trainer",      Goal = 7,  RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Discover",     Goal = 7,  RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Seed",         Goal = 6,  RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Discover",     Goal = 8,  RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Trainer",      Goal = 8,  RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Seed",         Goal = 7,  RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Perfect",      Goal = 4,  RewardSeconds = 180, Text = "Throw {goal} Perfects in a row" },
		{ Kind = "Discover",     Goal = 9,  RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Trainer",      Goal = 9,  RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Seed",         Goal = 8,  RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Discover",     Goal = 10, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Seed",         Goal = 9,  RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Trainer",      Goal = 10, RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Discover",     Goal = 11, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Perfect",      Goal = 5,  RewardSeconds = 240, Text = "Throw {goal} Perfects in a row" },
		{ Kind = "Discover",     Goal = 12, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Trainer",      Goal = 11, RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Seed",         Goal = 10, RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Discover",     Goal = 13, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Seed",         Goal = 11, RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Trainer",      Goal = 12, RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Discover",     Goal = 14, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Find",         Goal = 45, RewardSeconds = 300, Text = "Find {goal} plants for your Index" },
		{ Kind = "Trainer",      Goal = 13, RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Discover",     Goal = 15, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Seed",         Goal = 12, RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Perfect",      Goal = 6,  RewardSeconds = 300, Text = "Throw {goal} Perfects in a row" },
		{ Kind = "Seed",         Goal = 13, RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Discover",     Goal = 16, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Find",         Goal = 55, RewardSeconds = 300, Text = "Find {goal} plants for your Index" },
		{ Kind = "Trainer",      Goal = 14, RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "Zones",        Goal = 1,  RewardSeconds = 600, Text = "Complete a zone in your Index" },
		{ Kind = "Discover",     Goal = 17, RewardSeconds = 240, Text = "Discover {zone}" },
		{ Kind = "Trainer",      Goal = 15, RewardSeconds = 180, Text = "Upgrade to the {trainer}" },
		{ Kind = "CompleteZone", Band = 17, RewardSeconds = 600, Text = "Find all {goal} plants in {zone}" },
		{ Kind = "Seed",         Goal = 14, RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Discover",     Goal = 18, RewardSeconds = 300, Text = "Discover {zone}" },
		{ Kind = "Seed",         Goal = 15, RewardSeconds = 180, Text = "Buy the {seed}" },
		{ Kind = "Discover",     Goal = 19, RewardSeconds = 300, Text = "Discover {zone}" },
		{ Kind = "Zones",        Goal = 2,  RewardSeconds = 600, Text = "Complete {goal} zones in your Index" },
		{ Kind = "Discover",     Goal = 20, RewardSeconds = 900, Text = "Discover {zone}" },
	},
	-- S23: the list above grew. Saves made before it (Version 1) that were already
	-- past the old end (OldLength quests) start the new part, skipping what's done.
	Version = 2,
	OldLength = 26,
	-- After the list: these go round in order. Each time round, Goal grows by
	-- GoalStep. The reward is RewardSeconds of your garden's income (at least MinReward).
	Repeat = {
		{ Kind = "Grow",       Goal = 15, GoalStep = 5, Text = "Grow {goal} plants" },
		{ Kind = "GrowRarity", Goal = 1,  GoalStep = 0, Rarity = "Divine",    Text = "Grow a {rarity} plant or rarer" },
		{ Kind = "Plant",      Goal = 10, GoalStep = 5, Text = "Plant {goal} plants in your garden" },
		{ Kind = "GrowRarity", Goal = 3,  GoalStep = 1, Rarity = "Legendary", Text = "Grow {goal} {rarity} plants or rarer" },
		{ Kind = "Perfect",    Goal = 3,  GoalStep = 1, MaxGoal = 6, Text = "Throw {goal} Perfects in a row" }, -- S23
	},
	RewardSeconds = 300,
	MinReward = 1000,
	CheckSeconds = 2, -- how often "already true" quests (like Income) are checked
}



-- S11: plant bodies authored in Blender (assets/s11/S11 plant bodies.blend).
-- Each plant kind stands on one body: Sprout (flower stem, the default), Pot (clay
-- pot), Trunk (bark), Bush (leafy) or Stalk (mushroom). Change a kind's body here.
Config.PlantBodies = {
 Enabled = true,
 Kinds = {
  Cactus = "Pot",
  Paddle = "Pot",
  Aloe = "Pot",
  Barrel = "Pot",
  Agave = "Pot",
  Flytrap = "Pot",
  Pitcher = "Pot",
  Bromeliad = "Pot",
  Tree = "Trunk",
  Palm = "Trunk",
  Pine = "Trunk",
  Coconut = "Trunk",
  Acorn = "Trunk",
  Olive = "Trunk",
  Mango = "Trunk",
  Papaya = "Trunk",
  Monstera = "Trunk",
  Berry = "Bush",
  Cluster = "Bush",
  Melon = "Bush",
  Pepper = "Bush",
  Okra = "Bush",
  Dragonfruit = "Bush",
  Carrot = "Bush",
  Fern = "Bush",
  Mushroom = "Stalk",
  Cotton = "Stalk",
  Cone = "Stalk",
 },
}
-- S3 voxel geometry: dimensions, palette roles and silhouettes are tunable here.
Config.PlantArt = {
	MaxParts = 100,
	IncomeTagGap = 1, -- space above the tallest crown for the existing income label
	LayerOffset = Vector3.new(0.001, 0.002, -0.003),
	Shapes = {
		Flower = {
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(0,4.75,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(1.0606601717798212,4.383883476483184,0.2), Color = "Body", Tilt = -0.7853981633974483 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(1.5,3.5,0.2), Color = "Body", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(1.0606601717798214,2.6161165235168156,0.2), Color = "Body", Tilt = -2.356194490192345 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(1.8369701987210297e-16,2.25,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(-1.0606601717798212,2.6161165235168156,0.2), Color = "Body", Tilt = -3.9269908169872414 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(-1.5,3.4999999999999996,0.2), Color = "Body", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.85,1.05,0.75), At = Vector3.new(-1.0606601717798214,4.383883476483184,0.2), Color = "Body", Tilt = -5.497787143782138 },
		},
		Sunflower = {
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(0,4.9,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(0.7749999999999999,4.712435565298215,0.2), Color = "Body", Tilt = -0.5235987755982988 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(1.34233937586588,4.2,0.2), Color = "Body", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(1.55,3.5,0.2), Color = "Body", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(1.34233937586588,2.8000000000000003,0.2), Color = "Body", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(0.7749999999999999,2.287564434701786,0.2), Color = "Body", Tilt = -2.6179938779914944 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(1.8982025386783975e-16,2.1,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(-0.7749999999999996,2.287564434701786,0.2), Color = "Body", Tilt = -3.665191429188092 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(-1.3423393758658797,2.7999999999999994,0.2), Color = "Body", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(-1.55,3.4999999999999996,0.2), Color = "Body", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(-1.34233937586588,4.2,0.2), Color = "Body", Tilt = -5.235987755982989 },
			{ Size = Vector3.new(0.6,1,0.75), At = Vector3.new(-0.7750000000000007,4.712435565298214,0.2), Color = "Body", Tilt = -5.759586531581287 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(0,4.62,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(0.8838834764831843,4.291959594928933,0.2), Color = "Accent", Tilt = -0.7853981633974483 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(1.25,3.5,0.2), Color = "Accent", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(0.8838834764831844,2.708040405071067,0.2), Color = "Accent", Tilt = -2.356194490192345 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(1.5308084989341916e-16,2.38,0.2), Color = "Accent", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(-0.8838834764831843,2.7080404050710665,0.2), Color = "Accent", Tilt = -3.9269908169872414 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(-1.25,3.5,0.2), Color = "Accent", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.45,0.65,0.75), At = Vector3.new(-0.8838834764831847,4.291959594928933,0.2), Color = "Accent", Tilt = -5.497787143782138 },
		},
		Carrot = {
			{ Size = Vector3.new(1.6,2.4,1.4), At = Vector3.new(0,3.6,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1,0.65,1), At = Vector3.new(0,2.15,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.5,0.5,0.6), At = Vector3.new(0,1.65,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.8,0.14,0.12), At = Vector3.new(-0.5,3.9,-0.56), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.6,0.14,0.12), At = Vector3.new(0.5,3,-0.56), Color = "Accent", Tilt = 0 },
		},
		Berry = {
			{ Size = Vector3.new(2.4,1.8,1.65), At = Vector3.new(0,3.5,0.12), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.7,0.65,1.3), At = Vector3.new(0,2.35,0.12), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.5,0.4,1.2), At = Vector3.new(0,4.6,0.12), Color = "Leaf", Tilt = 0 },
		},
		Clover = {
			{ Size = Vector3.new(1.5,1.4,0.75), At = Vector3.new(0,4.5,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.5,1.4,0.75), At = Vector3.new(1.05,3.5,0.2), Color = "Body", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(1.5,1.4,0.75), At = Vector3.new(1.285879139104721e-16,2.5,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(1.5,1.4,0.75), At = Vector3.new(-1.05,3.5,0.2), Color = "Body", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.25,1,0.3), At = Vector3.new(0,4.7,0.2), Color = "Leaf", Tilt = 0 },
		},
		Tulip = {
			{ Size = Vector3.new(2.6,1.3,1.6), At = Vector3.new(0,3.65,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.75,1.3,1.2), At = Vector3.new(-0.95,4.45,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.75,1.3,1.2), At = Vector3.new(0.95,4.45,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.8,1.1,1.4), At = Vector3.new(0,4.6,0.3), Color = "Accent", Tilt = 0 },
		},
		Lotus = {
			{ Size = Vector3.new(0.9,1.55,0.75), At = Vector3.new(0,4.5,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.9,1.55,0.75), At = Vector3.new(1.12583302491977,4,0.2), Color = "Body", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.9,1.55,0.75), At = Vector3.new(1.1258330249197703,3,0.2), Color = "Body", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.9,1.55,0.75), At = Vector3.new(1.5920408388915593e-16,2.5,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.9,1.55,0.75), At = Vector3.new(-1.12583302491977,2.9999999999999996,0.2), Color = "Body", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.9,1.55,0.75), At = Vector3.new(-1.12583302491977,4,0.2), Color = "Body", Tilt = -5.235987755982989 },
			{ Size = Vector3.new(0.65,1.1,0.75), At = Vector3.new(0,4.8,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.65,1.1,0.75), At = Vector3.new(1.5155444566227676,4.15,0.2), Color = "Accent", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.65,1.1,0.75), At = Vector3.new(1.5155444566227678,2.8500000000000005,0.2), Color = "Accent", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.65,1.1,0.75), At = Vector3.new(2.143131898507868e-16,2.2,0.2), Color = "Accent", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.65,1.1,0.75), At = Vector3.new(-1.5155444566227674,2.8499999999999996,0.2), Color = "Accent", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.65,1.1,0.75), At = Vector3.new(-1.5155444566227676,4.15,0.2), Color = "Accent", Tilt = -5.235987755982989 },
		},
		Mushroom = {
			{ Size = Vector3.new(3.7,0.65,2.2), At = Vector3.new(0,4.25,0.15), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.9,0.65,1.8), At = Vector3.new(0,4.8,0.15), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.9,0.4,1.4), At = Vector3.new(0,5.25,0.15), Color = "Accent", Tilt = 0 },
		},
		Acorn = {
			{ Size = Vector3.new(2.4,2,1.8), At = Vector3.new(0,3.3,0.1), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(3,0.65,2), At = Vector3.new(0,4.4,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(2.3,0.45,1.6), At = Vector3.new(0,4.95,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.4,0.6,0.4), At = Vector3.new(0,5.45,0.1), Color = "Stem", Tilt = 0 },
		},
		Fern = {
			{ Size = Vector3.new(1.6,0.3,0.6), At = Vector3.new(-0.85,2.8,0.2), Color = "Body", Tilt = -0.35 },
			{ Size = Vector3.new(1.6,0.3,0.6), At = Vector3.new(0.85,2.8,0.2), Color = "Body", Tilt = 0.35 },
			{ Size = Vector3.new(1.4400000000000002,0.3,0.6), At = Vector3.new(-0.85,3.3,0.2), Color = "Body", Tilt = -0.35 },
			{ Size = Vector3.new(1.4400000000000002,0.3,0.6), At = Vector3.new(0.85,3.3,0.2), Color = "Body", Tilt = 0.35 },
			{ Size = Vector3.new(1.28,0.3,0.6), At = Vector3.new(-0.85,3.8,0.2), Color = "Body", Tilt = -0.35 },
			{ Size = Vector3.new(1.28,0.3,0.6), At = Vector3.new(0.85,3.8,0.2), Color = "Body", Tilt = 0.35 },
			{ Size = Vector3.new(1.12,0.3,0.6), At = Vector3.new(-0.85,4.3,0.2), Color = "Body", Tilt = -0.35 },
			{ Size = Vector3.new(1.12,0.3,0.6), At = Vector3.new(0.85,4.3,0.2), Color = "Body", Tilt = 0.35 },
			{ Size = Vector3.new(0.9600000000000001,0.3,0.6), At = Vector3.new(-0.85,4.8,0.2), Color = "Body", Tilt = -0.35 },
			{ Size = Vector3.new(0.9600000000000001,0.3,0.6), At = Vector3.new(0.85,4.8,0.2), Color = "Body", Tilt = 0.35 },
		},
		Cluster = {
			{ Size = Vector3.new(1.15,1.1,0.75), At = Vector3.new(0,4.5,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.15,1.1,0.75), At = Vector3.new(0.9526279441628825,4,0.2), Color = "Body", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(1.15,1.1,0.75), At = Vector3.new(0.9526279441628827,3,0.2), Color = "Body", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(1.15,1.1,0.75), At = Vector3.new(1.3471114790620887e-16,2.5,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(1.15,1.1,0.75), At = Vector3.new(-0.9526279441628824,2.9999999999999996,0.2), Color = "Body", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(1.15,1.1,0.75), At = Vector3.new(-0.9526279441628825,4,0.2), Color = "Body", Tilt = -5.235987755982989 },
			{ Size = Vector3.new(1.1,1.1,1.1), At = Vector3.new(0,4.9,0.2), Color = "Accent", Tilt = 0 },
		},
		Tree = {
			{ Size = Vector3.new(3.5,1.1,1.8), At = Vector3.new(0,4.15,0.4), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.6,0.9,1.5), At = Vector3.new(0,4.95,0.4), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.4,0.6,1.1), At = Vector3.new(0,5.55,0.4), Color = "Accent", Tilt = 0 },
		},
		Cactus = {
			{ Size = Vector3.new(2.1,2.9,1.65), At = Vector3.new(0,3.75,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.8,1.6,0.8), At = Vector3.new(-1.6,3.1,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.8,1.3,0.8), At = Vector3.new(1.6,4,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1,0.6,0.8), At = Vector3.new(-1.2,2.5,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1,0.6,0.8), At = Vector3.new(1.2,3.4,0.2), Color = "Body", Tilt = 0 },
		},
		Paddle = {
			{ Size = Vector3.new(2.3,2.6,1.2), At = Vector3.new(0,3.7,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.5,2,0.75), At = Vector3.new(-1.5,4,0.3), Color = "Body", Tilt = -0.4 },
			{ Size = Vector3.new(1.4,1.8,0.75), At = Vector3.new(1.5,4.3,0.3), Color = "Body", Tilt = 0.4 },
		},
		Tumble = {
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(0,4.75,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(0.9192388155425117,4.383883476483184,0.2), Color = "Body", Tilt = -0.7853981633974483 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(1.3,3.5,0.2), Color = "Body", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(0.9192388155425119,2.6161165235168156,0.2), Color = "Body", Tilt = -2.356194490192345 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(1.5920408388915593e-16,2.25,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(-0.9192388155425117,2.6161165235168156,0.2), Color = "Body", Tilt = -3.9269908169872414 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(-1.3,3.4999999999999996,0.2), Color = "Body", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.35,2,0.75), At = Vector3.new(-0.919238815542512,4.383883476483184,0.2), Color = "Body", Tilt = -5.497787143782138 },
			{ Size = Vector3.new(0.25,1.9,0.75), At = Vector3.new(0,4.5,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,1.9,0.75), At = Vector3.new(0.9510565162951535,3.8090169943749475,0.2), Color = "Accent", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.25,1.9,0.75), At = Vector3.new(0.5877852522924732,2.6909830056250525,0.2), Color = "Accent", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.25,1.9,0.75), At = Vector3.new(-0.587785252292473,2.6909830056250525,0.2), Color = "Accent", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.25,1.9,0.75), At = Vector3.new(-0.9510565162951536,3.8090169943749475,0.2), Color = "Accent", Tilt = -5.026548245743669 },
		},
		Aloe = {
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(0,4.6,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(0.8600146307148329,4.185838782044607,0.2), Color = "Body", Tilt = -0.8975979010256552 },
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(1.0724207034000062,3.255226972648054,0.2), Color = "Body", Tilt = -1.7951958020513104 },
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(0.4772721130293141,2.508934245307339,0.2), Color = "Body", Tilt = -2.6927937030769655 },
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(-0.4772721130293138,2.508934245307339,0.2), Color = "Body", Tilt = -3.5903916041026207 },
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(-1.0724207034000062,3.255226972648054,0.2), Color = "Body", Tilt = -4.487989505128276 },
			{ Size = Vector3.new(0.55,2,0.75), At = Vector3.new(-0.860014630714833,4.185838782044607,0.2), Color = "Body", Tilt = -5.385587406153931 },
			{ Size = Vector3.new(0.55,2.1,0.65), At = Vector3.new(0,4.5,0.35), Color = "Accent", Tilt = 0 },
		},
		Barrel = {
			{ Size = Vector3.new(2.8,2.7,1.8), At = Vector3.new(0,3.6,0.25), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.1,0.45,1.5), At = Vector3.new(0,5.15,0.25), Color = "Accent", Tilt = 0 },
		},
		Palm = {
			{ Size = Vector3.new(0.65,2.3,0.65), At = Vector3.new(0,4.5,0.45), Color = "Stem", Tilt = 0 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(0,5.8500000000000005,0.2), Color = "Leaf", Tilt = 0 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(1.0825317547305482,5.525,0.2), Color = "Leaf", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(1.0825317547305484,4.875,0.2), Color = "Leaf", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(1.5308084989341916e-16,4.55,0.2), Color = "Leaf", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(-1.0825317547305482,4.875,0.2), Color = "Leaf", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(-1.0825317547305482,5.525,0.2), Color = "Leaf", Tilt = -5.235987755982989 },
		},
		Agave = {
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(0,4.65,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(0.835623892592501,4.3809511095868245,0.2), Color = "Body", Tilt = -0.6981317007977318 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(1.2802500789158704,3.69969540431697,0.2), Color = "Body", Tilt = -1.3962634015954636 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(1.1258330249197703,2.9250000000000003,0.2), Color = "Body", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(0.44462618632336953,2.4193534860962056,0.2), Color = "Body", Tilt = -2.792526803190927 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(-0.44462618632336925,2.419353486096205,0.2), Color = "Body", Tilt = -3.490658503988659 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(-1.12583302491977,2.9249999999999994,0.2), Color = "Body", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(-1.2802500789158706,3.6996954043169694,0.2), Color = "Body", Tilt = -4.886921905584122 },
			{ Size = Vector3.new(0.4,2.2,0.75), At = Vector3.new(-0.8356238925925015,4.3809511095868245,0.2), Color = "Body", Tilt = -5.585053606381854 },
		},
		Coconut = {
			{ Size = Vector3.new(2.7,2.2,1.9), At = Vector3.new(0,3.6,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.1,0.4,1.5), At = Vector3.new(0,4.9,0.3), Color = "Accent", Tilt = 0 },
		},
		Mango = {
			{ Size = Vector3.new(2.8,1.9,1.8), At = Vector3.new(0.15,3.6,0.2), Color = "Body", Tilt = -0.18 },
			{ Size = Vector3.new(1.6,0.6,1.2), At = Vector3.new(0.65,2.4,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.8,0.5,0.8), At = Vector3.new(-0.5,4.8,0.2), Color = "Leaf", Tilt = 0 },
		},
		Flytrap = {
			{ Size = Vector3.new(3.5,0.55,1.9), At = Vector3.new(0,2.4,0.15), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(3.5,0.55,1.9), At = Vector3.new(0,4.7,0.15), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.5,2.2,1.4), At = Vector3.new(-1.6,3.5,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.5,2.2,1.4), At = Vector3.new(1.6,3.5,0.3), Color = "Body", Tilt = 0 },
		},
		Papaya = {
			{ Size = Vector3.new(2.3,2.5,1.8), At = Vector3.new(0,3.7,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.5,0.6,1.1), At = Vector3.new(0,5.2,0.2), Color = "Leaf", Tilt = 0 },
			{ Size = Vector3.new(1.1,0.5,1.1), At = Vector3.new(0,2.2,0.2), Color = "Body", Tilt = 0 },
		},
		Bromeliad = {
			{ Size = Vector3.new(0.8,1.9,0.75), At = Vector3.new(0,4.6,0.2), Color = "Leaf", Tilt = 0 },
			{ Size = Vector3.new(0.8,1.9,0.75), At = Vector3.new(1.4265847744427302,3.839918693812442,0.2), Color = "Leaf", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.8,1.9,0.75), At = Vector3.new(0.8816778784387098,2.610081306187558,0.2), Color = "Leaf", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.8,1.9,0.75), At = Vector3.new(-0.8816778784387096,2.6100813061875576,0.2), Color = "Leaf", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.8,1.9,0.75), At = Vector3.new(-1.4265847744427305,3.839918693812442,0.2), Color = "Leaf", Tilt = -5.026548245743669 },
			{ Size = Vector3.new(0.6,1.6,0.75), At = Vector3.new(0,5.300000000000001,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.6,1.6,0.75), At = Vector3.new(0.7608452130361228,4.539918693812442,0.2), Color = "Body", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.6,1.6,0.75), At = Vector3.new(0.4702282018339786,3.3100813061875582,0.2), Color = "Body", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.6,1.6,0.75), At = Vector3.new(-0.47022820183397845,3.310081306187558,0.2), Color = "Body", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.6,1.6,0.75), At = Vector3.new(-0.760845213036123,4.539918693812442,0.2), Color = "Body", Tilt = -5.026548245743669 },
		},
		Monstera = {
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(-1.25,2.7,0.2), Color = "Body", Tilt = -0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(1.25,2.7,0.2), Color = "Body", Tilt = 0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(-1.25,3.35,0.2), Color = "Body", Tilt = -0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(1.25,3.35,0.2), Color = "Body", Tilt = 0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(-1.25,4,0.2), Color = "Body", Tilt = -0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(1.25,4,0.2), Color = "Body", Tilt = 0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(-1.25,4.65,0.2), Color = "Body", Tilt = -0.4 },
			{ Size = Vector3.new(0.9,0.55,0.55), At = Vector3.new(1.25,4.65,0.2), Color = "Body", Tilt = 0.4 },
		},
		Dragonfruit = {
			{ Size = Vector3.new(2.6,2.5,1.7), At = Vector3.new(0,3.65,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.55,0.9,0.75), At = Vector3.new(0,4.7,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.55,0.9,0.75), At = Vector3.new(1.2557368354874359,4.1,0.2), Color = "Accent", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.55,0.9,0.75), At = Vector3.new(1.255736835487436,2.9000000000000004,0.2), Color = "Accent", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.55,0.9,0.75), At = Vector3.new(1.7757378587636622e-16,2.3,0.2), Color = "Accent", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.55,0.9,0.75), At = Vector3.new(-1.2557368354874359,2.8999999999999995,0.2), Color = "Accent", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.55,0.9,0.75), At = Vector3.new(-1.2557368354874359,4.1,0.2), Color = "Accent", Tilt = -5.235987755982989 },
		},
		Bell = {
			{ Size = Vector3.new(2.2,1.3,1.5), At = Vector3.new(0,4.1,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(3,0.6,1.7), At = Vector3.new(0,3.1,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.45,0.7,0.5), At = Vector3.new(-1.2,2.6,0.3), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.45,0.7,0.5), At = Vector3.new(1.2,2.6,0.3), Color = "Accent", Tilt = 0 },
		},
		Iris = {
			{ Size = Vector3.new(0.85,2,0.75), At = Vector3.new(0,4.7,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.85,2,0.75), At = Vector3.new(1.1691342951089922,2.9000000000000004,0.2), Color = "Body", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.85,2,0.75), At = Vector3.new(-1.169134295108992,2.8999999999999995,0.2), Color = "Body", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.4,1.7,0.75), At = Vector3.new(0,4.7,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.4,1.7,0.75), At = Vector3.new(1.1691342951089922,2.9000000000000004,0.2), Color = "Accent", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.4,1.7,0.75), At = Vector3.new(-1.169134295108992,2.8999999999999995,0.2), Color = "Accent", Tilt = -4.1887902047863905 },
		},
		Pine = {
			{ Size = Vector3.new(3.5,0.8,1.7), At = Vector3.new(0,3,0.35), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.8,0.8,1.5), At = Vector3.new(0,3.85,0.35), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2,0.8,1.25), At = Vector3.new(0,4.7,0.35), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.1,0.65,1), At = Vector3.new(0,5.4,0.35), Color = "Body", Tilt = 0 },
		},
		Rosette = {
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(0,4.75,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(1.0253048327204939,4.383883476483184,0.2), Color = "Body", Tilt = -0.7853981633974483 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(1.45,3.5,0.2), Color = "Body", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(1.0253048327204939,2.6161165235168156,0.2), Color = "Body", Tilt = -2.356194490192345 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(1.7757378587636622e-16,2.25,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(-1.0253048327204939,2.6161165235168156,0.2), Color = "Body", Tilt = -3.9269908169872414 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(-1.45,3.4999999999999996,0.2), Color = "Body", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.6,1.5,0.75), At = Vector3.new(-1.025304832720494,4.383883476483184,0.2), Color = "Body", Tilt = -5.497787143782138 },
			{ Size = Vector3.new(0.5,1.1,0.75), At = Vector3.new(0,4.5,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.5,1.1,0.75), At = Vector3.new(0.9510565162951535,3.8090169943749475,0.2), Color = "Accent", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.5,1.1,0.75), At = Vector3.new(0.5877852522924732,2.6909830056250525,0.2), Color = "Accent", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.5,1.1,0.75), At = Vector3.new(-0.587785252292473,2.6909830056250525,0.2), Color = "Accent", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.5,1.1,0.75), At = Vector3.new(-0.9510565162951536,3.8090169943749475,0.2), Color = "Accent", Tilt = -5.026548245743669 },
		},
		Orchid = {
			{ Size = Vector3.new(1.2,1.7,0.75), At = Vector3.new(0,4.6,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.2,1.7,0.75), At = Vector3.new(1.2363734711836996,3.839918693812442,0.2), Color = "Body", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(1.2,1.7,0.75), At = Vector3.new(0.7641208279802153,2.610081306187558,0.2), Color = "Body", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(1.2,1.7,0.75), At = Vector3.new(-0.764120827980215,2.6100813061875576,0.2), Color = "Body", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(1.2,1.7,0.75), At = Vector3.new(-1.2363734711836998,3.839918693812442,0.2), Color = "Body", Tilt = -5.026548245743669 },
			{ Size = Vector3.new(0.8,0.8,0.6), At = Vector3.new(0,2.2,-0.2), Color = "Accent", Tilt = 0 },
		},
		Pepper = {
			{ Size = Vector3.new(2.3,2.2,1.6), At = Vector3.new(0,3.7,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.5,0.65,1.2), At = Vector3.new(0.4,2.3,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.8,0.5,0.8), At = Vector3.new(0.95,1.95,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.35,0.75,0.4), At = Vector3.new(0,5.15,0.2), Color = "Leaf", Tilt = -0.4 },
		},
		Cone = {
			{ Size = Vector3.new(3,1,1.8), At = Vector3.new(0,2.8,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.4,0.8,1.5), At = Vector3.new(0,3.7,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.7,0.7,1.2), At = Vector3.new(0,4.45,0.3), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.9,0.65,0.8), At = Vector3.new(0,5.1,0.3), Color = "Body", Tilt = 0 },
		},
		Melon = {
			{ Size = Vector3.new(3,2.4,2), At = Vector3.new(0,3.6,0.35), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.4,0.45,1.6), At = Vector3.new(0,4.95,0.35), Color = "Accent", Tilt = 0 },
		},
		Okra = {
			{ Size = Vector3.new(2.1,2.5,1.5), At = Vector3.new(0,3.6,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.2,0.75,1), At = Vector3.new(0,5.2,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.5,0.5,0.5), At = Vector3.new(0,5.75,0.2), Color = "Accent", Tilt = 0 },
		},
		Lily = {
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(0,4.7,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(1.212435565298214,4.1,0.2), Color = "Body", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(1.2124355652982142,2.9000000000000004,0.2), Color = "Body", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(1.7145055188062944e-16,2.3,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(-1.2124355652982137,2.8999999999999995,0.2), Color = "Body", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.65,2,0.75), At = Vector3.new(-1.212435565298214,4.1,0.2), Color = "Body", Tilt = -5.235987755982989 },
		},
		Cotton = {
			{ Size = Vector3.new(1.6,1.4,0.75), At = Vector3.new(0,4.5,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.6,1.4,0.75), At = Vector3.new(1.0461621679246689,3.8090169943749475,0.2), Color = "Body", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(1.6,1.4,0.75), At = Vector3.new(0.6465637775217207,2.6909830056250525,0.2), Color = "Body", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(1.6,1.4,0.75), At = Vector3.new(-0.6465637775217203,2.6909830056250525,0.2), Color = "Body", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(1.6,1.4,0.75), At = Vector3.new(-1.046162167924669,3.8090169943749475,0.2), Color = "Body", Tilt = -5.026548245743669 },
			{ Size = Vector3.new(1.3,1.2,1.3), At = Vector3.new(0,4.85,0.3), Color = "Body", Tilt = 0 },
		},
		Star = {
			{ Size = Vector3.new(0.8,1.7,0.75), At = Vector3.new(0,4.7,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.8,1.7,0.75), At = Vector3.new(1.0461621679246689,3.8708203932499368,0.2), Color = "Body", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.8,1.7,0.75), At = Vector3.new(0.6465637775217207,2.529179606750063,0.2), Color = "Body", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.8,1.7,0.75), At = Vector3.new(-0.6465637775217203,2.529179606750063,0.2), Color = "Body", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.8,1.7,0.75), At = Vector3.new(-1.046162167924669,3.8708203932499368,0.2), Color = "Body", Tilt = -5.026548245743669 },
		},
		Pitcher = {
			{ Size = Vector3.new(2.5,2.2,1.7), At = Vector3.new(0,3.35,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(2.9,0.45,1.9), At = Vector3.new(0,4.65,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(1.8,0.4,1.4), At = Vector3.new(0,5.25,0.45), Color = "Body", Tilt = -0.25 },
		},
		Olive = {
			{ Size = Vector3.new(2.6,2.5,1.6), At = Vector3.new(0,3.6,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.9,0.5,1.3), At = Vector3.new(0,5.1,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(1.9,0.5,1.3), At = Vector3.new(0,2.1,0.2), Color = "Body", Tilt = 0 },
		},
		Aster = {
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(0,4.8,0.2), Color = "Body", Tilt = 0 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(0.8228993532094624,4.551722092687432,0.2), Color = "Body", Tilt = -0.6283185307179586 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(1.3314791228132148,3.901722092687432,0.2), Color = "Body", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(1.331479122813215,3.0982779073125686,0.2), Color = "Body", Tilt = -1.8849555921538759 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(0.8228993532094625,2.4482779073125682,0.2), Color = "Body", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(1.7145055188062944e-16,2.2,0.2), Color = "Body", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(-0.8228993532094622,2.4482779073125682,0.2), Color = "Body", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(-1.3314791228132148,3.098277907312568,0.2), Color = "Body", Tilt = -4.39822971502571 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(-1.331479122813215,3.9017220926874314,0.2), Color = "Body", Tilt = -5.026548245743669 },
			{ Size = Vector3.new(0.4,1.8,0.75), At = Vector3.new(-0.8228993532094626,4.551722092687432,0.2), Color = "Body", Tilt = -5.654866776461628 },
			{ Size = Vector3.new(0.35,1.1,0.75), At = Vector3.new(0,4.7,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.35,1.1,0.75), At = Vector3.new(1.2363734711836996,3.8708203932499368,0.2), Color = "Accent", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.35,1.1,0.75), At = Vector3.new(0.7641208279802153,2.529179606750063,0.2), Color = "Accent", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.35,1.1,0.75), At = Vector3.new(-0.764120827980215,2.529179606750063,0.2), Color = "Accent", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.35,1.1,0.75), At = Vector3.new(-1.2363734711836998,3.8708203932499368,0.2), Color = "Accent", Tilt = -5.026548245743669 },
		},
	},
	Crowns = {
		Sprig = {
			{ Size = Vector3.new(0.25,0.8,0.25), At = Vector3.new(0,5.5,0.2), Color = "Stem", Tilt = 0 },
			{ Size = Vector3.new(0.9,0.25,0.5), At = Vector3.new(-0.4,5.7,0.2), Color = "Leaf", Tilt = -0.4 },
			{ Size = Vector3.new(0.9,0.25,0.5), At = Vector3.new(0.4,5.85,0.2), Color = "Leaf", Tilt = 0.4 },
		},
		Buttons = {
			{ Size = Vector3.new(0.35,0.35,0.2), At = Vector3.new(-1.2,4.3,-0.3), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.35,0.35,0.2), At = Vector3.new(1.2,4.3,-0.3), Color = "Accent", Tilt = 0 },
		},
		Seeds = {
			{ Size = Vector3.new(0.13,0.25,0.12), At = Vector3.new(-0.83,2.8,-0.86), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.13,0.25,0.12), At = Vector3.new(0.83,2.8,-0.86), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.13,0.25,0.12), At = Vector3.new(-0.83,3.28,-0.86), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.13,0.25,0.12), At = Vector3.new(0.83,3.28,-0.86), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.13,0.25,0.12), At = Vector3.new(-0.83,3.76,-0.86), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.13,0.25,0.12), At = Vector3.new(0.83,3.76,-0.86), Color = "Accent", Tilt = 0 },
		},
		Cap = {
			{ Size = Vector3.new(2.2,0.25,1.7), At = Vector3.new(0,5.15,0.25), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(1.3,0.55,1.2), At = Vector3.new(0,5.5,0.25), Color = "Accent", Tilt = 0 },
		},
		Rays = {
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(0,5.1,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(1.2727922061357855,4.6313708498984765,0.2), Color = "Accent", Tilt = -0.7853981633974483 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(1.8,3.5,0.2), Color = "Accent", Tilt = -1.5707963267948966 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(1.2727922061357857,2.368629150101524,0.2), Color = "Accent", Tilt = -2.356194490192345 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(2.2043642384652358e-16,1.9,0.2), Color = "Accent", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(-1.2727922061357855,2.3686291501015235,0.2), Color = "Accent", Tilt = -3.9269908169872414 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(-1.8,3.4999999999999996,0.2), Color = "Accent", Tilt = -4.71238898038469 },
			{ Size = Vector3.new(0.2,0.6,0.75), At = Vector3.new(-1.272792206135786,4.631370849898476,0.2), Color = "Accent", Tilt = -5.497787143782138 },
		},
		Ribbon = {
			{ Size = Vector3.new(0.7,0.4,0.5), At = Vector3.new(-0.5,5.25,-0.3), Color = "Accent", Tilt = -0.5 },
			{ Size = Vector3.new(0.7,0.4,0.5), At = Vector3.new(0.5,5.25,-0.3), Color = "Accent", Tilt = 0.5 },
			{ Size = Vector3.new(0.3,0.35,0.6), At = Vector3.new(0,5.25,-0.3), Color = "Accent", Tilt = 0 },
		},
		Crown = {
			{ Size = Vector3.new(1.8,0.3,0.7), At = Vector3.new(0,5.05,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.3,0.6,0.5), At = Vector3.new(-0.7,5.5,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.3,0.85,0.5), At = Vector3.new(0,5.5,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.3,0.6,0.5), At = Vector3.new(0.7,5.5,0.1), Color = "Accent", Tilt = 0 },
		},
		Spots = {
			{ Size = Vector3.new(0.55,0.2,0.6), At = Vector3.new(-0.9,4.65,-0.5), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.65,0.2,0.6), At = Vector3.new(0.8,4.65,-0.5), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.6,0.15,0.5), At = Vector3.new(0.2,5.5,0.2), Color = "Body", Tilt = 0 },
		},
		Spiral = {
			{ Size = Vector3.new(0.25,0.9,0.3), At = Vector3.new(0,5.2,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.9,0.25,0.3), At = Vector3.new(0.35,5.7,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.65,0.3), At = Vector3.new(0.8,5.5,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.6,0.25,0.3), At = Vector3.new(0.6,5.2,0.2), Color = "Accent", Tilt = 0 },
		},
		Thorns = {
			{ Size = Vector3.new(0.6,0.2,0.25), At = Vector3.new(-1.5,3.1,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.6,0.2,0.25), At = Vector3.new(-1.5,4.1,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.6,0.2,0.25), At = Vector3.new(1.5,3.1,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.6,0.2,0.25), At = Vector3.new(1.5,4.1,0.1), Color = "Accent", Tilt = 0 },
		},
		Lattice = {
			{ Size = Vector3.new(0.15,2.1,0.12), At = Vector3.new(-1.2,3.55,-0.88), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.15,2.1,0.12), At = Vector3.new(1.2,3.55,-0.88), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(2.4,0.12,0.12), At = Vector3.new(0,2.5,-0.89), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(2.4,0.12,0.12), At = Vector3.new(0,4.6,-0.89), Color = "Accent", Tilt = 0 },
		},
		Antlers = {
			{ Size = Vector3.new(0.25,1.2,0.3), At = Vector3.new(-0.9,5.4,0.2), Color = "Accent", Tilt = -0.3 },
			{ Size = Vector3.new(0.8,0.22,0.3), At = Vector3.new(-1.1,5.65,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,1.2,0.3), At = Vector3.new(0.9,5.4,0.2), Color = "Accent", Tilt = 0.3 },
			{ Size = Vector3.new(0.8,0.22,0.3), At = Vector3.new(1.1,5.65,0.2), Color = "Accent", Tilt = 0 },
		},
		Blossom = {
			{ Size = Vector3.new(0.45,0.5,0.75), At = Vector3.new(0,5.75,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.45,0.5,0.75), At = Vector3.new(0.47552825814757677,5.404508497187473,0.2), Color = "Accent", Tilt = -1.2566370614359172 },
			{ Size = Vector3.new(0.45,0.5,0.75), At = Vector3.new(0.2938926261462366,4.845491502812527,0.2), Color = "Accent", Tilt = -2.5132741228718345 },
			{ Size = Vector3.new(0.45,0.5,0.75), At = Vector3.new(-0.2938926261462365,4.845491502812527,0.2), Color = "Accent", Tilt = -3.7699111843077517 },
			{ Size = Vector3.new(0.45,0.5,0.75), At = Vector3.new(-0.4755282581475768,5.404508497187473,0.2), Color = "Accent", Tilt = -5.026548245743669 },
		},
		Ribs = {
			{ Size = Vector3.new(0.14,2.4,0.18), At = Vector3.new(-1.25,3.55,-0.72), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.14,2.4,0.18), At = Vector3.new(-0.95,3.55,-0.72), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.14,2.4,0.18), At = Vector3.new(0.95,3.55,-0.72), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.14,2.4,0.18), At = Vector3.new(1.25,3.55,-0.72), Color = "Accent", Tilt = 0 },
		},
		Droplets = {
			{ Size = Vector3.new(0.3,0.7,0.35), At = Vector3.new(-1.6,3.6,-0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.3,0.7,0.35), At = Vector3.new(1.6,4.1,-0.1), Color = "Accent", Tilt = 0 },
		},
		Teeth = {
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(-1.2,2.85,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(-1.2,4.25,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(-0.6,2.85,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(-0.6,4.25,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(0,2.85,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(0,4.25,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(0.6,2.85,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(0.6,4.25,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(1.2,2.85,-0.6), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.55,0.3), At = Vector3.new(1.2,4.25,-0.6), Color = "Accent", Tilt = 0 },
		},
		Spikes = {
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(0,4.85,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(1.1727472237020446,4.34171123250929,0.2), Color = "Accent", Tilt = -0.8975979010256552 },
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(1.4623918682727355,3.1995967391589755,0.2), Color = "Accent", Tilt = -1.7951958020513104 },
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(0.6508256086763373,2.283692028331734,0.2), Color = "Accent", Tilt = -2.6927937030769655 },
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(-0.650825608676337,2.283692028331734,0.2), Color = "Accent", Tilt = -3.5903916041026207 },
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(-1.4623918682727355,3.1995967391589755,0.2), Color = "Accent", Tilt = -4.487989505128276 },
			{ Size = Vector3.new(0.25,0.8,0.75), At = Vector3.new(-1.1727472237020449,4.34171123250929,0.2), Color = "Accent", Tilt = -5.385587406153931 },
		},
		Snow = {
			{ Size = Vector3.new(3.4,0.2,1.7), At = Vector3.new(0,3.5,0.35), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(2.7,0.2,1.5), At = Vector3.new(0,4.3,0.35), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(1.9,0.2,1.25), At = Vector3.new(0,5.15,0.35), Color = "Accent", Tilt = 0 },
		},
		Scarf = {
			{ Size = Vector3.new(2.4,0.4,1.7), At = Vector3.new(0,2.45,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.5,1.1,0.3), At = Vector3.new(0.9,1.85,-0.75), Color = "Accent", Tilt = 0 },
		},
		Crystal = {
			{ Size = Vector3.new(0.4,0.9,0.4), At = Vector3.new(-0.9,5.35,0.2), Color = "Accent", Tilt = -0.27 },
			{ Size = Vector3.new(0.4,1.3,0.4), At = Vector3.new(0,5.35,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.4,0.9,0.4), At = Vector3.new(0.9,5.35,0.2), Color = "Accent", Tilt = 0.27 },
		},
		Wings = {
			{ Size = Vector3.new(1.7,0.45,0.8), At = Vector3.new(-1.8,3.3,0.45), Color = "Accent", Tilt = -0.6 },
			{ Size = Vector3.new(1.1,0.35,0.6), At = Vector3.new(-2.15,3.9,0.45), Color = "Body", Tilt = -0.6 },
			{ Size = Vector3.new(1.7,0.45,0.8), At = Vector3.new(1.8,3.3,0.45), Color = "Accent", Tilt = 0.6 },
			{ Size = Vector3.new(1.1,0.35,0.6), At = Vector3.new(2.15,3.9,0.45), Color = "Body", Tilt = 0.6 },
		},
		Cloud = {
			{ Size = Vector3.new(0.85,0.65,0.8), At = Vector3.new(-1,5.1,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.85,0.65,0.8), At = Vector3.new(0,5.1,0.1), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.85,0.65,0.8), At = Vector3.new(1,5.1,0.1), Color = "Accent", Tilt = 0 },
		},
		Crescent = {
			{ Size = Vector3.new(0.4,1.3,0.4), At = Vector3.new(-0.6,5.4,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.8,0.3,0.4), At = Vector3.new(-0.2,6,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.8,0.3,0.4), At = Vector3.new(-0.2,4.8,0.2), Color = "Accent", Tilt = 0 },
		},
		Orbit = {
			{ Size = Vector3.new(3.8,0.2,0.3), At = Vector3.new(0,4.3,0.5), Color = "Accent", Tilt = 0.3 },
			{ Size = Vector3.new(0.5,0.5,0.5), At = Vector3.new(1.9,4.9,0.5), Color = "Accent", Tilt = 0 },
		},
		Prism = {
			{ Size = Vector3.new(0.4,0.85,0.75), At = Vector3.new(0,5,0.2), Color = "Accent", Tilt = 0 },
			{ Size = Vector3.new(0.4,0.85,0.75), At = Vector3.new(1.5588457268119895,4.25,0.2), Color = "Accent", Tilt = -1.0471975511965976 },
			{ Size = Vector3.new(0.4,0.85,0.75), At = Vector3.new(1.5588457268119897,2.7500000000000004,0.2), Color = "Accent", Tilt = -2.0943951023931953 },
			{ Size = Vector3.new(0.4,0.85,0.75), At = Vector3.new(2.2043642384652358e-16,2,0.2), Color = "Accent", Tilt = -3.141592653589793 },
			{ Size = Vector3.new(0.4,0.85,0.75), At = Vector3.new(-1.5588457268119893,2.749999999999999,0.2), Color = "Accent", Tilt = -4.1887902047863905 },
			{ Size = Vector3.new(0.4,0.85,0.75), At = Vector3.new(-1.5588457268119895,4.25,0.2), Color = "Accent", Tilt = -5.235987755982989 },
			{ Size = Vector3.new(0.45,1.1,0.45), At = Vector3.new(0,5.5,0.2), Color = "Accent", Tilt = 0 },
		},
	},
}

----------------------------------------------------------------------
-- S20: THE 98 BLENDER PLANTS (zones 7-20). Display only: nothing here changes
-- odds, income or money. The shapes are in src/ReplicatedStorage/PlantArtData.lua
-- (made by tools/s20_plant_models.py). Zones 1-6 keep their S3/S11 plants.
----------------------------------------------------------------------
-- Each zone's material language. A plant piece uses one slot:
--   Main (most of the plant), Accent, Trim (pots, baskets, stone), Leaf,
--   Glass (crystal, water, bubbles), Metal (brass, gold, silver), Soft (clouds, pillows).
-- Material = a Roblox material name. Reflectance 0..1 = shine. Transparency 0..1.
-- Enabled = false puts every zone 7-20 plant back on the borrowed S17 bodies.
Config.PlantMaterials = {
	Enabled = true,
	Default = {
		Main = { Material = "Plastic" },
		Accent = { Material = "Plastic" },
		Trim = { Material = "Plastic" },
		Leaf = { Material = "Plastic" },
		Glass = { Material = "Glass", Transparency = 0.3, Reflectance = 0.12 },
		Metal = { Material = "Metal", Reflectance = 0.08 },
		Soft = { Material = "SmoothPlastic" },
	},
	Zones = {
		[7] = { Soft = { Material = "SmoothPlastic", Reflectance = 0.04 } }, -- Sky Garden: soft clouds
		[8] = { Trim = { Material = "Wood" } }, -- Autumn Orchard: wooden baskets
		[9] = { Trim = { Material = "Sand" }, Accent = { Material = "SmoothPlastic", Reflectance = 0.22 } }, -- Coral Lagoon: sand, pearl shine
		[10] = { Main = { Material = "SmoothPlastic", Reflectance = 0.16 }, Soft = { Material = "SmoothPlastic", Reflectance = 0.06 } }, -- Candy Canyon: candy gloss
		[11] = { Main = { Material = "SmoothPlastic", Reflectance = 0.12 }, Trim = { Material = "Wood" } }, -- Blossom Hills: glazed porcelain
		[12] = { Trim = { Material = "Marble" }, Glass = { Material = "Glass", Transparency = 0.2, Reflectance = 0.2 } }, -- Crystal Cliffs
		[13] = { Glass = { Material = "Glass", Transparency = 0.35, Reflectance = 0.15 } }, -- Rainbow Falls: water
		[14] = { Metal = { Material = "Metal", Reflectance = 0.14 } }, -- Clockwork Garden: brass
		[15] = { Metal = { Material = "Metal", Reflectance = 0.1 } }, -- Storm Plateau: copper rods
		[16] = { Trim = { Material = "Sandstone" }, Metal = { Material = "Foil", Reflectance = 0.12 } }, -- Golden Ruins
		[17] = { Trim = { Material = "Limestone" }, Metal = { Material = "Metal", Reflectance = 0.18 } }, -- Moon Meadow: moon stone, silver
		[18] = { Trim = { Material = "Pebble" } }, -- Asteroid Reef: space rock
		[19] = { Soft = { Material = "SmoothPlastic", Reflectance = 0.03 } }, -- Dreamland: soft pillows (Fabric looked dark grey in game)
		[20] = { Metal = { Material = "Foil", Reflectance = 0.12 } }, -- Genesis Grove: living gold
	},
}

-- Permanent tier auras, for EVERY plant in every zone. A plant's level is how many
-- rarity steps it sits above its zone's commonest plant (0 = commonest .. 6 = rarest),
-- so in every zone the rare ones stand out from across the garden. No words, ever.
-- (S20 replaces the old rule "outline + glints + diamonds from Rare up", which made
-- every plant past zone 8 look rare. Enabled = false brings the old rule back.)
--   Outline = a thin coloured rim. Glints = twinkles per second.
--   Stars = little blocks orbiting the plant. Halo = blocks in a ring above its head.
--   Cycle = the colours keep changing. Colour = the plant's internal tier colour.
Config.PlantAuras = {
	Enabled = true,
	Levels = {
		-- 2026-11-18 more plants: keyed by TIER step 0..14 (Config.PlantTiers). A 7-plant zone's
		-- plants sit on tiers 0, 2, 5, 7, 9, 12, 14, so they keep the old [3] [4] [5] [6] looks.
		[7] = { Outline = true },
		[8] = { Outline = true, Glints = 1 },
		[9] = { Outline = true, Glints = 2 },
		[10] = { Outline = true, Glints = 3 },
		[11] = { Outline = true, Glints = 3, Stars = 2 },
		[12] = { Outline = true, Glints = 4, Stars = 3 },
		[13] = { Outline = true, Glints = 5, Stars = 4, Halo = 8 },
		[14] = { Outline = true, Glints = 6, Stars = 4, Halo = 10 },
	},
	Secret = { Outline = true, Glints = 10, Stars = 6, Halo = 14, HaloGold = true, Color = Color3.fromRGB(255, 215, 40) },
	Gold = Color3.fromRGB(255, 210, 60),
	Fill = 0.96, Outline = 0.3,
	GlintGlow = 0.35, GlintSize = 0.07,
	StarSize = 0.22, StarRadius = 1.9, StarHeight = 0.55, StarBob = 0.25, StarSpeed = 1.1,
	HaloPiece = Vector3.new(0.42, 0.14, 0.2), HaloRadius = 0.85, HaloGap = 0.45, HaloSpeed = 0.6,
	CycleRate = 0.25, -- Infinite-tier plants: colour turns per second
	TileRing = { Thickness = 3, Inset = 4 }, -- pre-S24 fix S20-3: Index and My Plants tiles of plants with an aura get a ring this thick (pixels), this far inside the dark outline, in the aura's colour
}
-- The Infinite tier's colour-cycling aura (set here so Levels stays per step)
Config.PlantAuras.CycleTiers = { Infinite = true, Omega = true } -- 2026-11-18: Omega cycles too

-- The plants' own little particles (Snoozebud's Zs come from pieces, these are extras)
-- Rate per second, Life seconds, Speed studs/s, Fall = up/down pull, Size studs.
Config.PlantFx = {
	Distance = 65, -- garden: only plants this close to the camera run their particles
	Kinds = {
		petals = { Texture = "Square", Color = Color3.fromRGB(255, 190, 215), Color2 = Color3.fromRGB(255, 240, 245), Rate = 3, Life = 2.6, Speed = 0.6, Fall = -1.2, Size = 0.22, Spin = 120 },
		stars = { Texture = "Glint", Color = Color3.fromRGB(255, 255, 255), Color2 = Color3.fromRGB(150, 200, 255), Rate = 3, Life = 1, Speed = 0.3, Size = 0.4, Spin = 60, Glow = 0.3 },
		sparkle = { Texture = "Glint", Color = Color3.fromRGB(255, 250, 220), Color2 = Color3.fromRGB(255, 215, 90), Rate = 3, Life = 0.9, Speed = 0.4, Size = 0.38, Spin = 60, Glow = 0.3 },
		glow = { Texture = "Dot", Color = Color3.fromRGB(255, 225, 120), Rate = 2, Life = 1.4, Speed = 0.4, Fall = 0.6, Size = 0.25, Spin = 0, Glow = 0.4 },
		sugar = { Texture = "Square", Color = Color3.fromRGB(255, 150, 200), Color2 = Color3.fromRGB(150, 220, 255), Rate = 3, Life = 1.6, Speed = 0.4, Fall = -1.5, Size = 0.14, Spin = 200 },
		mist = { Texture = "Cloud", Color = Color3.fromRGB(255, 255, 255), Rate = 1.5, Life = 2.2, Speed = 0.3, Fall = 0.2, Size = 1.2, Spin = 20, Transparency = 0.55 },
		spark = { Texture = "Glint", Color = Color3.fromRGB(255, 240, 90), Color2 = Color3.fromRGB(255, 255, 255), Rate = 4, Life = 0.35, Speed = 1.5, Size = 0.4, Spin = 300, Glow = 0.5 },
		wind = { Texture = "Square", Color = Color3.fromRGB(240, 248, 255), Rate = 4, Life = 0.8, Speed = 2.5, Size = 0.12, Spin = 400, Transparency = 0.3 },
		pulse = { Texture = "Glint", Color = Color3.fromRGB(200, 230, 255), Rate = 2, Life = 0.6, Speed = 0.1, Size = 1.4, Spin = 30, Glow = 0.4, Transparency = 0.2 },
		seeds = { Texture = "Dot", Color = Color3.fromRGB(255, 255, 250), Rate = 1.5, Life = 3, Speed = 0.5, Fall = 0.5, Size = 0.16, Spin = 0 },
	},
}

-- How plants live in the garden (S20). Seconds and studs.
Config.PlantIdle = {
	BlinkEvery = 3.2, BlinkJitter = 2.5, BlinkSeconds = 0.13, -- a blink every 3.2-5.7 s
	OwnerLook = 28, -- plants turn to face their owner when the owner is this close
	WaveDistance = 14, -- walking past this close makes plants wave at you
	WaveCooldown = 4, -- seconds before the same plant waves at you again
	WaveStagger = 0.5, -- neighbours start their wave up to this many seconds apart
	Dance = { Rate = 5.5, Hop = 0.45, Twist = 0.45, Arms = 0.9 }, -- during a weather event
	DanceSeconds = 4, DanceCycle = 12, -- S22: in weather, dance 4 s of every 12 s and roam the rest (they used to stand still the whole event)
	-- S24: each event has its own dance (plants react to the weather). Missing = Dance above.
	EventDance = {
		BloomFestival = { Rate = 4.2, Hop = 0.3, Twist = 0.65, Arms = 1.1 }, -- a happy sway
		CandyRain = { Rate = 7.5, Hop = 0.65, Twist = 0.35, Arms = 1.0 }, -- sugar-rush hopping
		AuroraDay = { Rate = 2.6, Hop = 0.15, Twist = 0.9, Arms = 0.7 }, -- slow, dreamy turns
		GoldenHour = { Rate = 2.2, Hop = 0.1, Twist = 0.25, Arms = 1.3 }, -- arms up, soaking up the sun
	},
	DanceEase = 0.3, -- pre-S24 S20-2: seconds to ease into and out of the dance (it used to snap in one frame). 0 = snap
	FloatHeight = 0.6, FloatBob = 0.25, FloatRate = 1.4, -- Asteroid Reef plants hover
}

-- S7 presentation only. Server weather/roll tuning stays in Weather/Mutations.
Config.WeatherArt = {
 BannerHeight = 58, BannerWidth = 660, BannerMargin = 12, BannerTop = 8,
 UpdateSeconds = 0.1, TransitionSeconds = 1.5,
 RainWidth = 0.09, RainSlant = 0.18, MeteorSlope = 0.35, BannerShade = 0.4,
 Radius = 32, Altitude = 24, Drops = 36, RainSpeed = 48, RainLength = 1.8,
 MeteorCount = 5, MeteorSpeed = 24, MeteorLength = 3.5,
 CloudCount = 7, CloudHeight = 60, CloudSize = Vector3.new(32, 5, 18),
 LightningEvery = 9, LightningSeconds = 0.14, LightningBrightness = 0.12,
 -- pre-S24 S19-3: the screen tints no longer lean blue (a blue tint turned pink zones purple). Tint multiplies the whole screen; Sky is the haze colour.
 Rain = { Color = Color3.fromRGB(148, 207, 243), Tint = Color3.fromRGB(230, 238, 244), Sky = Color3.fromRGB(177, 202, 222), Density = 0.28 }, -- Tint was (225, 238, 250)
 Thunderstorm = { Color = Color3.fromRGB(255, 229, 115), Tint = Color3.fromRGB(224, 226, 230), Sky = Color3.fromRGB(165, 172, 182), Density = 0.32 }, -- was Tint (217, 225, 246), Sky (146, 164, 193)
 MeteorShower = { Color = Color3.fromRGB(255, 160, 70), Tint = Color3.fromRGB(252, 242, 230), Sky = Color3.fromRGB(235, 215, 195), Density = 0.24 }, -- was lilac: Color (222, 173, 255) (the banner), Tint (242, 226, 255), Sky (201, 182, 236). Now a warm gold evening
 -- S24: the four new events. All bright: the tints stay near white and never lean blue
 -- (tools/s24_test.luau checks every zone colour under each tint for purple).
 -- Shift = Lighting.ColorShift_Top added during the event (warm light on sunlit faces; small values only)
 BloomFestival = { Color = Color3.fromRGB(255, 130, 180), Tint = Color3.fromRGB(255, 248, 240), Sky = Color3.fromRGB(255, 228, 205), Density = 0.18 },
 CandyRain = { Color = Color3.fromRGB(255, 105, 170), Tint = Color3.fromRGB(255, 247, 245), Sky = Color3.fromRGB(255, 230, 228), Density = 0.2 },
 AuroraDay = { Color = Color3.fromRGB(60, 215, 185), Tint = Color3.fromRGB(250, 254, 248), Sky = Color3.fromRGB(195, 232, 240), Density = 0.12 },
 -- S24 Golden Hour (tuned live 2026-11-18: the first values barely showed). Haze/Glare/Decay are optional;
 -- events without them keep the place's own. A colour filter can't turn green grass gold (it can only take
 -- colour away), so the gold comes from a warm hazy sky, warm sunlit faces (Shift) and sun rays.
 GoldenHour = { Color = Color3.fromRGB(255, 175, 40), Tint = Color3.fromRGB(255, 236, 200), Sky = Color3.fromRGB(255, 205, 120), Decay = Color3.fromRGB(255, 175, 90), Density = 0.36, Haze = 2.2, Glare = 0.6, Shift = Color3.fromRGB(50, 32, 4),
  ClockTime = 17.2, OutdoorAmbient = Color3.fromRGB(170, 140, 100) }, -- Selim chose the evening sun (2026-11-18): late-afternoon sun and warm shade for the event
}
Config.MutationArt = {
 Rate = 3, Life = 0.8, Speed = 0.8, Size = 0.17, Reflectance = 0.12,
 Distance = 100, WetTint = 0.12, FillTransparency = 0.94, OutlineTransparency = 0.35,
 ParticleTransparency = 0.15, WetAcceleration = -4, ShockAcceleration = 3,
 Droplets = 3, DropletSize = Vector3.new(0.14, 0.28, 0.14), DropletHeight = 0.62, DropletRadius = 1.1,
}
-- S24: permanent plant effects for the new mutations (built on phones, PlantModels/MutationLooks).
-- Parts count against Config.PlantArt.MaxParts, so most of each look is particles and beams.
-- Tint = how far the plant's colours move toward Color (0 = not at all, 1 = all the way).
-- Distance: particles only run when the camera is this close (studs).
Config.MutationLooks = {
	Distance = 100,
	Diamond = {
		Tint = 0.75, Color = Color3.fromRGB(160, 240, 245), Reflectance = 0.28, -- the plant turns to shiny ice-aqua crystal (below 0.7, pink plants mixed with it came out lilac)
		Gem = { Height = 1.6, Size = 1.15, Spin = 0.9, Bob = 0.18, BobRate = 1.6 }, -- a voxel diamond floats over its head (studs at plant scale 1; Spin = turns a second)
		GemColors = { Color3.fromRGB(210, 245, 255), Color3.fromRGB(140, 220, 255), Color3.fromRGB(95, 190, 245) },
		Glints = 4, GlintSize = 0.55, GlintColor = Color3.fromRGB(235, 250, 255), -- sparkles a second
	},
	Galaxy = {
		Tint = 0.85, Color = Color3.fromRGB(70, 115, 245), Accent = Color3.fromRGB(255, 135, 150), AccentEvery = 3, -- cobalt blue, every 3rd piece warm pink (below 0.8, or a cool pink, plants came out lilac: seen live 2026-11-18)
		Ring = { Height = 0.55, Radius = 1.25, Width = 0.8, Tilt = 18, Spin = 0.25, Tiles = 6 }, -- a planet ring round its middle (x plant height / width; Tilt in degrees; Tiles = star strips per half ring)
		RingColors = { Color3.fromRGB(255, 150, 210), Color3.fromRGB(255, 235, 140), Color3.fromRGB(255, 250, 235), Color3.fromRGB(255, 235, 140), Color3.fromRGB(255, 150, 210) }, -- pink, gold, cream: no blue (blue stars vanish on the cobalt plant, and blue fading into pink is lilac); same at both ends so the loop has no seam
		RingTexture = "rbxassetid://114497147208128", -- S24 starfield (tools/s24_textures.py, References/Images/S24/galaxy_stars.png; "" = plain colour band)
		Stars = 2, StarSize = 0.32, StarColor = Color3.fromRGB(255, 245, 170), StarSpeed = 1.2, -- tiny star blocks orbiting
		Twinkles = 5, TwinkleColor = Color3.fromRGB(255, 255, 220),
	},
	Blooming = {
		Flowers = 3, FlowerSize = 0.7, -- blocky flowers growing on it (each = 2 parts; 0.42 was too small to see in the garden)
		Petals = { Color3.fromRGB(255, 150, 195), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 210, 90) },
		Centre = Color3.fromRGB(255, 205, 60),
		Drift = 2.5, DriftColors = { Color3.fromRGB(255, 170, 205), Color3.fromRGB(255, 240, 245) }, -- petals drifting off it a second
	},
	Sugared = {
		Tint = 0.12, Color = Color3.fromRGB(255, 250, 235), Reflectance = 0.18, -- a warm white sugar glaze (a pink-white glaze turned a pale-blue plant lilac)
		Sprinkles = 8, SprinkleSize = Vector3.new(0.2, 0.2, 0.55), -- (0.12 x 0.36 was too small to see in the garden)
		SprinkleColors = { Color3.fromRGB(255, 90, 150), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 225, 70), Color3.fromRGB(120, 230, 120), Color3.fromRGB(255, 150, 60) },
		Sparkle = 4, SparkleColor = Color3.fromRGB(255, 255, 255),
	},
	Aurora = {
		Height = 1.15, Radius = 0.75, Width = 0.6, -- a ribbon of light looping over its head (x plant height / width)
		Colors = { Color3.fromRGB(60, 225, 165), Color3.fromRGB(80, 185, 255), Color3.fromRGB(255, 225, 90), Color3.fromRGB(255, 140, 185) }, -- blue never next to pink (the fade between them is lilac); stronger than the sky's so the small loop reads
		Texture = "", -- plain colour: the curtain texture's gaps made this small loop patchy (seen live 2026-11-18); the sky ribbons keep it
		Scroll = 0.6, Wave = 0.5, WaveRate = 1.3, Transparency = 0.05, Glow = 0, -- Glow above 0 washed the colours to white
		Motes = 3,
	},
	Radiant = {
		Tint = 0.3, Color = Color3.fromRGB(255, 205, 90), -- warm gold (at 0.18-0.25, and at 0.35, some pale plants came out faint lilac; tools/s24_test.luau checks every plant)
		Halo = 2.2, HaloRate = 0.25, HaloTransparency = 0.35, -- a sunburst behind it (x plant height), turning slowly
		HaloColor = Color3.fromRGB(255, 205, 80),
		Motes = 5, MoteColor = Color3.fromRGB(255, 220, 110),
	},
}
Config.LuckArt = {
 SafeTop = 110, Y = 0.16, Height = 0.19, MaxHeight = 122, Width = 0.88, MaxWidth = 680,
 LabelShare = {0.28, 0.32, 0.36, 0.4, 0.42, 0.44, 0.46, 0.48}, -- S17: 8 luck labels (was 4)
 Colors = {Color3.fromRGB(255, 230, 110), Color3.fromRGB(130, 244, 154), Color3.fromRGB(240, 155, 255), Color3.fromRGB(72, 239, 213),
  Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 215, 40), Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 240, 120)},
 MutationHeight = 30, MutationGap = 6,
}

-- S8 presentation, independent of server quest rewards and progress.
Config.ProgressArt = {
 QuestTop = 80, QuestWeatherTop = 80, QuestHeight = 62, QuestWidth = 570, Margin = 12,
 ToastTop = 196, ToastHeight = 70, ToastWidth = 650, ToastSeconds = 2.6,
 AnnounceTop = 196, AnnounceSeconds = 4, MotionSeconds = 0.25,
 NavWidth = 90, NavHeight = 48, NavGap = 8, NavY = 0.42,
 IndexWidth = 860, IndexHeight = 650, HeaderHeight = 54,
 CellMinWidth = 96, CellHeight = 142, CellGap = 10, SectionHeight = 32, BoardNameSize = 26,
 PreviewFov = 36, PreviewDistance = 1.9, PreviewLift = 0.12,
 GuideCount = 12, GuideSpacing = 5, GuideStart = 4, GuideArrival = 6,
 GuideRefresh = 0.12, GuideHeight = 0.12, GuideWidth = 1.8,
 GuideLength = 1.3, GuideThickness = 0.12, GuideRayUp = 12, GuideRayDepth = 80,
 Yellow = Color3.fromRGB(255, 221, 62), IndexColor = Color3.fromRGB(156, 114, 237),
 Silhouette = Color3.fromRGB(48, 57, 62), UnknownCard = Color3.fromRGB(135, 153, 156),
 -- S23: Index zone tabs, the zone's progress bar and the COMPLETE stamp
 TabWidth = 92, TabHeight = 60, TabGap = 8, BannerHeight = 64, BarHeight = 16,
 SpinSpeed = 0.8, -- found plants turn this fast (radians per second; 0 = still)
 CompleteColor = Color3.fromRGB(255, 201, 64), LockedTab = Color3.fromRGB(170, 182, 186),
 StampSeconds = 0.45, StampFrom = 2.4,
 -- S23: the quest pill. Its bar slides to new progress; a finished quest fills,
 -- flashes gold and pops for CelebrateSeconds before the QUEST COMPLETE! toast.
 FillSeconds = 0.35, CelebrateSeconds = 0.9, CelebratePunch = 1.14,
 -- "3/7" after the quest words only for these kinds (the others' bar is enough)
 CountKinds = { Throw = true, Grow = true, GrowRarity = true, Plant = true, Sell = true, Find = true, CompleteZone = true, Perfect = true, Zones = true },
}

-- S9 presentation only. Purchases and rolls remain server owned.
-- STORE AND LUCK POPUP LOOK (2026-11-18, Selim: "exactly like TFFA's", no studs).
-- Dark charcoal panel, orange title bar, red X, dark section pills, bright
-- gradient cards with a diagonal shine, green Robux buttons. No purple (Selim's
-- rule): TFFA's purple cards are pink or orange here. Colour pairs = top, bottom.
Config.ShopLook = {
	Font = "FredokaOne", -- TFFA's rounded font
	Width = 720, Height = 640, -- biggest the Store gets (phones: 92% x 86% of the screen)
	TitleHeight = 56, Pad = 14, Gap = 12, Stroke = 4, Radius = 16, CardRadius = 14,
	Panel = Color3.fromRGB(46, 47, 54), -- charcoal body
	PanelEdge = Color3.fromRGB(18, 18, 22), -- thick dark frame
	Title = { Color3.fromRGB(255, 214, 64), Color3.fromRGB(255, 150, 28) }, -- orange-yellow bar
	Close = { Color3.fromRGB(255, 92, 100), Color3.fromRGB(215, 30, 48) },
	Buy = { Color3.fromRGB(150, 255, 60), Color3.fromRGB(70, 210, 20) }, -- bright green
	Owned = { Color3.fromRGB(170, 172, 180), Color3.fromRGB(120, 122, 130) },
	SectionPill = Color3.fromRGB(56, 58, 82), SectionLine = Color3.fromRGB(110, 112, 124),
	DarkPill = Color3.fromRGB(28, 26, 40), -- ODDS pill and the small x2 chips
	Ink = Color3.fromRGB(14, 14, 18),
	Gold = Color3.fromRGB(255, 226, 70), -- big offer titles
	Note = Color3.fromRGB(190, 192, 205),
	Shine = 0.86, -- transparency of the diagonal light stripes (1 = none)
	-- card colours by offer (TFFA: cyan cash, purple training -> orange, green packs)
	Cards = {
		Featured = { Color3.fromRGB(255, 120, 190), Color3.fromRGB(255, 150, 40) },
		DoubleMoney = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(30, 130, 240) },
		DoubleTraining = { Color3.fromRGB(255, 190, 70), Color3.fromRGB(245, 110, 30) },
		ExtraThrow = { Color3.fromRGB(130, 235, 90), Color3.fromRGB(40, 175, 60) },
		ExtraSlots = { Color3.fromRGB(255, 130, 170), Color3.fromRGB(225, 60, 110) },
		ServerLuck = { Color3.fromRGB(130, 240, 90), Color3.fromRGB(40, 185, 50) },
		WeatherSummon = { Color3.fromRGB(110, 210, 255), Color3.fromRGB(40, 140, 235) },
		SeedPack = { Color3.fromRGB(255, 200, 80), Color3.fromRGB(250, 125, 40) },
	},
	-- big picture on each card (emoji); lucky throws show the seed instead
	Icons = { DoubleMoney = "💰", DoubleTraining = "💪", ExtraThrow = "🌱", ExtraSlots = "🌻", ServerLuck = "🍀", WeatherSummon = "🌧️", SeedPack = "🎁" },
	Chips = { DoubleMoney = "x2", DoubleTraining = "x2", ExtraThrow = "+1", ExtraSlots = "+6" },
	-- the small pill on top of each boost card
	Tags = { ServerLuck = "2x LUCK · 15 min", WeatherSummon = "Rain for all", SeedPack = "3 plants" },
	FeaturedHeight = 290, PassHeight = 170, BoostHeight = 220, ButtonHeight = 48, SectionHeight = 40,
	TwoColumns = 470, -- list wider than this: gamepasses in two columns
	ThreeColumns = 420, -- list wider than this: boosts in three columns (else two)
	-- luck popups: a small card a little to the top right, like TFFA's "NEW FOOD UNLOCKED!" card.
	-- Easy to ignore: tapping anywhere else still throws, and it goes away by itself.
	PopupWidth = 340, PopupHeight = 144, -- full size, on screens at least PopupFitHeight tall
	PopupFitHeight = 620, PopupMinScale = 0.85, -- shorter screens shrink the card, never below this
	PopupRight = 140, -- leave card: gap from the right edge (clears the right-hand buttons and Studio's TOUR)
	PopupThrowRight = 12, -- throw card: right in the corner (the right-hand buttons hide while you aim)
	PopupMeterGap = 72, -- the throw card stays this far right of the power bar (room for its "+20")
	PopupAimMinScale = 0.5, -- the throw card may shrink this far to stay clear of the power bar (phones)
	PopupTop = 62, -- gap from the top of the screen
	PopupSeconds = 7, -- the card closes itself after this; the bar along its bottom runs down
	PopupBars = { -- title bar colours (no purple)
		ThrowOffer = { Color3.fromRGB(255, 214, 64), Color3.fromRGB(255, 150, 28) }, -- orange
		LeaveOffer = { Color3.fromRGB(90, 200, 255), Color3.fromRGB(40, 130, 240) }, -- sky blue
	},
	PopupTimer = Color3.fromRGB(255, 170, 40),
	PopupKicker = Color3.fromRGB(205, 207, 218), -- the small line above the big LUCK
	PopupHint = Color3.fromRGB(140, 235, 110), -- the small green line beside the button
	-- sparkles on the lucky cards (roblox-vfx rules: peak early, eased, staggered, never all at once)
	Sparkles = 7, SparkleSize = { 14, 30 }, SparkleSeconds = { 0.9, 1.6 }, SparkleColor = Color3.fromRGB(255, 240, 120),
}

Config.StoreArt = {
 Width = 760, Height = 650, HeaderHeight = 54, RowHeight = 168,
 Gap = 12, ButtonHeight = 46, OddsLineHeight = 26,
 StatusHeight = 38, StatusTop = 140, BoostTop = 8, BoostHeight = 42,
 ToastSeconds = 3, LuckySeconds = 2, ExtraSeedOffset = Vector3.new(3, 1, 0),
 Color = Color3.fromRGB(228, 89, 181), Gold = Color3.fromRGB(255, 215, 67),
}
-- Reserve the native Backpack and phone movement controls. Presentation only.
Config.HotbarArt = {
 Bottom = 88, StatusHeight = 38, StatusWidth = 650,
 CompactWidth = 1160, ShortHeight = 500, CompactScale = 0.72, ShortScale = 0.62,
 HudBottom = 174, DesktopHudBottom = 88, Margin = 12,
 StatsRowBelow = 620, StatsRowWidth = 436, StatsRowHeight = 58, StatsRowGap = 16, -- S23: gap 16 so money and Throw Power stay 8 px apart at half size
 ShortHudBottom = 100, -- phone fix 2026-11-18: was 136, which pushed the money/zone lines up under the Index tile; 100 still clears the thumbstick
 ShortStatusGap = 8, -- phone fix: the "equipped" line stays this far from the money lines
 StatsShortRowScale = 0.5,
 ShortStatusBottom = 126, ShortStatusWidth = 0.45,
}
----------------------------------------------------------------------
-- SOUNDS (S10; sound pass 2026-11-18, made with ElevenLabs after studying TFFA).
-- Every sound in the game is a "cue" below. A cue plays when the thing it's named
-- after happens (SoundClient.client.lua decides when, from what the server says).
-- Only the player who did it hears it, except Announce, WeatherStart, WeatherEnd,
-- ServerBoost, SkyBeam and LuckyAura, which everyone hears.
--
-- The sounds live in four Roblox audio files (Sheets below). Short sounds share
-- one file; each cue names its Slice (where it sits in the file, made by
-- tools/sound_pack.py into SoundSprites.lua). Sheets id 0 = not uploaded yet: a
-- cue then falls back to its old Id (0 = silent), so nothing ever breaks.
--
-- Volume 0..1 (0.5 = half). Speed = pitch (1 = normal, 1.2 = higher and faster).
-- Cooldown = the cue never plays again sooner than this many seconds (stops a
-- burst of the same sound turning into noise).
--
-- Players can turn sounds off (the Player attribute SoundOn, saved). The phone
-- asks with "SetSound" true/false on the Game remote. Off also stops the music.
Config.Sounds = {
	Enabled = true, -- false = no sounds at all, for anyone
	MasterVolume = 0.65, -- multiplies every cue's Volume (and the music and loops)
	MaxPlaying = 8, -- at most this many cues at once; extra ones are skipped
	RevealLateSeconds = 0.6, -- a reveal cue that's more than this late (lag, rejoin) is skipped
	-- the four audio files (Roblox asset ids, uploaded 2026-11-18). 0 = not uploaded yet.
	Sheets = {
		Sfx = 80610053516823, -- assets/audio/sfx.ogg: every short sound
		Loops = 86300645199093, -- assets/audio/loops.ogg: garden, weather and waterfall loops
		HubMusic = 105149229571634, -- assets/audio/music_hub.ogg: calm hub music
		HypeMusic = 113452721872618, -- assets/audio/music_hype.ogg: hype music for aiming and flight
	},
	Cues = {
		-- the throw (TFFA: hype music from the meter to the landing, see Music)
		AimStart       = { Slice = "aim_start", Id = 9113651645, Volume = 0.3, Speed = 1, Cooldown = 0.5 },  -- stepped on the pad, meter starts
		Throw          = { Slice = "throw_swish", Id = 9113841825, Volume = 0.5, Speed = 1, Cooldown = 0.3 },  -- the seed leaves your hand
		PerfectThrow   = { Slice = "perfect_sting", Id = 9119802009, Volume = 0.55, Speed = 1, Cooldown = 0.5 },  -- tapped in the PERFECT zone (plays with Throw)
		SeedWhoosh     = { Slice = "throw_swish", Id = 9113841825, Volume = 0.2, Speed = 0.75, Cooldown = 0.5 },  -- the seed starts flying
		DistanceBlip   = { Slice = "distance_blip", Id = 0, Volume = 0.16, Speed = 1, Cooldown = 0.05 }, -- ticks while the distance counts, higher as it goes (Blip)
		ZoneCross      = { Slice = "zone_cross", Id = 0, Volume = 0.45, Speed = 1, Cooldown = 0.4 },  -- the seed punches through a zone gate mid-flight
		FastForward    = { Slice = "fast_forward", Id = 0, Volume = 0.42, Speed = 1, Cooldown = 1 },  -- tapped to speed the flight up
		SeedLand       = { Slice = "thump", Id = 9114084427, Volume = 0.55, Speed = 0.8, Cooldown = 0.3 },  -- first touch on the ground
		NewBest        = { Slice = "new_best", Id = 9119834851, Volume = 0.55, Speed = 1, Cooldown = 3 },    -- longest throw ever
		NewZone        = { Slice = "new_zone", Id = 9119834851, Volume = 0.6, Speed = 1, Cooldown = 3 },    -- first seed into a new zone
		CoinShower     = { Slice = "welcome_collect", Id = 0, Volume = 0.35, Speed = 1.1, Cooldown = 3 },    -- the cash for finding a new zone
		Ready          = { Slice = "ready", Id = 9113651645, Volume = 0.25, Speed = 1, Cooldown = 1 },  -- you can throw again
		-- the growth reveal (timed to GameMath.growthTimes, with the reveal's drama level)
		GrowRiser      = { Slice = "grow_riser", Id = 0, Volume = 0.42, Speed = 1, Cooldown = 0.5 }, -- lucky reveals: the build-up that stops just before it appears
		Sprout         = { Slice = "sprout", Id = 9114084427, Volume = 0.4, Speed = 1, Cooldown = 0.3 }, -- stage 1 pops out of the dirt
		Bud            = { Slice = "bud", Id = 9113651645, Volume = 0.36, Speed = 1.1, Cooldown = 0.3 }, -- stage 2
		Wake           = { Slice = "wake", Id = 9119802009, Volume = 0.4, Speed = 1, Cooldown = 0.3 }, -- eyes open, the little jump
		RevealBoom     = { Slice = "reveal_boom", Id = 0, Volume = 0.6, Speed = 1, Cooldown = 0.4 }, -- the deep "whoomp" as it appears (TFFA)
		-- the card: one cue per rarity (rarer = bigger), see RarityCue below
		RevealCommon   = { Slice = "reveal_common", Id = 9119802009, Volume = 0.45, Speed = 1, Cooldown = 0.4 },
		RevealRare     = { Slice = "reveal_rare", Id = 9119834851, Volume = 0.5, Speed = 1, Cooldown = 0.4 },
		RevealEpic     = { Slice = "reveal_epic", Id = 9125644410, Volume = 0.55, Speed = 1, Cooldown = 0.4 },
		RevealLegendary= { Slice = "reveal_legendary", Id = 9125644410, Volume = 0.65, Speed = 1, Cooldown = 0.4 },
		RevealDivine   = { Slice = "reveal_divine", Id = 9125644410, Volume = 0.72, Speed = 1, Cooldown = 0.4 },
		RevealCosmic   = { Slice = "reveal_secret", Id = 9125644410, Volume = 0.78, Speed = 1.08, Cooldown = 0.4 },
		RevealSecret   = { Slice = "reveal_secret", Id = 9125644410, Volume = 0.88, Speed = 0.92, Cooldown = 0.4 },
		NewPlant       = { Slice = "new_plant", Id = 9119802009, Volume = 0.4, Speed = 1, Cooldown = 2 },  -- first time you've grown this plant (Index)
		Mutation       = { Slice = "mutation", Id = 9125644410, Volume = 0.38, Speed = 1, Cooldown = 2 },  -- the plant has a mutation (MutationCue picks a special one)
		MutationGold   = { Slice = "mutation_gold", Id = 9125644410, Volume = 0.45, Speed = 1, Cooldown = 2 },
		MutationRainbow= { Slice = "mutation_rainbow", Id = 9125644410, Volume = 0.45, Speed = 1, Cooldown = 2 },
		Lucky          = { Slice = "lucky", Id = 9119834851, Volume = 0.5, Speed = 1, Cooldown = 2 },  -- a luck label (LUCKY! ... INSANE LUCK!)
		ZoneComplete   = { Slice = "zone_complete", Id = 0, Volume = 0.6, Speed = 1, Cooldown = 3 },  -- this plant completed a zone in the Index
		SkyBeam        = { Slice = "sky_beam", Id = 0, Volume = 0.42, Speed = 1, Cooldown = 2 },  -- a beam of light for a big reveal (everyone)
		LuckyAura      = { Slice = "lucky_aura", Id = 0, Volume = 0.45, Speed = 1, Cooldown = 4 },  -- a Secret plant started the Lucky Aura (everyone)
		Delivered      = { Slice = "delivered", Id = 9113651645, Volume = 0.35, Speed = 1, Cooldown = 0.5 },  -- the plant lands in your hands
		ExtraPlant     = { Slice = "extra_plant", Id = 9119802009, Volume = 0.4, Speed = 1, Cooldown = 1 },  -- +1 Seed pass: the bonus plant
		SendHome       = { Slice = "send_home", Id = 0, Volume = 0.4, Speed = 1, Cooldown = 2 },  -- the rising whoosh just before you're moved home
		Arrive         = { Slice = "arrive_pop", Id = 0, Volume = 0.4, Speed = 1, Cooldown = 1 },  -- the click as you arrive home
		-- garden and money
		Planted        = { Slice = "planted", Id = 9114084427, Volume = 0.45, Speed = 1, Cooldown = 0.4 },  -- put a plant in the garden
		Sold           = { Slice = "sold", Id = 9119834851, Volume = 0.45, Speed = 1, Cooldown = 0.4 },  -- sold a plant
		WelcomeBack    = { Slice = "welcome_collect", Id = 9119834851, Volume = 0.5, Speed = 1, Cooldown = 3 },    -- offline money on joining
		GardenExpand   = { Slice = "garden_expand", Id = 0, Volume = 0.5, Speed = 1, Cooldown = 1 },    -- bought more garden space
		-- shop and trainers
		SeedBought     = { Slice = "buy", Id = 9119834851, Volume = 0.5, Speed = 1, Cooldown = 0.5 },
		SeedEquipped   = { Slice = "equip", Id = 9113651645, Volume = 0.4, Speed = 1, Cooldown = 0.4 },
		NotEnoughMoney = { Slice = "error", Id = 9113651645, Volume = 0.35, Speed = 1, Cooldown = 1 },
		Denied         = { Slice = "error", Id = 0, Volume = 0.28, Speed = 1.1, Cooldown = 1 },  -- a "no" message ("Garden full!", "Wait for your plant...")
		TrainerUpgraded= { Slice = "trainer_upgrade", Id = 9119834851, Volume = 0.5, Speed = 1, Cooldown = 2 },
		TrainRep       = { Slice = "thump", Id = 9114084427, Volume = 0.22, Speed = 1.25, Cooldown = 0.25 },  -- each training throw at the dummy
		TrainCrit      = { Slice = "train_crit", Id = 0, Volume = 0.4, Speed = 1, Cooldown = 0.25 },  -- a critical training hit
		LevelUp        = { Slice = "level_up", Id = 9119802009, Volume = 0.45, Speed = 1, Cooldown = 2 },  -- "LEVEL UP! Throw Power +5"
		MilestoneLevel = { Slice = "milestone_level", Id = 9119802009, Volume = 0.55, Speed = 1, Cooldown = 2 },  -- a level that's a multiple of MilestoneEvery
		BubbleAppear   = { Slice = "bubble_appear", Id = 9113651645, Volume = 0.45, Speed = 1, Cooldown = 2 },    -- a 2x bubble pops up
		BubblePop      = { Slice = "bubble_pop", Id = 9113651645, Volume = 0.4, Speed = 1, Cooldown = 0.5 },  -- tapped it: 2x training
		TrainingStop   = { Slice = "training_stop", Id = 9113651645, Volume = 0.3, Speed = 1, Cooldown = 0.5 },
		-- quests, server and Store
		QuestDone      = { Slice = "quest_done", Id = 9119834851, Volume = 0.5, Speed = 1, Cooldown = 2 },
		Announce       = { Slice = "announce", Id = 9119802009, Volume = 0.35, Speed = 1.4, Cooldown = 6 },    -- someone grew Divine or rarer (everyone)
		WeatherStart   = { Slice = "weather_start", Id = 9125644410, Volume = 0.45, Speed = 1, Cooldown = 6 },    -- (everyone)
		WeatherEnd     = { Slice = "weather_end", Id = 9119802009, Volume = 0.35, Speed = 1, Cooldown = 6 },    -- (everyone)
		Thunder        = { Slice = "thunder", Id = 0, Volume = 0.5, Speed = 1, Cooldown = 1.5 },    -- each lightning bolt in a Thunderstorm
		Meteor         = { Slice = "meteor", Id = 0, Volume = 0.22, Speed = 1, Cooldown = 1.2 },    -- a shooting star in a Meteor Shower
		ServerBoost    = { Slice = "server_boost", Id = 9125644410, Volume = 0.45, Speed = 1, Cooldown = 6 },    -- Server Luck / Summon Rain bought (everyone)
		Purchased      = { Slice = "buy", Id = 9119834851, Volume = 0.55, Speed = 0.92, Cooldown = 2 },  -- your Robux purchase went through
		PackOpen       = { Slice = "pack_open", Id = 9125644410, Volume = 0.5, Speed = 1, Cooldown = 2 },  -- Seed Pack plants arrive
		Notice         = { Slice = "toast", Id = 9113651645, Volume = 0.2, Speed = 1, Cooldown = 2 },  -- a plain message
		-- for menus (the screens play these themselves)
		Click          = { Slice = "click", Id = 9113651645, Volume = 0.3, Speed = 1, Cooldown = 0.08 },
		Open           = { Slice = "open", Id = 9113651645, Volume = 0.3, Speed = 1, Cooldown = 0.2 },
		Close          = { Slice = "close", Id = 9113651645, Volume = 0.22, Speed = 1, Cooldown = 0.2 },
	},
	-- which card cue each rarity plays (more rarities than cues, so some share)
	RarityCue = {
		Common = "RevealCommon", Uncommon = "RevealCommon",
		Rare = "RevealRare", Epic = "RevealEpic",
		Legendary = "RevealLegendary", Mythical = "RevealLegendary",
		Divine = "RevealDivine", Prismatic = "RevealDivine",
		Cosmic = "RevealCosmic", Celestial = "RevealCosmic", Eternal = "RevealCosmic", Infinite = "RevealCosmic",
		-- 2026-11-18 more plants: the eight new top tiers
		Luminous = "RevealCosmic", Stellar = "RevealCosmic", Ethereal = "RevealCosmic", Primordial = "RevealCosmic",
		Supreme = "RevealCosmic", Transcendent = "RevealCosmic", Godly = "RevealCosmic", Omega = "RevealCosmic",
		Secret = "RevealSecret",
	},
	-- the sting a mutation plays after the card (any other mutation plays Mutation)
	MutationCue = {
		Golden = "MutationGold", Diamond = "MutationGold", Radiant = "MutationGold",
		Rainbow = "MutationRainbow", Galaxy = "MutationRainbow", Aurora = "MutationRainbow", Starry = "MutationRainbow",
	},
	-- plain messages ("Notice") that get their own sound: the first rule whose Has is in the text
	NoticeCue = {
		{ Has = "not enough money", Cue = "NotEnoughMoney" },
		{ Has = "garden expanded", Cue = "GardenExpand" },
		{ Has = "garden full", Cue = "Denied" },
		{ Has = "wait for", Cue = "Denied" },
		{ Has = "hands full", Cue = "Denied" },
	},
	-- the growth reveal, built like TFFA's: rising build -> short silence -> low boom -> name chime
	Reveal = {
		RiserFromDrama = 1, -- the build-up plays for reveals at this drama level and up (0 = every reveal)
		RiserGap = 0.2, -- seconds of silence between the build-up and the boom
		BoomFromDrama = 0, -- the boom plays for reveals at this level and up
		StingDelay = 0.35, -- the Lucky / New / mutation sting comes this long after the card
		ZoneCompleteDelay = 0.9, -- a zone completed in the Index: fanfare this long after the card
	},
	-- the distance blips while the seed flies (TFFA: one every ~0.2 s, rising in pitch)
	Blip = { Seconds = 0.2, SpeedFrom = 0.85, SpeedTo = 1.7 },
	-- music. TFFA: calm music in the hub; hype from the meter until the seed lands;
	-- landing CUTS it to near silence for the reveal; the calm music fades back after.
	Music = {
		Enabled = true,
		Hub = { Slice = "music_hub", Id = 0, Volume = 0.3 },
		Hype = { Slice = "music_hype", Id = 0, Volume = 0.4 },
		HubFadeIn = 2.5, -- seconds for the calm music to come back
		HubFadeOut = 0.35, -- the calm music gets out of the way this fast when you aim
		HypeFadeIn = 0.15,
		HypeCut = 0.06, -- landing: the hype stops this fast (a hard cut)
		QuietMaxSeconds = 16, -- never stay silent longer than this after landing
		RestartHype = true, -- each aim starts the hype from its first beat
	},
	-- background loop for the whole time you play (the sunny garden: birds and a breeze)
	Ambient = { Slice = "garden_ambience", Id = 0, Volume = 0.16 },
	-- an extra loop while a weather event is on (by event Id)
	WeatherLoops = {
		Rain = { Slice = "rain_loop", Volume = 0.3 },
		Thunderstorm = { Slice = "rain_loop", Volume = 0.38 },
		MeteorShower = { Slice = "aurora_loop", Volume = 0.22 },
		BloomFestival = { Slice = "bloom_loop", Volume = 0.3 },
		CandyRain = { Slice = "candy_loop", Volume = 0.3 },
		AuroraDay = { Slice = "aurora_loop", Volume = 0.28 },
		GoldenHour = { Slice = "golden_loop", Volume = 0.3 },
	},
	WeatherFade = 1.5, -- seconds a weather loop fades in or out
	ThunderDelay = 0.35, -- the thunder comes this long after the bolt's flash
	-- the two hub waterfalls: a loop you hear when you're near them
	Waterfall = { Slice = "waterfall_loop", Volume = 0.55, Near = 10, Far = 90 }, -- full volume within Near studs, silent past Far
	-- menus that play Open / Close when they show and hide (Player attributes the screens set)
	MenuAttributes = { "ShopOpen", "StoreOpen", "IndexOpen", "PlantsOpen" },
	-- moved home after the reveal (Config.Launch.SendHomeAfterThrow): the SendHome whoosh
	-- rises and ends as you arrive, then the Arrive click (Player attribute HomeArrival)
	Home = { Whoosh = true },
}

-- S10 message lanes. All presentation dimensions/timing are tuned here.
Config.PopupArt = {
 Top = 8, ShortTop = 8, ShortHeight = 500, Width = 560, Height = 88,
 ActionHeight = 140, TitleHeight = 30, SubHeight = 32, ButtonHeight = 44,
 Margin = 16, DisplayOrder = 24, Seconds = 2.6, MaxPending = 24,
 HintLifetime = 18, NormalPriority = 30, RewardPriority = 60,
 HintPriority = 10, AnnouncePriority = 20, Shade = 0.18, EnterScale = 0.94,
 SoundWidth = 90, SoundHeight = 44, SoundTop = 8, SoundMargin = 12, SoundY = 0.42, SoundOffset = 144,
 StatusTop = 8, StatusHeight = 30, StatusGap = 4, ShortStatusMargin = 260, LuckyGap = 8, NavCount = 4, NavShortTop = 150, ShortActionWidth = 90,
 -- S23: every toast stamps in (big, tilted, then settles), a shine runs across the
 -- title, and the detail line slides up after it. Still words only, no box.
 StampFrom = 1.55, StampSeconds = 0.32, StampTilt = 6, ShineSeconds = 0.7, SubDelay = 0.12,
 -- a small picture in front of the title, by kind of toast
 Icons = { seed = "🌱", zone = "🧭", complete = "🏆", quest = "✅", trainer = "💪" },
 TitleStroke = 3.5, -- outline thickness on toast titles
}

-- S10 final art: authored in assets/s10/S10 block garden.blend.
-- All visual dimensions, motion and budgets live here; no gameplay changes.
Config.VisualFinish = {
 Assets = {
	BlossomTree = {
		{ Name = "Trunk", Size = Vector3.new(1.8,8,1.8), At = Vector3.new(0,4,0), Color = Color3.fromRGB(139,91,48), Tilt = 0 },
		{ Name = "Branch", Size = Vector3.new(3.4,0.9,0.9), At = Vector3.new(-1.6,6.7,0), Color = Color3.fromRGB(139,91,48), Tilt = -0.5 },
		{ Name = "Branch", Size = Vector3.new(3.4,0.9,0.9), At = Vector3.new(1.6,6.7,0), Color = Color3.fromRGB(139,91,48), Tilt = 0.5 },
		{ Name = "Crown", Size = Vector3.new(4.8,2.7,4.8), At = Vector3.new(-3,8,0), Color = Color3.fromRGB(245,132,186), Tilt = 0 },
		{ Name = "SunlitCrown", Size = Vector3.new(3.6,0.65,3.6), At = Vector3.new(-3,9.65,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Crown", Size = Vector3.new(4.6,2.7,4.6), At = Vector3.new(3,8.5,0.2), Color = Color3.fromRGB(245,132,186), Tilt = 0 },
		{ Name = "SunlitCrown", Size = Vector3.new(3.45,0.65,3.45), At = Vector3.new(3,10.15,0.2), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Crown", Size = Vector3.new(5.5,2.7,5.5), At = Vector3.new(0,10,0), Color = Color3.fromRGB(245,132,186), Tilt = 0 },
		{ Name = "SunlitCrown", Size = Vector3.new(4.125,0.65,4.125), At = Vector3.new(0,11.65,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Crown", Size = Vector3.new(4.7,2.7,4.7), At = Vector3.new(0,8.3,-2.2), Color = Color3.fromRGB(245,132,186), Tilt = 0 },
		{ Name = "SunlitCrown", Size = Vector3.new(3.525,0.65,3.525), At = Vector3.new(0,9.95,-2.2), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Crown", Size = Vector3.new(4.5,2.7,4.5), At = Vector3.new(0,8.5,2.2), Color = Color3.fromRGB(245,132,186), Tilt = 0 },
		{ Name = "SunlitCrown", Size = Vector3.new(3.375,0.65,3.375), At = Vector3.new(0,10.15,2.2), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Root", Size = Vector3.new(1.9,0.5,2.5), At = Vector3.new(-0.7,0.25,0), Color = Color3.fromRGB(139,91,48), Tilt = -0.07 },
		{ Name = "Root", Size = Vector3.new(1.9,0.5,2.5), At = Vector3.new(0.7,0.25,0), Color = Color3.fromRGB(139,91,48), Tilt = 0.07 },
	},
	FlowerBox = {
		{ Name = "Box", Size = Vector3.new(5,0.8,2.4), At = Vector3.new(0,0.4,0), Color = Color3.fromRGB(139,91,48), Tilt = 0 },
		{ Name = "Soil", Size = Vector3.new(4.5,0.15,1.9), At = Vector3.new(0,0.87,0), Color = Color3.fromRGB(44,49,58), Tilt = 0 },
		{ Name = "Stem", Size = Vector3.new(0.25,1.7,0.25), At = Vector3.new(-1.5,1.65,0), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "Flower", Size = Vector3.new(0.8,0.8,0.35), At = Vector3.new(-1.5,2.5,-0.1), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(-1.5,3.15,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(-0.85,2.5,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(-1.5,1.85,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(-2.15,2.5,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Leaf", Size = Vector3.new(0.85,0.16,0.5), At = Vector3.new(-1.15,1.65,0), Color = Color3.fromRGB(157,229,68), Tilt = 0.4 },
		{ Name = "Stem", Size = Vector3.new(0.25,1.7,0.25), At = Vector3.new(0,1.65,0), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "Flower", Size = Vector3.new(0.8,0.8,0.35), At = Vector3.new(0,2.5,-0.1), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(0,3.15,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(0.65,2.5,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(0,1.85,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(-0.65,2.5,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Leaf", Size = Vector3.new(0.85,0.16,0.5), At = Vector3.new(0.35,1.65,0), Color = Color3.fromRGB(157,229,68), Tilt = 0.4 },
		{ Name = "Stem", Size = Vector3.new(0.25,1.7,0.25), At = Vector3.new(1.5,1.65,0), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "Flower", Size = Vector3.new(0.8,0.8,0.35), At = Vector3.new(1.5,2.5,-0.1), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(1.5,3.15,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(2.15,2.5,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(1.5,1.85,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Petal", Size = Vector3.new(0.6,0.6,0.32), At = Vector3.new(0.85,2.5,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Leaf", Size = Vector3.new(0.85,0.16,0.5), At = Vector3.new(1.85,1.65,0), Color = Color3.fromRGB(157,229,68), Tilt = 0.4 },
	},
	SeedMonument = {
		{ Name = "Plinth", Size = Vector3.new(5,0.6,5), At = Vector3.new(0,0.3,0), Color = Color3.fromRGB(44,49,58), Tilt = 0 },
		{ Name = "Plinth", Size = Vector3.new(4.4,0.5,4.4), At = Vector3.new(0,0.85,0), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "Plinth", Size = Vector3.new(3.5,1.2,3.5), At = Vector3.new(0,1.7,0), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Seed", Size = Vector3.new(1.8,1.1,1.8), At = Vector3.new(0,2.8,0), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Seed", Size = Vector3.new(2.8,2.2,2.8), At = Vector3.new(0,4.4,0), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Seed", Size = Vector3.new(2,1.1,2), At = Vector3.new(0,6.05,0), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "SproutStem", Size = Vector3.new(0.4,1.7,0.4), At = Vector3.new(0,7.2,0), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "SproutLeaf", Size = Vector3.new(2,0.4,1.1), At = Vector3.new(-0.85,7.7,0), Color = Color3.fromRGB(157,229,68), Tilt = -0.4 },
		{ Name = "SproutLeaf", Size = Vector3.new(2,0.4,1.1), At = Vector3.new(0.85,7.7,0), Color = Color3.fromRGB(157,229,68), Tilt = 0.4 },
		{ Name = "SeedSeam", Size = Vector3.new(0.12,2.5,0.18), At = Vector3.new(-0.8,4.3,-1.43), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "SeedSeam", Size = Vector3.new(0.12,2.5,0.18), At = Vector3.new(0.8,4.3,-1.43), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
	},
	SeedPlain = {
		{ Name = "Core", Size = Vector3.new(0.66,0.62,0.82), At = Vector3.new(0,0,0), Color = Color3.fromRGB(150,91,47), Tilt = 0 },
		{ Name = "Back", Size = Vector3.new(0.5,0.48,0.28), At = Vector3.new(0,0,-0.51), Color = Color3.fromRGB(150,91,47), Tilt = 0 },
		{ Name = "Tip", Size = Vector3.new(0.48,0.45,0.32), At = Vector3.new(0,-0.02,0.54), Color = Color3.fromRGB(150,91,47), Tilt = 0 },
		{ Name = "TipPoint", Size = Vector3.new(0.24,0.24,0.18), At = Vector3.new(0,-0.02,0.78), Color = Color3.fromRGB(150,91,47), Tilt = 0 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(-0.19,0.34,0.08), Color = Color3.fromRGB(245,205,132), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(-0.36,0,0.02), Color = Color3.fromRGB(245,205,132), Tilt = -0.18 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(0.19,0.34,0.08), Color = Color3.fromRGB(245,205,132), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(0.36,0,0.02), Color = Color3.fromRGB(245,205,132), Tilt = 0.18 },
	},
	SeedSprout = {
		{ Name = "Core", Size = Vector3.new(0.66,0.62,0.82), At = Vector3.new(0,0,0), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "Back", Size = Vector3.new(0.5,0.48,0.28), At = Vector3.new(0,0,-0.51), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "Tip", Size = Vector3.new(0.48,0.45,0.32), At = Vector3.new(0,-0.02,0.54), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "TipPoint", Size = Vector3.new(0.24,0.24,0.18), At = Vector3.new(0,-0.02,0.78), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(-0.19,0.34,0.08), Color = Color3.fromRGB(157,229,68), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(-0.36,0,0.02), Color = Color3.fromRGB(157,229,68), Tilt = -0.18 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(0.19,0.34,0.08), Color = Color3.fromRGB(157,229,68), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(0.36,0,0.02), Color = Color3.fromRGB(157,229,68), Tilt = 0.18 },
		{ Name = "Stem", Size = Vector3.new(0.12,0.4,0.12), At = Vector3.new(0,0.51,-0.1), Color = Color3.fromRGB(91,191,54), Tilt = 0 },
		{ Name = "Leaf", Size = Vector3.new(0.42,0.12,0.28), At = Vector3.new(-0.2,0.72,-0.1), Color = Color3.fromRGB(157,229,68), Tilt = -0.4 },
		{ Name = "Leaf", Size = Vector3.new(0.42,0.12,0.28), At = Vector3.new(0.2,0.72,-0.1), Color = Color3.fromRGB(157,229,68), Tilt = 0.4 },
	},
	SeedGolden = {
		{ Name = "Core", Size = Vector3.new(0.66,0.62,0.82), At = Vector3.new(0,0,0), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Back", Size = Vector3.new(0.5,0.48,0.28), At = Vector3.new(0,0,-0.51), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "Tip", Size = Vector3.new(0.48,0.45,0.32), At = Vector3.new(0,-0.02,0.54), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "TipPoint", Size = Vector3.new(0.24,0.24,0.18), At = Vector3.new(0,-0.02,0.78), Color = Color3.fromRGB(255,188,52), Tilt = 0 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(-0.19,0.34,0.08), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(-0.36,0,0.02), Color = Color3.fromRGB(255,231,146), Tilt = -0.18 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(0.19,0.34,0.08), Color = Color3.fromRGB(255,231,146), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(0.36,0,0.02), Color = Color3.fromRGB(255,231,146), Tilt = 0.18 },
		{ Name = "Laurel", Size = Vector3.new(0.14,0.62,0.2), At = Vector3.new(-0.43,0.25,-0.2), Color = Color3.fromRGB(255,231,146), Tilt = 0.4 },
		{ Name = "LaurelTip", Size = Vector3.new(0.26,0.14,0.22), At = Vector3.new(-0.47,0.5,-0.2), Color = Color3.fromRGB(255,188,52), Tilt = 0.4 },
		{ Name = "Laurel", Size = Vector3.new(0.14,0.62,0.2), At = Vector3.new(0.43,0.25,-0.2), Color = Color3.fromRGB(255,231,146), Tilt = -0.4 },
		{ Name = "LaurelTip", Size = Vector3.new(0.26,0.14,0.22), At = Vector3.new(0.47,0.5,-0.2), Color = Color3.fromRGB(255,188,52), Tilt = -0.4 },
		{ Name = "Crest", Size = Vector3.new(0.32,0.32,0.08), At = Vector3.new(0,0.05,-0.7), Color = Color3.fromRGB(255,231,146), Tilt = 0.785398 },
	},
	SeedCrystal = {
		{ Name = "Core", Size = Vector3.new(0.66,0.62,0.82), At = Vector3.new(0,0,0), Color = Color3.fromRGB(57,170,229), Tilt = 0 },
		{ Name = "Back", Size = Vector3.new(0.5,0.48,0.28), At = Vector3.new(0,0,-0.51), Color = Color3.fromRGB(57,170,229), Tilt = 0 },
		{ Name = "Tip", Size = Vector3.new(0.48,0.45,0.32), At = Vector3.new(0,-0.02,0.54), Color = Color3.fromRGB(57,170,229), Tilt = 0 },
		{ Name = "TipPoint", Size = Vector3.new(0.24,0.24,0.18), At = Vector3.new(0,-0.02,0.78), Color = Color3.fromRGB(57,170,229), Tilt = 0 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(-0.19,0.34,0.08), Color = Color3.fromRGB(128,231,245), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(-0.36,0,0.02), Color = Color3.fromRGB(128,231,245), Tilt = -0.18 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(0.19,0.34,0.08), Color = Color3.fromRGB(128,231,245), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(0.36,0,0.02), Color = Color3.fromRGB(128,231,245), Tilt = 0.18 },
		{ Name = "Facet", Size = Vector3.new(0.18,0.45,0.19), At = Vector3.new(-0.34,0.42,-0.1), Color = Color3.fromRGB(128,231,245), Tilt = 0.36 },
		{ Name = "Facet", Size = Vector3.new(0.18,0.45,0.19), At = Vector3.new(-0.17,0.42,0.12), Color = Color3.fromRGB(128,231,245), Tilt = 0.18 },
		{ Name = "Facet", Size = Vector3.new(0.18,0.7,0.19), At = Vector3.new(0.0,0.42,-0.1), Color = Color3.fromRGB(128,231,245), Tilt = -0.0 },
		{ Name = "Facet", Size = Vector3.new(0.18,0.45,0.19), At = Vector3.new(0.17,0.42,0.12), Color = Color3.fromRGB(128,231,245), Tilt = -0.18 },
		{ Name = "Facet", Size = Vector3.new(0.18,0.45,0.19), At = Vector3.new(0.34,0.42,-0.1), Color = Color3.fromRGB(128,231,245), Tilt = -0.36 },
	},
	SeedCosmic = {
		{ Name = "Core", Size = Vector3.new(0.66,0.62,0.82), At = Vector3.new(0,0,0), Color = Color3.fromRGB(99,59,173), Tilt = 0 },
		{ Name = "Back", Size = Vector3.new(0.5,0.48,0.28), At = Vector3.new(0,0,-0.51), Color = Color3.fromRGB(99,59,173), Tilt = 0 },
		{ Name = "Tip", Size = Vector3.new(0.48,0.45,0.32), At = Vector3.new(0,-0.02,0.54), Color = Color3.fromRGB(99,59,173), Tilt = 0 },
		{ Name = "TipPoint", Size = Vector3.new(0.24,0.24,0.18), At = Vector3.new(0,-0.02,0.78), Color = Color3.fromRGB(99,59,173), Tilt = 0 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(-0.19,0.34,0.08), Color = Color3.fromRGB(242,137,235), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(-0.36,0,0.02), Color = Color3.fromRGB(242,137,235), Tilt = -0.18 },
		{ Name = "ShellSeam", Size = Vector3.new(0.07,0.06,1.18), At = Vector3.new(0.19,0.34,0.08), Color = Color3.fromRGB(242,137,235), Tilt = 0 },
		{ Name = "SideFacet", Size = Vector3.new(0.1,0.36,0.7), At = Vector3.new(0.36,0,0.02), Color = Color3.fromRGB(242,137,235), Tilt = 0.18 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(0.69,0.0,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = -1.570796 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(0.59756,0.345,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = -1.047198 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(0.345,0.59756,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = -0.523599 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(0.0,0.69,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 0.0 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(-0.345,0.59756,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 0.523599 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(-0.59756,0.345,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 1.047198 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(-0.69,0.0,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 1.570796 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(-0.59756,-0.345,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 2.094395 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(-0.345,-0.59756,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 2.617994 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(-0.0,-0.69,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 3.141593 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(0.345,-0.59756,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 3.665191 },
		{ Name = "Orbit", Size = Vector3.new(0.18,0.32,0.12), At = Vector3.new(0.59756,-0.345,-0.03), Color = Color3.fromRGB(242,137,235), Tilt = 4.18879 },
		{ Name = "StarPoint", Size = Vector3.new(0.17,0.55,0.15), At = Vector3.new(-0.53,0.43,0.32), Color = Color3.fromRGB(255,231,146), Tilt = -0.65 },
		{ Name = "StarPoint", Size = Vector3.new(0.17,0.55,0.15), At = Vector3.new(0.53,0.43,0.32), Color = Color3.fromRGB(255,231,146), Tilt = 0.65 },
		{ Name = "StarCrest", Size = Vector3.new(0.27,0.27,0.12), At = Vector3.new(0,0.02,-0.71), Color = Color3.fromRGB(255,188,52), Tilt = 0.785398 },
	},
	PlantFinish = {
		{ Name = "RootToe", Size = Vector3.new(0.44,0.22,0.46), At = Vector3.new(-0.5,0.12,-0.53), Color = Color3.fromRGB(139,91,48), Tilt = 0 },
		{ Name = "LeafVein", Size = Vector3.new(0.85,0.07,0.08), At = Vector3.new(-1.13,1.69,-0.35), Color = Color3.fromRGB(157,229,68), Tilt = -0.45 },
		{ Name = "Brow", Size = Vector3.new(0.47,0.11,0.13), At = Vector3.new(-0.48,3.91,-0.84), Color = Color3.fromRGB(44,49,58), Tilt = 0.14 },
		{ Name = "RootToe", Size = Vector3.new(0.44,0.22,0.46), At = Vector3.new(0.5,0.12,-0.53), Color = Color3.fromRGB(139,91,48), Tilt = 0 },
		{ Name = "LeafVein", Size = Vector3.new(0.85,0.07,0.08), At = Vector3.new(1.13,1.69,-0.35), Color = Color3.fromRGB(157,229,68), Tilt = 0.45 },
		{ Name = "Brow", Size = Vector3.new(0.47,0.11,0.13), At = Vector3.new(0.48,3.91,-0.84), Color = Color3.fromRGB(44,49,58), Tilt = -0.14 },
		{ Name = "SmileTip", Size = Vector3.new(0.11,0.18,0.1), At = Vector3.new(-0.25,3.01,-0.84), Color = Color3.fromRGB(44,49,58), Tilt = -0.3 },
		{ Name = "SmileTip", Size = Vector3.new(0.11,0.18,0.1), At = Vector3.new(0.25,3.01,-0.84), Color = Color3.fromRGB(44,49,58), Tilt = 0.3 },
	},
 },
 PanelStroke = 4, PanelRadius = 12, HeaderRadius = 8,
 CardShade = 0.16, CardPreviewRadius = 8,
 HoverScale = 1.035, PressScale = 0.94, PressSeconds = 0.09,
 StoreIcon = 82, StoreTextInset = 110, StorePreviewTop = 10,
 LeafRoot = 0.22, RootStride = 0.16, RootLift = 0.09,
 FaceOutline = Color3.fromRGB(44,49,58),
 OrbitSpeed = 1.8,
 FlightSpin = { 7, 6, 5, 4, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3 }, -- S17: one per seed
 SeedFx = {
  Segments = {0,0,7,10,14,15,15,16,16,17,17,18,18,20,20}, Orbit = {0,0,3,4,6,6,6,6,7,7,7,8,8,8,9}, -- S17: one per seed
  Palette = {Color3.fromRGB(235,204,134),Color3.fromRGB(160,241,87),Color3.fromRGB(255,215,90),Color3.fromRGB(143,237,255),Color3.fromRGB(229,151,255),
   Color3.fromRGB(255,150,80),Color3.fromRGB(200,240,255),Color3.fromRGB(255,190,90),Color3.fromRGB(190,240,245),Color3.fromRGB(255,170,220),
   Color3.fromRGB(200,170,255),Color3.fromRGB(255,240,120),Color3.fromRGB(225,225,250),Color3.fromRGB(255,190,235),Color3.fromRGB(255,235,140)},
  Width = 0.14, TailLength = 1.5, TailSpacing = 0.018, Fade = 0.38,
  Radius = 0.9, OrbitSize = 0.12, Speed = 3.4, Lift = 0.28,
  MaxVisibleDistance = 220,
 },
 Reveal = { Rays = 18, Radius = 5.5, Height = 4.8, Speed = 0.5,
  ShardWidth = 0.15, ShardHeight = 1.1, Fade = 0.5, BurstSeconds = 0.65 },
 Map = { TreeScale = 1.45, SeedScale = 1.3, FlowerScale = 1.1,
  TreeInset = 12, TreeBack = 16, SeedInset = 8, SeedZ = -20,
  FlowersInset = 9, FlowersBack = 9, ValleySpacing = 180,
  ValleyOffset = 8, ValleyScale = 1.2, CanopyWidth = 0.9,
 },
}
-- Same visual language as the approved shop images, shared across menus.
Config.Colors.TextOutline = Color3.fromRGB(44,49,58)
-- S10 feel fix: TFFA's menu look. Dark charcoal panels (no white/cream), a
-- magenta header, white outlined words, lighter tiles for rows/cards, no studs.
Config.UI.HeaderA = Color3.fromRGB(214,60,200)
Config.UI.HeaderB = Color3.fromRGB(150,70,230)
Config.UI.Panel = Color3.fromRGB(40,42,54)
Config.UI.Row = Color3.fromRGB(62,65,82)
Config.UI.Ink = Color3.fromRGB(24,25,32) -- outlines and button shading
Config.UI.Text = Color3.fromRGB(255,255,255) -- words on panels
Config.UI.Paper = Color3.fromRGB(62,65,82)
Config.UI.Muted = Color3.fromRGB(150,154,175)
Config.UI.Close = Color3.fromRGB(239,70,70)
Config.UI.Green = Color3.fromRGB(110,210,60)
Config.UI.StudTransparency = 1
Config.StoreArt.Color = Color3.fromRGB(214,60,200)
-- S10: the left menu buttons are small square tiles with an icon (rows 1-4)
Config.ProgressArt.NavWidth = 62
Config.ProgressArt.NavHeight = 62
Config.ProgressArt.NavGap = 7
Config.ProgressArt.NavTop = 64 -- pixels from the top (under Roblox's own buttons)
Config.ProgressArt.NavIcons = { "SEEDS", "INDEX", "PLANTS", "STORE" } -- the words on the four tiles
Config.PopupArt.SoundWidth = 62
Config.PopupArt.SoundHeight = 36
Config.PopupArt.SoundY = 0
Config.PopupArt.SoundOffset = 64 + 4 * (62 + 7)
Config.StoreArt.RowHeight = 236
Config.GardenArt.BobHeight = 0.07
Config.GardenArt.WalkHop = 0.12
Config.GardenArt.IdleLeaf = 0.22
Config.GardenArt.Sway = 0.035
Config.RevealArt.RingRadius = 3.8
Config.RevealArt.RingLife = 0.75
Config.RevealArt.OrbitSize = 0.3
Config.RevealArt.NamePop = 1.22
Config.RevealArt.SettleSeconds = 0.38

Config.VisualFinish.RewardPulse = 1.12
Config.VisualFinish.RewardPulseSeconds = 0.16
Config.VisualFinish.XpScale = 1.2
Config.VisualFinish.PreviewFov = 38
Config.VisualFinish.PreviewTurn = 0.38
Config.VisualFinish.PreviewBob = 0.06

-- S10 cleaner silhouette: less compressed knees, a longer overhead arc,
-- asymmetric follow-through. Poses are degrees; release timing is unchanged.
Config.Launch.Slash.Poses = {
 [3] = {Root={oy=-0.58}, RHip={x=54}, RKnee={x=-96}, RAnkle={x=42}, LHip={x=54}, LKnee={x=-96}, LAnkle={x=42}},
 [4] = {Root={oy=-0.72}, RShoulder={x=-28,z=56}, LShoulder={x=88,z=-18}, RHip={x=60}, RKnee={x=-108}, LHip={x=60}, LKnee={x=-108}},
 [5] = {Root={oy=-0.82}, RShoulder={x=-38,z=64}, RHip={x=66}, RKnee={x=-118}, LHip={x=66}, LKnee={x=-118}},
 [6] = {RShoulder={x=174,z=12}, RElbow={x=108}, Waist={x=-8,y=-36}},
 [7] = {RShoulder={x=168,z=-10}, LShoulder={x=-42,z=-35}, Waist={x=-24,y=32}},
 [8] = {Root={y=386,oy=-0.32,oz=-0.72},RShoulder={x=82,z=-48},LShoulder={x=-48,z=-24}},
}

Config.VisualFinish.StorePreviewTop = 52
Config.VisualFinish.GardenAura = {Count=3,Size=0.16,Speed=0.9,Radius=1.7,Height=2.3,Bob=0.25,Transparency=0.2}

----------------------------------------------------------------------
-- S12 FIGMA UI (2026-11-16). Every menu colour and size from the Figma file
-- "Throw Seeds UI". Change a colour here and every menu follows.
----------------------------------------------------------------------
local rgb = Color3.fromRGB
Config.UI.Panel = rgb(38,40,54)      -- panel background (dark charcoal)
Config.UI.Row = rgb(53,56,73)        -- cards and rows inside panels
Config.UI.Well = rgb(30,32,43)       -- empty / unknown slots
Config.UI.Card = rgb(58,62,82)       -- seed card top colour (fades to Row)
Config.UI.Ink = rgb(20,21,28)        -- every outline
Config.UI.Paper = rgb(53,56,73)
Config.UI.Muted = rgb(163,168,195)   -- quiet words
Config.UI.HeaderA = rgb(227,58,203)  -- header left (magenta)
Config.UI.HeaderB = rgb(138,69,232)  -- header right (purple)
Config.UI.Green = rgb(91,214,42)     -- buy / good
Config.UI.Red = rgb(238,59,69)       -- can't afford / sell / stop
Config.UI.Close = rgb(238,59,69)     -- red X
Config.UI.Blue = rgb(47,180,255)     -- equip
Config.UI.Grey = rgb(75,79,102)      -- equipped / owned
Config.UI.Gold = rgb(255,194,51)
Config.UI.Magenta = rgb(217,69,224)
Config.UI.Orange = rgb(255,154,46)
Config.UI.StatMoney = rgb(124,240,74) -- money number, bottom left
Config.UI.StatPower = rgb(79,211,255) -- throw power number, bottom left
Config.UI.ButtonRadius = 12
Config.UI.ButtonDepth = 6            -- height of the darker bottom edge
Config.UI.ButtonShade = 0.42         -- how much darker that edge is
Config.UI.ButtonStroke = 3.5
Config.UI.GlossTransparency = 0.74   -- the shiny strip on top of buttons
Config.UI.CloseSize = 52
Config.Colors.TextOutline = rgb(20,21,28)
Config.VisualFinish.PanelStroke = 5
Config.VisualFinish.PanelRadius = 20
Config.VisualFinish.HeaderRadius = 18

-- The four menu tiles: two on the left edge, two on the right (like TFFA).
Config.ProgressArt.NavWidth = 72
Config.ProgressArt.NavHeight = 78
Config.ProgressArt.NavGap = 10
Config.ProgressArt.NavTop = 150         -- pixels from the top on tall screens (clear of popup messages)
Config.ProgressArt.NavShortTop = 78     -- pixels from the top on short (landscape phone) screens
Config.ProgressArt.NavMargin = 16       -- pixels from the screen edge
Config.ProgressArt.NavShortScale = 0.82 -- smaller tiles on short phone screens
-- Phone layout fix (2026-11-18): on short screens the tiles shrink further if
-- they would reach the money/zone lines, but never below NavMinScale (thumb size).
Config.ProgressArt.NavMinScale = 0.62 -- 72 x 0.62 = 44 px, the smallest easy thumb tap
Config.ProgressArt.PhoneStatsHeight = 50 -- money, Throw Power and zone lines at phone size (pixels)
Config.ProgressArt.PhoneStatsGap = 12   -- space between the Index tile and the zone line
Config.ProgressArt.NavNames = { "Seeds", "Index", "Plants", "Store" }
Config.ProgressArt.NavColors = { rgb(91,214,42), rgb(47,180,255), rgb(255,154,46), rgb(217,69,224) }
Config.ProgressArt.NavIcons = nil
-- Sound toggle: a small tile in the top-right corner.
Config.PopupArt.SoundWidth = 72
Config.PopupArt.SoundHeight = 44

-- Quest pill at the top centre.
Config.ProgressArt.QuestTop = 12
Config.ProgressArt.QuestWidth = 330
Config.ProgressArt.QuestHeight = 50

-- Seed Shop cards.
Config.SeedShopArt.ShopBackground = rgb(38,40,54)
Config.SeedShopArt.ShopCard = rgb(53,56,73)
Config.SeedShopArt.ShopOutline = rgb(20,21,28)
Config.SeedShopArt.ShopText = rgb(255,255,255)
Config.SeedShopArt.ShopBuy = rgb(91,214,42)
Config.SeedShopArt.ShopLocked = rgb(238,59,69)
Config.SeedShopArt.ShopOwned = rgb(47,180,255)
Config.SeedShopArt.ShopEquipped = rgb(75,79,102)
Config.SeedShopArt.ShopSelected = rgb(91,214,42)
Config.SeedShopArt.LuckText = rgb(124,240,74)
Config.SeedShopArt.CardWidth = 200
Config.SeedShopArt.CardTitleHeight = 30
Config.SeedShopArt.CardPreviewTop = 48
Config.SeedShopArt.CardPreviewBottom = 120
Config.SeedShopArt.ActionHeight = 56
Config.SeedShopArt.PanelMaxWidth = 760
Config.SeedShopArt.PanelMaxHeight = 400

-- Index cells.
Config.ProgressArt.UnknownCard = rgb(30,32,43)
Config.ProgressArt.Silhouette = rgb(13,14,19)

-- My Plants grid cards.
Config.UI.PlantCardWidth = 176
Config.UI.PlantCardHeight = 296
Config.UI.PlantCardGap = 12

-- Store offer tiles: bright gradients (top colour, bottom colour) per offer.
Config.StoreArt.Gradients = {
 LuckyThrow = { rgb(124,240,74), rgb(31,174,122) },
 SeedPack = { rgb(255,213,74), rgb(255,122,46) },
 ExtraThrow = { rgb(92,200,255), rgb(58,91,234) },
 DoubleMoney = { rgb(240,107,216), rgb(138,69,232) },
 DoubleTraining = { rgb(255,170,80), rgb(230,70,90) },
 ExtraSlots = { rgb(110,230,170), rgb(40,150,200) },
 ServerLuck = { rgb(255,225,90), rgb(70,190,90) },
 WeatherSummon = { rgb(130,200,255), rgb(90,110,230) },
}

----------------------------------------------------------------------
-- S13 STUD UI + JUICE (2026-11-16). Selim: no purple gradients at all, real
-- chunky stud buttons like the GUI references, and effects as clean and
-- exciting as the reference videos.
----------------------------------------------------------------------
-- Studs and chunky blocks (GUI references 2 and 3).
Config.UI.StudTransparency = 0       -- 1 = no studs anywhere
Config.UI.StudStrength = 0.95        -- how clearly the studs show (0 = invisible, 1 = full)
Config.UI.StudSpacing = 24           -- pixels between studs on headers and tiles
Config.UI.ButtonStudSpacing = 20     -- pixels between studs on buttons
Config.UI.StudMax = 60               -- most studs drawn on one surface on devices without picture support
Config.UI.ButtonRadius = 8           -- corner roundness (small = blocky)
Config.UI.ButtonDepth = 8            -- height of the dark lip under every button
Config.UI.ButtonShade = 0.4          -- how much darker that lip is
Config.UI.ButtonStroke = 4           -- ink outline thickness
Config.UI.ButtonTextOutline = 3.5
Config.UI.GlossTransparency = 0.5    -- the lit line along the top of buttons (1 = none)
Config.VisualFinish.PanelRadius = 12
Config.VisualFinish.HeaderRadius = 9
Config.VisualFinish.HoverScale = 1.05
Config.VisualFinish.PressScale = 0.88  -- buttons squash to this when pressed...
Config.VisualFinish.PressSeconds = 0.06
Config.VisualFinish.ReleaseSeconds = 0.3 -- ...and bounce back over this long

-- Flat header colours, one per menu (no gradients).
Config.UI.Header = rgb(47,180,255)        -- any menu without its own colour
Config.UI.HeaderSeeds = rgb(91,214,42)    -- Seed Shop: green
Config.UI.HeaderIndex = rgb(47,180,255)   -- Plant Index: blue
Config.UI.HeaderPlants = rgb(255,154,46)  -- My Plants: orange
Config.UI.HeaderStore = rgb(255,196,40)   -- Store: gold
Config.UI.HeaderA = Config.UI.Header      -- old names, kept flat
Config.UI.HeaderB = Config.UI.Header
Config.UI.Magenta = rgb(255,92,122)       -- (old name) now a warm pink-red, never purple
Config.StoreArt.Color = Config.UI.HeaderStore
Config.ProgressArt.NavRadius = 12
Config.ProgressArt.NavColors = { rgb(91,214,42), rgb(47,180,255), rgb(255,154,46), rgb(255,196,40) }

-- Store tiles: one flat bright colour each, covered in studs.
Config.StoreArt.Tiles = {
 LuckyThrow = rgb(255,154,46), SeedPack = rgb(255,92,122), ExtraThrow = rgb(47,180,255),
 DoubleMoney = rgb(255,196,40), DoubleTraining = rgb(238,59,69), ExtraSlots = rgb(40,200,170),
 ServerLuck = rgb(255,196,40), WeatherSummon = rgb(47,180,255),
}
Config.StoreArt.Gradients = nil

-- Luck colours: white -> yellow -> orange -> hot pink -> red. No purple.
Config.FlightHud.LuckColors = { rgb(255,255,255), rgb(255,230,70), rgb(255,150,40), rgb(255,80,140), rgb(255,56,64) }
Config.LuckArt.Colors = { rgb(255,214,64), rgb(96,236,120), rgb(72,214,255), rgb(255,84,150) }
Config.FlightHud.PlateWidth = 0.46    -- the stud plate behind the luck number (share of the counter box)
Config.FlightHud.PlateDarken = 0.3    -- how much darker the plate is than the luck colour

-- JUICE: the shared effects kit (ReplicatedStorage.Juice).
Config.Juice = {
 RingSeconds = 0.55, RingThickness = 22, RingLift = 0.12, RingBrightness = 2,
 ShockSeconds = 0.4, ShockThickness = 7,
 PillarSeconds = 0.6,
 BoltHeight = 90, BoltWidth = 0.55, BoltSteps = 7, BoltJag = 5, BoltFlicker = 0.07, BoltFade = 0.22,
 CubeMax = 90,          -- most cubes alive at once (phones)
 CubeSeconds = 1.05, CubeGravity = 46, CubeDrag = 1.6,
 SparkleSeconds = 0.75, SparkleSize = 1.3,
 RayCount = 14, RayWidth = 0.09, RaySpin = 26, RayStrength = 0.62,
 StarSeconds = 0.42, StarGrow = 9,
 ConfettiSeconds = 1.9, ConfettiSize = 9, ConfettiMax = 46,
 FloatHeight = 30, FloatSeconds = 0.95, FloatRise = 70,
 Punch = 1.3, PunchSeconds = 0.3,
 FocusSeconds = 0.3, FocusDim = 0.2, FocusContrast = 0.18, FocusFade = 0.25, FocusTint = 0.4,
 ReleaseBright = 0.22, ReleaseColor = 0.35, ReleaseSeconds = 0.7,
}

-- The reveal, like the reference videos:
--   charge: the odds count up over the seed; one lightning strike (ring, light
--     pillar, flash, shake) per luck level, each in a new colour, world dimming
--   silhouette: the plant grows as a black shape with a white outline
--   payoff: a white star flash, then the real plant with spinning rays, a ring,
--     flying cubes and glints; confetti for the luckiest
Config.RevealJuice = {
 OddsY = 0.11, OddsHeight = 0.075, OddsMin = 30, OddsMax = 64, -- the "1 IN 45" counter (screen shares / pixels)
 OddsEase = 2.2,          -- bigger = the count crawls first and races at the end
 StrikeShake = 0.12, StrikeShakePer = 0.07, -- camera shake per strike, growing each level
 StrikeFlash = 0.35,      -- how strong each strike's colour flash is (0 = none)
 StrikeRing = 16, StrikePillar = 2.4,
 FocusPer = 0.3,          -- how much the world dims per luck level (4 levels = 1.2, capped at 1)
 PulseSeconds = 0.42,     -- between strikes a small ring keeps pulsing this often
 Silhouette = rgb(8,9,14), SilhouetteOutline = rgb(255,255,255),
 StarStrength = { [0] = 0.3, [1] = 0.45, [2] = 0.6, [3] = 0.75, [4] = 0.9, [5] = 1 }, -- white flash with the star
 Cubes = { [0] = 12, [1] = 18, [2] = 26, [3] = 34, [4] = 44, [5] = 56 },
 Glints = { [0] = 12, [1] = 18, [2] = 26, [3] = 34, [4] = 44, [5] = 56 },
 Confetti = { [0] = 0, [1] = 0, [2] = 18, [3] = 30, [4] = 46, [5] = 70 },
 RaySize = 3.2,           -- the sunburst is this many times the plant's height
 RayStrength = { [0] = 0.45, [1] = 0.6, [2] = 0.75, [3] = 0.9, [4] = 1, [5] = 1 },
 PayoffRing = 9,
}

-- Throw, flight and landing.
Config.ThrowJuice = {
 ReleaseShock = 9, ReleaseGlints = 14, ReleaseCubes = 8,      -- the pop at your hand when the seed leaves
 PerfectColor = rgb(124,240,74), GoodColor = rgb(255,230,70),
 ZoneShock = 16, ZoneFlash = 0.22,                             -- flying into a new zone
 LandRing = 13, LandCubes = 16, LandGlints = 12, LandShake = 0.35,
 BounceRing = 6, BounceCubes = 5,
}

-- Small moments everywhere else.
Config.MomentJuice = {
 PlaceSize = 1.6,        -- planting in your garden
 SellCubes = 14,         -- selling a plant
 BuyConfetti = 14,       -- buying a seed / trainer / store item
 MoneyPunch = 1.25,      -- the money number bumps when it goes up
 MoneyFloatMin = 1,      -- show "+$" popups for gains of at least this much
 TrainHitCubes = 6, TrainHitShock = 4,
 LevelUpRing = 14, LevelUpPillar = 30, LevelUpConfetti = 26,
}

-- Flight speed lines: more of them, longer and clearer.
Config.FlightArt.SpeedStreaks = 22
Config.FlightArt.StreakLength = 0.2
Config.FlightArt.StreakWidth = 4
Config.FlightArt.StreakTransparency = 0.3

-- The luck words and odds sit higher at the payoff so they never cover the plant.
Config.LuckArt.Y = 0.05
Config.LuckArt.SafeTop = 56

-- Character emotes (cheer, plant, fist pump). Speed 1 = normal, 2 = twice as fast.
-- Set a line to 0 to switch that emote off.
Config.Emotes = {
	RevealCheerSpeed = 1, -- celebrate when the reveal camera returns to the player
	TrainingCheerSpeed = 1, -- pause the cosmetic trainer toss for the level-up cheer
	TrainingCheerMilestonesOnly = true, -- S22: cheer only on milestone levels (every Training.MilestoneEvery); false = every level-up (S14)
	PlantNearDistance = 14, -- only animate placement close to the local character
	DeliveryWaitSeconds = 2, -- allow the server's held model to arrive before cheering
	PlantSpeed = 1, -- dip and push down when you place a plant
	SellPumpSpeed = 1.1, -- fist pump when you sell
	BuyPumpSpeed = 1.1, -- fist pump when you buy a seed
}

-- Reference typography and TFFA flight presentation (visuals only).
Config.UI.TextFont = "GothamBlack"
Config.UI.TextMaxSize = 42
Config.UI.TextMinSize = 10
Config.UI.TextOutline = 3
Config.FlightHud.PlateWidth = 1.05
Config.FlightHud.PlateTransparency = 0.72
Config.FlightHud.PlateRadius = 20
Config.FlightHud.PlateColor = rgb(204,230,244)
Config.FlightHud.LatePlateColor = rgb(215,64,57)
Config.FlightHud.LateTextColor = rgb(123,244,81)
Config.FlightHud.LateLuck = 40 -- S21: was 10 (LUCK grows much bigger now)
Config.FlightHud.SpikeCount = 5
Config.FlightHud.SpikeSize = 0.18
Config.FlightHud.WholePop = 1.08
Config.FlightHud.ZonePop = 1.12
Config.FlightHud.ZoneLuckPop = 1.16
Config.FlightHud.PillWidth = 1.8
Config.FlightHud.PillTransparency = 0.62
Config.FlightHud.LuckColors = {rgb(250,250,248),rgb(255,224,95),rgb(255,131,183),rgb(175,236,99),rgb(123,244,81)}

-- S15: flight closer to TFFA. Small luck number, a short zone strip with soft
-- ends, a thin trail, and a camera that sits above and looks down at the seed.
Config.FlightHud.Width = 0.34 -- share of the screen (was 0.5: the number was huge)
Config.FlightHud.Height = 0.16
Config.FlightHud.PillWidth = 1.15 -- the zone strip, as a share of the counter box
Config.FlightHud.PillFade = 0.28 -- how much of each end of the strip fades out
Config.FlightHud.PlateTransparency = 0.8
Config.FlightArt.ChaseBack = 12 -- studs behind the seed
Config.FlightArt.ChaseUp = 7 -- studs above the seed
Config.FlightArt.ChaseLook = 6 -- the camera aims this far ahead of the seed...
Config.FlightArt.ChaseLookDown = 3 -- ...and this far below it (bigger = looks down more)
Config.FlightArt.SpeedStreaks = 8
Config.FlightArt.StreakTransparency = 0.5
Config.ThrowJuice.ZoneFlash = 0.08 -- whole-screen flash when the seed crosses a zone line
Config.Launch.SeedTrailWidth = 0.08 -- the white streak behind the seed (share of the seed size, each side)
Config.Map.PedestalLabelDistance = 70 -- seed shop price and name only show from this close (studs; was 150 / 90)
Config.Map.TrainerLabelDistance = 55 -- trainer "+1 XP / rep" labels only show from this close (was 90)
Config.Launch.SeedTrailSeconds = 0.14 -- how long the streak is (seconds of flight it trails)

----------------------------------------------------------------------
-- S16: DOPAMINE PASS (presentation only; the server still decides everything).
-- Textures were generated by tools/s16_make_textures.py and uploaded to Roblox.
----------------------------------------------------------------------
-- S22: THE LIVING HUB (HubLife.client). Drawn and moved on each phone only, so it
-- costs the server nothing. Positions are world studs (the hub floor is Y 20, the
-- back cliff's face is Z -260 and its top Y 92, the side terraces start at X +-104).
-- S22: GARDEN SHOW (PenClient, GardenShow.client; drawn on each phone only).
Config.GardenShow = {
	PedestalFromStep = 9, -- plants at this TIER step or higher (Config.PlantTiers; 9 = a 7-plant zone's 3 rarest, a 15-plant zone's 6 rarest) roam on a little pedestal. 2026-11-18: was rarity step 4
	PedestalColor = Color3.fromRGB(255, 205, 70), PedestalHeight = 0.6,
	LookAtArrival = 3, -- seconds the other plants turn to look at one you just planted
	LookAtArrivalDistance = 40,
	PopSizeMin = 0.8, PopSizeMax = 1.7, -- "+$" pops over plants: the richest plant's pop is biggest
	-- your best plant on a pedestal outside your gate, for visitors (Across = studs along the
	-- fence from the gate, Out = studs out from the fence toward the walkway)
	Showcase = { Across = 6, Out = 2.8, PlantSize = 0.75, StandHeight = 2.2, Stone = Color3.fromRGB(205, 200, 190), Trim = Color3.fromRGB(255, 205, 70) },
	-- flowers along the inside of the fence, in your best zone's colours
	BorderFlowers = true, FlowerGap = 5, FlowerInset = 1.6,
	FlowerDefault = { Color3.fromRGB(255, 220, 70), Color3.fromRGB(255, 140, 190) },
}

-- S22: winners' podium under the LONGEST THROW board. The top 3 stand on it as
-- gold, silver and bronze statues of their own avatars (updated with the board).
Config.Podium = {
	Enabled = true,
	Board = "BiggestHit", -- which leaderboard's top 3 (Id from Config.Leaderboards)
	Center = Vector3.new(-40, 20, -249), -- middle of the podium, on the ground
	StepWidth = 6, StepDepth = 6,
	StepHeights = { 3.2, 2.2, 1.4 }, -- 1st (middle), 2nd (left as you look at it), 3rd (right)
	StepColor = Color3.fromRGB(245, 245, 240), StepTrim = Color3.fromRGB(60, 170, 255),
	Metals = { Color3.fromRGB(255, 200, 50), Color3.fromRGB(210, 220, 235), Color3.fromRGB(215, 135, 70) },
	StatueScale = 1.25, -- avatar size on the podium
	StatueShine = 0.18, -- a little reflectance, not glow
}

Config.HubLife = {
	Enabled = true,
	Distance = 420, -- only animate while the camera is this close to the hub
	Windmills = {
		{ X = -122, Z = -72 }, { X = 122, Z = -150 }, { X = -122, Z = -212 },
	},
	WindmillHeight = 20, WindmillBlade = 10, WindmillTurn = 0.7, -- studs, studs, turns a second... (radians/s x 2pi)
	WindmillBody = Color3.fromRGB(250, 240, 220), WindmillRoof = Color3.fromRGB(230, 80, 70),
	WindmillSail = Color3.fromRGB(255, 255, 255), WindmillWood = Color3.fromRGB(170, 110, 60),
	Waterfalls = { { X = -96 }, { X = 96 } }, -- on the back cliff face
	WaterfallFace = -260, WaterfallTop = 92, WaterfallWidth = 12,
	WaterfallFoam = 16, WaterfallSpeed = 26, -- falling white blocks per waterfall; studs per second
	Water = Color3.fromRGB(90, 190, 255), WaterLight = Color3.fromRGB(170, 230, 255),
	PoolSize = Vector3.new(24, 1, 14),
	Butterflies = 14, ButterflyArea = { -95, 95, -250, -24 }, -- X from, X to, Z from, Z to
	ButterflyColors = { Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 220, 80), Color3.fromRGB(130, 210, 255), Color3.fromRGB(255, 255, 255) },
	Birds = 7, BirdCenter = Vector3.new(0, 0, -130), BirdHeight = { 75, 110 }, BirdRadius = { 90, 170 },
	FlowerBob = 0.35, -- studs the hub flower beds' blooms bob
	Chevrons = { Count = 4, X = 0, StartZ = -13, Gap = 5.5, Size = 3.2, Seconds = 1.1 },
	ChevronColor = Color3.fromRGB(255, 255, 255), ChevronLit = Color3.fromRGB(255, 220, 60),
	-- the seed monument beside the throw spot: a golden statue of the commonest plant of
	-- your best zone, slowly turning on a stone pedestal (changes as you reach new zones)
	Monument = { X = 32, Z = -15, PlantSize = 2.6, Turn = 0.35, Gold = Color3.fromRGB(255, 205, 70), Stone = Color3.fromRGB(205, 200, 190) },
	-- first join: the camera swoops from over the valley down to you (tap to skip)
	Swoop = { Enabled = true, Seconds = 3, From = Vector3.new(0, 150, 260), Over = Vector3.new(0, 70, 10), SkipAfter = 0.3 },
}

Config.Tex = {
	RainStreak = "rbxassetid://123438531998824",
	Ripple = "rbxassetid://131941222606624",
	Dot = "rbxassetid://136297328247743",
	Sunburst = "rbxassetid://124557408469794",
	SpeedLines = "rbxassetid://110786085143220",
	Glint = "rbxassetid://134751538678908", -- our own four-point glint (tools/s16_make_textures.py)
	Square = "rbxassetid://93215133108957",
	Cloud = "rbxassetid://91791751834272",
}

-- Weather look. Rain is now real particles that follow the camera every frame,
-- so it falls smoothly (the old rain was 36 sticks moved 10 times a second).
-- Rates are particles per second; LowRate is used on phones / low graphics.
Config.WeatherFx = {
	RainRate = 1300, RainLowRate = 550, -- far curtain of rain
	NearRate = 340, NearLowRate = 150, -- big close streaks right around the camera
	RainBox = 90, NearBox = 26, -- width of the box rain falls from (studs)
	-- how far ahead of the camera each box sits. The near edge of each box stays a few
	-- studs in front of the lens, so no drop falls right past it (those drew as big glass bars)
	RainAhead = 52, NearAhead = 21,
	RainHeight = 42, -- how far above the camera the rain starts
	RainSpeed = 95, -- fall speed (studs/s)
	RainSize = 0.36, NearSize = 0.24, -- streak size
	RainLength = 2, -- streak stretch (bigger = longer and thinner, max 3)
	RainColor = Color3.fromRGB(175, 210, 245), -- a little blue so it shows against the bright sky
	RainTransparency = 0.2, NearTransparency = 0.3,
	Wind = Vector3.new(6, 0, 3), -- slight slant
	SplashRate = 160, SplashLowRate = 70, SplashBox = 70, -- little drops bouncing off the ground
	RippleRate = 110, RippleLowRate = 45, RippleSize = 1.1, -- rings on the ground
	GroundRefresh = 0.25, -- how often the ground height under the camera is re-measured
	CloudCover = 0.62, CloudDensity = 0.38, -- Roblox's sky clouds while it rains
	CloudColor = Color3.fromRGB(226, 232, 242),
	StormCloudColor = Color3.fromRGB(196, 204, 222),
	BoltEveryMin = 2.5, BoltEveryMax = 5.5, -- thunderstorm: seconds between lightning strikes
	BoltDistance = 60, -- strikes land this far around you
	BoltFlash = 0.18,
	-- Meteor Shower: shooting stars (a glowing block head plus a tapering trail) cross the
	-- sky left to right in front of you and burn out up high
	MeteorRate = 2.5, -- shooting stars per second
	MeteorColor = Color3.fromRGB(255, 200, 60), MeteorTrail = Color3.fromRGB(255, 110, 180),
	MeteorAhead = 110, -- how far in front of you they fly (studs)
	MeteorHeight = 70, -- how high above you they start
	MeteorSpan = 110, -- how far sideways each one travels
	MeteorDrop = 45, -- how far it dips while crossing
	MeteorSize = 3.5, -- head size; the trail starts this wide
	MeteorLife = 1.3, -- seconds to cross
	MeteorTrailSeconds = 0.45, -- trail length in seconds
	MeteorGlow = 0.35, -- 0..1; low keeps the gold visible in bright daylight
	Rainbow = true, RainbowSeconds = 25, -- a blocky rainbow appears in the sky when rain stops
	RainbowRadius = 190, RainbowBand = 7, RainbowBlocks = 34, RainbowDistance = 260, RainbowDrop = 30,
	RainbowColors = {
		Color3.fromRGB(255, 82, 82), Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 226, 70),
		Color3.fromRGB(110, 220, 90), Color3.fromRGB(70, 170, 255), Color3.fromRGB(150, 110, 255),
	},
	-- S24 Bloom Festival: a petal storm. Blocky petals tumble down and drift sideways
	-- round the camera. PetalRate is per second (PetalLowRate on phones).
	PetalRate = 260, PetalLowRate = 110, PetalBox = 80, PetalAhead = 30, PetalHeight = 34,
	PetalSpeed = 9, PetalSize = 0.42, PetalWind = Vector3.new(7, -1, 2), PetalSpin = 220,
	PetalColors = { Color3.fromRGB(255, 150, 195), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 205, 110), Color3.fromRGB(255, 185, 160) },
	FlowerPopRate = 30, FlowerPopLowRate = 12, -- little flowers popping up from the ground round you
	-- S24 Candy Rain: sugar sprinkles fall like rain and bounce on the ground
	-- (tuned live 2026-11-18: at 520 / 0.22 / 46 studs a second they barely showed from the normal camera)
	SprinkleRate = 650, SprinkleLowRate = 280, SprinkleBox = 70, SprinkleAhead = 26, SprinkleHeight = 38,
	SprinkleSpeed = 30, SprinkleSize = 0.34, SprinkleLength = 2.2,
	SprinkleDrop = 74, -- how far a sprinkle falls before it vanishes (studs), so they reach the ground you look at
	SprinkleColors = { Color3.fromRGB(255, 90, 150), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 225, 70), Color3.fromRGB(120, 230, 120), Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 255, 255) },
	CandyCloudCover = 0.45, CandyCloudDensity = 0.3, CandyCloudColor = Color3.fromRGB(255, 236, 242),
	-- S24 Aurora Day: ribbons of pastel light wave across the blue sky ahead of you
	-- The ribbons sit RibbonDistance ahead, raised to follow the camera's tilt: RibbonViewY of the way from
	-- the middle of the view to its top, but never lower than RibbonMinAngle (degrees above level) or higher
	-- than RibbonMaxAngle. (Live 2026-11-18: 330 studs away and 150 up they sat above the view or behind
	-- the valley walls and faded into the haze; 120 studs away they hang in front of the hills.)
	Ribbons = 5, RibbonDistance = 120, RibbonSpread = 30, RibbonSpan = 420, RibbonWidth = 46, -- RibbonSpread = top to bottom ribbon (studs)
	RibbonViewY = 0.7, RibbonMinAngle = 6, RibbonMaxAngle = 40,
	RibbonWave = 70, RibbonWaveRate = 0.35, RibbonScroll = 0.25, RibbonTransparency = 0.1, RibbonGlow = 0, -- (0.35 see-through and glow washed them out)
	RibbonColors = { Color3.fromRGB(110, 240, 190), Color3.fromRGB(120, 210, 255), Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 170, 210) }, -- each ribbon fades between neighbours (and last to first): blue never meets pink
	RibbonTexture = "", -- plain colour. The S24 curtain texture (rbxassetid://123175645832079, tools/s24_textures.py) made them too faint live
	AuroraSparkRate = 40, AuroraSparkLowRate = 16,
	-- S24 Golden Hour: everything goes gold; warm sun rays and golden motes float up round you
	MoteRate = 70, MoteLowRate = 30, MoteBox = 60, MoteSize = 0.35, MoteColor = Color3.fromRGB(255, 215, 100),
	GoldSunRays = 0.12, GoldSunSpread = 0.6, -- SunRaysEffect during the event (back to normal after)
}

-- The dopamine layer (ReplicatedStorage/Hype). Sizes are screen pixels unless noted.
-- S23: the HUD. A zone strip above Throw Power ("🌋 Zone 6/20" and a bar to the
-- next zone), money that always rolls to its new value, and income that counts up.
Config.HudArt = {
	-- "🌻 Zone 1/20" above Throw Power. 36 tall so it stays readable (11pt+) on small
	-- phones, where the whole stats block is drawn at half size
	ZoneWidth = 260, ZoneHeight = 36, ZoneGap = 6,
	MoneyRollRate = 7, -- how fast money rolls to its new value (higher = quicker)
	SpendColor = Color3.fromRGB(255, 90, 80), -- "-$500" when you spend
	IncomeCountSeconds = 0.6, -- income counts up to a new value this fast
	IncomeUpPunch = 1.3, -- the income line pops this big when it goes up
	-- the Welcome back card: the house panel (green stud header, red X), the money
	-- counts up from $0, and COLLECT sends coins flying into your money counter
	OfflineCountSeconds = 1.2, OfflineCoins = 14,
	WelcomeWidth = 420, WelcomeHeight = 330, WelcomeHeader = 64,
	CollectText = "COLLECT",
}

-- S23: the training level bar under STOP, like TFFA's: dark track, blue fill,
-- "Level 4" on the left and "12/30" on the right
Config.TrainingBar = {
	Height = 46, Gap = 10, -- bar height, and space between STOP and the bar
	Track = Color3.fromRGB(28, 64, 40), -- dark green track
	Fill = Color3.fromRGB(40, 140, 255), FillTop = Color3.fromRGB(110, 190, 255), -- blue, lighter at the top
	FillSeconds = 0.25, -- the fill slides this fast
	TextOutline = 3,
	WidthScale = 0.62, MinWidth = 300, MaxWidth = 620, -- share of the screen width, with limits
	-- labels stacked above STOP (pixels above its top edge), so they never sit on each other:
	-- the 2x XP timer just above STOP, "Jump to exit" above that, THROW POWER count on top
	BoostAbove = 36, ExitHintAbove = 70, PowerAbove = 120,
}

Config.Hype = {
	-- squares bursting out of a point on screen (reveals, buys, level ups)
	BurstSpeed = 700, BurstLift = 260, BurstGravity = 1500, BurstDrag = 1.2,
	BurstSize = 22, BurstSeconds = 1.3, BurstMax = 60,
	RevealBurst = { 22, 30, 40, 50, 60, 72 }, -- squares per reveal, by luck level 0..5 (S21: 5 = Secret)
	-- candy colours mixed into every burst so even a plain plant's pop is colourful
	Candy = { Color3.fromRGB(255, 221, 62), Color3.fromRGB(124, 240, 74), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 120, 170), Color3.fromRGB(255, 160, 60) },
	-- TFFA radial speed lines at the screen edge
	SpeedLineCount = 56, SpeedLineWidth = 4, SpeedLineInner = 0.5, -- inner = how far in from the edge lines reach (0..1)
	SpeedLinesStrength = 0.85, SpeedLinesFlicker = 14,
	RevealLines = { 0.45, 0.6, 0.75, 0.9, 1, 1 }, -- reveal speed-line strength, by luck level 0..5
	FlightLinesFrom = 1.2, FlightLinesFull = 40, -- S21: was 8; -- flight: lines start at this luck, full strength at this luck
	FlightLinesMax = 0.8,
	-- camera punch
	FovPunch = 7, FovSeconds = 0.45,
	-- income count up on the reveal card
	IncomeCountSeconds = 0.8,
	-- cash bits flying into the money counter
	CoinMax = 14, CoinSize = 30, CoinSpread = 90, CoinStagger = 0.035, CoinOut = 0.22, CoinIn = 0.38, CoinBounce = 1.25,
	CoinsPer = 2, -- bits per money pop (more for bigger gains, up to CoinMax)
	-- "+$12" over each garden plant
	PlantPops = true, PlantPopSeconds = 3, -- every plant shows what it earned every this many seconds
	PlantPopDistance = 90, PlantPopMax = 10, -- only plants this close, at most this many per wave
	PopWidth = 150, PopHeight = 48, PopSeconds = 1.3, PopRise = 4, PopDistance = 120,
	SunburstSpin = 40,
	CalmRays = Color3.fromRGB(255, 205, 50), -- sunburst + speed-line colour for a plain (not lucky) reveal
	-- perfect throw streak
	StreakShowFrom = 2, -- "PERFECT x2" appears from the second perfect in a row
}
----------------------------------------------------------------------
-- S18: throw and flight, 1000x. Everything here is presentation only: the
-- server's landing time, spot, luck and plant never change.
----------------------------------------------------------------------
-- The Perfect moment: slow motion at release, a cracked ground and a shockwave
-- under you, then the camera whips round into the chase.
Config.ThrowFlair = {
	-- Playtest 2026-11-18 (Selim): slow motion only when the throw reaches a zone you've never
	-- reached before, and only from zone SlowNewZoneFrom on (it used to play on every Perfect).
	SlowNewZoneFrom = 4,
	SlowSeconds = 0.3, -- slow motion lasts this long after the seed leaves your hand (0 = off)
	SlowRate = 0.2, -- ...at this speed (0.2 = five times slower)
	CatchSeconds = 0.45, -- then the seed catches up to its real place over this long
	MinFlightLeft = 0.4, -- no slow motion on flights too short to catch up with this much to spare
	SlowZoom = 9, -- the view narrows this many degrees during the slow motion
	SlowTint = Color3.fromRGB(255, 236, 170), -- warm golden wash during the slow motion
	SlowTintStrength = 0.18, -- 0 = none, 1 = solid
	WhipAngle = 28, -- the chase camera swings in from this many degrees to the side...
	WhipSeconds = 0.32, -- ...over this long
	WhipFov = 16, -- and starts this much wider
	-- the cracked ground under you (thin dark cracks with a gold glow, no textures)
	CrackRays = 9, CrackLength = { 5, 10 }, CrackWidth = 0.45, CrackSegments = 3,
	CrackColor = Color3.fromRGB(92, 60, 36), CrackGlow = Color3.fromRGB(255, 214, 60),
	CrackSeconds = 2.4,
	Shockwave = 30, -- the ground ring races out this wide (studs)
	-- the charge glow round your throwing hand while aiming
	Aura = {
		Size = 1.3, PerTier = 0.12, -- glow size in studs, + this much per Throw Power tier (trainer 1..15)
		Bits = 3, BitsPerTier = 0.4, MaxBits = 9, -- little cubes circling the hand
		BitSize = 0.28, Orbit = 1.1, OrbitPerTier = 0.05, Spin = 5,
		Pulse = 0.12, PulseRate = 7,
		GlowTransparency = 0.72,
		Color = Color3.fromRGB(255, 255, 255), -- no streak
		StreakColors = { [2] = Color3.fromRGB(255, 212, 50) }, -- PERFECT x2 = gold; x3 or more = rainbow
		RainbowFrom = 3, RainbowSpeed = 0.6,
	},
	StreakTrail = true, -- a Perfect streak tints the seed's trail too (x2 gold, x3+ rainbow)
}

-- Zone Rush: on long throws the picture races through the zones you've already
-- found (speed lines, wider view), then slows into the landing zone.
Config.ZoneRush = {
	On = true,
	MinFlight = 3.5, -- only flights at least this long (seconds)
	MinStuds = 1800, -- only if the zones you've found reach at least this far
	MinShare = 0.3, MaxShare = 0.97, -- share of the path rushed through, kept in this range
	TimeShare = 0.55, -- the rushed part takes this share of its normal time (smaller = faster rush)
	-- Playtest 2026-11-18 (Selim: "slomo still happens every time"): the landing zone used to
	-- get all the time the rush saved, so the seed crawled at about 1/20 of the rush speed at
	-- the end of every throw into found zones. Now it flies the landing zone at this speed
	-- (1 = its normal speed) and the flight ends sooner. nil = the old crawl.
	LandingSpeed = 1,
	Fov = 14, -- the view widens this much while rushing
	Lines = 1, -- speed-line strength while rushing (0..1)
}

-- Rings that burst round the seed every 1,000 studs, with the distance.
Config.FlightMilestones = {
	Every = 1000, -- studs between rings (0 = off)
	Ring = 22, -- ring size (studs)
	Color = Color3.fromRGB(255, 255, 255),
	BigEvery = 5000, BigColor = Color3.fromRGB(255, 214, 60), -- every 5,000 is gold and bigger
	TextSize = 7, -- the "2,000" pop over the seed (studs)
	MinGap = 0.18, -- never two rings closer than this (seconds), so a fast rush isn't a strobe
}

-- Zone gates: an arch over the channel at every zone line, with the zone's name.
-- Built on each phone (always there, not streamed), about 14 parts each.
Config.ZoneGates = {
	On = true,
	HeaderBottom = 108, -- underside of the top beam above the channel floor (the highest seed arc is about 100)
	HeaderHeight = 14, PillarSize = 8, CapSize = 11, Depth = 8,
	PillarStripe = 18, -- a stud band round each pillar every this many studs
	TextColor = Color3.fromRGB(255, 255, 255),
	SignWidth = 0.86, -- the name board's share of the beam's width
	MaxDistance = 5000, -- the name is readable from this far
	Burst = 26, BurstCubes = 18, -- the burst when the seed punches through
	Bounce = 1.4, BounceSeconds = 0.5, -- the beam jumps and settles
	Stamp = true, -- the zone name stamps onto the screen as you pass
	StampSeconds = 0.9, StampScale = 2.4,
	StampY = 0.64, StampSize = 0.5, -- S21: was 0.75 (Selim: smaller zone names). Where the stamp sits (0..1 down the screen; under the seed, not on it) and its size (share of the normal word)
}

-- One trail per seed (15). Colors = the trail's colours from the seed back;
-- Width = times the seed's size; Life = how long it lingers (s);
-- Sparkle = glints dropped per second (0 = none); Rainbow = colours cycle.
Config.SeedTrails = {
	{ Colors = { Color3.fromRGB(255, 255, 255) }, Width = 0.45, Life = 0.3, Sparkle = 0 },
	{ Colors = { Color3.fromRGB(210, 255, 170), Color3.fromRGB(120, 220, 80) }, Width = 0.5, Life = 0.35, Sparkle = 0 },
	{ Colors = { Color3.fromRGB(255, 245, 170), Color3.fromRGB(255, 200, 50) }, Width = 0.55, Life = 0.4, Sparkle = 6 },
	{ Colors = { Color3.fromRGB(230, 250, 255), Color3.fromRGB(120, 210, 255) }, Width = 0.6, Life = 0.42, Sparkle = 8 },
	{ Colors = { Color3.fromRGB(255, 200, 245), Color3.fromRGB(150, 160, 255) }, Width = 0.65, Life = 0.45, Sparkle = 10 },
	{ Colors = { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 140, 50), Color3.fromRGB(240, 70, 40) }, Width = 0.7, Life = 0.48, Sparkle = 10 },
	{ Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(160, 230, 255) }, Width = 0.7, Life = 0.5, Sparkle = 12 },
	{ Colors = { Color3.fromRGB(255, 230, 120), Color3.fromRGB(240, 140, 50), Color3.fromRGB(200, 90, 40) }, Width = 0.72, Life = 0.5, Sparkle = 12 },
	{ Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 245, 245), Color3.fromRGB(255, 220, 235) }, Width = 0.75, Life = 0.52, Sparkle = 14 },
	{ Colors = { Color3.fromRGB(255, 160, 210), Color3.fromRGB(255, 255, 255), Color3.fromRGB(130, 220, 255) }, Width = 0.78, Life = 0.55, Sparkle = 14 },
	{ Colors = { Color3.fromRGB(230, 210, 255), Color3.fromRGB(140, 220, 255), Color3.fromRGB(255, 255, 255) }, Width = 0.8, Life = 0.55, Sparkle = 16 },
	{ Colors = { Color3.fromRGB(255, 255, 200), Color3.fromRGB(255, 230, 60), Color3.fromRGB(120, 200, 255) }, Width = 0.82, Life = 0.58, Sparkle = 18 },
	{ Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(215, 215, 245), Color3.fromRGB(150, 170, 230) }, Width = 0.85, Life = 0.6, Sparkle = 18 },
	{ Colors = { Color3.fromRGB(255, 200, 235), Color3.fromRGB(200, 220, 255), Color3.fromRGB(255, 245, 190) }, Width = 0.88, Life = 0.62, Sparkle = 20, Rainbow = true },
	{ Colors = { Color3.fromRGB(255, 255, 230), Color3.fromRGB(255, 220, 90) }, Width = 0.95, Life = 0.7, Sparkle = 24, Rainbow = true },
}
Config.SeedTrailExtras = {
	SparkleSize = 0.32, SparkleSpread = 1.2, -- the glints (studs)
	RainbowSpeed = 0.35, -- how fast a rainbow trail cycles
	MaxLength = 10, -- studs: the trail never reaches back to the chase camera (it fanned into a big white wedge)
	StartTransparency = 0.3, -- how see-through the trail is at the seed (1 = invisible)
}

-- The NEW BEST moment: passing your best flag makes it snap and spin.
Config.BestFlagMoment = {
	SpinTurns = 2, SpinSeconds = 0.7, Jump = 4, -- the flag spins round twice and hops
	Cubes = 18, Ring = 26,
	PlantSeconds = 0.45, -- the new flag pops up out of the ground after landing
}

-- Camera comfort (a small SHAKE button under SOUND). Saved per player.
Config.CameraComfort = {
	Levels = { 1, 0.35, 0 }, -- how much of every camera shake you get, for each choice
	Names = { "SHAKE", "LOW SHAKE", "NO SHAKE" },
}

-- Tap to speed up a long flight to a new zone (S17 rule, S18 hint and whoosh).
Config.FastForwardHint = {
	Text = "TAP TO SPEED UP",
	Fov = 18, Lines = 1,
}

Config.GardenArt.GlintRate = 3 -- S16: twinkles per second on rare garden plants (x rarity step)
Config.GardenArt.GlintSize = 0.3 -- twinkle size, share of the plant's height
Config.GardenArt.GlintGlow = 0.4 -- 0..1 glow; low keeps the gold visible in bright daylight

----------------------------------------------------------------------
-- S19: ZONE ART for zones 7-20 (built on each phone by ZoneArt; never changes a result).
-- Models are in ZoneArtData (made in Blender, see tools/s19_zone_models.py).
-- Each zone (by number) lists the props for five "lanes" down each side of the valley:
--   Edge    = just inside the channel's edge (slim things only)
--   Ledge   = on the middle ledge          Top     = on the top level
--   Scatter = tiny things on the channel floor (flat, under 3 studs)
--   Float   = in the air over the ledges and top level
-- Landmark = the zone's big set piece. Skyline = a huge piece you can see from the zone before.
--   At = how far into the zone (0 = its start, 1 = its end). Side = -1 left, 1 right.
--   X / Y = exact spot (otherwise the middle of the top level). Z = exact distance.
--   Yaw = turn in degrees (otherwise it faces the middle of the valley). Scale = size.
-- Strips = flat stripes across the channel floor (water, chocolate, rainbow streams).
----------------------------------------------------------------------
Config.ZoneArt = {
	On = true,
	Chunk = 120, -- props are built in pieces of valley this long
	Ahead = 660, Behind = 180, -- ...only this far ahead of and behind the camera (studs along the valley)
	PartsPerFrame = 160, -- never build more than this many parts in one frame (keeps the frame rate steady)
	CacheChunks = 36, -- pieces of valley kept ready after the camera leaves them (instant if you throw there again)
	LandmarkRange = 7000, -- landmarks and skyline pieces show when the camera is this close (studs)
	JumpRefresh = 1500, -- if the camera jumps further than this in one frame (a teleport, not a fast flight), landmarks are redrawn (fixes a stale far-away look)
	AnimRange = 2600, -- windmills, gears and bobbing things move only this close to the camera
	PartBudget = 1800, -- the most parts one zone may have loaded at once (ground + art); checked by tools/s19_test.luau
	PhoneBudget = 7500, -- pre-S24 fix: the most parts one phone may have loaded at once, all zones together (6,741 when added); checked by tools/s19_test.luau
	FaceTurn = 0.5, -- landmarks turn this much back toward the throw spot as well as toward the valley
	ScaleJitter = 0.12, -- props vary in size by up to this much (0.12 = 12%)
	EdgeInset = 1, -- edge props stand this far in from the channel's edge
	EdgeTurn = 0.2, -- edge props face the middle, give or take this much (radians)
	ScatterClearOfMiddle = 5, -- scatter keeps this far from the middle line
	FloatClear = 16, -- floating props stay this far out past the channel's edge
	FloatHeight = { 22, 70 }, -- ...and this high above the top level
	GateClear = 22, -- no props this close after a zone line (the zone gate stands there)
	SignClear = 10, -- edge props keep this far from distance signs
	EndClear = 40, -- no props this close to the end of the valley
	Spacing = { Edge = 54, Ledge = 58, Top = 66, Scatter = 44, Float = 190 }, -- one prop about every this many studs, each side
	Zap = { Color = Color3.fromRGB(255, 235, 90), Height = 90, Width = 1.3 }, -- the Storm Plateau tower's lightning (how often: in the model)
	Shadows = { Landmark = true }, -- which kinds cast shadows (props don't: cheaper on phones)
	ParticlesOn = true,
	Particles = { -- looks of the little particle spots on some models (leaves, petals, sparkles, mist)
		leaves = { Texture = "Square", Rate = 1, Life = { 3, 5 }, Speed = { 0.5, 2 }, Spread = 70, Spin = 120, Gravity = -2.5, Drag = 0.6, Size = 0.55, SizeEnd = 0.8, Fade = { 0 }, Glow = 0, Color = Color3.fromRGB(245, 140, 45) },
		petals = { Texture = "Square", Rate = 1, Life = { 3, 5 }, Speed = { 0.5, 2 }, Spread = 70, Spin = 120, Gravity = -1.8, Drag = 0.8, Size = 0.45, SizeEnd = 0.7, Fade = { 0 }, Glow = 0, Color = Color3.fromRGB(255, 175, 205) },
		sparkle = { Texture = "Glint", Rate = 1, Life = { 0.8, 1.4 }, Speed = { 0, 0.6 }, Spread = 180, Spin = 60, Gravity = 0, Drag = 0, Size = 1, SizeEnd = 0.1, Fade = { 0.05 }, Glow = 0.25, Color = Color3.fromRGB(255, 255, 255) },
		mist = { Texture = "Cloud", Rate = 1, Life = { 2, 3.2 }, Speed = { 1, 2.5 }, Spread = 35, Spin = 20, Gravity = 1, Drag = 0.3, Size = 4, SizeEnd = 1.8, Fade = { 0.55 }, Glow = 0, Color = Color3.fromRGB(255, 255, 255) },
		smoke = { Texture = "Cloud", Rate = 1, Life = { 2, 3 }, Speed = { 2, 4 }, Spread = 20, Spin = 20, Gravity = 2, Drag = 0.3, Size = 3, SizeEnd = 2.4, Fade = { 0.5 }, Glow = 0, Color = Color3.fromRGB(245, 245, 250) },
	},
	Zones = {
		[7] = { -- Sky Garden: floating grass islands over a cloud channel, hot air balloons, a cloud castle
			Edge = { "SkyFlower" }, Ledge = { "CloudPuff", "SkyFlower" }, Top = { "CloudPuff", "SkyFlower", "CloudPuff" },
			Scatter = { "CloudTuft" }, Float = { "FloatingIsland", "HotAirBalloon", "FloatingIsland" },
			Landmark = { Model = "CloudCastle", At = 0.3, Side = -1 },
			Skyline = { Model = "SkyIsland", At = 0.04, Side = 1, X = 175, Y = 120, Scale = 1.3, Yaw = 0 },
		},
		[8] = { -- Autumn Orchard
			Thin = { Edge = 0.45 }, -- fewer scarecrows: a row of them looked samey (Studio check)
			Edge = { "Scarecrow" }, Ledge = { "AutumnTree", "RedMaple", "Haystack" }, Top = { "AutumnTree", "RedMaple", "PumpkinPatch", "Haystack" },
			Scatter = { "LeafPile" },
			Landmark = { Model = "RedBarn", At = 0.3, Side = 1 },
			Skyline = { Model = "GreatMaple", At = 0.06, Side = -1, X = 96 },
		},
		[9] = { -- Coral Lagoon
			Edge = { "CoralFan", "CoralBranch" }, Ledge = { "CoralBranch", "Seashell", "TidePool" }, Top = { "CoralBranch", "CoralFan", "TidePool", "Seashell" },
			Scatter = { "Starfish" },
			Landmark = { Model = "GiantClam", At = 0.35, Side = -1 },
			Skyline = { Model = "Lighthouse", At = 0.05, Side = 1, X = 100 },
			Strips = { Count = 6, Width = 14, Colors = { Color3.fromRGB(70, 215, 225) }, Water = true },
		},
		[10] = { -- Candy Canyon
			Edge = { "CandyCane", "Lollipop", "MintPop" }, Ledge = { "Gumdrop", "Cupcake", "Lollipop" }, Top = { "Lollipop", "MintPop", "Gumdrop", "Cupcake" },
			Scatter = { "CandyBit" },
			Landmark = { Model = "CandyGate", At = 0.3, Side = 1 },
			Skyline = { Model = "IceCreamTower", At = 0.05, Side = -1, X = 98 },
			Strips = { Count = 5, Width = 12, Colors = { Color3.fromRGB(125, 75, 50) } }, -- the chocolate river
		},
		[11] = { -- Blossom Hills
			Density = 0.9, -- fewer props than the other zones (bamboo is heavy), keeps it under the part budget
			Edge = { "StoneLantern", "BambooClump" }, Ledge = { "BlossomTree", "StoneLantern" }, Top = { "BlossomTree", "KoiPond", "BambooClump", "BlossomTree" },
			Scatter = { "PetalPatch" },
			Landmark = { Model = "HillTower", At = 0.35, Side = -1 },
			Skyline = { Model = "GiantBlossom", At = 0.05, Side = 1, X = 96 },
		},
		[12] = { -- Crystal Cliffs
			Edge = { "CrystalCluster", "PrismFlower" }, Ledge = { "CrystalSpire", "WhiteStone", "PrismFlower" }, Top = { "CrystalSpire", "WhiteStone", "CrystalCluster" },
			Landmark = { Model = "Geode", At = 0.3, Side = 1 },
			Skyline = { Model = "CrystalTower", At = 0.05, Side = -1, X = 96 },
		},
		[13] = { -- Rainbow Falls
			Density = 0.85, -- fewer props (the little rainbows are heavy), keeps it under the part budget
			Edge = { "MistRock" }, Ledge = { "TerracePool", "MistRock", "MiniRainbow" }, Top = { "TerracePool", "MiniRainbow", "MistRock" },
			Scatter = { "WaterLily" },
			Landmark = { Model = "SevenFalls", At = 0.3, Side = -1 },
			Skyline = { Model = "SkyRainbow", At = 0.08, X = 0, Scale = 0.85, Yaw = 0 }, -- you fly under it
			Strips = { Count = 6, Width = 7, Water = true, Colors = { Color3.fromRGB(240, 90, 90), Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 225, 70), Color3.fromRGB(100, 215, 100), Color3.fromRGB(70, 205, 225), Color3.fromRGB(90, 150, 255) } },
		},
		[14] = { -- Clockwork Garden
			Density = 0.8, -- fewer props (gears are heavy), keeps it under the part budget
			Edge = { "BrassGear", "WindUpFlower" }, Ledge = { "ToyHedge", "BrassGear", "WindUpFlower" }, Top = { "ToyHedge", "BrassGear", "WindUpFlower" },
			Scatter = { "CogBit" },
			Landmark = { Model = "ClockTower", At = 0.3, Side = 1 },
			Skyline = { Model = "GiantGear", At = 0.05, Side = -1, X = 92 },
		},
		[15] = { -- Storm Plateau (sunny, with white thunderheads)
			Edge = { "LightningRod", "WindStreamer" }, Ledge = { "MesaRock", "LightningRod", "WindStreamer" }, Top = { "MesaRock", "LightningRod", "WindStreamer" },
			Scatter = { "StormPebble" }, Float = { "ThunderCloud" },
			Landmark = { Model = "LightningTower", At = 0.3, Side = -1 }, -- zaps every 10 s
			Skyline = { Model = "BigThunderhead", At = 0.05, Side = 1, X = 160, Y = 175, Yaw = 0 },
		},
		[16] = { -- Golden Ruins
			Edge = { "RuinPillar", "GoldStatue" }, Ledge = { "RuinPillar", "JungleBush", "BrokenArch" }, Top = { "BrokenArch", "RuinPillar", "JungleBush", "GoldStatue" },
			Scatter = { "GoldUrn" },
			Landmark = { Model = "GoldenSeedStatue", At = 0.3, Side = 1 },
			Skyline = { Model = "StepPyramid", At = 0.05, Side = -1, X = 94, Scale = 0.68 },
		},
		[17] = { -- Moon Meadow
			Edge = { "MoonFlag", "MoonFlower" }, Ledge = { "MoonRock", "Crater", "MoonFlower" }, Top = { "Crater", "MoonRock", "MoonFlower", "Crater" },
			Scatter = { "MoonDust" },
			Landmark = { Model = "CrashedRocket", At = 0.3, Side = -1, Scale = 0.9 },
			Skyline = { Model = "BigMoon", At = 0.12, Side = 1, X = 150, Y = 320, Yaw = 0 }, -- a huge moon in the daytime sky
		},
		[18] = { -- Asteroid Reef
			Edge = { "SpaceCoral" }, Ledge = { "SpaceCoral", "CometRock" }, Top = { "SpaceCoral", "CometRock", "SpaceCoral" },
			Scatter = { "CometRock" }, Float = { "GrassAsteroid", "MiniPlanet", "GrassAsteroid" },
			Landmark = { Model = "RingedPlanet", At = 0.35, X = 0, Y = 235, Yaw = 0 }, -- you fly under it
			Skyline = { Model = "GiantPlanet", At = 0.1, Side = -1, X = 260, Y = 380, Yaw = 0 },
		},
		[19] = { -- Dreamland
			Edge = { "StarMobile" }, Ledge = { "PillowStack", "StarMobile" }, Top = { "PillowStack", "StarMobile", "PillowStack" },
			Scatter = { "DreamStar" }, Float = { "Bubble", "SleepyCloud", "Bubble" },
			Landmark = { Model = "SleepingCreature", At = 0.35, Side = 1, Scale = 0.95 },
			Skyline = { Model = "GiantDreamStar", At = 0.05, Side = -1, X = 150, Y = 190, Yaw = 0 },
		},
		[20] = { -- Genesis Grove: the World Tree stands on the far end cliff, seen from far down the valley
			Edge = { "GenesisFlower" }, Ledge = { "GoldenTree", "BiomeRock", "GenesisFlower" }, Top = { "GoldenTree", "BiomeRock", "GoldenTree" },
			Scatter = { "GenesisSprout" }, Float = { "FloatingSeed" },
			Landmark = { Model = "WorldTree", Z = 45075, X = 0, Y = 64, Yaw = 0 },
			Skyline = { Model = "SeedHalo", Z = 45075, X = 0, Y = 300, Yaw = 0 },
		},
	},
}

-- S19: first landing in a new zone plays a short flyover of it (after the plant reveal).
Config.ZoneDiscovery = {
	On = true, -- false = the old "NEW ZONE REACHED!" toast instead
	Seconds = 2.5, -- the flyover
	SkipAfter = 0.6, -- tap to skip after this many seconds
	StartHeight = 150, EndHeight = 70, -- camera height at the start and end (studs)
	StartBack = 120, -- the camera starts this far before the zone line
	EndBack = 110, EndSide = 70, -- ...and ends this far back and out from the landmark, looking at it
	Fov = 70,
	Title = "NEW ZONE DISCOVERED!",
	NameSize = 0.09, -- the zone name's height (share of the screen). S21: was 0.13 (Selim: smaller zone names)
	NameMaxText = 72, -- ...but never bigger than this (pixels). S21: was 110
	StampAt = 0.35, -- when the name stamps in (seconds)
	CashAt = 0.8, CashSeconds = 1, -- the discovery cash counts up from here
	PipsAt = 1.3, -- the 20-zone strip stamps the new zone here
	WaitForReveal = 8, -- wait this long for the plant reveal to start (it plays first)
	WaitMax = 30, -- give up and show the toast instead if the screen stays busy this long
	FlashSeconds = 0.25,
	SafetySeconds = 3, -- pre-S24 fix: if the flyover hasn't ended this long after Seconds, the camera and HUD come back anyway
	ReturnFov = 70, -- pre-S24 fix: the camera's field of view after the flyover
	ReturnUp = 6, ReturnBack = 14, -- ...it comes back this far above and behind your character (studs)
	ReturnLookUp = 2, -- ...looking at this point above your character (studs)
}

-- S19: the Zone Map board on the back cliff: all 20 zones, lit as you discover them.
Config.ZoneMap = {
	On = true,
	X = 0, -- on the back cliff, centred over the leaderboards (studs across)
	Above = 5, -- this far above the top of the leaderboards
	Columns = 5, Tile = 9, Gap = 1.2, -- 5 x 4 tiles, this size (studs)
	Locked = Color3.fromRGB(150, 160, 180),
	Frame = Color3.fromRGB(150, 98, 52),
	Body = Color3.fromRGB(38, 82, 178),
	Title = "ZONE MAP",
	MaxDistance = 260, -- the text shows from this close
	StampSeconds = 0.6, -- a newly found zone stamps onto the board
}

----------------------------------------------------------------------
-- 2026-11-19 (Selim): ADMIN PANEL, the OWNER sign and gifting plants.
-- Only admins see the ADMIN button; the server checks every request again.
----------------------------------------------------------------------
Config.Admin = {
	Enabled = true,
	GameOwner = true, -- the game's owner is an admin (a group game: the group's owner, rank 255)
	UserIds = {}, -- more admins by Roblox user id, e.g. { 12345678, 87654321 }
	StudioAdmin = true, -- in Roblox Studio every test player is an admin (the real game: never)
	-- the sign above the owner's head (admins in UserIds don't get it)
	OwnerSign = true,
	StudioSign = true, -- in Studio, test players get the sign too, so it can be checked
	SignText = "OWNER",
	SignEmoji = "👑",
	SignColors = { Color3.fromRGB(255, 214, 64), Color3.fromRGB(255, 150, 28) }, -- yellow to orange
	SignInk = Color3.fromRGB(52, 69, 48),
	SignWidth = 6, SignHeight = 1.7, -- studs
	SignAbove = 2.6, -- studs above the head
	SignMaxDistance = 150, -- studs: further away it isn't drawn
	-- gifting
	GiftMax = 10, -- most plants one GIFT press sends
	GiftCounts = { 1, 5, 10 }, -- the count buttons
	-- the money and luck buttons
	MoneyAmounts = { 1e3, 1e6, 1e9, 1e12 },
	LuckyThrowAmounts = { 1, 5 }, -- 100x Luck Throws given per press
	Cooldown = 0.35, -- seconds between admin presses (the server's limit too)
	-- the panel
	Width = 760, Height = 600, HeaderHeight = 60,
	Header = Color3.fromRGB(255, 170, 40), -- orange (no purple)
	ButtonTop = 0.5, -- the ADMIN button: this far down the left edge (share of the screen), under the Index tile
	ButtonSize = 76,
	ButtonColor = Color3.fromRGB(255, 170, 40),
	PlantTile = 112, -- plant grid tile height (px)
}

-- 2026-11-19 (Selim: "+1 Seed only reveals one plant, reveal both or state it clearly"):
-- after the throw's reveal, a card shows the bonus plant (and gifted plants) with its
-- 3D picture, name, income and where it went. It closes by itself so it never blocks
-- the next throw for long; tap anywhere or OK closes it sooner.
Config.BonusCard = {
	Seconds = 6,
	ExtraTitle = "+1 SEED BONUS!",
	ExtraLine = "Your second seed grew this too!",
	GiftTitle = "GIFT!",
	GiftLine = "%s gave you a plant!", -- %s = who gave it
	ExtraColor = Color3.fromRGB(90, 210, 70), -- green header
	GiftColor = Color3.fromRGB(255, 150, 40), -- orange header
	Stagger = 0.15, -- seconds after the reveal before the card comes in
}

-- 2026-11-19 (Selim): "favorite the game for a free 25x luck boost on their next throw,
-- 5 minutes into play". Once per player ever (saved). The popup shows after
-- ShowAfterMinutes of play this session, and again every RemindMinutes if closed.
Config.Favorite = {
	Enabled = true,
	ShowAfterMinutes = 5,
	RemindMinutes = 15,
	Luck = 25, -- LUCK on the next throw's plant roll
	Throws = 1, -- how many throws get it
	Title = "FAVORITE THE GAME!",
	Line = "FREE ON YOUR NEXT THROW",
	Button = "⭐ FAVORITE",
	ClaimButton = "CLAIM", -- already a favorite: claim it straight away
	Thanks = "Thanks! 25x LUCK on your next throw!",
	Bar = { Color3.fromRGB(255, 214, 64), Color3.fromRGB(255, 150, 28) }, -- title bar (orange)
	Seconds = 15, -- the popup closes itself after this
	-- Roblox Studio only: show it this many seconds after Play (0 = the real timing).
	-- The button always opens Roblox's own "Favorite this experience?" box. StudioFake =
	-- true: if Studio can't open that box, count the favorite as done so it can be tested.
	StudioShowAfterSeconds = 30,
	StudioFake = true,
}

return Config
