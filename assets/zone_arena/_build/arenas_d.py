# arenas_d.py - zone arenas 13-20 (Cheese Factory, Subway Tunnels, Greenhouse, Skyscraper,
# Arctic Lab, Volcano, Moon Base, Cosmic Sterilizer HQ). Escalates toward the finale.

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_planks, floor_hex, floor_grid_fn, emblem, walls, gate_skip,
                      rim_spots, corners, lamp, motes, mold_growth, crate, barrel, bubbles, backdrop,
                      outer_ground, HALF)
from arenas_a import common, scatter_floor, keep_clear
from arenas_c import building, tree


def vat(m, x, y, r, h, body, band, glow=None):
    lathe(m.rim, [(r * 0.8, 0), (r, 1), (r, h), (r * 0.7, h + r * 0.4), (r * 0.25, h + r * 0.55), (r * 0.25, h + r * 0.9)], (x, y, 0), seg=24, col=lambda z, a: mix(shade(body, 0.75), body, 0.5 + 0.5 * math.sin(a * 2)))
    for z in (h * 0.25, h * 0.6, h * 0.95):
        cyl(m.rim, (x, y, z - 0.4), r * 1.03, 0.8, band, seg=24)
    if glow:
        box(m.glow(glow), (x, y + r * 0.98, h * 0.45), (r * 0.5, 0.3, h * 0.35), (1, 1, 1))


def gauge(m, c, r, glow):
    K.flat_ring(m.rim, Vector(c), Vector((0, 1, 0)), r * 0.85, r, seg=20, thick=0.6, color=hx("#B0BEC5"))
    cyl(m.glow(glow), Vector(c) + Vector((0, 0.2, 0)), r * 0.85, 0.2, (1, 1, 1), seg=18, axis=Vector((0, 1, 0)))


def steam(m, x, y, z, n, seed, col="FFFFFF", alpha=0.35, spread=2.0, rise=14):
    rnd = random.Random(seed)
    for k in range(n):
        t = k / max(1, n - 1)
        ball(m.glass(col, alpha), (x + rnd.uniform(-spread, spread) * (0.3 + t), y + rnd.uniform(-spread, spread) * (0.3 + t), z + t * rise), 1.2 + t * 3.0, (1, 1, 1), sub=1)


# --------------------------------------------------------- 13 Cheese Factory ---
def wheel(m, x, y, z, r, h, rz=0.0, upright=False):
    axis = Vector((math.cos(rz), math.sin(rz), 0)) if upright else None
    c = Vector((x, y, z + (r if upright else 0)))
    if upright:
        c -= axis * h / 2
    cyl(m.rim, c, r, h, lambda t: hx("#FFC928") if 0.08 < t < 0.92 else hx("#E8A317"), seg=24, axis=axis)
    if not upright:
        disc(m.rim, (x, y), r * 0.98, hx("#FFD54F"), z=z + h + 0.01, seg=24)
        for k in range(5):
            a = k * 1.3
            disc(m.rim, (x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55), r * 0.12, hx("#E0A800"), z=z + h + 0.02, seg=8)


def a13():
    m = ArenaMold("zone_13_cheese_factory", 7301)
    floor_tiles(m, 12, lambda i, j, x, y: mix(hx("#B9BEC4"), hx("#D5D9DE"), ((i * 7 + j * 3) % 5) / 5), hx("#6E747B"), inset=0.15)
    rnd = random.Random(13)
    for i in range(12):
        for j in range(12):
            cx, cy = -45 + (i + 0.5) * 7.5, -45 + (j + 0.5) * 7.5
            if keep_clear(cx, cy):
                continue
            for k in range(4):  # diamond plate studs
                a = k * math.pi / 2 + (0.785 if (i + j) % 2 else 0)
                strip(m.tex, [(cx + math.cos(a) * 1.5 - 0.5, cy + math.sin(a) * 1.5 - 0.5), (cx + math.cos(a) * 1.5 + 0.5, cy + math.sin(a) * 1.5 + 0.5)], 0.3, hx("#9EA4AA"), z=0.02)
    scatter_floor(m, rnd, 10, 1.5, 3.5, lambda co: mix(hx("#FFD54F"), hx("#FFE9A0"), clamp(0.5 + fbm(co * 0.5, 2))), keep_clear, z=0.025, wob=0.5, seg=16)
    common(m, 13, "FFEA00", "FFE57F", hx("#FFC928"), hx("#1A1A1A"), hx("#FFC928"), hx("#FFE082"))
    walls(m, 2.0, lambda side, k, z: hx("#FFC928") if k % 2 else hx("#1A1A1A"), skip=gate_skip, cap_col=hx("#5D6066"))
    backdrop(m, lambda side, k, co: mix(hx("#6B7178"), hx("#9AA1A8"), clamp(co.z / 48)) if side >= 0 else hx("#4F555B"), h=48)
    # giant pasteurizer vats and pipes, gauges glowing
    for k, x in enumerate((-56, -28, 28, 56)):
        vat(m, x, -66, 9, 26, hx("#CFD8DC"), hx("#90A4AE"), glow="FFE57F")
        gauge(m, (x, -56.6, 14), 2.0, ("FF5252", "69F0AE", "FFEA00", "40C4FF")[k])
        steam(m, x, -66, 34, 6, 130 + k)
    for k, z in enumerate((30, 36)):
        tube(m.rim, [(-80, -72 + k * 3, z), (80, -72 + k * 3, z)], 1.5, hx("#B0BEC5") if k else hx("#FFB300"), seg=8)
    # conveyor belts carrying cheese wheels along both sides
    for sx in (-1, 1):
        x = sx * 60
        box(m.rim, (x, 0, 5), (10, 110, 1.2), hx("#263238"))
        for k in range(14):
            cyl(m.rim, (x - 5, -52 + k * 8, 4.2), 0.8, 10, hx("#78909C"), seg=8, axis=Vector((1, 0, 0)))
        for sy in range(-5, 6):
            box(m.rim, (x + sx * 0 - 4.5, sy * 10, 2.3), (1.0, 1.0, 4.6), hx("#455A64"))
            box(m.rim, (x + 4.5, sy * 10, 2.3), (1.0, 1.0, 4.6), hx("#455A64"))
        for k in range(5):
            wheel(m, x, -40 + k * 20, 5.6, 3.8, 2.6)
        box(m.rim, (x + sx * 5.6, 0, 6.4), (0.6, 110, 1.6), hx("#FFC928"))
    # stacked wheels and a mountain of wedges
    for k in range(4):
        wheel(m, -62, 56, k * 4.2, 8 - k * 0.6, 4.0)
    for k in range(3):
        wheel(m, 62, 56, k * 4.2, 7, 4.0)
    for k, (x, y, rz) in enumerate(((44, -56, 0.4), (-44, -54, -0.3))):
        R = Matrix.Rotation(rz, 3, "Z")
        o = Vector((x, y, 0))
        pts = [Vector((-8, -5, 0)), Vector((8, -5, 0)), Vector((-8, 5, 0))]
        top = [p + Vector((0, 0, 9)) for p in pts]
        bm = m.rim
        lay = K.col_layer(bm)
        vs = [bm.verts.new(o + R @ p) for p in pts + top]
        for v in vs:
            v[lay] = (*K.lin(hx("#FFC928") if v.co.z > 0.1 else hx("#E8A317")), 1.0)
        for f in ((0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)):
            bm.faces.new([vs[i] for i in f])
        for q in range(5):
            p = o + R @ Vector((rnd.uniform(-5, 2), -5.05, rnd.uniform(2, 7)))
            ball(m.rim, p, rnd.uniform(0.8, 1.6), hx("#D99A00"), sub=0, sy=0.3)
    # steam bursts along the conveyors
    for sx in (-1, 1):
        for k in range(3):
            steam(m, sx * 52, -30 + k * 30, 2, 5, 140 + k + sx, spread=1.5, rise=10)
    for x in (-40, 0, 40):
        for y in (-60, 60):
            lamp(m, (x, y), 36, "FFF8E1", pole=hx("#37474F"), r=1.6)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5.5, 1400 + i, base=hx("#9E8E2B"), tip=hx("#FFF59D"), glow="FFEA00")
    motes(m, "FFF59D", 40, 20, rmax=78, zmax=40, rad=(0.12, 0.3))
    return m


# --------------------------------------------------------- 14 Subway Tunnels ---
def a14():
    m = ArenaMold("zone_14_subway_tunnels", 7401)
    floor_grid_fn(m, 50, lambda x, y: mix(hx("#4F5357"), hx("#6F7479"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.1, 3, 14))))
    for x in (-38, -32, 32, 38):  # rails
        strip(m.tex, [(x, -45), (x, 45)], 0.7, hx("#B0BEC5"), z=0.03)
    for k in range(23):
        y = -44 + k * 4
        for x0 in (-35, 35):
            poly(m.tex, [(x0 - 4.5, y - 0.6, 0.02), (x0 + 4.5, y - 0.6, 0.02), (x0 + 4.5, y + 0.6, 0.02), (x0 - 4.5, y + 0.6, 0.02)], hx("#4E342E"))
    for x in (-28, 28):  # tactile strips
        strip(m.tex, [(x, -45), (x, 45)], 1.2, hx("#FFD600"), z=0.025)
    common(m, 14, "00E676", "69F0AE", hx("#E0E0E0"), hx("#00897B"), hx("#E0E0E0"), hx("#00897B"))
    walls(m, 2.0, lambda side, k, z: hx("#E0E0E0") if k % 2 else hx("#00897B"), skip=gate_skip, cap_col=hx("#424242"))
    backdrop(m, lambda side, k, co: (hx("#F5F5F5") if co.z > 10 else hx("#00897B")) if side >= 0 else hx("#3A3D40"), h=44, seg=16)
    for z in (10.5, 30):
        for c, sz in (((0, -80.3, z), (162, 1.2, 1.2)), ((-80.3, 0, z), (1.2, 162, 1.2)), ((80.3, 0, z), (1.2, 162, 1.2))):
            box(m.rim, c, sz, hx("#00695C"))
    # tunnel mouth in the back wall with a train bursting out, headlights blazing
    for k in range(18):
        a = math.pi * k / 17
        p = Vector((math.cos(a) * 26, -78, 2 + math.sin(a) * 26))
        box(m.rim, p, (4.6, 4, 4.6), hx("#5D4037") if k % 2 else hx("#6D4C41"), ry=-a)
    lathe(m.rim, [(0.1, 0), (24, 0)], (0, -79.5, 2), seg=24, col=hx("#0A0A0C"))
    box(m.rim, (0, -79.6, 14), (48, 0.4, 26), hx("#0A0A0C"))
    box(m.rim, (0, -66, 13), (22, 26, 22), lambda co: mix(hx("#B0BEC5"), hx("#ECEFF1"), clamp(co.z / 24)))
    box(m.rim, (0, -52.8, 17), (18, 0.4, 7), hx("#1A1A1A"))
    box(m.glass("80DEEA", 0.55), (0, -52.5, 17), (16, 0.3, 5.6), (1, 1, 1))
    box(m.rim, (0, -52.7, 8), (22, 0.6, 3), hx("#00897B"))
    for sx in (-1, 1):
        ball(m.glow("FFFDE7"), (sx * 7, -52.4, 5), 1.6, (1, 1, 1), sub=1, sy=0.4)
        tube(m.glass("FFFDE7", 0.12), [(sx * 7, -52, 5), (sx * 12, -20, 1)], [1.4, 6], (1, 1, 1), seg=10, cap=False)
    box(m.glow("00E676"), (0, -52.6, 22.4), (12, 0.3, 1.6), (1, 1, 1))
    # platforms, pillars, benches, signals, ozone machines
    for sx in (-1, 1):
        box(m.rim, (sx * 66, 0, 2.5), (28, 150, 5), hx("#9E9E9E"))
        box(m.rim, (sx * 52.6, 0, 5.1), (1.4, 150, 0.2), hx("#FFD600"))
        for k in range(5):
            y = -56 + k * 28
            cyl(m.rim, (sx * 60, y, 5), 2.2, 39, lambda t: hx("#00897B") if 0.1 < t < 0.2 or 0.8 < t < 0.85 else hx("#ECEFF1"), seg=12)
            box(m.rim, (sx * 70, y + 14, 6.5), (4, 12, 1), hx("#795548"))
        for k, col in enumerate(("FF1744", "00E676")):
            cyl(m.rim, (sx * 54, -40 + 80 * k, 5), 0.5, 10, hx("#263238"), seg=6)
            box(m.rim, (sx * 54, -40 + 80 * k, 16), (2.4, 2.4, 4), hx("#212121"))
            ball(m.glow(col), (sx * 54, -40 + 80 * k + 1.2, 16.6), 0.8, (1, 1, 1), sub=1)
        box(m.rim, (sx * 70, -30, 12), (8, 10, 14), hx("#37474F"))
        ring_flat(m.glow("69F0AE"), (sx * 70, -30), 2.0, 3.2, z=19.1, seg=24)
        steam(m, sx * 70, -30, 20, 5, 150 + sx, col="B9F6CA", alpha=0.3, rise=16)
    for k in range(4):
        tube(m.rim, [(-80, -78 + k * 2.4, 36 - k * 1.6), (80, -78 + k * 2.4, 36 - k * 1.6)], 0.9, (hx("#B87333"), hx("#78909C"), hx("#FFB300"), hx("#455A64"))[k], seg=6)
    for y in (-60, -20, 20, 60):
        box(m.glow("E0F2F1"), (-79, y, 26), (0.5, 14, 1.0), (1, 1, 1))
        box(m.glow("E0F2F1"), (79, y, 26), (0.5, 14, 1.0), (1, 1, 1))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1500 + i, base=hx("#00695C"), tip=hx("#B9F6CA"), glow="69F0AE")
    motes(m, "B9F6CA", 50, 21, rmax=78, zmax=40, rad=(0.12, 0.3))
    return m


# ------------------------------------------------------------ 15 Greenhouse ---
def pot(m, x, y, r, h, plant, seed):
    lathe(m.rim, [(r * 0.7, 0), (r, h), (r * 1.12, h), (r * 1.12, h + 1.2), (r * 0.95, h + 1.2)], (x, y, 0), seg=18, col=lambda z, a: mix(hx("#A0522D"), hx("#D2691E"), clamp(z / h)))
    disc(m.rim, (x, y), r * 0.95, hx("#4E342E"), z=h + 0.8, seg=18)
    rnd = random.Random(seed)
    for k in range(7):
        a = k * 0.9 + rnd.uniform(0, 0.4)
        L = rnd.uniform(r * 1.8, r * 3.2)
        tip = Vector((x + math.cos(a) * L * 0.7, y + math.sin(a) * L * 0.7, h + L))
        tube(m.rim, [(x, y, h + 0.5), (x + math.cos(a) * L * 0.2, y + math.sin(a) * L * 0.2, h + L * 0.6), tip], 0.3, hx("#558B2F"), seg=4)
        lump(m.rim, tip, r * 1.1, (lambda co: mix(plant, shade(plant, 1.5), clamp(0.5 + fbm(co * 0.5, 2)))), seed=seed + k, sx=1.4, sy=0.7, sz=0.15, seat=False, rz=a, amp=0.1)


def a15():
    m = ArenaMold("zone_15_greenhouse", 7501)
    floor_tiles(m, 15, lambda i, j, x, y: shade(mix(hx("#C26A3D"), hx("#D9895A"), ((i * 5 + j * 3) % 4) / 4), 0.9 + 0.1 * ((i + j) % 2)), hx("#6D4C41"), inset=0.12)
    rnd = random.Random(15)
    scatter_floor(m, rnd, 22, 1.5, 4, lambda co: mix(hx("#558B2F"), hx("#9CCC65"), clamp(0.5 + fbm(co * 0.6, 2))), keep_clear, z=0.02, wob=0.6, seg=16)
    scatter_floor(m, rnd, 10, 2, 3.5, lambda co: mix(hx("#8D6E63"), hx("#BCAAA4"), clamp(0.5 + fbm(co * 0.6, 2))), keep_clear, z=0.022, wob=0.4, seg=14)
    common(m, 15, "76FF03", "B2FF59", hx("#FAFAFA"), hx("#8D6E63"), hx("#FAFAFA"), hx("#C8E6C9"))
    walls(m, 3.0, lambda side, k, z: hx("#8D6E63"), skip=gate_skip, cap_col=hx("#A1887F"))
    outer_ground(m, lambda co: mix(hx("#6D4C41"), hx("#8D6E63"), clamp(0.5 + fbm(co * 0.1, 2))), d=82)
    # glass house: white frames + glass panes, gabled glass roof at the back
    for side in (0, 2, 3):
        for k in range(9):
            t = -80 + k * 20
            x, y = ((t, -80), (-80, t), (80, t))[{0: 0, 2: 1, 3: 2}[side]]
            box(m.rim, (x, y, 20), (1.4, 1.4, 40), hx("#FAFAFA"))
        for z in (14, 28):
            c, sz = {0: ((0, -80, z), (162, 1.2, 1.2)), 2: ((-80, 0, z), (1.2, 162, 1.2)), 3: ((80, 0, z), (1.2, 162, 1.2))}[side]
            box(m.rim, c, sz, hx("#FAFAFA"))
        c, sz = {0: ((0, -80.4, 20), (160, 0.3, 40)), 2: ((-80.4, 0, 20), (0.3, 160, 40)), 3: ((80.4, 0, 20), (0.3, 160, 40))}[side]
        box(m.glass("E8F5E9", 0.25), c, sz, (1, 1, 1))
    for sx in (-1, 1):
        for k in range(9):
            tube(m.rim, [(sx * 80, -80 + k * 20, 40), (0, -80 + k * 20, 56)], 0.7, hx("#FAFAFA"), seg=4)
    tube(m.rim, [(0, -80, 56), (0, 80, 56)], 0.9, hx("#FAFAFA"), seg=4)
    # giant potted plants, hanging vines, exotic glowing flowers, mist banks
    for k, (x, y, r, col) in enumerate(((-62, -50, 6, hx("#2E7D32")), (62, -50, 7, hx("#388E3C")), (-64, 10, 5, hx("#43A047")), (64, 14, 6, hx("#1B5E20")), (-60, 54, 6, hx("#33691E")), (58, 56, 5, hx("#2E7D32")), (-30, -64, 5, hx("#558B2F")), (30, -64, 5, hx("#43A047")))):
        pot(m, x, y, r, r * 1.4, col, 150 + k * 7)
    for k in range(14):
        x = -70 + k * 10.7
        L = rnd.uniform(10, 26)
        pts = [(x, -79, 40), (x + rnd.uniform(-2, 2), -78, 40 - L * 0.5), (x + rnd.uniform(-3, 3), -77, 40 - L)]
        tube(m.rim, pts, 0.35, hx("#558B2F"), seg=4, cap=False)
        for q in range(4):
            p = Vector(pts[0]).lerp(Vector(pts[2]), (q + 0.5) / 4)
            lump(m.rim, p, 1.6, hx("#7CB342"), seed=k * 4 + q, sx=1.0, sy=0.3, sz=0.6, seat=False, amp=0.05)
    for k, (x, y, g) in enumerate(((-56, -32, "FF4081"), (56, -30, "E040FB"), (-56, 34, "FFD740"), (54, 34, "18FFFF"))):
        tube(m.rim, [(x, y, -0.2), (x, y, 14)], 0.6, hx("#33691E"), seg=6)
        for q in range(6):
            a = q * 1.05
            lump(m.rim, (x + math.cos(a) * 2.4, y + math.sin(a) * 2.4, 14.5), 2.4, hx("#F8BBD0") if k == 0 else hx("#E1BEE7") if k == 1 else hx("#FFF9C4") if k == 2 else hx("#B2EBF2"), seed=q, sx=1.0, sy=0.5, sz=0.25, seat=False, rz=a)
        ball(m.glow(g), (x, y, 15.2), 1.4, (1, 1, 1), sub=1)
    for k in range(5):  # mist banks rolling off the walls
        x, y = rnd.choice(((rnd.uniform(-70, 70), -70), (-70, rnd.uniform(-60, 50)), (70, rnd.uniform(-60, 50))))
        for q in range(6):
            ball(m.glass("F1F8E9", 0.22), (x + rnd.uniform(-8, 8), y + rnd.uniform(-4, 4), rnd.uniform(1, 6)), rnd.uniform(3, 6), (1, 1, 1), sub=1, sz=0.6)
    for x in (-40, 0, 40):  # sprinkler pipe along the roof ridge
        tube(m.glass("B3E5FC", 0.35), [(x, -40, 54), (x - 2, -40, 46), (x - 4, -40, 38)], [0.5, 1.4, 2.4], (1, 1, 1), seg=6)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5.5, 1600 + i, base=hx("#558B2F"), tip=hx("#CCFF90"), glow="B2FF59")
    motes(m, "CCFF90", 60, 22, rmax=78, zmax=44, rad=(0.12, 0.3))
    return m


# ------------------------------------------------------------ 16 Skyscraper ---
def a16():
    m = ArenaMold("zone_16_skyscraper", 7601)
    floor_tiles(m, 15, lambda i, j, x, y: mix(hx("#5F6B73"), hx("#78858D"), ((i * 3 + j * 5) % 4) / 4), hx("#3B444B"), inset=0.1)
    ring_flat(m.tex, (0, 0), 16, 17.4, z=0.02, seg=56, col=hx("#FFD600"))
    for k in range(16):  # helipad edge lights
        a = 2 * math.pi * k / 16
        disc(m.glow("80D8FF"), (math.cos(a) * 19, math.sin(a) * 19), 0.6, (1, 1, 1), z=0.04, seg=8)
    common(m, 16, "40C4FF", "80D8FF", hx("#FFD600"), hx("#37474F"), hx("#37474F"), hx("#90A4AE"))
    walls(m, 1.4, lambda side, k, z: hx("#90A4AE"), skip=gate_skip, cap_col=hx("#B0BEC5"))
    # rooftop rim, then the drop: neighbouring towers rising from far below
    outer_ground(m, hx("#4A545B"), d=56)
    for side in range(4):
        for k in range(40):
            t = -54 + k * 2.77
            if side == 1 and abs(t) < 10:
                continue
            x, y = ((t, -55), (t, 55), (-55, t), (55, t))[side]
            box(m.rim, (x, y, 2.5), (0.5, 0.5, 5), hx("#B0BEC5"))
        c, sz = (((0, -55, 5), (110, 0.7, 0.7)), ((0, 55, 5), (110, 0.7, 0.7)), ((-55, 0, 5), (0.7, 110, 0.7)), ((55, 0, 5), (0.7, 110, 0.7)))[side]
        box(m.rim, c, sz, hx("#CFD8DC"))
    box(m.rim, (0, 0, -32), (112, 112, 62), lambda co: mix(hx("#263238"), hx("#455A64"), clamp((co.z + 60) / 60)))
    rnd = random.Random(16)
    for k in range(4):  # glowing window bands down our own tower
        z = -8 - k * 12
        for c, sz in (((0, -56.1, z), (100, 0.3, 4)), ((0, 56.1, z), (100, 0.3, 4)), ((-56.1, 0, z), (0.3, 100, 4)), ((56.1, 0, z), (0.3, 100, 4))):
            box(m.glow("80D8FF"), c, sz, (1, 1, 1))
    pal = [hx("#37474F"), hx("#455A64"), hx("#546E7A"), hx("#263238")]
    for (x, y, w, d, top) in ((-100, -90, 30, 30, 30), (-40, -110, 34, 26, 55), (30, -105, 28, 30, 18), (95, -85, 30, 34, 40), (-110, -10, 26, 40, -5), (110, 10, 28, 36, 12), (-95, 85, 30, 30, -12), (100, 90, 30, 30, 4)):
        box(m.rim, (x, y, (top - 60) / 2), (w, d, top + 60), lambda co, col=rnd.choice(pal): mix(shade(col, 0.7), col, clamp((co.z + 60) / 90)))
        for j in range(int((top + 60) / 8)):
            z = -56 + j * 8
            fy = y + d / 2 + 0.1 if y < 0 else y - d / 2 - 0.1
            fx = x + w / 2 + 0.1 if x < 0 else x - w / 2 - 0.1
            if rnd.random() < 0.7:
                box(m.glow("FFE082" if rnd.random() < 0.5 else "80D8FF"), (x, fy, z), (w * 0.85, 0.3, 2.4), (1, 1, 1))
            if rnd.random() < 0.7:
                box(m.glow("FFE082" if rnd.random() < 0.5 else "80D8FF"), (fx, y, z), (0.3, d * 0.85, 2.4), (1, 1, 1))
        ball(m.glow("FF1744"), (x, y, top + 1.5), 1.2, (1, 1, 1), sub=1)
    # AC units, antenna mast, water tower, drone dock
    for (x, y) in ((-48, -40), (-48, -28), (48, -40), (48, 30)):
        box(m.rim, (x, y, 3), (8, 10, 6), hx("#B0BEC5"))
        cyl(m.rim, (x, y, 6), 3, 0.6, hx("#455A64"), seg=14)
        for k in range(3):
            box(m.rim, (x, y, 6.7), (6, 0.3, 0.3), hx("#263238"), rz=k * 1.05)
    cyl(m.rim, (-46, 46, 0), 1.2, 40, hx("#90A4AE"), seg=6, r2=0.5)
    for k in range(4):
        tube(m.rim, [(-46, 46, 6 + k * 9), (-46 + 4, 46, 0)], 0.15, hx("#78909C"), seg=3, cap=False)
    ball(m.glow("FF1744"), (-46, 46, 40.6), 1.2, (1, 1, 1), sub=1)
    ball(m.glow("FF1744"), (-46, 46, 26), 0.8, (1, 1, 1), sub=1)
    lathe(m.rim, [(6, 10), (7, 12), (7, 22), (5, 26), (0.5, 28)], (48, -52 + 8, 0), seg=16, col=lambda z, a: mix(hx("#8D6E63"), hx("#A1887F"), 0.5 + 0.5 * math.sin(a * 8)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(m.rim, [(48 + sx * 4.5, -44 + sy * 4.5, 0), (48 + sx * 4, -44 + sy * 4, 10.5)], 0.4, hx("#5D4037"), seg=4)
    box(m.rim, (40, 48, 1), (14, 14, 2), hx("#37474F"))
    ring_flat(m.glow("40C4FF"), (40, 48), 4, 5, z=2.1, seg=28)
    for k in range(3):  # cleaning drones hovering
        x, y, z = (-20, -50, 16), (20, -52, 22), (0, -56, 30)
        p = Vector(((-20, -50, 16), (20, -52, 22), (0, -56, 30))[k])
        box(m.rim, p, (4, 4, 1.2), hx("#ECEFF1"))
        for sx in (-1, 1):
            for sy in (-1, 1):
                ring_flat(m.glow("80D8FF"), (p.x + sx * 2.6, p.y + sy * 2.6), 1.2, 1.5, z=p.z + 0.7, seg=14)
        ball(m.glow("FF5252"), p + Vector((0, 2.1, -0.4)), 0.5, (1, 1, 1), sub=0)
    for i, (x, y) in enumerate(corners(52)):
        mold_growth(m, (x, y), 4.5, 1700 + i, base=hx("#0277BD"), tip=hx("#B3E5FC"), glow="80D8FF")
    motes(m, "E1F5FE", 40, 23, rmin=40, rmax=78, zmax=40, rad=(0.12, 0.3))
    m.bg = (0.36, 0.55, 0.85)
    return m


# ------------------------------------------------------------ 17 Arctic Lab ---
def a17():
    m = ArenaMold("zone_17_arctic_lab", 7701)
    floor_tiles(m, 10, lambda i, j, x, y: mix(hx("#E3F2FD"), hx("#CFE8F7"), (i + j) % 2), hx("#78A6C8"), inset=0.25)
    for t in range(1, 10):  # glowing seams
        v = -45 + t * 9
        strip(m.glow("00E5FF"), [(v, -44.5), (v, 44.5)], 0.14, (1, 1, 1), z=0.025)
        strip(m.glow("00E5FF"), [(-44.5, v), (44.5, v)], 0.14, (1, 1, 1), z=0.025)
    rnd = random.Random(17)
    scatter_floor(m, rnd, 16, 2, 4.5, lambda co: mix(hx("#FFFFFF"), hx("#B3E5FC"), clamp(0.5 + fbm(co * 0.6, 2))), keep_clear, z=0.03, wob=0.5, seg=16)
    common(m, 17, "00E5FF", "84FFFF", hx("#B3E5FC"), hx("#FFFFFF"), hx("#B3E5FC"), hx("#E1F5FE"))
    walls(m, 2.2, lambda side, k, z: hx("#ECEFF1"), skip=gate_skip, cap_col=hx("#00B8D4"))
    outer_ground(m, lambda co: mix(hx("#E3F2FD"), hx("#FFFFFF"), clamp(0.5 + fbm(co * 0.06, 3))), d=92)
    # ice cliffs all around with huge glowing crystals
    for (x, y) in rim_spots(rnd, 22, 72, 92, avoid_gate=0):
        lump(m.rim, (x, y, 0), rnd.uniform(10, 18), lambda co: mix(hx("#90CAF9"), hx("#FFFFFF"), clamp(co.z / 26)), seed=rnd.randint(0, 999), sz=1.6, sub=1, amp=0.3, freq=1.2)
    for (x, y) in rim_spots(rnd, 12, 52, 68, avoid_gate=12):
        for k in range(5):
            d = Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1)).normalized()
            K.crystal(m.glass("84FFFF", 0.65), Vector((x, y, 0)), d, rnd.uniform(6, 16), rnd.uniform(1, 2.4))
        ball(m.glow("00E5FF"), (x, y, 1.5), 1.4, (1, 1, 1), sub=1)
    # cryo tanks with frozen cores, consoles, a big satellite dish, cryo blasters
    for k, (x, y) in enumerate(((-60, -54), (-44, -60), (44, -60), (60, -54))):
        cyl(m.rim, (x, y, 0), 5, 2, hx("#607D8B"), seg=16)
        cyl(m.glass("B2EBF2", 0.4), (x, y, 2), 4.4, 18, (1, 1, 1), seg=16)
        cyl(m.rim, (x, y, 20), 5, 2.4, hx("#607D8B"), seg=16)
        ball(m.glow("18FFFF"), (x, y, 10), 2.4, (1, 1, 1), sub=1, sz=1.5)
        for q in range(3):
            ring_flat(m.glow("84FFFF"), (x, y), 4.45, 4.7, z=5 + q * 5, seg=20)
    for (x, y) in ((-60, 14), (60, 14)):
        box(m.rim, (x, y, 4), (8, 20, 8), hx("#CFD8DC"), rz=0)
        box(m.rim, (x, y, 9), (6, 18, 4), hx("#37474F"), rx=0.4 if x < 0 else -0.4, rz=1.57)
        for q in range(3):
            box(m.glow(("18FFFF", "69F0AE", "FF4081")[q]), (x + (2.5 if x < 0 else -2.5), y - 5 + q * 5, 9.4), (0.3, 3.6, 2.2), (1, 1, 1))
    cyl(m.rim, (0, -70, 0), 2, 16, hx("#90A4AE"), seg=10)
    lathe(m.rim, [(0.1, 0), (6, 0.6), (11, 2.5), (14, 5)], (0, -70, 0), seg=24, col=hx("#ECEFF1"))
    # (the lathe dish sits at the base by default - tilt it up by building a second copy)
    dish = K.new_bm()
    lathe(dish, [(0.1, 0), (6, 0.6), (11, 2.5), (14, 5), (14.3, 5.2)], (0, 0, 0), seg=24, col=hx("#F5F5F5"))
    Mx = Matrix.Translation((0, -70, 22)) @ Matrix.Rotation(-0.9, 4, "X")
    for v in dish.verts:
        v.co = Mx @ v.co
    K.merge_into(m.rim, dish)
    dish.free()
    ball(m.glow("84FFFF"), (0, -64, 30), 1.4, (1, 1, 1), sub=1)
    for (x, y, rz) in ((-62, 46, -0.6), (62, 46, 0.6)):
        box(m.rim, (x, y, 3), (8, 8, 6), hx("#455A64"))
        d = Vector((math.sin(-rz), -math.cos(rz), 0.3)).normalized()
        cyl(m.rim, (x, y, 7), 2.4, 12, hx("#B0BEC5"), seg=12, axis=d, r2=1.6)
        tip = Vector((x, y, 7)) + d * 12
        ring_flat(m.glow("00E5FF"), (0, 0), 0, 0, z=-100) if False else ball(m.glow("00E5FF"), tip, 1.5, (1, 1, 1), sub=1)
    for k in range(30):  # snowfall
        ball(m.rim, (rnd.uniform(-80, 80), rnd.uniform(-80, 80), rnd.uniform(14, 46)), rnd.uniform(0.25, 0.5), hx("#FFFFFF"), sub=0)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1800 + i, base=hx("#0097A7"), tip=hx("#E0FFFF"), glow="84FFFF")
    motes(m, "E0FFFF", 60, 24, rmax=80, zmax=40, rad=(0.12, 0.35))
    m.bg = (0.62, 0.78, 0.92)
    return m


# --------------------------------------------------------------- 18 Volcano ---
def a18():
    m = ArenaMold("zone_18_volcano", 7801)
    basalt = [hx("#2A2523"), hx("#352E2B"), hx("#221D1B"), hx("#3D3431")]
    floor_hex(m, 3.6, lambda q, s, x, y: basalt[(q * 5 + s * 3) % 4], hx("#140F0D"), inset=0.35, slab=False)
    box(m.glow("FF3D00"), (0, 0, -0.65), (90, 90, 0.8), (1, 1, 1))  # lava glowing up through the cracks
    common(m, 18, "FF6E40", "FFD180", hx("#1C1210"), hx("#FF3D00"), hx("#1C1210"), hx("#3E2A22"))
    walls(m, 2.0, lambda side, k, z: hx("#2A1A14"), skip=gate_skip, cap_col=hx("#3E2A22"))
    # lava sea with rocky islands, a huge erupting volcano behind
    outer_ground(m, hx("#1A0F0B"), d=96, top=-5)
    for c, sz in (((0, -70.5), (192, 51, 0.4)), ((0, 70.5), (192, 51, 0.4)), ((-70.5, 0), (51, 90, 0.4)), ((70.5, 0), (51, 90, 0.4))):
        box(m.glow("FF5722"), (c[0], c[1], -2.2), sz, (1, 1, 1))
    rnd = random.Random(18)
    for (x, y) in rim_spots(rnd, 30, 50, 92, avoid_gate=8):
        lump(m.rim, (x, y, -3), rnd.uniform(3, 9), lambda co: mix(hx("#1C1513"), hx("#4A3A34"), clamp((co.z + 3) / 10)), seed=rnd.randint(0, 999), sz=rnd.uniform(0.6, 1.6), sub=1, amp=0.35)
    for k in range(8):
        disc(m.rim, (rnd.uniform(-2, 2), 47 + k * 4), 2.4, hx("#3E2A22"), z=-1.5, seg=10, wob=0.25, seed=k)
    lathe(m.rim, [(46, -5), (40, 8), (30, 22), (20, 36), (14, 42), (12, 44), (10, 41)], (0, -96, 0), seg=28, col=lambda z, a: mix(hx("#1C1513"), hx("#4E3B33"), clamp(z / 50) + 0.15 * math.sin(a * 7)))
    ball(m.glow("FF6E40"), (0, -96, 42.5), 10.5, (1, 1, 1), sub=2, sz=0.25)
    for k in range(7):  # lava rivers down the side facing the arena
        a = 0.45 + k * 0.37
        pts = []
        for q in range(10):
            z = 43 - q * 5
            r = 46 - (z + 5) * 34 / 49 + 0.8
            w = a + 0.08 * math.sin(q * 1.3 + k)
            pts.append(Vector((math.cos(w) * r, -96 + math.sin(w) * r, z)))
        tube(m.glow("FF9100" if k % 2 else "FF3D00"), pts, [0.9 + 0.12 * q for q in range(10)], (1, 1, 1), seg=6)
    for (x, y) in rim_spots(rnd, 34, 50, 94, avoid_gate=6):  # cooled crust plates drifting on the lava
        disc(m.rim, (x, y), rnd.uniform(2, 6), lambda co: mix(hx("#1A1210"), hx("#3A2A24"), clamp(0.5 + fbm(co * 0.4, 2))), z=-1.9, seg=9, wob=0.35, seed=rnd.randint(0, 999))
    for q in range(12):  # eruption: glowing bombs and smoke above the crater
        ball(m.glow("FFAB40" if q % 2 else "FF6E40"), (rnd.uniform(-12, 12), -96 + rnd.uniform(-8, 8), rnd.uniform(48, 70)), rnd.uniform(1.0, 2.4), (1, 1, 1), sub=1)
    for q in range(10):
        lump(m.rim, (rnd.uniform(-14, 14), -96 + rnd.uniform(-6, 6), rnd.uniform(52, 76)), rnd.uniform(5, 9), hx("#3A3230"), seed=q, sub=1, amp=0.25, seat=False)
    for (x, y) in ((-60, -40), (60, -40), (-60, 30), (60, 30), (-30, -60), (30, -60)):  # flame vents
        cyl(m.rim, (x, y, -3), 4.6, 6.6, hx("#2A1A14"), seg=12, r2=3)
        ring_flat(m.glow("FF6E40"), (x, y), 2.0, 3.0, z=3.65, seg=20)
        cyl(m.glass("FF6D00", 0.5), (x, y, 3.6), 2.6, 12, (1, 1, 1), seg=10, r2=0.4)
        cyl(m.glass("FFD180", 0.55), (x, y, 3.6), 1.4, 8, (1, 1, 1), seg=8, r2=0.2)
    for (x, y) in rim_spots(rnd, 14, 48, 60, avoid_gate=12):  # jagged obsidian spikes
        d = Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 1)).normalized()
        K.crystal(m.rim, Vector((x, y, -2)), d, rnd.uniform(6, 14), rnd.uniform(1.2, 2.4), color=hx("#16101A"))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 1900 + i, base=hx("#5D1F0F"), tip=hx("#FFAB91"), glow="FF6E40", z=-1)
    motes(m, "FFAB40", 90, 25, rmax=90, zmax=40, rad=(0.15, 0.4))
    m.bg = (0.20, 0.10, 0.10)
    return m


# -------------------------------------------------------------- 19 Moon Base ---
def a19():
    m = ArenaMold("zone_19_moon_base", 7901)
    floor_tiles(m, 9, lambda i, j, x, y: mix(hx("#9EA3AD"), hx("#B9BEC7"), (i + j) % 2), hx("#4A4F5A"), inset=0.3)
    for t in range(1, 9):
        v = -45 + t * 10
        strip(m.glow("B388FF"), [(v, -44.5), (v, 44.5)], 0.18, (1, 1, 1), z=0.025)
        strip(m.glow("B388FF"), [(-44.5, v), (44.5, v)], 0.18, (1, 1, 1), z=0.025)
    common(m, 19, "B388FF", "D1C4E9", hx("#ECEFF1"), hx("#7C4DFF"), hx("#ECEFF1"), hx("#B0BEC5"))
    walls(m, 1.8, lambda side, k, z: hx("#CFD8DC"), skip=gate_skip, cap_col=hx("#7C4DFF"))
    rnd = random.Random(19)
    outer_ground(m, lambda co: mix(hx("#7E7E84"), hx("#B8B8BE"), clamp(0.5 + 0.9 * fbm(co * 0.05, 4, 19))), d=96)
    for (x, y) in rim_spots(rnd, 18, 52, 92, avoid_gate=10):  # craters
        r = rnd.uniform(3, 9)
        K.ring_tube(m.rim, Vector((x, y, -0.3)), Vector((0, 0, 1)), r, r * 0.25, seg=20, tseg=5, color=hx("#9A9AA0"))
        disc(m.rim, (x, y), r * 0.9, hx("#6A6A70"), z=0.0, seg=16)
    # habitat domes, a rocket on its pad, solar panels, radiation rings, a rover, Earth
    for (x, y, r) in ((-62, -50, 14), (58, -56, 10), (-64, 34, 9)):
        K.add_uvs(m.glass("D1C4E9", 0.35), Matrix.Translation((x, y, 0)), u=24, vseg=12, r=r, color=(1, 1, 1))
        cyl(m.rim, (x, y, -0.4), r * 1.04, 1.2, hx("#B0BEC5"), seg=24)
        cyl(m.rim, (x, y, 0.6), r * 0.3, r * 0.5, hx("#ECEFF1"), seg=12)
        ball(m.glow("B388FF"), (x, y, r * 0.5 + 1.2), r * 0.15, (1, 1, 1), sub=1)
        for q in range(5):
            lump(m.rim, (x + math.cos(q * 1.3) * r * 0.6, y + math.sin(q * 1.3) * r * 0.6, 0.6), r * 0.15, hx("#66BB6A"), seed=q, sub=1, amp=0.3)
    cyl(m.rim, (62, 30, -0.2), 9, 2, hx("#455A64"), seg=16)
    lathe(m.rim, [(0.1, 2), (4.5, 2.5), (5, 8), (5, 30), (4, 36), (2, 41), (0.1, 44)], (62, 30, 0), seg=20, col=lambda z, a: hx("#ECEFF1") if z < 34 or z > 38 else hx("#E53935"))
    for q in range(4):
        a = q * math.pi / 2 + 0.785
        box(m.rim, (62 + math.cos(a) * 6, 30 + math.sin(a) * 6, 6), (1.0, 4, 10), hx("#E53935"), rz=a + 1.57)
    for q in range(3):
        cyl(m.glow("FFAB40"), (62, 30, 2), 2.6 - q * 0.6, -1.0 if False else 0.4, (1, 1, 1), seg=12)
        ball(m.glass("FFD180", 0.45), (62 + rnd.uniform(-3, 3), 30 + rnd.uniform(-3, 3), 1.2), 3 + q, (1, 1, 1), sub=1, sz=0.5)
    for k in range(4):
        x = -30 + k * 20
        cyl(m.rim, (x, -66, -0.2), 0.5, 6, hx("#90A4AE"), seg=6)
        box(m.rim, (x, -66, 7), (16, 8, 0.6), lambda co: mix(hx("#1A237E"), hx("#3949AB"), 0.5 + 0.5 * math.sin(co.x * 3)), rx=0.5)
    for (x, y) in ((-60, -6), (60, -10)):
        for q in range(3):
            ring_flat(m.glow("D1C4E9" if q % 2 else "B388FF"), (x, y), 3 + q * 2.2, 3.6 + q * 2.2, z=6 + q * 3, seg=32)
        cyl(m.rim, (x, y, -0.2), 1.6, 14, hx("#7C4DFF"), seg=10)
        ball(m.glow("E040FB"), (x, y, 15), 2.0, (1, 1, 1), sub=1)
    box(m.rim, (-40, 60, 3.4), (12, 7, 3), hx("#ECEFF1"))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(m.rim, (-40 + sx * 5, 60 + sy * 4, 1.8), 1.8, 1.2, hx("#424242"), seg=10, axis=Vector((0, sy, 0)))
    cyl(m.rim, (-40, 60, 5), 0.3, 6, hx("#90A4AE"), seg=4)
    ball(m.rim, (-40, 60, 11), 1.6, hx("#B0BEC5"), sub=1, sz=0.3)
    ball(m.rim, (-30, -120, 70), 22, lambda co: hx("#1E88E5") if fbm(co * 0.08, 3, 2) < 0.05 else hx("#43A047"), sub=3)
    ball(m.glass("E3F2FD", 0.3), (-30, -120, 70), 23.5, (1, 1, 1), sub=3)
    for k in range(70):  # starfield
        x, y = rnd.uniform(-120, 120), rnd.uniform(-130, -90)
        ball(m.glow("FFFFFF"), (x, y, rnd.uniform(30, 110)), rnd.uniform(0.2, 0.6), (1, 1, 1), sub=0)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 2000 + i, base=hx("#4527A0"), tip=hx("#E1BEE7"), glow="B388FF")
    motes(m, "E1BEE7", 50, 26, rmax=88, zmax=40, rad=(0.12, 0.35))
    m.bg = (0.05, 0.05, 0.12)
    return m


# --------------------------------------------------- 20 Cosmic Sterilizer HQ ---
def a20():
    m = ArenaMold("zone_20_cosmic_sterilizer_hq", 8001)
    floor_tiles(m, 15, lambda i, j, x, y: mix(hx("#1A1024"), hx("#2A1A3A"), ((i * 7 + j * 11) % 5) / 5), hx("#0B0610"), inset=0.12)
    rnd = random.Random(20)
    cols = ("7C4DFF", "FF4DD2", "FFD23F")
    for k in range(26):  # circuit traces
        x, y = rnd.choice((-42, -36, -30, 30, 36, 42)), rnd.uniform(-42, 42)
        if rnd.random() < 0.5:
            x, y = y, x
        if keep_clear(x, y):
            continue
        pts = [(x, y)]
        for q in range(4):
            if q % 2 == 0:
                x = max(-44, min(44, x + rnd.choice((-1, 1)) * rnd.uniform(4, 10)))
            else:
                y = max(-44, min(44, y + rnd.choice((-1, 1)) * rnd.uniform(4, 10)))
            pts.append((x, y))
        c = cols[k % 3]
        strip(m.glow(c), pts, 0.25, (1, 1, 1), z=0.03)
        disc(m.glow(c), pts[-1], 0.6, (1, 1, 1), z=0.035, seg=10)
    for r, c in ((20, "7C4DFF"), (24, "FF4DD2")):
        ring_flat(m.glow(c), (0, 0), r, r + 0.4, z=0.03, seg=72)
    common(m, 20, "FFD23F", "FF4DD2", hx("#FFC21A"), hx("#141018"), hx("#141018"), hx("#FFC21A"), outline="7C4DFF")
    walls(m, 2.2, lambda side, k, z: hx("#141018") if k % 2 else hx("#2A1A3A"), skip=gate_skip, cap_col=hx("#FFC21A"))
    outer_ground(m, lambda co: mix(hx("#120A1A"), hx("#24143A"), clamp(0.5 + fbm(co * 0.06, 2))), d=96)
    for side in range(4):  # glowing rails around the rim
        c, sz = (((0, -50, 0.1), (100, 0.6, 0.2)), ((0, 50, 0.1), (100, 0.6, 0.2)), ((-50, 0, 0.1), (0.6, 100, 0.2)), ((50, 0, 0.1), (0.6, 100, 0.2)))[side]
        box(m.glow(cols[side % 3]), c, sz, (1, 1, 1))
    # THE MEGA STERILIZER: a colossal reactor core at the back, ringed and crackling
    lathe(m.rim, [(30, -1), (26, 6), (18, 10), (14, 14)], (0, -86, 0), seg=32, col=lambda z, a: mix(hx("#1A1024"), hx("#3A2450"), 0.5 + 0.5 * math.sin(a * 8)))
    for k in range(8):
        a = 2 * math.pi * k / 8
        p = Vector((math.cos(a) * 22, -86 + math.sin(a) * 22, 0))
        tube(m.rim, [p, p * 0.8 + Vector((0, -86 * 0.2, 30)), Vector((math.cos(a) * 8, -86 + math.sin(a) * 8, 46))], [2.4, 1.8, 1.2], hx("#FFC21A") if k % 2 else hx("#2A1A3A"), seg=8)
    ball(m.glow("FFD23F"), (0, -86, 44), 11, (1, 1, 1), sub=2)
    ball(m.glass("FF4DD2", 0.3), (0, -86, 44), 14, (1, 1, 1), sub=2)
    for k, (c, r, tilt) in enumerate((("7C4DFF", 20, 0.3), ("FF4DD2", 24, -0.5), ("FFD23F", 28, 1.1), ("7C4DFF", 32, -1.2))):
        K.ring_tube(m.glow(c), Vector((0, -86, 44)), Vector((math.sin(tilt), 0.3, math.cos(tilt))).normalized(), r, 0.6, seg=56, tseg=6, color=(1, 1, 1))
    for q in range(10):  # lightning arcs off the core
        a = rnd.uniform(0, 6.28)
        pts = [Vector((0, -86, 44))]
        for s in range(5):
            pts.append(pts[-1] + Vector((math.cos(a) * 4 + rnd.uniform(-2, 2), math.sin(a) * 3 + rnd.uniform(-2, 2), rnd.uniform(-3, 3))))
        tube(m.glow("FFFFFF" if q % 2 else "E1BEE7"), pts, 0.25, (1, 1, 1), seg=4)
    # sterilizer towers left and right, each a stack of glowing rings
    for sx in (-1, 1):
        for k, y in enumerate((-56, -20, 20, 56)):
            x = sx * (66 + 4 * (k % 2))
            h = 30 + 10 * ((k + (sx > 0)) % 2)
            lathe(m.rim, [(6, 0), (5, 4), (4, h), (5.5, h + 2), (2, h + 6)], (x, y, 0), seg=16, col=lambda z, a: mix(hx("#141018"), hx("#3A2450"), 0.5 + 0.5 * math.sin(a * 4)))
            for q in range(4):
                ring_flat(m.glow(cols[(k + q) % 3]), (x, y), 4.6, 6.0, z=6 + q * (h - 8) / 4, seg=24)
            ball(m.glow(cols[k % 3]), (x, y, h + 7), 2.2, (1, 1, 1), sub=1)
    # floating hologram rings and a starfield of nebula glow
    for k in range(5):
        ring_flat(m.glow(cols[k % 3]), (rnd.uniform(-60, 60), rnd.uniform(-70, -55)), 3, 3.5, z=rnd.uniform(20, 40), seg=28)
    for k in range(90):
        x, y = rnd.uniform(-130, 130), rnd.uniform(-130, -95)
        ball(m.glow(("FFFFFF", "E1BEE7", "FFD23F")[k % 3]), (x, y, rnd.uniform(20, 100)), rnd.uniform(0.25, 0.8), (1, 1, 1), sub=0)
    for k in range(6):
        lump(m.glass(("7C4DFF", "FF4DD2")[k % 2], 0.18), (rnd.uniform(-110, 110), rnd.uniform(-125, -105), rnd.uniform(40, 90)), rnd.uniform(14, 24), (1, 1, 1), seed=k, sub=1, amp=0.3, seat=False)
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 6, 2100 + i, base=hx("#6A1B9A"), tip=hx("#FFD23F"), glow="FFD23F")
    motes(m, "FFD23F", 50, 27, rmax=90, zmax=44, rad=(0.15, 0.4))
    motes(m, "FF4DD2", 50, 28, rmax=90, zmax=44, rad=(0.15, 0.4))
    m.bg = (0.06, 0.03, 0.10)
    return m


ASSETS_D = [("zone_13_cheese_factory", a13), ("zone_14_subway_tunnels", a14), ("zone_15_greenhouse", a15),
            ("zone_16_skyscraper", a16), ("zone_17_arctic_lab", a17), ("zone_18_volcano", a18),
            ("zone_19_moon_base", a19), ("zone_20_cosmic_sterilizer_hq", a20)]
