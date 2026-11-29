"""More plants (2026-11-18): the 116 new plants of zones 3-20, before they go into Config.

Selim's plan is in Design/More plants and rarities 2026-11-18.md:
- zone 3 has 8 plants, zone 4 has 9 ... zones 10-20 have 15.
- a mix: about half of a zone's new plants slot in between today's plants ("B"),
  the rest go on top as rarer chase plants ("T"). Odd counts give the extra one to the top.
- every plant in a zone gets its own rarity (8 new rarities between Infinite and Secret).
- in zones 18-20 the Secret plant stays the very rarest, so the top plants go just below it.

Each entry: (zone, Id, Name, where, after, Body, Accent, look)
  where  "B" = in between, slotted after today's plant number `after` (1 = commonest .. 7 = rarest)
         "T" = on top (after = order among the top ones, 1 = least rare)
  Body / Accent = the plant's two colours (RGB). No purple (UI and art rule).
  look   zones 3-6: (PlantKind, Crown) from Config.PlantArt (the S3/S11 kit);
         zones 7-20: a short note for the Blender model in tools/s20_plant_models.py.
Ids never change once a player can own the plant.
"""

# Where the in-between plants go, by how many a zone gets (after today's plant number)
BETWEEN_SLOTS = {1: (4,), 2: (2, 5), 3: (2, 4, 6), 4: (1, 3, 5, 6)}

ROSTER = [
    # 3 CACTUS DESERT (+1: 1 on top)
    (3, "MirageMarigold", "Mirage Marigold", "T", 1, (255, 200, 80), (60, 220, 210), ("Sunflower", "Prism")),

    # 4 TROPIC JUNGLE (+2: 1 between, 1 on top)
    (4, "PineapplePirate", "Pineapple Pirate", "B", 4, (255, 205, 50), (60, 190, 80), ("Cone", "Spikes")),
    (4, "RafflesiaRajah", "Rafflesia Rajah", "T", 1, (235, 70, 60), (255, 235, 200), ("Lotus", "Spots")),

    # 5 FROST PEAKS (+3: 1 between, 2 on top)
    (5, "HollyHopper", "Holly Hopper", "B", 4, (40, 170, 90), (235, 50, 60), ("Cluster", "Sprig")),
    (5, "NorthstarNarcissus", "Northstar Narcissus", "T", 1, (230, 245, 255), (120, 200, 255), ("Star", "Crystal")),
    (5, "BlizzardBaroness", "Blizzard Baroness", "T", 2, (190, 235, 255), (255, 255, 255), ("Orchid", "Crown")),

    # 6 LAVA GARDENS (+4: 2 between, 2 on top)
    (6, "AshenArtichoke", "Ashen Artichoke", "B", 2, (150, 150, 140), (255, 140, 40), ("Rosette", "Thorns")),  # 2026-11-19: Cone/Spikes was Pineapple Pirate's look
    (6, "LavaburstLychee", "Lavaburst Lychee", "B", 5, (240, 60, 50), (255, 220, 80), ("Berry", "Droplets")),
    (6, "GeyserGourd", "Geyser Gourd", "T", 1, (255, 120, 30), (250, 250, 250), ("Melon", "Cloud")),
    (6, "MagmaheartMonarch", "Magmaheart Monarch", "T", 2, (255, 80, 40), (255, 215, 60), ("Lotus", "Wings")),

    # 7 SKY GARDEN (+5: 2 between, 3 on top)
    (7, "KiteKiwi", "Kite Kiwi", "B", 2, (140, 210, 70), (255, 110, 90), "kiwi head with a diamond kite on a string that sways"),
    (7, "BalloonBloom", "Balloon Bloom", "B", 5, (255, 90, 90), (255, 225, 60), "hot-air-balloon flower with a little basket, bobs"),
    (7, "ZephyrZinnia", "Zephyr Zinnia", "T", 1, (255, 170, 60), (130, 220, 255), "zinnia whose petals spin like a propeller"),
    (7, "StratosStrelitzia", "Stratos Strelitzia", "T", 2, (255, 140, 30), (60, 160, 255), "bird-of-paradise crest with cloud wings that flap"),
    (7, "SkyshipSovereign", "Skyship Sovereign", "T", 3, (255, 215, 90), (90, 190, 255), "airship balloon crown with spinning rear propeller and a flag"),

    # 8 AUTUMN ORCHARD (+6: 3 between, 3 on top)
    (8, "PersimmonPip", "Persimmon Pip", "B", 2, (255, 130, 40), (90, 160, 60), "round persimmon with a four-leaf cap"),
    (8, "HaybaleHazel", "Haybale Hazel", "B", 4, (240, 200, 90), (150, 95, 50), "hay-bale body with hazelnuts on top"),
    (8, "CornucopiaCob", "Cornucopia Cob", "B", 6, (255, 210, 60), (200, 120, 50), "corn cob in a horn of plenty, husks wave"),
    (8, "LanternleafLord", "Lanternleaf Lord", "T", 1, (255, 150, 30), (255, 230, 120), "gourd lantern head that glows, swinging leaf lanterns"),
    (8, "ScarecrowSunflower", "Scarecrow Sunflower", "T", 2, (255, 200, 40), (200, 90, 50), "sunflower in a straw hat on a scarecrow cross, crows' feathers"),
    (8, "HarvestHeartwood", "Harvest Heartwood", "T", 3, (230, 120, 40), (255, 200, 60), "big orchard tree crown full of apples and falling leaves"),

    # 9 CORAL LAGOON (+7: 3 between, 4 on top)
    (9, "UrchinBud", "Urchin Bud", "B", 2, (255, 110, 120), (255, 220, 120), "spiky sea urchin ball"),
    (9, "StarfishSprout", "Starfish Sprout", "B", 4, (255, 150, 60), (255, 235, 180), "starfish head with dotted arms that wave"),
    (9, "BubblekelpBard", "Bubblekelp Bard", "B", 6, (60, 200, 130), (180, 240, 255), "kelp strands with rising bubbles and a shell lute"),
    (9, "LighthouseLily", "Lighthouse Lily", "T", 1, (255, 255, 255), (240, 70, 70), "striped lighthouse lily with a turning light"),
    (9, "ClamshellCountess", "Clamshell Countess", "T", 2, (255, 190, 200), (255, 250, 230), "giant clam that opens to show a pearl"),
    (9, "WhirlpoolWaterlily", "Whirlpool Waterlily", "T", 3, (40, 190, 220), (255, 255, 255), "waterlily on a spinning ring of water"),
    (9, "LeviathanLotus", "Leviathan Lotus", "T", 4, (30, 170, 200), (255, 215, 80), "huge lotus with a sea-serpent coil around it"),

    # 10 CANDY CANYON (+8: 4 between, 4 on top)
    (10, "JellybeanJumper", "Jellybean Jumper", "B", 1, (255, 90, 120), (120, 230, 120), "jellybean body with a bean sprout"),
    (10, "DonutDaisy", "Donut Daisy", "B", 3, (255, 200, 150), (255, 120, 180), "donut flower with sprinkles"),
    (10, "TaffyTwister", "Taffy Twister", "B", 5, (255, 170, 210), (120, 220, 255), "twisted taffy spiral that turns"),
    (10, "CupcakeClover", "Cupcake Clover", "B", 6, (255, 140, 180), (255, 245, 230), "cupcake with clover leaves and a cherry"),
    (10, "GingerbreadGuardian", "Gingerbread Guardian", "T", 1, (205, 130, 70), (255, 255, 255), "gingerbread head with icing trim and gumdrop buttons"),
    (10, "SundaeSultan", "Sundae Sultan", "T", 2, (255, 230, 200), (240, 70, 90), "three-scoop sundae crown with a cherry and wafers"),
    (10, "BonbonBaron", "Bonbon Baron", "T", 3, (150, 90, 60), (255, 205, 60), "wrapped bonbon crown with twisting wrapper ends"),
    (10, "ConfectionColossus", "Confection Colossus", "T", 4, (255, 130, 190), (255, 225, 80), "candy castle crown with lollipop towers that spin"),

    # 11 BLOSSOM HILLS (+8)
    (11, "MatchaMuffin", "Matcha Muffin", "B", 1, (140, 200, 100), (255, 240, 220), "matcha tea bush in a teacup"),
    (11, "FanFern", "Fan Fern", "B", 3, (255, 140, 160), (255, 230, 120), "paper folding-fan leaves that flutter"),
    (11, "BonsaiBuddy", "Bonsai Buddy", "B", 5, (90, 170, 80), (170, 110, 70), "tiny bonsai tree crown on a tray"),
    (11, "OrigamiOrchid", "Origami Orchid", "B", 6, (255, 255, 255), (255, 120, 140), "folded paper-crane orchid"),
    (11, "PagodaPeony", "Pagoda Peony", "T", 1, (255, 150, 170), (230, 60, 60), "stacked pagoda roof crown with peonies"),
    (11, "ToriiTulip", "Torii Tulip", "T", 2, (240, 70, 50), (255, 230, 220), "tulip under a red torii gate"),
    (11, "DragonKiteDahlia", "Dragon Kite Dahlia", "T", 3, (255, 90, 60), (255, 215, 60), "dahlia with a dragon kite tail that waves"),
    (11, "HanamiEmpress", "Hanami Empress", "T", 4, (255, 180, 200), (255, 235, 150), "cherry tree crown with petal shower and lanterns"),

    # 12 CRYSTAL CLIFFS (+8)
    (12, "AmberAcorn", "Amber Acorn", "B", 1, (255, 170, 40), (150, 95, 50), "acorn of amber glass"),
    (12, "RubyRadish", "Ruby Radish", "B", 3, (230, 40, 70), (100, 220, 120), "faceted ruby radish"),
    (12, "EmeraldElf", "Emerald Elf", "B", 5, (40, 200, 110), (220, 255, 240), "emerald cluster with an elf-cap spire"),
    (12, "JadeJuniper", "Jade Juniper", "B", 6, (90, 210, 150), (255, 215, 90), "jade pine tiers"),
    (12, "ChandelierChrysanthemum", "Chandelier Chrysanthemum", "T", 1, (230, 250, 255), (255, 215, 90), "chrysanthemum of hanging crystals that sway"),
    (12, "KaleidoCrown", "Kaleido Crown", "T", 2, (90, 220, 255), (255, 120, 160), "kaleidoscope crown of coloured shards that turns"),
    (12, "PrismPinnacle", "Prism Pinnacle", "T", 3, (200, 245, 255), (255, 240, 120), "tall crystal spire with orbiting prisms"),
    (12, "DiamondDynasty", "Diamond Dynasty", "T", 4, (240, 252, 255), (120, 210, 255), "great diamond crown with a ring of gems"),

    # 13 RAINBOW FALLS (+8)
    (13, "PuddlePansy", "Puddle Pansy", "B", 1, (255, 210, 80), (90, 190, 255), "pansy in a puddle with ripples"),
    (13, "RainbootRadish", "Rainboot Radish", "B", 3, (255, 90, 90), (255, 225, 60), "radish wearing a yellow rain boot"),
    (13, "DropletDaffodil", "Droplet Daffodil", "B", 5, (255, 230, 70), (120, 210, 255), "daffodil trumpet with dripping drops"),
    (13, "SpectrumSprout", "Spectrum Sprout", "B", 6, (255, 140, 60), (90, 220, 140), "sprout with a seven-stripe leaf fan"),
    (13, "GoldPotPoppy", "Gold Pot Poppy", "T", 1, (240, 60, 50), (255, 205, 40), "poppy growing out of a pot of gold coins"),
    (13, "WaterwheelWillow", "Waterwheel Willow", "T", 2, (110, 200, 120), (90, 190, 255), "willow with a turning waterwheel"),
    (13, "SevenfoldSovereign", "Sevenfold Sovereign", "T", 3, (255, 255, 255), (255, 200, 60), "seven-band rainbow arch crown"),
    (13, "RainbowBridgeBloom", "Rainbow Bridge Bloom", "T", 4, (255, 120, 140), (120, 230, 255), "bloom with a rainbow bridge and falling water"),

    # 14 CLOCKWORK GARDEN (+8)
    (14, "BoltBud", "Bolt Bud", "B", 1, (200, 200, 210), (255, 190, 60), "bud with a bolt-head and nut collar"),
    (14, "WindupWallflower", "Windup Wallflower", "B", 3, (255, 150, 70), (210, 170, 90), "wallflower with a turning wind-up key"),
    (14, "HourglassHosta", "Hourglass Hosta", "B", 5, (90, 190, 110), (255, 220, 120), "hosta leaves around a flipping hourglass"),
    (14, "CuckooClover", "Cuckoo Clover", "B", 6, (110, 200, 90), (190, 130, 70), "cuckoo-clock house crown with a popping bird"),
    (14, "GyroGardenia", "Gyro Gardenia", "T", 1, (255, 250, 235), (210, 170, 90), "gardenia inside spinning gyroscope rings"),
    (14, "SteamworkSunflower", "Steamwork Sunflower", "T", 2, (255, 205, 50), (200, 140, 70), "brass sunflower with turning gear petals and steam"),
    (14, "OrreryOak", "Orrery Oak", "T", 3, (90, 170, 80), (230, 190, 100), "oak crown with an orrery of orbiting brass planets"),
    (14, "ChronoColossus", "Chrono Colossus", "T", 4, (230, 190, 100), (120, 220, 255), "giant clock-face crown with moving hands"),

    # 15 STORM PLATEAU (+8)
    (15, "SparkplugSprout", "Sparkplug Sprout", "B", 1, (230, 230, 240), (255, 220, 60), "spark plug sprout with a zap"),
    (15, "WindsockWildflower", "Windsock Wildflower", "B", 3, (255, 120, 60), (255, 255, 255), "wildflower with a striped windsock"),
    (15, "HailstoneHops", "Hailstone Hops", "B", 5, (160, 220, 120), (230, 245, 255), "hop cones with ice pellets"),
    (15, "RaincoatRose", "Raincoat Rose", "B", 6, (240, 60, 70), (255, 220, 60), "rose in a yellow raincoat hood"),
    (15, "LightningRodLily", "Lightning Rod Lily", "T", 1, (255, 240, 120), (200, 140, 70), "lily on a copper lightning rod with bolts"),
    (15, "TornadoTulip", "Tornado Tulip", "T", 2, (200, 225, 240), (255, 230, 80), "tulip in a spinning funnel"),
    (15, "SupercellSequoia", "Supercell Sequoia", "T", 3, (90, 160, 90), (255, 240, 120), "tall sequoia with a storm cloud crown"),
    (15, "StormeyeSovereign", "Stormeye Sovereign", "T", 4, (120, 200, 255), (255, 235, 90), "calm sun eye in a ring of spinning clouds and bolts"),

    # 16 GOLDEN RUINS (+8)
    (16, "CoinClover", "Coin Clover", "B", 1, (90, 190, 80), (255, 205, 40), "clover with gold coin leaves"),
    (16, "AmphoraAloe", "Amphora Aloe", "B", 3, (215, 120, 70), (255, 220, 120), "aloe in an amphora pot"),
    (16, "MosaicMoss", "Mosaic Moss", "B", 5, (110, 200, 140), (255, 205, 60), "mossy mound of mosaic tiles"),
    (16, "TorchbearerTulip", "Torchbearer Tulip", "B", 6, (255, 150, 40), (255, 220, 100), "tulip holding a flaming torch"),
    (16, "PharaohFern", "Pharaoh Fern", "T", 1, (255, 210, 60), (60, 140, 230), "fern with a striped pharaoh headdress"),
    (16, "SphinxSunflower", "Sphinx Sunflower", "T", 2, (240, 200, 120), (255, 215, 40), "sunflower with sphinx paws and a sandstone mane"),
    (16, "ThroneThistle", "Throne Thistle", "T", 3, (255, 205, 40), (230, 60, 70), "thistle seated on a golden throne"),
    (16, "ElDoradoElder", "El Dorado Elder", "T", 4, (255, 215, 60), (90, 210, 150), "golden tree crown with dangling treasure"),

    # 17 MOON MEADOW (+8)
    (17, "MoondewMushroom", "Moondew Mushroom", "B", 1, (210, 225, 245), (255, 240, 160), "pale mushroom with dew drops"),
    (17, "StardustSprout", "Stardust Sprout", "B", 3, (180, 220, 255), (255, 245, 180), "sprout scattering star dust"),
    (17, "CrescentClover", "Crescent Clover", "B", 5, (140, 220, 170), (255, 240, 150), "clover leaves shaped like crescents"),
    (17, "NightlightLily", "Nightlight Lily", "B", 6, (255, 245, 200), (150, 210, 255), "lily with a glowing nightlight bulb"),
    (17, "MoonwellMagnolia", "Moonwell Magnolia", "T", 1, (245, 248, 255), (130, 200, 255), "magnolia on a stone moon well"),
    (17, "SilverglowSequoia", "Silverglow Sequoia", "T", 2, (200, 215, 235), (255, 245, 200), "silver sequoia with glowing tiers"),
    (17, "LunarLotus", "Lunar Lotus", "T", 3, (255, 250, 230), (120, 190, 255), "lotus cradling a full moon"),
    (17, "MoonforgeMonarch", "Moonforge Monarch", "T", 4, (230, 240, 255), (255, 210, 80), "crown of orbiting moon phases"),

    # 18 ASTEROID REEF (+8; the top ones sit just below the Secret plant)
    (18, "RocketRhubarb", "Rocket Rhubarb", "B", 1, (240, 70, 90), (120, 210, 120), "rhubarb rocket with fins and a flame"),
    (18, "SatelliteSunflower", "Satellite Sunflower", "B", 3, (255, 210, 50), (200, 210, 225), "sunflower satellite with solar panels"),
    (18, "MoonrockMelon", "Moonrock Melon", "B", 5, (160, 170, 185), (100, 230, 160), "cratered melon"),
    (18, "AstroAloe", "Astro Aloe", "B", 6, (100, 220, 170), (220, 235, 255), "aloe in a space helmet"),
    (18, "GalaxyGardenia", "Galaxy Gardenia", "T", 1, (60, 120, 230), (255, 240, 180), "gardenia with a swirling galaxy disc"),
    (18, "SupernovaSunflower", "Supernova Sunflower", "T", 2, (255, 190, 40), (255, 255, 255), "sunflower bursting with star rays"),
    (18, "ConstellationCrown", "Constellation Crown", "T", 3, (90, 160, 255), (255, 250, 210), "crown of linked stars that twinkle"),
    (18, "StarforgeSovereign", "Starforge Sovereign", "T", 4, (255, 150, 50), (120, 210, 255), "forge-heart star crown with orbiting comets"),

    # 19 DREAMLAND (+8; the top ones sit just below the Secret plant)
    (19, "TeddyTulip", "Teddy Tulip", "B", 1, (210, 150, 100), (255, 200, 210), "tulip with teddy-bear ears"),
    (19, "SheepcountSprout", "Sheepcount Sprout", "B", 3, (250, 250, 250), (255, 200, 120), "fluffy sheep sprout hopping a fence"),
    (19, "NightcapNettle", "Nightcap Nettle", "B", 5, (120, 200, 255), (255, 230, 100), "nettle wearing a striped nightcap"),
    (19, "MusicboxMarigold", "Music Box Marigold", "B", 6, (255, 190, 80), (255, 140, 170), "marigold on a turning music box"),
    (19, "DreamcatcherDahlia", "Dreamcatcher Dahlia", "T", 1, (255, 170, 190), (130, 220, 255), "dahlia in a dreamcatcher hoop with feathers"),
    (19, "CradleMagnolia", "Cradle Magnolia", "T", 2, (255, 235, 210), (255, 200, 90), "magnolia in a crescent-moon cradle that rocks"),
    (19, "StorybookSequoia", "Storybook Sequoia", "T", 3, (110, 200, 130), (255, 225, 120), "tree crown on an open storybook with flipping pages"),
    (19, "SandmanSovereign", "Sandman Sovereign", "T", 4, (255, 220, 120), (120, 190, 255), "sleepy crown with swirling golden sand"),

    # 20 GENESIS GROVE (+8; the top ones sit just below The First Seed)
    (20, "Mossling", "Mossling", "B", 1, (110, 200, 90), (200, 170, 110), "soft moss lump with a sprout"),
    (20, "Dawnroot", "Dawnroot", "B", 3, (255, 180, 110), (120, 210, 90), "root bulb glowing with sunrise"),
    (20, "SaplingSentinel", "Sapling Sentinel", "B", 5, (100, 200, 90), (255, 215, 90), "sapling with a bark shield and leaf crest"),
    (20, "LifespringLily", "Lifespring Lily", "B", 6, (130, 230, 200), (255, 245, 200), "lily rising from a little spring"),
    (20, "EdenEmpress", "Eden Empress", "T", 1, (255, 200, 210), (110, 210, 100), "flower crown of every zone's blossom"),
    (20, "SunseedSovereign", "Sunseed Sovereign", "T", 2, (255, 210, 60), (255, 255, 230), "golden seed sun with rays"),
    (20, "Grovefather", "Grovefather", "T", 3, (120, 180, 80), (255, 215, 90), "ancient tree crown with a beard of vines"),
    (20, "CradleOfLife", "Cradle of Life", "T", 4, (255, 230, 150), (120, 230, 140), "huge bloom holding a glowing world-seed"),
]

# Plants per zone after the change (zones 1-2 unchanged)
PLANTS_PER_ZONE = {z: 7 for z in (1, 2)}
PLANTS_PER_ZONE.update({3: 8, 4: 9, 5: 10, 6: 11, 7: 12, 8: 13, 9: 14})
PLANTS_PER_ZONE.update({z: 15 for z in range(10, 21)})


def check():
    """The roster matches Selim's plan."""
    ids = [r[1] for r in ROSTER]
    assert len(ids) == len(set(ids)) == 116, len(ids)
    for z in range(3, 21):
        rows = [r for r in ROSTER if r[0] == z]
        k = PLANTS_PER_ZONE[z] - 7
        assert len(rows) == k, (z, len(rows), k)
        b = [r for r in rows if r[3] == "B"]
        t = [r for r in rows if r[3] == "T"]
        assert len(b) == k // 2 and len(t) == k - k // 2, (z, len(b), len(t))
        assert tuple(r[4] for r in b) == BETWEEN_SLOTS.get(len(b), ()), z
        assert [r[4] for r in t] == list(range(1, len(t) + 1)), z
    return True


if __name__ == "__main__":
    print("roster ok" if check() else "roster bad")
