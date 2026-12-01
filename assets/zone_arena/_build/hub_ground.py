# hub_ground.py - the 220 x 220 hub floor: the whole hub is the inside of a GIANT petri dish.
# Amber agar floor with mold colonies, glowing mycelium paths linking every area, a "+1"
# spawn medallion, a glass dish wall far outside the invisible walls and towering colonies.
# Floor top z = 0, pivot 0.5 below (WorldService: ground:PivotTo(groundY - 0.5)).
# Blender -> Roblox: +Y = Roblox +Z, +X = Roblox -X. Hub layout in Blender coords:
#   spawn (0, 20) | portals y = 96 | stations y = 70 (fuse x = +20, rebirth x = -20,
#   VIP x = -65, altar x = -90) | eggs x = +50/+70/+90, y = 70 | training y = -30 |
#   mold stands y = -88, shop facade y = -104

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_grid_fn, mold_growth, digit_flat)

H = 110.0
COLONIES = [((-60, 30), 14, hx("#7CB342")), ((60, -60), 16, hx("#26A69A")), ((-75, -65), 12, hx("#AB47BC")),
            ((80, 20), 13, hx("#FFB300")), ((30, 40), 9, hx("#EC407A")), ((-30, -50), 10, hx("#42A5F5")),
            ((0, -10), 8, hx("#9CCC65")), ((-95, 90), 11, hx("#26C6DA")), ((95, -95), 10, hx("#FF7043"))]


def agar(x, y):
    p = Vector((x, y, 0))
    c = mix(hx("#E0A951"), hx("#F2C77A"), clamp(0.5 + 0.7 * fbm(p * 0.02, 3, 5)))
    c = mix(c, hx("#C98A3A"), clamp((max(abs(x), abs(y)) - 95) / 15) * 0.5)
    for (cx, cy), r, col in COLONIES:
        d = math.hypot(x - cx, y - cy)
        if d < r * 1.6:
            ring = 0.5 + 0.5 * math.sin(d * 1.3 + fbm(p * 0.2, 2) * 2)
            t = clamp(1 - d / (r * 1.6)) ** 0.6
            c = mix(c, mix(shade(col, 0.7), shade(col, 1.25), ring), t * 0.85)
    return c


def path(m, pts, w=8.0, glow="B6FF3B"):
    strip(m.tex, pts, w + 1.0, hx("#7A5A2E"), z=0.01)
    strip(m.tex, pts, w, lambda co: mix(hx("#D8CBB4"), hx("#EFE6D6"), clamp(0.5 + fbm(co * 0.3, 2))), z=0.025)
    strip(m.glow(glow), pts, 0.35, (1, 1, 1), z=0.045)
    for sx in (-1, 1):  # glowing spore dots along both edges
        a, b = Vector((*pts[0], 0)), Vector((*pts[-1], 0))
        L = (b - a).length
        n = (b - a).normalized()
        side = Vector((-n.y, n.x, 0)) * (w / 2 - 0.8) * sx
        for k in range(int(L / 6)):
            p = a + n * (3 + k * 6) + side
            disc(m.glow(glow), (p.x, p.y), 0.35, (1, 1, 1), z=0.045, seg=8)


def plus_one(m, c, s, hexc):
    x, y = c
    # "+" then "1", readable from the spawn looking toward the portals (+Y): right = -X
    strip(m.glow(hexc), [(x + s * 1.1, y), (x + s * 0.1, y)], s * 0.28, (1, 1, 1), z=0.04)
    strip(m.glow(hexc), [(x + s * 0.6, y - s * 0.5), (x + s * 0.6, y + s * 0.5)], s * 0.28, (1, 1, 1), z=0.04)
    digit_flat(m.glow(hexc), "1", (x - s * 0.7, y), s * 1.5, s * 0.28, right=Vector((-1, 0, 0)), upv=Vector((0, 1, 0)), z=0.04)


def mushroom(m, x, y, h, r, cap, spots_glow, seed):
    tube(m.rim, [(x, y, -0.5), (x + r * 0.05, y, h * 0.5), (x, y, h)], [r * 0.22, r * 0.18, r * 0.2], hx("#FFF3E0"), seg=12)
    lump(m.rim, (x, y, h - r * 0.1), r, lambda co, h=h: mix(shade(cap, 0.7), cap, clamp((co.z - h + r * 0.2) / (r * 0.6))), seed=seed, sz=0.5, sub=2, amp=0.05, seat=False)
    lathe(m.rim, [(r * 0.25, h - r * 0.12), (r * 0.9, h - r * 0.1)], (x, y, 0), seg=20, col=hx("#FFE0B2"))
    rnd = random.Random(seed)
    for k in range(9):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.2, 0.8) * r
        z = h - r * 0.1 + r * 0.5 * math.sqrt(max(0, 1 - (d / r) ** 2)) * 0.95
        ball(m.glow(spots_glow), (x + math.cos(a) * d, y + math.sin(a) * d, z), r * rnd.uniform(0.07, 0.12), (1, 1, 1), sub=1, sz=0.5)


def hub_ground(stud=False, compact=False):
    m = ArenaMold("hub_ground", 9001, half=H)
    m.cam_dist = 1.0
    m.views = (("front", (0.0, 0.85, 1.1)), ("back", (0.3, -0.5, 1.3)))
    if stud:
        from arenakit import floor_tiles

        def agar_tile(i, j, x, y):
            return shade(agar(x, y), 0.85 if (i + j) % 2 else 1.09)

        floor_tiles(m, 44, agar_tile, hx("#A9763E"), inset=0, var=0)
    else:
        floor_grid_fn(m, 72, agar)
    rnd = random.Random(90)
    # mycelium paths linking spawn, portals, stations, eggs, training and the mold shop
    if not stud:
        path(m, [(0, 30), (0, 88)])
        path(m, [(-104, 86), (104, 86)], glow="7CF7FF")
        path(m, [(-104, 58), (104, 58)], glow="FFD23F")
        path(m, [(0, 10), (0, -20)])
        path(m, [(-104, -20), (104, -20)], glow="FF80AB")
        path(m, [(0, -20), (0, -76)])
        path(m, [(-104, -76), (104, -76)], glow="9CFF4A")
        for x in (-104, 104):
            path(m, [(x, -76), (x, 86)], w=6, glow="B388FF")
    else:
        # Reference-style stepped spill banks retain the amber petri-dish basin.
        for side in (-1, 1):
            for i in range(13):
                x = (i - 6) * 19
                for level in range(1 + (i * 7 % 5) // 2):
                    y = side * (115 + level * 7)
                    z = level * 5
                    box(m.rim, (x, y, z + 2.5), (19, 12, 5), hx("#AD713D"))
                    box(m.rim, (x, y, z + 5.1), (19, 12, 0.8), hx("#83B745") if i % 2 else hx("#9ACC50"))
        # These positions match the active hub routes. Keep a visible dark edge
        # and a lighter strip down the center, aligned to the square-stud grid.
        if not compact:
            stud_routes(m, ((0, 0, 20, 144, 0.14), (0, 24, 160, 13, 0.16), (0, -27, 160, 12, 0.16),
                            (0, 29, 30, 24, 0.207)), (-54, -35, -16))
    # spawn medallion with the game's "+1"
    disc(m.tex, (0, 20), 15, hx("#1B1424"), z=0.02, seg=56)
    ring_flat(m.tex, (0, 20), 15, 16.2, z=0.022, seg=56, col=hx("#4A3A5A"))
    for r, c in ((14.4, "B6FF3B"), (12.6, "FFD23F"), (5.2, "B6FF3B")):
        ring_flat(m.glow(c), (0, 20), r - 0.35, r, z=0.035, seg=64)
    for k in range(12):
        a = 2 * math.pi * k / 12
        strip(m.glow("B6FF3B"), [(math.cos(a) * 16.8, 20 + math.sin(a) * 16.8), (math.cos(a) * 18.6, 20 + math.sin(a) * 18.6)], 0.5, (1, 1, 1), z=0.035)
    plus_one(m, (0, 20), 4.2, "FFFFFF")
    # Portal dots represent the old twenty-gate lineup.
    zc = ["9CFF4A", "BDF4FF", "7FF8FF", "82B1FF", "B39DDB", "FFD54F", "FF9E40", "C6FF00", "64FFDA", "FFD600",
          "FF8A65", "FF80AB", "FFE57F", "69F0AE", "B2FF59", "80D8FF", "84FFFF", "FF6E40", "D1C4E9", "FFD23F"]
    for i in range(0 if compact else 20):
        x = 95 - i * 10  # Roblox x = -95 + 10 i  ->  Blender x = -that
        ring_flat(m.glow(zc[i]), (x, 92), 1.2, 1.8, z=0.035, seg=20)
    # station pads
    if not compact:
        for (x, y, c) in ((20, 70, "FFD23F"), (-20, 70, "FF80AB"), (-65, 70, "FFD54F"), (-90, 70, "FFC400")):
            ring_flat(m.glow(c), (x, y), 9.5, 10.1, z=0.035, seg=40)
    # spilled colony blobs and our own mold spreading over the agar
    for _ in range(60):
        x, y = rnd.uniform(-105, 105), rnd.uniform(-105, 105)
        if abs(x) < 20 and abs(y - 20) < 20:
            continue
        disc(m.tex, (x, y), rnd.uniform(0.6, 2.2), rnd.choice((hx("#8BC34A"), hx("#FFCA28"), hx("#4DB6AC"), hx("#BA68C8"), hx("#F48FB1"))), z=0.01, seg=10, wob=0.4, seed=rnd.randint(0, 999))
    # --- outside the invisible walls: the dish itself and towering colonies ---
    disc(m.rim, (0, 0), 172, lambda co: mix(hx("#C98A3A"), hx("#E3AE5C"), clamp(0.5 + fbm(co * 0.02, 3))), z=-0.1, seg=72)
    lathe(m.glass("E8F6FF", 0.25), [(168, -0.5), (168, 26), (171, 26), (171, -0.5)], (0, 0, 0), seg=72, col=(1, 1, 1))
    ring_flat(m.glow("FFFFFF"), (0, 0), 168.4, 170.6, z=26.05, seg=96)
    for k, (x, y, h, r, cap, g) in enumerate((
            (-140, -40, 46, 20, hx("#E53935"), "FFF59D"), (140, -60, 52, 22, hx("#8E24AA"), "E1BEE7"),
            (-120, 90, 40, 18, hx("#1E88E5"), "B3E5FC"), (130, 95, 44, 18, hx("#FB8C00"), "FFE0B2"),
            (0, -150, 58, 26, hx("#43A047"), "CCFF90"), (-95, -135, 38, 16, hx("#D81B60"), "F8BBD0"),
            (100, -135, 42, 17, hx("#00ACC1"), "B2EBF2"), (-150, 30, 34, 14, hx("#FDD835"), "FFFFFF"),
            (150, 25, 36, 15, hx("#5E35B1"), "D1C4E9"), (0, 150, 30, 14, hx("#00897B"), "A7FFEB"))):
        mushroom(m, x, y, h, r, cap, g, 900 + k)
    for k in range(16):  # sporangia forests and fuzzy colonies between the mushrooms
        a = 2 * math.pi * k / 16 + 0.2
        r = rnd.uniform(122, 158)
        x, y = math.cos(a) * r, math.sin(a) * r
        mold_growth(m, (x, y), rnd.uniform(8, 14), 950 + k, base=rnd.choice((hx("#5FBF3A"), hx("#26A69A"), hx("#AB47BC"), hx("#FFB300"))), tip=hx("#FFFFFF"), glow=rnd.choice(("B6FF3B", "64FFDA", "EA80FC", "FFD740")), spikes=8)
    for k in range(120):
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(115, 165)
        ball(m.glow(rnd.choice(("B6FF3B", "FFD23F", "7CF7FF", "FF80AB"))), (math.cos(a) * r, math.sin(a) * r, rnd.uniform(4, 60)), rnd.uniform(0.3, 0.9), (1, 1, 1), sub=0)
    if compact:
        m.half = 68
        transform = Matrix.Diagonal((m.half / H, m.half / H, 0.79, 1))
        for bm in m.all_bms():
            bm.transform(transform)
        stud_routes(m, ((0, -9, 14, 74, 0.14), (20, 0, 84, 10, 0.16),
                        (0, 0, 20, 20, 0.195), (0, 16, 15, 15, 0.207)), (-36, -26, -16))
    m.bg = (0.42, 0.52, 0.68)
    return m


def stud_routes(m, paths, chevrons):
    for x, y, w, d, z in paths:
        box(m.tex, (x, y, z - 0.025), (w + 1.3, d + 1.3, 0.05), hx("#855338"))
        box(m.tex, (x, y, z - 0.011), (w, d, 0.06), hx("#E6C792"))
    for y in chevrons:
        for side in (-1, 1):
            box(m.tex, (side * 1.2, y, 0.22), (0.85, 3.8, 0.04), hx("#E6A630"), rz=side * 0.69)


ASSETS_H = [("hub_ground", hub_ground)]
