# arenas_w2_d.py - World 2 (Planet Sterilia) zone arenas 36-40: Antiseptic Abyss, Plasma Fields,
# Laser Maze, Sterile Citadel and the boss lair, the Queen Cleanser's Throne. Same layout and
# in-game fit rules as arenas_w2_c.py (Rim = in-slot side props in anchored groups, Backdrop =
# far diorama). Zone 40 closes the world like World 1's zone 20: a full ledge, no extras.

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_hex, floor_grid_fn, noise_col)
from arenas_a import keep_clear
from arenas_w2_c import (W2Arena, far, markings, anchor, sides, closing, far_ground, far_spots, far_motes,
                         corner_mold, margin, scatter, zgrad, bolt, SIDE_IN, SIDE_OUT, SIDE_Y)


# ------------------------------------------------------- 36 Antiseptic Abyss ---
BLUE36 = "4587F7"
BIO36 = "5CFFE4"


def trench(m, sx, y0, y1, seed):
    """Side strip that drops into a glowing trench: a lip at floor level, then a deep
    blue chasm with a glowing antiseptic fissure along its bottom (that part is under
    the floor, so the game always keeps it)."""
    lip = 52.0
    box(m.rim, (sx * (SIDE_IN + lip) / 2, (y0 + y1) / 2, -0.52), (lip - SIDE_IN, y1 - y0, 1.0), hx("#3FB6D9"))
    x0, x1 = sx * lip, sx * SIDE_OUT
    box(m.rim, ((x0 + x1) / 2, (y0 + y1) / 2, -14.5), (abs(x1 - x0), y1 - y0, 1.0), hx("#23307F"))
    rnd = random.Random(seed)
    for k in range(8):  # jagged trench walls stepping down
        y = y0 + (k + 0.5) * (y1 - y0) / 8
        lump(m.rim, (sx * (lip + 2.5), y, -14), rnd.uniform(4.5, 6.5), zgrad(hx("#2B3A9E"), hx("#48C6E8"), -14, 0), seed=seed + k, sx=0.6, sz=2.4, sub=1, amp=0.25)
        lump(m.rim, (sx * (SIDE_OUT - 7), y, -14), rnd.uniform(4.5, 6.5), zgrad(hx("#2B3A9E"), hx("#48C6E8"), -14, 0), seed=seed + 20 + k, sx=0.6, sz=2.4, sub=1, amp=0.25)
    xs = sx * 79
    pts = [(xs + rnd.uniform(-5, 5), y0 + 1 + (y1 - y0 - 2) * t / 10) for t in range(11)]
    strip(m.glow(BLUE36), pts, 1.6, (1, 1, 1), z=0)
    for p in pts:
        box(m.glow(BLUE36), (p[0], p[1], -13.7), (1.6, 1.6, 0.4), (1, 1, 1))


def kelp(m, x, y, z0, h, seed, col=hx("#2FD6A0")):
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6.28)
    pts = [Vector((x + 2.2 * math.sin(ph + t * 2.4), y + 1.6 * math.cos(ph + t * 1.9), z0 + h * t)) for t in [k / 9 for k in range(10)]]
    tube(m.rim, pts, [1.3 - 0.09 * k for k in range(10)], lambda t: mix(hshade_teal(col), hx("#9CFFE0"), t), seg=7)
    for k in range(2, 10, 2):  # leaves
        p = pts[k]
        a = rnd.uniform(0, 6.28)
        tip = p + Vector((math.cos(a) * 4, math.sin(a) * 4, 2.5))
        tube(m.rim, [p, p.lerp(tip, 0.5) + Vector((0, 0, 0.8)), tip], [0.35, 1.0, 0.15], hx("#45E8B0"), seg=5)
    for k in (3, 5, 7, 9):  # bioluminescent bulbs
        ball(m.glow(BIO36), pts[k] + Vector((0.9, 0, 0)), 0.75, (1, 1, 1), sub=1)


def hshade_teal(c):
    return (c[0] * 0.55, c[1] * 0.6, min(1, c[2] * 0.95 + 0.15))


def coral(m, x, y, z, s, col, seed):
    rnd = random.Random(seed)
    for k in range(6):
        a = rnd.uniform(0, 6.28)
        lean = Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1)).normalized()
        L = s * rnd.uniform(0.7, 1.2)
        base = Vector((x, y, z))
        tube(m.rim, [base, base + lean * L * 0.5, base + lean * L + Vector((math.cos(a) * 1.2, math.sin(a) * 1.2, 0))], [s * 0.14, s * 0.11, s * 0.07], col, seg=6)
        ball(m.rim, base + lean * L + Vector((math.cos(a) * 1.2, math.sin(a) * 1.2, 0)), s * 0.12, shade(col, 1.25), sub=0)


def eel(m, sx, y, seed):
    """A giant antiseptic eel arching up out of the trench, glowing spots, gaping jaw."""
    pts = []
    for k in range(14):
        t = k / 13
        pts.append(Vector((sx * (70 + 18 * t + 3 * math.sin(t * 7)), y + 8 * math.sin(t * 3.2), -12 + 50 * math.sin(t * math.pi * 0.85))))
    radii = [2.6 + 0.9 * math.sin(math.pi * k / 13) for k in range(14)]
    tube(m.rim, pts, radii, lambda t: mix(hx("#3D4FD6"), hx("#7FA8FF"), 0.5 + 0.5 * math.sin(t * 20)), seg=10)
    for k in range(2, 13, 2):
        p, q = pts[k], pts[k + 1]
        side = (q - p).cross(Vector((0, 0, 1))).normalized()
        ball(m.glow(BIO36), p + side * radii[k] * 0.9, 0.55, (1, 1, 1), sub=0)
        ball(m.glow(BIO36), p - side * radii[k] * 0.9, 0.55, (1, 1, 1), sub=0)
    head = pts[0]
    d = (pts[0] - pts[1]).normalized()
    cyl(m.rim, head, 3.0, 5.5, hx("#3D4FD6"), seg=10, r2=1.6, axis=d)
    jaw = Vector((d.x, d.y, d.z - 0.7)).normalized()
    cyl(m.rim, head, 2.4, 5.0, hx("#5D6EF0"), seg=8, r2=1.0, axis=jaw)
    for sgn in (-1, 1):
        side = d.cross(Vector((0, 0, 1))).normalized() * sgn
        ball(m.glow("FFE45C"), head + d * 2.4 + side * 2.0 + Vector((0, 0, 1.4)), 0.7, (1, 1, 1), sub=1)
    tube(m.rim, [pts[6] + Vector((0, 0, radii[6])), pts[9] + Vector((0, 0, radii[9] + 2.5)), pts[12] + Vector((0, 0, radii[12]))], [0.3, 1.4, 0.3], hx("#FF6FB5"), seg=5)


def bottle_wreck(m, x, y, seed):
    """A sunken, tipped-over giant antiseptic bottle, half buried, bubbles leaking."""
    bm = K.new_bm()
    lathe(bm, [(0.1, 0), (8, 0.3), (9, 3), (9, 24), (7.5, 28), (4, 31), (4, 35)], (0, 0, 0), seg=22, col=lambda z, a: hx("#FFFFFF") if 10 < z < 18 else mix(hx("#4FA3FF"), hx("#8FD0FF"), 0.5 + 0.5 * math.sin(a * 3)))
    cyl(bm, (0, 0, 35), 4.6, 5, hx("#FF5FA8"), seg=16)
    M = Matrix.Translation((x, y, 5)) @ Matrix.Rotation(1.25, 4, "Y") @ Matrix.Rotation(0.3, 4, "Z")
    for v in bm.verts:
        v.co = M @ v.co
    K.merge_into(m.rim, bm)
    bm.free()
    rnd = random.Random(seed)
    for k in range(7):
        ball(m.glass("BFEFFF", 0.4), (x + rnd.uniform(-4, 4), y + rnd.uniform(-4, 4), 10 + k * 4.5), 0.6 + 0.25 * k, (1, 1, 1), sub=1)


def w36():
    m = W2Arena("zone_36_antiseptic_abyss", 36001)
    sand = lambda x, y: mix(hx("#4FC3DC"), hx("#7FDDE8"), clamp(0.5 + 0.5 * math.sin(x * 0.35 + 2.0 * fbm(Vector((x, y, 0)) * 0.05, 2, 36)) * 0.6 + 0.4 * fbm(Vector((x, y, 0)) * 0.1, 2, 37)))
    floor_grid_fn(m, 48, sand)
    rnd = random.Random(36)
    for x, y in scatter(rnd, 22, margin):  # shells and pebbles
        disc(m.tex, (x, y), rnd.uniform(0.5, 1.2), rnd.choice((hx("#FFB3D9"), hx("#FFFFFF"), hx("#B8A8F5"))), z=0.02, seg=8, wob=0.3, seed=rnd.randint(0, 999))
    for x, y in scatter(rnd, 10, margin):  # glowing plankton specks (energy, tiny)
        disc(m.glow(BIO36), (x, y), 0.3, (1, 1, 1), z=0.03, seg=6)
    markings(m, 36, BLUE36, "8FD0FF", hx("#3D4FD6"), hx("#8FE6F2"))
    groups_l = [
        lambda: (trench(m, 1, -SIDE_Y, 0, 3601), [kelp(m, 60 + 30 * (k % 2), -46 + k * 9, -14, 40 + 3 * k, 3610 + k) for k in range(5)],
                 coral(m, 49, -30, -0.5, 7, hx("#FF6FB5"), 3615)),
        lambda: (trench(m, 1, 0, SIDE_Y, 3602), eel(m, 1, 26, 3620), coral(m, 49, 40, -0.5, 6, hx("#FFB347"), 3621),
                 kelp(m, 92, 46, -14, 44, 3622), kelp(m, 64, 6, -14, 48, 3623)),
    ]
    groups_r = [
        lambda: (trench(m, -1, -SIDE_Y, 0, 3603), bottle_wreck(m, -78, -26, 3630), coral(m, -49, -36, -0.5, 6, hx("#FFB347"), 3631),
                 kelp(m, -62, -6, -14, 46, 3632), kelp(m, -94, -46, -14, 42, 3633)),
        lambda: (trench(m, -1, 0, SIDE_Y, 3604), [kelp(m, -60 - 30 * (k % 2), 6 + k * 9, -14, 52 - 3 * k, 3640 + k) for k in range(5)],
                 coral(m, -49, 30, -0.5, 7, hx("#FF6FB5"), 3645)),
    ]
    for gl, gr in zip(groups_l, groups_r):  # trench() opens each group as its anchor
        gl()
        gr()
    for x, y in ((-40, -36), (40, 30), (38, -40), (-38, 34)):  # rising bubbles at the arena edge
        for k in range(3):
            ball(m.glass("BFEFFF", 0.4), (x + 0.4 * k, y, 0.8 + k * 1.6), 0.45 + 0.2 * k, (1, 1, 1), sub=1)
    corner_mold(m, hx("#2E3FC4"), hx("#B6FFF0"), "7AFFE8", 3650)
    closing(m, 36, 2.0, lambda side, k, z: hx("#5D6EF0") if k % 2 else hx("#3FB6D9"), hx("#9CFFE0"), hx("#5D6EF0"), hx("#8FE6F2"), BLUE36, "8FD0FF")
    with far(m):
        far_ground(m, noise_col(hx("#2B3A9E"), hx("#3D63C9"), 0.04, 38), top=-14.3)
        for x, y in far_spots(rnd, 18, 62, 98):
            lump(m.rim, (x, y, -14), rnd.uniform(8, 15), zgrad(hx("#2B3A9E"), hx("#5BD0E8"), -14, 18), seed=rnd.randint(0, 999), sx=rnd.uniform(0.7, 1.3), sz=1.8, sub=1, amp=0.3)
        for i, (x, y) in enumerate(far_spots(rnd, 16, 60, 96)):
            kelp(m, x, y, -14, rnd.uniform(36, 60), 3660 + i)
        for k in range(30):
            ball(m.glass("BFEFFF", 0.4), (rnd.uniform(-90, 90), rnd.uniform(-96, -62), rnd.uniform(4, 50)), rnd.uniform(0.6, 1.8), (1, 1, 1), sub=1)
    far_motes(m, "8FFFF0", 60, 3670)
    m.bg = (0.12, 0.30, 0.62)
    return m


# ---------------------------------------------------------- 37 Plasma Fields ---
VIOLET37 = "9645F7"
PLASMA37 = "FF5CE1"


def plasma_coil(m, x, y, h, seed):
    """Tesla tower: stepped plinth, column wound with coils, big toroid, crackling sphere."""
    lathe(m.rim, [(6, -0.5), (6, 1.5), (4.5, 2.2), (4.5, 4.0), (2.2, 4.6)], (x, y, 0), seg=16, col=hx("#5A3FD0"))
    cyl(m.rim, (x, y, 4), 1.8, h - 8, lambda t: mix(hx("#7C5CFF"), hx("#C9B0FF"), t), seg=12)
    n = 8
    for k in range(n):
        z = 7 + k * (h - 16) / n
        K.ring_tube(m.rim, Vector((x, y, z)), (0, 0, 1), 2.7 - k * 0.08, 0.55, seg=20, tseg=6, color=hx("#FF8FE8") if k % 2 else hx("#4E2FB8"))
    K.ring_tube(m.rim, Vector((x, y, h - 4)), (0, 0, 1), 5.6, 1.6, seg=28, tseg=8, color=hx("#E9DDFF"))
    ball(m.glow(VIOLET37), (x, y, h + 0.6), 2.6, (1, 1, 1), sub=1)
    for k in range(4):
        a = k * math.pi / 2 + seed
        bolt(m, (x, y, h + 0.6), (x + math.cos(a) * 9, y + math.sin(a) * 9, h - 3 + (k % 2) * 4), PLASMA37, seed + k, n=4, jag=1.4, r=0.22)


def floating_orb(m, x, y, z, r, seed):
    """Plasma orb hovering above a crystal pedestal, joined by a faint beam, with orbit rings."""
    lathe(m.rim, [(3.6, -0.5), (3.6, 1.2), (2.4, 2.0), (1.6, 6.0), (2.6, 7.0), (2.6, 7.6)], (x, y, 0), seg=10, col=lambda zz, a: mix(hx("#5A3FD0"), hx("#B49CFF"), clamp(zz / 8)))
    ring_flat(m.glow(VIOLET37), (x, y), 1.6, 2.4, z=7.7, seg=16)
    cyl(m.glass("D9B8FF", 0.3), (x, y, 7.6), 0.9, z - r - 7.6, (1, 1, 1), seg=8)
    ball(m.glass("C9A0FF", 0.45), (x, y, z), r, (1, 1, 1), sub=2)
    ball(m.glow(PLASMA37), (x, y, z), r * 0.45, (1, 1, 1), sub=1)
    for k, (tilt, rr) in enumerate(((0.4, 1.5), (-0.7, 1.8))):
        K.ring_tube(m.glow(VIOLET37), Vector((x, y, z)), Vector((math.sin(tilt), math.cos(tilt) * 0.3, math.cos(tilt))).normalized(), r * rr, 0.22, seg=36, tseg=4, color=(1, 1, 1))


def w37():
    m = W2Arena("zone_37_plasma_fields", 37001)
    hexes = [hx("#C9A8FF"), hx("#BC98FF"), hx("#D6BCFF"), hx("#C4A2FF")]
    floor_hex(m, 3.6, lambda q, s, x, y: hexes[(q * 5 + s * 3) % 4], hx("#8E63F0"), inset=0.18)
    rnd = random.Random(37)
    for x, y in scatter(rnd, 16, margin):  # crystal grass tufts with plasma sparks
        for k in range(3):
            d = Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 1)).normalized()
            K.crystal(m.rim, Vector((x + rnd.uniform(-0.6, 0.6), y + rnd.uniform(-0.6, 0.6), 0)), d, rnd.uniform(0.8, 1.6), 0.25, color=hx("#E2CCFF"))
    markings(m, 37, VIOLET37, "D8B0FF", hx("#6C3FE0"), hx("#E9DDFF"))
    ground = noise_col(hx("#6C4FE0"), hx("#8A6CF0"), 0.05, 38)
    sides(m, ground, [
        lambda: (plasma_coil(m, 66, -30, 46, 1), floating_orb(m, 92, -10, 26, 4.5, 2)),
        lambda: (floating_orb(m, 62, 30, 30, 5, 3), plasma_coil(m, 88, 24, 50, 4)),
    ], [
        lambda: (floating_orb(m, -62, -30, 30, 5, 5), plasma_coil(m, -88, -24, 50, 6)),
        lambda: (plasma_coil(m, -66, 30, 46, 7), floating_orb(m, -92, 10, 26, 4.5, 8)),
    ])
    corner_mold(m, hx("#7A1FD6"), hx("#FFD0F5"), "FF8CEB", 3720)
    closing(m, 37, 2.0, lambda side, k, z: hx("#E9DDFF") if k % 2 else hx("#9C7CFF"), hx("#FF8FE8"), hx("#E9DDFF"), hx("#9C7CFF"), VIOLET37, "D8B0FF")
    with far(m):
        far_ground(m, noise_col(hx("#5E43D6"), hx("#7C5CF0"), 0.04, 39))
        for x, y in far_spots(rnd, 14, 64, 98):
            for k in range(5):
                d = Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1)).normalized()
                K.crystal(m.rim, Vector((x + rnd.uniform(-4, 4), y + rnd.uniform(-4, 4), -0.5)), d, rnd.uniform(8, 20), rnd.uniform(1.6, 3.2), color=mix(hx("#B49CFF"), hx("#FF9CEB"), rnd.random()))
        for i, (x, y) in enumerate(far_spots(rnd, 6, 66, 96)):
            plasma_coil(m, x, y, rnd.uniform(40, 60), 3740 + i)
        for k in range(7):
            ball(m.glow(PLASMA37), (rnd.uniform(-90, 90), rnd.uniform(-96, -66), rnd.uniform(30, 60)), rnd.uniform(1.5, 3), (1, 1, 1), sub=1)
    far_motes(m, "FFB8F2", 60, 3730)
    m.bg = (0.42, 0.30, 0.78)
    return m


# ------------------------------------------------------------- 38 Laser Maze ---
MAGENTA38 = "F745C7"
CYAN38 = "45E8F7"


def laser_gate(m, x, y0, y1, h, beams=5):
    """Two pylons facing the arena with laser beams strung between them."""
    for yy in (y0, y1):
        box(m.rim, (x, yy, h / 2 - 0.5), (3.2, 3.2, h + 1), lambda co: mix(hx("#3E2FB8"), hx("#8C7CFF"), clamp(co.z / h)))
        box(m.rim, (x, yy, h + 1.0), (4.2, 4.2, 1.2), hx("#F2F0FF"))
        ball(m.glow(MAGENTA38), (x, yy, h + 2.4), 1.1, (1, 1, 1), sub=1)
    for k in range(beams):
        z = 4 + k * (h - 6) / max(1, beams - 1)
        box(m.glow(MAGENTA38), (x, (y0 + y1) / 2, z), (0.35, abs(y1 - y0) - 3.2, 0.35), (1, 1, 1))
        for yy in (y0, y1):
            box(m.rim, (x, yy, z), (3.6, 3.6, 0.8), hx("#FFFFFF"))


def prism_tower(m, x, y, h, r, seed):
    """Tall glass triangular prism on a white base, glowing core, rainbow fan of beams."""
    cyl(m.rim, (x, y, -0.5), r * 1.4, 3.0, hx("#F2F0FF"), seg=3, smooth=False)
    cyl(m.glass("B8F4FF", 0.4), (x, y, 2.5), r, h, (1, 1, 1), seg=3, r2=r * 0.15, smooth=False)
    cyl(m.glow(CYAN38), (x, y, 2.5), r * 0.25, h * 0.8, (1, 1, 1), seg=3, r2=0.1, smooth=False)
    for k in range(3):  # white edge frames
        a = 2 * math.pi * k / 3
        p0 = Vector((x + math.cos(a) * r, y + math.sin(a) * r, 2.5))
        p1 = Vector((x + math.cos(a) * r * 0.15, y + math.sin(a) * r * 0.15, 2.5 + h))
        tube(m.rim, [p0, p1], 0.45, hx("#FFFFFF"), seg=5)
    face = -1 if x > 0 else 1
    for k, c in enumerate(("FF5C7A", "FFB35C", "F7F25C", "5CF78C", CYAN38, MAGENTA38)):
        a = (k - 2.5) * 0.12
        d = Vector((face * math.cos(a), math.sin(a), -0.35)).normalized()
        o = Vector((x, y, h * 0.55))
        L = (abs(x) - 47) / abs(d.x)
        box(m.glow(c), o + d * L / 2, (L, 0.3, 0.3), (1, 1, 1), rz=math.atan2(d.y, d.x), ry=-math.asin(d.z))


def maze(m, sx, y0, y1, seed):
    """Low maze walls on the side strip, cyan-capped."""
    rnd = random.Random(seed)
    cell = 8.0
    for i in range(7):
        for j in range(int((y1 - y0) / cell)):
            x = sx * (54 + i * cell)
            y = y0 + (j + 0.5) * cell
            if rnd.random() < 0.55:
                horiz = rnd.random() < 0.5
                sz = (cell + 1, 1.4, 6) if horiz else (1.4, cell + 1, 6)
                box(m.rim, (x, y, 2.5), sz, lambda co: mix(hx("#5A4FE0"), hx("#B9B0FF"), clamp(co.z / 6)))
                box(m.rim, (x, y, 5.7), (sz[0] + 0.2, sz[1] + 0.2, 0.6), hx("#9FF6FF"))


def w38():
    m = W2Arena("zone_38_laser_maze", 38001)
    floor_tiles(m, 15, lambda i, j, x, y: mix(hx("#8C80F2"), hx("#A296FF"), (i + j) % 2), hx("#F2F0FF"), inset=0.1, var=0.04)
    for t in (-37.5, 37.5):  # thin laser lines in the margin only
        strip(m.glow(MAGENTA38), [(t, -42), (t, 42)], 0.18, (1, 1, 1), z=0.025)
        strip(m.glow(CYAN38), [(-42, t), (42, t)], 0.18, (1, 1, 1), z=0.025)
    markings(m, 38, MAGENTA38, "FFB0EC", hx("#5A4FE0"), hx("#F2F0FF"), outline=CYAN38)
    ground = noise_col(hx("#4E3FC9"), hx("#6455DD"), 0.05, 39)
    sides(m, ground, [
        lambda: (maze(m, 1, -SIDE_Y, 0, 1), prism_tower(m, 86, -30, 48, 7, 2)),
        lambda: (laser_gate(m, 58, 8, 44, 38), prism_tower(m, 90, 34, 40, 6, 3)),
    ], [
        lambda: (laser_gate(m, -58, -8, -44, 38), prism_tower(m, -90, -34, 40, 6, 4)),
        lambda: (maze(m, -1, 0, SIDE_Y, 5), prism_tower(m, -86, 30, 48, 7, 6)),
    ])
    corner_mold(m, hx("#C2189C"), hx("#FFD0F5"), "FF8CEB", 3820)
    closing(m, 38, 2.0, lambda side, k, z: hx("#F2F0FF") if k % 2 else hx("#6C5CF0"), hx("#9FF6FF"), hx("#F2F0FF"), hx("#6C5CF0"), MAGENTA38, "FFB0EC")
    rnd = random.Random(38)
    with far(m):
        far_ground(m, noise_col(hx("#4434B8"), hx("#5848D0"), 0.04, 40))
        for i, (x, y) in enumerate(far_spots(rnd, 12, 62, 98)):
            prism_tower(m, x, y, rnd.uniform(36, 64), rnd.uniform(5, 9), 3840 + i)
        for k in range(6):
            x = -90 + k * 36
            laser_gate(m, x, -70, -96, rnd.uniform(30, 44), beams=4)
    far_motes(m, "FFB0EC", 50, 3830)
    far_motes(m, "B0F8FF", 40, 3831)
    m.bg = (0.30, 0.24, 0.66)
    return m


# --------------------------------------------------------- 39 Sterile Citadel ---
RED39 = "F75645"
STONE = lambda co: mix(hx("#C9CCF2"), hx("#F7F8FF"), clamp(0.35 + co.z / 40 + 0.1 * fbm(co * 0.15, 2)))
STONE_T = lambda t: mix(hx("#C9CCF2"), hx("#F7F8FF"), clamp(0.3 + 0.7 * t))


def tower(m, x, y, r, h, roof=hx("#F75645"), seed=0):
    cyl(m.rim, (x, y, -0.5), r, h + 0.5, STONE_T, seg=16)
    cyl(m.rim, (x, y, h), r * 1.18, 2.4, hx("#F2F4FF"), seg=16)
    for k in range(8):  # crenels
        a = 2 * math.pi * k / 8
        box(m.rim, (x + math.cos(a) * r * 1.05, y + math.sin(a) * r * 1.05, h + 3.2), (2.0, 2.0, 1.8), hx("#F7F8FF"), rz=a)
    cyl(m.rim, (x, y, h + 2.4), r * 1.0, r * 2.2, lambda t: mix(hshade_red(roof), roof, t), seg=16, r2=0.2)
    cyl(m.rim, (x, y, h + 2.4 + r * 2.2), 0.25, 4, hx("#FFC94A"), seg=6)
    box(m.rim, (x + 1.6, y, h + 5.8 + r * 2.2), (3.0, 0.2, 1.8), roof)
    for zz in (h * 0.45, h * 0.75):  # arrow slits glowing warm
        for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2):
            box(m.glow("FFC94A"), (x + math.cos(a) * r * 0.98, y + math.sin(a) * r * 0.98, zz), (0.8, 0.8, 2.4), (1, 1, 1), rz=a)


def hshade_red(c):
    return (c[0] * 0.8, c[1] * 0.45, min(1, c[2] * 0.9 + 0.2))


def castle_wall(m, x, y0, y1, h, t=6.0):
    yc, L = (y0 + y1) / 2, abs(y1 - y0)
    box(m.rim, (x, yc, h / 2 - 0.5), (t, L, h + 1), STONE)
    n = int(L / 3.2)
    for k in range(n):
        if k % 2 == 0:
            box(m.rim, (x, min(y0, y1) + (k + 0.5) * L / n, h + 1.0), (t + 0.4, L / n, 2.0), hx("#F7F8FF"))
    for k in range(int(L / 7)):  # stone courses
        box(m.rim, (x, min(y0, y1) + (k + 0.5) * 7, h * 0.5), (t + 0.15, 0.4, h * 0.9), hx("#DCE0FA"))


def brush_banner(m, x, y, h, face, seed):
    """Banner on a lance: red-orange cloth with a white scrub-brush emblem, brush finial."""
    cyl(m.rim, (x, y, -0.5), 0.45, h + 0.5, hx("#FFC94A"), seg=8)
    bx = x + face * 0.6
    top = h - 2
    L = 16
    box(m.rim, (bx, y, top - L / 2), (0.3, 7.0, L), lambda co: mix(hx("#E63F3F"), hx("#FF7A5C"), clamp((co.z - top + L) / L)))
    for k in range(3):  # swallowtail
        box(m.rim, (bx, y - 2.3 + k * 2.3, top - L - 1.0), (0.3, 1.8, 2.0), hx("#E63F3F"))
    box(m.rim, (bx + face * 0.2, y, top - L * 0.42), (0.2, 4.2, 1.8), hx("#FFFFFF"))  # brush back
    for k in range(6):
        box(m.rim, (bx + face * 0.2, y - 1.8 + k * 0.72, top - L * 0.42 - 1.6), (0.2, 0.35, 1.6), hx("#9FE8FF"))
    box(m.rim, (bx + face * 0.2, y, top - 2.0), (0.2, 6.0, 0.6), hx("#FFC94A"))
    box(m.rim, (x, y, h + 0.8), (2.2, 3.6, 1.4), hx("#FFFFFF"))  # brush finial
    for k in range(5):
        cyl(m.rim, (x, y - 1.4 + k * 0.7, h + 1.5), 0.25, 1.6, hx("#9FE8FF"), seg=5)


def citadel_side(m, sx, part):
    x = sx * 60
    if part == 0:
        tower(m, x, -46, 5.5, 36, seed=1)
        castle_wall(m, x, -42, -6, 28)
        tower(m, x, -2, 7.5, 42, seed=2)
        for y in (-34, -16):
            brush_banner(m, sx * 55.5, y, 32, -sx, 3)
    else:
        castle_wall(m, x, 3, 42, 28)
        tower(m, x, 46, 5.5, 36, seed=4)
        for y in (14, 32):
            brush_banner(m, sx * 55.5, y, 32, -sx, 5)
        tower(m, sx * 92, 20, 6.5, 48, seed=6)
        box(m.rim, (sx * 76, 20, 10.5), (28, 6, 22), STONE)


def w39():
    m = W2Arena("zone_39_sterile_citadel", 39001)
    flag = [hx("#FFF3EC"), hx("#FBE8DE"), hx("#FFEDE4"), hx("#F8E4DA")]
    floor_tiles(m, 10, lambda i, j, x, y: flag[(i * 3 + j * 5) % 4], hx("#F2A898"), inset=0.18, var=0.05)
    rnd = random.Random(39)
    for i in range(10):
        for j in range(10):
            cx, cy = -45 + (i + 0.5) * 9, -45 + (j + 0.5) * 9
            if (i + j) % 2 == 0 and not keep_clear(cx, cy) and max(abs(cx), abs(cy)) > 30:
                pts = [(cx, cy - 1.6, 0.02), (cx + 1.6, cy, 0.02), (cx, cy + 1.6, 0.02), (cx - 1.6, cy, 0.02)]
                poly(m.tex, pts, hx("#FF9480"))  # red-orange diamond inlays
    markings(m, 39, RED39, "FFB0A6", hx("#FF7A5C"), hx("#FFF3EC"))
    ground = noise_col(hx("#B9BCEB"), hx("#CCCFF5"), 0.05, 40)
    sides(m, ground, [lambda: citadel_side(m, 1, 0), lambda: citadel_side(m, 1, 1)],
          [lambda: citadel_side(m, -1, 0), lambda: citadel_side(m, -1, 1)])
    corner_mold(m, hx("#D63A2B"), hx("#FFE0D8"), "FF8C7A", 3920)
    closing(m, 39, 2.4, lambda side, k, z: hx("#F7F8FF") if k % 2 else hx("#DCE0FA"), hx("#FF7A5C"), hx("#F7F8FF"), hx("#FFC94A"), RED39, "FFB0A6")
    with far(m):
        far_ground(m, noise_col(hx("#A9ADE6"), hx("#C3C6F2"), 0.04, 41))
        cyl(m.rim, (0, -88, -0.5), 18, 46, STONE_T, seg=24)  # the great keep
        cyl(m.rim, (0, -88, 45), 20, 3, hx("#F7F8FF"), seg=24)
        cyl(m.rim, (0, -88, 48), 18, 30, lambda t: mix(hshade_red(hx("#F75645")), hx("#F75645"), t), seg=24, r2=0.5)
        for x in (-46, 46):
            tower(m, x, -86, 8, 40, seed=int(x))
            box(m.rim, (x / 2, -86, 14), (46, 7, 30), STONE)
        for x, y in far_spots(rnd, 10, 70, 98):
            lump(m.rim, (x, y, -0.5), rnd.uniform(10, 18), zgrad(hx("#9CA0E0"), hx("#F2F4FF"), 0, 26), seed=rnd.randint(0, 999), sz=1.3, sub=1, amp=0.25)
    far_motes(m, "FFE0A6", 50, 3930)
    m.bg = (0.70, 0.78, 0.98)
    return m


# --------------------------------------------------- 40 Queen Cleanser's Throne ---
GOLD40 = "F7E945"


def throne(m, x, y, sx):
    """The Queen Cleanser's throne of polished crystal, facing the arena (-sx), crown halo."""
    face = -sx
    lathe(m.rim, [(15, -0.5), (15, 1.5), (12.5, 2.0), (12.5, 4.0), (10, 4.5), (10, 6.5)], (x, y, 0), seg=8, col=lambda z, a: mix(hx("#B49CFF"), hx("#F2EEFF"), clamp(z / 7)))
    for k in range(3):  # steps toward the arena
        hk = 6.0 - k * 1.8
        box(m.rim, (x + face * (11.0 + k * 2.0), y, hk / 2 - 0.5), (2.0, 14 - k * 2, hk + 1.0), hx("#E9E2FF"))
    box(m.rim, (x, y, 9.0), (10, 14, 5), lambda co: mix(hx("#9C7CFF"), hx("#D8CCFF"), clamp((co.z - 6.5) / 5)))  # seat
    box(m.rim, (x + face * 0.5, y, 12.0), (8.6, 12.6, 1.4), hx("#FF5FA8"))  # cushion
    for sgn in (-1, 1):  # arm rests with gold balls
        box(m.rim, (x, y + sgn * 7.4, 13.0), (10, 1.8, 3.0), hx("#C9B8FF"))
        ball(m.rim, (x + face * 5, y + sgn * 7.4, 15.0), 1.4, hx("#FFD84A"), sub=1)
    for k, (dy, L, r) in enumerate(((0, 48, 4.4), (-5.5, 38, 3.4), (5.5, 38, 3.4), (-10, 27, 2.6), (10, 27, 2.6))):  # crystal backrest
        d = Vector((sx * 0.12, dy * 0.012, 1)).normalized()
        K.crystal(m.glass("CFE8FF", 0.5), Vector((x + sx * 4.5, y + dy, 9.5)), d, L, r)
        K.crystal(m.rim, Vector((x + sx * 5.6, y + dy, 9.5)), d, L * 0.9, r * 0.55, color=mix(hx("#B49CFF"), hx("#FFF6C8"), 0.5 * (k % 2)))
    cz = 9.5 + 48 + 6
    hc = Vector((x + sx * 6.5, y, cz))
    K.ring_tube(m.glow(GOLD40), hc, (sx, 0, 0.15), 11.0, 0.7, seg=40, tseg=6, color=(1, 1, 1))
    for k in range(9):  # halo rays
        a = 2 * math.pi * k / 9
        p = hc + Vector((0, math.cos(a) * 12.5, math.sin(a) * 12.5))
        q = hc + Vector((0, math.cos(a) * 16.5, math.sin(a) * 16.5))
        tube(m.glow(GOLD40), [p, q], [0.5, 0.1], (1, 1, 1), seg=4)


def crown_monument(m, x, y, sx):
    """A giant crystal crown on a stepped pedestal under a floating crown halo."""
    lathe(m.rim, [(12, -0.5), (12, 2), (9.5, 2.6), (9.5, 5), (7, 5.6), (6, 16), (8.5, 17), (8.5, 18.5)], (x, y, 0), seg=8, col=lambda z, a: mix(hx("#B49CFF"), hx("#F2EEFF"), clamp(z / 18)))
    lathe(m.rim, [(7.5, 18.5), (8.2, 20), (8.2, 25), (7.6, 25.5)], (x, y, 0), seg=20, col=hx("#FFD84A"))
    for k in range(8):  # crown points with jewels
        a = 2 * math.pi * k / 8
        p = Vector((x + math.cos(a) * 7.6, y + math.sin(a) * 7.6, 25))
        K.crystal(m.rim, p, (math.cos(a) * 0.2, math.sin(a) * 0.2, 1), 8 if k % 2 == 0 else 5.5, 1.4, color=hx("#FFE45C"), seg=4)
        ball(m.rim, p + Vector((0, 0, 2.2)), 0.9, hx("#FF5FA8") if k % 2 else hx("#5CC8FF"), sub=1)
    ball(m.glass("CFE8FF", 0.5), (x, y, 28), 4.0, (1, 1, 1), sub=2)
    ball(m.glow(GOLD40), (x, y, 28), 1.8, (1, 1, 1), sub=1)
    K.ring_tube(m.glow(GOLD40), Vector((x, y, 42)), (0, 0, 1), 9, 0.6, seg=40, tseg=6, color=(1, 1, 1))
    K.ring_tube(m.glow("FFF6C8"), Vector((x, y, 45)), (0, 0, 1), 6, 0.4, seg=32, tseg=5, color=(1, 1, 1))


def spires(m, x, y, seed, n=6):
    rnd = random.Random(seed)
    for k in range(n):
        d = Vector((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), 1)).normalized()
        K.crystal(m.glass("CFE8FF", 0.5) if k % 2 else m.rim, Vector((x + rnd.uniform(-5, 5), y + rnd.uniform(-5, 5), -0.5)), d, rnd.uniform(14, 34), rnd.uniform(1.8, 3.4), color=mix(hx("#C9B8FF"), hx("#FFF6C8"), rnd.random()))
    ball(m.glow("FFF6C8"), (x, y, 1.2), 1.2, (1, 1, 1), sub=1)


def w40():
    m = W2Arena("zone_40_queen_cleansers_throne", 40001)
    floor_tiles(m, 15, lambda i, j, x, y: mix(hx("#FFF4C2"), hx("#FFFBE6"), (i + j) % 2), hx("#E8C94A"), inset=0.1, var=0.04)
    for k in range(24):  # radiant sunburst lines from the medallion (pale gold, low contrast)
        a = 2 * math.pi * k / 24 + 0.13
        strip(m.tex, [(math.cos(a) * 14, math.sin(a) * 14), (math.cos(a) * 31, math.sin(a) * 31)], 0.7, hx("#FFE98A"), z=0.012)
    strip(m.tex, [(0, 43), (0, 12)], 6.0, hx("#E9B8FF"), z=0.015)  # royal carpet
    for sx in (-1, 1):
        strip(m.tex, [(sx * 3.3, 43), (sx * 3.3, 12)], 0.6, hx("#FFD84A"), z=0.017)
    markings(m, 40, GOLD40, "FFF6C8", hx("#FFD84A"), hx("#B49CFF"), outline="FFF6C8")
    ground = noise_col(hx("#A994F2"), hx("#BBA8F7"), 0.05, 41)
    for (y0, y1), gl, gr in (((-24.0, 24.0), lambda: throne(m, 74, 0, 1), lambda: crown_monument(m, -74, 0, -1)),
                             ((24.0, SIDE_Y), lambda: spires(m, 70, 40, 2), lambda: spires(m, -70, 40, 5)),
                             ((-SIDE_Y, -24.0), lambda: spires(m, 70, -40, 3), lambda: spires(m, -70, -40, 4))):
        anchor(m, 1, y0, y1, ground)
        gl()
        anchor(m, -1, y0, y1, ground)
        gr()
    corner_mold(m, hx("#FF5FA8"), hx("#FFFDE0"), "FFF07A", 4020)
    closing(m, 40, 2.6, lambda side, k, z: hx("#F2EEFF") if k % 2 else hx("#C9B8FF"), hx("#FFD84A"), hx("#FFD84A"), hx("#F2EEFF"), GOLD40, "FFF6C8", far_skip=0.0)
    rnd = random.Random(40)
    with far(m):
        far_ground(m, noise_col(hx("#9C86EE"), hx("#B5A2F5"), 0.04, 42))
        for k in range(8):  # the palace hall: giant crystal pillars
            x = -92 + k * 26.3
            lathe(m.rim, [(6, -0.5), (6, 2), (4.5, 3), (4.5, 50), (6.5, 52), (6.5, 54)], (x, -84, 0), seg=8, col=lambda z, a: mix(hx("#B49CFF"), hx("#FFF6C8"), clamp(z / 54)))
        K.ring_tube(m.glow(GOLD40), Vector((0, -96, 60)), (0, 1, 0.2), 26, 1.2, seg=56, tseg=6, color=(1, 1, 1))
        for k in range(16):
            a = 2 * math.pi * k / 16
            K.crystal(m.rim, Vector((math.cos(a) * 30, -96, 60 + math.sin(a) * 30)), (math.cos(a), 0, math.sin(a)), 9, 1.6, color=hx("#FFE45C"), seg=4)
        for i, (x, y) in enumerate(far_spots(rnd, 10, 64, 98)):
            spires(m, x, y, 4040 + i, n=5)
    far_motes(m, "FFF6C8", 70, 4030)
    far_motes(m, "E9B8FF", 40, 4031)
    m.bg = (0.86, 0.80, 0.98)
    return m


ASSETS_D = [("zone_36_antiseptic_abyss", w36), ("zone_37_plasma_fields", w37), ("zone_38_laser_maze", w38),
            ("zone_39_sterile_citadel", w39), ("zone_40_queen_cleansers_throne", w40)]
