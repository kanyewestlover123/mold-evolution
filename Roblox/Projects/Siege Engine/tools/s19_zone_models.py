"""S19 zone art for zones 7-20, authored as studded blocks (the S11 way).

Plain Python: defines every model and writes assets/s19/zones.json.
tools/s19_blender_zones.py imports this inside Blender to render the contact sheets,
and tools/s19_export_zones.py turns the JSON into src/ReplicatedStorage/ZoneArtData.lua.

Coordinates are Roblox studs: Y up, the model's front is -Z, the ground is y = 0
(floating models are placed higher by Config.ZoneArt, not here).
Each piece: n name, s size, p position, r rotation (radians, CFrame.Angles order),
c colour (RGB), f flags (s smooth, i ice, w water, b bubble, g glass), g anim group.
Each model can also carry anim (spin, bob, sway, breathe, zap) and emit (particles) lists.
"""
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 's19'

models = {}
meta = {}
zone_of = {}
current = None
current_zone = None

TAU = math.tau


def begin(name, zone):
    global current
    current = name
    models[name] = []
    meta[name] = {'anim': [], 'emit': []}
    zone_of[name] = zone


def box(n, size, at, color, rot=(0, 0, 0), flags='', g=None):
    piece = {'n': n, 's': [round(max(v, 0.2), 3) for v in size], 'p': [round(v, 3) for v in at],
             'r': [round(v, 5) for v in rot], 'c': list(color), 'f': flags}
    if g:
        piece['g'] = g
    models[current].append(piece)


def octo(n, w, h, at, color, flags='', g=None):
    """Octagonal column: two boxes, one turned 45 degrees. `at` is the centre."""
    box(n, (w, h, w * 0.72), at, color, flags=flags, g=g)
    box(n, (w * 0.72, h, w), at, color, flags=flags, g=g)


def voxball(n, r, c, color, layers=7, flags='', g=None, squash=1.0, colors=None):
    """A chunky voxel ball: stacked plus-shaped layers (3 boxes each)."""
    t = 2 * r * squash / layers
    for k in range(layers):
        h = -r + (k + 0.5) * 2 * r / layers
        rr = math.sqrt(max(r * r - h * h, (r * 0.18) ** 2))
        y = c[1] + h * squash
        col = colors[k % len(colors)] if colors else color
        box(n, (2 * rr * 0.93, t, rr * 1.05), (c[0], y, c[2]), col, flags=flags, g=g)
        box(n, (rr * 1.05, t, 2 * rr * 0.93), (c[0], y, c[2]), col, flags=flags, g=g)
        box(n, (rr * 1.62, t, rr * 1.62), (c[0], y, c[2]), col, flags=flags, g=g)


def arc(n, R, thick, depth, center, color, segs, a0=0.0, a1=math.pi, flags='', g=None):
    """Boxes along an arc in the XY plane (faces -Z), from angle a0 to a1."""
    seg_len = 2 * R * math.sin((a1 - a0) / segs / 2) * 1.12
    for k in range(segs):
        a = a0 + (k + 0.5) * (a1 - a0) / segs
        x, y = center[0] + math.cos(a) * R, center[1] + math.sin(a) * R
        col = color[k % len(color)] if isinstance(color, list) else color
        box(n, (seg_len, thick, depth), (x, y, center[2]), col, (0, 0, a + math.pi / 2), flags, g)


def ring(n, count, radius, y, size, color, phase=0.0, g=None, flags=''):
    for k in range(count):
        a = phase + k * TAU / count
        box(n, size, (math.cos(a) * radius, y, math.sin(a) * radius), color, (0, -a, 0), flags, g)


def anim(group, kind, **kw):
    a = {'g': group, 'kind': kind}
    a.update(kw)
    meta[current]['anim'].append(a)


def emit(kind, at, size, **kw):
    e = {'kind': kind, 'at': list(at), 'size': list(size)}
    e.update(kw)
    meta[current]['emit'].append(e)


def lighter(c, k):
    return tuple(int(round(v + (255 - v) * k)) for v in c)


def darker(c, k):
    return tuple(int(round(v * (1 - k))) for v in c)


WHITE = (255, 255, 255)
CLOUD = (248, 251, 255)
CLOUD_SHADE = (222, 234, 248)
GRASS = (110, 210, 70)
GRASS_LIGHT = (150, 228, 95)
DIRT = (165, 110, 65)
DIRT_DARK = (135, 88, 52)
WOOD = (196, 140, 78)
WOOD_DARK = (150, 98, 52)
GOLD = (255, 205, 55)
GOLD_LIGHT = (255, 232, 130)
STONE = (190, 192, 200)
STONE_DARK = (160, 162, 172)
RED = (230, 70, 60)
YELLOW = (255, 220, 60)
SKY = (120, 195, 255)
INK = (50, 55, 70)
PINK = (255, 150, 200)


def small_tree(cx, cz, base, leaf, leaf_top, scale=1.0, g=None):
    s = scale
    box('Trunk', (1.4 * s, 4 * s, 1.4 * s), (cx, base + 2 * s, cz), WOOD_DARK, g=g)
    box('Leaves', (5 * s, 3.4 * s, 5 * s), (cx, base + 5.4 * s, cz), leaf, g=g)
    box('LeavesTop', (3.2 * s, 2 * s, 3.2 * s), (cx, base + 7.6 * s, cz), leaf_top, g=g)


# =====================================================================================
# 7 SKY GARDEN: floating grass islands over a cloud channel, balloons, a cloud castle
# =====================================================================================
Z = 7


def floating_island():
    begin('FloatingIsland', Z)
    box('Grass', (16, 2.4, 13), (0, 0, 0), GRASS, g='all')
    box('GrassEdge', (16.6, 0.8, 13.6), (0, -1.2, 0), darker(GRASS, 0.12), g='all')
    box('Dirt', (13, 3, 10.5), (0, -2.9, 0), DIRT, g='all')
    box('Dirt', (9, 3, 7), (0.6, -5.6, -0.4), DIRT_DARK, g='all')
    box('Dirt', (4.4, 2.6, 3.6), (1, -8.2, -0.6), DIRT, g='all')
    box('Root', (1, 3, 1), (-4, -5.5, 3), GRASS_LIGHT, g='all')
    box('Root', (1, 4, 1), (3.5, -6.5, -2.5), GRASS_LIGHT, g='all')
    small_tree(-3.5, 1.5, 1.2, (95, 205, 70), GRASS_LIGHT, 1.0, 'all')
    for x, z, c in ((3, -3, PINK), (4.5, 2, YELLOW), (1, 3.5, WHITE)):
        box('Flower', (1.2, 1, 1.2), (x, 1.7, z), c, g='all')
    anim('all', 'bob', amp=1.6, speed=0.7)


def hot_air_balloon():
    begin('HotAirBalloon', Z)
    stripes = [RED, WHITE, YELLOW, WHITE, RED, (90, 190, 255), WHITE, RED, YELLOW]
    voxball('Balloon', 7.5, (0, 16, 0), RED, layers=9, colors=stripes, g='all')
    box('Skirt', (5, 1.6, 5), (0, 7.6, 0), RED, g='all')
    box('Basket', (4, 3, 4), (0, 1.5, 0), WOOD, g='all')
    box('BasketRim', (4.5, 0.6, 4.5), (0, 3.1, 0), WOOD_DARK, g='all')
    for x, z in ((-1.8, -1.8), (1.8, -1.8), (-1.8, 1.8), (1.8, 1.8)):
        box('Rope', (0.25, 4.6, 0.25), (x, 5.4, z), (120, 90, 60), flags='s', g='all')
    box('Burner', (1.4, 0.8, 1.4), (0, 4.4, 0), (110, 110, 120), g='all')
    anim('all', 'bob', amp=3, speed=0.45)


def cloud_puff():
    begin('CloudPuff', Z)
    box('Puff', (12, 4.5, 8), (0, 2.25, 0), CLOUD)
    box('Puff', (7, 4, 6), (-3.5, 5.5, 0.5), CLOUD)
    box('Puff', (6, 3.4, 6), (3.2, 5, -0.4), CLOUD)
    box('Puff', (4, 2.6, 4), (0, 7.8, 0), WHITE)
    box('Shade', (11, 0.6, 7.4), (0, 0.3, 0), CLOUD_SHADE, flags='s')


def sky_flower():
    begin('SkyFlower', Z)
    box('Stem', (0.8, 6, 0.8), (0, 3, 0), (90, 190, 80))
    box('Leaf', (3, 0.5, 1.2), (1.4, 2.5, 0), (110, 210, 90), (0, 0, 0.4))
    box('Petals', (4.4, 1, 4.4), (0, 6.4, 0), (170, 220, 255))
    box('Petals', (3, 1, 6), (0, 6.5, 0), (140, 205, 255))
    box('Petals', (6, 1, 3), (0, 6.5, 0), (140, 205, 255))
    box('Middle', (1.8, 1.2, 1.8), (0, 7.2, 0), YELLOW)


def cloud_tuft():
    begin('CloudTuft', Z)
    box('Puff', (3.6, 1.6, 2.6), (0, 0.8, 0), CLOUD)
    box('Puff', (2, 1.4, 2), (0.6, 1.9, 0.2), WHITE)


def cloud_castle():
    begin('CloudCastle', Z)
    wall = (245, 248, 255)
    trim = (200, 220, 250)
    roof = (90, 170, 255)
    # cloud base
    for x, z, w in ((-30, 0, 24), (0, -4, 30), (30, 0, 24), (-14, 8, 20), (14, 8, 20)):
        box('CloudBase', (w, 7, 16), (x, 3.5, z), CLOUD)
    box('CloudBase', (70, 3, 20), (0, 1.5, 0), CLOUD_SHADE)
    # gate wall with an open arch
    box('Wall', (14, 40, 10), (-15, 27, 0), wall)
    box('Wall', (14, 40, 10), (15, 27, 0), wall)
    box('Lintel', (16, 14, 10), (0, 40, 0), wall)
    arc('Arch', 8, 2.4, 10.6, (0, 26, 0), trim, 7, 0, math.pi)
    for x in (-8.2, 8.2):
        box('ArchSide', (1.6, 19, 10.6), (x, 16.5, 0), trim)
    box('Door', (14, 26, 1), (0, 20, 3.5), (140, 200, 255))
    for k in range(7):
        box('Merlon', (3.4, 4, 10.6), (-19 + k * 6.3, 49, 0), wall)
    box('WallTrim', (44, 1.6, 10.8), (0, 46.4, 0), trim)
    # two round towers with stepped blue roofs and gold flags
    for side in (-1, 1):
        x = side * 27
        octo('Tower', 14, 62, (x, 37, 0), wall)
        octo('TowerBand', 15, 2, (x, 22, 0), trim)
        octo('TowerBand', 15, 2, (x, 50, 0), trim)
        for k, w in enumerate((17, 13, 9, 5.5, 2.5)):
            octo('Roof', w, 5, (x, 70.5 + k * 5, 0), roof if k % 2 == 0 else lighter(roof, 0.25))
        box('FlagPole', (0.6, 9, 0.6), (x, 99, 0), (230, 230, 235))
        box('Flag', (6, 3.6, 0.4), (x + side * 3.2, 101.5, 0), GOLD, g='flag%d' % (side + 1))
        for y in (32, 44, 56):
            box('Window', (3, 5, 0.6), (x, y, -7.4), (120, 190, 255))
    for side in (-1, 1):
        anim('flag%d' % (side + 1), 'sway', axis='Y', pivot=[side * 27, 101.5, 0], amp=0.35, speed=2.2)


def sky_island():
    begin('SkyIsland', Z)
    box('Grass', (70, 6, 46), (0, 0, 0), GRASS)
    box('GrassEdge', (72, 2, 48), (0, -3, 0), darker(GRASS, 0.12))
    for k, (w, d) in enumerate(((60, 38), (46, 30), (30, 20), (14, 10))):
        box('Dirt', (w, 7, d), (k * 1.5, -7.5 - k * 7, -k), DIRT if k % 2 == 0 else DIRT_DARK)
    for x, z, s in ((-22, 8, 2.4), (-8, -10, 2), (14, 10, 2.6), (24, -8, 2)):
        small_tree(x, z, 3, (95, 205, 70), GRASS_LIGHT, s)
    # waterfall off the front edge
    box('Stream', (8, 1, 20), (6, 3.2, -14), (120, 205, 255), flags='w')
    box('Fall', (8, 70, 2), (6, -32, -24), (130, 210, 255), flags='w')
    box('FallFoam', (9, 2, 3), (6, 2.5, -24), WHITE)
    emit('mist', (6, -60, -24), (14, 4, 4))


for fn in (floating_island, hot_air_balloon, cloud_puff, sky_flower, cloud_tuft, cloud_castle, sky_island):
    fn()

# =====================================================================================
# 8 AUTUMN ORCHARD: orange and red trees, haystacks, pumpkins, a red barn and windmill
# =====================================================================================
Z = 8
ORANGE = (245, 140, 45)
AUTUMN_RED = (225, 75, 50)
AUTUMN_YELLOW = (255, 195, 60)
STRAW = (242, 203, 115)
STRAW_DARK = (214, 168, 86)


def autumn_tree(name, leaf, leaf2, top):
    begin(name, Z)
    box('Trunk', (2.6, 10, 2.6), (0, 5, 0), WOOD_DARK)
    box('Branch', (4, 1, 1), (2.2, 8, 0), WOOD_DARK, (0, 0, 0.5))
    box('Leaves', (11, 6, 11), (0, 12.5, 0), leaf)
    box('LeavesUnder', (9.5, 1, 9.5), (0, 9.3, 0), darker(leaf, 0.15))
    for x, z, s in ((-4.6, 0.6, 6), (4.6, -0.5, 6), (0, 4.6, 6.2), (0.5, -4.6, 5.8)):
        box('Lobe', (s, 4.2, s), (x, 12, z), leaf2)
    box('LeavesTop', (7, 4, 7), (0.6, 16.6, -0.4), top)
    box('Sunlit', (4.4, 0.7, 4.4), (0.6, 18.9, -0.4), lighter(top, 0.35))
    for at in ((-5, 7.5, 2), (3, 7.8, -3), (5, 7.2, 3)):
        box('Apple', (1.3, 1.3, 1.3), at, AUTUMN_RED)
    emit('leaves', (0, 11, 0), (12, 4, 12), color=list(leaf), rate=1.2)


def haystack():
    begin('Haystack', Z)
    box('Bale', (8, 4, 5), (0, 2, 0), STRAW)
    box('Bale', (8, 4, 5), (0, 2, 5.4), STRAW_DARK)
    box('Bale', (8, 4, 5), (0, 6, 2.7), STRAW)
    for z in (0, 5.4):
        for x in (-2.5, 2.5):
            box('Twine', (0.4, 4.1, 5.1), (x, 2, z), (190, 120, 60), flags='s')
    box('Pitchfork', (0.4, 7, 0.4), (4.6, 3.5, -2.6), WOOD, (0, 0, -0.25))


def pumpkin_patch():
    begin('PumpkinPatch', Z)
    box('Patch', (14, 0.6, 8), (0, 0.3, 0), (150, 100, 60), flags='s')
    for x, z, s in ((-4.5, -1, 1.2), (0.5, 1.5, 1.5), (5, -1.5, 1)):
        box('Pumpkin', (3.6 * s, 2.6 * s, 3.4 * s), (x, 0.6 + 1.3 * s, z), ORANGE)
        box('Pumpkin', (2.4 * s, 2.8 * s, 3.8 * s), (x, 0.6 + 1.4 * s, z), (255, 160, 60))
        box('Stem', (0.6, 1.2, 0.6), (x, 0.6 + 2.9 * s, z), (90, 140, 60))
        box('Leaf', (2, 0.4, 1.4), (x + 1.4 * s, 0.9, z + 1.2), (90, 175, 70))


def scarecrow():
    begin('Scarecrow', Z)
    box('Post', (0.8, 11, 0.8), (0, 5.5, 0), WOOD_DARK)
    box('Arms', (9, 0.8, 0.8), (0, 8, 0), WOOD_DARK)
    box('Shirt', (4, 4.2, 2), (0, 7.4, 0), (90, 150, 230))
    box('Patch', (1.4, 1.4, 0.2), (-0.8, 6.8, -1.1), AUTUMN_RED, flags='s')
    for side in (-1, 1):
        box('Sleeve', (2.8, 1.6, 1.6), (side * 3.2, 8, 0), (90, 150, 230))
        box('Straw', (0.8, 1.4, 1), (side * 4.9, 7.6, 0), STRAW)
    box('Head', (2.6, 2.6, 2.4), (0, 10.8, 0), STRAW)
    box('HatBrim', (4.4, 0.4, 4.4), (0, 12.2, 0), (160, 110, 60))
    box('Hat', (2.6, 2, 2.6), (0, 13.3, 0), (160, 110, 60))
    for x in (-0.6, 0.6):
        box('Eye', (0.5, 0.5, 0.2), (x, 11.2, -1.25), INK, flags='s')


def leaf_pile():
    begin('LeafPile', Z)
    box('Leaves', (4, 1, 3), (0, 0.5, 0), ORANGE)
    box('Leaves', (2.4, 0.8, 2), (0.6, 1.3, 0.3), AUTUMN_RED)
    box('Leaves', (1.4, 0.6, 1.4), (-1, 1.1, -0.6), AUTUMN_YELLOW)


def red_barn():
    begin('RedBarn', Z)
    barn = (215, 60, 50)
    trim = WHITE
    roof = (120, 85, 70)
    box('Wall', (34, 22, 26), (0, 11, 0), barn)
    for x in (-17.2, 17.2):
        box('Corner', (1.4, 22, 26.6), (x, 11, 0), trim)
    box('Base', (35, 1.6, 27), (0, 0.8, 0), (150, 150, 155))
    # stepped gable roof (the S11 voxel way)
    for k in range(7):
        w = 26 - k * 3.6
        box('Roof', (37, 2.4, max(w, 2)), (0, 23 + k * 2.2, 0), roof if k % 2 == 0 else darker(roof, 0.12))
    box('RoofRidge', (37.4, 1.2, 2), (0, 38.6, 0), trim)
    # big doors with the white X
    box('DoorFrame', (14, 16, 0.6), (0, 8, -13.3), trim)
    box('Door', (12.4, 14.6, 0.6), (0, 8, -13.5), darker(barn, 0.1))
    box('DoorX', (0.9, 18.5, 0.4), (0, 8, -13.9), trim, (0, 0, 0.71))
    box('DoorX', (0.9, 18.5, 0.4), (0, 8, -13.9), trim, (0, 0, -0.71))
    box('Loft', (6, 5, 0.6), (0, 30, -13.3), trim)
    box('LoftDoor', (4.8, 4, 0.6), (0, 30, -13.5), (110, 75, 55))
    for x in (-11, 11):
        box('Window', (4, 4, 0.6), (x, 13, -13.3), trim)
        box('Pane', (3, 3, 0.6), (x, 13, -13.5), (150, 210, 255))
    # windmill beside the barn
    wx = 26
    for k in range(6):
        w = 7 - k * 0.8
        box('Tower', (w, 8, w), (wx, 4 + k * 8, 6), WOOD if k % 2 == 0 else WOOD_DARK)
    box('Hub', (3, 3, 3), (wx, 50, 2), (90, 90, 100))
    for k in range(4):
        a = k * math.pi / 2
        box('Blade', (2.6, 20, 0.6), (wx + math.cos(a + math.pi / 2) * 11, 50 + math.sin(a + math.pi / 2) * 11, 0.6), WHITE, (0, 0, a), g='blades')
        box('BladeEdge', (0.6, 20, 0.7), (wx + math.cos(a + math.pi / 2) * 11 + math.cos(a) * 1.6, 50 + math.sin(a + math.pi / 2) * 11 + math.sin(a) * 1.6, 0.6), AUTUMN_RED, (0, 0, a), g='blades')
    anim('blades', 'spin', axis='Z', pivot=[wx, 50, 0.6], speed=1.1)
    # a few haybales and a pumpkin at the doors
    box('Bale', (6, 3, 4), (-12, 1.5, -17), STRAW)
    box('Bale', (6, 3, 4), (-12, 4.5, -17), STRAW_DARK)
    box('Pumpkin', (3, 2.4, 3), (10, 1.2, -16.5), ORANGE)


def great_maple():
    begin('GreatMaple', Z)
    box('Trunk', (12, 60, 12), (0, 30, 0), WOOD_DARK)
    box('TrunkLight', (8, 58, 12.4), (-2, 30, 0), WOOD)
    for x, z, r in ((-9, 0, 0), (9, 0, 0), (0, -9, 1.57), (0, 9, 1.57)):
        box('Root', (8, 6, 6), (x, 3, z), WOOD_DARK, (0, r, 0))
    for side in (-1, 1):
        box('Branch', (24, 5, 5), (side * 13, 58, 0), WOOD_DARK, (0, 0, side * 0.45))
    layers = ((80, 18, 60, ORANGE), (64, 16, 76, AUTUMN_RED), (46, 14, 90, AUTUMN_YELLOW), (24, 10, 101, ORANGE))
    for w, h, y, col in layers:
        box('Canopy', (w, h, w * 0.85), (0, y, 0), col)
        box('Canopy', (w * 0.8, h * 0.9, w), (2, y + 1, 0), lighter(col, 0.12))
    box('Sunlit', (14, 2, 14), (2, 107, 0), lighter(AUTUMN_YELLOW, 0.4))
    emit('leaves', (0, 66, 0), (80, 20, 70), color=list(ORANGE), rate=4)


for fn in (lambda: autumn_tree('AutumnTree', ORANGE, (255, 165, 60), AUTUMN_YELLOW),
           lambda: autumn_tree('RedMaple', AUTUMN_RED, (240, 100, 70), ORANGE),
           haystack, pumpkin_patch, scarecrow, leaf_pile, red_barn, great_maple):
    fn()

# =====================================================================================
# 9 CORAL LAGOON: turquoise water, white sand, pink and orange coral, a giant clam
# =====================================================================================
Z = 9
CORAL_PINK = (255, 120, 150)
CORAL_ORANGE = (255, 150, 70)
TURQ = (60, 215, 220)
SAND = (255, 236, 190)


def coral_branch():
    begin('CoralBranch', Z)
    box('Base', (3, 2, 3), (0, 1, 0), darker(CORAL_PINK, 0.1))
    box('Stalk', (1.6, 7, 1.6), (0, 4.5, 0), CORAL_PINK)
    for side, h, ang in ((-1, 4, 0.5), (1, 5.5, -0.55), (-1, 7, 0.35)):
        box('Arm', (1.3, 5, 1.3), (side * 1.8, h + 1.5, 0.2 * side), CORAL_PINK, (0, 0, ang))
        box('Tip', (1.6, 1, 1.6), (side * 3.2, h + 3.7, 0.2 * side), lighter(CORAL_PINK, 0.4))
    box('Tip', (2, 1.2, 2), (0, 8.6, 0), lighter(CORAL_PINK, 0.4))


def coral_fan():
    begin('CoralFan', Z)
    box('Stem', (1, 2.5, 1), (0, 1.25, 0), darker(CORAL_ORANGE, 0.15))
    for k, (w, y) in enumerate(((5, 3.5), (7, 5), (8, 6.5), (7, 8), (5, 9.3))):
        box('Fan', (w, 1.5, 0.7), (0, y, 0), CORAL_ORANGE if k % 2 == 0 else lighter(CORAL_ORANGE, 0.2))
    box('Dots', (6, 0.5, 0.8), (0, 6.5, -0.1), (255, 220, 160), flags='s')


def seashell():
    begin('Seashell', Z)
    shell = (255, 215, 200)
    for k in range(5):
        w = 5 - k * 0.8
        box('Ridge', (w, 1.2, 4.5 - k * 0.6), (k * 0.4, 0.6 + k * 1.0, 0), shell if k % 2 == 0 else (250, 180, 170))
    box('Lip', (2, 1, 1), (2.6, 0.5, -1.6), (255, 240, 230))


def starfish():
    begin('Starfish', Z)
    for k in range(5):
        a = k * TAU / 5
        box('Arm', (2.6, 0.5, 0.9), (math.cos(a) * 1.2, 0.25, math.sin(a) * 1.2), CORAL_ORANGE, (0, -a, 0))
    box('Middle', (1.4, 0.7, 1.4), (0, 0.35, 0), (255, 190, 110))


def tide_pool():
    begin('TidePool', Z)
    box('Rim', (16, 1.2, 10), (0, 0.6, 0), SAND)
    box('Water', (14, 0.4, 8), (0, 1.25, 0), TURQ, flags='w')
    box('Deep', (8, 0.2, 4), (0.5, 1.3, 0), (40, 180, 210), flags='w')
    for x, z in ((-6.5, 3.5), (6, -3.6), (5.5, 4)):
        box('Rock', (2.4, 1.8, 2), (x, 1, z), (230, 220, 200))


def giant_clam():
    begin('GiantClam', Z)
    shell = (255, 200, 210)
    shell2 = (250, 170, 190)
    box('Sand', (50, 2, 26), (0, 1, 0), SAND)
    # lower shell: ribbed bowl
    for k in range(9):
        x = -20 + k * 5
        h = 9 - abs(k - 4) * 1.2
        box('LowerRib', (4.6, h, 20), (x, 2 + h / 2, 0), shell if k % 2 == 0 else shell2)
    # upper shell: tilted open like an arch, ribs fanning
    for k in range(9):
        a = math.pi * (0.1 + 0.8 * k / 8)
        x, y = math.cos(a) * 21, 10 + math.sin(a) * 24
        box('UpperRib', (5.6, 3.4, 18), (x, y, 5), shell if k % 2 == 0 else shell2, (0, 0, a - math.pi / 2))
    box('Hinge', (10, 6, 6), (0, 9, 11), darker(shell2, 0.1))
    voxball('Pearl', 5.5, (0, 16.5, -1), (250, 248, 255), layers=6)
    box('PearlShine', (2, 2, 0.6), (-1.6, 19, -6), WHITE, flags='s')
    emit('sparkle', (0, 17, -1), (10, 10, 10), rate=3)


def lighthouse():
    begin('Lighthouse', Z)
    box('Rock', (34, 8, 30), (0, 4, 0), (215, 205, 190))
    box('Rock', (24, 6, 22), (3, 10, 1), (230, 222, 205))
    for k in range(8):
        w = 16 - k * 1.0
        octo('Tower', w, 11, (0, 18.5 + k * 11, 0), RED if k % 2 == 0 else WHITE)
    octo('Gallery', 15, 2, (0, 107, 0), (210, 215, 225))
    for k in range(8):
        a = k * TAU / 8
        box('Rail', (0.6, 3, 0.6), (math.cos(a) * 7, 109.5, math.sin(a) * 7), WHITE)
    octo('Lamp', 8, 7, (0, 111.5, 0), (255, 240, 150), flags='g')
    octo('Cap', 10, 3, (0, 116.5, 0), RED)
    octo('Cap', 5, 3, (0, 119.5, 0), RED)
    box('Spike', (0.8, 5, 0.8), (0, 123.5, 0), GOLD)
    box('Door', (4, 7, 1), (0, 16.5, -8.2), WOOD_DARK)


for fn in (coral_branch, coral_fan, seashell, starfish, tide_pool, giant_clam, lighthouse):
    fn()

# =====================================================================================
# 10 CANDY CANYON: lollipop trees, gumdrop rocks, candy canes, a candy-cane gate
# =====================================================================================
Z = 10
CANDY_PINK = (255, 130, 190)
MINT = (130, 235, 200)
LEMON = (255, 230, 90)
CHOC = (125, 75, 50)
CREAM = (255, 245, 230)


def lollipop(name, a, b):
    begin(name, Z)
    box('Stick', (1, 12, 1), (0, 6, 0), CREAM)
    for k, w in enumerate((10, 8, 6, 4, 2)):
        box('Swirl', (w, w, 1.6), (0, 16, 0), a if k % 2 == 0 else b, (0, 0, k * 0.35))
    box('Ribbon', (3, 1.2, 1.8), (0, 11.4, 0), (255, 90, 120))


def gumdrop():
    begin('Gumdrop', Z)
    cols = [CANDY_PINK, MINT, LEMON]
    for i, (x, z, s) in enumerate(((-2.5, 0, 1.2), (3, 1, 1), (0.5, -3, 0.8))):
        c = cols[i]
        box('Drop', (4.6 * s, 2 * s, 4.6 * s), (x, 1 * s, z), c)
        box('Drop', (3.4 * s, 1.6 * s, 3.4 * s), (x, 2.8 * s, z), lighter(c, 0.15))
        box('Drop', (2 * s, 1.2 * s, 2 * s), (x, 4.2 * s, z), lighter(c, 0.3))
        box('Sugar', (0.6, 0.4, 0.6), (x - 0.8 * s, 3.7 * s, z - 1.2 * s), WHITE, flags='s')


def candy_cane():
    begin('CandyCane', Z)
    for k in range(7):
        box('Shaft', (1.8, 2, 1.8), (0, 1 + k * 2, 0), RED if k % 2 == 0 else WHITE)
    for k in range(5):
        a = math.pi * k / 4
        box('Hook', (1.8, 2, 1.8), (2.2 - math.cos(a) * 2.2, 14 + math.sin(a) * 2.2, 0), RED if k % 2 == 0 else WHITE, (0, 0, -a))


def cupcake():
    begin('Cupcake', Z)
    for x in (-2.4, -0.8, 0.8, 2.4):
        box('Wrapper', (1.6, 3.6, 6), (x, 1.8, 0), (255, 170, 200) if int(x * 10) % 3 else (255, 200, 220))
    box('Cake', (6.6, 1, 6.6), (0, 4, 0), (220, 160, 110))
    box('Frosting', (7, 1.8, 7), (0, 5.2, 0), CREAM)
    box('Frosting', (5.4, 1.6, 5.4), (0, 6.8, 0), (255, 225, 240))
    box('Frosting', (3.4, 1.4, 3.4), (0, 8.2, 0), CREAM)
    voxball('Cherry', 1.3, (0, 9.8, 0), (235, 50, 70), layers=3)
    for x, z, c in ((-2, -2.8, MINT), (2.4, -2.4, LEMON), (2.8, 1.6, CANDY_PINK)):
        box('Sprinkle', (0.8, 0.4, 0.3), (x, 6.2, z), c, flags='s')


def candy_bit():
    begin('CandyBit', Z)
    box('Candy', (2, 1.2, 2), (0, 0.6, 0), CANDY_PINK)
    box('Wrap', (0.8, 0.8, 1.2), (1.4, 0.6, 0), WHITE)
    box('Wrap', (0.8, 0.8, 1.2), (-1.4, 0.6, 0), WHITE)


def candy_gate():
    begin('CandyGate', Z)
    box('Ground', (60, 2, 18), (0, 1, 0), (255, 225, 240))
    for side in (-1, 1):
        x = side * 20
        for k in range(16):
            box('Cane', (5, 3.6, 5), (x, 4 + k * 3.6, 0), RED if k % 2 == 0 else WHITE)
        for k in range(9):
            a = math.pi * k / 8
            cx = x - side * 10
            box('Hook', (5, 3.8, 5), (cx + side * math.cos(a) * 10, 60 + math.sin(a) * 10, 0), RED if k % 2 == 0 else WHITE, (0, 0, side * (math.pi / 2 - a)))
        for k, c in enumerate((CANDY_PINK, MINT, LEMON)):
            box('Gumdrop', (7 - k * 1.8, 3, 7 - k * 1.8), (x + side * 7, 3.5 + k * 3, -4), c)
    # big swirl lollipop sign in the middle
    box('SignStick', (1.6, 14, 1.6), (0, 52, 0), CREAM)
    for k, w in enumerate((18, 14.5, 11, 7.5, 4)):
        box('SignSwirl', (w, w, 2), (0, 64, -0.5), CANDY_PINK if k % 2 == 0 else WHITE, (0, 0, k * 0.4), g='swirl')
    anim('swirl', 'spin', axis='Z', pivot=[0, 64, -0.5], speed=0.6)


def ice_cream_tower():
    begin('IceCreamTower', Z)
    cone = (225, 165, 95)
    for k in range(10):
        w = 6 + k * 3.2
        box('Cone', (w, 7, w), (0, 3.5 + k * 7, 0), cone if k % 2 == 0 else darker(cone, 0.1))
    box('ConeRim', (38, 3, 38), (0, 72, 0), (240, 190, 120))
    for i, (col, y, r) in enumerate(((CREAM, 84, 19), (MINT, 106, 16), (CANDY_PINK, 125, 13))):
        voxball('Scoop', r, (0, y, 0), col, layers=6)
        box('Drip', (4, 6, 2), (r * 0.6, y - r * 0.7, -r * 0.6), col)
    box('Sauce', (16, 3, 16), (0, 136, 0), CHOC)
    voxball('Cherry', 4, (0, 142, 0), (235, 50, 70), layers=4)
    box('CherryStem', (0.8, 6, 0.8), (1, 148, 0), (90, 150, 60), (0, 0, -0.3))


for fn in (lambda: lollipop('Lollipop', CANDY_PINK, WHITE), lambda: lollipop('MintPop', MINT, WHITE),
           gumdrop, candy_cane, cupcake, candy_bit, candy_gate, ice_cream_tower):
    fn()

# =====================================================================================
# 11 BLOSSOM HILLS: pink blossom trees, koi ponds, stone lanterns, bamboo, a hill tower
# =====================================================================================
Z = 11
BLOSSOM = (255, 175, 205)
BLOSSOM2 = (255, 205, 225)
BAMBOO = (130, 205, 90)


def blossom_tree():
    begin('BlossomTree', Z)
    box('Trunk', (2.2, 8, 2.2), (0, 4, 0), (120, 80, 60))
    box('Branch', (6, 1.2, 1.2), (2.6, 8.4, 0), (120, 80, 60), (0, 0, 0.45))
    box('Branch', (5, 1.1, 1.1), (-2.4, 8.8, 0.4), (120, 80, 60), (0, 0, -0.5))
    for x, z, s, y, c in ((0, 0, 9, 11.5, BLOSSOM), (-4.5, 1, 6, 11, BLOSSOM2), (4.8, -0.6, 6.4, 11.4, BLOSSOM2),
                          (0.4, 4.4, 5.6, 10.6, BLOSSOM), (0, -4.2, 5.4, 11, BLOSSOM), (0.6, 0, 5, 14.6, BLOSSOM2)):
        box('Blossom', (s, 3.6, s), (x, y, z), c)
    box('Sunlit', (3, 0.6, 3), (0.6, 16.4, 0), (255, 235, 245))
    emit('petals', (0, 11, 0), (10, 3, 10), color=list(BLOSSOM), rate=1.5)


def stone_lantern():
    begin('StoneLantern', Z)
    box('Base', (3.4, 1, 3.4), (0, 0.5, 0), STONE_DARK)
    box('Post', (1.4, 4, 1.4), (0, 3, 0), STONE)
    box('Shelf', (3, 0.8, 3), (0, 5.4, 0), STONE_DARK)
    box('Light', (2.2, 2.2, 2.2), (0, 6.9, 0), (255, 235, 160))
    for x, z in ((-0.9, -0.9), (0.9, -0.9), (-0.9, 0.9), (0.9, 0.9)):
        box('Corner', (0.5, 2.3, 0.5), (x, 6.9, z), STONE)
    box('Roof', (4.2, 0.8, 4.2), (0, 8.4, 0), STONE_DARK)
    box('Roof', (2.4, 0.8, 2.4), (0, 9.2, 0), STONE)
    box('Knob', (0.8, 0.8, 0.8), (0, 10, 0), STONE_DARK)


def bamboo_clump():
    begin('BambooClump', Z)
    for i, (x, z, h) in enumerate(((0, 0, 16), (-1.8, 1, 13), (1.6, 1.4, 14), (0.6, -1.8, 11))):
        box('Cane', (1, h, 1), (x, h / 2, z), BAMBOO if i % 2 == 0 else lighter(BAMBOO, 0.15))
        for y in (h * 0.3, h * 0.62, h * 0.9):
            box('Node', (1.25, 0.35, 1.25), (x, y, z), darker(BAMBOO, 0.2), flags='s')
        box('Leaf', (3, 0.3, 0.8), (x + 1.3, h - 1, z), (100, 190, 80), (0, i * 1.1, -0.3))


def koi_pond():
    begin('KoiPond', Z)
    box('Stones', (16, 1.2, 11), (0, 0.6, 0), STONE)
    box('Water', (14, 0.5, 9), (0, 1.3, 0), (90, 200, 230), flags='w')
    for x, z, c, a in ((-3, 1, (255, 140, 50), 0.3), (2.5, -1.5, WHITE, -0.8), (3, 2.4, (255, 120, 60), 1.6)):
        box('Koi', (2.2, 0.4, 0.8), (x, 1.5, z), c, (0, a, 0), flags='s', g='fish')
        box('Spot', (0.8, 0.45, 0.6), (x, 1.55, z), (240, 70, 50), (0, a, 0), flags='s', g='fish')
    for x, z in ((-5, -2.6), (5.5, 3), (-4.5, 3.4)):
        box('LilyPad', (2.2, 0.2, 2.2), (x, 1.6, z), (100, 190, 80), flags='s')
    box('Rock', (3, 2.4, 2.6), (6.6, 1.2, -4), STONE_DARK)
    anim('fish', 'spin', axis='Y', pivot=[0, 1.5, 0], speed=0.5)


def petal_patch():
    begin('PetalPatch', Z)
    box('Petals', (3, 0.3, 2.4), (0, 0.15, 0), BLOSSOM, flags='s')
    box('Petals', (1.6, 0.3, 1.6), (1.4, 0.2, 1), BLOSSOM2, flags='s')
    box('Grass', (0.6, 1.4, 0.6), (-1, 0.7, -0.6), GRASS)


def hill_tower():
    begin('HillTower', Z)
    wall = (255, 250, 240)
    roof = (230, 100, 120)
    wood = (175, 95, 70)
    for k in range(6):
        box('Hill', (60 - k * 9, 4, 50 - k * 7), (0, 2 + k * 4, 0), GRASS if k % 2 == 0 else GRASS_LIGHT)
    base = 24
    for k in range(5):
        w = 22 - k * 3.4
        y = base + k * 13
        box('Floor', (w, 9, w), (0, y + 4.5, 0), wall)
        for x in (-w / 2, w / 2):
            for z in (-w / 2, w / 2):
                box('Post', (1.4, 9, 1.4), (x, y + 4.5, z), wood)
        box('Window', (w * 0.4, 4, 0.6), (0, y + 5, -w / 2 - 0.2), (255, 220, 150))
        box('Roof', (w + 8, 1.6, w + 8), (0, y + 9.8, 0), roof)
        box('RoofEdge', (w + 10, 1, w + 10), (0, y + 9.2, 0), darker(roof, 0.15))
        box('RoofTop', (w + 3, 1.6, w + 3), (0, y + 11.4, 0), lighter(roof, 0.15))
    box('Spire', (1.6, 12, 1.6), (0, base + 5 * 13 + 6, 0), GOLD)
    for k in range(4):
        box('SpireRing', (3.4 - k * 0.5, 0.8, 3.4 - k * 0.5), (0, base + 66 + k * 2.4, 0), GOLD_LIGHT)
    for side in (-1, 1):
        box('Lantern', (2, 2, 2), (side * 9, base + 8, -9), (255, 235, 160), g='lanterns')
    emit('petals', (0, base + 30, 0), (40, 20, 40), color=list(BLOSSOM), rate=3)


def giant_blossom():
    begin('GiantBlossom', Z)
    box('Trunk', (10, 46, 10), (0, 23, 0), (120, 80, 60))
    for side in (-1, 1):
        box('Branch', (26, 4, 4), (side * 12, 46, 0), (120, 80, 60), (0, 0, side * 0.5))
        box('Branch', (18, 3.4, 3.4), (0, 50, side * 9), (120, 80, 60), (side * 0.5, 0, 0))
    for x, z, s, y, c in ((0, 0, 50, 62, BLOSSOM), (-24, 4, 30, 58, BLOSSOM2), (24, -3, 32, 60, BLOSSOM2),
                          (2, 20, 28, 56, BLOSSOM), (-2, -20, 28, 58, BLOSSOM), (3, 0, 28, 80, BLOSSOM2)):
        box('Canopy', (s, s * 0.45, s), (x, y, z), c)
    box('Sunlit', (14, 2, 14), (3, 87, 0), (255, 240, 248))
    emit('petals', (0, 60, 0), (60, 20, 50), color=list(BLOSSOM), rate=4)


for fn in (blossom_tree, stone_lantern, bamboo_clump, koi_pond, petal_patch, hill_tower, giant_blossom):
    fn()

# =====================================================================================
# 12 CRYSTAL CLIFFS: sunlit pastel crystal spires, white stone, a huge rotating geode
# =====================================================================================
Z = 12
C_BLUE = (170, 225, 255)
C_PINK = (255, 200, 230)
C_MINT = (185, 250, 225)
C_YELLOW = (255, 245, 180)
WHITE_STONE = (240, 240, 245)


def crystal(n, h, w, at, col, tilt=(0, 0, 0), g=None):
    x, y, z = at
    box(n, (w, h, w), (x, y + h / 2, z), col, tilt, flags='i', g=g)
    box(n + 'Tip', (w * 0.6, w * 0.8, w * 0.6), (x + math.sin(tilt[2]) * -h / 2, y + h + w * 0.3, z + math.sin(tilt[0]) * h / 2), lighter(col, 0.4), tilt, flags='i', g=g)


def crystal_spire():
    begin('CrystalSpire', Z)
    box('Base', (8, 2, 7), (0, 1, 0), WHITE_STONE)
    crystal('Crystal', 16, 3.6, (0, 1, 0), C_BLUE)
    crystal('Crystal', 10, 2.6, (-2.6, 1, 0.5), C_PINK, (0, 0, 0.3))
    crystal('Crystal', 8, 2.2, (2.6, 1, -0.6), C_MINT, (0, 0, -0.35))
    emit('sparkle', (0, 10, 0), (6, 14, 6), rate=1.5)


def crystal_cluster():
    begin('CrystalCluster', Z)
    crystal('Crystal', 5, 1.8, (0, 0, 0), C_PINK)
    crystal('Crystal', 3.4, 1.4, (-1.4, 0, 0.6), C_YELLOW, (0, 0, 0.4))
    crystal('Crystal', 3, 1.2, (1.3, 0, -0.4), C_BLUE, (0, 0, -0.45))


def white_stone():
    begin('WhiteStone', Z)
    box('Stone', (7, 4, 5.6), (0, 2, 0), WHITE_STONE)
    box('Stone', (4.4, 2.6, 4), (0.6, 5.2, -0.3), (250, 250, 252))
    box('Vein', (0.6, 3.4, 5.8), (-1.4, 2, 0), C_BLUE, flags='s')


def prism_flower():
    begin('PrismFlower', Z)
    box('Stem', (0.7, 5, 0.7), (0, 2.5, 0), (120, 210, 150))
    for k, c in enumerate((C_BLUE, C_PINK, C_MINT, C_YELLOW)):
        a = k * math.pi / 2
        box('Petal', (1.6, 2.8, 0.8), (math.cos(a) * 1.3, 6, math.sin(a) * 1.3), c, (0, -a, 0.5), flags='i')
    box('Heart', (1.2, 1.2, 1.2), (0, 6, 0), WHITE, flags='i')


def geode():
    begin('Geode', Z)
    for k in range(4):
        box('Pedestal', (34 - k * 6, 5, 34 - k * 6), (0, 2.5 + k * 5, 0), WHITE_STONE if k % 2 == 0 else (225, 228, 238))
    # pre-S24 fix S19-3: the shell was greyish lavender; now a cool blue-grey (no purple)
    voxball('Shell', 20, (0, 46, 0), (195, 207, 222), layers=9, g='geode',
            colors=[(200, 212, 226), (182, 196, 214)])
    # bright crystal faces poking out all round
    for k in range(10):
        a = k * TAU / 10
        y = 46 + math.sin(k * 1.7) * 9
        r = 19
        col = (C_BLUE, C_PINK, C_MINT, C_YELLOW)[k % 4]
        box('Crystal', (6, 6, 9), (math.cos(a) * r, y, math.sin(a) * r), col, (0, -a, 0), flags='i', g='geode')
        box('CrystalTip', (3, 3, 5), (math.cos(a) * (r + 6), y, math.sin(a) * (r + 6)), lighter(col, 0.45), (0, -a, 0), flags='i', g='geode')
    box('CrystalTop', (8, 10, 8), (0, 68, 0), C_BLUE, flags='i', g='geode')
    box('CrystalTop', (4, 5, 4), (0, 75.5, 0), WHITE, flags='i', g='geode')
    anim('geode', 'spin', axis='Y', pivot=[0, 46, 0], speed=0.35)
    emit('sparkle', (0, 46, 0), (40, 40, 40), rate=4)


def crystal_tower():
    begin('CrystalTower', Z)
    box('Base', (30, 8, 26), (0, 4, 0), WHITE_STONE)
    crystal('Crystal', 150, 16, (0, 8, 0), C_BLUE)
    crystal('Crystal', 90, 10, (-11, 8, 2), C_PINK, (0, 0, 0.12))
    crystal('Crystal', 70, 9, (11, 8, -2), C_MINT, (0, 0, -0.14))
    crystal('Crystal', 40, 7, (2, 8, 10), C_YELLOW, (0.18, 0, 0))
    emit('sparkle', (0, 80, 0), (30, 120, 30), rate=4)


for fn in (crystal_spire, crystal_cluster, white_stone, prism_flower, geode, crystal_tower):
    fn()

# =====================================================================================
# 13 RAINBOW FALLS: terraced pools, small rainbows, a seven-colour waterfall
# =====================================================================================
Z = 13
RAINBOW = [(240, 70, 70), (255, 150, 50), (255, 225, 60), (90, 210, 90), (60, 200, 220), (40, 160, 250)]  # last band sky blue: (80, 140, 255) read as violet in Studio
RAINBOW7 = RAINBOW + [(255, 130, 190)]
WATER = (120, 210, 250)


def terrace_pool():
    begin('TerracePool', Z)
    for k in range(3):
        w = 14 - k * 4
        box('Step', (w, 1.6, w * 0.7), (0, 0.8 + k * 1.6, k * 1.2), (235, 230, 220))
        box('Pool', (w - 1.4, 0.3, w * 0.7 - 1.4), (0, 1.7 + k * 1.6, k * 1.2), WATER, flags='w')
    box('Spill', (2.4, 3.2, 0.4), (0, 2.4, -4.2), WATER, flags='w')


def mini_rainbow():
    begin('MiniRainbow', Z)
    for i, c in enumerate(RAINBOW):
        arc('Band', 9 - i * 1.1, 1.1, 1.2, (0, 0, 0), c, 5, 0, math.pi)
    for x in (-9, 9):
        box('Cloud', (5, 3, 4), (x, 1.5, 0), CLOUD)
        box('Cloud', (3, 2, 3), (x + 1, 3.6, 0), WHITE)


def mist_rock():
    begin('MistRock', Z)
    box('Rock', (8, 5, 6), (0, 2.5, 0), (200, 205, 215))
    box('Rock', (5, 3, 4), (1, 6.5, 0.4), (215, 220, 230))
    box('Moss', (6, 0.6, 5), (0.6, 8.2, 0.4), GRASS_LIGHT)
    emit('mist', (0, 4, 0), (8, 3, 6), rate=1)


def water_lily():
    begin('WaterLily', Z)
    box('Pad', (3, 0.25, 3), (0, 0.12, 0), (100, 195, 85), flags='s')
    box('Flower', (1.4, 0.8, 1.4), (0.3, 0.6, 0.2), (255, 200, 230))
    box('Middle', (0.6, 0.6, 0.6), (0.3, 1.1, 0.2), YELLOW)


def seven_falls():
    begin('SevenFalls', Z)
    rock = (215, 220, 230)
    box('Cliff', (64, 90, 22), (0, 45, 10), rock)
    box('CliffTop', (66, 4, 24), (0, 92, 10), GRASS)
    for x, w in ((-26, 10), (24, 14)):
        box('Ledge', (w, 6, 8), (x, 60, -3), lighter(rock, 0.2))
    for i, c in enumerate(RAINBOW7):
        x = -21 + i * 7
        box('Fall', (6.6, 88, 1.6), (x, 46, -1.6), c, flags='w', g='falls')
        box('Lip', (6.8, 2, 4), (x, 91, -0.5), lighter(c, 0.35))
    box('Pool', (70, 1.2, 26), (0, 0.6, -14), WATER, flags='w')
    box('PoolRim', (74, 1, 30), (0, 0.4, -14), (235, 230, 220))
    for x in (-24, -8, 10, 26):
        box('Foam', (6, 1.6, 5), (x, 1.6, -4), WHITE)
    emit('mist', (0, 3, -6), (60, 6, 10), rate=5)


def sky_rainbow():
    begin('SkyRainbow', Z)
    for i, c in enumerate(RAINBOW):
        arc('Band', 150 - i * 7, 7.2, 6, (0, 0, 0), c, 16, 0.0, math.pi)
    for x in (-150, 150):
        box('Cloud', (40, 18, 24), (x, 9, 0), CLOUD)
        box('Cloud', (26, 14, 20), (x + 6, 22, 0), WHITE)


for fn in (terrace_pool, mini_rainbow, mist_rock, water_lily, seven_falls, sky_rainbow):
    fn()

# =====================================================================================
# 14 CLOCKWORK GARDEN: brass gears, toy-block hedges, wind-up flowers, a clock tower
# =====================================================================================
Z = 14
BRASS = (225, 180, 80)
BRASS_DARK = (185, 140, 60)
COPPER = (215, 130, 80)
TOY = [(235, 70, 70), (70, 150, 240), (255, 210, 60), (90, 200, 100)]


def gear(n, R, teeth, at, col, depth=2.0, g=None, plane='XY'):
    x, y, z = at
    for k in range(teeth):
        a = k * TAU / teeth
        if plane == 'XY':
            box(n + 'Tooth', (R * 0.32, R * 0.36, depth), (x + math.cos(a) * R, y + math.sin(a) * R, z), col, (0, 0, a), g=g)
        else:
            box(n + 'Tooth', (R * 0.36, depth, R * 0.32), (x + math.cos(a) * R, y, z + math.sin(a) * R), col, (0, -a, 0), g=g)
    if plane == 'XY':
        box(n, (R * 1.75, R * 1.75, depth), at, col, (0, 0, 0.39), g=g)
        box(n, (R * 1.75, R * 1.75, depth), at, col, g=g)
        box(n + 'Hub', (R * 0.6, R * 0.6, depth + 0.6), at, darker(col, 0.2), g=g)
    else:
        box(n, (R * 1.75, depth, R * 1.75), at, col, (0, 0.39, 0), g=g)
        box(n, (R * 1.75, depth, R * 1.75), at, col, g=g)
        box(n + 'Hub', (R * 0.6, depth + 0.6, R * 0.6), at, darker(col, 0.2), g=g)


def brass_gear():
    begin('BrassGear', Z)
    box('Stand', (3, 7, 3), (0, 3.5, 1.4), BRASS_DARK)
    gear('Gear', 4.2, 10, (0, 7, 0), BRASS, 1.4, g='gear')
    anim('gear', 'spin', axis='Z', pivot=[0, 7, 0], speed=0.9)


def toy_hedge():
    begin('ToyHedge', Z)
    for k in range(4):
        box('Block', (4, 4, 4), (-6 + k * 4, 2, 0), (90, 195, 90) if k % 2 == 0 else (110, 215, 100))
        box('Stud', (1.4, 0.6, 1.4), (-6 + k * 4, 4.3, 0), (130, 225, 120), flags='s')
    box('Block', (4, 4, 4), (-4, 6, 0), (110, 215, 100))
    box('Block', (4, 4, 4), (2, 6, 0), (90, 195, 90))
    for k, c in enumerate(TOY):
        box('Ball', (1.2, 1.2, 1.2), (-6 + k * 4, 3, -2.2), c)


def windup_flower():
    begin('WindUpFlower', Z)
    box('Pot', (3.4, 3, 3.4), (0, 1.5, 0), (70, 150, 240))
    box('Stem', (0.8, 5, 0.8), (0, 5.5, 0), (120, 190, 90))
    for k, c in enumerate(TOY):
        a = k * math.pi / 2
        box('Petal', (2.4, 1, 1.4), (math.cos(a) * 1.6, 8.4, math.sin(a) * 1.6), c, (0, -a, 0), g='petals')
    box('Middle', (1.4, 1.2, 1.4), (0, 8.5, 0), BRASS, g='petals')
    box('KeyShaft', (0.6, 0.6, 2), (0, 2, 2.6), BRASS)
    box('KeyLoop', (3, 2, 0.6), (0, 2, 3.8), BRASS, g='key')
    anim('petals', 'spin', axis='Y', pivot=[0, 8.4, 0], speed=1.2)
    anim('key', 'spin', axis='Z', pivot=[0, 2, 3.8], speed=1.6)


def cog_bit():
    begin('CogBit', Z)
    gear('Cog', 1.2, 6, (0, 0.4, 0), BRASS, 0.8, plane='XZ')


def clock_tower():
    begin('ClockTower', Z)
    wall = (240, 225, 195)
    brick = (210, 120, 80)
    for k in range(4):
        box('Base', (30 - k * 3, 3, 30 - k * 3), (0, 1.5 + k * 3, 0), brick if k % 2 == 0 else wall)
    box('Tower', (20, 70, 20), (0, 47, 0), wall)
    for x in (-10.4, 10.4):
        for z in (-10.4, 10.4):
            box('Corner', (2.4, 70, 2.4), (x, 47, z), brick)
    for y in (30, 50):
        box('Band', (21.4, 2, 21.4), (0, y, 0), BRASS)
    for face in (-1, 1):
        z = face * 10.6
        box('ClockFace', (16, 16, 0.6), (0, 70, z), WHITE)
        box('ClockRim', (18, 18, 0.4), (0, 70, z * 1.002), BRASS)
        for k in range(12):
            a = k * TAU / 12
            box('Tick', (0.9, 1.8 if k % 3 else 2.8, 0.4), (math.cos(a) * 6.6, 70 + math.sin(a) * 6.6, z + face * 0.4), INK, (0, 0, a + math.pi / 2), flags='s')
        g = 'hands%d' % (face + 1)
        box('HourHand', (1.2, 5, 0.4), (0, 72.2, z + face * 0.7), INK, flags='s', g=g + 'h')
        box('MinuteHand', (0.8, 7, 0.4), (0, 73.3, z + face * 0.9), RED, flags='s', g=g + 'm')
        anim(g + 'h', 'spin', axis='Z', pivot=[0, 70, z], speed=0.12 * face)
        anim(g + 'm', 'spin', axis='Z', pivot=[0, 70, z], speed=1.4 * face)
    box('Top', (24, 3, 24), (0, 83.5, 0), brick)
    for k, w in enumerate((20, 15, 10, 5)):
        box('Roof', (w, 5, w), (0, 87.5 + k * 5, 0), (80, 150, 230) if k % 2 == 0 else (110, 175, 245))
    box('Spire', (1, 8, 1), (0, 109, 0), BRASS)
    gear('SideGear', 6, 10, (-10.5, 40, -6), BRASS, 1.6, g='sidegear')
    anim('sidegear', 'spin', axis='Z', pivot=[-10.5, 40, -6], speed=0.7)


def giant_gear():
    begin('GiantGear', Z)
    box('Stand', (16, 70, 14), (0, 35, 6), BRASS_DARK)
    box('Foot', (36, 6, 26), (0, 3, 6), COPPER)
    gear('Gear', 44, 18, (0, 78, 0), BRASS, 6, g='gear')
    for k in range(6):
        a = k * TAU / 6
        box('Spoke', (6, 40, 6.6), (math.cos(a) * 20, 78 + math.sin(a) * 20, 0), BRASS_DARK, (0, 0, a + math.pi / 2), g='gear')
    anim('gear', 'spin', axis='Z', pivot=[0, 78, 0], speed=0.18)


for fn in (brass_gear, toy_hedge, windup_flower, cog_bit, clock_tower, giant_gear):
    fn()

# =====================================================================================
# 15 STORM PLATEAU: sunny mesa, fluffy white thunderheads, lightning rods, wind streamers
# =====================================================================================
Z = 15
MESA = (235, 190, 130)
MESA2 = (220, 160, 110)
METAL = (175, 185, 200)


def lightning_rod():
    begin('LightningRod', Z)
    box('Base', (3, 1.4, 3), (0, 0.7, 0), MESA2)
    box('Pole', (0.7, 12, 0.7), (0, 7, 0), METAL)
    for y in (4, 8, 11):
        box('Coil', (1.6, 0.5, 1.6), (0, y, 0), COPPER, flags='s')
    box('Tip', (1.2, 2, 1.2), (0, 14, 0), COPPER)
    box('Ball', (1.4, 1.4, 1.4), (0, 15.4, 0), YELLOW)


def wind_streamer():
    begin('WindStreamer', Z)
    box('Pole', (0.8, 14, 0.8), (0, 7, 0), WOOD_DARK)
    for k, c in enumerate((RED, YELLOW, (80, 170, 255), (90, 210, 100))):
        box('Ribbon', (6, 1.2, 0.3), (3.2, 13.2 - k * 1.6, 0), c, flags='s', g='ribbons')
    anim('ribbons', 'sway', axis='Y', pivot=[0, 12, 0], amp=0.5, speed=3.2)


def thunder_cloud():
    begin('ThunderCloud', Z)
    box('Puff', (14, 5, 10), (0, 0, 0), CLOUD, g='all')
    box('Puff', (9, 5, 8), (-3, 4, 0.5), WHITE, g='all')
    box('Puff', (8, 4.4, 7), (4, 3.4, -0.5), CLOUD, g='all')
    box('Puff', (5, 3, 5), (0, 7.2, 0), WHITE, g='all')
    box('Under', (12, 1, 8), (0, -2.8, 0), CLOUD_SHADE, flags='s', g='all')
    anim('all', 'bob', amp=1.2, speed=0.6)


def mesa_rock():
    begin('MesaRock', Z)
    box('Rock', (10, 5, 8), (0, 2.5, 0), MESA)
    box('Rock', (7, 4, 6), (0.6, 7, -0.4), MESA2)
    box('Stripe', (10.2, 0.8, 8.2), (0, 4.2, 0), (250, 210, 150), flags='s')
    box('Top', (5, 2, 4.4), (0.4, 10, -0.4), MESA)


def storm_pebble():
    begin('StormPebble', Z)
    box('Pebble', (2.2, 1.2, 1.8), (0, 0.6, 0), MESA2)
    box('Grass', (0.5, 1.4, 0.5), (1.2, 0.7, 0.4), (170, 200, 100))


def lightning_tower():
    begin('LightningTower', Z)
    for k in range(4):
        box('Mesa', (40 - k * 7, 6, 36 - k * 6), (0, 3 + k * 6, 0), MESA if k % 2 == 0 else MESA2)
    box('Tower', (8, 60, 8), (0, 54, 0), METAL)
    for k in range(6):
        box('Coil', (13 - k, 2, 13 - k), (0, 30 + k * 9, 0), COPPER)
    for side in (-1, 1):
        box('Strut', (2, 40, 2), (side * 6, 44, 0), METAL, (0, 0, side * 0.18))
    box('Platform', (14, 2, 14), (0, 85, 0), METAL)
    box('Rod', (2, 12, 2), (0, 92, 0), COPPER)
    voxball('Orb', 4, (0, 101, 0), (255, 230, 90), layers=4, g='orb')
    # the cloud it pulls lightning from (high above)
    for x, y, w in ((-8, 150, 30), (10, 152, 26), (0, 157, 22)):
        box('Cloud', (w, 10, 20), (x, y, 0), CLOUD)
    anim('orb', 'zap', top=[0, 145, 0], bottom=[0, 101, 0], every=10)


def big_thunderhead():
    begin('BigThunderhead', Z)
    for x, y, z, w, h in ((0, 0, 0, 90, 26, ), (-26, 18, 4, 50, 26), (22, 20, -4, 54, 30), (0, 38, 0, 46, 26), (-6, 56, 2, 26, 18)):
        box('Puff', (w, h, w * 0.6), (x, y, z), CLOUD if y % 2 == 0 else WHITE)
    box('Under', (80, 3, 50), (0, -13, 0), CLOUD_SHADE, flags='s')
    box('SunTop', (20, 3, 14), (-4, 66, 2), (255, 250, 230))


for fn in (lightning_rod, wind_streamer, thunder_cloud, mesa_rock, storm_pebble, lightning_tower, big_thunderhead):
    fn()

# =====================================================================================
# 16 GOLDEN RUINS: sandstone ruins in green jungle, gold trim, a giant golden seed
# =====================================================================================
Z = 16
SANDSTONE = (240, 215, 155)
SANDSTONE2 = (225, 195, 135)
JUNGLE = (70, 190, 90)


def ruin_pillar():
    begin('RuinPillar', Z)
    box('Base', (5, 1.6, 5), (0, 0.8, 0), SANDSTONE2)
    box('Column', (3.4, 9, 3.4), (0, 6.1, 0), SANDSTONE)
    box('GoldBand', (3.8, 0.8, 3.8), (0, 3, 0), GOLD)
    box('GoldBand', (3.8, 0.8, 3.8), (0, 9.4, 0), GOLD)
    box('Broken', (3.4, 2, 2), (0.4, 11.6, -0.6), SANDSTONE, (0.2, 0, 0.15))
    box('Vine', (0.5, 7, 0.5), (1.8, 6, -1.6), JUNGLE)
    box('Leaf', (2, 0.4, 1.2), (2.2, 9.5, -1.8), JUNGLE)


def broken_arch():
    begin('BrokenArch', Z)
    for x in (-6, 6):
        box('Leg', (3, 10, 3), (x, 5, 0), SANDSTONE)
    arc('Arch', 6, 2.6, 3, (0, 10, 0), [SANDSTONE, SANDSTONE2], 5, 0, math.pi * 0.75)
    box('Keystone', (2, 2, 3.2), (4.3, 14.4, 0), GOLD, (0, 0, 0.8))
    box('Rubble', (3, 1.6, 2.4), (-2, 0.8, 1.6), SANDSTONE2, (0, 0.5, 0))
    box('Moss', (3.2, 0.5, 3.2), (6, 10.2, 0), JUNGLE)


def jungle_bush():
    begin('JungleBush', Z)
    box('Bush', (6, 3.4, 5), (0, 1.7, 0), JUNGLE)
    box('Bush', (4, 2.6, 3.6), (0.8, 4, -0.2), lighter(JUNGLE, 0.15))
    for a in (0.3, 2.2, 4.1):
        box('Leaf', (4.6, 0.4, 1.4), (math.cos(a) * 3, 2.6, math.sin(a) * 3), (60, 175, 80), (0, -a, 0.35))
    box('Flower', (1, 1, 1), (-1.6, 3.6, -2.2), (255, 120, 90))


def gold_statue():
    begin('GoldStatue', Z)
    box('Plinth', (5, 3, 5), (0, 1.5, 0), SANDSTONE)
    box('Body', (3, 4, 2.4), (0, 5, 0), GOLD)
    box('Head', (2.6, 2.6, 2.6), (0, 8.3, 0), GOLD)
    box('Sprout', (0.6, 1.6, 0.6), (0, 10.4, 0), (110, 200, 80))
    box('Leaf', (1.6, 0.4, 0.8), (0.7, 11, 0), (110, 200, 80))
    for side in (-1, 1):
        box('Arm', (1, 3.4, 1), (side * 2, 5.4, 0), GOLD, (0, 0, side * 0.2))
    box('Eye', (0.5, 0.5, 0.2), (-0.6, 8.6, -1.32), INK, flags='s')
    box('Eye', (0.5, 0.5, 0.2), (0.6, 8.6, -1.32), INK, flags='s')


def gold_urn():
    begin('GoldUrn', Z)
    box('Urn', (1.8, 1.6, 1.8), (0, 0.8, 0), GOLD)
    box('Neck', (1, 0.8, 1), (0, 2, 0), GOLD_LIGHT)
    box('Shard', (1.4, 0.4, 1), (1.6, 0.2, 0.6), SANDSTONE2)


def golden_seed_statue():
    begin('GoldenSeedStatue', Z)
    for k in range(6):
        box('Step', (52 - k * 7, 4, 46 - k * 6), (0, 2 + k * 4, 0), SANDSTONE if k % 2 == 0 else SANDSTONE2)
        box('Trim', (52.6 - k * 7, 0.8, 46.6 - k * 6), (0, 3.8 + k * 4, 0), GOLD)
    box('Stairs', (10, 24, 14), (0, 12, -22), SANDSTONE2)
    voxball('Seed', 14, (0, 46, 0), GOLD, layers=9, squash=1.45,
            colors=[GOLD, (255, 215, 80), GOLD, (245, 190, 40)])
    box('Shine', (4, 10, 1), (-6, 52, -13.4), GOLD_LIGHT, flags='s')
    box('Sprout', (2.4, 10, 2.4), (0, 71, 0), (110, 205, 80))
    for side in (-1, 1):
        box('Leaf', (10, 1.6, 5), (side * 5.5, 76, 0), (120, 215, 90), (0, 0, side * 0.35))
    for x in (-20, 20):
        box('Pillar', (5, 30, 5), (x, 39, -16), SANDSTONE)
        box('Cap', (6.4, 2, 6.4), (x, 55, -16), GOLD)
        box('Vine', (1, 20, 1), (x + 2.6, 36, -18.6), JUNGLE)
    emit('sparkle', (0, 46, 0), (30, 40, 30), rate=3)


def step_pyramid():
    begin('StepPyramid', Z)
    for k in range(7):
        w = 120 - k * 16
        box('Step', (w, 14, w), (0, 7 + k * 14, 0), SANDSTONE if k % 2 == 0 else SANDSTONE2)
        box('Trim', (w + 0.8, 1.6, w + 0.8), (0, 13.4 + k * 14, 0), GOLD)
    box('Stairs', (16, 98, 30), (0, 49, -58), SANDSTONE2, (0.6, 0, 0))
    box('Temple', (16, 12, 16), (0, 104, 0), SANDSTONE)
    box('Cap', (10, 8, 10), (0, 114, 0), GOLD)
    box('Cap', (5, 5, 5), (0, 120.5, 0), GOLD_LIGHT)


for fn in (ruin_pillar, broken_arch, jungle_bush, gold_statue, gold_urn, golden_seed_statue, step_pyramid):
    fn()

# =====================================================================================
# 17 MOON MEADOW: lavender-silver ground in daylight, craters, a crashed blocky rocket
# =====================================================================================
Z = 17
MOON = (225, 225, 235)
MOON2 = (200, 200, 215)
SILVER = (235, 240, 250)
TEAL = (110, 220, 210)


def crater():
    begin('Crater', Z)
    for k in range(8):
        a = k * TAU / 8
        box('Rim', (4.6, 1.6 + (k % 2) * 0.6, 3), (math.cos(a) * 6, 0.8, math.sin(a) * 6), MOON, (0, -a, 0))
    box('Floor', (9, 0.3, 9), (0, 0.15, 0), MOON2, flags='s')


def moon_rock():
    begin('MoonRock', Z)
    box('Rock', (6, 3.6, 5), (0, 1.8, 0), MOON)
    box('Rock', (3.6, 2.6, 3.4), (0.8, 4.6, 0.2), SILVER)
    box('Dent', (1.6, 0.4, 1.6), (-1.4, 3.7, -0.8), MOON2, flags='s')


def moon_flower():
    begin('MoonFlower', Z)
    box('Stem', (0.6, 4.6, 0.6), (0, 2.3, 0), (150, 210, 200))
    for k in range(5):
        a = k * TAU / 5
        box('Petal', (1.8, 0.6, 1), (math.cos(a) * 1.2, 4.8, math.sin(a) * 1.2), SILVER, (0, -a, 0.3))
    box('Heart', (1, 1, 1), (0, 5, 0), TEAL)
    emit('sparkle', (0, 5, 0), (2, 2, 2), rate=0.6)


def moon_flag():
    begin('MoonFlag', Z)
    box('Pole', (0.4, 7, 0.4), (0, 3.5, 0), SILVER)
    box('Flag', (3.4, 2.2, 0.2), (1.8, 6, 0), (255, 200, 60), flags='s')
    box('Seed', (1, 1, 0.3), (1.8, 6, -0.15), (110, 200, 80), flags='s')


def moon_dust():
    begin('MoonDust', Z)
    box('Dust', (2.4, 0.6, 2), (0, 0.3, 0), MOON2)
    box('Pebble', (1, 0.8, 1), (1.4, 0.4, 0.6), SILVER)


def crashed_rocket():
    begin('CrashedRocket', Z)
    for k in range(10):
        a = k * TAU / 10
        box('CraterRim', (12, 4 + (k % 3), 8), (math.cos(a) * 24, 2, math.sin(a) * 24), MOON, (0, -a, 0))
    box('CraterFloor', (40, 0.6, 40), (0, 0.3, 0), MOON2, flags='s')
    tilt = (0.0, 0.0, -0.62)
    cs, sn = math.cos(tilt[2]), math.sin(tilt[2])

    def along(d, side=0.0):
        # a point d studs up the rocket's axis from its buried nose (axis tilted about Z)
        return (6 - sn * d + cs * side, 2 + cs * d + sn * side, 0)

    body = (245, 245, 250)
    for k in range(6):
        p = along(8 + k * 6)
        box('Body', (11, 6, 11), p, body if k % 2 == 0 else (235, 235, 245), tilt)
    p = along(5)
    box('Nose', (8, 6, 8), p, RED, tilt)
    p = along(1.5)
    box('NoseTip', (4, 4, 4), p, RED, tilt)
    for d in (14, 26):
        box('Stripe', (11.6, 1.6, 11.6), along(d), RED, tilt)
    box('Window', (5, 5, 1), (along(20)[0], along(20)[1], -5.8), (120, 200, 255), tilt)
    box('WindowRim', (6.4, 6.4, 0.8), (along(20)[0], along(20)[1], -5.6), SILVER, tilt)
    for side in (-1, 1):
        box('Fin', (6, 10, 2), along(42, side * 7), RED, tilt)
    box('Fin', (2, 10, 6), along(42), RED, tilt)
    box('Engine', (8, 4, 8), along(46), (120, 125, 140), tilt)
    emit('smoke', along(49), (4, 2, 4), rate=1.5)
    for x, z in ((-14, -8), (16, 10), (-10, 14)):
        box('Debris', (3, 1.6, 2.4), (x, 1.2, z), body, (0.3, 0.6, 0.2))


def big_moon():
    begin('BigMoon', Z)
    voxball('Moon', 60, (0, 0, 0), MOON, layers=11, colors=[MOON, (232, 232, 242)])
    for x, y, z, s in ((-20, 20, -52, 16), (24, -10, -52, 12), (-6, -30, -50, 10), (30, 26, -46, 8), (-34, -8, -46, 9)):
        box('Crater', (s, s, 4), (x, y, z), MOON2)
        box('CraterIn', (s * 0.6, s * 0.6, 4.4), (x, y, z), (190, 190, 208))


for fn in (crater, moon_rock, moon_flower, moon_flag, moon_dust, crashed_rocket, big_moon):
    fn()

# =====================================================================================
# 18 ASTEROID REEF: grassy floating asteroids, ringed planets in a blue sky, comets
# =====================================================================================
Z = 18
ROCK = (165, 180, 198)  # pre-S24 fix S19-3: was greyish lavender (175, 165, 190); now cool blue-grey
ROCK2 = (145, 160, 182)  # was (155, 148, 175)
PLANET_A = (255, 170, 90)
PLANET_B = (255, 210, 120)
RINGC = (240, 230, 200)


def grass_asteroid():
    begin('GrassAsteroid', Z)
    voxball('Rock', 6, (0, 0, 0), ROCK, layers=5, colors=[ROCK, ROCK2], g='all')
    box('Grass', (9, 1.6, 8), (0, 5, 0), GRASS, g='all')
    box('Grass', (6, 1, 5), (0.6, 6.2, -0.4), GRASS_LIGHT, g='all')
    small_tree(1.5, 1, 6.4, (95, 205, 70), GRASS_LIGHT, 0.7, 'all')
    anim('all', 'bob', amp=2, speed=0.5)
    anim('all', 'spin', axis='Y', pivot=[0, 0, 0], speed=0.15)


def space_coral():
    begin('SpaceCoral', Z)
    box('Base', (3, 1.6, 3), (0, 0.8, 0), ROCK)
    # pre-S24 fix S19-3: the pink stalk was (255, 150, 200), which showed mauve in the game's light
    for k, (x, h, c) in enumerate(((0, 9, (100, 220, 230)), (-2, 6, (255, 140, 160)), (2, 7, (120, 230, 180)))):
        box('Stalk', (1.4, h, 1.4), (x, 1.6 + h / 2, 0), c)
        box('Bulb', (2.2, 2.2, 2.2), (x, 1.6 + h + 0.8, 0), lighter(c, 0.35))
    emit('sparkle', (0, 8, 0), (5, 6, 3), rate=0.8)


def mini_planet():
    begin('MiniPlanet', Z)
    voxball('Planet', 4, (0, 0, 0), (120, 200, 255), layers=5, colors=[(120, 200, 255), (150, 220, 255)], g='all')
    for k in range(12):
        a = k * TAU / 12
        box('Ring', (2.4, 0.4, 1), (math.cos(a) * 6.5, 0, math.sin(a) * 6.5), RINGC, (0, -a, 0), g='ring')
    anim('all', 'bob', amp=1.5, speed=0.7)
    anim('ring', 'spin', axis='Y', pivot=[0, 0, 0], speed=0.6)


def comet_rock():
    begin('CometRock', Z)
    box('Rock', (2, 1.6, 2), (0, 0.8, 0), ROCK)
    box('Rock', (1.2, 1, 1.2), (1.2, 0.5, 0.8), ROCK2)


def ringed_planet():
    begin('RingedPlanet', Z)
    voxball('Planet', 38, (0, 0, 0), PLANET_A, layers=11,
            colors=[PLANET_A, PLANET_B, PLANET_A, (255, 190, 110), PLANET_B])
    t = 0.3  # the ring's tilt about X
    for k in range(28):
        a = k * TAU / 28
        r = 66
        box('Ring', (16, 2, 10), (math.cos(a) * r, -math.sin(a) * r * math.sin(t), math.sin(a) * r * math.cos(t)),
            RINGC if k % 2 == 0 else (250, 210, 160), (t, -a, 0), g='ring')
    voxball('Moonlet', 6, (80, 30, -10), (225, 230, 245), layers=4, g='moonlet')
    anim('ring', 'spin', axis='Y', pivot=[0, 0, 0], speed=0.08)
    anim('moonlet', 'spin', axis='Y', pivot=[0, 0, 0], speed=0.25)


def giant_planet():
    begin('GiantPlanet', Z)
    voxball('Planet', 90, (0, 0, 0), (130, 205, 255), layers=13,
            colors=[(130, 205, 255), (160, 220, 255), (120, 190, 250), (170, 230, 255)])
    for x, y, s in ((-30, 30, 30), (40, -20, 24), (0, -50, 18)):
        box('Cloud', (s * 1.8, s * 0.5, 6), (x, y, -86), WHITE)


for fn in (grass_asteroid, space_coral, mini_planet, comet_rock, ringed_planet, giant_planet):
    fn()

# =====================================================================================
# 19 DREAMLAND: pastel pillows, bubbles, sleepy clouds, star mobiles, a sleeping cloud creature
# =====================================================================================
Z = 19
# pre-S24 fix S19-3/S19-6: the game's sky light lifts blue by about 20% in sun and 37% in
# shade (measured live), so pale pink (255, 200, 225) showed as lilac and pale yellow
# (255, 240, 180) as grey-green. These warmer, stronger pastels stay pink and yellow on screen.
P_PINK = (255, 150, 165)
P_BLUE = (190, 220, 255)
P_YELLOW = (255, 220, 100)
P_MINT = (200, 245, 225)


def pillow_stack():
    begin('PillowStack', Z)
    for k, c in enumerate((P_BLUE, P_PINK, P_YELLOW)):
        w = 9 - k * 1.6
        box('Pillow', (w, 2.4, w * 0.7), (k * 0.3, 1.2 + k * 2.4, 0), c, (0, k * 0.3, 0))
        box('Puff', (w - 1.4, 0.6, w * 0.7 - 1.4), (k * 0.3, 2.5 + k * 2.4, 0), lighter(c, 0.4), (0, k * 0.3, 0), flags='s')
    box('Button', (0.8, 0.4, 0.8), (0.6, 7.7, 0), WHITE)


def bubble():
    begin('Bubble', Z)
    voxball('Bubble', 3, (0, 0, 0), (220, 240, 255), layers=4, flags='b', g='all')
    box('Shine', (1, 1, 0.3), (-1, 1.2, -2.6), WHITE, flags='s', g='all')
    anim('all', 'bob', amp=2.5, speed=0.6)


def star_mobile():
    begin('StarMobile', Z)
    box('Pole', (0.8, 14, 0.8), (0, 7, 0), WOOD)
    box('Bar', (10, 0.6, 0.6), (0, 14, 0), WOOD, g='mobile')
    for x, c in ((-4.5, P_YELLOW), (4.5, P_PINK)):
        box('String', (0.2, 3, 0.2), (x, 12.3, 0), WHITE, flags='s', g='mobile')
        box('Star', (2.6, 2.6, 0.6), (x, 10, 0), c, (0, 0, 0.785), g='mobile')
        box('Star', (2.6, 2.6, 0.6), (x, 10, 0), c, g='mobile')
    box('Moon', (2.2, 3, 0.6), (0, 12, 0), P_YELLOW, g='mobile')
    anim('mobile', 'spin', axis='Y', pivot=[0, 14, 0], speed=0.5)


def sleepy_cloud():
    begin('SleepyCloud', Z)
    box('Body', (10, 5, 7), (0, 0, 0), CLOUD, g='all')
    box('Body', (6, 4, 6), (-2, 3.4, 0.4), WHITE, g='all')
    box('Body', (5, 3.6, 5), (2.6, 3, -0.4), CLOUD, g='all')
    for x in (-1.8, 1.8):
        box('Eye', (1.6, 0.4, 0.2), (x, 0.6, -3.55), INK, flags='s', g='all')
        box('Blush', (1.2, 0.6, 0.2), (x * 1.6, -0.4, -3.55), P_PINK, flags='s', g='all')
    anim('all', 'bob', amp=1, speed=0.5)


def dream_sparkle():
    begin('DreamStar', Z)
    box('Star', (1.6, 1.6, 0.5), (0, 1, 0), P_YELLOW, (0, 0, 0.785))
    box('Star', (1.6, 1.6, 0.5), (0, 1, 0), P_YELLOW)
    box('Stick', (0.3, 0.6, 0.3), (0, 0.2, 0), WHITE)


# pre-S24 fix S19-6: the creature was white and pale blue on a pale zone and barely showed.
# Now a sky-blue cloud with a yellow nightcap and yellow Zzz, so it reads from far away.
DREAM_BODY = (120, 190, 255)
DREAM_BODY_LIGHT = (165, 215, 255)
DREAM_CAP = (255, 205, 60)
DREAM_Z = (255, 200, 40)


def sleeping_creature():
    begin('SleepingCreature', Z)
    for x, y, z, w, h, d in ((0, 12, 0, 50, 22, 34), (-16, 26, 2, 28, 18, 26), (14, 28, -2, 30, 20, 28),
                             (0, 38, 0, 24, 14, 22), (-26, 6, 0, 16, 12, 20), (26, 6, 0, 16, 12, 20)):
        box('Body', (w, h, d), (x, y, z), DREAM_BODY if int(x) % 2 == 0 else DREAM_BODY_LIGHT, g='body')
    for x in (-8, 8):
        box('Eye', (6, 1.2, 0.4), (x, 22, -17.4), INK, flags='s', g='body')
        box('Blush', (4, 2, 0.4), (x * 1.9, 17, -17.4), P_PINK, flags='s', g='body')
    box('Mouth', (3, 1, 0.4), (0, 16, -17.4), (240, 140, 160), flags='s', g='body')
    # nightcap
    for k in range(5):
        box('Cap', (18 - k * 3.4, 5, 16 - k * 3), (6 + k * 2, 46 + k * 4.4, 0), DREAM_CAP if k % 2 == 0 else WHITE, (0, 0, -0.3), g='body')
    box('Pom', (4, 4, 4), (17, 67, 0), WHITE, g='body')
    # Zzz letters floating up
    for i, (x, y, s) in enumerate(((24, 54, 4), (32, 64, 5.2), (42, 76, 6.4))):
        gz = 'z%d' % i
        box('Z', (s, s * 0.22, 0.8), (x, y + s * 0.4, -6), DREAM_Z, g=gz)
        box('Z', (s, s * 0.22, 0.8), (x, y - s * 0.4, -6), DREAM_Z, g=gz)
        box('Z', (s * 1.15, s * 0.22, 0.8), (x, y, -6), DREAM_Z, (0, 0, 0.72), g=gz)
        anim(gz, 'bob', amp=2.5, speed=0.8 + i * 0.2)
    anim('body', 'breathe', pivot=[0, 0, 0], amp=0.04, speed=0.9)


def dream_star_big():
    begin('GiantDreamStar', Z)
    for k in range(5):
        a = k * TAU / 5 + math.pi / 2
        for j, (d, w) in enumerate(((10, 14), (22, 10), (32, 6))):
            box('Point', (w, w, 8), (math.cos(a) * d, math.sin(a) * d, 0), P_YELLOW if j % 2 == 0 else (255, 230, 140), (0, 0, a), g='star')
    box('Middle', (22, 22, 9), (0, 0, 0), P_YELLOW, (0, 0, 0.3), g='star')
    for x in (-5, 5):
        box('Eye', (3, 1, 0.4), (x, 2, -4.8), INK, flags='s', g='star')
    box('Smile', (5, 1, 0.4), (0, -4, -4.8), (240, 140, 160), flags='s', g='star')
    anim('star', 'spin', axis='Z', pivot=[0, 0, 0], speed=0.12)
    emit('sparkle', (0, 0, 0), (60, 60, 10), rate=3)


for fn in (pillow_stack, bubble, star_mobile, sleepy_cloud, dream_sparkle, sleeping_creature, dream_star_big):
    fn()

# =====================================================================================
# 20 GENESIS GROVE: every biome blending, golden sunlight, floating seeds, the World Tree
# =====================================================================================
Z = 20
G_LEAF = (255, 215, 80)
G_LEAF2 = (190, 235, 90)


def golden_tree():
    begin('GoldenTree', Z)
    box('Trunk', (2.6, 10, 2.6), (0, 5, 0), (170, 115, 60))
    box('Leaves', (11, 6, 11), (0, 12.5, 0), G_LEAF)
    for x, z, c in ((-4.6, 0.6, G_LEAF2), (4.6, -0.5, (255, 190, 90)), (0, 4.6, (150, 220, 255)), (0.5, -4.6, (255, 170, 200))):
        box('Lobe', (6, 4.2, 6), (x, 12, z), c)
    box('LeavesTop', (7, 4, 7), (0.6, 16.6, -0.4), G_LEAF)
    box('Sunlit', (4.4, 0.7, 4.4), (0.6, 18.9, -0.4), (255, 245, 190))
    emit('sparkle', (0, 13, 0), (12, 8, 12), rate=1)


def biome_rock():
    begin('BiomeRock', Z)
    box('Rock', (8, 5, 7), (0, 2.5, 0), STONE)
    box('Grass', (4.2, 1.2, 7.2), (-2, 5.6, 0), GRASS)
    box('Snow', (4.2, 1.2, 7.2), (2, 5.6, 0), WHITE)
    box('Crystal', (1.8, 4, 1.8), (2.6, 8, 1.6), C_BLUE, (0, 0, -0.3), flags='i')
    box('Lava', (2, 0.4, 2), (-2, 6.4, -1.8), (255, 150, 60), flags='s')
    small_tree(-2.4, 1.4, 6.2, (95, 205, 70), GRASS_LIGHT, 0.5)


def floating_seed():
    begin('FloatingSeed', Z)
    voxball('Seed', 1.8, (0, 0, 0), GOLD, layers=4, squash=1.4, g='all')
    box('Sprout', (0.4, 1.4, 0.4), (0, 2.9, 0), (120, 215, 90), g='all')
    box('Leaf', (1.4, 0.3, 0.6), (0.6, 3.4, 0), (120, 215, 90), g='all')
    anim('all', 'bob', amp=1.8, speed=0.8)
    anim('all', 'spin', axis='Y', pivot=[0, 0, 0], speed=0.6)
    emit('sparkle', (0, 0, 0), (2, 3, 2), rate=0.8)


def genesis_flower():
    begin('GenesisFlower', Z)
    box('Stem', (0.8, 6, 0.8), (0, 3, 0), (100, 200, 80))
    for k, c in enumerate(RAINBOW):
        a = k * TAU / 6
        box('Petal', (2.4, 0.8, 1.4), (math.cos(a) * 1.8, 6.2, math.sin(a) * 1.8), c, (0, -a, 0.2))
    box('Middle', (1.6, 1.2, 1.6), (0, 6.4, 0), GOLD)


def genesis_sprout():
    begin('GenesisSprout', Z)
    box('Sprout', (0.6, 2, 0.6), (0, 1, 0), (120, 215, 90))
    box('Leaf', (1.6, 0.3, 0.8), (0.7, 1.8, 0), (150, 230, 100))
    box('Leaf', (1.6, 0.3, 0.8), (-0.7, 1.5, 0), (120, 215, 90))
    box('Glint', (0.6, 0.6, 0.6), (0, 2.15, 0), GOLD)


def world_tree():
    begin('WorldTree', Z)
    bark = (165, 110, 65)
    bark2 = (190, 135, 80)
    # its own hill, so it stands on ground past the end cliff (the hill goes down to the valley floor)
    box('Hill', (170, 64, 150), (0, -32, 40), (120, 200, 80))
    box('HillTop', (150, 4, 130), (0, 2, 40), GRASS)
    box('HillStep', (190, 30, 170), (0, -49, 50), (110, 190, 75))
    for k in range(12):
        w = 46 - k * 1.6
        box('Trunk', (w, 16, w * 0.9), (math.sin(k * 0.6) * 3, 8 + k * 16, 0), bark if k % 2 == 0 else bark2)
    for k in range(6):
        a = k * TAU / 6
        box('Root', (36, 12, 14), (math.cos(a) * 30, 6, math.sin(a) * 30), bark, (0, -a, 0))
        box('RootTip', (16, 7, 10), (math.cos(a) * 52, 3.5, math.sin(a) * 52), bark2, (0, -a, 0))
    for k in range(6):
        a = k * TAU / 6 + 0.4
        box('Branch', (80, 9, 9), (math.cos(a) * 40, 175 + (k % 2) * 16, math.sin(a) * 40), bark, (0, -a, 0.35 if k % 2 else 0.2))
    cols = [G_LEAF, G_LEAF2, (255, 190, 90), (150, 220, 255), (255, 170, 200), GRASS_LIGHT]
    for k in range(12):
        a = k * TAU / 12
        r = 70 + (k % 3) * 14
        box('Canopy', (60, 34, 60), (math.cos(a) * r, 210 + (k % 4) * 10, math.sin(a) * r), cols[k % len(cols)])
    box('Crown', (130, 44, 130), (0, 236, 0), G_LEAF)
    box('Crown', (90, 34, 90), (0, 268, 0), G_LEAF2)
    box('Crown', (50, 24, 50), (0, 294, 0), G_LEAF)
    box('Sunlit', (30, 4, 30), (0, 308, 0), (255, 245, 190))
    emit('sparkle', (0, 230, 0), (220, 80, 220), rate=8)
    emit('leaves', (0, 210, 0), (200, 30, 200), color=list(G_LEAF), rate=5)


def seed_halo():
    begin('SeedHalo', Z)
    for k in range(16):
        a = k * TAU / 16
        x, z = math.cos(a) * 170, math.sin(a) * 170
        box('Seed', (8, 11, 8), (x, math.sin(k * 1.3) * 10, z), GOLD, (0, -a, 0), g='halo')
        box('SeedTop', (5, 4, 5), (x, 7 + math.sin(k * 1.3) * 10, z), GOLD_LIGHT, (0, -a, 0), g='halo')
        box('Sprout', (1.6, 5, 1.6), (x, 11 + math.sin(k * 1.3) * 10, z), (120, 215, 90), g='halo')
    anim('halo', 'spin', axis='Y', pivot=[0, 0, 0], speed=0.1)
    emit('sparkle', (0, 0, 0), (340, 30, 340), rate=6)


for fn in (golden_tree, biome_rock, floating_seed, genesis_flower, genesis_sprout, world_tree, seed_halo):
    fn()


# =====================================================================================
# Bounds: measured from the pieces themselves (never typed), in model space
# =====================================================================================
def rot_matrix(r):
    rx, ry, rz = r
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    X = ((1, 0, 0), (0, cx, -sx), (0, sx, cx))
    Y = ((cy, 0, sy), (0, 1, 0), (-sy, 0, cy))
    Zm = ((cz, -sz, 0), (sz, cz, 0), (0, 0, 1))

    def mul(a, b):
        return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))
    return mul(mul(X, Y), Zm)


def bounds(pieces):
    lo = [1e9] * 3
    hi = [-1e9] * 3
    for p in pieces:
        R = rot_matrix(p['r'])
        for sx in (-0.5, 0.5):
            for sy in (-0.5, 0.5):
                for sz in (-0.5, 0.5):
                    v = (p['s'][0] * sx, p['s'][1] * sy, p['s'][2] * sz)
                    w = [p['p'][i] + sum(R[i][k] * v[k] for k in range(3)) for i in range(3)]
                    for i in range(3):
                        lo[i] = min(lo[i], w[i])
                        hi[i] = max(hi[i], w[i])
    return [round(v, 2) for v in lo], [round(v, 2) for v in hi]


nudged = {}  # pre-S24 fix S19-5: model name -> how many faces were nudged to stop flicker


def build():
    import s19_flicker
    OUT.mkdir(parents=True, exist_ok=True)
    out = {}
    for name, pieces in models.items():
        if name not in nudged:
            # two different-looking faces in the same spot flicker in Roblox: push the smaller
            # piece out by a hair (tools/s19_flicker.py). Done once, even if build() runs twice.
            nudged[name] = len(s19_flicker.fix(pieces))
        lo, hi = bounds(pieces)
        out[name] = {'zone': zone_of[name], 'pieces': pieces, 'anim': meta[name]['anim'],
                     'emit': meta[name]['emit'], 'min': lo, 'max': hi}
    (OUT / 'zones.json').write_text(json.dumps(out, indent=1))
    return out


if __name__ == '__main__':
    data = build()
    for name, m in data.items():
        print('%-18s zone %2d  %3d parts  size %s' % (name, m['zone'], len(m['pieces']),
              [round(m['max'][i] - m['min'][i], 1) for i in range(3)]))
    print('models', len(data), 'parts', sum(len(m['pieces']) for m in data.values()))
    print('flicker fix: %d faces nudged in %d models' % (sum(nudged.values()), sum(1 for v in nudged.values() if v)))
