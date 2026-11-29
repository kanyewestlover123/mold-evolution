# arenas_c.py - zone arenas 6-12 (Attic, Garage, Garden, Backyard Pond, Street,
# School Cafeteria, Supermarket).

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_planks, floor_hex, floor_grid_fn, emblem, walls, gate_skip,
                      rim_spots, corners, lamp, motes, mold_growth, crate, barrel, bubbles, backdrop,
                      outer_ground, HALF)
from arenas_a import common, scatter_floor, keep_clear, carton


def tree(m, x, y, h, r, trunk=hx("#6D4C41"), leaf=hx("#43A047"), leaf2=hx("#9CCC65"), seed=0):
    cyl(m.rim, (x, y, -0.3), r * 0.16, h * 0.6, trunk, seg=8, r2=r * 0.1)
    rnd = random.Random(seed)
    for k in range(5):
        a = k * 1.3 + rnd.uniform(0, 0.5)
        d = r * 0.35 if k else 0
        lump(m.rim, (x + math.cos(a) * d, y + math.sin(a) * d, h * 0.6 + rnd.uniform(-1, 3)), r * rnd.uniform(0.5, 0.7),
             (lambda co, z0=h * 0.5: mix(leaf, leaf2, clamp((co.z - z0) / (r * 1.2)))), seed=seed + k, sub=1, amp=0.2, freq=1.8, seat=False)


def flower(m, x, y, h, petal, center_glow, n=8, pr=3.0, seed=0, stem=hx("#558B2F")):
    tube(m.rim, [(x, y, -0.2), (x + 0.6, y, h * 0.5), (x, y, h)], 0.5, stem, seg=6)
    lump(m.rim, (x + 0.5, y + 1.5, h * 0.4), 2.2, hx("#7CB342"), seed=seed, sx=1.4, sy=0.5, sz=0.25, seat=False, rz=0.6)
    for k in range(n):
        a = 2 * math.pi * k / n
        ball(m.rim, (x + math.cos(a) * pr, y + math.sin(a) * pr, h + 0.2), pr * 0.75, petal, sub=1, sx=1.0, sy=0.55, sz=0.18) if False else \
            lump(m.rim, (x + math.cos(a) * pr, y + math.sin(a) * pr, h + 0.2), pr * 0.7, petal, seed=seed + k, sx=1.0, sy=0.5, sz=0.2, seat=False, rz=a, amp=0.05)
    ball(m.glow(center_glow), (x, y, h + 0.6), pr * 0.55, (1, 1, 1), sub=1, sz=0.5)


# ----------------------------------------------------------------- 6 Attic ---
def a06():
    m = ArenaMold("zone_06_attic", 6601)
    woods = [hx("#8D6E63"), hx("#7B5E52"), hx("#9C7B6C"), hx("#6F5248")]
    floor_planks(m, 6, lambda r, k, rnd: shade(rnd.choice(woods), rnd.uniform(0.9, 1.08)), hx("#3E2A22"), length=(12, 30), along="y", seed=16)
    rnd = random.Random(6)
    scatter_floor(m, rnd, 14, 2, 5, lambda co: mix(hx("#B7A99F"), hx("#D7CCC8"), clamp(0.5 + fbm(co * 0.5, 2))), keep_clear, z=0.015, wob=0.5, seg=18)
    common(m, 6, "FFB300", "FFD54F", hx("#4E342E"), hx("#A1887F"), hx("#8D6E63"), hx("#BCAAA4"))
    walls(m, 2.4, lambda side, k, z: hx("#6D4C41") if k % 2 else hx("#8D6E63"), skip=gate_skip, cap_col=hx("#4E342E"))
    backdrop(m, lambda side, k, co: shade(woods[k % 4], 0.7 + 0.005 * co.z) if side >= 0 else hx("#5D4037"), h=16, sides=(2, 3))
    # gable end wall with a round window pouring light rays in
    for k in range(14):
        w = 164 - k * 11.5
        box(m.rim, (0, -80, 2 + k * 4), (w, 3, 4.2), shade(woods[k % 4], 0.75))
    K.flat_ring(m.rim, Vector((0, -78.2, 34)), Vector((0, 1, 0)), 8, 10, seg=32, thick=1.6, color=hx("#5D4037"))
    cyl(m.glow("FFE9A8"), (0, -79, 34), 8, 0.4, (1, 1, 1), seg=28, axis=Vector((0, 1, 0)))
    box(m.rim, (0, -78, 34), (16, 0.8, 0.8), hx("#5D4037"))
    box(m.rim, (0, -78, 34), (0.8, 0.8, 16), hx("#5D4037"))
    for k, (dx, dz) in enumerate(((-5, 4), (0, 0), (5, -3), (-2, -6), (3, 6))):
        a = Vector((dx, -77, 34 + dz))
        b = Vector((dx * 2.4, -50, 0.5))
        tube(m.glass("FFE9A8", 0.14), [a, b], [2.2, 4.5], (1, 1, 1), seg=8, cap=False)
    # rafters rising from the side walls
    for k in range(7):
        y = -70 + k * 22
        for sx in (-1, 1):
            tube(m.rim, [(sx * 80, y, 16), (sx * 52, y, 44)], 1.3, hx("#5D4037"), seg=4)
        for sx in (-1, 1):
            box(m.rim, (sx * 50, y, 44.6), (5, 2.2, 2.2), hx("#4E342E"))
    # old trunk, boxes, lamp, mirror, rocking chair, rolled rug
    box(m.rim, (-62, -40, 6), (22, 13, 12), lambda co: mix(hx("#5D4037"), hx("#8D6E63"), clamp(co.z / 12)))
    lump(m.rim, (-62, -40, 12), 11, hx("#6D4C41"), seed=61, sx=1.0, sy=0.6, sz=0.35, seat=False, amp=0.02)
    for dx in (-8, 0, 8):
        box(m.rim, (-62 + dx, -40, 9), (1.2, 13.6, 18), hx("#C9A227"))
    box(m.rim, (-62, -33.2, 9), (3, 0.6, 3.6), hx("#FFD54F"))
    for (x, y, s, rz) in ((60, -44, 14, 0.1), (62, -30, 10, -0.2), (58, -38, 9, 0.4), (-60, 30, 12, 0.3), (-64, 44, 9, -0.1)):
        box(m.rim, (x, y, s / 2), (s, s * 0.8, s), lambda co: mix(hx("#B08A5A"), hx("#D2AE7A"), clamp(co.z / 20)), rz=rz)
        box(m.rim, (x, y, s + 0.05), (s * 0.25, s * 0.82, 0.12), hx("#C8A26A"), rz=rz)
    crate(m, (60, -44, 14), 8, hx("#A1887F"), rz=0.5)
    cyl(m.rim, (62, 34, -0.3), 4, 1.4, hx("#3E2723"), seg=14)
    cyl(m.rim, (62, 34, 1), 0.7, 22, hx("#4E342E"), seg=8)
    cyl(m.rim, (62, 34, 19), 7, 6, lambda t: hx("#F3C46B"), seg=16, r2=4)
    ball(m.glow("FFD180"), (62, 34, 19.6), 2.6, (1, 1, 1), sub=1)
    box(m.rim, (-60, 60, 12), (14, 2, 24), hx("#6D4C41"))
    box(m.glass("CFE8FF", 0.4), (-60, 58.8, 12.5), (11, 0.4, 20), (1, 1, 1))
    tube(m.rim, [(30, -64, 2.5), (54, -64, 2.5)], 3.2, lambda t: mix(hx("#B71C1C"), hx("#FFC107"), 0.5 + 0.5 * math.sin(t * 40)), seg=12)
    for k in range(5):  # stack of old books
        box(m.rim, (40, 60, 1 + k * 2), (12 - k, 8 - k * 0.5, 2), (hx("#1565C0"), hx("#C62828"), hx("#2E7D32"), hx("#6A1B9A"), hx("#EF6C00"))[k], rz=k * 0.2)
    for k in range(10):  # cobwebs in the rafters
        a = k * 0.35
        for sx in (-1, 1):
            tube(m.rim, [(sx * 78, -78, 16), (sx * (78 - 12 * math.cos(a)), -78 + 12 * math.sin(a), 16 + 8 * math.sin(a))], 0.08, hx("#EEEEEE"), seg=3, cap=False)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5.5, 700 + i, base=hx("#8C7A3A"), tip=hx("#FFE57F"), glow="FFD54F")
    motes(m, "FFE9A8", 90, 13, rmax=76, zmax=40, rad=(0.1, 0.3))
    return m


# ---------------------------------------------------------------- 7 Garage ---
def tire(m, x, y, z, r=6.0, w=3.0):
    for k in range(3):
        K.ring_tube(m.rim, Vector((x, y, z + w * 0.5)), Vector((0, 0, 1)), r - w * 0.35, w * 0.55, seg=20, tseg=8, color=hx("#212121") if k != 1 else hx("#2B2B2B"))
        break
    disc(m.rim, (x, y), r * 0.55, hx("#9E9E9E"), z=z + w * 0.5, seg=14)


def a07():
    m = ArenaMold("zone_07_garage", 6701)
    floor_grid_fn(m, 50, lambda x, y: mix(hx("#7E848A"), hx("#A5AAAF"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.07, 4, 7))))
    rnd = random.Random(7)
    scatter_floor(m, rnd, 10, 2, 5.5, lambda co: mix(hx("#2B2D33"), hx("#4A3F5C"), clamp(0.5 + fbm(co * 0.5, 2))), keep_clear, z=0.018, wob=0.55, seg=20)
    for x in (-30, -15, 15, 30):
        strip(m.tex, [(x, -40), (x, -18)], 0.6, hx("#FFC400"), z=0.02)
        strip(m.tex, [(x, 18), (x, 36)], 0.6, hx("#FFC400"), z=0.02)
    common(m, 7, "FF9E40", "FFC400", hx("#FFC400"), hx("#1A1A1A"), hx("#455A64"), hx("#FFC400"))
    walls(m, 2.4, lambda side, k, z: hx("#FFC400") if k % 2 else hx("#1A1A1A"), skip=gate_skip, cap_col=hx("#37474F"))
    backdrop(m, lambda side, k, co: mix(hx("#78858D"), hx("#AAB4BA"), clamp(co.z / 40)) if side >= 0 else hx("#5F676D"), h=42)
    # roll-up door with light under it
    for k in range(14):
        box(m.rim, (0, -79, 2 + k * 2.6), (70, 1.2, 2.4), hx("#CFD8DC") if k % 2 else hx("#B0BEC5"))
    box(m.glow("FFE0B2"), (0, -78.2, 0.3), (68, 0.4, 0.5), (1, 1, 1))
    # pegboard full of giant tools
    box(m.rim, (-79, 0, 22), (1.0, 80, 26), lambda co: mix(hx("#A1774F"), hx("#C49A6C"), clamp(0.5 + fbm(co * 0.2, 2))))
    for k in range(6):
        y = -32 + k * 13
        box(m.rim, (-78, y, 24), (1.0, 2, 16), hx("#90A4AE"), rx=0.2 * (k % 3 - 1))
        box(m.rim, (-78, y, 32.5), (1.0, 6, 3), (hx("#E53935"), hx("#1E88E5"), hx("#FFC400"))[k % 3], rx=0.2 * (k % 3 - 1))
    # red tool chest, workbench, tire stacks, cones, paint cans, giant wrench
    box(m.rim, (62, -50, 11), (20, 12, 22), lambda co: mix(hx("#B71C1C"), hx("#E53935"), clamp(co.z / 22)))
    for k in range(6):
        box(m.rim, (62, -43.8, 3 + k * 3.4), (18, 0.6, 2.8), hx("#D32F2F"))
        box(m.rim, (62, -43.3, 3.8 + k * 3.4), (8, 0.6, 0.6), hx("#ECEFF1"))
    box(m.rim, (40, -64, 10), (36, 12, 1.6), hx("#8D6E63"))
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(m.rim, (40 + sx * 16, -64 + sy * 5, 5), (1.4, 1.4, 10), hx("#5D4037"))
    box(m.rim, (34, -64, 12.5), (8, 6, 3.4), hx("#1E88E5"))
    cyl(m.rim, (46, -64, 10.8), 2.4, 5, hx("#FFC400"), seg=12)
    for (x, y, n) in ((-60, -54, 4), (-48, -62, 3), (60, 30, 5)):
        for k in range(n):
            tire(m, x, y, k * 3.0)
    for (x, y) in ((54, 50), (60, 58), (-56, 50), (-30, -60), (66, 10)):
        cyl(m.rim, (x, y, 0), 3.4, 9, lambda t: hx("#FF6D00") if int(t * 6) % 2 == 0 else hx("#FFFFFF"), seg=12, r2=0.6)
        box(m.rim, (x, y, 0.4), (8, 8, 0.8), hx("#FF6D00"))
    for k, (x, y, col) in enumerate(((-62, 30, hx("#1E88E5")), (-56, 36, hx("#43A047")), (-64, 40, hx("#E53935")))):
        cyl(m.rim, (x, y, 0), 3.2, 7, hx("#B0BEC5"), seg=14)
        disc(m.rim, (x, y), 3.0, col, z=7.01, seg=14)
        box(m.rim, (x, y - 3.0, 3.5), (4, 0.2, 3.5), col)
    box(m.rim, (66, 14, 6.4), (5, 30, 1.4), hx("#B0BEC5"), rx=-0.45)
    K.ring_tube(m.rim, Vector((66, 28, 13)), Vector((1, 0, 0)), 3.6, 1.2, seg=16, tseg=6, color=hx("#90A4AE"))
    # hanging tube lights
    for x in (-40, 0, 40):
        for y in (-60, 60):
            box(m.rim, (x, y, 38), (16, 2, 0.8), hx("#ECEFF1"))
            box(m.glow("FFF3E0"), (x, y, 37.4), (15, 1.2, 0.5), (1, 1, 1))
    # the pressure washer that hunts you here
    box(m.rim, (-60, 0, 7), (12, 18, 14), lambda co: mix(hx("#F9A825"), hx("#FFEB3B"), clamp(co.z / 14)))
    for sy in (-1, 1):
        cyl(m.rim, (-60, sy * 8, 3), 3, 2, hx("#212121"), seg=12, axis=Vector((1, 0, 0)))
    tube(m.rim, [(-60, 0, 14), (-56, 6, 18), (-50, 14, 10), (-52, 26, 2), (-62, 34, 1)], 0.8, hx("#263238"), seg=6)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5.5, 800 + i, base=hx("#7A5C2E"), tip=hx("#FFB74D"), glow="FF9E40")
    motes(m, "FFCC80", 50, 14, rmax=76, zmax=36, rad=(0.1, 0.3))
    return m


# ---------------------------------------------------------------- 8 Garden ---
def a08():
    m = ArenaMold("zone_08_garden", 6801)
    floor_grid_fn(m, 60, lambda x, y: mix(hx("#4E9A2E"), hx("#8BC34A"), clamp(0.5 + 0.9 * fbm(Vector((x, y, 0)) * 0.09, 4, 8))))
    rnd = random.Random(8)
    for k in range(18):  # stepping stone path from the entrance around the medallion
        t = k / 17
        a = math.pi * 0.5 + t * math.pi * 1.6
        x, y = math.cos(a) * 22, math.sin(a) * 22
        disc(m.tex, (x, y), rnd.uniform(1.6, 2.4), lambda co: mix(hx("#9E9E9E"), hx("#D6D6D6"), clamp(0.5 + fbm(co * 0.6, 2))), z=0.03, seg=12, wob=0.25, seed=k)
    for _ in range(60):  # tiny flowers in the grass
        x, y = rnd.uniform(-43, 43), rnd.uniform(-43, 43)
        if not keep_clear(x, y):
            disc(m.tex, (x, y), rnd.uniform(0.3, 0.55), rnd.choice((hx("#FFFFFF"), hx("#FFEB3B"), hx("#F48FB1"), hx("#CE93D8"))), z=0.03, seg=6)
    common(m, 8, "C6FF00", "F4FF81", hx("#5D4037"), hx("#8D6E63"), hx("#2E7D32"), hx("#66BB6A"))
    walls(m, 1.6, lambda side, k, z: hx("#8D6E63"), skip=gate_skip, cap_col=hx("#6D4C41"))
    outer_ground(m, lambda co: mix(hx("#3E7F22"), hx("#7CB342"), clamp(0.5 + fbm(co * 0.05, 3))), d=90)
    # white picket fence around the lawn
    for side in range(4):
        for k in range(46):
            t = -46 + k * 2.0
            if side == 1 and abs(t) < 10:
                continue
            x, y = ((t, -47.5), (t, 47.5), (-47.5, t), (47.5, t))[side]
            box(m.rim, (x, y, 3), (0.9, 0.9, 6), hx("#FAFAFA"))
            ball(m.rim, (x, y, 6.2), 0.5, hx("#FFFFFF"), sub=0)
        for z in (2, 4.6):
            c, sz = (((0, -47.5), (94, 0.4, 0.6)), ((0, 47.5), (94, 0.4, 0.6)), ((-47.5, 0), (0.4, 94, 0.6)), ((47.5, 0), (0.4, 94, 0.6)))[side]
            if side == 1:
                for sx in (-1, 1):
                    box(m.rim, (sx * 28, 47.5, z), (36, 0.4, 0.6), hx("#EEEEEE"))
            else:
                box(m.rim, (c[0], c[1], z), sz, hx("#EEEEEE"))
    # giant flowers, a sunflower, mushrooms, hedges, trees, watering can, gnome, sprinkler
    for k, (x, y, h, col, g) in enumerate(((-58, -30, 22, hx("#F06292"), "FFF176"), (-66, -8, 16, hx("#BA68C8"), "FFEE58"), (60, -24, 20, hx("#FF7043"), "FFF59D"), (64, 4, 14, hx("#4FC3F7"), "FFFFFF"), (-60, 40, 18, hx("#FFFFFF"), "FFD600"), (54, 44, 24, hx("#E53935"), "FFEB3B"))):
        flower(m, x, y, h, col, g, n=7, pr=3.4, seed=80 + k)
    tube(m.rim, [(30, -62, -0.2), (31, -62, 20), (30, -62, 40)], 1.2, hx("#558B2F"), seg=8)
    for k in range(16):
        a = 2 * math.pi * k / 16
        lump(m.rim, (30 + math.cos(a) * 6.5, -60, 42 + math.sin(a) * 6.5), 4.2, hx("#FFC107"), seed=90 + k, sx=1.0, sy=0.25, sz=0.45, seat=False, amp=0.04)
    cyl(m.rim, (30, -59.8, 42), 5.5, 1.6, lambda t: hx("#4E342E"), seg=20, axis=Vector((0, 1, 0)))
    for k in range(12):
        a = k * 2.4
        ball(m.rim, (30 + math.cos(a) * 3, -58.4, 42 + math.sin(a) * 3), 0.6, hx("#6D4C41"), sub=0)
    for (x, y, h, r) in ((-30, -62, 10, 8), (-42, -58, 6, 5), (64, 28, 8, 6)):
        cyl(m.rim, (x, y, -0.2), r * 0.3, h, hx("#FFF8E1"), seg=10)
        lump(m.rim, (x, y, h), r, (lambda co, h=h: mix(hx("#D32F2F"), hx("#FF5252"), clamp((co.z - h) / 4))), seed=int(x), sz=0.55, seat=False, amp=0.04)
        for k in range(7):
            a = k * 0.9
            ball(m.rim, (x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, h + r * 0.38), r * 0.13, hx("#FFFFFF"), sub=0, sz=0.5)
    for k in range(9):
        a = k
        lump(m.rim, (-80 + k * 20, -82, 6), 11, lambda co: mix(hx("#2E7D32"), hx("#66BB6A"), clamp(co.z / 20)), seed=110 + k, sz=0.9, sub=1, amp=0.25, freq=1.6)
    for k, (x, y) in enumerate(((-84, -40), (84, -50), (-86, 30), (86, 40), (-70, 76), (70, 78))):
        tree(m, x, y, 44, 16, seed=120 + k)
    lathe(m.rim, [(0.1, 0), (7, 0.2), (7.4, 10), (6.4, 12), (0.1, 12.2)], (-62, 60, 0), seg=18, col=lambda z, a: hx("#26A69A"))
    tube(m.rim, [(-55, 60, 4), (-48, 60, 10), (-44, 60, 14)], [1.2, 1.0, 0.8], hx("#26A69A"), seg=8)
    cyl(m.rim, (-44, 60, 14), 1.8, 1.2, hx("#00897B"), seg=10, axis=Vector((1, 0, 0.5)))
    K.ring_tube(m.rim, Vector((-66, 60, 14)), Vector((1, 0, 0)), 4, 0.8, seg=16, tseg=6, color=hx("#00897B"))
    cyl(m.rim, (66, -50, -0.2), 4.4, 10, hx("#1E88E5"), seg=12)
    ball(m.rim, (66, -50, 13), 3.6, hx("#FFE0B2"), sub=1)
    lump(m.rim, (66, -46.6, 10.5), 3.4, hx("#FAFAFA"), seed=7, sx=1.0, sy=0.6, sz=1.2, seat=False)
    cyl(m.rim, (66, -50, 15), 4.2, 10, hx("#E53935"), seg=12, r2=0.2)
    ball(m.rim, (66, -46.4, 13.4), 0.9, hx("#FF8A80"), sub=0)
    for (x, y) in ((-54, -54), (54, -58)):
        cyl(m.rim, (x, y, -0.2), 1.8, 4, hx("#78909C"), seg=10)
        for k in range(4):
            a = k * math.pi / 2
            tube(m.glass("B3E5FC", 0.4), [(x, y, 4), (x + math.cos(a) * 6, y + math.sin(a) * 6, 9), (x + math.cos(a) * 12, y + math.sin(a) * 12, 4)], 0.6, (1, 1, 1), seg=6)
    for k in range(10):  # butterflies
        x, y = rnd.uniform(-70, 70), rnd.uniform(-70, -50) if k % 2 else rnd.uniform(50, 70)
        z = rnd.uniform(10, 30)
        for s in (-1, 1):
            ball(m.glow(("FF80AB", "FFEB3B", "80D8FF")[k % 3]), (x + s * 0.9, y, z), 0.9, (1, 1, 1), sub=0, sy=0.2)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5.5, 900 + i, base=hx("#6B8E23"), tip=hx("#EEFF41"), glow="C6FF00")
    motes(m, "F4FF81", 50, 15, rmax=80, zmax=34, rad=(0.12, 0.3))
    m.bg = (0.55, 0.75, 0.95)
    return m


# --------------------------------------------------------- 9 Backyard Pond ---
def a09():
    m = ArenaMold("zone_09_backyard_pond", 6901)
    mossy = [hx("#7D8C7A"), hx("#93A38F"), hx("#6E8A6A"), hx("#A3B09A")]
    floor_hex(m, 3.2, lambda q, s, x, y: shade(mossy[(q * 3 + s * 7) % 4], 1.0 + 0.1 * fbm(Vector((x, y, 0)) * 0.1, 2)), hx("#3E4F3B"))
    rnd = random.Random(9)
    scatter_floor(m, rnd, 16, 1.5, 4, lambda co: mix(hx("#4CAF50"), hx("#9CCC65"), clamp(0.5 + fbm(co * 0.6, 2))), keep_clear, z=0.02, wob=0.6, seg=16)
    scatter_floor(m, rnd, 8, 2, 3.5, lambda co: mix(hx("#4FC3F7"), hx("#B2EBF2"), clamp(0.5 + fbm(co * 0.6, 2))), keep_clear, z=0.022, wob=0.4, seg=16)
    common(m, 9, "1DE9B6", "64FFDA", hx("#546E7A"), hx("#90A4AE"), hx("#78909C"), hx("#B0BEC5"))
    walls(m, 1.6, lambda side, k, z: hx("#78909C") if k % 2 else hx("#90A4AE"), skip=gate_skip, cap_col=hx("#607D8B"))
    # the arena is a stone island in a big pond
    outer_ground(m, hx("#0E3B3A"), d=92, top=-4.0)
    for c, sz in (((0, -68.5), (184, 47, 0.2)), ((0, 68.5), (184, 47, 0.2)), ((-68.5, 0), (47, 90, 0.2)), ((68.5, 0), (47, 90, 0.2))):
        box(m.glass("1DE9B6", 0.45), (c[0], c[1], -0.7), sz, (1, 1, 1))
    for k in range(8):  # path stones to the gate
        disc(m.rim, (rnd.uniform(-2, 2), 47 + k * 4), 2.2, hx("#9E9E9E"), z=-0.4, seg=10, wob=0.2, seed=k)
    for (x, y) in rim_spots(rnd, 26, 48, 86, avoid_gate=8):  # lily pads
        r = rnd.uniform(2.5, 5.5)
        a0 = rnd.uniform(0, 6.28)
        lay = K.col_layer(m.rim)
        ctr = m.rim.verts.new(Vector((x, y, -0.45)))
        ctr[lay] = (*K.lin(hx("#2E7D32")), 1.0)
        ring = []
        for k in range(15):
            a = a0 + 0.4 + (2 * math.pi - 0.8) * k / 14
            v = m.rim.verts.new(Vector((x + math.cos(a) * r, y + math.sin(a) * r, -0.45)))
            v[lay] = (*K.lin(hx("#66BB6A")), 1.0)
            ring.append(v)
        for k in range(14):
            m.rim.faces.new((ctr, ring[k], ring[k + 1]))
        if rnd.random() < 0.4:
            for k in range(6):
                a = k * 1.05
                lump(m.rim, (x + math.cos(a) * 0.9, y + math.sin(a) * 0.9, 0), 1.3, hx("#F48FB1"), seed=k, sx=0.5, sy=0.5, sz=1.0, seat=False)
            ball(m.glow("FFF59D"), (x, y, 0.8), 0.7, (1, 1, 1), sub=0)
    for (x, y) in rim_spots(rnd, 18, 47, 60, avoid_gate=12):  # cattails
        for k in range(3):
            bx, by = x + rnd.uniform(-1.5, 1.5), y + rnd.uniform(-1.5, 1.5)
            h = rnd.uniform(10, 18)
            tube(m.rim, [(bx, by, -2), (bx + 0.4, by, h)], 0.25, hx("#689F38"), seg=4)
            cyl(m.rim, (bx + 0.35, by, h - 3.5), 0.8, 3, hx("#5D4037"), seg=8)
    for (x, y) in rim_spots(rnd, 16, 70, 90, avoid_gate=0):  # rocks around the pond edge
        lump(m.rim, (x, y, -3), rnd.uniform(4, 9), lambda co: mix(hx("#616161"), hx("#9E9E9E"), clamp((co.z + 3) / 10)), seed=rnd.randint(0, 999), sz=0.7, sub=1, amp=0.25)
    for k in range(7):  # koi under the surface
        x, y = rnd.choice((rnd.uniform(-70, -50), rnd.uniform(50, 70))), rnd.uniform(-60, 40)
        lump(m.rim, (x, y, -2), 2.4, lambda co: hx("#FF7043") if fbm(co, 2) > 0 else hx("#FFFFFF"), seed=k, sx=1.8, sy=0.7, sz=0.6, seat=False, rz=rnd.uniform(0, 6.28))
    # giant frog statue + copper sulfate crystal clusters
    ball(m.rim, (-62, -46, 8), 10, lambda co: mix(hx("#2E7D32"), hx("#81C784"), clamp((co.z - 2) / 14)), sub=2, sx=1.2, sz=0.75)
    for sx in (-1, 1):
        ball(m.rim, (-62 + sx * 5, -54, 14.5), 3.2, hx("#66BB6A"), sub=1)
        ball(m.rim, (-62 + sx * 5, -56.4, 15.2), 1.6, hx("#FFEB3B"), sub=1)
        ball(m.rim, (-62 + sx * 5, -57.6, 15.4), 0.8, hx("#15131C"), sub=0)
    tube(m.rim, [(-68, -55.5, 10), (-62, -56.5, 9), (-56, -55.5, 10)], 0.35, hx("#1B5E20"), seg=5)
    lump(m.rim, (-62, -46, -3), 13, hx("#757575"), seed=3, sz=0.35, sub=1, amp=0.2)
    for (x, y) in ((60, -50), (64, 30), (-60, 30), (30, -64)):
        for k in range(7):
            d = Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1)).normalized()
            K.crystal(m.glass("2196F3", 0.7), Vector((x, y, -1)), d, rnd.uniform(5, 12), rnd.uniform(1, 2))
        ball(m.glow("40C4FF"), (x, y, 2), 1.8, (1, 1, 1), sub=1)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1000 + i, base=hx("#00796B"), tip=hx("#A7FFEB"), glow="64FFDA", z=-1)
    motes(m, "A7FFEB", 50, 16, rmax=86, zmax=26, rad=(0.12, 0.3))
    m.bg = (0.55, 0.75, 0.95)
    return m


# ---------------------------------------------------------------- 10 Street ---
def building(m, x, y, w, d, h, col, rnd, window="FFE082"):
    box(m.rim, (x, y, h / 2 - 1), (w, d, h), lambda co: mix(shade(col, 0.75), col, clamp(co.z / h)))
    box(m.rim, (x, y, h - 0.4), (w + 1, d + 1, 1.4), shade(col, 0.6))
    face_y = y + d / 2 + 0.05 if y < 0 else y - d / 2 - 0.05
    face_x = x + w / 2 + 0.05 if x < 0 else x - w / 2 - 0.05
    nx = max(2, int(w / 5))
    nz = max(2, int(h / 6))
    for i in range(nx):
        for j in range(1, nz):
            lit = rnd.random() < 0.45
            px = x - w / 2 + (i + 0.5) * w / nx
            pz = j * h / nz
            if abs(y) > abs(x):
                target = m.glow(window) if lit else m.rim
                box(target, (px, face_y, pz), (w / nx * 0.55, 0.3, h / nz * 0.5), (1, 1, 1) if lit else hx("#263238"))
    if abs(x) > abs(y):
        ny = max(2, int(d / 5))
        for i in range(ny):
            for j in range(1, nz):
                lit = rnd.random() < 0.45
                py = y - d / 2 + (i + 0.5) * d / ny
                pz = j * h / nz
                target = m.glow(window) if lit else m.rim
                box(target, (face_x, py, pz), (0.3, d / ny * 0.55, h / nz * 0.5), (1, 1, 1) if lit else hx("#263238"))


def a10():
    m = ArenaMold("zone_10_street", 7001)
    floor_grid_fn(m, 60, lambda x, y: mix(hx("#2F3236"), hx("#4A4E54"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.12, 3, 10))))
    for y in (-22, 22):
        t = -44
        while t < 44:
            if not (abs(t) < 12 and abs(y) < 13):
                strip(m.tex, [(t, y), (t + 4, y)], 0.7, hx("#FFFFFF"), z=0.02)
            t += 8
    for x in (-44, 44):
        strip(m.tex, [(x * 0.97, -44), (x * 0.97, 44)], 0.5, hx("#FFD600"), z=0.02)
    for k in range(8):  # crosswalk in front of the entrance
        x = -14 + k * 4
        if abs(x) < 3:
            continue
        poly(m.tex, [(x - 1.2, 30, 0.02), (x + 1.2, 30, 0.02), (x + 1.2, 36, 0.02), (x - 1.2, 36, 0.02)], hx("#F5F5F5"))
    disc(m.tex, (30, -30), 3.2, hx("#5D6166"), z=0.02, seg=20)
    ring_flat(m.tex, (30, -30), 2.2, 2.6, z=0.025, seg=20, col=hx("#3A3D41"))
    common(m, 10, "FFD600", "FFEA00", hx("#FFD600"), hx("#2F3236"), hx("#FFFFFF"), hx("#E53935"))
    walls(m, 1.0, lambda side, k, z: hx("#BDBDBD"), skip=gate_skip, cap_col=hx("#E0E0E0"))
    outer_ground(m, lambda co: mix(hx("#9E9E9E"), hx("#C7C7C7"), clamp(0.5 + fbm(co * 0.08, 2))), d=92, top=0.6)
    rnd = random.Random(10)
    pal = [hx("#8D6E63"), hx("#5C6BC0"), hx("#26A69A"), hx("#EF5350"), hx("#FFCA28"), hx("#78909C"), hx("#AB47BC")]
    for k in range(7):  # city blocks all around
        x = -78 + k * 26
        building(m, x, -80, 24, 18, rnd.uniform(36, 70), pal[k % 7], rnd)
    for k in range(6):
        y = -52 + k * 26
        building(m, -80, y, 18, 24, rnd.uniform(30, 64), pal[(k + 3) % 7], rnd)
        building(m, 80, y, 18, 24, rnd.uniform(30, 64), pal[(k + 5) % 7], rnd)
    for (x, y) in ((-50, -50), (0, -52), (50, -50), (-52, 0), (52, 0), (-52, 30), (52, 34)):
        lamp(m, (x, y), 22, "FFF59D", pole=hx("#37474F"), r=1.4)
        tube(m.rim, [(x, y, 22), (x + (1 if x < 0 else -1) * 0, y, 22)], 0.2, hx("#37474F"), seg=4, cap=False)
    # traffic light, hydrant, cones, trash cans, a bus stop sign
    cyl(m.rim, (54, 52, 0.6), 0.7, 24, hx("#37474F"), seg=8)
    box(m.rim, (54, 52, 26), (3.4, 3.4, 9), hx("#212121"))
    for k, col in enumerate(("FF1744", "FFEA00", "00E676")):
        ball(m.glow(col), (54, 50.2, 29 - k * 2.8), 1.1, (1, 1, 1), sub=1, sy=0.4)
    lathe(m.rim, [(2.4, 0.6), (2.2, 2), (2, 8), (2.6, 8.5), (1.6, 10), (0.4, 10.6)], (-56, 50, 0), seg=14, col=hx("#E53935"))
    for sx in (-1, 1):
        cyl(m.rim, (-56 + sx * 2, 50, 6), 0.9, 1.4, hx("#C62828"), seg=8, axis=Vector((sx, 0, 0)))
    for (x, y) in ((-48, -48), (-44, -52), (46, 48), (48, -46)):
        cyl(m.rim, (x, y, 0.6), 2.4, 7, lambda t: hx("#FF6D00") if int(t * 5) % 2 == 0 else hx("#FFFFFF"), seg=12, r2=0.4)
    for (x, y) in ((-60, -20), (60, -20)):
        lathe(m.rim, [(3, 0.6), (3.4, 9), (3.8, 9.5), (0.1, 10)], (x, y, 0), seg=14, col=hx("#546E7A"))
    # the street sweeper rumbling by
    box(m.rim, (0, -62, 7), (26, 12, 12), lambda co: mix(hx("#F57F17"), hx("#FFD600"), clamp(co.z / 14)))
    box(m.rim, (-8, -62, 15), (10, 11, 6), hx("#FFD600"))
    box(m.glass("B3E5FC", 0.5), (-8, -56.3, 15), (9, 0.3, 4.4), (1, 1, 1))
    for sx in (-1, 1):
        cyl(m.rim, (sx * 8, -56, 3), 3, 1.6, hx("#212121"), seg=14, axis=Vector((0, 1, 0)))
        cyl(m.rim, (sx * 14, -55, 1.6), 2.6, 0.8, hx("#FFB300"), seg=12)
    ball(m.glow("FF9100"), (-8, -62, 18.6), 1.0, (1, 1, 1), sub=1)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1100 + i, base=hx("#827717"), tip=hx("#FFFF8D"), glow="FFEA00", z=0.6)
    motes(m, "FFF59D", 40, 17, rmax=78, zmax=40, rad=(0.12, 0.3))
    m.bg = (0.30, 0.38, 0.62)
    return m


# ------------------------------------------------------ 11 School Cafeteria ---
def tray(m, x, y, z, rz, rnd):
    box(m.rim, (x, y, z + 0.3), (8, 5.5, 0.6), hx("#FF7043"), rz=rz)
    R = Matrix.Rotation(rz, 3, "Z")
    off = lambda dx, dy: Vector((x, y, z)) + R @ Vector((dx, dy, 0))
    p = off(-2, 0)
    ball(m.rim, (p.x, p.y, p.z + 1.4), 1.3, hx("#E53935"), sub=1)
    p = off(2, 1)
    box(m.rim, (p.x, p.y, p.z + 1.6), (1.8, 1.8, 2.6), hx("#FAFAFA"), rz=rz)
    p = off(1.5, -1.4)
    poly(m.rim, [(p.x - 1.6, p.y - 1, p.z + 0.65), (p.x + 1.6, p.y - 1, p.z + 0.65), (p.x, p.y + 1.6, p.z + 0.65)], hx("#FFCA28"))


def a11():
    m = ArenaMold("zone_11_school_cafeteria", 7101)
    floor_tiles(m, 14, lambda i, j, x, y: hx("#FFF3E0") if (i + j) % 2 else hx("#E57373"), hx("#A1887F"), inset=0.1)
    rnd = random.Random(11)
    scatter_floor(m, rnd, 18, 1.5, 3.5, lambda co: mix(hx("#FFFFFF"), hx("#FFE0D6"), clamp(0.5 + fbm(co * 0.5, 2))), keep_clear, z=0.022, wob=0.6, seg=16)
    for _ in range(14):  # spilled peas and a ketchup splat or two
        x, y = rnd.uniform(-42, 42), rnd.uniform(-42, 42)
        if not keep_clear(x, y):
            disc(m.tex, (x, y), 0.6, hx("#7CB342"), z=0.03, seg=8)
    disc(m.tex, (-26, -30), 3, hx("#D32F2F"), z=0.025, seg=18, wob=0.5, seed=4)
    common(m, 11, "FF8A65", "FFCCBC", hx("#1565C0"), hx("#42A5F5"), hx("#1565C0"), hx("#42A5F5"))
    walls(m, 2.0, lambda side, k, z: hx("#1565C0") if k % 2 else hx("#42A5F5"), skip=gate_skip, cap_col=hx("#0D47A1"))
    backdrop(m, lambda side, k, co: (hx("#1E88E5") if co.z < 12 else hx("#FFF8E1")) if side >= 0 else hx("#BCAAA4"), h=44)
    for side_c in (((0, -79, 28), (1, 0)), ((-79, 0, 28), (0, 1)), ((79, 0, 28), (0, 1))):
        (cx, cy, cz), (ux, uy) = side_c
        for k in range(-2, 3):
            px, py = cx + ux * k * 28, cy + uy * k * 28
            box(m.rim, (px, py, cz), (18 if ux else 1.2, 1.2 if ux else 18, 16), hx("#FFFFFF"))
            box(m.glow("BBDEFB"), (px + (0 if ux else (0.5 if cx < 0 else -0.5)), py + (0.5 if ux else 0), cz), (16 if ux else 0.4, 0.4 if ux else 16, 14), (1, 1, 1))
    # serving counter with a glass sneeze guard and giant food pans
    box(m.rim, (0, -66, 6), (100, 12, 12), lambda co: mix(hx("#B0BEC5"), hx("#ECEFF1"), clamp(co.z / 12)))
    box(m.glass("E1F5FE", 0.35), (0, -62, 17), (100, 0.4, 8), (1, 1, 1), rx=0.3)
    for k, col in enumerate((hx("#FFCA28"), hx("#8D6E63"), hx("#7CB342"), hx("#FF7043"), hx("#FFF59D"), hx("#D32F2F"))):
        x = -40 + k * 16
        box(m.rim, (x, -66, 12.2), (13, 9, 0.8), hx("#90A4AE"))
        lump(m.rim, (x, -66, 12.4), 4.6, col, seed=k, sx=1.3, sy=0.9, sz=0.35, sub=1, amp=0.3, freq=2.5, seat=False)
    for (x, y, rz) in ((-62, -10, 1.57), (62, -10, 1.57), (-62, 30, 1.57), (62, 30, 1.57)):
        box(m.rim, (x, y, 7), (10, 34, 1.4), hx("#8D6E63"))
        for sx in (-1, 1):
            box(m.rim, (x + sx * 8, y, 3.5), (3.5, 34, 1.0), hx("#1565C0"))
            box(m.rim, (x + sx * 4, y, 3.4), (0.8, 30, 6.8), hx("#78909C"))
        for k in range(3):
            tray(m, x + rnd.uniform(-2, 2), y - 10 + k * 10, 7.7, rnd.uniform(-0.3, 0.3), rnd)
    # giant pudding cup and milk cartons
    lathe(m.glass("FFFFFF", 0.4), [(5, 0), (7, 12), (7.4, 12.4)], (60, 60, 0), seg=20, col=(1, 1, 1))
    lathe(m.rim, [(0.1, 0.1), (4.8, 0.2), (6.4, 9), (0.1, 9.1)], (60, 60, 0), seg=20, col=lambda z, a: hx("#6D4C41") if z < 5 else hx("#A1887F"))
    lump(m.rim, (60, 60, 9), 4.5, hx("#FFFFFF"), seed=3, sz=0.6, seat=False)
    ball(m.rim, (60, 60, 12.5), 1.4, hx("#D32F2F"), sub=1)
    carton(m, -62, 58, 8, hx("#FAFAFA"), hx("#E53935"), hx("#E53935"))
    carton(m, -50, 62, 6, hx("#FFF3E0"), hx("#8D6E63"), hx("#8D6E63"))
    bubbles(m, "FFFFFF", 0.45, 30, 111, (0, -50), 40, zr=(2, 26), rr=(1.0, 3.2))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1200 + i, base=hx("#BF6A3A"), tip=hx("#FFCCBC"), glow="FF8A65")
    motes(m, "FFE0D6", 40, 18, rmax=78, zmax=40, rad=(0.12, 0.3))
    return m


# ---------------------------------------------------------- 12 Supermarket ---
def shelf_run(m, x, y, L, h, along, rnd, n_levels=4):
    w = 7.0
    sz = (L, w, h) if along == "x" else (w, L, h)
    box(m.rim, (x, y, h / 2), sz, hx("#ECEFF1"))
    for lv in range(n_levels):
        z = 1.5 + lv * (h - 2) / n_levels
        n = int(L / 3.2)
        for k in range(n):
            t = -L / 2 + (k + 0.5) * L / n
            ph = rnd.uniform(2.4, (h - 2) / n_levels - 0.6)
            col = rnd.choice((hx("#E53935"), hx("#FDD835"), hx("#43A047"), hx("#1E88E5"), hx("#8E24AA"), hx("#FB8C00"), hx("#00ACC1"), hx("#F06292")))
            for f in (-1, 1):
                if along == "x":
                    box(m.rim, (x + t, y + f * (w / 2 + 0.7), z + ph / 2), (L / n * 0.8, 1.4, ph), col)
                else:
                    box(m.rim, (x + f * (w / 2 + 0.7), y + t, z + ph / 2), (1.4, L / n * 0.8, ph), col)


def cart(m, x, y, s, rz):
    R = Matrix.Rotation(rz, 3, "Z")
    o = Vector((x, y, 0))
    P = lambda a, b, c: o + R @ Vector((a * s, b * s, c * s))
    for zz in (0.55, 1.05):
        pts = [P(-0.7, -0.45, zz), P(0.7, -0.45, zz), P(0.8, 0.45, zz + 0.1), P(-0.7, 0.45, zz), P(-0.7, -0.45, zz)]
        tube(m.rim, pts, 0.06 * s, hx("#B0BEC5"), seg=4, cap=False)
    for (a, b) in ((-0.7, -0.45), (0.7, -0.45), (0.8, 0.45), (-0.7, 0.45)):
        tube(m.rim, [P(a, b, 0.2), P(a, b, 1.05)], 0.05 * s, hx("#90A4AE"), seg=4)
        ball(m.rim, P(a, b, 0.1), 0.12 * s, hx("#212121"), sub=0)
    tube(m.rim, [P(-0.7, -0.5, 1.05), P(-0.95, -0.5, 1.35), P(-0.95, 0.5, 1.35), P(-0.7, 0.5, 1.05)], 0.07 * s, hx("#E53935"), seg=5)
    for k in range(5):
        ball(m.rim, P(-0.3 + 0.15 * k, 0.05 * (k % 2), 1.0), 0.22 * s, (hx("#FF7043"), hx("#FFEB3B"), hx("#8BC34A"), hx("#E53935"), hx("#AB47BC"))[k], sub=1)


def a12():
    m = ArenaMold("zone_12_supermarket", 7201)
    floor_tiles(m, 10, lambda i, j, x, y: mix(hx("#F7F7F9"), hx("#E6E8EE"), (i + j) % 2), hx("#B8BCC6"), inset=0.06)
    for x in (-28, 28):
        strip(m.tex, [(x, -44), (x, 44)], 2.0, hx("#FF4081"), z=0.02)
    rnd = random.Random(12)
    common(m, 12, "FF4081", "FF80AB", hx("#FF4081"), hx("#ECEFF1"), hx("#ECEFF1"), hx("#FF4081"))
    walls(m, 1.6, lambda side, k, z: hx("#FF4081") if k % 2 else hx("#FFFFFF"), skip=gate_skip, cap_col=hx("#C2185B"))
    backdrop(m, lambda side, k, co: mix(hx("#E8EAF6"), hx("#FFFFFF"), clamp(co.z / 40)) if side >= 0 else hx("#DADDE6"), h=44)
    outer_ground(m, lambda co: hx("#ECEEF3"), d=82, top=0.0)
    # aisles of giant shelves stuffed with products
    for k, x in enumerate((-60, -30, 30, 60)):
        shelf_run(m, x, -66, 22, 20, "x", rnd)
    for sx in (-1, 1):
        shelf_run(m, sx * 64, -10, 30, 22, "y", rnd)
        shelf_run(m, sx * 64, 32, 24, 18, "y", rnd)
    # glowing fridges along the back wall, fruit pyramids, shopping carts
    for k in range(6):
        x = -60 + k * 24
        box(m.rim, (x, -78, 14), (20, 6, 28), hx("#CFD8DC"))
        box(m.glass("B3E5FC", 0.35), (x, -74.8, 14), (18, 0.4, 24), (1, 1, 1))
        box(m.glow("E1F5FE"), (x, -77, 26.5), (18, 2, 0.6), (1, 1, 1))
        for lv in range(4):
            for q in range(4):
                box(m.rim, (x - 6 + q * 4, -76.5, 4 + lv * 6), (2.6, 2.6, 4), (hx("#FFFFFF"), hx("#FFEB3B"), hx("#F48FB1"), hx("#81D4FA"))[(q + lv + k) % 4])
    for (x, y, col) in ((-30, -50, hx("#E53935")), (30, -50, hx("#FB8C00")), (0, -56, hx("#FDD835"))):
        box(m.rim, (x, y, 2), (14, 10, 4), hx("#8D6E63"))
        for lv in range(4):
            for i in range(4 - lv):
                for j in range(3 - min(lv, 2)):
                    ball(m.rim, (x - 4.5 + i * 3 + lv * 1.5, y - 3 + j * 3 + lv * 1.0, 5.5 + lv * 2.4), 1.5, shade(col, 0.9 + 0.05 * ((i + j) % 3)), sub=1)
    cart(m, -60, 56, 10, 0.4)
    cart(m, 60, 58, 10, -0.6)
    # UV lamps sweeping light beams from the ceiling rig
    for k, (x, y) in enumerate(((-50, -60), (0, -66), (50, -60), (-50, 60), (50, 60))):
        if y < 0:
            box(m.rim, (x, (y - 80) / 2, 43), (2.4, abs(y + 80), 1.6), hx("#37474F"))
        else:
            cyl(m.rim, (x, y, -0.2), 0.9, 40.5, hx("#37474F"), seg=8)
        cyl(m.rim, (x, y, 40), 2.6, 4, hx("#263238"), seg=12)
        ball(m.glow("E040FB"), (x, y, 39.6), 2.0, (1, 1, 1), sub=1, sz=0.5)
        d = Vector((0.25 * (1 if x < 0 else -1), 0.2 * (1 if y < 0 else -1), -1)).normalized()
        tube(m.glass("E040FB", 0.16), [Vector((x, y, 39)), Vector((x, y, 39)) + d * 36], [1.8, 6], (1, 1, 1), seg=10, cap=False)
    for k, x in enumerate((-40, 0, 40)):  # aisle signs on the back wall
        box(m.rim, (x, -78, 36), (16, 1.0, 5), hx("#FF4081"))
        box(m.glow("FFFFFF"), (x, -77.4, 36), (13, 0.2, 2.6), (1, 1, 1))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1300 + i, base=hx("#AD1457"), tip=hx("#FFC1E3"), glow="FF80AB")
    motes(m, "FFC1E3", 40, 19, rmax=78, zmax=40, rad=(0.12, 0.3))
    return m


ASSETS_C = [("zone_06_attic", a06), ("zone_07_garage", a07), ("zone_08_garden", a08), ("zone_09_backyard_pond", a09),
            ("zone_10_street", a10), ("zone_11_school_cafeteria", a11), ("zone_12_supermarket", a12)]
