--!strict
-- Siege Engine config.
-- Every number you might want to tune lives in this one file.
-- Change a value, press Play, and the game uses the new value.

local Config = {}

----------------------------------------------------------------------
-- MAP
-- Layout (compact, like Throw Food For Animals):
--   * ONE shared slingshot on a launch pad at the valley edge, in the middle.
--     Everyone uses it; players on the pad can't see each other.
--   * ONE shared Sell stall next to the launch pad.
--   * A walkway runs from the spawn (at the back) to the launch pad.
--   * Plots line both sides of the walkway, 3 left and 3 right, facing it.
--     Each plot has a front yard (its own crank station with an UPGRADE
--     banner, and its own Ball Shop stall) and a fenced pen behind that.
-- The valley runs straight out in front (+Z). All sizes are in studs.
----------------------------------------------------------------------
Config.Map = {
	Seed = 7, -- change to reshuffle cliffs, trees and clouds

	PlotCount = 6, -- max players per server too (6). Must be even (half on each side of the walkway)
	PlotWidth = 44, -- size of a plot along the walkway
	WalkwayWidth = 30, -- open path down the middle, from spawn to the launch pad
	FrontAreaDepth = 34, -- space between the valley edge and the first plots (launch pad + Sell stall)
	BackAreaDepth = 34, -- space behind the last plots (spawn + leaderboards)

	RidgeHeight = 20, -- how high the ridge sits above the valley floor
	RidgeTileSize = 16, -- checker tile size on the ridge

	ValleyLength = 2080, -- must reach past the last band (Cloud starts at 1700)
	ValleyTileSize = 32, -- checker tile size in the valley

	-- Cliffs around the edges
	CliffDepth = 40,
	CliffColumnWidth = 40,
	SideCliffHeight = { 70, 100 }, -- min, max (from valley floor)
	BackCliffHeight = { 95, 115 },
	EndCliffHeight = { 70, 100 },
	GrassCapThickness = 6,
	LedgeChance = 0.5, -- chance of a lower stepped ledge on valley cliffs
	TreeOnCliffChance = 0.35,

	-- Invisible wall along the ridge edge so players can't fall in
	EdgeBarrierHeight = 60,

	-- Shared launch pad and slingshot (valley edge = Z 0, middle = X 0)
	LaunchPadSize = 24,
	LaunchPadTile = 6,
	LaunchPadCenterZ = -14,
	SlingshotZ = -10,
	SlingshotScale = 1, -- 1 = about 24 studs tall

	-- Shared Sell stall (in the front area, beside the walkway)
	SellStallX = -36, -- negative = left of the walkway (looking down the valley)
	SellStallZ = -18,
	SellStallSize = 12,

	-- One plot. "Across" = sideways along the walkway (0 = plot middle),
	-- "In" = how far in from the walkway edge.
	PlotYardDepth = 18, -- front yard between the walkway and the pen
	StallSize = 10, -- Ball Shop stall
	BallShopAcross = 16,
	BallShopIn = 8,
	PedestalAcross = 7, -- next ball on its pedestal, beside the Ball Shop
	PedestalIn = 8,
	CrankAcross = -13, -- the player's crank station
	CrankIn = 9,
	CrankRingRadius = 5, -- glowing ring under the station (times the station's Scale)
	UpgradeBannerHeight = 14, -- the UPGRADE banner over the station
	UpgradeBannerBehind = 4.5, -- banner posts stand this far behind the station
	PenSize = 34, -- pen is PenSize x PenSize, behind the yard
	PenGateWidth = 8,
	ExpandSignAcross = -10, -- the "Expand Pen" sign on the pen's front fence (M3)

	SpawnFromBack = 16, -- spawn sits this far in front of the back cliff

	-- Leaderboards on the back cliff
	LeaderboardWidth = 32,
	LeaderboardHeight = 44,
	LeaderboardSpacing = 40,
	LeaderboardBottom = 6, -- above ridge top

	-- Valley band labels: one floating label per band at each of these X spots
	BandLabelXs = { 0 },
	BandLabelHeight = 26,

	CloudCount = 8,
	CloudHeight = { 170, 230 },

	PedestalBallMax = 7, -- M4: the ball on the pedestal is never wider than this (so big balls don't poke into the stall)

	-- Base wrecking ball size in studs (Rusty Ball). Each ball's Size multiplies this.
	BallBaseDiameter = 4,
}

Config.Colors = {
	Grass = Color3.fromRGB(110, 222, 52),
	GrassAlt = Color3.fromRGB(95, 205, 42),
	CliffGrass = Color3.fromRGB(96, 214, 46),
	Dirt = Color3.fromRGB(139, 92, 52),
	Wood = Color3.fromRGB(196, 140, 78),
	WoodDark = Color3.fromRGB(150, 98, 52),
	FenceWood = Color3.fromRGB(205, 160, 96),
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
	BoardBody = Color3.fromRGB(28, 36, 80),
	BoardRow = Color3.fromRGB(44, 56, 115),
	UpgradeBanner = Color3.fromRGB(235, 55, 60),
	SellAwning = Color3.fromRGB(235, 55, 60),
}

-- Look of the day. Always sunny.
Config.Lighting = {
	ClockTime = 14,
	Brightness = 3,
	Ambient = Color3.fromRGB(130, 130, 135),
	OutdoorAmbient = Color3.fromRGB(175, 175, 180),
	EnvironmentDiffuseScale = 0.6,
	EnvironmentSpecularScale = 0.3,
	ShadowSoftness = 0.3,
	AtmosphereDensity = 0.2,
	AtmosphereColor = Color3.fromRGB(200, 230, 255),
	Saturation = 0.15,
	Contrast = 0.05,
}

----------------------------------------------------------------------
-- BANDS (distance zones down the valley)
-- Start = studs from the launch pad. GroundA/GroundB = checker colours.
-- Prop = decoration placed along the valley sides in that band.
-- After the M3 playtest the zones are twice as long as before (Crank range
-- below doubled too, so the same Crank Power still reaches the same zone).
----------------------------------------------------------------------
Config.Bands = {
	{ Name = "Farmland", Start = 80,   GroundA = Color3.fromRGB(110, 222, 52),  GroundB = Color3.fromRGB(95, 205, 42),   Prop = "Hay" },
	{ Name = "Forest",   Start = 240,  GroundA = Color3.fromRGB(80, 196, 60),   GroundB = Color3.fromRGB(68, 180, 52),   Prop = "Tree" },
	{ Name = "Desert",   Start = 480,  GroundA = Color3.fromRGB(245, 215, 130), GroundB = Color3.fromRGB(235, 200, 110), Prop = "Cactus" },
	{ Name = "Snow",     Start = 800,  GroundA = Color3.fromRGB(245, 250, 255), GroundB = Color3.fromRGB(215, 235, 250), Prop = "Pine" },
	{ Name = "Volcano",  Start = 1200, GroundA = Color3.fromRGB(255, 130, 70),  GroundB = Color3.fromRGB(240, 105, 55),  Prop = "Rock" },
	{ Name = "Cloud",    Start = 1700, GroundA = Color3.fromRGB(225, 240, 255), GroundB = Color3.fromRGB(200, 225, 255), Prop = "CloudPuff" },
}
Config.PropsPerBandSide = 3

-- Castle per band: Wall, Trim (towers, battlements), Roof, Flag colours,
-- Style ("Hut", "Keep" or "Fortress" shape) and Scale (how big; 2 = twice the base size).
-- Straw huts, wooden log forts, sandstone, ice palaces, lava rock, cloud marble.
Config.BandCastleLooks = {
	{ Style = "Hut",      Scale = 2.4, Wall = Color3.fromRGB(240, 205, 95),  Trim = Color3.fromRGB(205, 150, 70),  Roof = Color3.fromRGB(255, 225, 110), Flag = Color3.fromRGB(235, 60, 60) },   -- Farmland: straw and hay
	{ Style = "Keep",     Scale = 2.2, Wall = Color3.fromRGB(170, 110, 60),  Trim = Color3.fromRGB(125, 80, 45),   Roof = Color3.fromRGB(80, 185, 70),   Flag = Color3.fromRGB(255, 200, 40) },  -- Forest: logs
	{ Style = "Fortress", Scale = 2.0, Wall = Color3.fromRGB(240, 200, 130), Trim = Color3.fromRGB(225, 160, 85),  Roof = Color3.fromRGB(255, 140, 60),  Flag = Color3.fromRGB(60, 150, 240) },  -- Desert: sandstone
	{ Style = "Fortress", Scale = 2.1, Wall = Color3.fromRGB(190, 230, 255), Trim = Color3.fromRGB(140, 200, 250), Roof = Color3.fromRGB(245, 250, 255), Flag = Color3.fromRGB(120, 90, 230) },  -- Snow: ice
	{ Style = "Fortress", Scale = 2.2, Wall = Color3.fromRGB(175, 95, 75),   Trim = Color3.fromRGB(255, 140, 50),  Roof = Color3.fromRGB(255, 95, 50),   Flag = Color3.fromRGB(255, 220, 60) },  -- Volcano: lava rock
	{ Style = "Fortress", Scale = 2.3, Wall = Color3.fromRGB(250, 248, 240), Trim = Color3.fromRGB(255, 210, 90),  Roof = Color3.fromRGB(160, 200, 255), Flag = Color3.fromRGB(255, 120, 200), OnCloud = true }, -- Cloud: marble on a blocky cloud
}

----------------------------------------------------------------------
-- WRECKING BALLS (luck). Bought at the Ball Shop stall on your plot (M4).
-- Every ball breaks every castle. A better ball only gives more Luck when the
-- critter comes out: Luck 2 makes each rarity step up twice as likely
-- (Uncommon x2, Rare x4, Epic x8 ... compared to the commonest critter in that zone).
-- You can buy any ball you can afford, without buying the one before it.
-- Size = how big it is (times Config.Map.BallBaseDiameter).
-- Rarity = the colour tag on its shop card (uses Config.Rarities).
-- Look = how it's drawn: "Plain", "Shiny", "Spikes", "Fire", "Frost", "Titan".
-- Impact = extra effect when it lands: "Dust", "BigDust", "Crack", "FireBurst", "FrostShatter", "Shockwave".
----------------------------------------------------------------------
Config.WreckingBalls = {
	{ Name = "Rusty Ball",  Luck = 1,   Size = 1,   Price = 0,       Rarity = "Common",    Look = "Plain",  Impact = "Dust",         Color = Color3.fromRGB(140, 125, 115) },
	{ Name = "Iron Ball",   Luck = 1.5, Size = 1.3, Price = 60,      Rarity = "Uncommon",  Look = "Shiny",  Impact = "BigDust",      Color = Color3.fromRGB(190, 200, 210) },
	{ Name = "Spiked Ball", Luck = 2,   Size = 1.7, Price = 1000,    Rarity = "Rare",      Look = "Spikes", Impact = "Crack",        Color = Color3.fromRGB(110, 110, 120) },
	{ Name = "Fire Ball",   Luck = 3,   Size = 2.2, Price = 20000,   Rarity = "Epic",      Look = "Fire",   Impact = "FireBurst",    Color = Color3.fromRGB(255, 110, 40) },
	{ Name = "Frost Ball",  Luck = 5,   Size = 3,   Price = 350000,  Rarity = "Legendary", Look = "Frost",  Impact = "FrostShatter", Color = Color3.fromRGB(150, 220, 255) },
	{ Name = "Titan Ball",  Luck = 8,   Size = 4,   Price = 6000000, Rarity = "Mythic",    Look = "Titan",  Impact = "Shockwave",    Color = Color3.fromRGB(255, 200, 60) },
}

-- Ball Shop, pedestal and toasts (M4)
Config.Shop = {
	PedestalDim = 0.55, -- how see-through the next ball on its pedestal is while you can't afford it (0 = solid)
	ToastSeconds = 6, -- "NEW BALL UNLOCKED!" and "NEW EQUIPMENT!" stay on screen this long
	PromptDistance = 12, -- how close you must be to open the Ball Shop or use the UPGRADE banner
}

----------------------------------------------------------------------
-- CRANK STATIONS (distance training, M4).
-- Each plot has ONE station that upgrades in place (Wooden -> Iron -> ...),
-- with an UPGRADE banner over it showing the next station and its price.
-- Scale = how big the station is. Wheel / Frame / Ring = colours.
----------------------------------------------------------------------
Config.CrankStations = {
	{ Name = "Wooden Crank",      XpPerRep = 1,  Price = 0,       Scale = 1,    Wheel = Color3.fromRGB(196, 140, 78),  Frame = Color3.fromRGB(150, 98, 52),   Ring = Color3.fromRGB(120, 230, 90) },
	{ Name = "Iron Crank",        XpPerRep = 2,  Price = 50,      Scale = 1.1,  Wheel = Color3.fromRGB(170, 175, 185), Frame = Color3.fromRGB(120, 125, 135), Ring = Color3.fromRGB(90, 200, 255) },
	{ Name = "Steel Crank",       XpPerRep = 4,  Price = 2000,    Scale = 1.2,  Wheel = Color3.fromRGB(215, 225, 240), Frame = Color3.fromRGB(80, 140, 220),  Ring = Color3.fromRGB(150, 130, 255) },
	{ Name = "Gold Crank",        XpPerRep = 10, Price = 60000,   Scale = 1.35, Wheel = Color3.fromRGB(255, 205, 60),  Frame = Color3.fromRGB(230, 150, 40),  Ring = Color3.fromRGB(255, 200, 60) },
	{ Name = "Dragon Bone Crank", XpPerRep = 25, Price = 1500000, Scale = 1.5,  Wheel = Color3.fromRGB(245, 240, 225), Frame = Color3.fromRGB(220, 60, 60),   Ring = Color3.fromRGB(255, 90, 90) },
}

----------------------------------------------------------------------
-- CRANK POWER (distance), trained at your crank station (M4).
-- Max range in studs = RangeBase + Crank Power x RangePerPower.
-- Crank Power = StartPower + (Level - 1) x PowerPerLevel.
-- XP to go from level N to N+1 = XpBase x XpGrowth^(N-1), rounded.
----------------------------------------------------------------------
Config.Crank = {
	StartPower = 20, -- Crank Power every new player starts with (level 1)
	RangeBase = 120, -- doubled with the zones after the M3 playtest (was 60)
	RangePerPower = 5, -- (was 2.5)
	PowerPerLevel = 5, -- "LEVEL UP! Crank Power +5"
	XpBase = 5, -- XP for level 1 -> 2 ("Level 1  0/5")
	XpGrowth = 1.1, -- each level needs this many times more XP than the one before
	MaxLevel = 200,
	-- How far back the band pulls (studs). Weakest players pull PullMin,
	-- players at PullMaxAtPower Crank Power or more pull PullMax.
	PullMin = 3,
	PullMax = 9,
	PullMaxAtPower = 330,
}

-- Training at your crank station (M4). Walk onto the ring to start; STOP or walk off to end.
Config.Training = {
	-- One rep = one turn of the wheel. Weak players crank slowly, strong ones fast.
	RepSecondsSlow = 1.0, -- seconds per rep at the starting Crank Power
	RepSecondsFast = 0.45, -- seconds per rep at FastAtPower Crank Power or more
	FastAtPower = 330,
	RingSlack = 1.5, -- you still count as on the station this many studs outside its ring
	AfkMinutes = 15, -- training stops after this long with no touches or key presses

	-- 2x boost bubbles
	BubbleEveryMin = 8, -- a bubble pops up every 8 to 15 seconds while training
	BubbleEveryMax = 15,
	BubbleSeconds = 3, -- tap it within this long, then it fades
	BubbleSize = 124, -- pixels
	BoostMultiplier = 2, -- tapping one doubles XP per rep...
	BoostSeconds = 10, -- ...for this long
	BoostMax = 4, -- tapping another while one is running doubles again (2x -> 4x), up to this
	TapTolerance = 0.4, -- extra seconds allowed for lag when tapping a bubble

	LevelUpSeconds = 2.2, -- the "LEVEL UP!" popup stays this long
}

----------------------------------------------------------------------
-- THE LAUNCH (M2)
----------------------------------------------------------------------
Config.Launch = {
	-- The meter. Positions go from 0 (bottom) to 1 (top).
	MeterCycleSeconds = 1.8, -- one full trip bottom -> top -> bottom. Never changes.
	MinAimSeconds = 0.35, -- can't fire sooner than this after the meter appears
	Zones = { -- bottom to top. Power = share of max range.
		{ Name = "Red",    From = 0,    To = 0.35, Power = 0.30, Word = "WEAK",  Color = Color3.fromRGB(235, 60, 60) },
		{ Name = "Orange", From = 0.35, To = 0.60, Power = 0.55, Word = "OKAY",  Color = Color3.fromRGB(255, 150, 40) },
		{ Name = "Yellow", From = 0.60, To = 0.78, Power = 0.75, Word = "GOOD",  Color = Color3.fromRGB(255, 220, 50) },
		{ Name = "Green",  From = 0.78, To = 1.00, Power = 0.95, Word = "GREAT!", Color = Color3.fromRGB(90, 220, 70) },
	},
	-- Gold band in the middle of the green
	-- Perfect: a hidden sweet spot in the middle of the green (no gold band on the
	-- meter since the M3 playtest). LuckMultiplier: a Perfect shot's luck is the
	-- ball's Luck x this (it used to be 2x damage; damage is gone).
	Perfect = { From = 0.85, To = 0.93, Power = 1.10, LuckMultiplier = 1.5, Word = "PERFECT!", Color = Color3.fromRGB(255, 200, 30) },
	GuaranteedPerfectShots = 2, -- a new player's first shots always land Perfect

	-- No fire button: "TAP TO THROW!" shows under the character and you tap anywhere.
	TapText = "TAP TO THROW!",
	TapTextX = 0.5, TapTextY = 0.72, -- where on screen (0..1 across, 0..1 down)

	-- How the meter looks (copied from Throw Food For Animals after the M3 playtest)
	Meter = {
		X = 0.62, Y = 0.44, -- where on screen (0..1 across, 0..1 down)
		Width = 56, -- pixels
		Height = 0.5, -- share of the screen height
		Outline = 5, -- thickness of the dark outline
		Segments = 8, -- equal segments split by thin lines
		LineThickness = 2,
		LineTransparency = 0.35,
		TopLighten = 0.25, -- the very top of the green is a bit lighter
		PerfectTransparency = 1, -- the gold Perfect band: 1 = hidden (like the video), 0 = solid gold
		MarkerHeight = 16,
		MarkerOverhang = 12, -- how far the white marker sticks out on each side
	},

	-- Lag fairness: the server trusts the phone's tap time only if it is
	-- within this many seconds of what the server expects.
	TapTimeTolerance = 0.15,

	-- Pulling back
	GrabBehindSlingshot = 5, -- where the player grabs the band (studs behind the slingshot)
	PullSeconds = 0.9, -- time to pull the band all the way back
	-- You can walk around on the pad while aiming; only stepping off the pad lets go.

	-- Flight
	SnapSeconds = 0.12, -- band snapping forward before the ball leaves
	FlightBaseSeconds = 1.3,
	FlightSecondsPerStud = 1 / 320, -- halved when the zones doubled, so flights take as long as before
	ApexBase = 14, -- arc height (studs) = ApexBase + distance x ApexPerStud
	ApexPerStud = 0.14,
	SkipAfterSeconds = 1, -- flight can be skipped after this, if you've cleared that band before
	LandingHoldSeconds = 1.3, -- camera stays on the landing this long
	ReloadSeconds = 0.6, -- after the camera comes back, pause before grabbing the band again

	-- Ground landing
	CraterSeconds = 4, -- crater fades after this
	CraterSize = 9, -- crater width for the Rusty Ball (bigger balls make bigger craters)
	ShortName = "Short", -- name shown when the ball lands before the first band
	GroundCoins = { Short = 1, 2, 4, 8, 16, 32, 64 }, -- coin bundle per band (Short, then bands 1-6)
	CoinPieces = 6, -- coins that pop out of the crater
	ShakeNormal = 0.9, -- camera shake on landing (studs)
	ShakePerfect = 2.8,
	ShakeSeconds = 0.6,

	-- Shared slingshot: show other players' balls, craters and cash pops?
	-- false = you only ever see your own shots (players on the pad are always hidden from each other).
	ShowOtherPlayersShots = false,

	-- Camera
	AimCameraBack = 16, -- studs behind the player while aiming
	AimCameraUp = 9,
	FollowCameraBack = 30, -- studs behind the ball in flight
	FollowCameraUp = 11,
	CameraPerBallSize = 6, -- M4: bigger balls push the camera back this many studs per extra ball size
}

----------------------------------------------------------------------
-- CASTLES (changed after the M3 playtest)
-- Every player has ONE castle in each band (its look and size are in
-- Config.BandCastleLooks). Other players' castles are invisible to you.
-- No HP: any shot that reaches a band flies straight into that band's castle
-- and breaks it, and a critter from that band comes out.
-- Shots that fall short of the first band hit the ground and pop coins.
----------------------------------------------------------------------
Config.Castles = {
	X = 0, -- sideways spot in the valley (0 = middle, where the ball flies)
	Depth = 0.5, -- how far into its band (0 = band start line, 1 = next band's line)
	RespawnSeconds = 3, -- a broken castle pops back after this (and instantly if you hit it sooner)
	-- A brand new player's guaranteed Perfect shots (Config.Launch.GuaranteedPerfectShots)
	-- fly into this band's castle, so the first critters come from Farmland.
	StarterBand = 1,

	PieceFadeAfter = 2, -- broken pieces fade after this many seconds
	PieceFling = 34, -- how hard pieces fly outward when a castle breaks
}

----------------------------------------------------------------------
-- CRITTERS (M3)
-- Rarity colours, lowest to highest. Later worlds add Cosmic, Celestial, Eternal.
----------------------------------------------------------------------
Config.Rarities = {
	{ Id = "Common",    Color = Color3.fromRGB(190, 190, 200) },
	{ Id = "Uncommon",  Color = Color3.fromRGB(100, 220, 80) },
	{ Id = "Rare",      Color = Color3.fromRGB(60, 160, 255) },
	{ Id = "Epic",      Color = Color3.fromRGB(180, 90, 255) },
	{ Id = "Legendary", Color = Color3.fromRGB(255, 190, 40) },
	{ Id = "Mythic",    Color = Color3.fromRGB(255, 70, 110) },
}

-- Mutations, rolled when a critter is released. Checked in this order, at most one.
-- Chance is 0..1 (0.01 = 1%). Multiplier multiplies income and sell price.
Config.Mutations = {
	{ Id = "Rainbow", Multiplier = 8, Chance = 0.01, Color = Color3.fromRGB(255, 120, 220) },
	{ Id = "Giant",   Multiplier = 5, Chance = 0.02, Color = Color3.fromRGB(120, 200, 255), Scale = 2 },
	{ Id = "Golden",  Multiplier = 3, Chance = 0.04, Color = Color3.fromRGB(255, 200, 40) },
}

-- The launch roster (25 critters). Band = which band's castles they come from.
-- Income = coins per second while in your pen.
-- Odds = roll weight when that band's castle breaks (bigger number = more likely).
--   Your ball's Luck boosts the rarer critters (see Config.WreckingBalls).
-- Look: Shape = Quad (4 legs), Bird, Biped, Bug, Lizard. Body / Accent / Belly = colours.
--   Size = overall size. Extras: Ears ("Up", "Floppy", "Tufts"), Horns, Antlers, Hump,
--   Tail ("Short", "Bushy", "Long"), Wings, Fluffy, Legs = false (no legs), Stinger, Claws, Mane.
Config.Critters = {
	-- Farmland
	{ Id = "Chick",       Name = "Chick",           Band = 1, Rarity = "Common",    Income = 1,      Odds = 60, Shape = "Bird",   Size = 0.8, Body = Color3.fromRGB(255, 220, 60),  Accent = Color3.fromRGB(255, 140, 40) },
	{ Id = "Piglet",      Name = "Piglet",          Band = 1, Rarity = "Common",    Income = 2,      Odds = 40, Shape = "Quad",   Size = 0.9, Body = Color3.fromRGB(255, 170, 190), Accent = Color3.fromRGB(235, 120, 150), Ears = "Up", Tail = "Short" },
	{ Id = "Cow",         Name = "Cow",             Band = 1, Rarity = "Uncommon",  Income = 4,      Odds = 15, Shape = "Quad",   Size = 1.2, Body = Color3.fromRGB(250, 250, 250), Accent = Color3.fromRGB(70, 60, 60),    Belly = Color3.fromRGB(255, 180, 190), Horns = true, Ears = "Floppy", Tail = "Long" },
	{ Id = "Goat",        Name = "Goat",            Band = 1, Rarity = "Rare",      Income = 8,      Odds = 3, Shape = "Quad",   Size = 1,   Body = Color3.fromRGB(225, 215, 200), Accent = Color3.fromRGB(150, 140, 130), Horns = true, Ears = "Floppy", Tail = "Short" },
	-- Forest
	{ Id = "Deer",        Name = "Deer",            Band = 2, Rarity = "Uncommon",  Income = 12,     Odds = 50, Shape = "Quad",   Size = 1.1, Body = Color3.fromRGB(200, 140, 80),  Accent = Color3.fromRGB(245, 230, 205), Antlers = true, Ears = "Up", Tail = "Short" },
	{ Id = "Fox",         Name = "Fox",             Band = 2, Rarity = "Uncommon",  Income = 16,     Odds = 40, Shape = "Quad",   Size = 0.9, Body = Color3.fromRGB(255, 130, 40),  Accent = Color3.fromRGB(255, 245, 235), Ears = "Up", Tail = "Bushy" },
	{ Id = "Owl",         Name = "Owl",             Band = 2, Rarity = "Rare",      Income = 28,     Odds = 10, Shape = "Bird",   Size = 1,   Body = Color3.fromRGB(165, 120, 80),  Accent = Color3.fromRGB(255, 200, 60),  Belly = Color3.fromRGB(240, 220, 185), Ears = "Tufts" },
	{ Id = "Bear",        Name = "Bear",            Band = 2, Rarity = "Epic",      Income = 60,     Odds = 2, Shape = "Quad",   Size = 1.4, Body = Color3.fromRGB(150, 95, 55),   Accent = Color3.fromRGB(215, 170, 120), Ears = "Up", Tail = "Short" },
	-- Desert
	{ Id = "Meerkat",     Name = "Meerkat",         Band = 3, Rarity = "Rare",      Income = 120,    Odds = 50, Shape = "Biped",  Size = 0.7, Body = Color3.fromRGB(225, 185, 125), Accent = Color3.fromRGB(150, 110, 70),  Ears = "Up" },
	{ Id = "Camel",       Name = "Camel",           Band = 3, Rarity = "Rare",      Income = 180,    Odds = 35, Shape = "Quad",   Size = 1.3, Body = Color3.fromRGB(225, 175, 105), Accent = Color3.fromRGB(180, 130, 75),  Hump = true, Ears = "Up", Tail = "Short" },
	{ Id = "Scorpion",    Name = "Scorpion",        Band = 3, Rarity = "Epic",      Income = 300,    Odds = 12, Shape = "Bug",    Size = 1,   Body = Color3.fromRGB(255, 120, 60),  Accent = Color3.fromRGB(255, 200, 80),  Claws = true, Stinger = true },
	{ Id = "SandSnake",   Name = "Sand Snake",      Band = 3, Rarity = "Epic",      Income = 450,    Odds = 3, Shape = "Lizard", Size = 1,   Body = Color3.fromRGB(240, 200, 90),  Accent = Color3.fromRGB(200, 120, 50),  Legs = false, Tail = "Long" },
	-- Snow
	{ Id = "Penguin",     Name = "Penguin",         Band = 4, Rarity = "Rare",      Income = 1000,   Odds = 50, Shape = "Bird",   Size = 1,   Body = Color3.fromRGB(60, 70, 95),    Accent = Color3.fromRGB(255, 170, 40),  Belly = Color3.fromRGB(250, 250, 255) },
	{ Id = "Seal",        Name = "Seal",            Band = 4, Rarity = "Epic",      Income = 1500,   Odds = 35, Shape = "Lizard", Size = 1.1, Body = Color3.fromRGB(200, 210, 225), Accent = Color3.fromRGB(120, 130, 150), Tail = "Short" },
	{ Id = "PolarBear",   Name = "Polar Bear",      Band = 4, Rarity = "Epic",      Income = 2200,   Odds = 12, Shape = "Quad",   Size = 1.5, Body = Color3.fromRGB(250, 250, 255), Accent = Color3.fromRGB(60, 60, 70),    Ears = "Up", Tail = "Short" },
	{ Id = "Yeti",        Name = "Yeti",            Band = 4, Rarity = "Legendary", Income = 4000,   Odds = 3, Shape = "Biped",  Size = 1.5, Body = Color3.fromRGB(235, 245, 255), Accent = Color3.fromRGB(120, 190, 255), Horns = true, Fluffy = true },
	-- Volcano
	{ Id = "Salamander",  Name = "Lava Salamander", Band = 5, Rarity = "Epic",      Income = 9000,   Odds = 50, Shape = "Lizard", Size = 1,   Body = Color3.fromRGB(255, 110, 50),  Accent = Color3.fromRGB(255, 220, 60),  Tail = "Long" },
	{ Id = "MagmaCrab",   Name = "Magma Crab",      Band = 5, Rarity = "Epic",      Income = 13000,  Odds = 35, Shape = "Bug",    Size = 1.1, Body = Color3.fromRGB(230, 80, 60),   Accent = Color3.fromRGB(255, 170, 50),  Claws = true },
	{ Id = "FireGolem",   Name = "Fire Golem",      Band = 5, Rarity = "Legendary", Income = 22000,  Odds = 12, Shape = "Biped",  Size = 1.6, Body = Color3.fromRGB(190, 100, 80),  Accent = Color3.fromRGB(255, 160, 40) },
	{ Id = "Phoenix",     Name = "Phoenix",         Band = 5, Rarity = "Mythic",    Income = 50000,  Odds = 1, Shape = "Bird",   Size = 1.3, Body = Color3.fromRGB(255, 120, 40),  Accent = Color3.fromRGB(255, 220, 60),  Wings = true, Tail = "Long" },
	-- Cloud
	{ Id = "CloudSheep",  Name = "Cloud Sheep",     Band = 6, Rarity = "Legendary", Income = 90000,  Odds = 45, Shape = "Quad",   Size = 1.1, Body = Color3.fromRGB(255, 255, 255), Accent = Color3.fromRGB(150, 190, 255), Fluffy = true, Ears = "Floppy", Tail = "Short" },
	{ Id = "CloudBunny",  Name = "Cloud Bunny",     Band = 6, Rarity = "Legendary", Income = 120000, Odds = 35, Shape = "Quad",   Size = 0.9, Body = Color3.fromRGB(235, 245, 255), Accent = Color3.fromRGB(255, 170, 210), Ears = "Up", Tail = "Bushy" },
	{ Id = "ThunderBird", Name = "Thunder Bird",    Band = 6, Rarity = "Legendary", Income = 180000, Odds = 15, Shape = "Bird",   Size = 1.2, Body = Color3.fromRGB(90, 140, 255),  Accent = Color3.fromRGB(255, 230, 60),  Wings = true, Tail = "Long" },
	{ Id = "StarPony",    Name = "Star Pony",       Band = 6, Rarity = "Mythic",    Income = 300000, Odds = 4, Shape = "Quad",   Size = 1.2, Body = Color3.fromRGB(255, 200, 240), Accent = Color3.fromRGB(150, 110, 255), Mane = true, Horns = true, Tail = "Long" },
	{ Id = "SkyDragon",   Name = "Sky Dragon",      Band = 6, Rarity = "Mythic",    Income = 600000, Odds = 1, Shape = "Quad",   Size = 1.6, Body = Color3.fromRGB(120, 210, 255), Accent = Color3.fromRGB(255, 255, 255), Wings = true, Horns = true, Tail = "Long" },
}

-- What happens after a castle breaks (like Throw Food For Animals):
-- the critter pops out where the castle stood, the camera sits low and close
-- and slowly pulls back, its name types in at the bottom with sparkles,
-- tap -> white flash -> you're at your pen holding it. Walk in and press PLACE.
Config.CritterRelease = {
	RevealDelay = 0.6, -- seconds after the castle breaks before the critter pops out
	PopSeconds = 0.35, -- the pop-in (grows from small with a little overshoot)
	CameraStart = 6, -- camera distance from the critter at first (times the critter's size)
	CameraEnd = 11, -- ...slowly pulling back to this
	CameraPullSeconds = 3,
	TextDelay = 0.8, -- seconds after the pop before the name starts typing in
	TypeSeconds = 0.05, -- per letter
	TapAfter = 0.6, -- can't tap to continue sooner than this after the text starts (no accidental skips)
	FlashSeconds = 0.2, -- white flash in (and twice this to fade out)
	ShowOdds = true, -- show "1 in 40" on the card (your luck included)
	CarryScale = 0.6, -- size of the critter in your hands (times its normal size)
	CarryMaxSize = 1.1, -- ...but never bigger than this (Giant critters)
	AnnounceFrom = "Mythic", -- this rarity and higher post a server-wide message
}

----------------------------------------------------------------------
-- PEN AND INCOME (M3)
----------------------------------------------------------------------
Config.Pen = {
	StartSlots = 10,
	ExpandSlots = 2, -- each "Expand Pen" buys this many slots
	ExpandBasePrice = 150, -- first expansion
	ExpandPriceGrowth = 2.2, -- each expansion costs this many times the last
	MaxSlots = 30,
	MaxOwned = 60, -- most critters one player can own (pen + in hand + picked up).
	-- A catch beyond MaxOwned is sold straight away.
	SellSeconds = 30, -- selling a critter pays this many seconds of its income
	WalkSpeed = 4, -- critters wandering in the pen (studs per second)
	TagDistance = 60, -- how far away the "$X/s" tag over each critter shows (studs)
	PlaceSlack = 2, -- you can tap to place this many studs outside the fence and still count as inside
	TapText = "TAP TO PLACE!", -- shows once you walk into your pen carrying a critter; tap a spot to put it there
}

Config.Income = {
	TickSeconds = 1, -- pay income this often
	OfflineCapHours = 4, -- income keeps running while you're away, up to this long
	OfflineMinSeconds = 60, -- away for less than this: no "Welcome back" card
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
}

-- Screen panels (My Critters, critter card)
Config.UI = {
	HeaderA = Color3.fromRGB(235, 70, 200), -- panel header: magenta...
	HeaderB = Color3.fromRGB(140, 70, 235), -- ...to purple
	Panel = Color3.fromRGB(255, 250, 240),
	Row = Color3.fromRGB(242, 234, 255),
	Close = Color3.fromRGB(235, 55, 60),
	Green = Color3.fromRGB(90, 210, 70),
	Blue = Color3.fromRGB(60, 160, 255),
	Red = Color3.fromRGB(235, 70, 60),
	ActionCooldown = 0.25, -- seconds between button presses (no tap spamming)
}

----------------------------------------------------------------------
-- LEADERBOARDS (on the cliff behind the spawn; filled in M5)
-- MostCritters = critters caught in total (ever). TopMoney = money right now.
-- BiggestHit = your longest shot ever, in studs (how far it would fly with no
--   castle or valley end in the way), so it keeps growing with Crank Power.
-- Suffix = text after the number on the board.
----------------------------------------------------------------------
Config.Leaderboards = {
	{ Id = "MostCritters", Title = "MOST CRITTERS", Header = Color3.fromRGB(255, 140, 40), Suffix = "" },
	{ Id = "TopMoney",     Title = "TOP MONEY",     Header = Color3.fromRGB(80, 200, 70),  Suffix = "" },
	{ Id = "BiggestHit",   Title = "BIGGEST HIT",   Header = Color3.fromRGB(170, 90, 230), Suffix = " studs" },
}
Config.LeaderboardRows = 10
Config.LeaderboardTiming = {
	ShowSeconds = 3, -- the boards redraw this often (players in this server update live)
	FetchSeconds = 60, -- fetch the all-time top players (every server) this often
	SaveSeconds = 120, -- send each player's scores to the all-time boards this often
	StoreName = "SiegeEngine_LB_v1", -- change the name to start the boards fresh
}

----------------------------------------------------------------------
-- ONBOARDING GUIDE (M5)
-- Short quest text at the top middle, yellow arrows on the ground and a yellow
-- marker over the target. No pop-ups. Each step disappears once done.
-- Steps, in order: fire twice (both Perfect), place your critter, train to
-- level LevelGoal, fire again and reach band ReachBand, buy ball BallGoal,
-- buy crank station StationGoal. {n}, {goal}, {have}, {price} and {name} get
-- filled in.
----------------------------------------------------------------------
Config.Guide = {
	Enabled = true,
	FireShots = 2, -- step 1: fire this many times (the free Perfect shots)
	LevelGoal = 3, -- step 3: train to this Crank level
	ReachBand = 2, -- step 4: reach this band (2 = Forest)
	BallGoal = 2, -- step 5: buy this wrecking ball (2 = Iron Ball)
	StationGoal = 2, -- step 6: buy this crank station (2 = Iron Crank)
	Texts = {
		Fire = "Fire your slingshot! ({n}/{goal})",
		-- (placing your critter: the critter screen's own "Place your critter" shows, the guide adds the arrows)
		Train = "Train your Crank Power! (Level {n}/{goal})",
		Reach = "Fire again and reach {name}!",
		EarnBall = "Earn {price} for the {name} ({have}/{price})", -- shown until you can afford it
		BuyBall = "Buy the {name}",
		EarnStation = "Earn {price} for the {name} ({have}/{price})",
		BuyStation = "Buy the {name}",
	},
	CheckSeconds = 0.4, -- the server checks each player's step this often

	-- how it looks
	TextY = 0.085, -- quest text: share of the screen from the top
	ArrowSpacing = 5, -- studs between the chevrons on the ground
	ArrowCount = 10, -- most chevrons shown at once
	ArrowStart = 4, -- first chevron this far in front of you
	ArrowSpeed = 6, -- how fast they slide toward the target (studs per second)
	ArrowSize = 3, -- chevron size (studs)
	ArriveDistance = 9, -- arrows and marker hide when you're this close to the target
	MarkerHeight = 5, -- marker floats this far above the top of the target
	Color = Color3.fromRGB(255, 215, 40),
}

----------------------------------------------------------------------
-- CRITTER INDEX (M5): every critter, grouped by zone. Missing ones show as
-- dark silhouettes with "???". Opened from the blue book button (left side).
----------------------------------------------------------------------
Config.Index = {
	PerRow = 4, -- cards per row
	CardHeight = 150, -- pixels
	Silhouette = Color3.fromRGB(40, 35, 60), -- colour of critters you haven't caught yet
	ShowRarityOfMissing = true, -- show the rarity tag on silhouettes (so players know what to hunt)
}

----------------------------------------------------------------------
-- FRIEND BOOST (M5, from the HUD section): +10% income for each friend in
-- your server. Shown under your money once a friend is in the server.
----------------------------------------------------------------------
Config.FriendBoost = {
	PerFriend = 0.10, -- 0.10 = +10% income per friend
	MaxFriends = 5, -- counts at most this many friends (a server holds 6 players)
	CheckSeconds = 10, -- how often the server re-checks who is friends with whom
}

-- Left side buttons (M5)
Config.Hud = {
	ButtonSize = 86, -- Index and Shop buttons (pixels, before shrinking on small screens)
	SmallScreenHeight = 700, -- screens shorter than this shrink the side buttons...
	MinButtonScale = 0.7, -- ...down to this size at most
	ShopOpen = false, -- the Shop is filled in M8; until then its button says "Soon"
}

return Config
