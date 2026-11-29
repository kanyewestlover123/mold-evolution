"""S20: the 98 plants of zones 7-20, authored as studded blocks (the S11/S19 way).

Plain Python: defines every plant and writes assets/s20/plants.json.
tools/s20_blender_plants.py imports this inside Blender to render the galleries,
and tools/s20_export_plants.py turns the JSON into src/ReplicatedStorage/PlantArtData.lua.

Coordinates are Roblox studs at plant Size 1: Y up, the plant faces -Z, feet on y = 0.
PlantModels adds the face (eyes, cheeks, mouth, brows) on top of these pieces, at
FACE + the plant's face offset, so every head keeps its front at z = -0.8.

Each piece: n name, s size, p position, r rotation (radians, CFrame.Angles order),
c colour (a role "Body"/"Accent"/"Leaf"/"Stem"/"Root" or RGB), d shade (-1 darker .. 1 lighter),
m material slot (Main/Accent/Trim/Leaf/Glass/Metal/Soft, see Config.PlantMaterials),
t pose tag (L-1/L1 leaf arm, F-1/F1 foot), g animation group.
Each plant can also carry anim (spin, swing, bob), emit (particles) and flags.
"""
import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 's20'
CONFIG = ROOT / 'src' / 'ReplicatedStorage' / 'Config.lua'
TAU = math.tau
PI = math.pi

# The face PlantModels adds (copied here only so Blender renders look like the game)
FACE_Y = 3.5
FACE_Z = -0.83

plants = {}
cur = None


def begin(pid):
    global cur
    cur = {'pieces': [], 'anim': [], 'emit': [], 'face': [0, 0], 'flags': {}}
    plants[pid] = cur


def box(n, size, at, c, rot=(0, 0, 0), m=None, g=None, t='', d=0.0):
    piece = {'n': n, 's': [round(max(v, 0.08), 3) for v in size], 'p': [round(v, 3) for v in at],
             'r': [round(v, 4) for v in rot], 'c': c if isinstance(c, str) else list(c), 'd': round(d, 3)}
    if m:
        piece['m'] = m
    if g:
        piece['g'] = g
    if t:
        piece['t'] = t
    cur['pieces'].append(piece)


def face(dy=0.0, dz=0.0):
    cur['face'] = [round(dy, 3), round(dz, 3)]


def flag(**kw):
    cur['flags'].update(kw)


def spin(g, axis, hub, rate):
    cur['anim'].append({'g': g, 'kind': 'spin', 'axis': axis, 'hub': [round(v, 3) for v in hub], 'rate': rate})


def swing(g, axis, hub, amp, rate):
    cur['anim'].append({'g': g, 'kind': 'swing', 'axis': axis, 'hub': [round(v, 3) for v in hub], 'amp': amp, 'rate': rate})


def bob(g, amp, rate):
    cur['anim'].append({'g': g, 'kind': 'bob', 'amp': amp, 'rate': rate})


def emit(kind, at, size):
    cur['emit'].append({'kind': kind, 'at': [round(v, 3) for v in at], 'size': [round(v, 3) for v in size]})


# ---------------------------------------------------------------------------------
# Shape helpers (all positions in studs, plant faces -Z)
# ---------------------------------------------------------------------------------

def blob(n, center, sx, sy, sz, c, m=None, g=None, d=0.0):
    """A rounded voxel lump from 3 boxes (core plus a wide and a deep slab)."""
    x, y, z = center
    box(n, (sx * 0.78, sy, sz * 0.78), (x, y, z), c, m=m, g=g, d=d)
    box(n, (sx, sy * 0.68, sz * 0.82), (x, y, z), c, m=m, g=g, d=d)
    box(n, (sx * 0.82, sy * 0.68, sz), (x, y, z), c, m=m, g=g, d=d)


def head(c='Body', size=(2.1, 1.8, 1.6), at=(0, 3.3, 0), m=None, d=0.0, round_=True):
    """The face block. Keep its front at z = -0.8 (or move the face with face())."""
    if round_:
        blob('Head', at, size[0], size[1], size[2], c, m=m, d=d)
    else:
        box('Head', size, at, c, m=m, d=d)


def ring_xy(n, count, R, center, size, c, phase=PI / 2, m=None, g=None, d=0.0, alt=None, arc=TAU):
    """Pieces around a circle facing the camera (XY plane), long axis pointing out."""
    cx, cy, cz = center
    for k in range(count):
        a = phase + k * arc / count
        col = alt[k % len(alt)] if alt else c
        box(n, size, (cx + math.cos(a) * R, cy + math.sin(a) * R, cz), col, (0, 0, a - PI / 2), m=m, g=g, d=d)


def ring_xz(n, count, R, center, size, c, phase=0.0, m=None, g=None, d=0.0, alt=None, tilt=0.0):
    """Pieces around a flat circle (XZ plane), long axis (X) along the circle."""
    cx, cy, cz = center
    for k in range(count):
        a = phase + k * TAU / count
        col = alt[k % len(alt)] if alt else c
        box(n, size, (cx + math.cos(a) * R, cy, cz + math.sin(a) * R), col, (tilt, -a + PI / 2, 0), m=m, g=g, d=d)


def spokes_xz(n, count, R, center, size, c, phase=0.0, droop=0.0, m=None, g=None, d=0.0, alt=None):
    """Pieces pointing outwards from a centre on a flat circle (petals seen from above)."""
    cx, cy, cz = center
    for k in range(count):
        a = phase + k * TAU / count
        col = alt[k % len(alt)] if alt else c
        box(n, size, (cx + math.cos(a) * R, cy - droop, cz + math.sin(a) * R), col, (0, -a, droop), m=m, g=g, d=d)


def arc_xy(n, R, thick, depth, center, c, segs, a0=0.0, a1=PI, m=None, g=None, d=0.0):
    cx, cy, cz = center
    seg = 2 * R * math.sin((a1 - a0) / segs / 2) * 1.15
    for k in range(segs):
        a = a0 + (k + 0.5) * (a1 - a0) / segs
        col = c[k % len(c)] if isinstance(c, list) else c
        box(n, (seg, thick, depth), (cx + math.cos(a) * R, cy + math.sin(a) * R, cz), col, (0, 0, a + PI / 2), m=m, g=g, d=d)


def star5(n, center, R, w, depth, c, m=None, g=None, d=0.0, phase=PI / 2):
    """A chunky five-point star facing the camera."""
    ring_xy(n, 5, R * 0.55, center, (w, R * 1.05, depth), c, phase=phase, m=m, g=g, d=d)
    box(n, (R * 0.95, R * 0.95, depth * 1.05), center, c, m=m, g=g, d=d)


def leaf_arms(c='Leaf', size=(1.3, 0.32, 0.75), y=1.8, x=1.2, tilt=0.5, m=None, d=0.0, shape='leaf'):
    for side in (-1, 1):
        box('LeafArm', size, (x * side, y, 0), c, (0, 0, tilt * side), m=m, t='L%d' % side, d=d)


def feet(c='Root', size=(0.7, 0.5, 0.95), x=0.5, z=-0.12, m=None, d=0.0):
    for side in (-1, 1):
        box('Foot', size, (x * side, size[1] / 2, z), c, m=m, t='F%d' % side, d=d)


def sprig(at, c_stem='Stem', c_leaf='Leaf', h=0.7, leaf=0.8):
    x, y, z = at
    box('SprigStem', (0.22, h, 0.22), (x, y + h / 2, z), c_stem)
    box('SprigLeaf', (leaf, 0.22, 0.45), (x + leaf * 0.45, y + h * 0.85, z), c_leaf, (0, 0, 0.45))


def lighter(c, k):
    return tuple(int(round(v + (255 - v) * k)) for v in c)


def darker(c, k):
    return tuple(int(round(v * (1 - k))) for v in c)


WHITE = (255, 255, 255)
CREAM = (255, 246, 222)
GOLD = (255, 205, 55)
GOLD_LIGHT = (255, 232, 130)
WOOD = (196, 140, 78)
WOOD_DARK = (150, 98, 52)
STONE = (205, 207, 214)
SAND = (240, 222, 170)
BRASS = (222, 170, 70)
BRASS_DARK = (176, 128, 52)
SILVER = (220, 226, 238)
CLOUD = (248, 251, 255)
INK = (60, 65, 80)
RED = (232, 70, 62)
ORANGE = (255, 140, 40)
YELLOW = (255, 222, 60)
SKY = (120, 195, 255)
TEAL = (60, 200, 190)
PINK = (255, 150, 200)
MINT = (150, 235, 190)
LEAF = (130, 225, 85)
DEEP_LEAF = (70, 175, 60)


# =================================================================================
# Zone bodies: each zone has one body form and one material language
# (see Config.PlantMaterials). The head and crown carry each plant's identity.
# =================================================================================

def body_sky(arm='Leaf'):
    # a stem standing in a little cloud
    feet(CLOUD, (0.8, 0.5, 0.95), m='Soft')
    box('Stem', (1.2, 1.5, 1.1), (0, 1.55, 0), 'Stem')
    box('Belly', (0.8, 0.8, 0.12), (0, 1.55, -0.6), 'Leaf')
    for x, y, z, s in ((-0.75, 0.75, 0, 1.0), (0.75, 0.75, 0.05, 1.05), (0, 0.8, -0.55, 0.95), (0, 0.85, 0.55, 1.0), (0, 1.1, 0, 1.25)):
        blob('Cloud', (x, y, z), 1.1 * s, 0.75 * s, 1.0 * s, CLOUD, m='Soft')
    leaf_arms(arm, (1.2, 0.3, 0.7), y=1.95, x=1.15)


def body_autumn(arm=(240, 140, 40)):
    # a little woven bushel basket
    feet(WOOD_DARK, (0.7, 0.45, 0.9), m='Trim')
    box('Basket', (1.9, 1.3, 1.7), (0, 1.1, 0), WOOD, m='Trim')
    for y in (0.7, 1.15, 1.6):
        box('Weave', (1.98, 0.16, 1.78), (0, y, 0), WOOD_DARK, m='Trim')
    box('Rim', (2.15, 0.28, 1.95), (0, 1.86, 0), (220, 168, 98), m='Trim')
    box('Stem', (0.9, 0.7, 0.9), (0, 2.2, 0), 'Stem')
    leaf_arms(arm, (1.25, 0.3, 0.8), y=2.05, x=1.3, tilt=0.55)


def body_coral(arm=(60, 200, 170)):
    # a sand mound with a scallop-shell skirt and starfish feet
    for side in (-1, 1):
        box('Foot', (0.85, 0.35, 0.85), (0.55 * side, 0.18, -0.15), (255, 150, 110), (0, 0.6 * side, 0), t='F%d' % side)
    box('Sand', (2.0, 0.6, 1.8), (0, 0.55, 0), SAND, m='Trim')
    ring_xz('Shell', 6, 0.95, (0, 0.95, 0), (0.8, 0.5, 0.32), (255, 190, 170), alt=[(255, 190, 170), (255, 225, 205)], m='Accent')
    box('Stem', (1.15, 1.3, 1.05), (0, 1.75, 0), 'Stem')
    box('Belly', (0.75, 0.7, 0.12), (0, 1.7, -0.56), (255, 230, 210))
    leaf_arms(arm, (1.2, 0.32, 0.7), y=2.0, x=1.15)


def body_candy(arm=(120, 220, 150)):
    # a striped cupcake wrapper with gumdrop feet
    for side in (-1, 1):
        box('Foot', (0.75, 0.5, 0.85), (0.5 * side, 0.25, -0.12), 'Accent', t='F%d' % side, m='Main')
        box('Foot', (0.5, 0.25, 0.6), (0.5 * side, 0.6, -0.12), 'Accent', d=0.25, m='Main')
    box('Wrapper', (1.75, 1.2, 1.6), (0, 1.15, 0), (255, 240, 245), m='Main')
    for k, x in enumerate((-0.7, -0.35, 0, 0.35, 0.7)):
        box('Pleat', (0.16, 1.24, 1.66), (x, 1.15, 0), (255, 160, 200) if k % 2 == 0 else (150, 215, 255), m='Main')
    box('Frosting', (2.05, 0.45, 1.9), (0, 1.95, 0), (255, 252, 250), m='Main')
    leaf_arms(arm, (1.2, 0.3, 0.7), y=2.0, x=1.25)


def body_blossom(arm=(110, 200, 90)):
    # a glazed porcelain pot with blue bands, on wooden clogs
    feet(WOOD, (0.7, 0.38, 0.95), m='Trim')
    box('Pot', (1.75, 1.35, 1.6), (0, 1.1, 0), (250, 252, 255), m='Main')
    box('Band', (1.82, 0.18, 1.67), (0, 0.65, 0), (70, 130, 230), m='Main')
    box('Band', (1.82, 0.18, 1.67), (0, 1.5, 0), (70, 130, 230), m='Main')
    box('Flower', (0.36, 0.36, 0.08), (-0.45, 1.08, -0.84), (70, 130, 230))
    box('Flower', (0.36, 0.36, 0.08), (0.45, 1.08, -0.84), (70, 130, 230))
    box('Rim', (2.0, 0.26, 1.85), (0, 1.88, 0), (235, 240, 250), m='Main')
    box('Stem', (0.85, 0.6, 0.85), (0, 2.2, 0), 'Stem')
    leaf_arms(arm, (1.25, 0.28, 0.65), y=2.0, x=1.25, tilt=0.6)


def body_crystal(arm=(120, 220, 200)):
    # a white stone block with crystal shards
    feet(STONE, (0.75, 0.45, 0.95), m='Trim')
    box('Stone', (1.9, 1.1, 1.7), (0, 0.95, 0), STONE, m='Trim')
    box('StoneTop', (1.55, 0.35, 1.4), (0, 1.65, 0), lighter(STONE, 0.4), m='Trim')
    box('Shard', (0.38, 0.9, 0.38), (-0.95, 1.2, 0.55), 'Accent', (0.2, 0, 0.35), m='Glass')
    box('Shard', (0.32, 0.7, 0.32), (0.95, 1.05, 0.6), 'Accent', (-0.2, 0, -0.3), m='Glass')
    box('Shard', (0.3, 0.6, 0.3), (0.75, 1.15, -0.85), 'Body', (-0.3, 0, -0.2), m='Glass')
    box('Stem', (0.9, 0.7, 0.9), (0, 2.15, 0), 'Stem')
    leaf_arms(arm, (1.2, 0.3, 0.7), y=2.0, x=1.2)


def body_rainbow(arm=(90, 210, 120)):
    # standing on a lily pad in a splash of water
    for side in (-1, 1):
        box('Foot', (0.65, 0.4, 0.9), (0.5 * side, 0.55, -0.1), 'Root', t='F%d' % side)
    box('Pad', (2.6, 0.22, 2.4), (0, 0.22, 0), (80, 200, 100))
    box('PadNotch', (0.5, 0.24, 1.0), (0.6, 0.23, -0.9), (120, 225, 140))
    ring_xz('Splash', 8, 1.35, (0, 0.5, 0), (0.6, 0.45, 0.25), (150, 215, 255), m='Glass')
    box('Stem', (1.15, 1.6, 1.05), (0, 1.55, 0), 'Stem')
    box('Belly', (0.75, 0.8, 0.12), (0, 1.5, -0.56), 'Leaf')
    leaf_arms(arm, (1.25, 0.32, 0.72), y=1.95, x=1.2)


def body_clock(arm=(120, 200, 90)):
    # a brass gearbox with rivets and a wind-up key on its back
    feet(BRASS_DARK, (0.7, 0.45, 0.9), m='Metal')
    box('Box', (1.8, 1.4, 1.6), (0, 1.15, 0), (110, 185, 210), m='Main')
    box('Trim', (1.9, 0.2, 1.7), (0, 0.5, 0), BRASS, m='Metal')
    box('Trim', (1.9, 0.2, 1.7), (0, 1.8, 0), BRASS, m='Metal')
    for x in (-0.6, 0.6):
        box('Rivet', (0.18, 0.18, 0.08), (x, 1.15, -0.84), BRASS_DARK, m='Metal')
    box('KeyShaft', (0.22, 0.22, 0.6), (0, 1.25, 1.05), BRASS, m='Metal')
    box('KeyWing', (1.0, 0.45, 0.14), (0, 1.25, 1.4), BRASS, m='Metal', g='key')
    box('KeyWing', (0.45, 0.9, 0.14), (0, 1.25, 1.4), BRASS, m='Metal', g='key')
    spin('key', 'z', (0, 1.25, 1.4), 2.2)
    box('Stem', (0.85, 0.6, 0.85), (0, 2.15, 0), 'Stem')
    leaf_arms(arm, (1.2, 0.3, 0.7), y=2.0, x=1.25)


def body_storm(arm=(150, 220, 90)):
    # a copper rod pot with a little white cloud tuft round it
    feet((200, 120, 80), (0.7, 0.45, 0.9), m='Metal')
    box('Pot', (1.6, 1.15, 1.5), (0, 0.95, 0), (215, 135, 90), m='Metal')
    box('Band', (1.68, 0.2, 1.58), (0, 1.25, 0), YELLOW, m='Main')
    for x, z, s in ((-0.85, -0.2, 0.9), (0.85, 0.1, 0.95), (0, 0.75, 1.0), (0.2, -0.8, 0.8)):
        blob('Tuft', (x, 1.75, z), 1.0 * s, 0.6 * s, 0.9 * s, CLOUD, m='Soft')
    box('Stem', (1.0, 0.9, 0.95), (0, 2.0, 0), 'Stem')
    leaf_arms(arm, (1.25, 0.3, 0.7), y=2.0, x=1.25, tilt=0.65)


def body_ruins(arm=(90, 190, 90)):
    # a carved sandstone drum with a gold band
    feet((205, 170, 110), (0.7, 0.45, 0.95), m='Trim')
    box('Drum', (1.9, 1.3, 1.75), (0, 1.05, 0), (238, 212, 160), m='Trim')
    box('Groove', (1.96, 0.12, 1.81), (0, 0.8, 0), (210, 180, 125), m='Trim')
    box('GoldBand', (2.0, 0.24, 1.86), (0, 1.45, 0), GOLD, m='Metal')
    box('Glyph', (0.4, 0.4, 0.08), (0, 1.0, -0.92), (210, 160, 70), m='Metal')
    box('Cap', (2.1, 0.25, 1.95), (0, 1.82, 0), (245, 225, 180), m='Trim')
    box('Stem', (0.85, 0.6, 0.85), (0, 2.15, 0), 'Stem')
    leaf_arms(arm, (1.25, 0.3, 0.75), y=2.0, x=1.3)


def body_moon(arm=(160, 230, 150)):
    # a pale moon rock with little craters
    feet((200, 200, 215), (0.75, 0.45, 0.95), m='Trim')
    blob('Rock', (0, 1.0, 0), 2.0, 1.2, 1.8, (226, 228, 240), m='Trim')
    for x, y, z in ((-0.55, 1.15, -0.9), (0.5, 0.75, -0.9), (0.85, 1.35, -0.6)):
        box('Crater', (0.4, 0.34, 0.08), (x, y, z), (196, 198, 214), m='Trim')
    box('Stem', (0.95, 0.85, 0.9), (0, 2.0, 0), 'Stem')
    leaf_arms(arm, (1.2, 0.3, 0.7), y=2.0, x=1.25)


def body_asteroid(arm=(110, 220, 150)):
    # floating on a mini asteroid with a grass top
    for side in (-1, 1):
        box('Foot', (0.65, 0.4, 0.85), (0.5 * side, 1.35, -0.1), 'Root', t='F%d' % side)
    blob('Asteroid', (0, 0.75, 0), 2.2, 1.0, 2.0, (200, 196, 210), m='Trim')
    box('Rock', (1.2, 0.5, 1.1), (0.1, 0.2, 0.05), (178, 174, 192), m='Trim')
    box('Grass', (2.0, 0.22, 1.85), (0, 1.25, 0), (110, 215, 90))
    box('Stem', (1.05, 1.0, 0.95), (0, 1.9, 0), 'Stem')
    leaf_arms(arm, (1.2, 0.3, 0.7), y=2.05, x=1.2)
    flag(float=0.35)


def body_dream(arm=(170, 230, 200)):
    # a plump pillow with tassel corners, on slippers
    feet((255, 200, 220), (0.75, 0.45, 1.0), m='Soft')
    blob('Pillow', (0, 1.05, 0), 2.2, 1.0, 1.9, (215, 225, 255), m='Soft')
    for x in (-1.05, 1.05):
        for z in (-0.9, 0.9):
            box('Tassel', (0.22, 0.32, 0.22), (x, 0.7, z), GOLD_LIGHT, m='Soft')
    box('Button', (0.3, 0.3, 0.1), (0, 1.1, -0.98), (255, 235, 160), m='Soft')
    box('Stem', (0.95, 0.8, 0.9), (0, 1.95, 0), 'Stem')
    leaf_arms(arm, (1.25, 0.32, 0.75), y=2.0, x=1.25)


def body_genesis(arm=(120, 220, 90)):
    # a tangle of roots round a golden seed shell
    for side in (-1, 1):
        box('Foot', (0.8, 0.45, 1.0), (0.55 * side, 0.22, -0.1), (170, 120, 70), t='F%d' % side)
        box('RootCurl', (0.9, 0.3, 0.3), (0.95 * side, 0.4, 0.55), (170, 120, 70), (0, 0, 0.6 * side))
    blob('Seed', (0, 1.1, 0), 1.75, 1.35, 1.6, GOLD, m='Metal')
    box('SeedLine', (0.16, 1.3, 1.66), (0, 1.1, 0), (235, 175, 40), m='Metal')
    box('Stem', (0.9, 0.75, 0.9), (0, 2.1, 0), 'Stem')
    leaf_arms(arm, (1.35, 0.32, 0.8), y=2.05, x=1.3, m='Leaf')


BODY = {7: body_sky, 8: body_autumn, 9: body_coral, 10: body_candy, 11: body_blossom, 12: body_crystal,
        13: body_rainbow, 14: body_clock, 15: body_storm, 16: body_ruins, 17: body_moon, 18: body_asteroid,
        19: body_dream, 20: body_genesis}


# =================================================================================
# 7 SKY GARDEN
# =================================================================================

def p_Cloudcot():
    body_sky()
    head(CLOUD, (2.2, 1.8, 1.6), m='Soft')
    for x, y, z, s in ((-1.0, 4.1, 0.2, 1.0), (0.1, 4.45, 0.25, 1.2), (1.05, 4.05, 0.15, 0.95), (-1.25, 3.2, 0.3, 0.8), (1.25, 3.15, 0.3, 0.8)):
        blob('Puff', (x, y, z), 1.2 * s, 0.9 * s, 1.1 * s, CLOUD, m='Soft')
    for x, y in ((-0.7, 5.25), (0.75, 5.1)):
        box('Drop', (0.32, 0.45, 0.32), (x, y, 0.1), 'Accent', g='drops', m='Glass')
        box('DropTip', (0.18, 0.2, 0.18), (x, y + 0.3, 0.1), 'Accent', g='drops', m='Glass')
    bob('drops', 0.18, 2.2)


def p_CometCarambola():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    star5('Star', (0, 3.4, 0.35), 2.0, 0.9, 1.2, 'Body', d=-0.05)
    for k, (y, s) in enumerate(((4.9, 0.9), (5.3, 0.7), (5.6, 0.5))):
        box('Tail', (s, s * 0.6, 0.5), (0.55 + k * 0.55, y, 0.6), 'Accent', (0, 0, -0.4), g='tail')
    box('Spark', (0.3, 0.3, 0.3), (-0.9, 5.0, 0.4), WHITE, (0, 0, 0.78), g='tail')
    swing('tail', 'z', (0, 4.5, 0.6), 0.12, 1.4)


def p_Moonmallow():
    body_sky()
    box('Mallow', (2.1, 1.9, 1.6), (0, 3.3, 0), 'Body', m='Soft')
    box('Mallow', (1.6, 1.9, 1.95), (0, 3.3, 0.18), 'Body', m='Soft')
    box('MallowTop', (1.75, 0.2, 1.75), (0, 4.3, 0.15), 'Accent', m='Soft')
    arc_xy('Moon', 0.75, 0.38, 0.4, (0, 5.2, 0.2), (255, 232, 120), 5, a0=PI * 0.6, a1=PI * 1.9)
    box('MoonStar', (0.25, 0.25, 0.25), (0.45, 5.55, 0.2), WHITE, (0, 0, 0.78))


def p_NimbusNectar():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    # pitcher cup rising behind the head, with a lid and a cloud on the lid
    box('Cup', (2.3, 1.2, 1.3), (0, 4.3, 0.45), 'Body', d=-0.1)
    box('CupRim', (2.5, 0.3, 1.5), (0, 4.95, 0.45), 'Accent')
    box('Nectar', (2.0, 0.12, 1.1), (0, 5.06, 0.45), (255, 225, 90), m='Glass')
    box('Lid', (1.6, 0.25, 1.3), (0.55, 5.6, 0.65), 'Body', (0.5, 0, -0.35))
    blob('LidCloud', (0.9, 6.05, 0.85), 1.0, 0.6, 0.85, CLOUD, m='Soft')
    for x in (-1.25, 1.25):
        box('NectarDrop', (0.26, 0.36, 0.26), (x, 3.8, -0.2), (255, 225, 90), g='drops', m='Glass')
    bob('drops', 0.15, 2.6)


def p_OrbitOlive():
    body_sky()
    box('Olive', (1.95, 2.3, 1.6), (0, 3.45, 0), 'Body')
    box('Olive', (1.5, 2.55, 1.6), (0, 3.45, 0.1), 'Body')
    box('Olive', (2.15, 1.6, 1.6), (0, 3.45, 0.05), 'Body')
    box('OliveCap', (0.5, 0.35, 0.5), (0, 4.8, 0.1), 'Stem')
    sprig((0, 4.95, 0.1), h=0.5)
    ring_xz('Ring', 10, 1.7, (0, 3.6, 0.15), (1.1, 0.16, 0.3), GOLD_LIGHT, g='ring', tilt=0.0)
    box('Moon', (0.42, 0.42, 0.42), (1.7, 3.6, 0.15), (255, 235, 160), g='ring')
    box('Moon', (0.3, 0.3, 0.3), (-1.7, 3.6, 0.15), SKY, g='ring')
    spin('ring', 'y', (0, 3.6, 0.15), 0.9)


def p_AsterAstronaut():
    body_sky((200, 205, 225))
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Petal', 10, 1.55, (0, 3.35, 0.35), (0.38, 1.2, 0.5), 'Body', d=0.15)
    ring_xy('PetalTip', 10, 2.05, (0, 3.35, 0.4), (0.3, 0.4, 0.45), 'Accent', phase=PI / 2 + TAU / 20)
    # the glass helmet bubble and an antenna
    box('Helmet', (2.5, 2.3, 0.15), (0, 3.35, -1.0), (200, 235, 255), m='Glass')
    box('HelmetRim', (2.7, 0.3, 2.2), (0, 2.25, 0), SILVER, m='Metal')
    box('Antenna', (0.14, 0.9, 0.14), (0.6, 4.65, 0), SILVER, m='Metal')
    box('AntennaBall', (0.32, 0.32, 0.32), (0.6, 5.2, 0), (255, 120, 120), g='blink')
    bob('blink', 0.06, 4)
    face(0, -0.02)


def p_PrismParagon():
    body_sky()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Lotus', 8, 1.15, (0, 2.0, 0.1), (1.35, 0.3, 0.7), 'Body', droop=-0.35, d=0.12)
    spokes_xz('LotusIn', 6, 0.75, (0, 4.2, 0.2), (0.9, 0.3, 0.55), 'Body', droop=-0.45, phase=0.5, d=-0.08)
    # a floating prism that turns, with rainbow faces
    for k, col in enumerate([(255, 120, 150), (255, 200, 80), (120, 230, 140), (90, 200, 255)]):
        a = k * TAU / 4
        box('Prism', (0.55, 1.4, 0.18), (math.cos(a) * 0.3, 5.7, math.sin(a) * 0.3 + 0.2), col, (0, -a + PI / 2, 0), m='Glass', g='prism')
    box('PrismTop', (0.4, 0.4, 0.4), (0, 6.5, 0.2), WHITE, (0.6, 0.78, 0), m='Glass', g='prism')
    spin('prism', 'y', (0, 5.7, 0.2), 1.2)
    bob('prism', 0.2, 1.5)


# =================================================================================
# 8 AUTUMN ORCHARD
# =================================================================================

def p_CrabappleCub():
    body_autumn()
    blob('Apple', (0, 3.4, 0.05), 2.4, 2.1, 1.75, 'Body')
    box('AppleShine', (0.35, 0.5, 0.08), (0.85, 4.0, -0.83), lighter((230, 60, 60), 0.5))
    box('Dimple', (0.5, 0.15, 0.5), (0, 4.42, 0.05), 'Body', d=-0.25)
    box('Stalk', (0.2, 0.6, 0.2), (0, 4.75, 0.05), WOOD_DARK, (0, 0, -0.2))
    box('Leaf', (0.9, 0.2, 0.5), (0.5, 4.9, 0.05), 'Accent', (0, 0, 0.35))
    face(0, -0.05)


def p_MapleTwirl():
    body_autumn()
    head('Body', (2.1, 1.8, 1.6))
    # maple-leaf head: five points around the head, behind it
    for a, L in ((PI / 2, 1.6), (PI / 2 + 1.1, 1.3), (PI / 2 - 1.1, 1.3), (PI / 2 + 2.2, 1.0), (PI / 2 - 2.2, 1.0)):
        box('MaplePoint', (0.85, L, 0.5), (math.cos(a) * 1.2, 3.35 + math.sin(a) * 1.2, 0.35), 'Body', (0, 0, a - PI / 2), d=-0.05)
    box('MapleVein', (0.14, 1.4, 0.06), (0, 4.6, 0.08), 'Accent')
    # spinning seed wings on top
    box('SeedHub', (0.36, 0.36, 0.36), (0, 5.55, 0), (170, 110, 60), g='wings')
    for s in (-1, 1):
        box('SeedWing', (1.2, 0.12, 0.5), (0.65 * s, 5.6, 0), (230, 190, 120), (0, 0, 0.18 * s), g='wings')
    spin('wings', 'y', (0, 5.55, 0), 3.0)


def p_GourdGallant():
    body_autumn()
    blob('GourdLow', (0, 3.15, 0.05), 2.35, 1.75, 1.7, 'Body')
    blob('GourdTop', (0, 4.35, 0.1), 1.5, 1.1, 1.3, 'Body')
    for x in (-0.65, 0, 0.65):
        box('Stripe', (0.2, 1.5, 0.08), (x, 3.25 if x else 3.45, -0.86), 'Accent')
    box('Stripe', (0.2, 0.8, 0.08), (0, 4.4, -0.68), 'Accent')
    box('Curl', (0.2, 0.55, 0.2), (0, 5.15, 0.1), 'Stem')
    box('Curl', (0.55, 0.2, 0.2), (0.3, 5.42, 0.1), 'Stem')
    box('Curl', (0.2, 0.4, 0.2), (0.55, 5.3, 0.1), 'Stem')
    face(-0.25, -0.05)


def p_ChestnutChamp():
    body_autumn()
    head('Body', (2.1, 1.8, 1.6))
    box('Shell', (2.5, 1.3, 1.5), (0, 4.0, 0.4), 'Accent')
    # spikes all over the shell
    for k in range(9):
        a = PI * (0.1 + 0.8 * k / 8)
        box('Spike', (0.18, 0.75, 0.18), (math.cos(a) * 1.35, 3.7 + math.sin(a) * 1.15, 0.4), 'Accent', (0, 0, a - PI / 2), d=0.2)
        box('Spike', (0.18, 0.6, 0.18), (math.cos(a) * 1.2, 3.7 + math.sin(a) * 1.0, 1.0), 'Accent', (0, 0, a - PI / 2), d=0.1)
    box('Shine', (0.35, 0.35, 0.08), (-0.6, 3.95, -0.82), lighter((170, 100, 50), 0.4))


def p_PumpkinPaladin():
    body_autumn()
    for k, (x, w) in enumerate(((-0.95, 0.8), (-0.35, 0.8), (0.35, 0.8), (0.95, 0.8))):
        box('PumpkinRib', (w, 2.0, 1.65), (x, 3.35, 0.05), 'Body', d=-0.08 if k % 2 else 0.04)
    box('PumpkinRib', (2.3, 1.7, 1.7), (0, 3.35, 0.08), 'Body', d=-0.12)
    box('Stalk', (0.38, 0.65, 0.38), (0, 4.6, 0.05), (110, 160, 60))
    # the lantern glow peeking from a cut lid, and a knight's plume
    box('LidCut', (1.1, 0.12, 0.9), (0, 4.38, 0.05), (255, 220, 90), m='Glass')
    box('Plume', (0.35, 1.2, 0.35), (-0.5, 5.0, 0.3), (230, 60, 60), (0, 0, 0.4))
    box('Plume', (0.3, 0.9, 0.3), (-0.95, 5.25, 0.35), (230, 60, 60), (0, 0, 0.9))
    # shield on the left arm
    box('Shield', (0.9, 1.1, 0.18), (-1.75, 2.0, -0.35), SILVER, m='Metal')
    box('ShieldCross', (0.18, 0.8, 0.06), (-1.75, 2.0, -0.46), GOLD, m='Metal')
    emit('glow', (0, 4.45, 0.05), (1.0, 0.2, 0.8))


def p_RussetRegent():
    body_autumn()
    head('Body', (2.1, 1.8, 1.6))
    blob('Canopy', (0, 5.0, 0.3), 3.2, 1.6, 2.4, (240, 140, 40))
    blob('CanopyTop', (0, 5.9, 0.3), 2.0, 0.9, 1.7, (255, 175, 60))
    for x, y in ((-1.1, 4.6), (0.9, 4.55), (0.2, 5.4), (-0.6, 6.2), (1.2, 5.6)):
        box('GoldApple', (0.5, 0.5, 0.5), (x, y, -0.7), GOLD, m='Metal')
    for k, x in enumerate((-0.6, 0, 0.6)):
        box('Crown', (0.3, 0.55 if k != 1 else 0.75, 0.3), (x, 6.65, 0.3), GOLD, m='Metal')
    box('CrownBand', (1.6, 0.25, 0.6), (0, 6.4, 0.3), GOLD, m='Metal')


def p_EquinoxElm():
    body_autumn()
    head('Body', (2.1, 1.8, 1.6))
    blob('AutumnHalf', (-0.9, 5.1, 0.3), 1.9, 2.0, 2.3, (245, 130, 40))
    blob('StarHalf', (0.9, 5.1, 0.3), 1.9, 2.0, 2.3, (70, 110, 220), m='Glass')
    blob('Top', (-0.5, 6.25, 0.3), 1.2, 0.8, 1.5, (255, 175, 60))
    blob('Top', (0.5, 6.25, 0.3), 1.2, 0.8, 1.5, (90, 140, 240), m='Glass')
    for x, y in ((0.6, 5.6), (1.3, 4.7), (1.0, 6.3), (1.6, 5.4)):
        box('StarFleck', (0.22, 0.22, 0.22), (x, y, -0.86), WHITE, (0, 0, 0.78))
    for x, y in ((-1.2, 4.6), (-0.7, 5.8)):
        box('Leaf', (0.4, 0.4, 0.1), (x, y, -0.86), (255, 200, 80), (0, 0, 0.78))
    emit('stars', (0.9, 5.2, 0.3), (1.6, 1.8, 2.0))


# =================================================================================
# 9 CORAL LAGOON
# =================================================================================

def p_KelpKid():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for k, (x, h, tilt) in enumerate(((-0.75, 2.2, 0.2), (0, 2.7, -0.05), (0.75, 2.0, -0.25))):
        for j in range(3):
            box('Kelp', (0.45, h / 3, 0.22), (x + math.sin(j * 1.3 + k) * 0.18, 4.25 + h / 6 + j * h / 3, 0.35), 'Body', (0, 0, tilt + math.sin(j + k) * 0.25), d=0.05 * j, g='kelp')
    swing('kelp', 'z', (0, 4.2, 0.35), 0.12, 1.1)


def p_AnemonePuff():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(11):
        a = PI * (0.05 + 0.9 * k / 10)
        box('Tentacle', (0.32, 1.0, 0.32), (math.cos(a) * 1.25, 3.55 + math.sin(a) * 1.1, 0.25), 'Body', (0, 0, a - PI / 2), d=0.1, g='wiggle')
        box('TentacleTip', (0.3, 0.3, 0.3), (math.cos(a) * 1.85, 3.55 + math.sin(a) * 1.65, 0.25), 'Accent', g='wiggle')
    swing('wiggle', 'z', (0, 3.6, 0.25), 0.08, 2.4)


def p_Shellbloom():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    # the open clam behind, with ridges, and a pearl on top
    arc_xy('ClamTop', 1.55, 0.5, 0.45, (0, 3.6, 0.7), 'Accent', 7, a0=0.1, a1=PI - 0.1)
    arc_xy('ClamLow', 1.5, 0.45, 0.45, (0, 3.2, 0.7), 'Accent', 6, a0=PI + 0.25, a1=TAU - 0.25, d=-0.1)
    for a in (0.6, 1.2, 1.9, 2.5):
        box('Ridge', (0.12, 1.2, 0.1), (math.cos(a) * 0.9, 3.6 + math.sin(a) * 0.9, 0.45), 'Accent', (0, 0, a - PI / 2), d=-0.2)
    box('Pearl', (0.65, 0.65, 0.65), (0, 4.6, -0.1), (250, 245, 255), m='Accent')
    box('Pearl', (0.5, 0.78, 0.5), (0, 4.6, -0.1), (250, 245, 255), m='Accent')


def p_CoralCrowner():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 1):
        box('Coral', (0.32, 1.5, 0.32), (0.55 * s, 4.75, 0.2), 'Body', (0, 0, -0.25 * s), d=0.1)
        box('Coral', (0.28, 0.9, 0.28), (1.0 * s, 5.2, 0.2), 'Body', (0, 0, -0.9 * s), d=0.1)
        box('Coral', (0.26, 0.8, 0.26), (0.65 * s, 5.75, 0.2), 'Body', (0, 0, -0.1 * s), d=0.15)
        box('CoralTip', (0.3, 0.3, 0.3), (1.35 * s, 5.45, 0.2), 'Accent')
        box('CoralTip', (0.3, 0.3, 0.3), (0.7 * s, 6.2, 0.2), 'Accent')
    box('Coral', (0.3, 1.1, 0.3), (0, 5.2, 0.4), 'Accent')


def p_PearlpodEmpress():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    for x, y, z, s in ((-1.25, 4.05, 0.35, 0.75), (1.25, 4.05, 0.35, 0.75), (-0.65, 4.65, 0.4, 0.7), (0.65, 4.65, 0.4, 0.7), (0, 4.95, 0.45, 0.8), (-1.5, 3.2, 0.4, 0.6), (1.5, 3.2, 0.4, 0.6)):
        box('Pearl', (s, s, s), (x, y, z), (252, 245, 255), m='Accent')
        box('PearlShine', (s * 0.3, s * 0.3, 0.06), (x - s * 0.18, y + s * 0.18, z - s / 2 - 0.02), WHITE)
    box('Tiara', (1.4, 0.22, 0.5), (0, 4.3, -0.4), 'Accent', m='Metal')
    box('TiaraGem', (0.36, 0.36, 0.2), (0, 4.5, -0.55), (90, 210, 255), (0, 0, 0.78), m='Glass')


def p_TidecrestMonarch():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    # curling wave petals: a crest of blue with white foam tips
    for k in range(7):
        a = PI * (0.0 + k / 6)
        r = 1.6
        x, y = math.cos(a) * r, 3.5 + math.sin(a) * r
        box('Wave', (0.7, 1.1, 0.55), (x, y, 0.35), 'Body', (0, 0, a - PI / 2), d=-0.05)
        box('Foam', (0.55, 0.35, 0.5), (x + math.cos(a + 0.8) * 0.45, y + math.sin(a + 0.8) * 0.45, 0.32), WHITE, (0, 0, a))
    for k, x in enumerate((-0.55, 0, 0.55)):
        box('Crown', (0.3, 0.55 if k != 1 else 0.8, 0.3), (x, 4.6, -0.2), 'Accent', m='Metal')
    box('CrownBand', (1.5, 0.22, 0.5), (0, 4.32, -0.2), 'Accent', m='Metal')


def p_NebulaNautilus():
    body_coral()
    head('Body', (2.1, 1.8, 1.6))
    # a big spiral shell behind the head, turning outward
    R = 0.45
    a = 0.0
    for k in range(13):
        R = 0.45 + k * 0.13
        a = k * 0.62
        s = 0.35 + k * 0.045
        box('Shell', (s, s, 0.6), (0.1 + math.cos(a) * R, 4.0 + math.sin(a) * R, 0.75), 'Body' if k % 2 else 'Accent', (0, 0, a), d=0.05 * (k % 3), g='swirl')
    for x, y in ((0.5, 4.6), (-0.8, 3.7), (1.2, 3.4), (-0.3, 5.3)):
        box('StarFleck', (0.2, 0.2, 0.2), (x, y, 0.4), WHITE, (0, 0, 0.78))
    emit('stars', (0.1, 4.0, 0.75), (2.6, 2.6, 0.6))
    spin('swirl', 'z', (0.1, 4.0, 0.75), 0.4)


# =================================================================================
# 10 CANDY CANYON
# =================================================================================

def p_GumdropSprout():
    body_candy()
    box('Gumdrop', (2.3, 1.2, 1.75), (0, 2.95, 0.05), 'Body', m='Main')
    box('Gumdrop', (1.9, 0.7, 1.55), (0, 3.85, 0.05), 'Body', m='Main')
    box('Gumdrop', (1.3, 0.45, 1.1), (0, 4.35, 0.05), 'Body', m='Main')
    for x, y, z in ((-0.7, 4.0, -0.75), (0.6, 4.25, -0.5), (-0.2, 4.55, -0.3), (0.9, 3.35, -0.9), (-0.95, 3.25, -0.9)):
        box('Sugar', (0.16, 0.16, 0.12), (x, y, z), WHITE)
    sprig((0, 4.55, 0.05))
    face(-0.4, -0.1)


def p_PeppermintPinwheel():
    body_candy()
    head(WHITE, (2.1, 1.8, 1.6), m='Main')
    # a peppermint disc behind and a pinwheel that spins on top
    ring_xy('Mint', 8, 1.25, (0, 3.35, 0.5), (0.8, 1.4, 0.4), WHITE, alt=[(235, 50, 60), WHITE], m='Main')
    box('Stick', (0.16, 1.1, 0.16), (0, 5.0, 0.0), WHITE, m='Main')
    box('PinHub', (0.3, 0.3, 0.3), (0, 5.6, -0.15), YELLOW, g='pin')
    for k in range(4):
        a = k * TAU / 4
        box('PinBlade', (0.95, 0.42, 0.1), (math.cos(a) * 0.5, 5.6 + math.sin(a) * 0.5, -0.15), [(235, 50, 60), (90, 200, 255), (255, 210, 60), (120, 220, 130)][k], (0, 0, a + 0.35), g='pin', m='Main')
    spin('pin', 'z', (0, 5.6, -0.15), 3.0)


def p_Flossbloom():
    body_candy()
    head('Body', (2.1, 1.8, 1.6), m='Soft')
    for x, y, z, s, c in ((-1.15, 3.9, 0.2, 1.0, 'Body'), (1.15, 3.9, 0.2, 1.0, 'Accent'), (-0.5, 4.6, 0.3, 1.15, 'Accent'), (0.6, 4.65, 0.25, 1.1, 'Body'), (0, 5.3, 0.3, 0.95, 'Body'), (-1.35, 3.0, 0.35, 0.7, 'Accent'), (1.35, 3.0, 0.35, 0.7, 'Body')):
        blob('Floss', (x, y, z), 1.2 * s, 0.95 * s, 1.15 * s, c, m='Soft')
    emit('sugar', (0, 4.6, 0.2), (2.6, 1.6, 1.6))


def p_LollipopLaird():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    # a giant swirl lollipop behind, a tam hat on top
    for k in range(14):
        R = 0.3 + k * 0.12
        a = k * 0.75
        box('Swirl', (0.55, 0.55, 0.3), (math.cos(a) * R, 4.35 + math.sin(a) * R, 0.75), (255, 90, 140) if k % 2 else (255, 240, 120), (0, 0, a), m='Main', g='lolly')
    box('LollyDisc', (2.9, 2.9, 0.2), (0, 4.35, 0.95), WHITE, m='Main', g='lolly')
    spin('lolly', 'z', (0, 4.35, 0.75), 0.7)
    box('LollyStick', (0.25, 1.8, 0.25), (1.6, 2.6, 0.9), WHITE, (0, 0, 0.2))
    box('Tam', (1.7, 0.3, 1.5), (0, 4.35, -0.05), (60, 150, 90))
    box('TamTop', (1.3, 0.25, 1.2), (0.15, 4.55, -0.05), (230, 60, 60))
    box('Pompom', (0.35, 0.35, 0.35), (0.2, 4.8, -0.05), (255, 220, 80))


def p_RockCandyRex():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    # sugar-crystal spikes down its back like a little dinosaur
    for k, (y, z, h) in enumerate(((4.6, -0.2, 0.9), (4.75, 0.35, 1.2), (4.55, 0.9, 1.0), (3.9, 1.3, 0.85), (3.1, 1.4, 0.7))):
        box('SugarSpike', (0.45, h, 0.45), (0, y, z), 'Accent', (0.5 + k * 0.2, 0.78, 0), m='Glass')
    for x, y, h in ((-0.95, 4.45, 0.7), (0.95, 4.45, 0.7)):
        box('SugarSpike', (0.4, h, 0.4), (x, y, 0.2), 'Accent', (0, 0.78, 0.4 * (1 if x < 0 else -1)), m='Glass')
    box('Tail', (0.6, 0.5, 1.2), (0, 1.4, 1.2), 'Body', (0.4, 0, 0))
    box('TailTip', (0.4, 0.7, 0.4), (0, 1.55, 1.85), 'Accent', (0.5, 0.78, 0), m='Glass')


def p_SherbetComet():
    body_candy()
    for k, (y, c) in enumerate(((2.75, (255, 160, 110)), (3.35, (255, 230, 120)), (3.95, (150, 230, 160)))):
        blob('Scoop', (0, y, 0.05), 2.3 - k * 0.2, 0.75, 1.7 - k * 0.05, c, m='Main')
    blob('ScoopTop', (0, 4.45, 0.1), 1.5, 0.7, 1.3, (255, 170, 200), m='Main')
    box('Cherry', (0.45, 0.45, 0.45), (0, 5.0, 0.1), (235, 50, 70), m='Main')
    for k in range(5):
        box('Sprinkle', (0.4, 0.14, 0.14), (0.6 + k * 0.45, 5.1 + k * 0.12, 0.6 + k * 0.08), [(255, 100, 150), (90, 200, 255), (255, 220, 60)][k % 3], (0, 0, -0.5), g='tail')
    swing('tail', 'y', (0, 4.5, 0.3), 0.15, 1.6)
    face(0.05, -0.05)


def p_SugarstarSeraph():
    body_candy()
    head('Body', (2.1, 1.8, 1.6))
    star5('Halo', (0, 5.6, 0.2), 1.3, 0.55, 0.3, (255, 240, 170), m='Glass', g='halo')
    spin('halo', 'z', (0, 5.6, 0.2), 0.6)
    for s in (-1, 1):
        for k in range(3):
            box('Wing', (1.5 - k * 0.3, 0.42, 0.25), (s * (1.75 + k * 0.25), 3.2 + k * 0.5, 0.55), (255, 250, 255) if k % 2 == 0 else 'Accent', (0, 0, s * (0.35 + k * 0.25)), g='wing%d' % (s + 2), m='Main')
    swing('wing1', 'z', (-1.1, 3.2, 0.55), 0.15, 2.0)
    swing('wing3', 'z', (1.1, 3.2, 0.55), -0.15, 2.0)
    emit('sparkle', (0, 5.6, 0.2), (1.6, 1.6, 0.4))


# =================================================================================
# 11 BLOSSOM HILLS
# =================================================================================

def p_BambooBopper():
    body_blossom()
    box('Bamboo', (2.0, 2.0, 1.6), (0, 3.4, 0), 'Body')
    box('Node', (2.1, 0.2, 1.7), (0, 2.6, 0), 'Body', d=-0.15)
    box('Node', (2.1, 0.2, 1.7), (0, 4.3, 0), 'Body', d=-0.15)
    for s in (-1, 1):
        box('Shoot', (0.45, 1.6, 0.45), (0.85 * s, 5.0, 0.3), 'Body', (0, 0, -0.12 * s))
        box('ShootNode', (0.5, 0.12, 0.5), (0.9 * s, 5.0, 0.3), 'Body', d=-0.15)
        box('ShootLeaf', (0.95, 0.18, 0.4), (1.3 * s, 5.7, 0.3), 'Accent', (0, 0, 0.5 * s))
    box('Shoot', (0.45, 1.0, 0.45), (0, 4.8, 0.5), 'Body')
    box('ShootLeaf', (0.9, 0.18, 0.4), (-0.4, 5.35, 0.5), 'Accent', (0, 0, -0.4))


def p_PlumPuff():
    body_blossom()
    blob('Plum', (0, 3.4, 0.05), 2.3, 2.1, 1.75, 'Body')
    box('Crease', (0.12, 1.6, 0.08), (0.75, 3.5, -0.86), 'Body', d=-0.2)
    box('Bloom', (0.2, 0.5, 0.2), (0, 4.7, 0.05), WOOD_DARK)
    for x, y, z in ((-0.8, 4.65, 0.1), (0.75, 4.75, 0.0), (0, 5.15, 0.2)):
        ring_xy('Blossom', 5, 0.27, (x, y, z - 0.2), (0.28, 0.4, 0.14), 'Accent')
        box('BlossomMid', (0.2, 0.2, 0.16), (x, y, z - 0.25), YELLOW)
    face(0, -0.05)


def p_WisteriaWaltz():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    box('Arbor', (3.6, 0.3, 1.0), (0, 5.0, 0.25), WOOD)
    box('ArborLeaf', (3.2, 0.3, 1.3), (0, 5.3, 0.25), (120, 200, 90))
    for k, x in enumerate((-1.6, -1.05, 1.05, 1.6)):
        for j in range(4 - k % 2):
            box('Bloom', (0.42 - j * 0.06, 0.4, 0.42 - j * 0.06), (x, 4.65 - j * 0.42, 0.25), 'Body' if j % 2 == 0 else 'Accent', g='curtain', d=0.1 * j)
    swing('curtain', 'z', (0, 5.0, 0.25), 0.06, 1.3)


def p_CamelliaCountess():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('PetalOut', 9, 1.55, (0, 3.4, 0.45), (1.0, 1.0, 0.45), 'Body', d=-0.12)
    ring_xy('PetalMid', 7, 1.15, (0, 4.55, 0.3), (0.75, 0.7, 0.45), 'Body', phase=PI / 2 + 0.4, d=0.08, arc=PI * 0.9)
    box('Heart', (0.6, 0.5, 0.5), (0, 4.95, 0.1), YELLOW)
    # a folding fan held in the right arm
    for k in range(5):
        a = 0.3 + k * 0.3
        box('Fan', (0.25, 1.0, 0.08), (1.85 + math.cos(a) * 0.4, 2.3 + math.sin(a) * 0.4, -0.45), 'Accent' if k % 2 else WHITE, (0, 0, a - PI / 2))


def p_PetalstormSakura():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    box('Branch', (0.4, 1.2, 0.4), (0, 4.6, 0.3), WOOD_DARK)
    box('Branch', (1.4, 0.3, 0.3), (-0.6, 5.0, 0.3), WOOD_DARK, (0, 0, 0.4))
    blob('Blossom', (-1.1, 5.4, 0.3), 1.8, 1.1, 1.8, 'Body', d=0.1)
    blob('Blossom', (0.8, 5.6, 0.3), 2.0, 1.2, 1.9, 'Body')
    blob('Blossom', (0, 6.3, 0.3), 1.6, 0.9, 1.6, 'Body', d=0.2)
    for x, y in ((-1.4, 5.3), (0.4, 5.25), (1.3, 6.0), (-0.4, 6.5)):
        box('Petal', (0.3, 0.3, 0.1), (x, y, -0.62), WHITE, (0, 0, 0.78))
    emit('petals', (0, 5.6, 0.3), (3.0, 1.4, 1.8))


def p_MoonpetalKoi():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    # a koi-shaped flower: side fins, a tail fin flicking behind, orange patches
    box('Patch', (0.8, 0.5, 0.08), (-0.5, 4.0, -0.82), (255, 140, 60))
    box('Patch', (0.5, 0.4, 0.08), (0.65, 2.7, -0.82), (255, 140, 60))
    for s in (-1, 1):
        box('Fin', (0.9, 1.1, 0.2), (1.35 * s, 3.4, 0.3), 'Accent', (0, 0, 0.5 * s))
    box('TailBase', (0.6, 0.6, 0.9), (0, 3.6, 1.1), 'Body', g='tail')
    for s in (-1, 1):
        box('TailFin', (0.5, 1.2, 0.2), (0.45 * s, 4.0, 1.6), 'Accent', (0, 0, -0.6 * s), g='tail')
    swing('tail', 'y', (0, 3.6, 0.8), 0.35, 2.2)
    arc_xy('Crescent', 0.6, 0.3, 0.3, (0, 5.0, 0.1), (255, 236, 140), 5, a0=PI * 0.6, a1=PI * 1.9)
    box('Whisker', (0.6, 0.08, 0.08), (-0.9, 2.95, -0.85), 'Body', (0, 0, 0.3), d=-0.3)
    box('Whisker', (0.6, 0.08, 0.08), (0.9, 2.95, -0.85), 'Body', (0, 0, -0.3), d=-0.3)


def p_ThousandLanternLily():
    body_blossom()
    head('Body', (2.1, 1.8, 1.6))
    spokes_xz('Lily', 6, 1.0, (0, 4.4, 0.2), (1.4, 0.25, 0.6), 'Body', droop=-0.5, d=0.1)
    box('Stamen', (0.2, 1.0, 0.2), (0, 5.0, 0.2), YELLOW)
    # lanterns hanging from arched stems on both sides
    for s in (-1, 1):
        box('Arch', (0.2, 1.7, 0.2), (1.55 * s, 4.6, 0.3), 'Stem', (0, 0, 0.35 * s))
        for k, (x, y) in enumerate(((1.95, 5.3), (2.25, 4.4))):
            box('Lantern', (0.5, 0.65, 0.5), (x * s, y - 0.55, 0.3), (240, 70, 60) if k == 0 else (255, 180, 60), g='lanterns')
            box('LanternCap', (0.56, 0.12, 0.56), (x * s, y - 0.2, 0.3), GOLD, g='lanterns')
    swing('lanterns', 'z', (0, 5.2, 0.3), 0.07, 1.7)
    emit('glow', (0, 4.6, 0.3), (4.4, 1.6, 0.6))


# =================================================================================
# 12 CRYSTAL CLIFFS
# =================================================================================

def p_QuartzQuill():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    for k, (x, h, a) in enumerate(((-0.35, 2.0, 0.25), (0.25, 2.6, -0.1), (0.85, 1.7, -0.45), (-0.95, 1.4, 0.55))):
        box('Quill', (0.42, h, 0.42), (x, 4.2 + h / 2, 0.3), 'Accent' if k % 2 else 'Body', (0, 0.78, a), m='Glass')
    box('QuillTip', (0.3, 0.3, 0.3), (0.12, 7.0, 0.3), WHITE, (0.6, 0.78, 0), m='Glass')


def p_GeodeNugget():
    body_crystal()
    head((180, 175, 190), (2.2, 1.9, 1.65), m='Trim')
    box('Face', (1.75, 1.35, 0.1), (0, 3.35, -0.8), 'Body')
    # the top half cracked open, full of crystals
    box('ShellBack', (2.3, 1.0, 1.0), (0, 4.6, 0.45), (170, 165, 182), m='Trim')
    for x, h, a in ((-0.7, 1.0, 0.4), (-0.2, 1.4, 0.1), (0.35, 1.2, -0.2), (0.8, 0.8, -0.5), (0, 0.9, 0.0)):
        box('Crystal', (0.38, h, 0.38), (x, 4.55 + h / 2, 0.05 if x != 0 else -0.3), 'Accent', (0, 0.78, a), m='Glass')
    for s in (-1, 1):
        box('Crack', (0.5, 0.12, 0.08), (0.75 * s, 4.15, -0.83), (120, 115, 130), (0, 0, 0.6 * s))


def p_TopazTulip():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    for s, h in ((-1, 2.5), (0, 2.8), (1, 2.5)):
        box('Facet', (1.0, h, 0.5), (0.85 * s, 3.8 + h / 2 - 1.1, 0.35), 'Body', (0, 0.0, -0.2 * s), m='Glass', d=0.08 * abs(s))
        box('FacetTip', (0.6, 0.6, 0.45), (0.9 * s, 3.8 + h - 0.85, 0.35), 'Accent', (0, 0, 0.78), m='Glass')


def p_OpalOrchid():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    cols = [(255, 190, 210), (180, 230, 255), (200, 255, 210), (255, 240, 170), (220, 210, 255)]
    for k, (a, L) in enumerate(((PI / 2, 1.5), (PI / 2 + 1.0, 1.7), (PI / 2 - 1.0, 1.7), (PI / 2 + 2.3, 1.3), (PI / 2 - 2.3, 1.3))):
        box('OpalPetal', (1.0, L, 0.3), (math.cos(a) * 1.45, 3.35 + math.sin(a) * 1.45, 0.35), cols[k], (0, 0, a - PI / 2), m='Glass')
    box('Lip', (0.9, 0.6, 0.4), (0, 2.25, -0.55), 'Accent', m='Glass')
    emit('sparkle', (0, 3.5, 0.3), (3.2, 3.0, 0.6))


def p_SapphireSentinel():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    # crystal helmet points and a crystal spear
    for x, h, a in ((-0.7, 0.9, 0.35), (0, 1.3, 0), (0.7, 0.9, -0.35)):
        box('HelmPoint', (0.45, h, 0.45), (x, 4.4 + h / 2, 0.1), 'Body', (0, 0.78, a), m='Glass')
    box('Visor', (2.2, 0.3, 1.7), (0, 4.15, 0), 'Accent', m='Glass')
    box('Spear', (0.18, 3.6, 0.18), (1.9, 2.8, -0.4), SILVER, m='Metal')
    box('SpearTip', (0.4, 0.8, 0.4), (1.9, 4.85, -0.4), 'Body', (0, 0.78, 0), m='Glass')
    box('Shield', (0.25, 1.4, 1.1), (-1.8, 2.1, -0.2), 'Body', m='Glass')


def p_DiamondDahlia():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Diamond', 12, 1.7, (0, 3.35, 0.4), (0.5, 0.85, 0.5), WHITE, m='Glass', alt=[(230, 245, 255), WHITE])
    ring_xy('DiamondIn', 8, 1.15, (0, 3.35, 0.55), (0.45, 0.6, 0.45), 'Accent', m='Glass', phase=PI / 2 + 0.4)
    box('Gem', (0.6, 0.6, 0.6), (0, 4.75, 0.0), WHITE, (0.6, 0.78, 0), m='Glass')
    emit('sparkle', (0, 3.4, 0.4), (3.6, 3.6, 0.8))


def p_HeartstoneRose():
    body_crystal()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('RosePetal', 8, 1.45, (0, 3.4, 0.45), (1.0, 1.05, 0.45), 'Body', d=-0.1, m='Glass')
    ring_xy('RoseInner', 5, 0.85, (0, 4.45, 0.3), (0.7, 0.6, 0.4), 'Body', d=0.15, arc=PI, phase=0.2)
    # a heart-shaped gem floating above
    for s in (-1, 1):
        box('Heart', (0.6, 0.6, 0.4), (0.25 * s, 5.55, 0.1), (255, 80, 120), (0, 0, 0.78), m='Glass', g='heart')
    box('Heart', (0.62, 0.62, 0.4), (0, 5.25, 0.1), (255, 80, 120), (0, 0, 0.78), m='Glass', g='heart')
    bob('heart', 0.15, 1.8)
    emit('sparkle', (0, 5.4, 0.1), (1.2, 1.2, 0.4))


# =================================================================================
# 13 RAINBOW FALLS
# =================================================================================

def p_DrizzleDaisy():
    body_rainbow()
    head('Accent', (2.1, 1.8, 1.6))
    ring_xy('Daisy', 12, 1.55, (0, 3.35, 0.35), (0.42, 1.25, 0.4), 'Body')
    blob('RainCloud', (0, 5.6, 0.3), 2.0, 0.7, 1.3, (230, 238, 250), m='Soft')
    for x in (-0.6, 0, 0.6):
        box('Raindrop', (0.18, 0.32, 0.18), (x, 4.9 - abs(x) * 0.3, 0.3), (120, 190, 255), g='rain', m='Glass')
    bob('rain', 0.25, 3.0)


def p_Splashpetal():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(9):
        a = PI * (0.05 + 0.9 * k / 8)
        box('Splash', (0.4, 1.1 if k % 2 else 0.8, 0.4), (math.cos(a) * 1.3, 3.8 + math.sin(a) * 1.1, 0.2), (150, 215, 255), (0, 0, a - PI / 2), m='Glass')
        box('SplashDrop', (0.25, 0.25, 0.25), (math.cos(a) * 1.95, 3.8 + math.sin(a) * 1.75, 0.2), 'Accent', m='Glass', g='drops')
    bob('drops', 0.12, 2.8)


def p_MistveilIris():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 0, 1):
        box('IrisFall', (0.9, 1.6, 0.35), (1.05 * s, 4.65 if s == 0 else 4.3, 0.3), 'Body', (0, 0, -0.35 * s), d=0.1)
        box('IrisTongue', (0.3, 0.7, 0.36), (1.05 * s, 4.5 if s == 0 else 4.15, 0.12), YELLOW, (0, 0, -0.35 * s))
    box('Veil', (3.2, 2.4, 0.08), (0, 4.1, 0.75), (255, 255, 255), m='Glass')
    emit('mist', (0, 3.0, 0.0), (3.0, 1.0, 2.0))


def p_RainbowRibbonleaf():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    cols = [(255, 90, 90), (255, 170, 60), (255, 225, 70), (110, 215, 110), (80, 180, 255)]
    for k, c in enumerate(cols):
        R = 1.5 + k * 0.28
        arc_xy('Ribbon', R, 0.26, 0.3, (0, 3.6, 0.6 + k * 0.02), c, 7, a0=0.15, a1=PI - 0.15)


def p_CascadeCrown():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    # a crown whose points pour water down over its sides
    for k, x in enumerate((-0.8, -0.27, 0.27, 0.8)):
        box('CrownPoint', (0.38, 0.85 if k in (1, 2) else 0.6, 0.38), (x, 4.7, 0.0), 'Accent', m='Metal')
    box('CrownBand', (2.1, 0.32, 1.65), (0, 4.35, 0.0), 'Accent', m='Metal')
    for s in (-1, 1):
        for j in range(4):
            box('Pour', (0.34, 0.45, 0.42), (1.2 * s, 4.2 - j * 0.5, 0.0), (140, 210, 255), m='Glass', g='pour')
        box('Splash', (0.8, 0.2, 0.8), (1.3 * s, 2.25, 0.0), (190, 235, 255), m='Glass')
    bob('pour', 0.1, 4.0)


def p_HaloHydrangea():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for x, y, z, c in ((-1.0, 4.4, 0.3, 'Body'), (0.0, 4.8, 0.35, 'Accent'), (1.0, 4.4, 0.3, 'Body'), (-0.5, 5.3, 0.4, 'Body'), (0.55, 5.3, 0.4, 'Body'), (-1.4, 3.5, 0.45, 'Accent'), (1.4, 3.5, 0.45, 'Accent')):
        blob('Floret', (x, y, z), 0.95, 0.85, 0.9, c)
        box('FloretDot', (0.2, 0.2, 0.08), (x, y, z - 0.46), WHITE)
    ring_xz('Halo', 12, 1.3, (0, 6.2, 0.2), (0.72, 0.18, 0.28), (255, 236, 150), g='halo', m='Metal')
    spin('halo', 'y', (0, 6.2, 0.2), 0.7)


def p_EverfallMonarch():
    body_rainbow()
    head('Body', (2.1, 1.8, 1.6))
    for k, x in enumerate((-0.6, 0, 0.6)):
        box('Crown', (0.32, 0.7 if k == 1 else 0.5, 0.32), (x, 4.55, 0.0), 'Accent', m='Metal')
    box('CrownBand', (1.7, 0.25, 1.3), (0, 4.3, 0.0), 'Accent', m='Metal')
    # a small waterfall pours from the top of its head down its back into a pool
    box('Spring', (0.9, 0.35, 0.9), (0, 4.95, 0.35), (160, 220, 255), m='Glass')
    for j in range(6):
        box('Fall', (1.0 - j * 0.05, 0.62, 0.32), (0, 4.6 - j * 0.6, 1.0 + j * 0.02), (120, 200, 255) if j % 2 else (175, 225, 255), m='Glass', g='fall')
    box('Pool', (1.8, 0.2, 1.2), (0, 0.45, 1.25), (150, 215, 255), m='Glass')
    bob('fall', 0.12, 5.0)
    emit('mist', (0, 0.6, 1.25), (1.6, 0.4, 1.0))


# =================================================================================
# 14 CLOCKWORK GARDEN
# =================================================================================

def p_Cogsprout():
    body_clock()
    head('Body', (2.1, 1.8, 1.6), m='Metal')
    ring_xy('Tooth', 10, 1.3, (0, 3.3, 0.2), (0.45, 0.5, 1.2), 'Body', m='Metal', d=-0.08)
    box('Bolt', (0.35, 0.35, 0.1), (0, 4.0, -0.82), 'Accent', m='Metal')
    sprig((0, 4.55, 0.1), h=0.8, leaf=0.9)


def p_SpringstepTulip():
    body_clock()
    # the head rides on a spring that bounces
    for j in range(4):
        box('Coil', (1.1, 0.12, 1.1), (0, 2.3 + j * 0.2, 0), SILVER, (0, 0.3 * j, 0.12 if j % 2 else -0.12), m='Metal', g='hop')
    head('Body', (2.1, 1.8, 1.6), at=(0, 3.6, 0))
    for s in (-1, 0, 1):
        box('TulipPetal', (0.95, 1.5, 0.55), (0.7 * s, 4.75, 0.25 if s else 0.45), 'Body', (0, 0, -0.18 * s), d=0.1 * abs(s), g='hop')
    for p in cur['pieces']:
        if p['n'] in ('Head',):
            p['g'] = 'hop'
    bob('hop', 0.22, 3.2)
    face(0.3, 0)
    flag(hopFace='hop')


def p_GearbloomGizmo():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    # a gear-shaped flower behind the head that turns
    ring_xy('GearTooth', 12, 1.75, (0, 3.4, 0.55), (0.45, 0.6, 0.35), 'Body', m='Metal', g='gear', d=-0.1)
    box('GearDisc', (2.9, 2.9, 0.3), (0, 3.4, 0.62), 'Accent', m='Metal', g='gear')
    box('GearDisc', (2.3, 3.2, 0.3), (0, 3.4, 0.62), 'Accent', m='Metal', g='gear')
    box('GearDisc', (3.2, 2.3, 0.3), (0, 3.4, 0.62), 'Accent', m='Metal', g='gear')
    spin('gear', 'z', (0, 3.4, 0.6), 0.8)
    for x in (-0.55, 0.55):
        box('Goggle', (0.62, 0.62, 0.1), (x, 4.0, -0.84), BRASS, m='Metal')
    face(-0.12, 0)


def p_PendulumPine():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    for k, (y, w) in enumerate(((4.5, 2.6), (5.2, 2.0), (5.85, 1.4), (6.4, 0.8))):
        box('Pine', (w, 0.7, w * 0.8), (0, y, 0.25), 'Body', d=0.06 * k)
    box('Star', (0.4, 0.4, 0.3), (0, 6.95, 0.25), GOLD, (0, 0, 0.78), m='Metal')
    # a pendulum swinging below its right arm
    box('PendulumRod', (0.1, 1.4, 0.1), (1.85, 1.95, -0.4), BRASS, m='Metal', g='pend')
    box('PendulumBob', (0.5, 0.5, 0.16), (1.85, 1.2, -0.4), GOLD, m='Metal', g='pend')
    swing('pend', 'z', (1.85, 2.65, -0.4), 0.45, 2.4)


def p_BrassBellflower():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    # a brass bell hat with a clapper that swings
    box('Bell', (2.2, 0.35, 1.9), (0, 4.3, 0.05), 'Accent', m='Metal')
    box('Bell', (1.8, 0.6, 1.6), (0, 4.75, 0.05), 'Accent', m='Metal')
    box('Bell', (1.2, 0.5, 1.1), (0, 5.25, 0.05), 'Accent', m='Metal')
    box('BellTop', (0.4, 0.4, 0.4), (0, 5.65, 0.05), 'Accent', m='Metal', d=-0.15)
    for s in (-1, 1):
        box('SmallBell', (0.5, 0.55, 0.5), (1.95 * s, 2.0, -0.2), 'Accent', m='Metal', g='bells')
    swing('bells', 'x', (0, 2.4, -0.2), 0.3, 3.0)


def p_TickTockTitan():
    body_clock()
    head('Body', (2.2, 1.9, 1.6))
    # a clock tower top with a clock face whose hands go round
    box('Tower', (2.0, 1.6, 1.6), (0, 5.0, 0.25), 'Accent', m='Main')
    box('Roof', (2.3, 0.4, 1.9), (0, 5.95, 0.25), BRASS, m='Metal')
    box('Roof', (1.4, 0.5, 1.2), (0, 6.35, 0.25), BRASS, m='Metal')
    box('ClockFace', (1.3, 1.3, 0.1), (0, 5.0, -0.57), WHITE)
    box('HandLong', (0.1, 0.55, 0.06), (0, 5.25, -0.64), INK, g='hand1')
    box('HandShort', (0.4, 0.1, 0.06), (0.18, 5.0, -0.65), INK, g='hand2')
    spin('hand1', 'z', (0, 5.0, -0.64), -1.0)
    spin('hand2', 'z', (0, 5.0, -0.65), -0.15)
    for s in (-1, 1):
        box('Shoulder', (0.8, 0.6, 1.2), (1.2 * s, 2.25, 0), BRASS, m='Metal')


def p_PerpetualPrimrose():
    body_clock()
    head('Body', (2.1, 1.8, 1.6))
    # petals that turn like clock hands, and a slow gear halo
    for k in range(6):
        a = k * TAU / 6
        box('ClockPetal', (0.6, 1.4, 0.3), (math.cos(a) * 1.4, 3.4 + math.sin(a) * 1.4, 0.45), 'Body', (0, 0, a - PI / 2), g='petals', d=0.1 * (k % 2))
    spin('petals', 'z', (0, 3.4, 0.45), -0.7)
    ring_xz('GearHalo', 10, 1.1, (0, 5.3, 0.1), (0.62, 0.2, 0.3), BRASS, m='Metal', g='halo')
    for k in range(5):
        a = k * TAU / 5
        box('HaloTooth', (0.2, 0.36, 0.2), (math.cos(a) * 1.1, 5.5, 0.1 + math.sin(a) * 1.1), BRASS, m='Metal', g='halo')
    spin('halo', 'y', (0, 5.3, 0.1), 0.5)
    emit('sparkle', (0, 3.4, 0.45), (3.0, 3.0, 0.5))


# =================================================================================
# 15 STORM PLATEAU
# =================================================================================

def p_StaticSprig():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    # hair standing straight up
    for k in range(7):
        x = -0.9 + k * 0.3
        box('Hair', (0.18, 1.0 + (k % 3) * 0.35, 0.18), (x, 4.7 + (k % 3) * 0.17, 0.1), 'Body', (0, 0, -x * 0.15), d=0.15)
    box('Spark', (0.3, 0.3, 0.1), (-1.25, 5.0, 0.1), 'Accent', (0, 0, 0.78), g='spark')
    box('Spark', (0.25, 0.25, 0.1), (1.2, 5.3, 0.1), 'Accent', (0, 0, 0.78), g='spark')
    bob('spark', 0.12, 7)


def p_Thunderbud():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 0, 1):
        box('Bud', (0.95, 1.5, 0.6), (0.6 * s, 4.65, 0.3 if s else 0.5), 'Body', (0, 0, -0.25 * s), d=0.08 * abs(s))
    blob('Cloud', (0, 6.0, 0.3), 2.0, 0.75, 1.3, CLOUD, m='Soft')
    for x in (-0.55, 0.55):
        box('Bolt', (0.2, 0.55, 0.12), (x, 5.35, 0.0), 'Accent', (0, 0, 0.4))
        box('Bolt', (0.2, 0.5, 0.12), (x + 0.12, 4.95, 0.0), 'Accent', (0, 0, -0.4))


def p_VoltageVine():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(10):
        a = k * 0.75
        box('Vine', (0.3, 0.55, 0.3), (math.cos(a) * 1.25, 3.0 + k * 0.32, math.sin(a) * 1.0 + 0.2), 'Body', (0, 0, 0.3), d=-0.1)
        if k % 3 == 0:
            box('VineLeaf', (0.55, 0.15, 0.35), (math.cos(a) * 1.55, 3.05 + k * 0.32, math.sin(a) * 1.2 + 0.2), (140, 220, 90), (0, -a, 0.3))
    for x, y in ((-0.9, 5.6), (0.8, 6.1), (0.2, 6.6)):
        box('Spark', (0.28, 0.28, 0.28), (x, y, 0.2), 'Accent', (0.6, 0.78, 0), g='sparks')
    bob('sparks', 0.15, 5)
    emit('spark', (0, 4.6, 0.2), (2.6, 3.0, 2.0))


def p_GaleGladiolus():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(5):
        box('Bloom', (0.85 - k * 0.1, 0.62, 0.7), (0.12 * k, 4.6 + k * 0.6, 0.2), 'Body' if k % 2 == 0 else 'Accent', (0, 0, -0.08 * k), g='bend')
    swing('bend', 'z', (0, 4.2, 0.2), 0.1, 1.2)
    # wind streamers flapping from the arms
    for s in (-1, 1):
        for j in range(3):
            box('Streamer', (0.55, 0.16, 0.08), (s * (1.9 + j * 0.5), 2.1 - j * 0.06, -0.2), [(255, 90, 90), (90, 190, 255), (255, 220, 60)][j], (0, 0, -0.1 * s), g='wind')
    swing('wind', 'y', (0, 2.1, -0.2), 0.12, 4.0)


def p_CycloneCyclamen():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    # a funnel of swept-back petals that spins round
    for k in range(8):
        a = k * TAU / 8
        R = 0.7 + (k % 2) * 0.25
        box('Swirl', (1.0, 0.24, 0.45), (math.cos(a) * R, 4.55 + k * 0.17, math.sin(a) * R + 0.2), 'Body', (0, -a, 0.5), d=0.06 * (k % 3), g='funnel')
    box('Eye', (0.4, 0.4, 0.4), (0, 6.0, 0.2), 'Accent', g='funnel')
    spin('funnel', 'y', (0, 5.0, 0.2), 2.4)
    emit('wind', (0, 5.1, 0.2), (2.0, 1.6, 2.0))


def p_TempestThistle():
    body_storm()
    head('Body', (2.1, 1.8, 1.6))
    blob('ThistleHead', (0, 4.75, 0.3), 1.7, 1.0, 1.5, 'Body', d=-0.1)
    for k in range(7):
        x = -0.9 + k * 0.3
        box('Thistle', (0.16, 0.8, 0.16), (x, 5.55, 0.3), 'Accent', (0, 0, -x * 0.35))
    for s in (-1, 1):
        box('Thorn', (0.6, 0.18, 0.18), (1.3 * s, 4.2, 0.3), 'Body', (0, 0, 0.5 * s), d=-0.25)
    blob('StormPuff', (-1.4, 5.6, 0.5), 0.8, 0.5, 0.7, CLOUD, m='Soft', g='puff')
    blob('StormPuff', (1.4, 5.9, 0.5), 0.8, 0.5, 0.7, CLOUD, m='Soft', g='puff')
    bob('puff', 0.2, 1.1)


def p_StormcrownColossus():
    body_storm()
    head('Body', (2.3, 1.95, 1.65))
    for s in (-1, 1):
        box('Pauldron', (0.95, 0.65, 1.3), (1.3 * s, 2.45, 0), SILVER, m='Metal')
    # a little cloud for a crown, with sparks and a bolt
    for x, s in ((-0.75, 0.95), (0, 1.15), (0.75, 0.95)):
        blob('CrownCloud', (x, 4.85, 0.2), 1.0 * s, 0.75 * s, 1.0 * s, CLOUD, m='Soft')
    box('Bolt', (0.25, 0.65, 0.14), (0.25, 5.65, -0.2), 'Accent', (0, 0, 0.45), g='zap')
    box('Bolt', (0.25, 0.55, 0.14), (0.05, 6.15, -0.2), 'Accent', (0, 0, -0.45), g='zap')
    bob('zap', 0.1, 6)
    emit('spark', (0, 5.1, 0.2), (2.6, 1.0, 1.2))
    face(0, -0.03)


# =================================================================================
# 16 GOLDEN RUINS
# =================================================================================

def p_RelicRadish():
    body_ruins()
    blob('Radish', (0, 3.35, 0.05), 2.25, 2.0, 1.7, 'Body')
    box('RadishTip', (0.6, 0.5, 0.6), (0, 2.2, 0.05), WHITE)
    box('StoneRing', (2.45, 0.32, 1.9), (0, 4.0, 0.05), (230, 205, 150), m='Trim')
    box('RingGlyph', (0.3, 0.2, 0.08), (0, 4.0, -0.96), GOLD, m='Metal')
    for x, a in ((-0.45, 0.3), (0, 0), (0.45, -0.3)):
        box('Leaf', (0.45, 1.2, 0.2), (x, 4.85, 0.05), 'Accent', (0, 0, a))
    face(-0.12, -0.05)


def p_Scarabloom():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    # beetle-shell petals with gold edges
    for s in (-1, 1):
        box('Shell', (1.4, 2.3, 0.5), (1.15 * s, 3.65, 0.35), 'Body', (0, 0, -0.3 * s), d=0.08)
        box('ShellEdge', (0.15, 2.3, 0.52), (1.82 * s, 3.85, 0.35), 'Accent', (0, 0, -0.3 * s), m='Metal')
        box('Spot', (0.4, 0.4, 0.08), (1.2 * s, 3.9, 0.08), 'Body', d=-0.3)
    box('Horn', (0.25, 0.8, 0.25), (0, 4.6, -0.3), 'Accent', (0.3, 0, 0), m='Metal')
    box('Horn', (0.4, 0.22, 0.22), (0, 4.95, -0.45), 'Accent', m='Metal')


def p_PillarPalm():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    box('Capital', (2.3, 0.35, 1.8), (0, 4.35, 0.05), (245, 225, 180), m='Trim')
    box('CapitalGold', (2.0, 0.2, 1.6), (0, 4.6, 0.05), GOLD, m='Metal')
    for k in range(6):
        a = k * TAU / 6
        box('Frond', (1.7, 0.2, 0.6), (math.cos(a) * 1.0, 5.0, math.sin(a) * 1.0 + 0.1), (90, 190, 80), (0, -a, -0.35), g='fronds')
    box('Coconut', (0.4, 0.4, 0.4), (-0.25, 4.85, -0.1), (150, 95, 50))
    box('Coconut', (0.4, 0.4, 0.4), (0.25, 4.85, -0.05), (150, 95, 50))
    swing('fronds', 'y', (0, 5.0, 0.1), 0.15, 0.9)


def p_IdolIvy():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    # an idol headdress, ivy creeping over it
    box('Idol', (2.6, 1.2, 0.5), (0, 4.6, 0.4), 'Accent', m='Metal')
    for x, h in ((-1.0, 0.8), (-0.35, 1.2), (0.35, 1.2), (1.0, 0.8)):
        box('IdolPoint', (0.4, h, 0.45), (x, 5.2 + h / 2 - 0.2, 0.4), 'Accent', m='Metal')
    box('IdolGem', (0.4, 0.4, 0.15), (0, 4.7, 0.12), (90, 200, 120), (0, 0, 0.78), m='Glass')
    for x, y in ((-1.2, 4.2), (-0.8, 4.95), (-0.3, 5.45), (0.8, 4.3), (1.2, 5.0)):
        box('Ivy', (0.45, 0.4, 0.12), (x, y, 0.12), 'Body', (0, 0, 0.78), d=0.1)


def p_SunstoneFig():
    body_ruins()
    blob('Fig', (0, 3.35, 0.05), 2.3, 2.0, 1.7, 'Body')
    box('FigTop', (0.8, 0.5, 0.8), (0, 4.45, 0.05), 'Body', d=-0.15)
    box('FigStalk', (0.25, 0.4, 0.25), (0, 4.85, 0.05), WOOD_DARK)
    # a sunstone disc with gold rays behind
    box('SunDisc', (2.8, 2.8, 0.25), (0, 4.0, 0.85), 'Accent', (0, 0, 0.78), m='Metal')
    box('SunDisc', (2.8, 2.8, 0.25), (0, 4.0, 0.86), 'Accent', m='Metal')
    ring_xy('Ray', 12, 2.05, (0, 4.0, 0.9), (0.25, 0.8, 0.2), GOLD, m='Metal', g='rays')
    spin('rays', 'z', (0, 4.0, 0.9), 0.35)
    face(0, -0.05)


def p_ObeliskOak():
    body_ruins()
    head('Body', (2.1, 1.8, 1.6))
    blob('Canopy', (-0.7, 5.0, 0.4), 2.0, 1.5, 2.0, (100, 190, 80))
    blob('Canopy', (0.8, 4.9, 0.4), 1.8, 1.4, 1.9, (90, 175, 70))
    for x, y in ((-1.2, 4.5), (1.3, 4.6), (-0.3, 5.6)):
        box('Acorn', (0.32, 0.4, 0.32), (x, y, -0.62), (190, 130, 70))
    # a golden-tipped obelisk rising through the canopy
    box('Obelisk', (0.7, 2.6, 0.7), (0, 5.8, 0.4), (240, 220, 170), m='Trim')
    box('Pyramidion', (0.5, 0.5, 0.5), (0, 7.25, 0.4), GOLD, (0.6, 0.78, 0), m='Metal')


def p_GildedGoliath():
    body_ruins()
    head('Body', (2.3, 1.95, 1.65), m='Metal')
    for s in (-1, 1):
        box('Pauldron', (1.0, 0.7, 1.3), (1.35 * s, 2.45, 0), GOLD, m='Metal')
    # a golden mane, a big crown and a sun gem
    ring_xy('Mane', 10, 1.5, (0, 3.4, 0.55), (0.7, 1.0, 0.45), GOLD_LIGHT, m='Metal')
    box('CrownBand', (2.2, 0.35, 1.7), (0, 4.45, 0), GOLD, m='Metal')
    for k, x in enumerate((-0.8, -0.27, 0.27, 0.8)):
        box('CrownPoint', (0.36, 0.9 if k in (1, 2) else 0.65, 0.36), (x, 4.95, 0), GOLD, m='Metal')
    box('Gem', (0.45, 0.45, 0.2), (0, 4.5, -0.9), (255, 90, 100), (0, 0, 0.78), m='Glass')
    emit('sparkle', (0, 4.0, 0.3), (3.0, 2.4, 1.4))
    face(0, -0.03)


# =================================================================================
# 17 MOON MEADOW
# =================================================================================

def p_CraterCress():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    for x, y in ((-0.6, 4.0), (0.7, 3.1), (0.65, 4.0)):
        box('Crater', (0.35, 0.3, 0.08), (x, y, -0.82), 'Body', d=-0.15)
    for x, z in ((-0.6, 0.1), (0, 0.3), (0.6, 0.0), (-0.25, -0.3), (0.35, -0.25)):
        box('CressStem', (0.12, 0.6, 0.12), (x, 4.5, z), 'Accent')
        box('CressLeaf', (0.42, 0.14, 0.42), (x, 4.85, z), 'Accent', (0, 0.78, 0), d=0.15)


def p_LunarLupine():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    for k in range(6):
        w = 1.2 - k * 0.15
        for s in (-1, 1):
            box('Lupine', (0.42, 0.4, 0.42), (s * w * 0.4, 4.45 + k * 0.4, 0.2), 'Body' if k % 2 == 0 else 'Accent', d=0.1 * k)
    box('LupineTip', (0.3, 0.4, 0.3), (0, 6.95, 0.2), 'Accent')
    arc_xy('Crescent', 0.45, 0.22, 0.22, (1.2, 5.6, 0.2), (255, 236, 140), 4, a0=PI * 0.6, a1=PI * 1.9)


def p_SilverbeamSprout():
    body_moon()
    head('Body', (2.1, 1.8, 1.6), m='Metal')
    for k in range(5):
        a = PI / 2 + (k - 2) * 0.42
        box('Beam', (0.25, 1.8, 0.2), (math.cos(a) * 2.0, 3.6 + math.sin(a) * 2.0, 0.3), 'Accent', (0, 0, a - PI / 2), m='Metal', g='beams')
    swing('beams', 'z', (0, 3.6, 0.3), 0.08, 1.5)
    sprig((0, 4.5, 0.1))


def p_EclipseEchinacea():
    body_moon()
    head('Accent', (2.1, 1.8, 1.6), m='Metal')
    ring_xy('GoldRing', 14, 1.45, (0, 3.35, 0.4), (0.55, 0.55, 0.4), 'Body', m='Metal')
    ring_xy('Petal', 10, 2.05, (0, 3.35, 0.45), (0.38, 0.8, 0.4), 'Body', d=0.2, phase=PI / 2 + 0.3)
    box('Cone', (0.6, 0.45, 0.6), (0, 4.4, 0.1), (230, 160, 60))


def p_SeleneStarflower():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    star5('Star', (0, 3.35, 0.45), 2.2, 0.9, 0.4, 'Body', d=-0.05)
    arc_xy('Crescent', 0.75, 0.35, 0.35, (0, 5.4, 0.1), 'Accent', 6, a0=PI * 0.55, a1=PI * 1.95, g='moon')
    bob('moon', 0.15, 1.4)
    emit('stars', (0, 4.0, 0.3), (3.0, 2.6, 0.8))


def p_HalfmoonHydra():
    body_moon()
    head('Body', (2.1, 1.8, 1.6))
    arc_xy('Crescent', 0.7, 0.36, 0.4, (0, 5.0, 0.1), 'Accent', 6, a0=PI * 0.55, a1=PI * 1.95)
    # two smaller crescent heads on necks either side
    for s in (-1, 1):
        box('Neck', (0.4, 1.3, 0.4), (1.25 * s, 4.1, 0.25), 'Body', (0, 0, -0.45 * s))
        box('MiniHead', (0.9, 0.8, 0.8), (1.6 * s, 4.85, 0.2), 'Body', g='heads')
        box('MiniEye', (0.16, 0.22, 0.06), (1.6 * s - 0.18, 4.95, -0.22), INK, g='heads')
        box('MiniEye', (0.16, 0.22, 0.06), (1.6 * s + 0.18, 4.95, -0.22), INK, g='heads')
        arc_xy('MiniMoon', 0.35, 0.18, 0.2, (1.6 * s, 5.5, 0.2), 'Accent', 4, a0=PI * 0.55, a1=PI * 1.95, g='heads')
    bob('heads', 0.1, 1.8)


def p_HarvestMoonTitan():
    body_moon()
    blob('Moon', (0, 3.5, 0.1), 2.6, 2.4, 1.9, 'Body')
    for x, y, s in ((-0.8, 4.3, 0.4), (0.85, 4.25, 0.3), (0.95, 2.75, 0.35), (-1.0, 2.8, 0.3)):
        box('Crater', (s, s, 0.08), (x, y, -0.86), 'Body', d=-0.15)
    box('CrownBand', (2.2, 0.32, 1.5), (0, 4.8, 0.1), 'Accent', m='Metal')
    for k, x in enumerate((-0.75, -0.25, 0.25, 0.75)):
        box('CrownPoint', (0.32, 0.85 if k in (1, 2) else 0.6, 0.32), (x, 5.25, 0.1), 'Accent', m='Metal')
    for s in (-1, 1):
        box('Wheat', (0.18, 1.6, 0.18), (1.6 * s, 4.5, 0.3), (240, 200, 90), (0, 0, -0.2 * s))
        box('WheatHead', (0.32, 0.6, 0.32), (1.75 * s, 5.4, 0.3), (250, 210, 100), (0, 0, -0.2 * s))
    emit('sparkle', (0, 3.6, 0.2), (3.0, 2.6, 1.4))
    face(0.1, -0.15)


# =================================================================================
# 18 ASTEROID REEF
# =================================================================================

def p_MeteorMint():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    for s in (-1, 0, 1):
        box('Mint', (0.8, 1.2, 0.2), (0.75 * s, 4.65 + (0.25 if s == 0 else 0), 0.2), 'Body', (0, 0, -0.35 * s), d=0.1)
        box('MintVein', (0.08, 0.9, 0.22), (0.75 * s, 4.65 + (0.25 if s == 0 else 0), 0.2), 'Body', (0, 0, -0.35 * s), d=-0.2)
    for k in range(4):
        box('Trail', (0.45 - k * 0.07, 0.45 - k * 0.07, 0.45), (-1.2 - k * 0.45, 5.4 + k * 0.35, 0.4), 'Accent' if k == 0 else lighter((255, 160, 80), k * 0.2), (0, 0, 0.6), g='meteor')
    bob('meteor', 0.15, 1.6)


def p_CometClover():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    for k, (x, y) in enumerate(((-0.75, 4.5), (0.75, 4.5), (0, 5.15))):
        box('Lobe', (1.0, 0.9, 0.35), (x, y, 0.25), 'Body', (0, 0, 0.78), d=0.08)
        box('Lobe', (0.9, 0.9, 0.36), (x, y, 0.25), 'Body', d=0.08)
    box('CloverStem', (0.15, 0.5, 0.15), (0, 4.3, 0.25), 'Body', d=-0.2)
    for k in range(4):
        box('CometTail', (0.6 - k * 0.1, 0.3, 0.3), (0.6 + k * 0.55, 5.6 + k * 0.25, 0.4), 'Accent', (0, 0, -0.45), g='tail')
    swing('tail', 'z', (0, 5.3, 0.4), 0.1, 1.8)


def p_Saturnip():
    body_asteroid()
    blob('Turnip', (0, 3.3, 0.05), 2.2, 1.9, 1.7, 'Body')
    box('TurnipTop', (1.5, 0.4, 1.3), (0, 4.4, 0.05), WHITE)
    box('TurnipRoot', (0.4, 0.5, 0.4), (0, 2.2, 0.05), 'Body', d=-0.1)
    for x, a in ((-0.4, 0.35), (0, 0), (0.4, -0.35)):
        box('Leaf', (0.4, 1.1, 0.2), (x, 5.1, 0.05), (110, 200, 90), (0, 0, a))
    ring_xz('Ring', 12, 1.75, (0, 3.5, 0.05), (1.0, 0.16, 0.32), 'Accent', g='ring', alt=['Accent', (255, 245, 200)], tilt=0.0)
    spin('ring', 'y', (0, 3.5, 0.05), 0.8)
    face(0, -0.05)


def p_NovaNectarine():
    body_asteroid()
    blob('Nectarine', (0, 3.4, 0.05), 2.3, 2.1, 1.75, 'Body')
    box('Blush', (1.0, 1.0, 0.08), (0.55, 3.85, -0.85), (255, 110, 90))
    box('Stalk', (0.2, 0.45, 0.2), (0, 4.65, 0.05), WOOD_DARK)
    # nova burst rays behind
    ring_xy('Nova', 10, 2.0, (0, 3.5, 0.8), (0.3, 1.2, 0.2), 'Accent', g='nova', alt=['Accent', WHITE])
    spin('nova', 'z', (0, 3.5, 0.8), 0.5)
    face(0, -0.05)


def p_PulsarPeony():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    ring_xy('Peony', 10, 1.5, (0, 3.4, 0.4), (0.95, 0.95, 0.45), 'Body', d=0.1)
    ring_xy('PeonyIn', 7, 1.0, (0, 4.5, 0.25), (0.65, 0.6, 0.4), 'Body', d=-0.05, arc=PI * 0.9, phase=0.25)
    # twin light beams that sweep round like a pulsar
    for s in (-1, 1):
        box('Beam', (0.22, 1.6, 0.22), (0, 5.8 * (1 if s > 0 else 0) + (0.0 if s > 0 else 1.15), 0.2), 'Accent', (0, 0, 0.0), g='beam', m='Glass')
    box('Core', (0.5, 0.5, 0.5), (0, 5.0, 0.2), WHITE, (0.6, 0.78, 0), g='beam', m='Glass')
    spin('beam', 'z', (0, 5.0, 0.2), 1.6)
    emit('pulse', (0, 5.0, 0.2), (0.6, 0.6, 0.6))


def p_QuasarQuince():
    body_asteroid()
    blob('Quince', (0, 3.4, 0.05), 2.25, 2.2, 1.75, 'Body')
    box('QuinceTop', (1.4, 0.6, 1.3), (0, 4.55, 0.05), 'Body', d=0.05)
    # a spinning disc of light and two jets
    ring_xz('Disc', 12, 1.8, (0, 3.6, 0.05), (1.0, 0.14, 0.4), 'Accent', g='disc', alt=['Accent', (255, 245, 200)])
    spin('disc', 'y', (0, 3.6, 0.05), 1.4)
    box('Jet', (0.3, 1.8, 0.3), (0, 5.8, 0.05), (200, 230, 255), m='Glass', g='jet')
    box('JetTip', (0.5, 0.5, 0.5), (0, 6.8, 0.05), WHITE, (0.6, 0.78, 0), m='Glass', g='jet')
    bob('jet', 0.12, 3)
    emit('sparkle', (0, 3.6, 0.05), (3.6, 0.6, 3.6))
    face(0.05, -0.05)


def p_SingularitySprout():
    body_asteroid()
    head('Body', (2.1, 1.8, 1.6))
    box('Sprout', (0.2, 0.8, 0.2), (0, 4.55, 0.1), (110, 220, 110))
    box('SproutLeaf', (0.6, 0.16, 0.36), (-0.3, 4.95, 0.1), (130, 230, 120), (0, 0, -0.4))
    box('SproutLeaf', (0.6, 0.16, 0.36), (0.3, 5.05, 0.1), (130, 230, 120), (0, 0, 0.4))
    # a deep-blue swirl with a golden ring of light spinning round it
    for k in range(10):
        R = 0.25 + k * 0.09
        a = k * 0.9
        box('Swirl', (0.4, 0.4, 0.3), (math.cos(a) * R, 6.2 + math.sin(a) * R, 0.1), (60, 80, 200) if k % 2 else (110, 140, 240), (0, 0, a), g='swirl')
    spin('swirl', 'z', (0, 6.2, 0.1), -1.6)
    ring_xz('GoldRing', 14, 1.7, (0, 6.2, 0.1), (0.8, 0.14, 0.3), 'Accent', m='Metal', g='ring', tilt=0.35)
    spin('ring', 'y', (0, 6.2, 0.1), 1.0)
    for x, y in ((-1.6, 4.2), (1.5, 4.6), (-1.0, 7.3), (1.1, 7.1)):
        box('Star', (0.22, 0.22, 0.22), (x, y, 0.1), WHITE, (0, 0, 0.78), g='ring')
    emit('sparkle', (0, 6.2, 0.1), (3.4, 1.4, 3.4))


# =================================================================================
# 19 DREAMLAND
# =================================================================================

def p_Snoozebud():
    body_dream()
    head('Body', (2.1, 1.8, 1.6), m='Soft')
    # a floppy nightcap and Z bubbles floating up
    box('Cap', (2.2, 0.45, 1.75), (0, 4.3, 0.05), 'Accent', m='Soft')
    box('Cap', (1.5, 0.6, 1.3), (0.25, 4.75, 0.1), 'Accent', (0, 0, -0.3), m='Soft')
    box('Cap', (0.9, 0.55, 0.9), (0.85, 5.0, 0.1), 'Accent', (0, 0, -0.8), m='Soft')
    box('Pom', (0.45, 0.45, 0.45), (1.3, 4.75, 0.1), (255, 230, 120), m='Soft')
    for k, (x, y, s) in enumerate(((-1.2, 4.7, 0.5), (-1.55, 5.4, 0.65), (-1.3, 6.2, 0.8))):
        box('Zbubble', (s, s, s * 0.5), (x, y, 0.2), (220, 235, 255), m='Glass', g='z')
        box('Z', (s * 0.6, s * 0.14, s * 0.52), (x, y + s * 0.2, 0.2), INK, g='z')
        box('Z', (s * 0.6, s * 0.14, s * 0.52), (x, y - s * 0.2, 0.2), INK, g='z')
        box('Z', (s * 0.14, s * 0.55, s * 0.52), (x, y, 0.2), INK, (0, 0, -0.75), g='z')
    bob('z', 0.25, 1.0)
    flag(sleepy=True)


def p_PillowPoppy():
    body_dream()
    head('Accent', (2.1, 1.8, 1.6), m='Soft')
    for k in range(5):
        a = PI / 2 + k * TAU / 5
        blob('PillowPetal', (math.cos(a) * 1.55, 3.4 + math.sin(a) * 1.55, 0.4), 1.4, 1.2, 0.7, 'Body', m='Soft', d=0.05 * (k % 2))
    for x, y in ((-0.6, 4.1), (0.6, 4.1)):
        box('Seed', (0.2, 0.2, 0.1), (x, y, -0.83), INK)


def p_BubbleBellflower():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    box('Bell', (2.3, 0.4, 1.9), (0, 4.35, 0.05), 'Body', d=0.15)
    box('Bell', (1.8, 0.7, 1.5), (0, 4.85, 0.05), 'Body', d=0.15)
    for k in range(5):
        if k % 2:
            box('BellPoint', (0.4, 0.3, 0.4), (-0.9 + k * 0.45, 4.05, -0.75), 'Body', d=0.2)
    for x, y, s in ((-1.5, 4.9, 0.6), (1.4, 5.3, 0.5), (0.3, 6.0, 0.7), (-0.6, 6.6, 0.45)):
        box('Bubble', (s, s, s), (x, y, 0.2), 'Accent', m='Glass', g='bubbles')
        box('BubbleShine', (s * 0.25, s * 0.25, 0.06), (x - s * 0.2, y + s * 0.2, 0.2 - s / 2 - 0.02), WHITE, g='bubbles')
    bob('bubbles', 0.3, 1.2)


def p_LullabyLilac():
    body_dream()
    head('Body', (2.1, 1.8, 1.6), m='Soft')
    for s in (-1, 0, 1):
        for k in range(4):
            box('Lilac', (0.5 - k * 0.07, 0.42, 0.5 - k * 0.07), (s * (1.0 - k * 0.12), 4.55 + k * 0.42 - abs(s) * 0.2, 0.2 + abs(s) * 0.1), 'Body' if k % 2 == 0 else 'Accent', d=0.08 * k, m='Soft')
    # floating music notes
    for x, y in ((-1.7, 5.1), (1.65, 5.5)):
        box('NoteHead', (0.35, 0.28, 0.2), (x, y, 0.1), INK, (0, 0, 0.3), g='notes')
        box('NoteStem', (0.08, 0.6, 0.12), (x + 0.15, y + 0.3, 0.1), INK, g='notes')
    bob('notes', 0.2, 1.4)


def p_DaydreamDandelion():
    body_dream()
    head('Body', (2.1, 1.8, 1.6), m='Soft')
    box('Stalk', (0.22, 1.0, 0.22), (0, 4.6, 0.1), (140, 210, 120))
    blob('Puff', (0, 5.75, 0.1), 2.2, 1.9, 1.9, WHITE, m='Soft')
    for k in range(10):
        a = k * TAU / 10
        box('Seedling', (0.14, 0.55, 0.14), (math.cos(a) * 1.25, 5.75 + math.sin(a) * 1.05, 0.1), 'Accent', (0, 0, a - PI / 2), m='Soft')
    for x, y in ((1.7, 6.6), (2.1, 5.7)):
        box('Drifter', (0.1, 0.4, 0.1), (x, y, 0.1), 'Accent', g='drift')
        box('DrifterTop', (0.35, 0.12, 0.35), (x, y + 0.25, 0.1), WHITE, g='drift')
    bob('drift', 0.3, 0.9)
    emit('seeds', (0, 5.75, 0.1), (2.0, 1.6, 1.6))


def p_WishingWillow():
    body_dream()
    head('Body', (2.1, 1.8, 1.6))
    blob('Crown', (0, 4.95, 0.3), 2.8, 1.0, 2.2, 'Body', d=0.05)
    # drooping willow fronds with little star charms
    for k, x in enumerate((-1.45, -0.95, 0.95, 1.45)):
        for j in range(4):
            box('Frond', (0.3, 0.5, 0.3), (x, 4.6 - j * 0.48, 0.25 + (k % 2) * 0.3), 'Body', d=-0.08 * j, g='fronds')
        box('StarCharm', (0.32, 0.32, 0.12), (x, 2.55, 0.25 + (k % 2) * 0.3), 'Accent', (0, 0, 0.78), g='fronds')
    swing('fronds', 'z', (0, 5.0, 0.3), 0.06, 1.1)
    emit('sparkle', (0, 3.6, 0.3), (3.2, 2.4, 1.6))


def p_StarlitSlumberking():
    body_dream()
    head('Body', (2.2, 1.85, 1.6), m='Soft')
    # a sleepy king: crown, a star mobile turning above, a moon pillow
    box('CrownBand', (2.1, 0.3, 1.6), (0, 4.4, 0), 'Accent', m='Metal')
    for k, x in enumerate((-0.75, -0.25, 0.25, 0.75)):
        box('CrownPoint', (0.3, 0.8 if k in (1, 2) else 0.55, 0.3), (x, 4.85, 0), 'Accent', m='Metal')
    box('MobileRod', (0.1, 0.9, 0.1), (0, 5.75, 0), GOLD, m='Metal')
    box('MobileBar', (2.8, 0.1, 0.1), (0, 6.2, 0), GOLD, m='Metal', g='mobile')
    box('MobileBar', (0.1, 0.1, 2.0), (0, 6.2, 0), GOLD, m='Metal', g='mobile')
    for x, z, c in ((-1.35, 0, (255, 230, 110)), (1.35, 0, (180, 220, 255)), (0, 0.95, (255, 190, 220)), (0, -0.95, WHITE)):
        box('MobileString', (0.05, 0.4, 0.05), (x, 6.0, z), WHITE, g='mobile')
        box('MobileStar', (0.42, 0.42, 0.15), (x, 5.7, z), c, (0, 0, 0.78), g='mobile')
    spin('mobile', 'y', (0, 6.2, 0), 0.5)
    arc_xy('MoonPillow', 0.95, 0.5, 0.9, (0, 3.3, 1.3), (255, 236, 150), 6, a0=PI * 0.55, a1=PI * 1.95)
    emit('stars', (0, 5.6, 0), (3.0, 1.2, 2.4))
    flag(sleepy=True)
    face(0, -0.03)


# =================================================================================
# 20 GENESIS GROVE
# =================================================================================

def p_FirstleafSprout():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    box('Stem', (0.3, 0.9, 0.3), (0, 4.6, 0.1), (100, 200, 80))
    for s in (-1, 1):
        box('FirstLeaf', (1.6, 0.3, 1.0), (0.85 * s, 5.15, 0.1), 'Body', (0, 0, 0.45 * s), d=0.1, g='leaves')
        box('LeafVein', (1.2, 0.08, 0.1), (0.85 * s, 5.33, 0.1), 'Accent', (0, 0, 0.45 * s), g='leaves')
    swing('leaves', 'z', (0, 5.0, 0.1), 0.06, 1.6)
    box('Dew', (0.3, 0.3, 0.3), (-1.35, 5.75, 0.1), (190, 235, 255), m='Glass')


def p_RootlingElder():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    # a beard of roots and mossy branch antlers
    for k, x in enumerate((-0.6, -0.2, 0.2, 0.6)):
        box('Beard', (0.28, 0.8 + (k % 2) * 0.3, 0.2), (x, 2.55 - (k % 2) * 0.15, -0.82), 'Body', d=-0.1)
    for s in (-1, 1):
        box('Branch', (0.3, 1.4, 0.3), (0.75 * s, 4.85, 0.1), 'Body', (0, 0, -0.3 * s), d=-0.1)
        box('Branch', (0.25, 0.8, 0.25), (1.2 * s, 5.4, 0.1), 'Body', (0, 0, -1.0 * s), d=-0.1)
        blob('Moss', (0.95 * s, 5.75, 0.1), 0.8, 0.5, 0.7, 'Accent')
        blob('Moss', (1.6 * s, 5.55, 0.1), 0.6, 0.4, 0.6, 'Accent')
    box('Brow', (0.5, 0.18, 0.15), (-0.48, 3.95, -0.85), (240, 240, 230))
    box('Brow', (0.5, 0.18, 0.15), (0.48, 3.95, -0.85), (240, 240, 230))


def p_Seedkeeper():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    # an acorn-cap hood and a big glowing seed hugged in its arms
    box('Hood', (2.4, 0.6, 1.9), (0, 4.35, 0.05), (150, 100, 55))
    box('Hood', (1.8, 0.45, 1.5), (0, 4.8, 0.05), (165, 112, 62))
    box('HoodTip', (0.3, 0.45, 0.3), (0, 5.2, 0.05), (120, 80, 45))
    for x in (-0.6, 0, 0.6):
        box('HoodLine', (0.1, 0.62, 0.08), (x, 4.35, -0.96), (120, 80, 45))
    blob('BigSeed', (0, 1.65, -1.15), 1.1, 1.3, 0.9, 'Accent', m='Metal')
    box('SeedLine', (0.1, 1.2, 0.08), (0, 1.65, -1.62), (235, 175, 40), m='Metal')
    emit('glow', (0, 1.65, -1.15), (1.0, 1.2, 0.8))


def p_BloomOfAges():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    # three rings of lotus petals for three ages: green, pink, gold
    spokes_xz('AgeOne', 9, 1.35, (0, 2.0, 0.1), (1.4, 0.3, 0.6), (130, 220, 110), droop=-0.3)
    spokes_xz('AgeTwo', 8, 1.0, (0, 4.25, 0.15), (1.2, 0.3, 0.6), 'Body', droop=-0.5, phase=0.4)
    spokes_xz('AgeThree', 6, 0.6, (0, 4.85, 0.15), (0.85, 0.3, 0.5), 'Accent', droop=-0.7, phase=0.15, m='Metal')
    box('Bud', (0.45, 0.6, 0.45), (0, 5.3, 0.15), GOLD_LIGHT, m='Metal')
    emit('sparkle', (0, 4.8, 0.15), (2.0, 0.8, 2.0))


def p_WorldvineWarden():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    # vine wings, a leafy helm and a seed shield
    for s in (-1, 1):
        for k in range(3):
            box('LeafWing', (1.5 - k * 0.25, 0.5, 0.25), (s * (1.75 + k * 0.2), 3.3 + k * 0.55, 0.55), (120, 210, 90) if k % 2 == 0 else 'Body', (0, 0, s * (0.35 + k * 0.28)), g='wing%d' % (s + 2))
    swing('wing1', 'z', (-1.1, 3.3, 0.55), 0.12, 1.6)
    swing('wing3', 'z', (1.1, 3.3, 0.55), -0.12, 1.6)
    box('Helm', (2.2, 0.35, 1.7), (0, 4.35, 0), 'Accent', m='Metal')
    for x, a in ((-0.5, 0.4), (0, 0), (0.5, -0.4)):
        box('HelmLeaf', (0.4, 1.0, 0.2), (x, 4.95, 0.1), (110, 200, 80), (0, 0, a))
    box('Shield', (1.0, 1.2, 0.2), (-1.75, 2.0, -0.4), 'Accent', m='Metal')
    box('ShieldLeaf', (0.4, 0.7, 0.06), (-1.75, 2.0, -0.52), (110, 200, 80), (0, 0, 0.3))


def p_GenesisBloom():
    body_genesis()
    head('Body', (2.1, 1.8, 1.6))
    # petals in the colours of every zone, a sun of all biomes
    zone_cols = [(255, 210, 60), (90, 110, 230), (150, 195, 130), (255, 150, 40), (200, 235, 255), (255, 90, 60), (250, 252, 255), (240, 130, 40), (60, 200, 190), (255, 150, 200), (255, 180, 210), (130, 210, 255), (120, 230, 150), (222, 170, 70)]
    ring_xy('BiomePetal', 14, 1.75, (0, 3.35, 0.45), (0.55, 1.2, 0.4), 'Body', alt=zone_cols)
    ring_xy('Prism', 7, 2.45, (0, 3.35, 0.5), (0.3, 0.5, 0.3), 'Accent', m='Glass', g='prism')
    spin('prism', 'z', (0, 3.35, 0.5), 0.4)
    emit('sparkle', (0, 3.4, 0.4), (4.0, 4.0, 0.8))


def p_TheFirstSeed():
    # no zone body: it IS the seed, golden and glowing, a tiny world tree on top
    for side in (-1, 1):
        box('Foot', (0.75, 0.45, 0.95), (0.55 * side, 0.22, -0.1), (205, 150, 60), t='F%d' % side, m='Metal')
    blob('SeedLow', (0, 1.4, 0), 2.3, 1.6, 1.9, 'Body', m='Metal')
    blob('SeedMid', (0, 2.9, 0), 2.4, 1.8, 1.6, 'Body', m='Metal', d=0.08)  # front at z -0.8, behind the face
    head('Body', (2.1, 1.6, 1.6), at=(0, 3.4, 0), m='Metal', d=0.12)
    box('SeedLine', (0.18, 1.7, 1.95), (0, 1.45, 0.05), (235, 175, 40), m='Metal')  # stops below the mouth
    leaf_arms((120, 220, 90), (1.3, 0.32, 0.8), y=2.4, x=1.45)
    box('Trunk', (0.4, 1.1, 0.4), (0, 4.75, 0.1), (160, 110, 60))
    blob('TreeTop', (0, 5.6, 0.1), 1.8, 0.9, 1.6, (110, 215, 90))
    blob('TreeTop', (0, 6.25, 0.1), 1.1, 0.6, 1.0, (140, 230, 110))
    for x, y in ((-0.6, 5.5), (0.55, 5.8), (0, 6.4)):
        box('GoldFruit', (0.26, 0.26, 0.26), (x, y, -0.62), GOLD_LIGHT, m='Metal')
    for k in range(4):
        a = k * TAU / 4
        box('OrbitSeed', (0.35, 0.5, 0.35), (math.cos(a) * 2.0, 4.2, math.sin(a) * 2.0), GOLD, (0, 0, 0.4), m='Metal', g='orbit')
    spin('orbit', 'y', (0, 4.2, 0), 0.9)
    emit('sparkle', (0, 3.0, 0), (3.6, 4.0, 3.6))
    face(-0.2, 0)


# ---------------------------------------------------------------------------------
# More plants (2026-11-18): the 106 new zone 7-20 plants live in their own file and
# use every helper above. See Design/More plants and rarities 2026-11-18.md.
exec((Path(__file__).resolve().parent / 'more_plants_models.py').read_text(encoding='utf-8'), globals())


def read_config():
    """Each plant's zone, colours and size from Config.lua (so renders match the game)."""
    text = CONFIG.read_text(encoding='utf-8')
    defs = {}
    pat = re.compile(r'\{ Id = "(\w+)", Name = "([^"]+)", Band = (\d+), Rarity = "(\w+)",.*?Odds = ([\d.e-]+), Size = ([\d.]+),.*?Body = Color3\.fromRGB\((\d+), (\d+), (\d+)\), Accent = Color3\.fromRGB\((\d+), (\d+), (\d+)\)')
    for m in pat.finditer(text):
        g = m.groups()
        defs[g[0]] = {'name': g[1], 'band': int(g[2]), 'rarity': g[3], 'odds': float(g[4]), 'size': float(g[5]),
                      'body': [int(g[6]), int(g[7]), int(g[8])], 'accent': [int(g[9]), int(g[10]), int(g[11])]}
    return defs


def build():
    plants.clear()
    defs = read_config()
    names = [n for n in globals() if n.startswith('p_')]
    for fn in names:
        pid = fn[2:]
        if pid not in defs:
            raise SystemExit('plant %s is not in Config.Critters' % pid)
        begin(pid)
        globals()[fn]()
        cur['band'] = defs[pid]['band']
    missing = [k for k, v in defs.items() if v['band'] >= 7 and k not in plants]
    if missing:
        raise SystemExit('no S20 model for ' + ', '.join(missing))
    OUT.mkdir(parents=True, exist_ok=True)
    out = {'plants': plants, 'defs': {k: v for k, v in defs.items() if k in plants}}
    (OUT / 'plants.json').write_text(json.dumps(out, indent=0), encoding='utf-8')
    return out


if __name__ == '__main__':
    data = build()
    worst = max(len(p['pieces']) for p in data['plants'].values())
    print('plants', len(data['plants']), 'worst pieces', worst)
