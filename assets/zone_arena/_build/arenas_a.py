# arenas_a.py - zone arenas 1-5. See arenakit.py for the layout contract.
# The fantasy: you are a tiny mold in a GIANT world, so the scenery past the low ledge
# is huge (20-50 studs) and the backdrop is the room itself.

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_planks, floor_hex, floor_grid_fn, base_slab, emblem,
                      unit_zone_outline, entrance_pad, edge_trim, walls, gate_skip, gate, rim_spots,
                      corners, lamp, motes, mold_growth, crate, barrel, bubbles, noise_col, backdrop,
                      outer_ground)


def common(m, zone, glow, glow2, trim1, trim2, frame1, frame2, vortex=None, gate_h=14.0, outline=None):
    edge_trim(m, trim1, trim2)
    emblem(m, zone, glow, glow2)
    unit_zone_outline(m, outline or glow2)
    entrance_pad(m, glow)
    return gate(m, zone, frame1, frame2, glow, h=gate_h, vortex=vortex or glow2)


def scatter_floor(m, rnd, n, rmin, rmax, col, clear=None, z=0.02, wob=0.4, seg=12, region=43):
    for _ in range(n):
        x, y = rnd.uniform(-region, region), rnd.uniform(-region, region)
        if clear and clear(x, y):
            continue
        disc(m.tex, (x, y), rnd.uniform(rmin, rmax), col, z=z, seg=seg, wob=wob, seed=rnd.randint(0, 9999))


def keep_clear(x, y):
    """Centre emblem, entrance strip and the back-to-hub pad stay clean."""
    return (abs(x) < 13 and abs(y) < 13) or (x < -30 and y > 30) or (abs(x) < 6 and y > 30)


# ------------------------------------------------------------- 1 Bread Box ---
def bread_col(top=hx("#B5651D"), mid=hx("#E0A050"), z0=0.0, h=4.0):
    return lambda co: mix(mid, top, clamp((co.z - z0) / h) ** 0.7 + 0.15 * fbm(co * 0.8, 2))


def loaf(m, c, L, r, seed):
    x, y = c
    lump(m.rim, (x, y, 0), r, bread_col(z0=0, h=r * 1.3), seed=seed, sx=L / r, sy=1.0, sz=0.85, sub=2, amp=0.06, freq=1.0)
    for k in range(-2, 3):
        box(m.rim, (x + k * L * 0.32, y, r * 0.83), (r * 0.25, r * 1.1, 0.35), hx("#F3D19A"), rz=0.5)


def slice_(m, c, s, rz, tilt=0.0):
    """Standing bread slice: extruded slice outline, crumb face with a crust band."""
    x, y = c
    crumb = hx("#F6DDA8")
    crust = hx("#A85A1E")
    w, h, t = s, s * 1.1, s * 0.2
    out = [(-w / 2, 0.0), (w / 2, 0.0)]
    n = 22
    for k in range(n + 1):
        a = math.pi * k / n
        px = w / 2 * 1.08 * math.cos(a)
        pz = h * 0.62 + h * 0.4 * math.sin(a) - h * 0.06 * math.exp(-(px / (w * 0.13)) ** 2)
        out.append((px, pz))
    ctr = (0.0, h * 0.45)
    R = Matrix.Translation(Vector((x, y, 0))) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(tilt, 4, "X")
    bm = m.rim
    lay = K.col_layer(bm)

    def vert(px, py, pz, col):
        v = bm.verts.new(R @ Vector((px, py, pz)))
        v[lay] = (*K.lin(col), 1.0)
        return v
    for side in (-1, 1):
        yy = side * t / 2
        loops = []
        for f, col in ((1.0, crust), (0.9, crust), (0.88, crumb)):
            loops.append([vert(ctr[0] + (px - ctr[0]) * f, yy, ctr[1] + (pz - ctr[1]) * f, col) for px, pz in out])
        cv = vert(ctr[0], yy, ctr[1], shade(crumb, 1.04))
        L = len(out)
        for a, b in zip(loops, loops[1:]):
            for k in range(L):
                q = (a[k], a[(k + 1) % L], b[(k + 1) % L], b[k])
                bm.faces.new(q if side > 0 else q[::-1])
        for k in range(L):
            q = (loops[-1][k], loops[-1][(k + 1) % L], cv)
            bm.faces.new(q if side > 0 else q[::-1])
        if side == -1:
            front = loops[0]
        else:
            back = loops[0]
    L = len(out)
    for k in range(L):
        bm.faces.new((front[k], front[(k + 1) % L], back[(k + 1) % L], back[k]))


def a01():
    m = ArenaMold("zone_01_bread_box", 6101)
    honey = [hx("#D9A35F"), hx("#C98F4C"), hx("#E3B272"), hx("#CF9A55")]
    floor_planks(m, 7.5, lambda r, k, rnd: shade(rnd.choice(honey), rnd.uniform(0.93, 1.06)), hx("#5A3518"), length=(10, 26), seed=11)
    rnd = random.Random(1)
    for _ in range(90):
        x, y = rnd.uniform(-43, 43), rnd.uniform(-43, 43)
        if not keep_clear(x, y):
            disc(m.tex, (x, y), rnd.uniform(0.25, 0.8), shade(hx("#B8651E"), rnd.uniform(0.75, 1.1)), z=0.03, seg=6, wob=0.4, seed=rnd.randint(0, 999))
    scatter_floor(m, rnd, 9, 2, 4.5, lambda co: mix(hx("#F2DDB4"), hx("#E3BE85"), clamp(0.5 + fbm(co * 0.6, 2))), keep_clear, z=0.015, wob=0.3, seg=20, region=38)
    for x, y in ((-36, -30), (34, -36), (36, 14), (-38, 4)):
        disc(m.tex, (x, y), 5, (lambda co: mix(hx("#3E8A22"), hx("#9BE05A"), clamp(0.5 + fbm(co * 0.9, 3)))), z=0.025, seg=22, wob=0.5, seed=int(x * y))
        for k in range(9):
            a = rnd.uniform(0, 6.28)
            d = rnd.uniform(0.5, 4)
            disc(m.glow("B6FF3B"), (x + math.cos(a) * d, y + math.sin(a) * d), rnd.uniform(0.2, 0.45), (1, 1, 1), z=0.04, seg=8)
    common(m, 1, "9CFF4A", "FFC94A", hx("#6E3F1C"), hx("#A8693A"), hx("#B8722C"), hx("#E3A85A"))
    walls(m, 2.5, lambda side, k, z: hx("#8E5A2E") if k % 2 else hx("#A86A38"), skip=gate_skip, cap_col=hx("#5E3A1C"))
    plank = [hx("#7A4A26"), hx("#8A5530"), hx("#6E4220"), hx("#946036")]
    backdrop(m, lambda side, k, co: shade(plank[k % 4], 0.8 + 0.008 * co.z) if side >= 0 else hx("#6A4424"), h=40)
    cyl(m.rim, (-82, -76, 44), 6, 164, lambda t: hx("#8A5530"), seg=16, axis=Vector((1, 0, 0)))
    for k in range(10):  # slats of the rolled-up lid
        a = k * 0.63
        tube(m.rim, [(-82, -76 + math.cos(a) * 6.1, 44 + math.sin(a) * 6.1), (82, -76 + math.cos(a) * 6.1, 44 + math.sin(a) * 6.1)], 0.9, hx("#B5793F") if k % 2 else hx("#9A6234"), seg=5)
    loaf(m, (-64, -34), 26, 9, 3)
    loaf(m, (62, 30), 22, 8, 4)
    for i, (x, y, rz) in enumerate(((60, -16, 1.57), (66, -28, 1.4), (-60, 22, 1.57), (-66, 10, 1.7), (36, -64, 0.1), (50, -66, 0.25))):
        slice_(m, (x, y), 18, rz, tilt=0.1 * (i % 3 - 1))
    p0, p1 = Vector((-46, -70, 3.5)), Vector((30, -74, 17))
    tube(m.rim, [p0, p0.lerp(p1, 0.33), p0.lerp(p1, 0.66), p1], [4.2, 5, 5, 4.4], lambda t: mix(hx("#C8752A"), hx("#E3A85A"), 0.5 + 0.5 * math.sin(t * 30)), seg=14)
    for k in range(6):
        p = p0.lerp(p1, (k + 0.5) / 6)
        box(m.rim, (p.x, p.y + 3.4, p.z + 3.4), (4.5, 1.0, 0.8), hx("#F3D19A"), rz=0.5)
    box(m.rim, (62, 60, 4.5), (18, 12, 9), lambda co: mix(hx("#FFD84A"), hx("#FFF2B0"), clamp(co.z / 9)))
    box(m.rim, (52, 66, 9.4), (28, 3.2, 0.5), lambda co: mix(hx("#B8C2CC"), hx("#F2F6FA"), clamp(0.5 + (co.x - 52) / 30)), rz=0.6)
    box(m.rim, (40, 74, 9.4), (10, 2.6, 2.0), hx("#4E342E"), rz=0.6)
    lathe(m.glass("E53950", 0.5), [(0.1, 0), (7, 0.2), (7.4, 2), (7.4, 15), (6.2, 16.4), (6.2, 17.4)], (-62, 58, 0), seg=24, col=(1, 1, 1))
    lathe(m.rim, [(0.1, 0.1), (6.8, 0.3), (6.8, 10), (5, 10.4), (0.1, 10.5)], (-62, 58, 0), seg=24, col=lambda z, a: mix(hx("#8E0E22"), hx("#D7263D"), 0.5 + 0.5 * math.sin(a * 5 + z)))
    cyl(m.rim, (-62, 58, 17.2), 7, 2.6, lambda t: hx("#E0B44A"), seg=24)
    disc(m.rim, (-62, 58), 6.8, (lambda co: mix(hx("#F7F0E0"), hx("#E53950"), 0.5 + 0.5 * math.sin(math.atan2(co.y - 58, co.x + 62) * 8))), z=19.85, seg=24)
    for i, (x, y) in enumerate(corners(54)):
        mold_growth(m, (x, y), 7, 100 + i)
    for i, (x, y, z) in enumerate(((-64, -34, 7), (62, 30, 6), (60, -16, 18))):
        mold_growth(m, (x, y), 4, 200 + i, z=z)
    motes(m, "FFE08A", 50, 7, rmax=78, zmax=34)
    motes(m, "B6FF3B", 40, 8, rmax=78, zmax=30)
    return m


# ---------------------------------------------------------------- 2 Fridge ---
def carton(m, x, y, s, body, cap, stripe):
    box(m.rim, (x, y, s), (s, s, 2 * s), lambda co: mix(body, hx("#FFFFFF"), clamp((co.z - s * 0.6) / s)))
    box(m.rim, (x, y + s / 4, 2 * s + s * 0.22), (s * 1.02, s * 0.56, s * 0.5), shade(body, 0.95), rx=0.62)
    box(m.rim, (x, y - s / 4, 2 * s + s * 0.22), (s * 1.02, s * 0.56, s * 0.5), shade(body, 0.95), rx=-0.62)
    box(m.rim, (x, y, 2 * s + s * 0.5), (s * 1.02, s * 0.12, s * 0.25), shade(body, 0.85))
    cyl(m.rim, (x + s * 0.25, y + s * 0.2, 2 * s + s * 0.3), s * 0.14, s * 0.22, cap, seg=10)
    for f in (-1, 1):
        box(m.rim, (x, y + f * s / 2, s * 1.0), (s * 0.8, 0.1, s * 0.55), stripe)
        box(m.rim, (x + f * s / 2, y, s * 1.0), (0.1, s * 0.8, s * 0.55), stripe)


def jar(m, x, y, r, h, glass_hex, fill, lid):
    lathe(m.glass(glass_hex, 0.5), [(0.1, 0), (r, 0.2), (r * 1.06, 2), (r * 1.06, h), (r * 0.82, h + 2), (r * 0.82, h + 3.5)], (x, y, 0), seg=20, col=(1, 1, 1))
    cyl(m.rim, (x, y, h + 3.3), r * 0.9, 2.6, lid, seg=20)
    lathe(m.rim, [(0.1, 0.1), (r * 0.97, 0.3), (r * 0.97, h * 0.62), (0.1, h * 0.63)], (x, y, 0), seg=20, col=lambda z, a: mix(shade(fill, 0.55), fill, 0.5 + 0.5 * math.sin(a * 3 + z * 0.5)))


def a02():
    m = ArenaMold("zone_02_fridge", 6201)
    floor_tiles(m, 15, lambda i, j, x, y: mix(mix(hx("#E6F7FF"), hx("#BFE6F7"), 0.55 * ((i + j) % 2)), hx("#9CCBE3"), clamp((max(abs(x), abs(y)) - 30) / 15)), hx("#5E8FAA"), inset=0.14)
    rnd = random.Random(2)
    scatter_floor(m, rnd, 30, 2, 5, lambda co: mix(hx("#FFFFFF"), hx("#DDF4FF"), clamp(0.5 + fbm(co * 0.7, 2))), lambda x, y: max(abs(x), abs(y)) < 31, wob=0.6, seg=18)
    for x, y, c in ((-24, -18, hx("#FFFDF5")), (26, 20, hx("#FFB74D")), (20, -28, hx("#F06292")), (-28, 22, hx("#FFFDF5"))):
        disc(m.tex, (x, y), rnd.uniform(2.5, 4), c, z=0.025, seg=20, wob=0.35, seed=rnd.randint(0, 999))
    common(m, 2, "00E5FF", "7CF7FF", hx("#E8F1F8"), hx("#6FAFD3"), hx("#F2F6FA"), hx("#C9D6E2"))
    walls(m, 2.0, lambda side, k, z: hx("#F4F9FC"), skip=gate_skip, cap_col=hx("#4FC3F7"))
    backdrop(m, lambda side, k, co: mix(hx("#DCE8F0"), hx("#FFFFFF"), clamp(co.z / 50)) if side >= 0 else hx("#CFE3EF"), h=50)
    for z in (12, 24, 36):
        box(m.rim, (0, -80, z), (162, 1.4, 0.8), hx("#B9CCDA"))
        for sx in (-1, 1):
            box(m.rim, (sx * 80, 0, z), (1.4, 162, 0.8), hx("#B9CCDA"))
    box(m.glow("E0FBFF"), (0, -80.2, 46), (120, 1.0, 1.4), (1, 1, 1))
    for sx in (-1, 1):
        box(m.glow("8FE6FF"), (sx * 80.2, 0, 46), (1.0, 120, 0.8), (1, 1, 1))
    carton(m, -62, -44, 13, hx("#F4F8FB"), hx("#1E88E5"), hx("#1E88E5"))
    carton(m, 62, -52, 11, hx("#FFE0B2"), hx("#FB8C00"), hx("#FB8C00"))
    for i in range(5):
        for j in range(2):
            x, y = -46 + i * 11, -62 - j * 11
            box(m.rim, (x, y, 1.5), (10.6, 10.6, 3), hx("#C8B79E"))
            ball(m.rim, (x, y, 7), 4.4, lambda co: mix(hx("#FFF7EA"), hx("#EEDCBE"), clamp(0.5 + fbm(co * 0.3, 2))), sub=2, sz=1.3)
    lump(m.rim, (62, 22, 0), 12, lambda co: mix(hx("#FFC928"), hx("#FFE68F"), clamp(co.z / 12)), seed=21, sz=0.8, sub=1, amp=0.05)
    for k in range(10):
        a = k * 0.9
        rr = 6 + 3 * (k % 2)
        disc(m.rim, (62 + math.cos(a) * rr, 22 + math.sin(a) * rr), 1.3 + 0.4 * (k % 3), hx("#E0A800"), z=9.7 - 0.1 * k, seg=10)
    jar(m, -64, 18, 6.4, 17, "E53950", hx("#C2185B"), hx("#B0BEC5"))
    jar(m, -64, 46, 6.4, 17, "7CB342", hx("#689F38"), hx("#FFD54F"))
    lathe(m.rim, [(0.1, 0), (5.5, 0.2), (6, 2), (6, 22), (2.4, 28), (2.0, 31)], (60, 58, 0), seg=20, col=lambda z, a: hx("#E53935") if z < 20 else hx("#C62828"))
    box(m.rim, (60, 51.9, 10), (6, 0.3, 8), hx("#FFF8E1"))
    cyl(m.rim, (60, 58, 31), 2.4, 3, hx("#FAFAFA"), seg=14)
    for k in range(7):
        a = k * 0.9
        lump(m.rim, (34 + math.cos(a) * 4, -66 + math.sin(a) * 4, 0), 7, lambda co: mix(hx("#558B2F"), hx("#DCEDC8"), clamp(co.z / 12)), seed=40 + k, sz=1.2, sub=1, amp=0.3, freq=2.5)
    for x, y in rim_spots(rnd, 30, 47, 58):
        for k in range(3):
            d = Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 1)).normalized()
            K.crystal(m.glass("CFF6FF", 0.6), Vector((x, y, 0)), d, rnd.uniform(3, 7), rnd.uniform(0.5, 1.0))
    for i, (x, y) in enumerate(corners(53)):
        mold_growth(m, (x, y), 5, 300 + i, base=hx("#5FA8BC"), tip=hx("#D8FFF0"), glow="9FFFE6")
    motes(m, "E0FBFF", 70, 9, rmax=78, zmax=40, rad=(0.15, 0.4))
    return m


ASSETS_A = [("zone_01_bread_box", a01), ("zone_02_fridge", a02)]
