# arenas_w2_b.py - World 2 (Planet Sterilia) zone arenas 26-30. Same layout contract and the
# same in-game slot rules as arenas_w2_a.py (whose shared helpers this module imports): the
# ledge, gate and hero props go in the "Hero" part via `with m.slot():`, far scenery in "Rim".

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_planks, floor_hex, floor_grid_fn, motes, outer_ground)
from arenas_a import keep_clear
from arenas_w2_a import (W2Arena, common_w2, placed, clear_strip, floor_spots, far_spots, rock,
                         mesas, puffs, spore_colony, cool, puffball, ringed_planet)


# --------------------------------------------------------------- 26 Mop Marsh ---
def mop_willow(m, x, y, h, seed, lean=(0.0, 0.0), strands=(hx("#F4ECFF"), hx("#D9C4FF"), hx("#FFC9E6"))):
    """Mop-head willow: a striped mop-handle trunk with a giant cotton mop head drooping like a willow."""
    rnd = random.Random(seed)
    top = Vector((x + lean[0], y + lean[1], h))
    tube(m.rim, [(x, y, -0.8), Vector((x, y, -0.8)).lerp(top, 0.5), top], [1.5, 1.3, 1.2],
         lambda t: hx("#5FD8C8") if (t * 9) % 2 < 1 else hx("#FFFFFF"), seg=8)
    cyl(m.rim, (top.x, top.y, h - 1.0), 3.0, 3.4, lambda t: hx("#AEF745") if t < 0.5 else hx("#7FD62F"), seg=12)
    for k in range(30):
        a = 2 * math.pi * k / 30 + rnd.uniform(-0.08, 0.08)
        out = rnd.uniform(5, 9)
        drop = rnd.uniform(14, 24)
        p0 = top + Vector((math.cos(a) * 2.4, math.sin(a) * 2.4, 1.2))
        p1 = top + Vector((math.cos(a) * out * 0.7, math.sin(a) * out * 0.7, 3.0))
        p2 = top + Vector((math.cos(a) * out, math.sin(a) * out, -drop * 0.45))
        p3 = top + Vector((math.cos(a) * (out + 0.6), math.sin(a) * (out + 0.6), -drop))
        tube(m.rim, [p0, p1, p2, p3], [0.75, 0.75, 0.7, 0.6], strands[k % len(strands)], seg=5)
    ball(m.rim, top + Vector((0, 0, 2.4)), 4.0, strands[0], sub=1, sz=0.6)


def bucket(m, x, y, r, h, body, rim, seed, wringer=False, water=0.55):
    """Giant mop bucket sunk in the marsh, brimming with rinse water."""
    lathe(m.rim, [(r * 0.78, -3.5), (r * 0.85, h * 0.3), (r, h), (r * 1.06, h + 0.3), (r * 1.06, h + 1.2), (r * 0.94, h + 1.2), (r * 0.94, h * 0.5), (0.1, h * 0.5)],
          (x, y, 0), seg=22, col=lambda z, a: rim if z > h - 0.2 else mix(cool(body, 0.82), body, clamp(z / h)))
    cyl(m.glass("7FE6FF", water), (x, y, h - 1.6), r * 0.93, 0.4, (1, 1, 1), seg=22)
    for k in range(5):
        a = random.Random(seed + k).uniform(0, 6.28)
        ball(m.rim, (x + math.cos(a) * r * 0.5, y + math.sin(a) * r * 0.5, h - 1.2), random.Random(seed - k).uniform(1.0, 2.0), hx("#F4ECFF"), sub=1, sz=0.6)
    pts = [Vector((x + math.cos(a) * r * 1.02, y, h + math.sin(a) * r * 0.9)) for a in [math.pi * q / 10 for q in range(11)]]
    tube(m.rim, pts, 0.45, hx("#E9E4FF"), seg=5)
    if wringer:
        for sx in (-1, 1):
            box(m.rim, (x + sx * r * 0.7, y, h + 4), (1.2, 2.4, 8), rim)
        for dz in (2.8, 5.2):
            cyl(m.rim, (x - r * 0.7, y, h + dz), 1.1, r * 1.4, hx("#FF7FB8"), seg=10, axis=Vector((1, 0, 0)))
        tube(m.rim, [(x + r * 0.7, y, h + 7), (x + r * 0.7 + 3, y, h + 12)], 0.6, rim, seg=6)


def a26():
    m = W2Arena("zone_26_mop_marsh", 7601, "AEF745")
    rnd = random.Random(26)
    boards = [hx("#8FD0EE"), hx("#A4DCF4"), hx("#7EC4E8"), hx("#9AD6F2")]
    floor_planks(m, 6, lambda r, k, rnd2: shade(rnd2.choice(boards), rnd2.uniform(0.95, 1.05)), hx("#3E66C8"), length=(12, 30), seed=26)
    for k in range(10):  # wet mop swirls left on the freshly mopped boardwalk
        cx, cy = rnd.uniform(-34, 34), rnd.uniform(-34, 34)
        if keep_clear(cx, cy) or abs(cx) < 16 and abs(cy) < 16:
            continue
        r = rnd.uniform(3, 6)
        a0 = rnd.uniform(0, 6.28)
        strip(m.tex, [(cx + math.cos(a0 + t * 0.25) * r, cy + math.sin(a0 + t * 0.25) * r) for t in range(14)], 0.9, hx("#C2EDFC"), z=0.02)
    floor_spots(m, rnd, 14, (1.2, 2.6), hx("#D2F3FF"), z=0.016, wob=0.5, seg=14, avoid_unit=True)  # puddles
    common_w2(m, 26, hx("#7FD62F"), hx("#3E66C8"), hx("#F4FFE0"), hx("#AEF745"), 2.0,
              lambda side, k, z: hx("#5FC7B0") if k % 2 else hx("#7FDCC0"), hx("#AEF745"))
    # marsh water just under the floor all round (below the floor, so it stays in game)
    for c, sz in (((0, -68), (180, 46, 0.2)), ((0, 68), (180, 46, 0.2)), ((-68, 0), (46, 90, 0.2)), ((68, 0), (46, 90, 0.2))):
        box(m.glass("5FD8C0", 0.5), (c[0], c[1], -0.8), sz, (1, 1, 1))
    outer_ground(m, hx("#2F9C8C"), d=90, top=-3.5)
    with m.slot():
        for k, (x, y, h, lean) in enumerate(((-64, -30, 52, (-3, 0)), (-76, 20, 46, (-2, 2)), (66, -22, 54, (3, -1)), (62, 34, 42, (2, 1)), (-88, -6, 40, (0, 0)), (90, 6, 44, (0, 0)))):
            mop_willow(m, x, y, h, 2601 + k, lean)
        bucket(m, -60, 2, 9, 10, hx("#FFD84A"), hx("#FF7FB8"), 2610, wringer=True)
        bucket(m, 72, 14, 10, 11, hx("#5FB8FF"), hx("#FFE066"), 2611)
        bucket(m, -64, 44, 6, 7, hx("#FF7FB8"), hx("#AEF745"), 2612)
        bucket(m, 60, -46, 6, 7, hx("#B07BFF"), hx("#FFE066"), 2613)
        # a giant mop propped against the yellow bucket, head drooping above the cliffs
        tube(m.rim, [(-82, -44, -0.8), (-70, -20, 26), (-62, 2, 50)], 1.3, lambda t: hx("#FF7FB8") if (t * 10) % 2 < 1 else hx("#FFFFFF"), seg=8)
        for k in range(16):
            a = 2 * math.pi * k / 16
            p0 = Vector((-62, 2, 50))
            tube(m.rim, [p0, p0 + Vector((math.cos(a) * 4, math.sin(a) * 4, 1)), p0 + Vector((math.cos(a) * 6, math.sin(a) * 6, -9))], 0.7, (hx("#FFFFFF"), hx("#C9F2FF"))[k % 2], seg=5)
        for k in range(14):  # lime cattails with lilac fluff
            x = rnd.choice((-1, 1)) * rnd.uniform(50, 92)
            y = rnd.uniform(-46, 46)
            hh = rnd.uniform(10, 22)
            tube(m.rim, [(x, y, -0.8), (x + 0.4, y, hh)], 0.3, hx("#7FD62F"), seg=4)
            cyl(m.rim, (x + 0.35, y, hh - 3.5), 0.9, 3.2, hx("#C9A6FF"), seg=8)
        for k in range(10):  # floating marsh pads
            x = rnd.choice((-1, 1)) * rnd.uniform(52, 92)
            y = rnd.uniform(-44, 44)
            disc(m.rim, (x, y), rnd.uniform(2, 4.5), hx("#AEF745"), z=-0.55, seg=12, wob=0.2, seed=k)
        for i, (x, y) in enumerate(((-52, -14), (54, -2))):
            spore_colony(m, (x, y), 4, 2690 + i, "E9B8FF", z=-0.5)
    # far: more willows and buckets across the marsh, distant mesas
    for k, (x, y) in enumerate(far_spots(rnd, 9, 62, 86)):
        mop_willow(m, x, y, rnd.uniform(34, 46), 2650 + k)
    for k, (x, y) in enumerate(far_spots(rnd, 5, 62, 86)):
        bucket(m, x, y, rnd.uniform(6, 9), rnd.uniform(6, 9), (hx("#FFD84A"), hx("#5FB8FF"), hx("#FF7FB8"))[k % 3], hx("#FFFFFF"), 2670 + k, water=0.5)
    mesas(m, rnd, 8, hx("#B8A8F5"), hx("#C9FF8A"), rmin=74, rmax=88)
    motes(m, "E6FFC2", 60, 2602, rmax=82, zmax=40, rad=(0.15, 0.4))
    m.bg = (0.70, 0.90, 0.96)
    return m.done()


# ------------------------------------------------------------ 27 Citrus Grove ---
def lemon_tree(m, x, y, h, seed, fruit=hx("#FFE135")):
    rnd = random.Random(seed)
    tube(m.rim, [(x, y, -0.5), (x + 0.8, y, h * 0.35), (x, y + 0.6, h * 0.6)], [2.4, 1.8, 1.5], lambda t: mix(hx("#7A5FD0"), hx("#A98BEF"), t), seg=8)
    for k in range(6):
        a = k * 1.1 + rnd.uniform(0, 0.4)
        d = 5.5 if k else 0
        lump(m.rim, (x + math.cos(a) * d, y + math.sin(a) * d, h * 0.72 + rnd.uniform(-1, 3)), rnd.uniform(7, 9.5),
             (lambda co, z0=h * 0.55: mix(hx("#22B85A"), hx("#8FF06A"), clamp((co.z - z0) / 16))), seed=seed + k, sub=1, amp=0.2, freq=1.6, seat=False)
    for k in range(20):
        a = rnd.uniform(0, 6.28)
        el = rnd.uniform(-0.3, 0.9)
        rr = rnd.uniform(10, 13)
        c = (x + math.cos(a) * rr * math.cos(el) * 0.9, y + math.sin(a) * rr * math.cos(el) * 0.9, h * 0.75 + math.sin(el) * rr * 0.75)
        f = fruit if k % 5 else (hx("#9BF03F") if k % 2 else hx("#FF9F2F"))
        ball(m.rim, c, 2.6, f, sub=1, sx=0.85, sy=0.85, sz=1.15)
        ball(m.rim, (c[0], c[1], c[2] - 3.0), 0.6, shade(f, 0.85), sub=0)


def lemon_half(m, x, y, r, rz, tilt):
    """Giant cut lemon half: yellow dome, pale segmented cut face."""
    M = Matrix.Translation(Vector((x, y, r * 0.55))) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(tilt, 4, "X")

    def build(bm):
        lathe(bm, [(0.1, -r), (r * 0.6, -r * 0.82), (r * 0.9, -r * 0.45), (r, 0), (r * 0.96, 0.1)], (0, 0, 0), seg=22, col=hx("#FFD62A"))
        cyl(bm, (0, 0, 0.05), r * 0.94, 0.5, hx("#FFF6C8"), seg=22)
        for k in range(10):
            a = 2 * math.pi * k / 10
            box(bm, (math.cos(a) * r * 0.45, math.sin(a) * r * 0.45, 0.6), (r * 0.78, 0.35, 0.2), hx("#FFFFFF"), rz=a)
            ball(bm, (math.cos(a + 0.31) * r * 0.55, math.sin(a + 0.31) * r * 0.55, 0.55), r * 0.16, hx("#FFE45C"), sub=1, sz=0.3)
        cyl(bm, (0, 0, 0.55), r * 0.12, 0.3, hx("#FFFFFF"), seg=10)
    placed(m.rim, M, build)


def spray_bottle(bm, body, label, head):
    """Local space: base at z=0, trigger head on top facing -y."""
    lathe(bm, [(0.1, 0), (6.5, 0.3), (7, 2), (7, 20), (5.5, 25), (2.6, 27), (2.6, 30), (0.1, 30.2)], (0, 0, 0), seg=18,
          col=lambda z, a: label if 7 < z < 15 else body, sy=0.75)
    box(bm, (0, -1, 33), (5.6, 9, 6), head)
    box(bm, (0, -6.2, 33.8), (2.2, 2.4, 2.4), shade(head, 0.85))
    box(bm, (0, -3.6, 28.2), (1.6, 2.2, 5.5), shade(head, 0.9), rx=0.35)
    tube(bm, [(0, 1, 30), (0, 0.6, 15), (0, 0.4, 1)], 0.35, hx("#FFFFFF"), seg=4)


def a27():
    m = W2Arena("zone_27_citrus_grove", 7701, "45F76F")
    rnd = random.Random(27)
    floor_tiles(m, 12, lambda i, j, x, y: mix(mix(hx("#FFF0A0"), hx("#C9F5B4"), (i + j) % 2), hx("#9BE88F"), clamp((max(abs(x), abs(y)) - 31) / 14)),
                hx("#5FC77F"), inset=0.15, var=0.05)
    for x, y in ((-38, -36), (36, 38), (39, -20), (-40, 18), (-20, -40), (24, -40)):  # glossy lemon polish puddles
        disc(m.tex, (x, y), rnd.uniform(2.4, 3.6), hx("#FFD83A"), z=0.016, seg=18, wob=0.45, seed=int(x * y))
        disc(m.tex, (x + 0.6, y + 0.5), 0.8, hx("#FFF8C8"), z=0.03, seg=10)
    floor_spots(m, rnd, 30, (0.3, 0.6), hx("#FFE45C"), z=0.025, wob=0.2, seg=8, avoid_unit=True)  # drips
    common_w2(m, 27, hx("#2FC75A"), hx("#FFD83A"), hx("#FFFFFF"), hx("#8FF0A0"), 2.2,
              lambda side, k, z: hx("#FFB347") if k % 2 else hx("#FFC86A"), hx("#FFF6C8"))
    with m.slot():
        for k, (x, y, h) in enumerate(((-62, -32, 44), (-76, 10, 50), (-58, 36, 36), (64, -36, 48), (78, 10, 40), (60, 36, 46))):
            lemon_tree(m, x, y, h, 2701 + k)
        lemon_half(m, -56, -2, 9, 1.4, 0.2)
        lemon_half(m, 56, -6, 8, -1.6, -0.9)
        # a planet-sized lemon polish spray bottle misting the grove
        M = Matrix.Translation(Vector((86, -16, -0.5))) @ Matrix.Rotation(-1.2, 4, "Z") @ Matrix.Rotation(0.08, 4, "X")
        placed(m.rim, M, lambda bm: spray_bottle(bm, hx("#FFE45C"), hx("#45F76F"), hx("#FFFFFF")))
        nz = M @ Vector((0, -7.4, 33.8))
        d = (M.to_3x3() @ Vector((0, -1, 0))).normalized()
        cyl(m.glass("FFF2A8", 0.35), nz, 1.0, 16, (1, 1, 1), seg=12, r2=6, axis=d)
        for k in range(12):
            p = nz + d * rnd.uniform(3, 18) + Vector((rnd.uniform(-3, 3), rnd.uniform(-3, 3), rnd.uniform(-3, 3)))
            ball(m.glass("FFF2A8", 0.35), p, rnd.uniform(0.4, 1.0), (1, 1, 1), sub=0)
        for k, (x, y) in enumerate(((-52, 18), (54, 20), (-84, -40), (86, 34), (-86, 40), (52, -46))):  # polish puddles
            cyl(m.glass("FFD83A", 0.6), (x, y, -0.45), rnd.uniform(3, 5), 0.35, (1, 1, 1), seg=16)
        for k in range(14):  # fallen lemons
            x = rnd.choice((-1, 1)) * rnd.uniform(50, 90)
            y = rnd.uniform(-44, 44)
            ball(m.rim, (x, y, 1.0), rnd.uniform(1.4, 2.0), hx("#FFE135") if k % 4 else hx("#9BF03F"), sub=1, sx=1.15, sy=0.85, sz=0.85)
        for i, (x, y) in enumerate(((-50, -16), (52, 8))):
            spore_colony(m, (x, y), 4, 2790 + i, "E9B8FF")
    # far: grove rows on rolling green, distant mesas, a giant lemon on the horizon
    outer_ground(m, lambda co: mix(hx("#7FDC6F"), hx("#B4F08A"), clamp(0.5 + fbm(co * 0.05, 3, 8))), d=90)
    for k, (x, y) in enumerate(far_spots(rnd, 12, 62, 86)):
        lemon_tree(m, x, y, rnd.uniform(30, 42), 2750 + k)
    ball(m.rim, (40, -84, 22), 16, hx("#FFD62A"), sub=2, sx=1.25, sy=0.9, sz=0.9)
    ball(m.rim, (61, -84, 22), 2.4, hx("#FFC21A"), sub=1)
    mesas(m, rnd, 8, hx("#B8A8F5"), hx("#C9FF8A"), rmin=74, rmax=88, avoid=((40, -84, 20),))
    motes(m, "FFF6B0", 60, 2702, rmax=82, zmax=40, rad=(0.15, 0.4))
    m.bg = (0.68, 0.90, 0.99)
    return m.done()


# ---------------------------------------------------------------- 28 Wax Peaks ---
def wax_peak(m, x, y, h, r, bands, seed):
    """Glossy wax mountain: rounded cone in pastel candle-wax layers with drips down the sides."""
    rnd = random.Random(seed)
    prof = [(r, -0.5), (r * 0.92, h * 0.2), (r * 0.72, h * 0.45), (r * 0.48, h * 0.7), (r * 0.28, h * 0.88), (r * 0.12, h * 0.97), (0.1, h)]

    def rad(z):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return 0.1
    n = len(bands)
    lathe(m.rim, prof, (x, y, 0), seg=22, col=lambda z, a: bands[min(n - 1, int(clamp(z / h) * n))])
    for k in range(9):  # drips
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.2, 0.2)
        z0 = h * rnd.uniform(0.62, 0.8)
        z1 = z0 - rnd.uniform(6, 14)
        pts = [Vector((x + math.cos(a) * (rad(z) + 0.2), y + math.sin(a) * (rad(z) + 0.2), z)) for z in (z0, (z0 + z1) / 2, z1)]
        tube(m.rim, pts, [1.0, 0.9, 0.8], bands[-1], seg=6)
        ball(m.rim, pts[-1], 1.3, bands[-1], sub=1, sz=1.2)
    ball(m.rim, (x, y, h - 0.6), r * 0.16, bands[-1], sub=1, sz=0.7)


def buffing_wheel(m, x, y, r, h_c, cols, axis_y=True):
    """Upright giant buffing wheel on an axle stand: stacked fluffy pads and a hub."""
    ax = Vector((0, 1, 0)) if axis_y else Vector((1, 0, 0))
    side = Vector((1, 0, 0)) if axis_y else Vector((0, 1, 0))
    c = Vector((x, y, h_c))
    for k in range(4):
        p = c + ax * (-3 + k * 1.6)
        cyl(m.rim, p, r * (0.96 if k % 2 else 1.0), 1.5, cols[k % len(cols)], seg=26, axis=ax)
        K.ring_tube(m.rim, p + ax * 0.75, ax, r * (0.96 if k % 2 else 1.0), 0.7, seg=26, tseg=5, color=shade(cols[k % len(cols)], 1.15))
    cyl(m.rim, c + ax * -4.5, r * 0.25, 9, hx("#B07BFF"), seg=14, axis=ax)
    cyl(m.rim, c + ax * -9, 0.9, 18, hx("#E9E4FF"), seg=8, axis=ax)
    for s in (-1, 1):
        foot = c + ax * (s * 7.5)
        tube(m.rim, [foot + side * 5 - Vector((0, 0, h_c + 0.5)), foot, foot - side * 5 - Vector((0, 0, h_c + 0.5))], 1.0, hx("#7F64D8"), seg=6)


def a28():
    m = W2Arena("zone_28_wax_peaks", 7801, "45EEF7")
    rnd = random.Random(28)
    floor_tiles(m, 9, lambda i, j, x, y: mix(mix(hx("#A8F0F0"), hx("#D2F8F6"), (i + j) % 2), hx("#8FDDE8"), clamp((max(abs(x), abs(y)) - 31) / 14)),
                hx("#4FB8D0"), inset=0.22, var=0.04)
    for k in range(7):  # glossy sheen streaks across the polished wax
        o = -44 + k * 14
        clear_strip(m, (o, -44), (o + 30, -14), 0.9, hx("#E8FFFE"), z=0.02)
        clear_strip(m, (o + 12, 14), (o + 42, 44), 0.6, hx("#E8FFFE"), z=0.02)
    for x, y in ((-40, -38), (38, 34), (40, -30), (-38, 30)):  # little wax drops
        disc(m.tex, (x, y), 1.8, hx("#FFC2DA"), z=0.016, seg=16, wob=0.3, seed=int(x - y))
    common_w2(m, 28, hx("#4FB8D0"), hx("#FFC2DA"), hx("#FFFFFF"), hx("#9FF5FA"), 2.4,
              lambda side, k, z: hx("#FFB8D6") if k % 2 else hx("#D2B8FF"), hx("#FFF4DE"))
    with m.slot():
        wax_peak(m, -70, -24, 52, 18, (hx("#E9709F"), hx("#FF9FC4"), hx("#FFC9A6"), hx("#FFF0D2")), 2801)
        wax_peak(m, -66, 30, 38, 14, (hx("#8F6FE8"), hx("#B79CFF"), hx("#D9C9FF"), hx("#F6F0FF")), 2802)
        wax_peak(m, 74, -12, 58, 19, (hx("#3FB8D8"), hx("#7FDDEE"), hx("#C2F5F5"), hx("#FFFFFF")), 2803)
        wax_peak(m, 64, 38, 32, 12, (hx("#FF9A5C"), hx("#FFC28A"), hx("#FFE2B8"), hx("#FFF8EA")), 2804)
        wax_peak(m, -90, 4, 44, 12, (hx("#5FC7A8"), hx("#9FEFD0"), hx("#D6FFEF"), hx("#FFFFFF")), 2805)
        buffing_wheel(m, -56, 6, 13, 20, (hx("#FFFFFF"), hx("#9FF5FA"), hx("#FFC2DA")))
        buffing_wheel(m, 58, 14, 14, 21, (hx("#FFFFFF"), hx("#FFE29A"), hx("#C9B8FF")))
        # a floor buffer lying on its side by the cyan peak, handle up over the cliffs
        cyl(m.rim, (54, -44, -0.5), 8, 1.5, hx("#F6F0FF"), seg=22)
        cyl(m.rim, (54, -44, 1.0), 7.6, 2.6, hx("#45EEF7"), seg=22)
        ball(m.rim, (54, -44, 3.6), 5, hx("#B07BFF"), sub=1, sz=0.6)
        tube(m.rim, [(54, -44, 5), (60, -40, 22), (66, -37, 40)], 1.0, hx("#E9E4FF"), seg=8)
        tube(m.rim, [(66, -42, 40), (66, -32, 40)], 1.0, hx("#FF7FB8"), seg=8)
        for k, (x, y) in enumerate(((-52, -46), (86, 36), (-84, 42), (88, -40))):  # glossy wax blobs
            ball(m.rim, (x, y, 1.6), rnd.uniform(2.5, 4), (hx("#FFC2DA"), hx("#C9B8FF"), hx("#9FF5FA"), hx("#FFE29A"))[k], sub=2, sz=0.65)
        for i, (x, y) in enumerate(((-52, 20), (52, -16))):
            spore_colony(m, (x, y), 4, 2890 + i, "E9B8FF")
    # far: a range of wax mountains and an open tin of floor wax
    outer_ground(m, lambda co: mix(hx("#9FE6EE"), hx("#C9F5F5"), clamp(0.5 + fbm(co * 0.05, 3, 9))), d=90)
    bands = ((hx("#E9709F"), hx("#FF9FC4"), hx("#FFF0D2")), (hx("#8F6FE8"), hx("#D9C9FF"), hx("#FFFFFF")), (hx("#3FB8D8"), hx("#C2F5F5"), hx("#FFFFFF")))
    for k, (x, y) in enumerate(far_spots(rnd, 12, 64, 88, avoid=((-30, -80, 20),))):
        wax_peak(m, x, y, rnd.uniform(26, 50), rnd.uniform(10, 16), bands[k % 3], 2850 + k)
    cyl(m.rim, (-30, -80, -0.5), 18, 9, lambda t: hx("#B07BFF") if 0.3 < t < 0.75 else hx("#E9E4FF"), seg=28)
    cyl(m.rim, (-30, -80, 8.4), 16.5, 0.4, hx("#FFE29A"), seg=28)
    K.ring_tube(m.rim, Vector((-30, -80, 8.6)), Vector((0, 0, 1)), 16.6, 0.8, seg=28, tseg=5, color=hx("#E9E4FF"))
    cyl(m.rim, (-6, -82, 2), 17, 1.6, hx("#E9E4FF"), seg=28, axis=Vector((0.3, 0.1, 1)))
    motes(m, "E6FFFE", 60, 2802, rmax=82, zmax=44, rad=(0.15, 0.4))
    m.bg = (0.70, 0.92, 0.99)
    return m.done()


# --------------------------------------------------------------- 29 Rinse River ---
def raft(m, x, y, rz, seed):
    """Candy log raft with a little sail, bobbing on the rinse river."""
    rnd = random.Random(seed)
    cols = (hx("#FFB8D6"), hx("#FFE29A"), hx("#C9B8FF"), hx("#9FF5D8"))
    R = Matrix.Rotation(rz, 3, "Z")
    c = Vector((x, y, -0.7))
    for k in range(6):
        o = R @ Vector((0, -5 + k * 2, 0))
        a, b = c + o + R @ Vector((-6, 0, 0)), c + o + R @ Vector((6, 0, 0))
        tube(m.rim, [a, b], 1.0, cols[(k + seed) % 4], seg=8)
    for s in (-1, 1):
        tube(m.rim, [c + R @ Vector((s * 4, -6, 1.0)), c + R @ Vector((s * 4, 6, 1.0))], 0.45, hx("#7F64D8"), seg=5)
    mast = c + Vector((0, 0, 0.8))
    tube(m.rim, [mast, mast + Vector((0, 0, 16))], 0.45, hx("#FFFFFF"), seg=6)
    lay = K.col_layer(m.rim)
    s = R @ Vector((5.5, 0, 0))
    tri = [mast + Vector((0, 0, 15.5)), mast + Vector((0, 0, 3)), mast + Vector((0, 0, 3)) + s]
    col = (hx("#455BF7"), hx("#FF7FB8"), hx("#FFE066"))[seed % 3]
    for flip in (False, True):
        vs = [m.rim.verts.new(p + R @ Vector((0, 0.05 if flip else -0.05, 0))) for p in tri]
        for v in vs:
            v[lay] = (*K.lin(col), 1.0)
        m.rim.faces.new(vs[::-1] if flip else vs)
    ball(m.rim, c + R @ Vector((-3, 2, 2.2)), 1.4, hx("#FFFFFF"), sub=1)


def rinse_tower(m, x, y, h, toward, seed):
    """Giant shower-head nozzle on a curved pipe, rinsing the river with streams of water."""
    rnd = random.Random(seed)
    d = Vector((toward, 0, 0))
    top = Vector((x, y, h))
    head = top + d * 9 + Vector((0, 0, -3))
    tube(m.rim, [(x, y, -1.2), (x, y, h * 0.6), top, top + d * 5 + Vector((0, 0, 0.8)), head], 1.5,
         lambda t: hx("#B8C8FF") if (t * 8) % 2 < 1 else hx("#E9EEFF"), seg=8)
    cyl(m.rim, (x, y, -1.2), 3.2, 3, hx("#7F8FF0"), seg=10)
    cyl(m.rim, head, 5.5, 1.6, hx("#E9EEFF"), seg=18, r2=6.5, axis=Vector((0, 0, -1)))
    cyl(m.rim, head - Vector((0, 0, 1.6)), 6.4, 0.3, hx("#455BF7"), seg=18)
    for k in range(9):
        a = 2 * math.pi * k / 9
        rr = 3.6 if k else 0
        p = head + Vector((math.cos(a) * rr, math.sin(a) * rr, -1.9))
        cyl(m.glass("BFD8FF", 0.5), p, 0.45, p.z + 1.0, (1, 1, 1), seg=6, axis=Vector((0, 0, -1)))
    for k in range(10):  # splash where it hits the river
        ball(m.rim, (head.x + rnd.uniform(-5, 5), head.y + rnd.uniform(-5, 5), -0.6), rnd.uniform(0.8, 1.8), hx("#F4F8FF"), sub=1, sz=0.6)


def a29():
    m = W2Arena("zone_29_rinse_river", 7901, "455BF7")
    rnd = random.Random(29)
    stones = [hx("#B8C4FF"), hx("#C9D2FF"), hx("#A8E6F0"), hx("#D2C4FF")]
    floor_tiles(m, 12, lambda i, j, x, y: shade(stones[(i * 7 + j * 3) % 4], 1.0 + 0.04 * ((i + j) % 2)), hx("#5A6FD8"), inset=0.16, var=0.05)
    for k in range(6):  # current lines flowing across the deck (the jets ride them)
        y0 = -40 + k * 16 + (8 if k >= 3 else 0)
        if abs(y0) < 14:
            continue
        pts = [(-43 + q * 3, y0 + 1.2 * math.sin(q * 0.7 + k)) for q in range(30)]
        seg = [p for p in pts if not keep_clear(*p)]
        for a, b in zip(seg, seg[1:]):
            if abs(a[0] - b[0]) < 3.5:
                strip(m.tex, [a, b], 0.5, hx("#DDE6FF"), z=0.02)
    common_w2(m, 29, hx("#5A6FD8"), hx("#9FB2FF"), hx("#F4F8FF"), hx("#9FB2FF"), 1.8,
              lambda side, k, z: hx("#8FA0F5") if k % 2 else hx("#A9B8FF"), hx("#E9EEFF"))
    # the river runs past both sides and behind, a little below the floor (kept in game)
    box(m.rim, (0, 0, -3.6), (184, 184, 1), hx("#4A7BEA"))
    for c, sz in (((0, -68), (180, 46, 0.3)), ((0, 68), (180, 46, 0.3)), ((-68, 0), (46, 90, 0.3)), ((68, 0), (46, 90, 0.3))):
        box(m.glass("3F7BFF", 0.55), (c[0], c[1], -1.25), sz, (1, 1, 1))
    with m.slot():
        for s in (-1, 1):  # foam patches riding the current
            for k in range(9):
                x = s * rnd.uniform(52, 98)
                y0 = rnd.uniform(-44, 40)
                for q in range(4):
                    disc(m.rim, (x + rnd.uniform(-1.5, 1.5), y0 + q * 2.2), rnd.uniform(0.7, 1.5), hx("#E6F0FF"), z=-1.05, seg=8, wob=0.3, seed=k * 7 + q)
        raft(m, -64, -18, 0.3, 2901)
        raft(m, -80, 30, -0.2, 2902)
        raft(m, 66, 22, -0.4, 2903)
        raft(m, 84, -30, 0.5, 2904)
        rinse_tower(m, -60, 8, 46, -1, 2905)
        rinse_tower(m, -86, -38, 40, 1, 2906)
        rinse_tower(m, 62, -10, 50, 1, 2907)
        rinse_tower(m, 90, 40, 38, -1, 2908)
        for k, (x, y) in enumerate(((-50, -44), (-52, 40), (50, 46), (50, -46), (-100, 0), (102, 4))):  # river rocks
            rock(m.rim, (x, y, -1.5), rnd.uniform(3, 5), hx("#5A5FD8"), hx("#B8C4FF"), 2920 + k, sz=0.7)
        for k in range(10):  # rinse bubbles
            ball(m.glass("DDE8FF", 0.35), (rnd.choice((-1, 1)) * rnd.uniform(50, 96), rnd.uniform(-46, 46), rnd.uniform(0, 8)), rnd.uniform(0.6, 1.6), (1, 1, 1), sub=1)
        for i, (x, y) in enumerate(((-50, 18), (50, 6))):
            spore_colony(m, (x, y), 3.5, 2990 + i, "E9B8FF", z=-1.2)
    # far: the river's source, a planet-sized faucet pouring behind the arena
    lathe(m.rim, [(10, -1), (9, 6), (7.5, 30), (7.5, 40), (6, 42), (0.1, 42.2)], (0, -86, 0), seg=18, col=lambda z, a: hx("#C9D2FF") if z < 38 else hx("#E9EEFF"))
    tube(m.rim, [(0, -86, 36), (0, -76, 38), (0, -66, 32)], 4.2, hx("#E9EEFF"), seg=14)
    for sx in (-1, 1):
        box(m.rim, (sx * 9, -86, 44), (10, 3, 3), hx("#FF7FB8") if sx < 0 else hx("#5FB8FF"))
    tube(m.glass("8FB8FF", 0.55), [(0, -65, 30), (0, -64, 14), (0, -63, -1)], [3.2, 4, 5.5], (1, 1, 1), seg=12)
    for k, (x, y) in enumerate(far_spots(rnd, 14, 62, 88, avoid=((0, -80, 18),))):
        rock(m.rim, (x, y, -3), rnd.uniform(5, 10), hx("#5A5FD8"), hx("#C9D2FF"), 2950 + k, sz=rnd.uniform(0.7, 1.4))
    mesas(m, rnd, 8, hx("#A9B8F5"), hx("#A8F5D8"), rmin=74, rmax=88, avoid=((0, -84, 24),))
    motes(m, "E0EAFF", 60, 2902, rmax=82, zmax=40, rad=(0.15, 0.4))
    m.bg = (0.66, 0.80, 0.99)
    return m.done()


# ------------------------------------------------------------ 30 Sanitizer Dunes ---
def pump_cactus(m, x, y, h, seed, body=hx("#3FD9A0"), gel=0.55):
    """Saguaro-shaped sanitizer pump bottle: ribbed body, two arms, a pump head on top."""
    rnd = random.Random(seed)
    r = 3.6
    lathe(m.rim, [(r * 1.05, -0.5), (r, h * 0.5), (r * 0.95, h * 0.9), (r * 0.7, h), (0.1, h + 0.6)], (x, y, 0), seg=16,
          col=lambda z, a: hx("#FFFFFF") if h * 0.3 < z < h * 0.42 else shade(body, 0.86) if math.cos(a * 8) > 0.6 else body)
    for s in (-1, 1):
        if rnd.random() < 0.85:
            z0 = h * rnd.uniform(0.35, 0.55)
            a = rnd.uniform(0, 3.14) if s > 0 else rnd.uniform(3.14, 6.28)
            d = Vector((math.cos(a), math.sin(a), 0))
            p0 = Vector((x, y, z0)) + d * r * 0.8
            p1 = p0 + d * 4.5
            p2 = p1 + Vector((0, 0, h * 0.28))
            tube(m.rim, [p0, p1, p1 + Vector((0, 0, 1.5)), p2], 1.8, body, seg=10)
            ball(m.rim, p2, 1.8, body, sub=1)
    cyl(m.rim, (x, y, h - 0.2), 2.4, 2.2, hx("#C245F7"), seg=12)
    cyl(m.rim, (x, y, h + 2.0), 0.8, 3.0, hx("#FFFFFF"), seg=8)
    box(m.rim, (x, y, h + 5.6), (2.6, 2.6, 1.6), hx("#C245F7"))
    tube(m.rim, [(x, y, h + 5.6), (x + 4, y, h + 5.8), (x + 5, y, h + 4.6)], 0.55, hx("#C245F7"), seg=6)
    ball(m.glass("D98BFF", gel), (x + 5.1, y, h + 3.8), 0.7, (1, 1, 1), sub=1)


def gel_dune(m, x, y, r, h, rz, seed):
    """Sand dune with a translucent purple gel pool in its hollow and gel beads on the crest."""
    rnd = random.Random(seed)
    lump(m.rim, (x, y, -0.5), r, lambda co: mix(hx("#F0A85C"), hx("#FFDC9A"), clamp((co.z + 0.5) / h + 0.1 * fbm(co * 0.2, 2, seed))),
         seed=seed, sx=1.5, sy=0.85, sz=h / r, sub=2, amp=0.1, freq=1.1, rz=rz)
    cyl(m.glass("B04CFF", 0.55), (x + math.cos(rz + 1.57) * r * 0.9, y + math.sin(rz + 1.57) * r * 0.9, -0.45), r * 0.45, 0.6, (1, 1, 1), seg=18)
    for k in range(5):
        a = rnd.uniform(-1, 1)
        ball(m.glass("D98BFF", 0.55), (x + math.cos(rz) * a * r, y + math.sin(rz) * a * r, h * 0.85 + rnd.uniform(-1, 1)), rnd.uniform(1.2, 2.4), (1, 1, 1), sub=1, sz=0.7)


def a30():
    m = W2Arena("zone_30_sanitizer_dunes", 8001, "C245F7")
    rnd = random.Random(30)
    floor_grid_fn(m, 64, lambda x, y: shade(mix(hx("#FFCB7F"), hx("#FFE0A6"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.06, 3, 30))),
                                            1 - 0.07 * (0.5 + 0.5 * math.sin((x + y) * 0.38 + 2.0 * fbm(Vector((x, y, 0)) * 0.05, 2, 3)))))
    floor_spots(m, rnd, 12, (1.0, 2.4), hx("#D98BFF"), z=0.016, wob=0.5, seg=14, avoid_unit=True)  # gel drops
    floor_spots(m, rnd, 40, (0.25, 0.5), hx("#FFF4D6"), z=0.025, wob=0.2, seg=6)  # sparkly grains
    common_w2(m, 30, hx("#E89A4F"), hx("#C9A0FF"), hx("#FFF4E6"), hx("#E0A0FF"), 2.2,
              lambda side, k, z: hx("#FFB86A") if k % 2 else hx("#FFC98A"), hx("#C9A0FF"))
    with m.slot():
        gel_dune(m, -70, -22, 16, 24, 0.3, 3001)
        gel_dune(m, -64, 34, 12, 16, -0.4, 3002)
        gel_dune(m, 72, 20, 17, 26, -0.2, 3003)
        gel_dune(m, 64, -38, 11, 14, 0.5, 3004)
        for k, (x, y, h) in enumerate(((-56, 4, 34), (-84, 10, 46), (-56, -44, 26), (58, -10, 42), (86, -24, 48), (56, 44, 30), (-88, -44, 30), (90, 42, 36))):
            pump_cactus(m, x, y, h, 3010 + k, body=(hx("#3FD9A0"), hx("#5FC8FF"), hx("#FF7FB8"))[k % 3])
        for k in range(10):  # little round gel succulents
            x = rnd.choice((-1, 1)) * rnd.uniform(50, 92)
            y = rnd.uniform(-46, 46)
            ball(m.rim, (x, y, 0.8), rnd.uniform(1.4, 2.6), (hx("#3FD9A0"), hx("#FF9FD6"))[k % 2], sub=1, sz=0.8)
            ball(m.glass("D98BFF", 0.55), (x, y, 2.6), 0.8, (1, 1, 1), sub=0)
        for i, (x, y) in enumerate(((-52, 20), (52, 6))):
            spore_colony(m, (x, y), 4, 3090 + i, "E9B8FF")
    # far: a dune sea, a half-buried giant sanitizer bottle spilling gel, a big desert sun
    outer_ground(m, lambda co: mix(hx("#F7B66A"), hx("#FFD594"), clamp(0.5 + fbm(co * 0.05, 3, 10))), d=90)
    for k, (x, y) in enumerate(far_spots(rnd, 14, 62, 88, avoid=((-40, -80, 22),))):
        lump(m.rim, (x, y, -0.5), rnd.uniform(10, 16), lambda co: mix(hx("#F0A85C"), hx("#FFDC9A"), clamp((co.z + 0.5) / 18)),
             seed=3050 + k, sx=1.6, sy=0.9, sz=rnd.uniform(0.7, 1.2), sub=1, amp=0.1, rz=rnd.uniform(0, 3))
    M = Matrix.Translation(Vector((-40, -80, 4))) @ Matrix.Rotation(0.4, 4, "Z") @ Matrix.Rotation(1.3, 4, "Y")

    def bottle(bm):
        lathe(bm, [(0.1, 0), (9, 0.3), (10, 4), (10, 26), (6, 31), (3, 32), (0.1, 32.2)], (0, 0, 0), seg=20,
              col=lambda z, a: hx("#FFFFFF") if 10 < z < 20 else hx("#B07BFF"))
        cyl(bm, (0, 0, 32), 3, 4, hx("#E9E4FF"), seg=10)
        box(bm, (0, 3, 38), (3, 9, 2.2), hx("#C245F7"))
    placed(m.rim, M, bottle)
    tip = M @ Vector((0, 6, 38))
    for k in range(8):
        p = tip.lerp(tip + Vector((14, 10, -tip.z)), k / 7)
        ball(m.glass("B04CFF", 0.5), (p.x, p.y, max(p.z, 0.5)), 2 + k * 0.6, (1, 1, 1), sub=1, sz=0.8)
    for k, (x, y) in enumerate(far_spots(rnd, 6, 62, 86, avoid=((-40, -80, 22),))):
        pump_cactus(m, x, y, rnd.uniform(24, 36), 3070 + k, gel=0.5)
    ball(m.glow("FFE38A"), (52, -88, 46), 9, (1, 1, 1), sub=2)
    mesas(m, rnd, 6, hx("#D9A0F5"), hx("#FFE29A"), rmin=76, rmax=88, avoid=((-40, -80, 24), (52, -88, 14)))
    motes(m, "FFF0C2", 60, 3002, rmax=82, zmax=40, rad=(0.15, 0.4))
    m.bg = (0.86, 0.72, 0.99)
    return m.done()


ASSETS_B = [("zone_26_mop_marsh", a26), ("zone_27_citrus_grove", a27), ("zone_28_wax_peaks", a28),
            ("zone_29_rinse_river", a29), ("zone_30_sanitizer_dunes", a30)]
ASSETS = ASSETS_B  # lets this module build on its own (--module arenas_w2_b)
