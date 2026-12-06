# arenas_w2_a.py - World 2 (Planet Sterilia) zone arenas 21-25, plus the shared World 2 arena
# helpers that arenas_w2_b.py imports. Built in studs with arenakit.py exactly like World 1's
# arenas_a.py..arenas_d.py (same 90 x 90 floor, ledge, medallion, dashed unit square, gate).
#
# Planet Sterilia: a bright alien cleaning planet. Candy-coloured chemicals, planet-sized
# cleaning gear and alien nature; the mold is still tiny, so the scenery is 20-60 studs tall.
#
# In game, WorldService.buildArena keeps an arena part only if it fits this zone's slot
# (|y| <= 55 and |x| <= 108 in Blender studs, reaching into the walled arena, starting below
# the 32-stud cliff tops) or lies under the floor, and the voxel pass splits big parts into
# <= 19k-triangle chunks in face order. So:
#   * "Hero" (textured) holds everything that must survive in game: the ledge, the gate and
#     the hero props on the arena's left and right, tall enough to rise over the 32-stud
#     cliffs. Glow/glass made inside `with m.slot():` are kept to the slot as well.
#   * Tiny anchors hidden in the floor slab at the centre fence every Hero group and every
#     slot glow/glass part, so each chunk also reaches into the arena.
#   * "Rim" keeps the far scenery (backdrop, distant mesas, sky) for the diorama renders.
# m.done() adds the closing anchors and prints "SLOT WARNING" if anything leaks out of the slot.

import math
import random
from contextlib import contextmanager

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      floor_tiles, floor_hex, floor_grid_fn, number_flat, unit_zone_outline,
                      entrance_pad, edge_trim, walls, gate_skip, gate, rim_spots, corners, motes,
                      mold_growth, outer_ground)
from arenas_a import keep_clear

SLOT_Y = 55.0
SLOT_X = 108.0


# ----------------------------------------------------------------- colour ---
def hexs(c):
    return "".join(f"{int(round(clamp(v) * 255)):02X}" for v in c)


def tint(h, t=0.45):
    return hexs(mix(hx(h), (1, 1, 1), t))


def cool(c, k=0.7):
    """Darker by shifting toward indigo (never toward grey, brown or black)."""
    return mix(shade(c, k), hx("#3B2FA8"), (1 - k) * 0.5)


def grad(lo, hi, z0, h, seed=0, n=0.12):
    return lambda co: mix(lo, hi, clamp((co.z - z0) / h + n * fbm(co * 0.35, 2, seed)))


# ------------------------------------------------------------- the model ---
_ANCHORS = [0]


def anchor(bm):
    # each anchor sits at its own spot: the voxel pass drops faces identical to earlier ones
    _ANCHORS[0] += 1
    n = _ANCHORS[0]
    box(bm, (-30 + (n % 120) * 0.5, -4 + (n // 120 % 16) * 0.5, -0.75), (0.3, 0.3, 0.3), hx("#8C7BE0"))


class W2Arena(ArenaMold):
    def __init__(self, aid, seed, zhex):
        super().__init__(aid, seed)
        self.zhex = zhex.upper()
        self.hero = K.new_bm()
        anchor(self.hero)
        self._slot = False
        self._slot_glow = set()
        self._slot_glass = set()
        self.bg = (0.66, 0.74, 0.98)

    def glow(self, hexc):
        bm = super().glow(hexc)
        key = hexc.upper().lstrip("#")
        if self._slot and key not in self._slot_glow:
            self._slot_glow.add(key)
            anchor(bm)
        return bm

    def glass(self, hexc, alpha):
        bm = super().glass(hexc, alpha)
        key = (hexc.upper().lstrip("#"), int(round(alpha * 100)))
        if self._slot and key not in self._slot_glass:
            self._slot_glass.add(key)
            anchor(bm)
        return bm

    @contextmanager
    def slot(self):
        """Route m.rim to the Hero part (and glow/glass to slot parts) for in-game scenery."""
        rim, self.rim, self._slot = self.rim, self.hero, True
        anchor(self.hero)
        try:
            yield
        finally:
            anchor(self.hero)
            self.rim, self._slot = rim, False

    def done(self):
        anchor(self.hero)
        checks = [("Hero", self.hero)]
        for h in sorted(self._slot_glow):
            anchor(self._glow[h])
            checks.append((f"Glow_{h}", self._glow[h]))
        for k in sorted(self._slot_glass):
            anchor(self._glass[k])
            checks.append((f"Glass_{k[0]}_{k[1]}", self._glass[k]))
        bad = [name for name, bm in checks if any(abs(v.co.y) > SLOT_Y or abs(v.co.x) > SLOT_X for v in bm.verts)]
        if bad:
            print("SLOT WARNING", self.id, bad, flush=True)
        return self

    def parts(self):
        yield ("Body", "tex", None, None, self.tex)
        yield ("Rim", "tex", None, None, self.rim)
        yield ("Hero", "tex", None, None, self.hero)
        for h, bm in self._glow.items():
            yield (f"Glow_{h}", "glow", h, None, bm)
        for (h, a), bm in self._glass.items():
            yield (f"Glass_{h}_{a}", "glass", h, a, bm)


# ------------------------------------------------------------ arena kit ---
def emblem_w2(m, zone, glow, glow2, disc_col, ring_col, r=9.0):
    """World 1's centre medallion with a deep zone-tinted indigo disc instead of near-black."""
    disc(m.tex, (0, 0), r + 2.2, disc_col, z=0.012, seg=48)
    ring_flat(m.tex, (0, 0), r + 2.2, r + 2.8, z=0.014, seg=48, col=ring_col)
    ring_flat(m.glow(glow), (0, 0), r - 0.35, r, seg=64)
    ring_flat(m.glow(glow2), (0, 0), r - 1.6, r - 1.25, seg=64)
    for k in range(24):
        a = 2 * math.pi * k / 24
        L = 1.2 if k % 3 == 0 else 0.6
        p0 = (math.cos(a) * (r + 0.4), math.sin(a) * (r + 0.4))
        p1 = (math.cos(a) * (r + 0.4 + L), math.sin(a) * (r + 0.4 + L))
        strip(m.glow(glow2), [p0, p1], 0.22, (1, 1, 1), z=0.035)
    number_flat(m, zone, (0, 0), r * 0.85, glow)


def common_w2(m, zone, trim1, trim2, frame1, frame2, wall_h, wall_fn, cap_col, gate_h=14.0):
    """Trim, medallion, dashed unit square, spawn pad, ledge and gate in the zone colour."""
    z = m.zhex
    zc = hx(z)
    with m.slot():
        edge_trim(m, trim1, trim2)
        emblem_w2(m, zone, z, tint(z), mix(shade(zc, 0.22), hx("#1E1652"), 0.55), mix(zc, hx("#2E2478"), 0.55))
        unit_zone_outline(m, z)
        entrance_pad(m, z)
        walls(m, wall_h, wall_fn, skip=gate_skip, cap_col=cap_col)
        top = gate(m, zone, frame1, frame2, z, h=gate_h, vortex=z)
    return top


def placed(dst, M, build):
    """Build into a scratch bmesh in local space, then transform it into dst."""
    tmp = K.new_bm()
    build(tmp)
    tmp.transform(M)
    K.merge_into(dst, tmp)
    tmp.free()


def clear_strip(m, p0, p1, w, col, z=0.02, step=1.5, bm=None):
    """Floor ribbon from p0 to p1 that breaks around the medallion, spawn and hub pad."""
    bm = bm or m.tex
    n = max(2, int((Vector(p1) - Vector(p0)).length / step))
    seg = []
    for k in range(n + 1):
        t = k / n
        x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
        if keep_clear(x, y) or max(abs(x), abs(y)) > 44:
            if len(seg) > 1:
                strip(bm, seg, w, col, z)
            seg = []
        else:
            seg.append((x, y))
    if len(seg) > 1:
        strip(bm, seg, w, col, z)


def floor_spots(m, rnd, n, rr, col, z=0.02, wob=0.35, seg=12, region=43, avoid_unit=False):
    for _ in range(n):
        x, y = rnd.uniform(-region, region), rnd.uniform(-region, region)
        if keep_clear(x, y) or (avoid_unit and max(abs(x), abs(y)) < 31):
            continue
        disc(m.tex, (x, y), rnd.uniform(*rr), col, z=z, seg=seg, wob=wob, seed=rnd.randint(0, 9999))


def far_spots(rnd, n, rmin=58.0, rmax=88.0, avoid=()):
    """Spots past the slot (behind, in front, or far to the sides): Rim scenery only."""
    out = []
    tries = 0
    while len(out) < n and tries < n * 80:
        tries += 1
        x, y = rnd.uniform(-rmax, rmax), rnd.uniform(-rmax, rmax)
        d = max(abs(x), abs(y))
        if d < rmin or d > rmax or (abs(y) < 58 and abs(x) < 94) or (y > 0 and abs(x) < 14):
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < r * r for a, b, r in avoid):
            continue
        out.append((x, y))
    return out


def rock(bm, c, r, lo, hi, seed, sx=1.0, sy=1.0, sz=0.8, amp=0.22, sub=1, rz=0.0):
    z0 = c[2]
    lump(bm, c, r, lambda co: mix(lo, hi, clamp((co.z - z0) / (r * sz * 1.6) + 0.15 * fbm(co * 0.4, 2, seed))),
         seed=seed, sx=sx, sy=sy, sz=sz, sub=sub, amp=amp, rz=rz)


def mesas(m, rnd, n, body, cap, rmin=64.0, rmax=88.0, hmin=12.0, hmax=34.0, avoid=()):
    """Distant hexagonal crystal mesas (Sterilia's lavender cliffs with mint caps)."""
    for x, y in far_spots(rnd, n, rmin, rmax, avoid):
        h = rnd.uniform(hmin, hmax)
        r = rnd.uniform(5, 11)
        cyl(m.rim, (x, y, -0.5), r, h, (lambda t: mix(cool(body, 0.72), body, t)), seg=6, r2=r * 0.82, smooth=False)
        cyl(m.rim, (x, y, h - 0.5), r * 0.86, 1.8, cap, seg=6, r2=r * 0.7, smooth=False)


def puffs(bm, x, y, z0, n, rnd, rise=20.0, spread=2.5, r0=1.4, r1=4.2, drift=(0.0, 0.0)):
    for k in range(n):
        t = k / max(1, n - 1)
        ball(bm, (x + drift[0] * t * rise + rnd.uniform(-spread, spread), y + drift[1] * t * rise + rnd.uniform(-spread, spread),
                  z0 + t * rise), r0 + (r1 - r0) * t * rnd.uniform(0.8, 1.15), (1, 1, 1), sub=1)


def spore_colony(m, c, r, seed, glow, z=0.0):
    """Our lilac mold spreading over Sterilia (World 2's mold colour)."""
    mold_growth(m, c, r, seed, base=hx("#7C4FD8"), tip=hx("#F0C8FF"), glow=glow, z=z)


def ringed_planet(m, c, r, body, ring, glow=None):
    ball(m.rim, c, r, lambda co: mix(cool(body, 0.75), body, clamp(0.5 + (co.z - c[2]) / (2 * r))), sub=2)
    K.flat_ring(m.rim, Vector(c), Vector((0.25, -0.35, 1)), r * 1.35, r * 1.85, seg=40, thick=0.4, color=ring)
    if glow:
        ball(m.glow(glow), (c[0] + r * 0.9, c[1] - r * 1.6, c[2] + r * 0.9), r * 0.18, (1, 1, 1), sub=1)


# ----------------------------------------------------------- 21 Crash Crater ---
def spore_pod(m, x, y, rz, seed):
    """Our crashed spore pod: ribbed violet shell, cracked open on top, mold bursting out."""
    tilt, s = 0.3, 1.45
    M = Matrix.Translation(Vector((x, y, -1.5))) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(-tilt, 4, "Y") @ Matrix.Scale(s, 4)
    prof = [(0.1, 0), (6, 0.8), (10.5, 4.5), (12.5, 10), (12.2, 16), (10.5, 21), (8.6, 24.5)]

    def rr(z):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return prof[-1][0]

    def shell(bm):
        lathe(bm, prof, (0, 0, 0), seg=18, col=lambda z, a: shade(mix(hx("#7A47DB"), hx("#C9A6FF"), clamp(z / 26)), 1 + 0.12 * math.sin(a * 9)))
        for k in range(9):  # jagged broken rim
            a = 2 * math.pi * k / 9 + 0.2
            base = Vector((math.cos(a) * 8.3, math.sin(a) * 8.3, 24))
            K.crystal(bm, base, Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)), 3 + 2.5 * (k % 3 == 0), 1.1,
                      color=hx("#D9BFFF"), seg=4)
        for k in range(3):  # fins
            a = 2 * math.pi * k / 3 + 0.5
            lump(bm, (math.cos(a) * 11, math.sin(a) * 11, 6), 6, hx("#9A6BF0"), seed=seed + k, sx=0.25, sy=1.0, sz=1.3, seat=False, rz=a + math.pi / 2, amp=0.05)
    placed(m.rim, M, shell)

    def seams(bm):
        for k in range(6):
            a = 2 * math.pi * k / 6 + 0.25
            pts = []
            for q in range(7):
                z = 2 + q * 3.5
                r = rr(z)
                pts.append(Vector((math.cos(a + 0.12 * math.sin(q)) * r * 1.02, math.sin(a + 0.12 * math.sin(q)) * r * 1.02, z)))
            tube(bm, pts, 0.32, (1, 1, 1), seg=4)
        ball(bm, (0, 0, 22), 6.5, (1, 1, 1), sub=1, sz=0.6)
    placed(m.glow("8CFFC8"), M, seams)
    top = M @ Vector((0, 0, 24))
    spore_colony(m, (top.x, top.y), 7, seed + 9, "E9B8FF", z=top.z - 2)
    rnd = random.Random(seed)
    puffs(m.glass("F4ECFF", 0.5), top.x, top.y, top.z + 4, 9, rnd, rise=30, spread=1.8, r0=2.5, r1=6.5, drift=(-0.3, 0.05))
    for k in range(10):  # crater lip of scorched rock around the pod
        a = 2 * math.pi * k / 10
        rock(m.rim, (x + math.cos(a) * 19, y + math.sin(a) * 17, -0.5), rnd.uniform(4, 6.5), hx("#4A3AAE"), hx("#9B86EC"), seed + 20 + k, sz=0.7)


def puffball(m, x, y, h, col, seed):
    """Candy alien puffball plant: bendy stalk, lumpy spotted head."""
    rnd = random.Random(seed)
    tx, ty = x + rnd.uniform(-1.2, 1.2), y + rnd.uniform(-1.2, 1.2)
    tube(m.rim, [(x, y, -0.5), (x + (tx - x) * 0.3 + 0.5, y, h * 0.5), (tx, ty, h)], [h * 0.07 + 0.4, h * 0.05 + 0.3, h * 0.05 + 0.3], cool(col, 0.85), seg=6)
    r = h * 0.22 + 1.2
    lump(m.rim, (tx, ty, h + r * 0.6), r, lambda co: shade(col, 1.25) if fbm(co * 0.9, 2, seed) > 0.25 else col, seed=seed, sub=2, amp=0.1, seat=False)


def dust_pan(m, x, y, s=1.0):
    """Planet-sized dust pan leaning up on the crater rocks, scoop facing the arena."""
    W, D = 34 * s, 30 * s
    pink, pink2, teal = hx("#FF5FB4"), hx("#FFA6D6"), hx("#3FD9C9")
    M = Matrix.Translation(Vector((x, y, 13.6 * s))) @ Matrix.Rotation(-math.pi / 2, 4, "Z") @ Matrix.Rotation(math.radians(65), 4, "X")

    def build(bm):
        box(bm, (0, 0, 0), (W, D, 0.9), lambda co: mix(pink, pink2, clamp(0.5 + co.y / D)))
        for sx in (-1, 1):
            box(bm, (sx * W / 2, 0.5 * D * 0.1, 2.2 * s), (1.0, D * 0.9, 4.4 * s), pink)
        box(bm, (0, D / 2, 3.5 * s), (W, 1.2, 7 * s), shade(pink, 0.9))
        box(bm, (0, -D / 2 - 0.4, 0.1), (W * 1.02, 1.6, 0.5), hx("#FFE3F2"))
        for k in range(5):  # ribs across the scoop
            box(bm, (0, -D / 2 + 5 + k * 5, 0.55), (W * 0.92, 0.6, 0.3), pink2)
        tube(bm, [(0, D / 2, 3 * s), (0, D / 2 + 14 * s, 3.4 * s), (0, D / 2 + 28 * s, 3.8 * s)], 1.7 * s,
             lambda t: teal if t < 0.82 else hx("#FFE066"), seg=10)
        K.ring_tube(bm, Vector((0, D / 2 + 31 * s, 3.8 * s)), Vector((0, 0, 1)), 2.2 * s, 0.5 * s, seg=14, tseg=5, color=hx("#FFE066"))
    placed(m.rim, M, build)


def a21():
    m = W2Arena("zone_21_crash_crater", 7101, "45C2F7")
    rnd = random.Random(21)

    def regolith(x, y):
        r = math.hypot(x, y)
        base = mix(hx("#AE98EE"), hx("#D3C0FA"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.07, 3, 21)))
        return shade(base, 1 - 0.05 * (0.5 + 0.5 * math.sin(r * 0.5)))
    floor_grid_fn(m, 60, regolith)
    for _ in range(16):  # little impact craters
        x, y = rnd.uniform(-41, 41), rnd.uniform(-41, 41)
        if keep_clear(x, y):
            continue
        r = rnd.uniform(1.4, 3.6)
        disc(m.tex, (x, y), r, hx("#8F76DE"), z=0.015, seg=16, wob=0.15, seed=rnd.randint(0, 999))
        disc(m.tex, (x, y), r * 0.68, hx("#C9B6F8"), z=0.025, seg=14, wob=0.1, seed=rnd.randint(0, 999))
    for y0 in (-39, -27, -18, 18, 27, 37):  # skid lines left by the zipping dust bunnies
        dy = rnd.uniform(-2.5, 2.5)
        for off in (-0.7, 0.7):
            clear_strip(m, (-43, y0 + off), (43, y0 + dy + off), 0.35, hx("#9C84E6"), z=0.02)
    for x, y in ((-40, -12), (41, 8), (-12, -41), (16, 40)):  # scorch splats near the ledge
        disc(m.tex, (x, y), 3.5, hx("#7E64D6"), z=0.018, seg=18, wob=0.5, seed=int(x - y))
    for _ in range(40):  # mint and pink pebbles in the outer band
        x, y = rnd.uniform(-43, 43), rnd.uniform(-43, 43)
        if not keep_clear(x, y) and max(abs(x), abs(y)) > 33:
            disc(m.tex, (x, y), rnd.uniform(0.4, 0.9), rnd.choice((hx("#8FF0CF"), hx("#FF9FD2"), hx("#FFE38A"))), z=0.03, seg=6, wob=0.3, seed=rnd.randint(0, 999))
    common_w2(m, 21, hx("#6F5BC9"), hx("#9C88E8"), hx("#EAF7FF"), hx("#7FD6FF"), 2.4,
              lambda side, k, z: hx("#8C78DA") if k % 2 else hx("#A893EC"), hx("#A6F2D6"))
    with m.slot():
        spore_pod(m, -68, -14, 0.2, 2101)
        dust_pan(m, 60, 8, 1.12)
        lump(m.rim, (52, 8, 0), 8, lambda co: mix(hx("#E3DCFF"), hx("#F6F0FF"), clamp(co.z / 8)), seed=5, sx=0.6, sy=1.3, sz=0.6, amp=0.3, freq=2.4)  # dust heap
        for k in range(14):  # dust bunnies (fluff balls) tumbling out of the pan
            a = rnd.uniform(0, 6.28)
            ball(m.rim, (52 + rnd.uniform(-3, 4), 8 + rnd.uniform(-14, 14), rnd.uniform(0.5, 3)), rnd.uniform(0.9, 1.8), hx("#EDE6FF"), sub=1)
        for k, (x, y, h, r) in enumerate(((60, -38, 38, 5.5), (-60, 30, 42, 6), (64, 40, 30, 5), (-56, -42, 26, 4.5), (78, -20, 46, 6.5))):
            rock(m.rim, (x, y, -0.5), r, hx("#4532A8"), hx("#9A86F0"), 2150 + k, sz=h / r, amp=0.28, sub=1)
            for q in range(3):  # cracked open, glowing blue inside
                a = q * 2.1 + k
                strip(m.glow("7FE8FF"), [(x + math.cos(a) * r * 0.95, y + math.sin(a) * r * 0.95), (x + math.cos(a) * r * 1.05, y + math.sin(a) * r * 1.05)], 0.5, (1, 1, 1), z=0.05)
                tube(m.glow("7FE8FF"), [(x + math.cos(a) * r * 0.93, y + math.sin(a) * r * 0.93, 1), (x + math.cos(a + 0.1) * r * 0.85, y + math.sin(a + 0.1) * r * 0.85, h * 0.45)], 0.35, (1, 1, 1), seg=4)
        for k, (x, y) in enumerate(((-54, 40), (52, -40), (-80, 30), (82, 34))):
            for q in range(4):
                d = Vector((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), 1)).normalized()
                K.crystal(m.glass("9BE7FF", 0.65), Vector((x + rnd.uniform(-2, 2), y + rnd.uniform(-2, 2), -0.5)), d, rnd.uniform(8, 18), rnd.uniform(1.2, 2.2))
        for i, (x, y) in enumerate(((-52, 10), (54, -16))):
            spore_colony(m, (x, y), 4.5, 2160 + i, "E9B8FF")
        for k, (x, y, h) in enumerate(((-54, 26, 12), (-58, -2, 9), (-80, -42, 16), (-84, 14, 20), (56, -24, 10), (52, 30, 13), (86, -42, 18), (90, 18, 22), (-62, 44, 8), (70, 46, 9))):
            puffball(m, x, y, h, (hx("#FF6FB5"), hx("#FFB347"), hx("#FFE45C"), hx("#5FF0C0"))[k % 4], 2170 + k)
    # far crater rim, a giant broom dropped behind the crater, a ringed planet in the sky
    outer_ground(m, lambda co: mix(hx("#B19DEB"), hx("#D6C8FA"), clamp(0.5 + fbm(co * 0.05, 3, 4))), d=90)
    for k in range(26):
        a = 2 * math.pi * k / 26
        x, y = math.cos(a) * 84, math.sin(a) * 84
        if y > 0 and abs(x) < 16:
            continue
        r = rnd.uniform(9, 15)
        lo, hi = ((hx("#6E56D0"), hx("#B9A8FF")), (hx("#3FB8A8"), hx("#A8F5D8")), (hx("#D85FB0"), hx("#FFB8E0")))[k % 3]
        rock(m.rim, (x, y, -0.5), r, lo, hi, 2200 + k, sz=rnd.uniform(1.0, 1.8), amp=0.25)
    p0, p1 = Vector((-82, -66, 7)), Vector((48, -76, 12))
    tube(m.rim, [p0, p0.lerp(p1, 0.5), p1], 2.6, lambda t: hx("#41D6C3") if (t * 12) % 2 < 1.6 else hx("#FFFFFF"), seg=10)
    box(m.rim, (58, -77, 12), (6, 20, 9), hx("#FF7EB8"), rz=-0.08)
    for k in range(13):
        box(m.rim, (68, -86 + k * 1.5, 12), (16, 0.9, 6), hx("#FFD45C") if k % 2 else hx("#FFE38F"), rz=-0.08)
    mesas(m, rnd, 10, hx("#B8A8F5"), hx("#A8F5D8"), rmin=70, rmax=88, avoid=((0, -80, 30),))
    ringed_planet(m, (-52, -86, 46), 9, hx("#FF9FD6"), hx("#FFE9A8"))
    ball(m.rim, (40, -88, 52), 4, hx("#9FE8FF"), sub=1)
    motes(m, "BFF2FF", 60, 2101, rmax=80, zmax=40, rad=(0.15, 0.4))
    m.bg = (0.62, 0.80, 0.99)
    return m.done()


# ------------------------------------------------------------ 22 Suds Swamp ---
def lily_tower(m, x, y, h, r, seed, lean=(0.0, 0.0)):
    """Giant bubble lily pad on a tall stem, with bubble domes and a bubble flower."""
    rnd = random.Random(seed)
    base = (x + lean[0], y + lean[1], -0.8)
    tube(m.rim, [base, (x + lean[0] * 0.4, y + lean[1] * 0.4, h * 0.5), (x, y, h - 0.4)], [1.6, 1.3, 1.0], lambda t: mix(hx("#2FA889"), hx("#7BE8B8"), t), seg=8)
    cyl(m.rim, (x, y, h - 0.5), r, 0.9, lambda t: hx("#3FD69A"), seg=22)
    K.ring_tube(m.rim, Vector((x, y, h + 0.4)), Vector((0, 0, 1)), r, 0.45, seg=26, tseg=5, color=hx("#9CF5CF"))
    for k in range(8):  # veins
        a = 2 * math.pi * k / 8
        strip(m.rim, [(x, y), (x + math.cos(a) * r * 0.92, y + math.sin(a) * r * 0.92)], 0.35, hx("#2CB37E"), z=h + 0.45)
    for k in range(rnd.randint(2, 4)):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.2, 0.6) * r
        ball(m.glass("E2DAFF", 0.42), (x + math.cos(a) * d, y + math.sin(a) * d, h + 0.4), rnd.uniform(1.6, 3.2), (1, 1, 1), sub=1, sz=0.75)
    fx, fy = x + rnd.uniform(-0.3, 0.3) * r, y + rnd.uniform(-0.3, 0.3) * r
    for k in range(6):
        a = 2 * math.pi * k / 6
        ball(m.glass("C9B8FF", 0.55), (fx + math.cos(a) * 1.6, fy + math.sin(a) * 1.6, h + 2.2), 1.5, (1, 1, 1), sub=1)
    ball(m.glow("FFE6FF"), (fx, fy, h + 2.6), 1.0, (1, 1, 1), sub=1)


def sponge_col(c, k=0.78, f=1.1, seed=0):
    """Sponge pores: darker speckles from noise, per vertex."""
    return lambda co: shade(c, k) if fbm(co * f, 2, seed) > 0.22 else c


def sponge_reed(m, x, y, h, seed):
    rnd = random.Random(seed)
    tx, ty = x + rnd.uniform(-1.5, 1.5), y + rnd.uniform(-1.5, 1.5)
    tube(m.rim, [(x, y, -0.8), (x + (tx - x) * 0.5, y + (ty - y) * 0.5, h * 0.5), (tx, ty, h - 6)], 0.55, hx("#45C27E"), seg=6)
    lump(m.rim, (tx, ty, h - 4), 3.2, sponge_col(hx("#FFD95A"), seed=seed), seed=seed, sx=0.62, sy=0.62, sz=1.9, sub=2, amp=0.06, seat=False)
    cyl(m.rim, (tx, ty, h + 1.6), 0.3, 3.5, hx("#45C27E"), seg=5, r2=0.1)


def a22():
    m = W2Arena("zone_22_suds_swamp", 7201, "5B45F7")
    rnd = random.Random(22)
    floor_grid_fn(m, 60, lambda x, y: mix(hx("#4CC3A6"), hx("#86E2C4"), clamp(0.5 + 0.9 * fbm(Vector((x, y, 0)) * 0.08, 4, 22))))
    for _ in range(26):  # suds patches and puddles of soapy water
        x, y = rnd.uniform(-42, 42), rnd.uniform(-42, 42)
        if keep_clear(x, y):
            continue
        r = rnd.uniform(1.6, 4.2)
        out = max(abs(x), abs(y)) > 31
        disc(m.tex, (x, y), r, hx("#B7A9FF") if out else hx("#A6E9D6"), z=0.016, seg=16, wob=0.45, seed=rnd.randint(0, 999))
        if out:
            for q in range(4):
                a = rnd.uniform(0, 6.28)
                disc(m.tex, (x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6), rnd.uniform(0.4, 0.9), hx("#F3EFFF"), z=0.03, seg=10)
    common_w2(m, 22, hx("#2E9E86"), hx("#7C6BF0"), hx("#E9E4FF"), hx("#A897FF"), 1.8,
              lambda side, k, z: hx("#3BB59A") if k % 2 else hx("#55CCAF"), hx("#BBAEFF"))
    # sudsy swamp water all round, just under the floor (kept in game: it is below the floor)
    for c, sz in (((0, -68), (180, 46, 0.2)), ((0, 68), (180, 46, 0.2)), ((-68, 0), (46, 90, 0.2)), ((68, 0), (46, 90, 0.2))):
        box(m.glass("8C7CFF", 0.5), (c[0], c[1], -0.8), sz, (1, 1, 1))
    outer_ground(m, hx("#4B3FB8"), d=90, top=-3.5)
    with m.slot():
        for k, (x, y, h, r, lean) in enumerate(((-58, -30, 40, 12, (-4, 0)), (-72, 8, 30, 10, (-3, 2)), (-56, 38, 22, 8, (-5, 0)),
                                                 (60, -36, 34, 11, (4, -2)), (74, 2, 46, 13, (3, 0)), (58, 34, 26, 9, (5, 1)))):
            lily_tower(m, x, y, h, r, 2201 + k, lean)
        for k, (x, y) in enumerate(((-82, -30), (-64, 18), (-86, 34), (82, -24), (64, 18), (88, 34), (-70, -46), (70, -48))):
            for q in range(rnd.randint(3, 5)):
                sponge_reed(m, x + rnd.uniform(-4, 4), y + rnd.uniform(-4, 4), rnd.uniform(26, 48), 2230 + k * 10 + q)
        for k in range(12):  # foam heaps at the stem feet
            x = rnd.choice((-1, 1)) * rnd.uniform(52, 86)
            y = rnd.uniform(-44, 44)
            lump(m.rim, (x, y, -0.8), rnd.uniform(2.5, 5), lambda co: mix(hx("#D9D0FF"), hx("#FFFFFF"), clamp((co.z + 0.8) / 4)), seed=k, sz=0.55, sub=1, amp=0.35, freq=2.2)
        for x in (-1, 1):  # bubbles rising over the cliffs
            bubbles_x = [(x * rnd.uniform(48, 80), rnd.uniform(-44, 44), rnd.uniform(30, 56)) for _ in range(14)]
            for p in bubbles_x:
                ball(m.glass("E8E2FF", 0.35), p, rnd.uniform(0.8, 2.4), (1, 1, 1), sub=1)
        for i, (x, y) in enumerate(((-50, -12), (52, 14))):
            spore_colony(m, (x, y), 4, 2290 + i, "E9B8FF", z=-0.5)
    # far: soap-bar islands, flat pads on the water, a tipped bubble-bath bottle pouring suds
    for k, (x, y) in enumerate(far_spots(rnd, 9, 60, 86)):
        rz = rnd.uniform(0, 3)
        col = (hx("#FFB3D9"), hx("#9FE2FF"), hx("#FFF0A8"))[k % 3]
        box(m.rim, (x, y, 2), (18, 10, 6), lambda co, c=col: mix(cool(c, 0.82), c, clamp(co.z / 5)), rz=rz)
        box(m.rim, (x, y, 5.1), (14, 6, 0.4), shade(col, 1.2), rz=rz)
    for x, y in far_spots(rnd, 30, 58, 88):
        r = rnd.uniform(3, 6)
        disc(m.rim, (x, y), r, hx("#3FCF92"), z=-0.55, seg=14, wob=0.15, seed=int(x * 7 + y))
    M = Matrix.Translation(Vector((-70, -74, 9.5))) @ Matrix.Rotation(0.12, 4, "Z") @ Matrix.Rotation(1.68, 4, "Y")

    def bottle(bm):
        lathe(bm, [(0.1, 0), (8, 0.3), (9, 6), (9, 26), (5, 32), (3, 34), (3, 38), (0.1, 38.2)], (0, 0, 0), seg=18,
              col=lambda z, a: hx("#FFE38F") if 10 < z < 20 else hx("#FF7FC8") if 20 <= z < 22 else hx("#9B6BFF"))
        cyl(bm, (0, 0, 33.5), 3.6, 3.2, hx("#5FE0D0"), seg=12)
    placed(m.rim, M, bottle)
    spout = M @ Vector((0, 0, 38))
    for k in range(10):
        p = spout.lerp(spout + Vector((14, 8, -spout.z)), k / 9)
        lump(m.rim, (p.x, p.y, max(p.z, 0)), 3 + k * 0.6, hx("#F6F2FF"), seed=k + 40, sub=1, amp=0.3, seat=False)
    for x, y in far_spots(rnd, 16, 60, 86):
        sponge_reed(m, x, y, rnd.uniform(16, 30), int(x * 3 + y))
    mesas(m, rnd, 8, hx("#9E8CF5"), hx("#A8F5D8"), rmin=74, rmax=88)
    motes(m, "D9CCFF", 60, 2202, rmax=82, zmax=36, rad=(0.15, 0.4))
    bubbles_far = [(x, y, rnd.uniform(4, 30)) for x, y in far_spots(rnd, 30, 58, 86)]
    for p in bubbles_far:
        ball(m.glass("E8E2FF", 0.3), p, rnd.uniform(0.8, 2.6), (1, 1, 1), sub=1)
    m.bg = (0.70, 0.66, 0.99)
    return m.done()


# ----------------------------------------------------------- 23 Bleach Falls ---
def bleach_jug(bm):
    """Local space: base at z=0, spout along +z."""
    lathe(bm, [(0.1, 0), (6.6, 0.3), (7.4, 2), (7.4, 14), (6, 17), (2.4, 19.5), (2.4, 22.5), (2.0, 22.7), (0.1, 22.8)], (0, 0, 0), seg=20,
          col=lambda z, a: hx("#FF7AE4") if 5 < z < 11.5 and math.cos(a) > -0.2 else hx("#FFFFFF") if z < 19.5 else hx("#7FE3FF"), sx=1.0, sy=0.78)
    tube(bm, [(5.2, 0, 8), (9.2, 0, 10), (9.4, 0, 14), (5.4, 0, 16)], 1.1, hx("#F4F0FF"), seg=6)
    box(bm, (0, -5.9, 8.2), (6, 0.4, 4), hx("#FFFFFF"))


def terrace(m, x, y, levels, r0, rnd):
    """Travertine terraces of white chalk, each holding a fizzing pink pool."""
    z = -0.5
    for k in range(levels):
        r = r0 - k * 2.1
        cx, cy = x - k * 1.6, y + k * 0.6
        cyl(m.rim, (cx, cy, z), r, 5.2, lambda t: mix(hx("#E98ACB"), hx("#FFD6F0"), t), seg=20, r2=r * 0.97)
        cyl(m.glass("E040D0", 0.6), (cx, cy, z + 5.1), r - 1.1, 0.35, (1, 1, 1), seg=20)
        for q in range(10):  # chalk fringe dripping over the lip
            a = 2 * math.pi * q / 10 + k
            cyl(m.rim, (cx + math.cos(a) * r * 0.98, cy + math.sin(a) * r * 0.98, z + 5.2), 0.9, 3.2, hx("#FFE6F6"), seg=5, r2=0.1, axis=Vector((0, 0, -1)))
        for q in range(4):
            a = rnd.uniform(0, 6.28)
            d = rnd.uniform(0, r - 2)
            ball(m.glass("FFD6F6", 0.45), (cx + math.cos(a) * d, cy + math.sin(a) * d, z + 5.8 + rnd.uniform(0, 3)), rnd.uniform(0.4, 1.0), (1, 1, 1), sub=0)
        z += 5.2


def a23():
    m = W2Arena("zone_23_bleach_falls", 7301, "ED45F7")
    rnd = random.Random(23)
    floor_tiles(m, 15, lambda i, j, x, y: mix(mix(hx("#F6C4EC"), hx("#E3CCFB"), 1.0 * ((i + j) % 2)), hx("#D9A6F0"), clamp((max(abs(x), abs(y)) - 31) / 14)),
                hx("#B76FD0"), inset=0.12, var=0.05)
    floor_spots(m, rnd, 30, (0.35, 0.9), hx("#FFFFFF"), z=0.025, wob=0.1, seg=10, avoid_unit=True)  # fizz rings
    for x, y in ((-40, 20), (38, -30), (40, 36), (-38, -36)):
        disc(m.tex, (x, y), 3.2, hx("#E77FD8"), z=0.016, seg=18, wob=0.4, seed=int(x + y))
    common_w2(m, 23, hx("#C46BD8"), hx("#F3B5EE"), hx("#FFFFFF"), hx("#F28AE6"), 2.2,
              lambda side, k, z: hx("#B9A2F0") if k % 2 else hx("#CDB8F7"), hx("#F27FE2"))
    with m.slot():
        # right: a white chalk cliff with a tipped giant bleach jug pouring the falls
        cyl(m.rim, (84, -22, -0.5), 17, 48.5, lambda t: mix(hx("#7F64D8"), hx("#C3B0F7"), t), seg=7, r2=13.5, smooth=False)
        cyl(m.rim, (84, -22, 47.6), 13.6, 1.4, hx("#9FF0DA"), seg=7, r2=12.5, smooth=False)
        for k in range(6):  # ledges in the cliff face
            cyl(m.rim, (84, -22, 6 + k * 7), 17.3 - k * 0.6, 0.9, hx("#D9CBFA"), seg=7, r2=17 - k * 0.6, smooth=False)
        M = Matrix.Translation(Vector((80, -22, 61))) @ Matrix.Rotation(-1.918, 4, "Y")
        placed(m.rim, M, bleach_jug)
        spout = M @ Vector((0, 0, 22.6))
        pts = [spout, spout + Vector((-3.2, 0, -5)), Vector((spout.x - 4.6, spout.y, 30)), Vector((spout.x - 5, spout.y, 0))]
        tube(m.glass("FFFFFF", 0.7), pts, [2.0, 2.5, 3.2, 4.0], (1, 1, 1), seg=10)
        box(m.glass("FFFFFF", 0.7), (67.4, -22, 22), (0.8, 16, 44), (1, 1, 1))  # sheet falling down the cliff face
        cyl(m.glass("E040D0", 0.6), (54, -22, -0.45), 9, 0.4, (1, 1, 1), seg=22)
        for k in range(14):  # foam where the falls hit
            a = rnd.uniform(0, 6.28)
            lump(m.rim, (54 + math.cos(a) * rnd.uniform(1, 7), -22 + math.sin(a) * rnd.uniform(2, 9), -0.5), rnd.uniform(1.5, 3.2), hx("#FFFFFF"), seed=k, sz=0.7, sub=1, amp=0.3)
        for k in range(18):
            ball(m.glass("FFD6F6", 0.45), (54 + rnd.uniform(-7, 7), -22 + rnd.uniform(-8, 8), rnd.uniform(1, 18)), rnd.uniform(0.4, 1.3), (1, 1, 1), sub=0)
        terrace(m, 66, 30, 5, 13, rnd)
        # left: tall fizzing terraces and a bleach geyser plume
        terrace(m, -68, 4, 7, 17, rnd)
        terrace(m, -60, 38, 3, 9, rnd)
        cyl(m.rim, (-60, -36, -0.5), 7, 5, lambda t: mix(hx("#A98BEB"), hx("#E5D9FF"), t), seg=14, r2=3.5)
        cyl(m.glass("FFE3FA", 0.4), (-60, -36, 4.4), 3.2, 44, (1, 1, 1), seg=12, r2=1.8)
        cyl(m.glass("FFFFFF", 0.7), (-60, -36, 4.4), 1.6, 38, (1, 1, 1), seg=8, r2=0.8)
        puffs(m.glass("FFE3FA", 0.4), -60, -36, 46, 6, rnd, rise=10, spread=3, r0=3, r1=5.5)
        for k, (x, y) in enumerate(((-86, -34), (-84, 38), (92, 20), (-54, -40))):
            for q in range(5):
                d = Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 1)).normalized()
                K.crystal(m.glass("F9B8FF", 0.65), Vector((x + rnd.uniform(-2, 2), y + rnd.uniform(-2, 2), -0.5)), d, rnd.uniform(7, 16), rnd.uniform(1, 2))
        for i, (x, y) in enumerate(((-52, 16), (54, 2))):
            spore_colony(m, (x, y), 4, 2390 + i, "E9B8FF")
    # far: a ring of white cliffs with more falls, pink pools below
    outer_ground(m, lambda co: mix(hx("#C9A6EE"), hx("#E9C8F5"), clamp(0.5 + fbm(co * 0.05, 3, 5))), d=90)
    for k in range(18):
        a = math.pi * 1.05 + k * (math.pi * 0.9 / 17)
        x, y = math.cos(a) * 82, math.sin(a) * 82
        h = rnd.uniform(30, 52)
        cyl(m.rim, (x, y, -0.5), rnd.uniform(9, 14), h, lambda t: mix(hx("#7F64D8"), hx("#C9B8F8"), t), seg=7, r2=8, smooth=False)
        cyl(m.rim, (x, y, h - 0.5), 8.2, 1.2, hx("#9FF0DA"), seg=7, r2=7, smooth=False)
        if k % 3 == 1:
            n = Vector((-math.cos(a), -math.sin(a), 0))
            p = Vector((x, y, 0)) + n * 9
            box(m.glass("FFFFFF", 0.6), (p.x, p.y, h * 0.5), (2.4, 9, h), (1, 1, 1), rz=a)
            disc(m.glass("E040D0", 0.5), (p.x + n.x * 4, p.y + n.y * 4), 7, (1, 1, 1), z=-0.3, seg=18)
    mesas(m, rnd, 8, hx("#E2B8F5"), hx("#A8F5D8"), rmin=70, rmax=88, avoid=((0, -82, 40),))
    motes(m, "FFE0FA", 70, 2302, rmax=82, zmax=44, rad=(0.15, 0.4))
    m.bg = (0.88, 0.76, 0.99)
    return m.done()


# ------------------------------------------------------------ 24 Bubble Reef ---
def coral_branch(bm, p, d, L, r, depth, col, tip, rnd):
    q = p + d * L
    mid = p.lerp(q, 0.5) + Vector((rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), 0)) * L * 0.15
    tube(bm, [p, mid, q], [r, r * 0.9, r * 0.75], col, seg=6, cap=False)
    if depth == 0:
        ball(bm, q, r * 1.25, tip, sub=1)
        return
    for k in range(2 if depth > 1 else 3):
        a = rnd.uniform(0, 6.28)
        nd = (d + Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(0.8, 1.3)).normalized()
        nd.z = max(nd.z, 0.3)
        coral_branch(bm, q, nd.normalized(), L * rnd.uniform(0.62, 0.78), r * 0.72, depth - 1, col, tip, rnd)


def coral_tree(m, x, y, h, col, tip, seed):
    rnd = random.Random(seed)
    lump(m.rim, (x, y, -0.5), 4.5, cool(col, 0.8), seed=seed, sz=0.6, sub=1, amp=0.3)
    coral_branch(m.rim, Vector((x, y, -0.5)), Vector((0, 0, 1)), h * 0.4, 2.7, 3, col, tip, rnd)


def anemone(m, x, y, base_h, seed, body=hx("#FF6FA8"), body2=hx("#FFB0D2")):
    """Foam anemone on a reef pillar: fat column, ring of tentacles tipped with foam balls."""
    rnd = random.Random(seed)
    rock(m.rim, (x, y, -0.5), 6, hx("#E0507A"), hx("#FF9C9C"), seed, sz=base_h / 12.0, amp=0.25)
    top = base_h * 0.95
    cyl(m.rim, (x, y, top - 2), 3.4, 7, lambda t: mix(body, body2, t), seg=12, r2=4.2)
    for k in range(14):
        a = 2 * math.pi * k / 14
        L = rnd.uniform(4, 7)
        p0 = Vector((x + math.cos(a) * 3.6, y + math.sin(a) * 3.6, top + 5))
        p1 = p0 + Vector((math.cos(a) * L * 0.5, math.sin(a) * L * 0.5, L * 0.7))
        p2 = p1 + Vector((math.cos(a + 0.4) * L * 0.4, math.sin(a + 0.4) * L * 0.4, L * 0.25))
        tube(m.rim, [p0, p1, p2], [0.55, 0.45, 0.35], body2, seg=5)
        ball(m.rim, p2, 0.9, hx("#FFFFFF"), sub=1)
    ball(m.rim, (x, y, top + 5.2), 2.6, hx("#FFF4F8"), sub=1, sz=0.4)


def bubble_coral(m, x, y, h, seed):
    rnd = random.Random(seed)
    rock(m.rim, (x, y, -0.5), 7, hx("#FF6A6A"), hx("#FFB59A"), seed, sz=h / 14.0, amp=0.3)
    for k in range(18):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0, 6)
        ball(m.glass("FFC9DA", 0.6), (x + math.cos(a) * d, y + math.sin(a) * d, h * 0.95 + rnd.uniform(0, 3.5) - d * 0.4), rnd.uniform(1.1, 2.2), (1, 1, 1), sub=1)


def a24():
    m = W2Arena("zone_24_bubble_reef", 7401, "F7456F")
    rnd = random.Random(24)
    floor_grid_fn(m, 64, lambda x, y: shade(mix(hx("#FFB59E"), hx("#FFCDB4"), clamp(0.5 + 0.8 * fbm(Vector((x, y, 0)) * 0.06, 3, 24))),
                                            1 - 0.06 * (0.5 + 0.5 * math.sin(x * 0.42 + 2.2 * fbm(Vector((x, y, 0)) * 0.05, 2, 9)))))
    for _ in range(22):  # shells and pebbles
        x, y = rnd.uniform(-42, 42), rnd.uniform(-42, 42)
        if keep_clear(x, y) or max(abs(x), abs(y)) < 30:
            continue
        disc(m.tex, (x, y), rnd.uniform(0.5, 1.2), rnd.choice((hx("#FFFFFF"), hx("#FFB8C8"), hx("#B9F2FF"), hx("#FFE29A"))), z=0.025, seg=7, wob=0.3, seed=rnd.randint(0, 999))
    for x, y in ((-38, 38), (36, -38), (38, 30), (-36, -30)):  # starfish
        for k in range(5):
            a = 2 * math.pi * k / 5
            strip(m.tex, [(x, y), (x + math.cos(a) * 1.8, y + math.sin(a) * 1.8)], 0.7, hx("#FF8A6A"), z=0.03)
    common_w2(m, 24, hx("#FF6F86"), hx("#FFA08A"), hx("#FFF1E8"), hx("#FF7F9A"), 2.0,
              lambda side, k, z: hx("#FF6F86") if k % 2 else hx("#FF8F80"), hx("#FF4F7A"))
    with m.slot():
        # left: a giant bubble wand stuck in the sand, blowing bubbles over the cliffs
        tube(m.rim, [(-74, 20, -0.5), (-73, 20, 14), (-71, 20, 26)], 1.6, lambda t: hx("#FF5FA0") if (t * 10) % 2 < 1 else hx("#FFE066"), seg=8)
        rainbow = (hx("#FF5F7A"), hx("#FFB547"), hx("#FFF06A"), hx("#5FF0A0"), hx("#5FC8FF"), hx("#B07BFF"))
        K.ring_tube(m.rim, Vector((-70, 20, 40)), Vector((1, 0, 0)), 13.5, 1.6, seg=40, tseg=8,
                    color=lambda t: rainbow[int(t * 12) % 6])
        cyl(m.glass("FFD6F2", 0.28), (-70, 20, 40), 13.2, 0.2, (1, 1, 1), seg=32, axis=Vector((1, 0, 0)))
        for k in range(9):
            ball(m.glass("FFE3F4", 0.32), (-62 + k * 1.8 + rnd.uniform(-2, 2), 20 + rnd.uniform(-12, 12), 36 + k * 1.6 + rnd.uniform(-4, 4)), rnd.uniform(1.4, 3.6), (1, 1, 1), sub=1)
        coral_tree(m, -62, -32, 40, hx("#B05CFF"), hx("#FFD1FF"), 2401)
        anemone(m, -58, 42, 26, 2402)
        bubble_coral(m, -80, -10, 30, 2403)
        coral_tree(m, -84, 34, 34, hx("#FF8A3D"), hx("#FFE29A"), 2404)
        # right: anemones, bubble coral and coral trees
        anemone(m, 60, -36, 30, 2405, body=hx("#FF8A5C"), body2=hx("#FFC79E"))
        coral_tree(m, 64, 6, 46, hx("#FF4FA0"), hx("#FFE0F0"), 2406)
        bubble_coral(m, 58, 38, 24, 2407)
        coral_tree(m, 84, -24, 36, hx("#3FD0FF"), hx("#E6FBFF"), 2408)
        anemone(m, 86, 30, 20, 2409, body=hx("#B07BFF"), body2=hx("#E2C9FF"))
        for k, (x, y) in enumerate(((-52, -6), (52, -14), (-50, -46), (54, 48))):  # brain coral
            ball(m.rim, (x, y, 1.5), rnd.uniform(3, 4.5), lambda co: shade(hx("#FFB347"), 1 + 0.12 * math.sin(co.x * 3 + co.y * 2 + co.z * 3)), sub=2, sz=0.7)
        for x in (-1, 1):  # bubble streams
            for q in range(3):
                bx, by = x * rnd.uniform(50, 90), rnd.uniform(-44, 44)
                for k in range(8):
                    ball(m.glass("FFE3F4", 0.32), (bx + rnd.uniform(-0.8, 0.8), by + rnd.uniform(-0.8, 0.8), 6 + k * 6.5), 0.6 + k * 0.12, (1, 1, 1), sub=0)
    # far: reef wall, kelp ribbons, a sunken giant scrub brush
    outer_ground(m, lambda co: mix(hx("#FFAE98"), hx("#FFC6AE"), clamp(0.5 + fbm(co * 0.05, 3, 6))), d=90)
    for k, (x, y) in enumerate(far_spots(rnd, 22, 62, 88)):
        rock(m.rim, (x, y, -0.5), rnd.uniform(7, 13), hx("#E86A8E"), hx("#FFC2A8"), 2450 + k, sz=rnd.uniform(0.8, 1.6), amp=0.3)
    for k, (x, y) in enumerate(far_spots(rnd, 14, 60, 86)):
        h = rnd.uniform(18, 40)
        tube(m.rim, [(x + math.sin(q * 0.9 + k) * 2.5, y + math.cos(q * 0.7) * 1.5, q * h / 6) for q in range(7)], 0.9, hx("#3FD6A8") if k % 2 else hx("#7BE85F"), seg=5)
    box(m.rim, (8, -74, 6), (64, 16, 9), lambda co: mix(hx("#4FC3FF"), hx("#9BE3FF"), clamp(co.z / 10)), rz=0.15)
    for i in range(14):
        for j in range(3):
            cyl(m.rim, (-20 + i * 4.3, -79 + j * 5 + i * 0.64, 10.4), 1.0, 5, hx("#FFE066"), seg=5, r2=1.3)
    for k, (x, y) in enumerate(far_spots(rnd, 6, 64, 86)):
        coral_tree(m, x, y, rnd.uniform(26, 36), (hx("#B05CFF"), hx("#FF4FA0"), hx("#FF8A3D"))[k % 3], hx("#FFE6F2"), 2470 + k)
    motes(m, "FFE6EE", 70, 2402, rmax=82, zmax=40, rad=(0.2, 0.5))
    m.bg = (0.55, 0.86, 0.96)
    return m.done()


# ----------------------------------------------------------- 25 Sponge Jungle ---
SPONGES = ((hx("#FFC93F"), hx("#1FA35A"), hx("#3FD07A")), (hx("#FF7FB8"), hx("#2F7BEA"), hx("#5FB0FF")),
           (hx("#FF9A3F"), hx("#7A3FE0"), hx("#A77BFF")), (hx("#5FD8FF"), hx("#1FA35A"), hx("#3FD07A")))


def kitchen_sponge(bm, c, w, d, t, rz, seed, rx=0.0, ry=0.0, kind=0):
    """Candy sponge block with a darker scouring layer on top."""
    x, y, z = c
    body, s1, s2 = SPONGES[kind % len(SPONGES)]
    box(bm, (x, y, z), (w, d, t), sponge_col(body, 0.72, 0.9, seed), rz=rz, rx=rx, ry=ry)
    M = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X")
    up = M @ Vector((0, 0, t / 2 + 0.75))
    box(bm, (x + up.x, y + up.y, z + up.z), (w * 1.01, d * 1.01, 1.5), lambda co: mix(s1, s2, clamp(0.5 + fbm(co * 1.2, 2, seed))), rz=rz, rx=rx, ry=ry)


def loofah_trunk(m, x, y, h, r):
    lathe(m.rim, [(r * 1.25, -0.5), (r, h * 0.15), (r * 0.9, h * 0.45), (r * 0.95, h * 0.6), (r * 0.7, h * 0.8), (r * 0.6, h * 0.86)], (x, y, 0), seg=14,
          col=lambda z, a: hx("#F2D79A") if math.sin(a * 7 + z * 0.8) * math.sin(a * 7 - z * 0.8) > 0.15 else hx("#D9B46A"))


def sponge_tree(m, x, y, h, seed):
    rnd = random.Random(seed)
    loofah_trunk(m, x, y, h, 2.8)
    for k in range(3):
        a = rnd.uniform(0, 6.28)
        z = h * (0.7 + 0.13 * k)
        d = rnd.uniform(2, 5) if k < 2 else 0
        cx, cy = x + math.cos(a) * d, y + math.sin(a) * d
        tube(m.rim, [(x, y, h * 0.55 + k * 2), (cx, cy, z - 2)], 0.9, hx("#E3C27D"), seg=5)
        kitchen_sponge(m.rim, (cx, cy, z), rnd.uniform(14, 19) - k * 2, rnd.uniform(9, 12) - k, 4.6, rnd.uniform(0, 3), seed + k,
                       rx=rnd.uniform(-0.12, 0.12), ry=rnd.uniform(-0.12, 0.12), kind=seed + (k if k == 2 else 0))
    return rnd


def loofah_vine(bm, p0, p1, sag, r=0.7):
    p0, p1 = Vector(p0), Vector(p1)
    pts = [p0.lerp(p1, t / 8) - Vector((0, 0, sag * math.sin(math.pi * t / 8))) for t in range(9)]
    tube(bm, pts, r, lambda t: hx("#F2D79A") if (t * 40) % 2 < 1 else hx("#D7AE62"), seg=6)


def frond(m, x, y, rz, L, col, seed):
    lump(m.rim, (x + math.cos(rz) * L * 0.5, y + math.sin(rz) * L * 0.5, 1.5), L * 0.5, (lambda co: mix(cool(col, 0.8), col, clamp(co.z / 3))),
         seed=seed, sx=1.0, sy=0.3, sz=0.12, seat=False, rz=rz, amp=0.08)


def a25():
    m = W2Arena("zone_25_sponge_jungle", 7501, "F7AE45")
    rnd = random.Random(25)
    floor_grid_fn(m, 60, lambda x, y: mix(hx("#26A89A"), hx("#55CDB9"), clamp(0.5 + 0.9 * fbm(Vector((x, y, 0)) * 0.085, 4, 25))))
    for k in range(18):  # sponge stepping tiles around the medallion
        a = math.pi * 0.5 + (k / 17) * math.pi * 1.6
        x, y = math.cos(a) * 21, math.sin(a) * 21
        s = 1.7
        poly(m.tex, [(x - s, y - s, 0.03), (x + s, y - s, 0.03), (x + s, y + s, 0.03), (x - s, y + s, 0.03)],
             lambda co: hx("#C9E86A") if fbm(co * 1.4, 2, k) > 0.2 else hx("#DDF58C"))
    for _ in range(70):  # leaf litter
        x, y = rnd.uniform(-43, 43), rnd.uniform(-43, 43)
        if keep_clear(x, y):
            continue
        disc(m.tex, (x, y), rnd.uniform(0.35, 0.9), rnd.choice((hx("#FFB347"), hx("#FF7FA8"), hx("#FFE066"), hx("#9BF0B8"))), z=0.025, seg=6, wob=0.4, seed=rnd.randint(0, 999))
    common_w2(m, 25, hx("#1FA35A"), hx("#FFC93F"), hx("#FFF0C9"), hx("#FFB347"), 2.6,
              lambda side, k, z: hx("#FFC93F") if z < 1.8 else hx("#26B060"), hx("#2BBF6A"))
    with m.slot():
        trees = ((-62, -30, 46), (-76, 8, 54), (-58, 34, 38), (64, -34, 50), (74, 6, 40), (60, 34, 46), (-86, -36, 34), (88, 32, 36))
        for k, (x, y, h) in enumerate(trees):
            sponge_tree(m, x, y, h, 2501 + k * 7)
        for a, b, s in ((0, 1, 7), (1, 2, 6), (3, 4, 6), (4, 5, 7), (0, 6, 5), (5, 7, 5)):  # loofah vines between canopies
            (x0, y0, h0), (x1, y1, h1) = trees[a], trees[b]
            loofah_vine(m.rim, (x0, y0, h0 * 0.82), (x1, y1, h1 * 0.82), s)
        for k, (x, y, h) in enumerate(trees[:6]):  # dangling vines
            for q in range(3):
                a = rnd.uniform(0, 6.28)
                px, py = x + math.cos(a) * 5, y + math.sin(a) * 4
                L = rnd.uniform(8, 16)
                tube(m.rim, [(px, py, h * 0.7), (px + 0.6, py, h * 0.7 - L * 0.5), (px, py + 0.4, h * 0.7 - L)], 0.45, hx("#E6C783"), seg=5)
                ball(m.glow("FFD27A"), (px, py + 0.4, h * 0.7 - L - 0.6), 0.8, (1, 1, 1), sub=1)
        for k in range(16):  # giant jungle fronds at the tree feet
            x = rnd.choice((-1, 1)) * rnd.uniform(52, 88)
            y = rnd.uniform(-36, 36)
            frond(m, x, y, rnd.uniform(0, 6.28), rnd.uniform(8, 13), rnd.choice((hx("#2FC48A"), hx("#FF7FB0"), hx("#5FD0FF"))), k)
        for k, (x, y) in enumerate(((-52, -8), (54, 18), (-50, 46), (52, -48))):  # glowing jungle bulbs
            for q in range(3):
                bx, by = x + rnd.uniform(-2, 2), y + rnd.uniform(-2, 2)
                h = rnd.uniform(5, 10)
                tube(m.rim, [(bx, by, -0.5), (bx + 0.5, by, h)], 0.35, hx("#2FA86E"), seg=5)
                ball(m.glow("FFD27A"), (bx + 0.5, by, h + 0.6), 0.9, (1, 1, 1), sub=1)
        for i, (x, y) in enumerate(((-54, 18), (56, -14))):
            spore_colony(m, (x, y), 4, 2590 + i, "E9B8FF")
    # far: a canopy wall of sponge trees and a giant fallen sponge
    outer_ground(m, lambda co: mix(hx("#219C90"), hx("#4CC4B0"), clamp(0.5 + fbm(co * 0.05, 3, 7))), d=90)
    for k, (x, y) in enumerate(far_spots(rnd, 14, 62, 86)):
        sponge_tree(m, x, y, rnd.uniform(34, 50), 2550 + k * 5)
    kitchen_sponge(m.rim, (-30, -72, 6), 44, 22, 12, 0.12, 77, ry=0.06, kind=1)
    for k, (x, y) in enumerate(far_spots(rnd, 20, 58, 88)):
        frond(m, x, y, rnd.uniform(0, 6.28), rnd.uniform(9, 15), rnd.choice((hx("#2FC48A"), hx("#FF7FB0"))), 300 + k)
    motes(m, "FFE3A8", 60, 2502, rmax=82, zmax=48, rad=(0.15, 0.4))
    m.bg = (0.99, 0.86, 0.66)
    return m.done()


ASSETS_A = [("zone_21_crash_crater", a21), ("zone_22_suds_swamp", a22), ("zone_23_bleach_falls", a23),
            ("zone_24_bubble_reef", a24), ("zone_25_sponge_jungle", a25)]
ASSETS = ASSETS_A  # lets this module build on its own (--module arenas_w2_a)
