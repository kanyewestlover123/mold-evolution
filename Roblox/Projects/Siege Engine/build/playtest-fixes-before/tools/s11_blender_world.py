"""S11 world models, authored in Blender.

Run:  blender -b -P tools/s11_blender_world.py
Writes assets/s11/world.json (exact cuboids, Roblox coordinates), the .blend file and
contact-sheet renders. tools/s11_export_world.py turns world.json into the Luau data module.

Coordinates are Roblox studs: Y up, the model's front is -Z, the ground is y = 0.
A colour is either a role name (resolved in Roblox from Config.Colors or a tier palette)
or a fixed RGB triple. Flags: c = collides, s = smooth (no studs), i = ice material.
"""
import bpy, math, json, sys
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 's11'
OUT.mkdir(parents=True, exist_ok=True)

# Preview colours for roles (Roblox decides the real ones at run time).
ROLE_PREVIEW = {
    'Wood': (196, 140, 78), 'WoodDark': (150, 98, 52), 'FenceWood': (205, 160, 96),
    'Awning': (40, 140, 240), 'AwningB': (255, 255, 255), 'Trunk': (130, 85, 45),
    'Leaves': (90, 200, 50), 'LeavesDark': (70, 175, 45), 'Frame': (150, 98, 52),
    'Ring': (120, 230, 90), 'Tint': (176, 112, 56), 'Grass': (110, 222, 52),
}
INK = (44, 49, 58)
CREAM = (255, 236, 186)
GOLD = (255, 201, 51)
LEAF = (95, 200, 60)
LEAF_LIGHT = (150, 230, 80)
STRAW = (242, 203, 115)
STRAW_DARK = (214, 168, 86)
ROPE = (176, 120, 66)
RED = (223, 72, 61)
BURLAP = (215, 175, 115)

models = {}
current = None


def begin(name):
    global current
    current = name
    models[name] = []


def box(name, size, at, color, rot=(0, 0, 0), flags=''):
    models[current].append({
        'n': name, 's': [round(v, 4) for v in size], 'p': [round(v, 4) for v in at],
        'r': [round(v, 5) for v in rot], 'c': color, 'f': flags,
    })


def ring(name, count, radius, y, size, color, tilt=0.0, phase=0.0, z=0.0, flags=''):
    for k in range(count):
        a = phase + k * math.tau / count
        box(name, size, (math.cos(a) * radius, y, z + math.sin(a) * radius), color, (0, -a, tilt), flags)


# ---------------------------------------------------------------- stalls
def stall_base(name):
    """12-stud stall. Keeps the gameplay part names Floor, CounterTop and Sign."""
    begin(name)
    box('Floor', (12, 0.6, 12), (0, 0.3, 0), 'WoodDark', flags='c')
    for i in range(5):
        box('FloorPlank', (2.1, 0.08, 11.6), (-4.8 + i * 2.4, 0.64, 0), 'Wood', flags='s')
    for px in (-5.4, 5.4):
        box('PostFront', (1.2, 9, 1.2), (px, 4.5, -5.4), 'Wood', flags='c')
        box('PostBack', (1.2, 11.5, 1.2), (px, 5.75, 5.4), 'Wood', flags='c')
        box('PostFoot', (1.7, 0.7, 1.7), (px, 0.95, -5.4), 'WoodDark')
        box('PostFoot', (1.7, 0.7, 1.7), (px, 0.95, 5.4), 'WoodDark')
        box('SideRail', (0.5, 0.6, 9.6), (px, 3.4, 0), 'WoodDark')
    # counter with a vertical plank front and a coloured band
    box('Counter', (9.6, 3, 1.6), (0, 2.1, -4.6), 'Wood', flags='c')
    for i in range(6):
        box('CounterPlank', (1.4, 2.6, 0.12), (-4 + i * 1.6, 2.1, -5.43), 'WoodDark' if i % 2 else 'Wood', flags='s')
    box('CounterBand', (9.8, 0.55, 0.2), (0, 3.15, -5.5), 'Awning', flags='s')
    box('CounterTop', (10.4, 0.5, 2.4), (0, 3.85, -4.6), 'WoodDark', flags='c')
    box('CounterLip', (10.6, 0.25, 0.3), (0, 3.7, -5.85), 'Wood')
    # back wall, two shelves
    box('BackWall', (9.6, 8, 1), (0, 4.6, 5.4), 'Wood', flags='c')
    for i in range(4):
        box('WallBoard', (0.12, 7.6, 0.06), (-3.6 + i * 2.4, 4.6, 4.87), 'WoodDark', flags='s')
    for y in (4.2, 6.9):
        box('Shelf', (9.2, 0.35, 1.6), (0, y, 4.3), 'WoodDark')
        box('ShelfBracket', (0.3, 0.8, 1.0), (-4.2, y - 0.5, 4.55), 'WoodDark')
        box('ShelfBracket', (0.3, 0.8, 1.0), (4.2, y - 0.5, 4.55), 'WoodDark')
    # striped awning sloping to the front with a scalloped valance
    slats, width = 8, 14
    w = width / slats
    tilt = math.radians(-12)
    for i in range(slats):
        x = -width / 2 + w * (i + 0.5)
        col = 'Awning' if i % 2 == 0 else 'AwningB'
        box('Awning', (w, 0.6, 15), (x, 10.5, -0.5), col, (tilt, 0, 0))
        # front edge of the slope sits about 1.55 lower and 7.3 further forward
        box('Valance', (w, 1.1 if i % 2 == 0 else 0.8, 0.3), (x, 8.55 - (0.15 if i % 2 == 0 else 0), -7.95), col, flags='s')
    box('AwningRidge', (width + 0.2, 0.5, 0.6), (0, 12.05, 6.7), 'WoodDark')
    # sign board with a frame (text goes on the Sign part)
    box('Sign', (11, 2.8, 0.6), (0, 11.4, -6.4), 'Wood', flags='s')
    box('SignFrame', (11.6, 0.4, 0.7), (0, 12.95, -6.35), 'WoodDark')
    box('SignFrame', (11.6, 0.4, 0.7), (0, 9.85, -6.35), 'WoodDark')
    box('SignFrame', (0.4, 3.4, 0.7), (-5.7, 11.4, -6.35), 'WoodDark')
    box('SignFrame', (0.4, 3.4, 0.7), (5.7, 11.4, -6.35), 'WoodDark')


def seed_shop_stall():
    stall_base('SeedShopStall')
    # seed sacks and jars on the counter and shelves
    for x, c in ((-3.4, (176, 112, 56)), (-1.2, (120, 210, 70)), (1.2, (255, 200, 60)), (3.4, (110, 200, 245))):
        box('Jar', (1.2, 1.1, 1.2), (x, 4.65, -4.5), (225, 240, 245), flags='s')
        box('JarSeeds', (1.0, 0.6, 1.0), (x, 4.45, -4.5), c)
        box('JarLid', (1.3, 0.25, 1.3), (x, 5.3, -4.5), 'Awning')
    for x in (-3.2, 0, 3.2):
        box('ShelfSack', (1.8, 1.6, 1.2), (x, 5.2, 4.3), BURLAP)
        box('ShelfSackTie', (1.2, 0.35, 0.9), (x, 6.0, 4.3), RED)
        box('ShelfPot', (1.4, 1.2, 1.2), (x + 1.4, 7.7, 4.3), (205, 110, 70))
        box('ShelfSprout', (0.3, 0.8, 0.3), (x + 1.4, 8.6, 4.3), LEAF)
        box('ShelfLeaf', (0.9, 0.2, 0.5), (x + 1.4, 9.0, 4.3), LEAF_LIGHT, (0, 0, 0.35))
    # big sack by the counter
    box('SideSack', (2.6, 3.0, 2.2), (-7.4, 1.5, -4.2), BURLAP)
    box('SideSackNeck', (1.8, 0.8, 1.5), (-7.4, 3.4, -4.2), (190, 150, 95))
    box('SideSackTie', (2.0, 0.35, 1.7), (-7.4, 3.1, -4.2), RED)
    box('SideSackSprout', (1.2, 0.9, 0.12), (-7.4, 1.8, -5.32), LEAF, flags='s')


def sell_stall():
    stall_base('SellStall')
    # coin stacks, a scale and a crate of produce
    for x, h in ((-3.6, 1.2), (-2.6, 0.8), (-3.1, 1.6)):
        box('CoinStack', (0.9, h, 0.9), (x, 4.1 + h / 2, -4.4), GOLD)
        box('CoinTop', (0.95, 0.12, 0.95), (x, 4.1 + h + 0.06, -4.4), (255, 230, 120), flags='s')
    box('ScaleBase', (1.8, 0.4, 1.4), (2.6, 4.3, -4.5), INK)
    box('ScalePost', (0.3, 1.6, 0.3), (2.6, 5.3, -4.5), INK)
    box('ScaleBeam', (2.6, 0.2, 0.3), (2.6, 6.15, -4.5), INK)
    for dx in (-1.1, 1.1):
        box('ScalePan', (1.0, 0.15, 1.0), (2.6 + dx, 5.4, -4.5), GOLD)
    for x in (-3.2, 0, 3.2):
        box('MoneyBag', (1.6, 1.6, 1.4), (x, 5.2, 4.3), (130, 200, 90))
        box('MoneyBagTie', (1.0, 0.35, 0.9), (x, 6.05, 4.3), GOLD)
        box('MoneyMark', (0.5, 0.8, 0.1), (x, 5.1, 3.55), (255, 250, 230), flags='s')
    box('ProduceCrate', (3.0, 1.8, 2.4), (7.4, 0.9, -4.0), 'Wood')
    box('ProduceCrateRim', (3.2, 0.3, 2.6), (7.4, 1.95, -4.0), 'WoodDark')
    for dx, dz, c in ((-0.8, -0.4, (240, 60, 85)), (0.6, 0.4, (255, 150, 40)), (0.2, -0.5, (255, 225, 50)), (-0.5, 0.5, (150, 70, 210))):
        box('Produce', (0.9, 0.9, 0.9), (7.4 + dx, 2.3, -4.0 + dz), c)


# ---------------------------------------------------------------- fences and small props
def fence_post():
    begin('FencePost')
    box('Post', (1.4, 5.5, 1.4), (0, 2.75, 0), 'WoodDark', flags='c')
    box('PostCap', (1.8, 0.5, 1.8), (0, 5.75, 0), 'Wood')
    box('PostTip', (1.0, 0.4, 1.0), (0, 6.2, 0), 'WoodDark')
    box('PostFoot', (1.8, 0.6, 1.8), (0, 0.3, 0), 'Wood')


def crate():
    begin('Crate')
    box('Crate', (4, 4, 4), (0, 2, 0), 'Wood', flags='c')
    for side in (-1, 1):
        box('CrateEdge', (0.5, 4.1, 0.5), (side * 1.8, 2, -1.8), 'WoodDark')
        box('CrateEdge', (0.5, 4.1, 0.5), (side * 1.8, 2, 1.8), 'WoodDark')
    box('CrateBrace', (0.5, 5.2, 0.2), (0, 2, -2.05), 'WoodDark', (0, 0, 0.78))
    box('CrateBrace', (0.2, 5.2, 0.5), (-2.05, 2, 0), 'WoodDark', (0.78, 0, 0))
    box('CrateLid', (4.4, 0.5, 4.4), (0, 4.25, 0), 'WoodDark')


def seed_sack():
    begin('SeedSack')
    box('Sack', (4, 4.0, 3.4), (0, 2.0, 0), BURLAP)
    box('SackBelly', (4.4, 2.2, 3.8), (0, 1.5, 0), BURLAP)
    box('Neck', (2.6, 1.2, 2.2), (0, 4.6, 0), (190, 150, 95))
    box('Tie', (2.8, 0.5, 2.4), (0, 4.2, 0), RED)
    for x, z in ((-0.5, 0.3), (0.6, -0.4), (0, 0.1)):
        box('Seed', (0.7, 0.5, 1), (x, 5.45 + abs(x) * 0.2, z), (150, 100, 60), (0, x, 0))
    box('PrintStem', (0.3, 1.2, 0.12), (0, 2.0, -1.97), LEAF, flags='s')
    box('PrintLeaf', (1.1, 0.5, 0.12), (-0.45, 2.6, -1.97), LEAF, (0, 0, 0.4), flags='s')
    box('PrintLeaf', (1.1, 0.5, 0.12), (0.45, 2.75, -1.97), LEAF_LIGHT, (0, 0, -0.4), flags='s')


# ---------------------------------------------------------------- trees and zone props
def oak():
    """Replaces the hub's stacked-cube tree. Scale 1 = the old 3x10 trunk, 12-stud canopy."""
    begin('Tree')
    box('Trunk', (3, 10, 3), (0, 5, 0), 'Trunk', flags='c')
    box('TrunkBand', (3.3, 0.6, 3.3), (0, 3.2, 0), 'WoodDark')
    for x, z, r in ((-1.9, 0, 0), (1.9, 0.3, 0), (0, -1.9, 1.57), (0.2, 1.9, 1.57)):
        box('Root', (2.2, 1.2, 1.6), (x, 0.6, z), 'Trunk', (0, r, 0))
    box('Branch', (4.5, 1.2, 1.2), (-2.4, 8.6, 0), 'Trunk', (0, 0, -0.55))
    box('Branch', (4.0, 1.1, 1.1), (2.3, 9.2, 0.4), 'Trunk', (0, 0, 0.6))
    # canopy: a core plus four lobes, darker underside, sunlit tops
    box('Leaves', (11, 5.5, 11), (0, 12.6, 0), 'Leaves')
    box('LeavesUnder', (9.5, 1.2, 9.5), (0, 9.6, 0), 'LeavesDark')
    for x, z, s, y in ((-5, 0.5, 6.5, 11.8), (5, -0.5, 6, 12.2), (0.5, -5, 6.2, 11.6), (-0.5, 5, 6.4, 12.0)):
        box('CanopyLobe', (s, 4.4, s), (x, y, z), 'Leaves')
        box('CanopyLobeShade', (s - 0.6, 1.0, s - 0.6), (x, y - 2.5, z), 'LeavesDark')
    box('LeavesTop', (7, 4, 7), (0.8, 16.6, -0.6), 'LeavesDark')
    box('Sunlit', (5.2, 0.7, 5.2), (0.8, 18.9, -0.6), LEAF_LIGHT)
    for x, z in ((-5, 0.5), (5, -0.5), (0.5, -5)):
        box('SunlitLobe', (3.4, 0.6, 3.4), (x, 14.3, z), LEAF_LIGHT)


def tall_tree():
    begin('TallTree')
    box('Trunk', (3, 18, 3), (0, 9, 0), 'Trunk', flags='c')
    box('TrunkBand', (3.3, 0.6, 3.3), (0, 6, 0), 'WoodDark')
    box('Root', (2.4, 1.2, 1.6), (-1.9, 0.6, 0), 'Trunk')
    box('Root', (2.4, 1.2, 1.6), (1.9, 0.6, 0.2), 'Trunk')
    box('Leaves', (13, 8, 13), (0, 21, 0), (75, 190, 60))
    box('LeavesUnder', (11.5, 1.2, 11.5), (0, 16.6, 0), (60, 165, 50))
    box('LeavesMid', (10, 6, 10), (-1, 28, 1), (60, 175, 55))
    box('LeavesTop', (6, 4, 6), (0.5, 33, -0.5), (90, 205, 70))
    box('Sunlit', (4.4, 0.6, 4.4), (0.5, 35.3, -0.5), LEAF_LIGHT)
    for at in ((-5, 18, -6.6), (4, 22, -6.6), (6.6, 19, 2), (-2, 25, -5.1), (-6.6, 21, 3), (2, 27.5, -5.1)):
        box('Berry', (1.6, 1.6, 1.6), at, (90, 120, 255))
        box('BerryShine', (0.5, 0.5, 0.2), (at[0] - 0.3, at[1] + 0.35, at[2] - 0.82 if at[2] < 0 else at[2]), (200, 215, 255), flags='s')


def pine():
    begin('Pine')
    box('Trunk', (3, 5, 3), (0, 2.5, 0), 'Trunk', flags='c')
    for i, w in enumerate((13, 10, 7, 4)):
        y = 5 + i * 4
        box('Layer', (w, 3.4, w), (0, y + 1.7, 0), (60, 170, 90))
        box('LayerSkirt', (w + 1.2, 0.8, w + 1.2), (0, y + 0.4, 0), (50, 150, 80))
        box('Snow', (w - 1, 0.9, w - 1), (0, y + 3.85, 0), (250, 252, 255))
        for a in range(4):
            ang = a * math.pi / 2 + (0.4 if i % 2 else 0)
            box('SnowDrip', (1.2, 1.0, 1.2), (math.cos(ang) * (w / 2 - 0.6), y + 3.1, math.sin(ang) * (w / 2 - 0.6)), (250, 252, 255))
    box('TopSnow', (2, 1.6, 2), (0, 22.2, 0), (250, 252, 255))


def cactus():
    begin('Cactus')
    green, light = (70, 185, 80), (110, 215, 100)
    box('Body', (3, 13, 3), (0, 6.5, 0), green, flags='c')
    for side in (-1, 1):
        box('Rib', (0.5, 12.4, 0.5), (side * 0.9, 6.5, -1.55), light, flags='s')
    box('ArmL', (3, 2, 2), (-2.5, 6, 0), green)
    box('ArmLUp', (2, 5, 2), (-4, 8.5, 0), green)
    box('ArmR', (3, 2, 2), (2.5, 8, 0), green)
    box('ArmRUp', (2, 4, 2), (4, 10, 0), green)
    for y in (2.5, 5, 7.5, 10, 12):
        for x in (-1.6, 1.6):
            box('Spine', (0.35, 0.15, 0.15), (x, y, -0.6), CREAM, flags='s')
    box('Flower', (1.8, 0.7, 1.8), (0, 13.35, 0), (255, 110, 170))
    box('FlowerCenter', (0.8, 0.5, 0.8), (0, 13.8, 0), GOLD)
    box('FlowerSmall', (1.0, 0.5, 1.0), (-4, 11.25, 0), (255, 220, 60))
    box('Sand', (6, 0.5, 5), (0, 0.25, 0), (240, 210, 150))


def palm():
    begin('Palm')
    trunk = (190, 140, 80)
    top = (0, 0, 0)
    for k in range(6):
        at = (k * k * 0.18, 1.6 + k * 3, 0)
        box('Trunk', (2.2, 3.2, 2.2), at, trunk if k % 2 == 0 else (167, 123, 70), (0, 0, -0.04 * k), 'c' if k == 0 else '')
        box('TrunkRing', (2.5, 0.4, 2.5), (at[0], at[1] + 1.5, 0), (150, 105, 60), (0, 0, -0.04 * k))
        top = at
    tx, ty = top[0], top[1] + 2
    leaf, leaf2 = (70, 200, 80), (110, 220, 110)
    for k in range(6):
        a = k * math.tau / 6
        dx, dz = math.sin(a), -math.cos(a)
        box('Leaf', (2.6, 0.8, 9), (tx + dx * 4.4, ty - 0.9, dz * 4.4), leaf if k % 2 == 0 else leaf2, (math.radians(-18) * 1, -a, 0))
        box('LeafTip', (1.8, 0.7, 2.6), (tx + dx * 8.8, ty - 2.6, dz * 8.8), leaf if k % 2 == 0 else leaf2, (math.radians(-40), -a, 0))
    for off in ((1, -1.4, 0.6), (-0.8, -1.4, -0.8), (0.2, -1.6, 1.1)):
        box('Coconut', (1.4, 1.4, 1.4), (tx + off[0], ty + off[1], off[2]), (140, 95, 55))


def jungle_tree():
    begin('JungleTree')
    box('Trunk', (4, 16, 4), (0, 8, 0), 'Trunk', flags='c')
    for x, z, r in ((-2.4, 0, 0), (2.4, 0.2, 0), (0, -2.4, 1.57), (0, 2.4, 1.57)):
        box('Root', (2.6, 2.4, 1.6), (x, 1.2, z), 'Trunk', (0, r, 0))
    box('Leaves', (15, 6, 15), (0, 18, 0), (40, 175, 85))
    box('LeavesUnder', (13, 1.2, 13), (0, 14.6, 0), (35, 150, 75))
    box('LeavesTop', (9, 4, 9), (1, 23, -1), (60, 200, 100))
    box('Sunlit', (6.5, 0.6, 6.5), (1, 25.3, -1), (120, 230, 120))
    for at, ln in (((-6, 0, -6), 7), ((5, 0, -6.5), 9), ((6.5, 0, 3), 5.5), ((-6.5, 0, 4), 8)):
        box('Vine', (0.6, ln, 0.6), (at[0], 15 - ln / 2, at[2]), (70, 160, 60))
        box('Bloom', (1.4, 1.4, 1.4), (at[0], 15 - ln, at[2]), (255, 90, 160))
        box('BloomCenter', (0.6, 0.6, 0.6), (at[0], 15 - ln, at[2] - 0.5), GOLD)


def berry_bush():
    begin('BerryBush')
    box('Bush', (8, 5, 7), (0, 2.5, 0), (70, 185, 60), flags='c')
    box('BushSide', (4.5, 3.5, 5), (-3.6, 2.2, 0.4), (80, 195, 66))
    box('BushTop', (5, 3, 5), (0.5, 6.5, 0), (85, 200, 70))
    box('Sunlit', (3.4, 0.5, 3.4), (0.5, 8.2, 0), LEAF_LIGHT)
    for at in ((-2.5, 3, -3.6), (1.5, 4, -3.6), (3.6, 2.5, 1), (-3.6, 3.5, -2), (0, 8.1, -1), (2.8, 1.6, -3.6)):
        box('Berry', (1.2, 1.2, 1.2), at, (235, 50, 80))


def mesa():
    begin('Mesa')
    colors = ((230, 125, 70), (250, 165, 95), (215, 105, 60), (245, 150, 80))
    y = 0
    for i, s in enumerate(((18, 6, 14), (16, 6, 12), (14, 6, 11), (14, 3, 11))):
        box('Layer', s, (0.4 * (i % 2), y + s[1] / 2, 0), colors[i], flags='c' if i == 0 else '')
        box('Stripe', (s[0] + 0.2, 0.5, s[2] + 0.2), (0.4 * (i % 2), y + s[1] - 0.6, 0), (255, 200, 140), flags='s')
        y += s[1]
    box('TopBush', (3, 2, 3), (-3, y + 1, 1), (110, 180, 80))


def ice_spikes():
    begin('IceSpikes')
    box('Snow', (9, 1, 6), (0, 0.5, 0), (250, 252, 255), flags='c')
    box('SnowDrift', (4, 1.2, 3), (2.6, 1.2, 1), (250, 252, 255))
    for x, h, z, c, rx, rz in ((-3, 11, 0.4, (170, 225, 255), 0.12, -0.15), (0, 15, -0.6, (210, 240, 255), -0.05, 0.05), (3, 8, 0.8, (140, 205, 250), 0.1, 0.18)):
        box('Spike', (2.4, h, 2.4), (x, h / 2 - 0.5, z), c, (rx, 0.785, rz), 'i')
        box('SpikeTip', (1.3, 2.2, 1.3), (x + (-rz) * h * 0.55, h - 0.2, z + rx * h * 0.55), (235, 250, 255), (rx, 0.785, rz), 'i')


def lava_rock():
    begin('LavaRock')
    c1, c2 = (150, 125, 140), (130, 108, 122)
    box('Rock', (9, 6, 8), (0, 3, 0), c1, (0, 0.3, 0), 'c')
    box('RockSide', (4, 3.5, 4), (-4.2, 1.75, 1.2), c2, (0, 0.6, 0))
    box('RockTop', (5, 5, 5), (1, 7.5, 0), c2, (0, 0.5, 0))
    box('Lava', (2.4, 1, 2.4), (1, 10.5, 0), (255, 160, 40), flags='s')
    box('LavaDrip', (1.2, 6, 1.2), (3.6, 6, 0), (255, 120, 40), flags='s')
    box('LavaPuddle', (2.6, 0.3, 2.2), (4.4, 0.15, -0.8), (255, 140, 40), flags='s')


def sunflowers():
    begin('Sunflowers')
    for k, h, dz in ((0, 9, -0.8), (1, 11.5, 0.6), (2, 8.2, -0.2)):
        x = (k - 1) * 3.4
        box('Stem', (1, h, 1), (x, h / 2, dz), (80, 180, 50))
        box('Leaf', (3, 0.6, 1.4), (x + 1.4, h * 0.45, dz), (95, 200, 60), (0, 0, math.radians(-20)))
        box('Leaf', (2.6, 0.6, 1.3), (x - 1.3, h * 0.65, dz), (95, 200, 60), (0, 0, math.radians(20)))
        hy = h + 1.6
        box('Petals', (5.2, 5.2, 0.8), (x, hy, dz), (255, 215, 40))
        box('PetalsX', (6.6, 2.6, 0.7), (x, hy, dz + 0.1), (255, 195, 30))
        box('PetalsY', (2.6, 6.6, 0.7), (x, hy, dz + 0.1), (255, 195, 30))
        box('PetalsDiag', (4.6, 4.6, 0.6), (x, hy, dz + 0.15), (255, 205, 35), (0, 0, 0.785))
        box('Seeds', (2.8, 2.8, 1), (x, hy, dz - 0.3), (120, 75, 40))
        box('SeedsDot', (1.2, 1.2, 0.2), (x, hy, dz - 0.85), (90, 55, 30), flags='s')


def flower_bed():
    begin('FlowerBed')
    box('Bed', (10, 1, 7), (0, 0.5, 0), 'Grass', flags='c')
    box('Edge', (10.6, 0.7, 0.6), (0, 0.35, -3.6), 'Wood')
    box('Edge', (10.6, 0.7, 0.6), (0, 0.35, 3.6), 'Wood')
    box('Edge', (0.6, 0.7, 7.8), (-5.3, 0.35, 0), 'Wood')
    box('Edge', (0.6, 0.7, 7.8), (5.3, 0.35, 0), 'Wood')
    colors = ((255, 110, 170), (255, 80, 80), (255, 255, 255), (170, 110, 255), (255, 220, 60))
    spots = ((-3.8, -2), (-1.6, -1.2), (0.8, -2.2), (3.2, -1.4), (-2.8, 0.9), (-0.4, 1.6), (2, 0.6), (3.9, 2), (-4, 2.4))
    for k, (x, z) in enumerate(spots):
        box('Stalk', (0.4, 1.6, 0.4), (x, 1.8, z), (80, 170, 50))
        box('Flower', (1.4, 0.8, 1.4), (x, 2.9, z), colors[k % 5])
        box('FlowerCenter', (0.6, 0.3, 0.6), (x, 3.4, z), GOLD if colors[k % 5] != (255, 220, 60) else (255, 255, 255))
        box('Leaf', (0.9, 0.2, 0.5), (x + 0.4, 1.9, z), LEAF_LIGHT, (0, 0, 0.4))


# ---------------------------------------------------------------- trainers
def trainer_dummy():
    """Straw target dummy, origin at its feet, faces +X (toward the player).
    Names starting with 'Target' move together when hit; TargetBody is the core."""
    begin('TrainerDummy')
    d = 3.4
    by = d + 1  # body centre
    box('DummyPost', (0.8, d + 1, 0.8), (0, (d + 1) / 2, 0), 'Wood')
    box('DummyStand', (3.6, 0.6, 0.8), (0, 0.3, 0), 'WoodDark')
    box('DummyStand', (0.8, 0.6, 3.6), (0, 0.3, 0), 'WoodDark')
    box('TargetBody', (d * 0.65, d, d), (0, by, 0), STRAW)
    for y in (-0.32, 0.3):
        box('TargetRope', (d * 0.68, 0.22, d * 1.03), (0, by + y * d, 0), ROPE)
    box('TargetStraw', (d * 0.5, 0.5, d * 0.85), (0, by - d * 0.55, 0), STRAW_DARK)
    hy = by + d * 0.8
    box('TargetHead', (d * 0.6, d * 0.6, d * 0.65), (0, hy, 0), BURLAP)
    for side in (-1, 1):
        box('TargetArm', (d * 0.4, d * 0.35, d * 0.7), (0, by + d * 0.2, side * d * 0.72), STRAW_DARK)
        box('TargetHand', (d * 0.3, d * 0.3, d * 0.25), (0, by + d * 0.2, side * d * 1.12), STRAW)
        box('TargetEye', (0.1, d * 0.12, d * 0.12), (d * 0.31, hy + d * 0.05, side * d * 0.15), INK)
        box('TargetEyeX', (0.1, d * 0.15, d * 0.04), (d * 0.315, hy + d * 0.05, side * d * 0.15), INK, (0.785, 0, 0))
    box('TargetStitch', (0.1, d * 0.05, d * 0.3), (d * 0.31, hy - d * 0.15, 0), INK)
    for z in (-0.1, 0, 0.1):
        box('TargetStitch', (0.1, d * 0.12, d * 0.03), (d * 0.31, hy - d * 0.15, z * d), INK)
    box('TargetHeadband', (d * 0.63, d * 0.12, d * 0.68), (0, hy + d * 0.24, 0), 'Frame')
    box('TargetBandTail', (d * 0.1, d * 0.3, d * 0.08), (-d * 0.35, hy + d * 0.12, d * 0.2), 'Frame', (0.4, 0, 0))
    box('TargetLeaf', (d * 0.12, d * 0.33, d * 0.3), (0, hy + d * 0.44, 0), LEAF, (0, 0, -0.3))
    box('TargetOuter', (0.13, d * 0.76, d * 0.76), (d * 0.34, by, 0), RED, flags='s')
    box('TargetMiddle', (0.15, d * 0.49, d * 0.49), (d * 0.37, by, 0), CREAM, flags='s')
    box('TargetCenter', (0.17, d * 0.23, d * 0.23), (d * 0.4, by, 0), RED, flags='s')


def trainer_platform():
    """7x1x7 platform at scale 1; Frame = the station's colour."""
    begin('TrainerPlatform')
    box('Platform', (7, 1, 7), (0, 0.5, 0), 'Frame', flags='c')
    box('PlatformTop', (6.2, 0.12, 6.2), (0, 1.06, 0), 'Wood', flags='s')
    for x in (-3.3, 3.3):
        for z in (-3.3, 3.3):
            box('PlatformCorner', (1.0, 1.5, 1.0), (x, 0.75, z), 'WoodDark')
            box('PlatformCornerCap', (1.2, 0.3, 1.2), (x, 1.6, z), 'Ring')
    box('Basket', (1.6, 1.1, 1.6), (2.2, 1.6, 2.4), 'WoodDark')
    box('BasketRim', (1.8, 0.25, 1.8), (2.2, 2.2, 2.4), 'Wood')
    for dx, dz in ((-0.3, -0.3), (0.35, 0.2), (0, 0.35)):
        box('BasketSeed', (0.55, 0.55, 0.55), (2.2 + dx, 2.4, 2.4 + dz), 'Tint')


def trainer_seeds():
    """One thrown seed per trainer tier. SeedCore is the centre piece; all start with 'Seed'."""
    z = 2.3
    # 1 acorn
    begin('TrainerSeed1')
    box('SeedCore', (z * 0.9, z * 0.85, z * 0.9), (0, -z * 0.08, 0), (176, 112, 56))
    box('SeedTip', (z * 0.45, z * 0.3, z * 0.45), (0, -z * 0.6, 0), (150, 92, 45))
    box('SeedCap', (z * 1.12, z * 0.4, z * 1.12), (0, z * 0.45, 0), (122, 78, 44))
    box('SeedCapRim', (z * 1.18, z * 0.12, z * 1.18), (0, z * 0.27, 0), (100, 64, 36))
    box('SeedStem', (z * 0.16, z * 0.35, z * 0.16), (0, z * 0.78, 0), (90, 60, 30), (0, 0, 0.3))
    box('SeedShine', (z * 0.2, z * 0.25, 0.08), (-z * 0.22, 0, -z * 0.46), (220, 160, 100), flags='s')
    # 2 pinecone
    begin('TrainerSeed2')
    box('SeedCore', (z * 0.7, z * 1.05, z * 0.7), (0, 0, 0), (122, 78, 44))
    for row in range(4):
        y = (row - 1.5) * z * 0.26
        w = z * (0.95 - abs(row - 1.2) * 0.14)
        for k in range(4):
            a = k * math.pi / 2 + row * 0.4
            box('SeedScale', (w * 0.55, z * 0.22, w * 0.4), (math.cos(a) * w * 0.32, y, math.sin(a) * w * 0.32), (150, 98, 56) if (row + k) % 2 else (122, 78, 44), (0, -a, 0.25))
    box('SeedStem', (z * 0.18, z * 0.3, z * 0.18), (0, z * 0.65, 0), (90, 60, 30))
    # 3 coconut
    begin('TrainerSeed3')
    box('SeedCore', (z, z * 0.95, z), (0, 0, 0), (139, 92, 60))
    box('SeedHusk', (z * 1.06, z * 0.6, z * 1.06), (0, -z * 0.1, 0), (120, 78, 50))
    for side in (-1, 1):
        box('SeedFiber', (z * 0.08, z * 0.9, z * 0.05), (side * z * 0.25, 0, -z * 0.53), (170, 120, 80), flags='s')
    for i in range(3):
        box('SeedPore', (z * 0.16, z * 0.12, z * 0.16), ((i - 1) * z * 0.25, z * 0.5, 0), (60, 40, 28))
    # 4 pumpkin
    begin('TrainerSeed4')
    box('SeedCore', (z * 1.1, z * 0.85, z * 1.1), (0, 0, 0), (241, 139, 37))
    for side in (-1, 1):
        box('SeedRib', (z * 0.3, z * 0.8, z * 1.15), (side * z * 0.5, 0, 0), (225, 120, 30))
        box('SeedRib', (z * 1.15, z * 0.8, z * 0.3), (0, 0, side * z * 0.5), (225, 120, 30))
    box('SeedStem', (z * 0.22, z * 0.4, z * 0.22), (0, z * 0.6, 0), (95, 140, 50), (0, 0, 0.25))
    box('SeedLeaf', (z * 0.5, z * 0.1, z * 0.35), (z * 0.25, z * 0.5, 0), (95, 175, 66), (0, 0, -0.3))
    box('SeedFace', (0.08, z * 0.2, z * 0.2), (z * 0.56, z * 0.08, -z * 0.2), (110, 60, 20), flags='s')
    box('SeedFace', (0.08, z * 0.2, z * 0.2), (z * 0.56, z * 0.08, z * 0.2), (110, 60, 20), flags='s')
    # 5 melon
    begin('TrainerSeed5')
    box('SeedCore', (z * 1.3, z, z), (0, 0, 0), (95, 175, 66))
    for k in range(4):
        box('SeedStripe', (z * 0.12, z * 1.04, z * 1.04), ((k - 1.5) * z * 0.32, 0, 0), (55, 130, 45))
    box('SeedEnd', (z * 0.12, z * 0.7, z * 0.7), (z * 0.66, 0, 0), (130, 200, 90))
    box('SeedStem', (z * 0.15, z * 0.3, z * 0.15), (-z * 0.6, z * 0.5, 0), (90, 60, 30), (0, 0, 0.6))


# ---------------------------------------------------------------- build everything
for fn in (seed_shop_stall, sell_stall, fence_post, crate, seed_sack, oak, tall_tree, pine, cactus, palm,
           jungle_tree, berry_bush, mesa, ice_spikes, lava_rock, sunflowers, flower_bed,
           trainer_dummy, trainer_platform, trainer_seeds):
    fn()

(OUT / 'world.json').write_text(json.dumps(models, indent=1))

# ---------------------------------------------------------------- Blender scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
mats = {}
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def material(rgb):
    key = tuple(rgb)
    if key not in mats:
        m = bpy.data.materials.new('C%d_%d_%d' % key)
        lin = [(v / 255) ** 2.2 for v in rgb]
        m.use_nodes = True
        bsdf = m.node_tree.nodes['Principled BSDF']
        bsdf.inputs['Base Color'].default_value = (*lin, 1)
        bsdf.inputs['Roughness'].default_value = 0.6
        m.diffuse_color = (*lin, 1)
        mats[key] = m
    return mats[key]


def roblox_rot(r):
    rx, ry, rz = r
    R = Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rz, 3, 'Z')
    return P @ R @ P.transposed()


def place(name, offset, scale=1.0, collection=None):
    for piece in models[name]:
        rgb = ROLE_PREVIEW[piece['c']] if isinstance(piece['c'], str) else piece['c']
        sx, sy, sz = piece['s']
        px, py, pz = piece['p']
        bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.object
        o.name = name + '_' + piece['n']
        o.scale = (sx * scale, sz * scale, sy * scale)
        o.matrix_world = Matrix.Translation(Vector((offset[0] + px * scale, offset[1] - pz * scale, offset[2] + py * scale))) @ roblox_rot(piece['r']).to_4x4() @ Matrix.Diagonal((sx * scale, sz * scale, sy * scale, 1))
        o.data.materials.append(material(rgb))
        if collection:
            for c in o.users_collection:
                c.objects.unlink(o)
            collection.objects.link(o)


def render(path, cam_loc, target, ortho, res=(1600, 900)):
    scene = bpy.context.scene
    for o in [o for o in bpy.data.objects if o.type in ('CAMERA', 'LIGHT')]:
        bpy.data.objects.remove(o)
    bpy.ops.object.light_add(type='SUN', location=(0, 0, 50))
    sun = bpy.context.object
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(42), math.radians(0), math.radians(-150))
    bpy.ops.object.camera_add(location=cam_loc)
    cam = bpy.context.object
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = ortho
    scene.camera = cam
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes['Background']
    bg.inputs[0].default_value = (0.62, 0.8, 0.95, 1)
    bg.inputs[1].default_value = 0.75
    scene.view_settings.view_transform = 'Standard'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def render_each(names, folder):
    """One framed render per model, seen from the front-left like the game camera."""
    folder.mkdir(exist_ok=True)
    for c in bpy.data.collections:
        c.hide_render = True
    for name in names:
        coll = bpy.data.collections.new('R_' + name)
        bpy.context.scene.collection.children.link(coll)
        place(name, (0, 0, 0), 1, coll)
        pts = [o.matrix_world @ Vector(v) for o in coll.objects for v in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        mid = (lo + hi) / 2
        size = max((hi - lo).length, 2)
        # Roblox front is -Z, which is +Y in Blender: look from the front, a bit left and above.
        d = Vector((-0.55, 1.0, 0.62)).normalized() * size * 3
        render(folder / (name + '.png'), tuple(mid + d), tuple(mid), size * 1.08, (520, 520))
        coll.hide_render = True


render_each(list(models), OUT / 'renders')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'S11 world models.blend'))
print('S11_WORLD_OK', {k: len(v) for k, v in models.items()})
