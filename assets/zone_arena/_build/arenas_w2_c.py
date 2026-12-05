# arenas_w2_c.py - World 2 (Planet Sterilia) zone arenas 31-35: Steam Springs, Filter Forest,
# Squeegee Glassworks, Chrome Canyon, Ion Storm Plains. Same layout contract as World 1
# (arenakit.py); also holds the World 2 helpers that arenas_w2_d.py imports.
#
# In-game fit (WorldService.buildArena keeps a piece only if it fits the zone slot):
#   * "Rim" holds everything that should survive in game: the ledge, the entrance gate and
#     the hero props on the two side strips (|x| 44..106, |y| <= 51, the same 51 studs each
#     neighbouring zone uses, so side scenery never overlaps a neighbour's).
#     The voxel pass cuts Rim into 19k-triangle chunks in authoring order, so the props are
#     authored as small groups that alternate sides, each one opened by an "anchor" strip of
#     side ground that reaches under the floor edge (x = 44): every chunk then touches the
#     arena and passes the "reaches into the walled arena" test. The ledge comes last so the
#     final chunk is anchored too.
#   * "Backdrop" (extra textured part) is the far diorama past the slot: horizon, giant far
#     scenery, motes. The game drops it; it is there for the previews and the art review.
#   * Glow/glass made inside `with far(m):` get a +-1 hex twin, so a far glow never shares a
#     part (and a bounding box) with the in-slot glow of the same colour.

import colorsys
import math
import random
from contextlib import contextmanager

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_hex, floor_grid_fn, emblem, unit_zone_outline, entrance_pad,
                      edge_trim, walls, gate_skip, gate, rim_spots, mold_growth, noise_col)
from arenas_a import keep_clear
from arenas_d import steam

SIDE_IN, SIDE_OUT, SIDE_Y = 44.0, 106.0, 51.0


# ------------------------------------------------------------------ model ---
def far_hex(h):
    h = h.upper().lstrip("#")
    v = int(h[4:], 16)
    return h[:4] + f"{(v - 1) if v > 0 else 1:02X}"


class W2Arena(ArenaMold):
    def __init__(self, aid, seed):
        super().__init__(aid, seed)
        self.far = K.new_bm()
        self._far = False

    def glow(self, hexc):
        return super().glow(far_hex(hexc) if self._far else hexc)

    def glass(self, hexc, alpha):
        return super().glass(far_hex(hexc) if self._far else hexc, alpha)

    def parts(self):
        yield ("Body", "tex", None, None, self.tex)
        yield ("Rim", "tex", None, None, self.rim)
        yield ("Backdrop", "tex", None, None, self.far)
        for h, bm in self._glow.items():
            yield (f"Glow_{h}", "glow", h, None, bm)
        for (h, a), bm in self._glass.items():
            yield (f"Glass_{h}_{a}", "glass", h, a, bm)


@contextmanager
def far(m):
    """Author into the Backdrop part (and far glow/glass twins) instead of Rim."""
    m.rim, m.far = m.far, m.rim
    m._far = True
    try:
        yield
    finally:
        m.rim, m.far = m.far, m.rim
        m._far = False


def hshade(c, amount):
    """HubPalette.shade: darker and richer, hue leaning toward blue (never brown/grey)."""
    h, s, v = colorsys.rgb_to_hsv(*c)
    tb = 0.66 - h
    if tb > 0.5:
        tb -= 1
    elif tb < -0.5:
        tb += 1
    return colorsys.hsv_to_rgb((h + tb * 0.08 * amount) % 1, min(1, s + 0.25 * amount), v * (1 - 0.3 * amount))


def zgrad(lo, hi, z0, z1):
    return lambda co: mix(lo, hi, clamp((co.z - z0) / max(1e-6, z1 - z0)))


# ------------------------------------------------------------- arena kit ---
def markings(m, zone, glow, glow2, trim1, trim2, outline=None):
    edge_trim(m, trim1, trim2)
    emblem(m, zone, glow, glow2)
    unit_zone_outline(m, outline or glow2)
    entrance_pad(m, glow)


def anchor(m, sx, y0, y1, col):
    """Side ground strip (top -0.02) from under the floor edge out to the slot edge."""
    box(m.rim, (sx * (SIDE_IN + SIDE_OUT) / 2, (y0 + y1) / 2, -0.52), (SIDE_OUT - SIDE_IN, y1 - y0, 1.0), col)


def sides(m, ground, left, right, cuts=(-SIDE_Y, 0.0, SIDE_Y)):
    """left/right: one prop builder per strip (Blender +X = Roblox -X is `left`).
    Authored alternating sides, each group opened by its anchor strip."""
    strips = list(zip(cuts, cuts[1:]))
    for i in range(max(len(left), len(right))):
        for sx, lst in ((1, left), (-1, right)):
            if i < len(lst) and lst[i] is not None:
                y0, y1 = strips[i] if i < len(strips) else strips[-1]
                anchor(m, sx, y0, y1, ground)
                lst[i]()


def closing(m, zone, wall_h, wall_col, cap_col, frame1, frame2, glow, glow2, far_skip=36.0, gate_h=14.0):
    """Ledge (skipping the entrance gate and the far crossing) and the entrance gate.
    Authored after the side props so the last Rim chunk reaches into the arena."""
    walls(m, wall_h, wall_col, skip=lambda side, c: gate_skip(side, c) or (side == 0 and abs(c[0]) < far_skip), cap_col=cap_col)
    return gate(m, zone, frame1, frame2, glow, h=gate_h, vortex=glow2)


def far_ground(m, col, d=100.0, top=-0.3):
    """Ground of the far diorama: everything outside the in-game slot."""
    for c, sz in (((0, -(SIDE_Y + d) / 2), (2 * d, d - SIDE_Y, 1)), ((0, (SIDE_Y + d) / 2), (2 * d, d - SIDE_Y, 1)),
                  ((-(SIDE_OUT + d) / 2, 0), (d - SIDE_OUT, 2 * SIDE_Y, 1)), (((SIDE_OUT + d) / 2, 0), (d - SIDE_OUT, 2 * SIDE_Y, 1))):
        box(m.rim, (c[0], c[1], top - 0.5), sz, col)
    # the slot ground under the side strips continues seamlessly outward
    box(m.rim, (0, 0, top - 1.2), (2 * d, 2 * d, 1.0), col if not callable(col) else col(Vector((0, 0, 0))))


def far_spots(rnd, n, rmin=60.0, rmax=96.0, avoid=()):
    """Spots outside the in-game slot (|y| > 55 or |x| > 108) for far scenery."""
    out = []
    tries = 0
    while len(out) < n and tries < n * 80:
        tries += 1
        x, y = rnd.uniform(-rmax, rmax), rnd.uniform(-rmax, rmax)
        d = max(abs(x), abs(y))
        if d < rmin or d > rmax or (abs(y) < 58 and abs(x) < 110):
            continue
        if y > 0 and abs(x) < 14:
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < r * r for a, b, r in avoid):
            continue
        out.append((x, y))
    return out


def far_motes(m, hexc, n, seed, zmin=6.0, zmax=46.0, rad=(0.2, 0.5)):
    rnd = random.Random(seed)
    with far(m):
        for x, y in far_spots(rnd, n, 58, 100):
            ball(m.glow(hexc), (x, y, rnd.uniform(zmin, zmax)), rnd.uniform(*rad), (1, 1, 1), sub=0)


def corner_mold(m, base, tip, glow, seed, r=4.5):
    """Our mold creeping over the four ledge corners (kept inside the slot)."""
    for i, (x, y) in enumerate(((52, -46), (-52, -46), (52, 46), (-52, 46))):
        mold_growth(m, (x, y), r, seed + i, base=base, tip=tip, glow=glow)


def margin(x, y):
    """True outside the unit area (the band between the dashed square and the trim)."""
    return max(abs(x), abs(y)) > 34.5 and not keep_clear(x, y)


def scatter(rnd, n, test, region=43.0):
    out = []
    tries = 0
    while len(out) < n and tries < n * 60:
        tries += 1
        x, y = rnd.uniform(-region, region), rnd.uniform(-region, region)
        if test(x, y):
            out.append((x, y))
    return out


# ------------------------------------------------------------ 31 Steam Springs ---
PINK31 = "F7459B"


def terraces(m, x, y, radii, step, water="7FF3E0", seed=0, geyser=True):
    """Travertine hot-spring terraces: stacked cream basins with pink mineral drips."""
    rnd = random.Random(seed)
    z = 0.0
    for k, r in enumerate(radii):
        top = z + step
        lathe(m.rim, [(r * 0.96, z - 0.6), (r * 1.02, z + step * 0.35), (r, top - 0.4), (r * 1.04, top), (r * 0.9, top + 0.3), (r * 0.9, top - 0.6), (0.1, top - 0.6)],
              (x, y, 0), seg=28, col=lambda zz, a, top=top: mix(hx("#FF9EC4"), hx("#FFF4EA"), clamp(0.55 + 0.45 * math.sin(a * 9 + zz * 0.7)) * clamp((zz - top + step) / step + 0.35)))
        disc(m.glass(water, 0.55), (x, y), r * 0.9, (1, 1, 1), z=top - 0.25, seg=28)
        for q in range(7):  # mineral drips over the lip
            a = rnd.uniform(0, 6.28)
            L = rnd.uniform(step * 0.4, step * 0.9)
            box(m.rim, (x + math.cos(a) * r * 1.04, y + math.sin(a) * r * 1.04, top - L / 2), (1.2, 1.2, L), hx("#FFE3F0"), rz=a)
        z = top
    if geyser:
        cyl(m.glass("BFFBF0", 0.5), (x, y, z - 0.5), 1.6, 9, (1, 1, 1), seg=10, r2=0.9)
        cyl(m.glow(PINK31), (x, y, z - 0.3), 2.2, 0.4, (1, 1, 1), seg=14)
        steam(m, x, y, z + 6, 7, seed + 5, col="FFF6FB", alpha=0.4, spread=2.4, rise=16)
    return z


def steam_stack(m, x, y, h, r, seed, band=hx("#FF5FA8")):
    """Tall vent stack: white tower with candy-pink bands, glowing hot rim, steam plume."""
    lathe(m.rim, [(r * 1.5, -0.5), (r * 1.4, 2.0), (r * 1.05, 5.0), (r, h * 0.6), (r * 0.9, h - 1.5), (r * 1.15, h - 1.0), (r * 1.15, h), (r * 0.85, h), (r * 0.85, h - 3)],
          (x, y, 0), seg=20, col=lambda z, a: band if (int(z / 6.0) % 3 == 1) else mix(hx("#F4F0FF"), hx("#FFFFFF"), clamp(z / h)))
    for z in (h * 0.25, h * 0.5, h * 0.75):
        cyl(m.rim, (x, y, z - 0.5), r * 1.08, 1.0, hx("#B9A8F5"), seg=20)
    ring_flat(m.glow(PINK31), (x, y), r * 0.86, r * 1.12, z=h + 0.05, seg=24)
    for k in range(4):  # rivet lights on the ring above the base
        a = k * math.pi / 2 + 0.4
        ball(m.glow(PINK31), (x + math.cos(a) * r * 1.42, y + math.sin(a) * r * 1.42, 2.6), 0.5, (1, 1, 1), sub=0)
    steam(m, x, y, h + 2, 8, seed, col="FFF6FB", alpha=0.4, spread=2.6, rise=20)


def steam_mop(m, base, top, seed):
    """A giant steam mop leaning on a stack: lilac handle, teal strand head, steam."""
    b, t = Vector(base), Vector(top)
    tube(m.rim, [b + (t - b) * 0.08, t], 0.9, lambda s: mix(hx("#B48CFF"), hx("#E2D4FF"), s), seg=10)
    cyl(m.rim, b + (t - b) * 0.04, 2.0, 2.6, hx("#FF5FA8"), seg=12, axis=(t - b))
    rnd = random.Random(seed)
    for k in range(16):
        a = 2 * math.pi * k / 16
        p0 = b + Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, 1.2))
        p1 = Vector((b.x + math.cos(a) * rnd.uniform(4, 6), b.y + math.sin(a) * rnd.uniform(4, 6), 0.2))
        tube(m.rim, [p0, p0.lerp(p1, 0.5) + Vector((0, 0, 0.6)), p1], [0.7, 0.65, 0.6], hx("#7FF3E0") if k % 2 else hx("#B9FFF2"), seg=6)
    steam(m, b.x, b.y, 1.0, 5, seed + 1, col="FFF6FB", alpha=0.4, spread=3.0, rise=8)


def w31():
    m = W2Arena("zone_31_steam_springs", 31001)
    trav = [hx("#FFD3E2"), hx("#FFC6D9"), hx("#FFE2D6"), hx("#FFD9EC")]
    floor_hex(m, 3.4, lambda q, s, x, y: trav[(q * 3 + s * 5) % 4], hx("#F29BBE"), inset=0.16)
    rnd = random.Random(31)
    for x, y in scatter(rnd, 34, lambda x, y: not keep_clear(x, y)):  # mineral crust rings
        ring_flat(m.tex, (x, y), 0.9, 1.25, z=0.012, seg=12, col=hx("#FFF6EE"))
    for x, y, r in ((-39, -38, 3.6), (38, -39, 3.2), (39, 10, 2.8), (-39, 2, 3.0), (-38, 26, 2.6)):
        disc(m.tex, (x, y), r + 0.8, hx("#FFF4EA"), z=0.018, seg=22, wob=0.2, seed=int(x - y))
        disc(m.tex, (x, y), r, lambda co: mix(hx("#5FE6D2"), hx("#B6FFF3"), clamp(0.5 + fbm(co * 0.5, 2))), z=0.024, seg=22, wob=0.25, seed=int(x + y))
    markings(m, 31, PINK31, "FFB3D9", hx("#FF8FC0"), hx("#FFF0F6"))
    ground = noise_col(hx("#E3B6F2"), hx("#F6CFE6"), 0.06, 31)
    sides(m, ground, [
        lambda: (terraces(m, 72, -27, (17, 13, 9.5, 6.5), 6.5, seed=3101), steam_stack(m, 95, -45, 34, 3.4, 3102)),
        lambda: (steam_stack(m, 64, 26, 48, 4.6, 3103), terraces(m, 90, 34, (11, 7.5), 5.5, seed=3104, geyser=False)),
    ], [
        lambda: (steam_stack(m, -64, -30, 46, 4.4, 3105), steam_mop(m, (-56, -12, 0), (-61.5, -26.5, 36), 3106),
                 steam_stack(m, -88, -42, 38, 3.6, 3107)),
        lambda: (terraces(m, -76, 25, (16, 12, 8.5, 5.5), 6.5, seed=3108), lump(m.rim, (-96, 6, 0), 6, hx("#FFB3D1"), seed=3, sz=0.6, sub=1, amp=0.2)),
    ])
    for x, y in ((-39, -38), (38, -39), (39, 10), (-39, 2)):  # low wisps over the floor pools
        for k, (dx, z, r) in enumerate(((0.0, 0.9, 1.0), (0.6, 2.3, 0.75), (-0.3, 3.5, 0.5))):
            ball(m.glass("FFF6FB", 0.4), (x + dx, y, z), r, (1, 1, 1), sub=1)
    corner_mold(m, hx("#C2185B"), hx("#FFD1E8"), "FF7AC0", 3120)
    closing(m, 31, 2.2, lambda side, k, z: hx("#FFF0F6") if k % 2 else hx("#FFC6DE"), hx("#7FF3E0"), hx("#FFF4EA"), hx("#FF8FC0"), PINK31, "FFB3D9")
    with far(m):
        far_ground(m, noise_col(hx("#D9AEF0"), hx("#EFC8E8"), 0.04, 32))
        for x, y in far_spots(rnd, 16, 66, 98):  # lilac travertine hills and more springs
            lump(m.rim, (x, y, -0.5), rnd.uniform(9, 16), zgrad(hx("#B58BEA"), hx("#FFE6F0"), 0, 22), seed=rnd.randint(0, 999), sz=rnd.uniform(0.7, 1.3), sub=1, amp=0.22)
        for x, y in ((-40, -84), (36, -88), (0, -96)):
            terraces(m, x, y, (15, 11, 7.5), 6, seed=int(x * 7 - y), geyser=True)
        for x, y in ((-70, 80), (74, 76), (-96, -70), (96, -66)):
            steam(m, x, y, 10, 6, int(x + y), col="FFF6FB", alpha=0.35, spread=4, rise=26)
    far_motes(m, "FFD1E8", 60, 3130)
    far_motes(m, "FFFFFF", 30, 3131, rad=(0.15, 0.35))
    m.bg = (0.86, 0.62, 0.78)
    return m


# ------------------------------------------------------------ 32 Filter Forest ---
ORANGE32 = "F78245"


def filter_tree(m, x, y, h, w, seed, panel=hx("#FFC59A"), frame=hx("#FF8A3D")):
    """Alien tree whose canopy is a stack of pleated air-filter panels."""
    rnd = random.Random(seed)
    trunk = [(x, y, -0.5), (x + rnd.uniform(-1, 1), y + rnd.uniform(-1, 1), h * 0.35), (x + rnd.uniform(-1.5, 1.5), y + rnd.uniform(-1.5, 1.5), h * 0.7)]
    tube(m.rim, trunk, [w * 0.16, w * 0.11, w * 0.08], lambda t: mix(hx("#7A63D8"), hx("#B9A3FF"), t), seg=10)
    for k in range(3):  # root flares
        a = k * 2.1 + seed
        tube(m.rim, [(x, y, 2.0), (x + math.cos(a) * w * 0.3, y + math.sin(a) * w * 0.3, -0.4)], [w * 0.08, w * 0.04], hx("#7A63D8"), seg=6)
    top = Vector(trunk[-1])
    n = 4
    for k in range(n):
        s = w * (1.0 - k * 0.2)
        z = h * 0.55 + k * h * 0.13
        rz = k * 0.45 + seed * 0.1
        c = Vector((top.x, top.y, z))
        box(m.rim, c, (s, s, 2.6), lambda co, c=c, rz=rz: mix(panel, hx("#FFF8F0"), 0.5 + 0.5 * math.sin(((co.x - c.x) * math.cos(rz) + (co.y - c.y) * math.sin(rz)) * 2.4)), rz=rz)
        for sgn in (-1, 1):  # orange frame
            o = Vector((math.cos(rz), math.sin(rz), 0)) * (s / 2) * sgn
            p = Vector((-math.sin(rz), math.cos(rz), 0)) * (s / 2) * sgn
            box(m.rim, c + o, (0.9, s + 0.9, 3.0), frame, rz=rz)
            box(m.rim, c + p, (s + 0.9, 0.9, 3.0), frame, rz=rz)
    ball(m.glow(ORANGE32), (top.x, top.y, h * 0.55 + n * h * 0.13), 1.4, (1, 1, 1), sub=1)


def fan_blossom(m, x, y, h, R, face, petal, seed):
    """Giant flower whose petals are fan blades around a glowing hub, facing `face` (+-1 x)."""
    rnd = random.Random(seed)
    stem = [(x, y, -0.5), (x + face * 1.5, y + rnd.uniform(-1, 1), h * 0.5), (x + face * 2.5, y, h)]
    tube(m.rim, stem, [1.6, 1.3, 1.1], lambda t: mix(hx("#2FB89A"), hx("#7FF2C8"), t), seg=8)
    for k in range(2):  # leaves
        a = 0.9 + k * 2.4
        L = Vector((math.cos(a) * 7, math.sin(a) * 7, 4))
        p0 = Vector((x, y, h * (0.25 + 0.2 * k)))
        tube(m.rim, [p0, p0 + L * 0.5 + Vector((0, 0, 1.5)), p0 + L], [0.5, 1.6, 0.2], hx("#3CCFA8"), seg=6)
    c = Vector((x + face * 2.5, y, h))
    axis = Vector((-face, 0, 0.9)).normalized()
    cyl(m.rim, c - axis * 1.6, 2.6, 2.4, hx("#FFFFFF"), seg=14, axis=axis)
    cyl(m.glow(ORANGE32), c + axis * 0.8, 1.7, 0.5, (1, 1, 1), seg=14, axis=axis)
    q = axis.to_track_quat("Z", "Y").to_matrix().to_4x4()
    for k in range(6):
        a = 2 * math.pi * k / 6 + seed
        M = Matrix.Translation(c) @ q @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, R * 0.55, 0)) @ Matrix.Rotation(0.35, 4, "Y") @ Matrix.Diagonal((R * 0.5, R * 0.9, 0.5, 1))
        K.add_box(m.rim, M, color=mix(petal, hx("#FFF3C8"), 0.25 * (k % 2)))
    ring = K.new_bm()
    K.ring_tube(ring, c, axis, R * 1.05, 0.35, seg=28, tseg=5, color=hx("#FFFFFF"))
    K.merge_into(m.rim, ring)
    ring.free()


def w32():
    m = W2Arena("zone_32_filter_forest", 32001)
    moss = lambda x, y: mix(hx("#6EE0B6"), hx("#9AF0C6"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.08, 3, 32)))
    floor_grid_fn(m, 48, moss)
    rnd = random.Random(32)
    for x, y in scatter(rnd, 40, margin):  # fallen pleated filter leaves
        a = rnd.uniform(0, 3.14)
        s = rnd.uniform(1.2, 2.2)
        ca, sa = math.cos(a), math.sin(a)
        pts = [(x + ca * dx - sa * dy, y + sa * dx + ca * dy, 0.02) for dx, dy in ((-s, -s * 0.6), (s, -s * 0.6), (s, s * 0.6), (-s, s * 0.6))]
        poly(m.tex, pts, (lambda co, a=a: mix(hx("#FFC59A"), hx("#FFF0DC"), 0.5 + 0.5 * math.sin((co.x * math.cos(a) + co.y * math.sin(a)) * 5))))
    for x, y in scatter(rnd, 26, lambda x, y: not keep_clear(x, y)):  # moss tufts
        disc(m.tex, (x, y), rnd.uniform(0.8, 1.8), hx("#B8F7A8"), z=0.014, seg=9, wob=0.4, seed=rnd.randint(0, 999))
    markings(m, 32, ORANGE32, "FFC27A", hx("#FF9B5E"), hx("#FFF0DC"))
    ground = noise_col(hx("#2FAE9E"), hx("#49C7A6"), 0.05, 33)
    sides(m, ground, [
        lambda: (filter_tree(m, 68, -30, 46, 17, 1), fan_blossom(m, 92, -10, 38, 10, -1, hx("#FF7B9C"), 2),
                 lump(m.rim, (90, -44, 0), 5, hx("#3CCFA8"), seed=11, sz=0.8, amp=0.3)),
        lambda: (fan_blossom(m, 62, 30, 40, 10.5, -1, hx("#FFD24A"), 3), filter_tree(m, 86, 26, 50, 18, 4),
                 lump(m.rim, (64, 46, 0), 4, hx("#3CCFA8"), seed=12, sz=0.8, amp=0.3)),
    ], [
        lambda: (fan_blossom(m, -62, -32, 40, 10.5, 1, hx("#FFD24A"), 5), filter_tree(m, -86, -22, 50, 18, 6),
                 lump(m.rim, (-66, -48, 0), 4, hx("#3CCFA8"), seed=13, sz=0.8, amp=0.3)),
        lambda: (filter_tree(m, -68, 28, 46, 17, 7), fan_blossom(m, -92, 8, 38, 10, 1, hx("#FF7B9C"), 8),
                 lump(m.rim, (-92, 44, 0), 5, hx("#3CCFA8"), seed=14, sz=0.8, amp=0.3)),
    ])
    corner_mold(m, hx("#B56CFF"), hx("#FFE0B2"), "FFB061", 3220)
    closing(m, 32, 2.4, lambda side, k, z: hx("#FFF0DC") if k % 2 else hx("#FFC59A"), hx("#3CCFA8"), hx("#FFFFFF"), hx("#FF9B5E"), ORANGE32, "FFC27A")
    with far(m):
        far_ground(m, noise_col(hx("#2A9F99"), hx("#45BFA0"), 0.04, 34))
        for i, (x, y) in enumerate(far_spots(rnd, 18, 64, 98)):
            filter_tree(m, x, y, rnd.uniform(30, 46), rnd.uniform(12, 17), 40 + i)
        for x, y in far_spots(rnd, 10, 62, 98):
            lump(m.rim, (x, y, -0.5), rnd.uniform(6, 11), zgrad(hx("#2FB89A"), hx("#A8F5CF"), 0, 12), seed=rnd.randint(0, 999), sz=0.7, sub=1, amp=0.3)
    far_motes(m, "FFD9A8", 60, 3230)
    far_motes(m, "B8FFE0", 40, 3231)
    m.bg = (0.55, 0.85, 0.80)
    return m


# ------------------------------------------------------- 33 Squeegee Glassworks ---
LIME33 = "DAF745"


def window_pane(m, x, y0, y1, h, face, foam_seed=None):
    """Giant window standing along y (glass facing the arena) with a white frame and mullions."""
    t = 2.2
    yc = (y0 + y1) / 2
    W = y1 - y0
    fr = lambda co: mix(hx("#6C7CFF"), hx("#A9B4FF"), clamp(co.z / h))
    box(m.rim, (x, yc, 1.0), (5.0, W + 3, 2.0), hx("#4E5BD6"))  # sill/foot
    for yy in (y0, yc, y1):
        box(m.rim, (x, yy, h / 2), (t, t, h), fr)
    for zz in (2.0, h / 2, h):
        box(m.rim, (x, yc, zz), (t, W + t, t), fr)
    for (ya, yb) in ((y0, yc), (yc, y1)):
        for (za, zb) in ((2.0, h / 2), (h / 2, h)):
            bm = m.glass("A8ECFF", 0.35)
            box(bm, (x, (ya + yb) / 2, (za + zb) / 2), (0.25, yb - ya - t, zb - za - t), (1, 1, 1))
    if foam_seed is not None:  # soap foam on the lower half and a squeegee mid-wipe
        rnd = random.Random(foam_seed)
        for k in range(12):
            lump(m.rim, (x + face * 0.6, rnd.uniform(y0 + 3, yc - 2), rnd.uniform(4, h / 2 - 2)), rnd.uniform(1.2, 2.4), hx("#FFFFFF"), seed=k, sx=0.4, sub=1, amp=0.25, seat=False)
        zc = h * 0.58
        box(m.rim, (x + face * 1.4, yc - W * 0.2, zc), (1.4, W * 0.36, 1.3), hx("#2B2D6E"))  # rubber blade
        box(m.rim, (x + face * 2.4, yc - W * 0.2, zc), (1.2, W * 0.4, 2.0), hx("#FFE14D"))
        tube(m.rim, [(x + face * 3.0, yc - W * 0.2, zc + 0.6), (x + face * 6.5, yc - W * 0.2 + 3, zc + 14)], 0.7, hx("#C8F562"), seg=8)
        box(m.glow(LIME33), (x + face * 3.05, yc - W * 0.2, zc), (0.2, W * 0.38, 0.5), (1, 1, 1))


def glass_tower(m, x, y, h, r, seed):
    """Stacked glass cylinders with white rings and lime glow seams."""
    rnd = random.Random(seed)
    z = 0.0
    cyl(m.rim, (x, y, -0.5), r * 1.35, 2.5, hx("#C9CCF5"), seg=16)
    z = 2.0
    k = 0
    while z < h - 2:
        seg_h = rnd.uniform(5, 9)
        rr = r * (1.0 - 0.35 * z / h) * rnd.uniform(0.92, 1.05)
        cyl(m.glass("8FE3FF", 0.4), (x, y, z), rr, seg_h, (1, 1, 1), seg=14)
        cyl(m.rim, (x, y, z), rr * 0.45, seg_h, hx("#C8F562") if k % 2 else hx("#4FC3FF"), seg=10)
        cyl(m.rim, (x, y, z + seg_h - 0.5), rr * 1.08, 1.0, hx("#6C7CFF") if k % 2 else hx("#F2F4FF"), seg=14)
        if k % 3 == 2:
            ring_flat(m.glow(LIME33), (x, y), rr * 1.08, rr * 1.18, z=z + seg_h - 0.6, seg=20)
        z += seg_h
        k += 1
    cyl(m.rim, (x, y, z), r * 0.5, 4, hx("#F2F4FF"), seg=10, r2=0.2)
    ball(m.glow(LIME33), (x, y, z + 4.4), 0.9, (1, 1, 1), sub=1)


def w33():
    m = W2Arena("zone_33_squeegee_glassworks", 33001)
    floor_tiles(m, 12, lambda i, j, x, y: mix(hx("#A6E6FF"), hx("#CDF2FF"), ((i + j) % 2) * 0.8), hx("#C8F562"), inset=0.1, var=0.04)
    rnd = random.Random(33)
    for k in range(7):  # squeaky-clean wipe arcs
        cx, cy = rnd.uniform(-30, 30), rnd.uniform(-30, 30)
        r = rnd.uniform(8, 14)
        a0 = rnd.uniform(0, 6.28)
        pts = [(cx + math.cos(a0 + t * 0.15) * r, cy + math.sin(a0 + t * 0.15) * r) for t in range(9)]
        if not any(keep_clear(px, py) for px, py in pts):
            strip(m.tex, pts, 1.6, hx("#F4FDFF"), z=0.015)
    for x, y in scatter(rnd, 14, margin):  # soap suds
        disc(m.tex, (x, y), rnd.uniform(0.8, 1.6), hx("#FFFFFF"), z=0.02, seg=12, wob=0.4, seed=rnd.randint(0, 999))
    markings(m, 33, LIME33, "F2FFB0", hx("#C8F562"), hx("#F4FDFF"))
    ground = noise_col(hx("#8C9CF5"), hx("#A9B8FF"), 0.05, 34)
    sides(m, ground, [
        lambda: window_pane(m, 60, -49, -3, 46, -1, foam_seed=3301),
        lambda: (glass_tower(m, 80, 28, 52, 6.5, 3302), glass_tower(m, 98, 6, 36, 4.5, 3303), glass_tower(m, 64, 44, 30, 3.8, 3304)),
    ], [
        lambda: (glass_tower(m, -80, -28, 52, 6.5, 3305), glass_tower(m, -98, -6, 36, 4.5, 3306), glass_tower(m, -64, -44, 30, 3.8, 3307)),
        lambda: window_pane(m, -60, 3, 49, 46, 1, foam_seed=3308),
    ])
    corner_mold(m, hx("#7CB518"), hx("#F4FFB8"), "E8FF7A", 3320)
    closing(m, 33, 2.0, lambda side, k, z: hx("#F2F4FF") if k % 2 else hx("#D8E6FF"), hx("#C8F562"), hx("#F2F4FF"), hx("#BFD0FF"), LIME33, "F2FFB0")
    with far(m):
        far_ground(m, noise_col(hx("#8090F0"), hx("#9DAEFF"), 0.04, 35))
        for i, (x, y) in enumerate(far_spots(rnd, 11, 62, 98)):
            glass_tower(m, x, y, rnd.uniform(30, 64), rnd.uniform(4, 8), 3340 + i)
        window_pane(m, -30, -96, -60, 46, 1)
    far_motes(m, "F4FFB8", 50, 3330)
    far_motes(m, "FFFFFF", 40, 3331, rad=(0.15, 0.35))
    m.bg = (0.62, 0.84, 0.95)
    return m


# ------------------------------------------------------------ 34 Chrome Canyon ---
GREEN34 = "48F745"
CHROME = (hx("#5B6CF0"), hx("#FFFFFF"), hx("#8FD3FF"), hx("#3FCF9A"), hx("#F2F6FF"), hx("#B49CFF"))


def chrome_col(scale=0.35, phase=0.0):
    """Fake chrome: bright horizontal reflection bands cycling sky, white, lilac, mint."""
    def f(co):
        t = co.z * scale + phase + 0.6 * math.sin(co.x * 0.08 + co.y * 0.05)
        i = int(math.floor(t)) % len(CHROME)
        return mix(CHROME[i], CHROME[(i + 1) % len(CHROME)], clamp((t % 1) * 1.6 - 0.3))
    return f


def mesa(m, x, y, w, d, h, seed):
    """Mirror cliff: a stepped chrome mesa built from stacked faceted slabs."""
    rnd = random.Random(seed)
    z = -0.5
    k = 0
    while z < h - 1:
        sh = rnd.uniform(5, 9)
        f = 1 - 0.12 * k
        box(m.rim, (x + rnd.uniform(-1.5, 1.5), y + rnd.uniform(-1.5, 1.5), z + sh / 2), (w * f, d * f, sh), chrome_col(0.22, seed + k), rz=rnd.uniform(-0.12, 0.12))
        z += sh
        k += 1
    for q in range(3):  # mirror shards on the top
        dvec = Vector((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), 1)).normalized()
        K.crystal(m.rim, Vector((x + rnd.uniform(-w * 0.2, w * 0.2), y + rnd.uniform(-d * 0.2, d * 0.2), z - 0.5)), dvec, rnd.uniform(5, 9), rnd.uniform(1.0, 1.8), color=hx("#E6F4FF"))
    return z


def chrome_arch(m, x0, x1, y, h, r):
    """Chrome arch spanning the side strip (legs at x0 and x1), green rivet lights."""
    n = 18
    pts = []
    for k in range(n + 1):
        a = math.pi * k / n
        pts.append(Vector(((x0 + x1) / 2 - math.cos(a) * (x1 - x0) / 2, y, -0.5 + math.sin(a) * h)))
    tube(m.rim, pts, r, lambda t: CHROME[int(t * 14) % len(CHROME)], seg=12)
    for xx in (x0, x1):
        box(m.rim, (xx, y, 1.2), (r * 3.2, r * 3.2, 3.4), hx("#B9C4F5"))
    for k in range(2, n - 1, 2):
        p = pts[k]
        ball(m.glow(GREEN34), (p.x, y - r * 0.95, p.z), 0.55, (1, 1, 1), sub=0)
        ball(m.glow(GREEN34), (p.x, y + r * 0.95, p.z), 0.55, (1, 1, 1), sub=0)


def w34():
    m = W2Arena("zone_34_chrome_canyon", 34001)
    plate = [hx("#B9C3F7"), hx("#AEB9F4"), hx("#C4CDFA"), hx("#B3BEF5")]
    floor_tiles(m, 10, lambda i, j, x, y: plate[(i * 3 + j * 7) % 4], hx("#9FE8C0"), inset=0.16, var=0.05)
    rnd = random.Random(34)
    for i in range(10):
        for j in range(10):
            cx, cy = -45 + (i + 0.5) * 9, -45 + (j + 0.5) * 9
            if keep_clear(cx, cy):
                continue
            for dx, dy in ((-3.6, -3.6), (3.6, -3.6), (3.6, 3.6), (-3.6, 3.6)):  # rivets
                disc(m.tex, (cx + dx, cy + dy), 0.32, hx("#F6F8FF"), z=0.02, seg=6)
            strip(m.tex, [(cx - 3.0, cy + 0.0), (cx + 3.0, cy + 0.0)], 0.5, hx("#EEF2FF"), z=0.015) if (i + j) % 3 == 0 else None
    markings(m, 34, GREEN34, "B6FFB0", hx("#7FE7C4"), hx("#F2F6FF"))
    ground = noise_col(hx("#7C86E8"), hx("#98A2F2"), 0.06, 35)
    sides(m, ground, [
        lambda: (mesa(m, 70, -32, 20, 26, 44, 1), mesa(m, 94, -12, 16, 18, 34, 2)),
        lambda: chrome_arch(m, 52, 100, 22, 40, 2.4),
        lambda: (mesa(m, 82, 42, 22, 14, 38, 3),),
    ], [
        lambda: chrome_arch(m, -52, -100, -22, 40, 2.4),
        lambda: (mesa(m, -70, 32, 20, 26, 44, 4), mesa(m, -94, 12, 16, 18, 34, 5)),
        lambda: (mesa(m, -82, -44, 22, 12, 38, 6),),
    ], cuts=(-SIDE_Y, -8.0, 33.0, SIDE_Y))
    corner_mold(m, hx("#2E9E3A"), hx("#D8FFD0"), "8CFF7A", 3420)
    closing(m, 34, 2.0, lambda side, k, z: hx("#F2F6FF") if k % 2 else hx("#8FD3FF"), hx("#3FCF9A"), hx("#E6F4FF"), hx("#9FD8FF"), GREEN34, "B6FFB0")
    with far(m):
        far_ground(m, noise_col(hx("#7480E4"), hx("#909CF0"), 0.04, 36))
        for i, (x, y) in enumerate(far_spots(rnd, 20, 64, 98)):
            mesa(m, x, y, rnd.uniform(14, 26), rnd.uniform(14, 26), rnd.uniform(26, 58), 3440 + i)
        chrome_arch(m, -40, 40, -84, 54, 3.0)
    far_motes(m, "D8FFD0", 50, 3430)
    far_motes(m, "FFFFFF", 40, 3431, rad=(0.15, 0.35))
    m.bg = (0.70, 0.80, 0.98)
    return m


# --------------------------------------------------------- 35 Ion Storm Plains ---
AQUA35 = "45F7D5"


def bolt(m, a, b, hexc, seed, n=6, jag=2.2, r=0.32):
    rnd = random.Random(seed)
    a, b = Vector(a), Vector(b)
    pts = [a]
    for k in range(1, n):
        p = a.lerp(b, k / n)
        pts.append(p + Vector((rnd.uniform(-jag, jag), rnd.uniform(-jag, jag), rnd.uniform(-jag, jag) * 0.4)))
    pts.append(b)
    tube(m.glow(hexc), pts, r, (1, 1, 1), seg=4)


def storm_cloud(m, x, y, z, s, seed):
    rnd = random.Random(seed)
    for k in range(6):
        a = 2 * math.pi * k / 6 + rnd.uniform(-0.3, 0.3)
        d = s * rnd.uniform(0.3, 0.7)
        lump(m.rim, (x + math.cos(a) * d, y + math.sin(a) * d, z + rnd.uniform(-1, 1.5)), s * rnd.uniform(0.45, 0.65),
             (lambda co, z=z: mix(hx("#8F7FE6"), hx("#F2EEFF"), clamp((co.z - z + s * 0.25) / (s * 0.7)))), seed=seed + k, sz=0.55, sub=1, amp=0.2, seat=False)


def lightning_rod(m, x, y, h, seed, cloud=True):
    """Tall ion spire: indigo plinth, white insulator stack, salmon shaft, glowing aqua tip."""
    cyl(m.rim, (x, y, -0.5), 4.2, 3.0, hx("#6C5CE0"), seg=8, r2=3.4)
    cyl(m.rim, (x, y, 2.5), 2.0, h * 0.35, hx("#A99BFF"), seg=10, r2=1.6)
    for k in range(6):
        cyl(m.rim, (x, y, 4 + k * h * 0.055), 2.9 - k * 0.15, 0.9, hx("#FFFFFF"), seg=14)
    cyl(m.rim, (x, y, h * 0.35 + 2), 1.1, h * 0.6, lambda t: mix(hx("#FF9E8A"), hx("#FFD3C2"), t), seg=8, r2=0.45)
    ball(m.glow(AQUA35), (x, y, h + 2.4), 1.6, (1, 1, 1), sub=1)
    for k, zz in enumerate((h * 0.62, h * 0.8)):
        ring_flat(m.glow(AQUA35), (x, y), 2.6 + k, 3.0 + k, z=zz, seg=20)
    if cloud:
        cz = h + 12
        storm_cloud(m, x + 4, y - 3, cz, 9, seed)
        bolt(m, (x + 3, y - 2, cz - 3), (x, y, h + 3.6), "B0FFF0", seed + 1)


def w35():
    m = W2Arena("zone_35_ion_storm_plains", 35001)
    turf = lambda x, y: mix(hx("#A8B8FF"), hx("#C3B4FF"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.07, 3, 35)))
    floor_grid_fn(m, 48, turf)
    rnd = random.Random(35)
    for cx, cy in ((-45, -45), (45, -45), (45, 45), (-45, 45)):  # ion ripples from the rods
        for r in (8, 12, 16):
            pts = [(cx + math.cos(a) * r, cy + math.sin(a) * r) for a in [k * 0.08 for k in range(80)]]
            pts = [p for p in pts if max(abs(p[0]), abs(p[1])) < 44.5 and not keep_clear(*p)]
            for a_, b_ in zip(pts, pts[1:]):
                strip(m.tex, [a_, b_], 0.5, hx("#D9D2FF"), z=0.012)
    for x, y in scatter(rnd, 60, lambda x, y: not keep_clear(x, y)):  # mint grass tufts
        disc(m.tex, (x, y), rnd.uniform(0.4, 0.9), hx("#8FF5D8"), z=0.016, seg=7, wob=0.5, seed=rnd.randint(0, 999))
    markings(m, 35, AQUA35, "B0FFF0", hx("#7A6CF0"), hx("#E6E2FF"))
    ground = noise_col(hx("#7C6EE6"), hx("#9384F0"), 0.06, 36)

    def crystals(x, y, seed):
        r2 = random.Random(seed)
        for k in range(4):
            d = Vector((r2.uniform(-0.4, 0.4), r2.uniform(-0.4, 0.4), 1)).normalized()
            K.crystal(m.rim, Vector((x + r2.uniform(-2, 2), y + r2.uniform(-2, 2), -0.3)), d, r2.uniform(3, 6), r2.uniform(0.6, 1.1), color=hx("#8FF5E0"))
    sides(m, ground, [
        lambda: (lightning_rod(m, 64, -34, 46, 1), crystals(90, -16, 2), lightning_rod(m, 96, -46, 30, 3, cloud=False)),
        lambda: (lightning_rod(m, 84, 24, 52, 4), crystals(62, 40, 5)),
    ], [
        lambda: (lightning_rod(m, -84, -24, 52, 6), crystals(-62, -40, 7)),
        lambda: (lightning_rod(m, -64, 34, 46, 8), crystals(-90, 16, 9), lightning_rod(m, -96, 46, 30, 10, cloud=False)),
    ])
    corner_mold(m, hx("#3B2FB0"), hx("#C8FFF4"), "7AFFE8", 3520)
    closing(m, 35, 1.8, lambda side, k, z: hx("#E6E2FF") if k % 2 else hx("#B9AEFF"), hx("#8FF5E0"), hx("#E6E2FF"), hx("#8C7CFF"), AQUA35, "B0FFF0")
    with far(m):
        far_ground(m, noise_col(hx("#9384F0"), hx("#B6A8FF"), 0.04, 37))
        for i, (x, y) in enumerate(far_spots(rnd, 10, 64, 98)):
            lightning_rod(m, x, y, rnd.uniform(34, 58), 3540 + i, cloud=(i % 2 == 0))
        for k in range(12):  # the storm front
            x = -96 + k * 17
            storm_cloud(m, x, rnd.uniform(-98, -80), rnd.uniform(48, 62), rnd.uniform(10, 15), 3560 + k)
        for k in range(5):
            x = rnd.uniform(-80, 80)
            bolt(m, (x, -88, 50), (x + rnd.uniform(-8, 8), -86, 0), "E6FFFA", 3570 + k, n=8, jag=3.5, r=0.45)
    far_motes(m, "B0FFF0", 70, 3530)
    m.bg = (0.55, 0.55, 0.88)
    return m


ASSETS_C = [("zone_31_steam_springs", w31), ("zone_32_filter_forest", w32), ("zone_33_squeegee_glassworks", w33),
            ("zone_34_chrome_canyon", w34), ("zone_35_ion_storm_plains", w35)]
