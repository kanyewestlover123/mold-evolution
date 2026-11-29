# arenas_b.py - zone arenas 3-7 (Bathroom, Laundry Room, Basement, Attic, Garage).

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_planks, floor_hex, floor_grid_fn, emblem, walls, gate_skip,
                      rim_spots, corners, lamp, motes, mold_growth, crate, barrel, bubbles, backdrop,
                      outer_ground)
from arenas_a import common, scatter_floor, keep_clear, jar


def tiled_backdrop(m, low, high, band, split=16.0, h=46.0, seg=16):
    backdrop(m, lambda side, k, co: (shade(low, 0.94 + 0.08 * (k % 2)) if co.z < split else shade(high, 0.96 + 0.05 * (k % 2))) if side >= 0 else shade(low, 0.8), h=h, seg=seg)
    for side, (c, sz) in enumerate((((0, -80.3, split), (162, 1.2, 1.4)), ((-80.3, 0, split), (1.2, 162, 1.4)), ((80.3, 0, split), (1.2, 162, 1.4)))):
        box(m.rim, (c[0], c[1], c[2]), sz, band)


# -------------------------------------------------------------- 3 Bathroom ---
def a03():
    m = ArenaMold("zone_03_bathroom", 6301)
    floor_tiles(m, 18, lambda i, j, x, y: hx("#F7FBFC") if (i + j) % 2 else hx("#26B5C6"), hx("#9FB3B8"), inset=0.1)
    rnd = random.Random(3)
    scatter_floor(m, rnd, 14, 1.5, 3.5, lambda co: mix(hx("#BFF4FF"), hx("#E8FDFF"), clamp(0.5 + fbm(co * 0.5, 2))), keep_clear, z=0.022, wob=0.5, seg=18)
    for _ in range(40):  # soap suds
        x, y = rnd.uniform(-43, 43), rnd.uniform(-43, 43)
        if not keep_clear(x, y):
            disc(m.tex, (x, y), rnd.uniform(0.3, 0.9), hx("#FFFFFF"), z=0.03, seg=10)
    common(m, 3, "00E5FF", "7FF8FF", hx("#FFFFFF"), hx("#26B5C6"), hx("#FFFFFF"), hx("#4DD0E1"))
    walls(m, 2.2, lambda side, k, z: hx("#E9F7F9") if k % 2 else hx("#26B5C6"), skip=gate_skip, cap_col=hx("#FFFFFF"))
    tiled_backdrop(m, hx("#2BB6C7"), hx("#F2FAFB"), hx("#1A7F8C"))
    # giant bathtub along the back wall, brimming with bubbles
    lathe(m.rim, [(0.1, 0), (1, 0.3), (1.08, 10), (1.12, 11.5), (1.0, 12), (0.95, 11.6), (0.9, 3), (0.1, 2.8)], (0, -66, 0), seg=28, col=lambda z, a: mix(hx("#E8EEF2"), hx("#FFFFFF"), clamp(z / 12)), sx=44, sy=11)
    disc(m.glass("7FE8FF", 0.55), (0, -66), 1.0, (1, 1, 1), z=9.5, seg=28, sx=40, sy=9.8)
    for k in range(4):
        cyl(m.rim, (-38 + k * 25.3, -60 + (k % 2) * 0, 0), 1.5, 2.5, hx("#C9A227"), seg=8)
    bubbles(m, "FFFFFF", 0.35, 34, 31, (0, -66), 34, zr=(9.5, 20), rr=(1.2, 3.2))
    bubbles(m, "E1F5FE", 0.3, 24, 32, (0, -40), 38, zr=(6, 40), rr=(0.6, 2.2))
    tube(m.rim, [(30, -78, 6), (30, -78, 22), (30, -72, 26), (30, -68, 25)], 1.4, hx("#CFD8DC"), seg=10)
    cyl(m.rim, (30, -68, 22), 2.4, 3, hx("#ECEFF1"), seg=12)
    tube(m.glass("B3F0FF", 0.45), [(30, -68, 22), (30, -67.6, 15), (30, -67.2, 10)], [0.9, 1.1, 1.4], (1, 1, 1), seg=8)
    for sx in (-1, 1):
        cyl(m.rim, (30 + sx * 4, -78, 21), 1.1, 2.0, hx("#E53935") if sx < 0 else hx("#1E88E5"), seg=10, axis=Vector((0, 1, 0)))
    # toilet
    lathe(m.rim, [(5, 0), (4.2, 2), (3.6, 6), (5.5, 8.5), (7.5, 10.5), (7.6, 11.2)], (64, -38, 0), seg=24, col=hx("#FAFAFA"), sx=1.0, sy=1.25)
    disc(m.glass("6FD8F0", 0.55), (64, -38), 6.4, (1, 1, 1), z=10.6, seg=24, sy=1.25)
    ring_flat(m.rim, (64, -38), 6.4, 7.8, z=11.6, seg=28, col=hx("#F1F4F6"))
    box(m.rim, (64, -50, 15), (14, 5, 13), lambda co: mix(hx("#ECEFF1"), hx("#FFFFFF"), clamp((co.z - 9) / 12)))
    box(m.rim, (64, -50, 21.8), (15, 6, 1.0), hx("#F5F7F8"))
    box(m.rim, (69, -47.2, 19), (2.6, 0.8, 1.0), hx("#B0BEC5"))
    # rubber duck
    ball(m.rim, (60, 30, 7), 8, lambda co: mix(hx("#FFC400"), hx("#FFE57F"), clamp((co.z - 2) / 12)), sub=2, sx=1.3, sz=0.8)
    ball(m.rim, (54, 30, 15), 5.4, hx("#FFD54F"), sub=2)
    lump(m.rim, (48.6, 30, 14.2), 2.2, hx("#FF7A1A"), seed=5, sx=1.4, sy=1.0, sz=0.45, seat=False)
    for sy in (-1, 1):
        ball(m.rim, (50.5, 30 + sy * 2.6, 16.6), 0.9, hx("#15131C"), sub=1)
        ball(m.rim, (50.1, 30 + sy * 2.6, 16.9), 0.3, hx("#FFFFFF"), sub=0)
    lump(m.rim, (68, 30, 10), 3.6, hx("#FFC400"), seed=6, sx=1.0, sy=1.6, sz=0.5, seat=False)
    # soap bar, toothbrush cup, shampoo bottle
    box(m.rim, (-60, 28, 3.2), (16, 10, 6.4), lambda co: mix(hx("#F48FB1"), hx("#FCE4EC"), clamp(co.z / 6.4)), rz=0.3)
    bubbles(m, "FFFFFF", 0.4, 14, 33, (-60, 28), 8, zr=(6, 12), rr=(0.8, 2.0))
    lathe(m.glass("80DEEA", 0.45), [(0.1, 0), (5, 0.1), (5.6, 12), (5.6, 12.5)], (-62, 58, 0), seg=18, col=(1, 1, 1))
    for k, (dx, dy, col) in enumerate(((1.5, 0, "1E88E5"), (-1.2, 1.4, "E53935"), (-0.8, -1.6, "43A047"))):
        p0 = Vector((-62 + dx, 58 + dy, 0.5))
        p1 = p0 + Vector((dx * 2, dy * 2, 22))
        tube(m.rim, [p0, p1], 0.7, hx("#" + col), seg=6)
        box(m.rim, (p1.x, p1.y, p1.z + 1.4), (1.6, 1.0, 3.0), hx("#FFFFFF"))
    lathe(m.rim, [(0.1, 0), (5, 0.2), (5.4, 16), (3.4, 20), (2, 21), (2, 24)], (-62, -40, 0), seg=18, col=lambda z, a: hx("#7E57C2") if z < 16 else hx("#B39DDB"))
    box(m.rim, (-62, -45.1, 8), (6, 0.3, 7), hx("#EDE7F6"))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 400 + i, base=hx("#2E8B57"), tip=hx("#A8FFB0"), glow="5CFFB0")
    motes(m, "BFF8FF", 60, 10, rmax=78, zmax=36)
    return m


# ---------------------------------------------------------- 4 Laundry Room ---
def washer(m, x, y, s, body=hx("#F5F7F8"), water="2979FF", accent="82B1FF"):
    box(m.rim, (x, y, s * 0.55), (s, s * 0.8, s * 1.1), lambda co: mix(hx("#D5DCE2"), body, clamp(co.z / (s * 0.9))))
    box(m.rim, (x, y + s * 0.38, s * 1.03), (s * 0.98, s * 0.06, s * 0.16), hx("#B0BEC5"))
    # round door on the -Y face... the washers face the arena (+Y side)
    door_c = Vector((x, y + s * 0.41, s * 0.48))
    K.flat_ring(m.rim, door_c, Vector((0, 1, 0)), s * 0.3, s * 0.4, seg=36, thick=1.0, color=hx("#CFD8DC"))
    K.flat_ring(m.glow(accent), door_c + Vector((0, 0.55, 0)), Vector((0, 1, 0)), s * 0.4, s * 0.43, seg=36, thick=0.1, color=(1, 1, 1))
    cyl(m.glass(water, 0.55), door_c - Vector((0, 0.2, 0)), s * 0.3, 0.6, (1, 1, 1), seg=28, axis=Vector((0, 1, 0)))
    for k in range(5):  # swirling clothes behind the glass
        a = k * 1.25
        c = door_c + Vector((math.cos(a) * s * 0.15, -0.8, math.sin(a) * s * 0.15))
        ball(m.rim, c, s * 0.08, (hx("#E53935"), hx("#FFD54F"), hx("#43A047"), hx("#AB47BC"), hx("#29B6F6"))[k], sub=1, sy=0.4)
    for k in range(4):
        ball(m.glow(accent if k % 2 else "FFFFFF"), (x - s * 0.35 + k * s * 0.12, y + s * 0.42, s * 1.03), s * 0.03, (1, 1, 1), sub=0)
    cyl(m.rim, (x + s * 0.3, y + s * 0.4, s * 1.03), s * 0.06, s * 0.05, hx("#90A4AE"), seg=12, axis=Vector((0, 1, 0)))


def sock(m, c, s, col, stripe, rz):
    x, y, z = c
    R = Matrix.Rotation(rz, 3, "Z")
    p = [Vector((x, y, z)) + R @ v for v in (Vector((0, 0, s * 0.3)), Vector((0, 0, s * 1.4)), Vector((s * 0.2, 0, s * 1.9)), Vector((s * 0.8, 0, s * 2.0)))]
    tube(m.rim, [Vector((x, y, z)) + R @ Vector((0, 0, 0))] + p, s * 0.32, lambda t: stripe if int(t * 9) % 3 == 0 else col, seg=8)


def a04():
    m = ArenaMold("zone_04_laundry_room", 6401)
    floor_tiles(m, 12, lambda i, j, x, y: hx("#DCE3EA") if (i + j) % 2 else hx("#5C7D99"), hx("#3E5368"), inset=0.12)
    rnd = random.Random(4)
    scatter_floor(m, rnd, 26, 0.6, 1.6, lambda co: mix(hx("#9AD8FF"), hx("#FFFFFF"), clamp(0.5 + fbm(co, 2))), keep_clear, z=0.02, wob=0.3, seg=10)
    for x, y in ((-30, -24), (28, 26), (26, -32)):
        disc(m.tex, (x, y), 4.5, lambda co: mix(hx("#4FC3F7"), hx("#B3E5FC"), clamp(0.5 + fbm(co * 0.5, 2))), z=0.022, seg=22, wob=0.5, seed=int(x * y))
    common(m, 4, "2979FF", "82B1FF", hx("#ECEFF1"), hx("#2979FF"), hx("#B0BEC5"), hx("#ECEFF1"))
    walls(m, 2.4, lambda side, k, z: hx("#90A4AE") if k % 2 else hx("#CFD8DC"), skip=gate_skip, cap_col=hx("#546E7A"))
    backdrop(m, lambda side, k, co: mix(hx("#9FB8CC"), hx("#DCE8F2"), clamp(co.z / 46)) if side >= 0 else hx("#7F95A8"), h=46)
    # three huge washing machines along the back, doors toward the arena
    for k, x in enumerate((-46, 0, 46)):
        washer(m, x, -68, 28, water=("2979FF", "00B8D4", "651FFF")[k], accent=("82B1FF", "84FFFF", "B388FF")[k])
    # shelf with giant detergent boxes up on the back wall
    box(m.rim, (0, -78, 36), (150, 6, 1.2), hx("#8D6E63"))
    for k, (x, col) in enumerate(((-58, hx("#FF6D00")), (-40, hx("#2979FF")), (44, hx("#00C853")), (62, hx("#D500F9")))):
        box(m.rim, (x, -78, 42.6), (12, 5, 12), lambda co, col=col: mix(col, hx("#FFFFFF"), clamp((co.z - 44) / 6) * 0.6))
        box(m.rim, (x, -75.4, 42), (8, 0.2, 4), hx("#FFFFFF"))
    # laundry basket overflowing, sock mountains, a clothesline of socks
    lathe(m.rim, [(10, 0), (11, 2), (12.5, 12), (13, 13)], (-62, 30, 0), seg=24, col=lambda z, a: hx("#B3E5FC") if int(a * 6) % 2 else hx("#4FC3F7"))
    for k in range(9):
        a = k * 0.7
        lump(m.rim, (-62 + math.cos(a) * 6, 30 + math.sin(a) * 6, 10 + (k % 3) * 2), 5, (hx("#EF5350"), hx("#FFF176"), hx("#81C784"), hx("#BA68C8"), hx("#4DD0E1"))[k % 5], seed=50 + k, sz=0.6, sub=1, amp=0.25)
    for k in range(10):
        sock(m, (rnd.uniform(52, 72), rnd.uniform(-10, 40), 0), rnd.uniform(3, 4.5), (hx("#F06292"), hx("#FFD54F"), hx("#4FC3F7"), hx("#AED581"))[k % 4], hx("#FFFFFF"), rnd.uniform(0, 6.28))
    tube(m.rim, [(-80, 70, 34), (-30, 66, 30), (30, 66, 30), (80, 70, 34)], 0.35, hx("#ECEFF1"), seg=5)
    for k in range(8):
        t = (k + 0.5) / 8
        x = -70 + t * 140
        zc = 34 - 4 * math.sin(math.pi * t) - 1
        box(m.rim, (x, 67, zc - 5), (5, 0.5, 9), (hx("#F06292"), hx("#FFD54F"), hx("#4FC3F7"), hx("#AED581"))[k % 4])
        box(m.rim, (x + 1.5, 67, zc - 10), (4, 0.5, 2.5), (hx("#F06292"), hx("#FFD54F"), hx("#4FC3F7"), hx("#AED581"))[k % 4])
        box(m.rim, (x, 67, zc + 0.2), (0.8, 1.2, 1.6), hx("#8D6E63"))
    bubbles(m, "FFFFFF", 0.35, 50, 41, (0, -40), 38, zr=(4, 44), rr=(0.8, 3.0))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 500 + i, base=hx("#4F7FBF"), tip=hx("#C8E6FF"), glow="82B1FF")
    motes(m, "BBDEFB", 50, 11, rmax=78, zmax=40)
    return m


# -------------------------------------------------------------- 5 Basement ---
def a05():
    m = ArenaMold("zone_05_basement", 6501)
    floor_grid_fn(m, 60, lambda x, y: mix(hx("#6E6A66"), hx("#9A948C"), clamp(0.5 + 0.9 * fbm(Vector((x, y, 0)) * 0.08, 4, 5))))
    rnd = random.Random(5)
    for k in range(9):  # cracks
        x, y = rnd.uniform(-40, 40), rnd.uniform(-40, 40)
        if keep_clear(x, y):
            continue
        pts = [(x, y)]
        a = rnd.uniform(0, 6.28)
        for _ in range(6):
            a += rnd.uniform(-0.7, 0.7)
            x, y = x + math.cos(a) * 2.5, y + math.sin(a) * 2.5
            pts.append((max(-44, min(44, x)), max(-44, min(44, y))))
        strip(m.tex, pts, 0.35, hx("#2E2A28"), z=0.02)
    scatter_floor(m, rnd, 8, 2.5, 5, lambda co: mix(hx("#3D4A55"), hx("#5F7380"), clamp(0.5 + fbm(co * 0.4, 2))), keep_clear, z=0.018, wob=0.5, seg=20)
    common(m, 5, "B388FF", "E1D4FF", hx("#4A4542"), hx("#8D3B2B"), hx("#8D3B2B"), hx("#B5543F"))
    walls(m, 2.4, lambda side, k, z: hx("#7A3A2A") if k % 2 else hx("#94503A"), skip=gate_skip, cap_col=hx("#5A5450"))
    bricks = [hx("#8D3B2B"), hx("#A24A33"), hx("#7A3324"), hx("#9C5640")]
    backdrop(m, lambda side, k, co: shade(bricks[(k + int(co.z / 6)) % 4], 0.75) if side >= 0 else hx("#4B4643"), h=40, seg=14)
    for z in range(3, 40, 4):  # mortar lines
        for c, sz in (((0, -80.2, z), (162, 1.0, 0.3)), ((-80.2, 0, z), (1.0, 162, 0.3)), ((80.2, 0, z), (1.0, 162, 0.3))):
            box(m.rim, c, sz, hx("#A8A097"))
    # boiler with a roaring furnace window
    lathe(m.rim, [(0.1, 0), (9, 0.2), (9.5, 2), (9.5, 26), (8, 29), (3, 30), (3, 40)], (-60, -60, 0), seg=24, col=lambda z, a: mix(hx("#5D6066"), hx("#8A8F96"), 0.5 + 0.5 * math.sin(a * 2)))
    box(m.rim, (-60, -50.8, 8), (8, 1.2, 6), hx("#3A3D42"))
    box(m.glow("FF6D00"), (-60, -50.1, 8), (6.4, 0.3, 4.4), (1, 1, 1))
    for k in range(3):
        box(m.rim, (-60, -49.9, 6.6 + k * 1.4), (6.6, 0.4, 0.4), hx("#2A2C30"))
    ball(m.glow("FFAB40"), (-60, -48, 8), 2.0, (1, 1, 1), sub=1, sy=0.3)
    # pipes along the walls with red valve wheels
    for k, (z, col) in enumerate(((30, hx("#B87333")), (24, hx("#8A8F96")), (18, hx("#B87333")))):
        tube(m.rim, [(-80, -77 + k * 2.5, z), (-20, -77 + k * 2.5, z), (-10, -77 + k * 2.5, z - 6), (80, -77 + k * 2.5, z - 6)], 1.1, col, seg=8)
    for x in (-40, 10, 50):
        K.ring_tube(m.rim, Vector((x, -72, 22)), Vector((0, 1, 0)), 2.4, 0.4, seg=16, tseg=5, color=hx("#D32F2F"))
        tube(m.rim, [(x, -75, 22), (x, -72, 22)], 0.4, hx("#B71C1C"), seg=6)
    tube(m.rim, [(78, -80, 30), (78, -20, 30), (78, 20, 38)], 1.6, hx("#6D7177"), seg=8)
    # stairs up to a door with light leaking under it
    for k in range(10):
        box(m.rim, (66, 6 + k * 4, 1.5 + k * 3), (16, 4, 3 + k * 6 if k == 0 else 3), hx("#6D4C41") if k % 2 else hx("#795548"))
        box(m.rim, (66, 6 + k * 4, k * 1.5 + 1.5 * k + 0.0), (16, 4, 3), hx("#5D4037"))
    box(m.rim, (66, 47, 40), (14, 2, 24), hx("#4E342E"))
    box(m.glow("FFE0A0"), (66, 45.8, 28.4), (12, 0.3, 0.6), (1, 1, 1))
    # crates, barrels, an old bike wheel, hanging bulbs
    for (x, y, s, rz) in ((-62, 18, 10, 0.2), (-64, 30, 8, -0.3), (-58, 26, 6, 0.6), (40, -60, 9, 0.1), (52, -62, 7, -0.4)):
        crate(m, (x, y, 0), s, hx("#A1887F"), rz=rz)
    crate(m, (-62, 18, 10), 6, hx("#8D6E63"), rz=0.7)
    for (x, y) in ((-60, 50), (-50, 56), (60, -40)):
        barrel(m, (x, y, 0), 4.4, 11, lambda z, a: mix(hx("#455A64"), hx("#78909C"), 0.5 + 0.5 * math.sin(a * 6)), top=hx("#37474F"))
    for (x, y) in ((-30, -56), (20, -56), (-56, -10), (56, 0), (30, 56), (-20, 58)):
        tube(m.rim, [(x, y, 40), (x, y, 24)], 0.12, hx("#212121"), seg=4, cap=False)
        cyl(m.rim, (x, y, 22.6), 0.8, 1.6, hx("#424242"), seg=8)
        ball(m.glow("FFD180"), (x, y, 21.6), 1.4, (1, 1, 1), sub=1)
    for k in range(6):  # cobweb strands in the corners
        for sx, sy in ((-1, -1), (1, -1)):
            a = k * 0.3
            tube(m.rim, [(sx * 80, sy * 80, 40 - k * 1.5), (sx * (80 - 10 * math.cos(a)), sy * (80 - 10 * math.sin(a)), 40), (sx * (80 - 14 * math.cos(a)), sy * (80 - 14 * math.sin(a)), 34)], 0.08, hx("#E0E0E0"), seg=3, cap=False)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 6, 600 + i, base=hx("#5E4B8B"), tip=hx("#D1C4E9"), glow="B388FF")
    motes(m, "D1C4E9", 50, 12, rmax=78, zmax=36, rad=(0.1, 0.3))
    return m


ASSETS_B = [("zone_03_bathroom", a03), ("zone_04_laundry_room", a04), ("zone_05_basement", a05)]
