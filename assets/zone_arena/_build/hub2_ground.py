# hub2_ground.py - the World 2 hub floor, "Spore Pod Colony" on Planet Sterilia.
# Soft teal alien moss with lilac mold colonies and glowing spore-root paths, lavender
# crystal banks (B8A8F5) with mint caps past the hub walls, giant alien scenery beyond.
#
# Same size, paths and walk lines as the CURRENT World 1 hub (GameConfig.world hubSize 148 x
# hubDepth 122, WorldService.buildHub). Floor top z = 0, pivot 0.5 below. Blender -> Roblox:
# +Y = Roblox +Z, +X = Roblox -X (front = Blender -Y = toward the zones). In Blender coords:
#   floor          x -74..74, y -61..61   (exit to Zone 21 through y = -61, |x| < 45)
#   main walk      centre (0, -16), 17 x 90, chevrons at y = -48..18 step 11 pointing to -Y
#   spawn          (0, 22)
#   mold shop deck (+49, -19) 44 x 78  (Roblox x = -49, pink / violet)
#   training deck  (-49, -19) 44 x 78  (Roblox x = +49, aqua), VIP pad (-60, 44)
#   hatch garden   (0, 43) 54 x 29     (sunny yellow)
#   stations       fuse (40, 44), rebirth (-40, 44), teleport (61, 44)
# Colours follow HubPalette WORLD2 (grass 3FC7A8/58D6B8, path F1E4FF, cliff B8A8F5,
# cap 8DF2C4, chevron 6FFFD8) and keep World 1's accent family per area.

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp
from arenakit import (ArenaMold, box, cyl, ball, lump, lathe, tube, strip, disc, ring_flat, poly,
                      mold_growth, digit_flat)

HX, HY = 74.0, 61.0
GRASS, GRASS_L = hx("#3FC7A8"), hx("#58D6B8")
PATH = hx("#F1E4FF")
CLIFF, CAP = hx("#B8A8F5"), hx("#8DF2C4")
ROOT = "6FFFD8"
COLONIES = [((22, 6), 7, hx("#C79BFF")), ((-20, -50), 6, hx("#B48CF5")), ((-24, 18), 5, hx("#D9A6FF")),
            ((24, -54), 5, hx("#C79BFF")), ((-64, 54), 5, hx("#B48CF5")), ((68, 52), 4, hx("#D9A6FF")),
            ((14, 30), 3.5, hx("#C79BFF")), ((-14, -30), 4, hx("#D9A6FF"))]
# raised walkways and decks: (x, y, w, d, top, surface, edge)
DECKS = (
    (49, -19, 44, 78, 0.20, hx("#E7C6FF"), hx("#B07CF0")),   # mold shop (pink / violet)
    (-49, -19, 44, 78, 0.20, hx("#B4F4F4"), hx("#4FC8D8")),  # training (aqua)
    (0, 43, 54, 29, 0.20, hx("#FFF0A8"), hx("#FFB13D")),     # hatch garden (sunny yellow)
    (0, -16.75, 17, 88.5, 0.16, PATH, hx("#9C86EE")),        # main walk (y -61..27.5, meets the hatch deck rim) (pale lilac spore-root path)
)


def moss(x, y):
    p = Vector((x, y, 0))
    c = mix(GRASS, GRASS_L, clamp(0.5 + 0.8 * fbm(p * 0.05, 3, 21)))
    for (cx, cy), r, col in COLONIES:
        d = math.hypot(x - cx, y - cy)
        if d < r * 1.7:
            ring = 0.5 + 0.5 * math.sin(d * 1.6 + fbm(p * 0.3, 2) * 2)
            t = clamp(1 - d / (r * 1.7)) ** 0.6
            c = mix(c, mix(shade(col, 0.85), shade(col, 1.2), ring), t * 0.9)
    return c


def on_deck(x, y, pad=1.0):
    return any(abs(x - dx) < w / 2 + pad and abs(y - dy) < d / 2 + pad for dx, dy, w, d, *_ in DECKS)


def floor(m, stud):
    """Rectangular moss floor: square-ish tiles (stud look) or a smooth colour grid."""
    nx, ny = (37, 30) if stud else (74, 61)
    sx, sy = 2 * HX / nx, 2 * HY / ny
    box(m.tex, (0, 0, -0.65), (2 * HX, 2 * HY, 1.0), hx("#2A9E95"))
    lay = K.col_layer(m.tex)
    if stud:
        for i in range(nx):
            for j in range(ny):
                x0, y0 = -HX + i * sx, -HY + j * sy
                c = shade(moss(x0 + sx / 2, y0 + sy / 2), 0.93 if (i + j) % 2 else 1.04)
                poly(m.tex, [(x0, y0, 0), (x0 + sx, y0, 0), (x0 + sx, y0 + sy, 0), (x0, y0 + sy, 0)], c)
    else:
        vs = [[None] * (ny + 1) for _ in range(nx + 1)]
        for i in range(nx + 1):
            for j in range(ny + 1):
                x, y = -HX + i * sx, -HY + j * sy
                v = m.tex.verts.new(Vector((x, y, 0)))
                v[lay] = (*K.lin(moss(x, y)), 1.0)
                vs[i][j] = v
        for i in range(nx):
            for j in range(ny):
                m.tex.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))


def decks(m):
    for x, y, w, d, top, surf, edge in DECKS:
        box(m.tex, (x, y, top / 2 - 0.01), (w, d, top + 0.02), surf)
        e, h = 0.65, top - 0.03  # border strips around the deck, just below its top (no overlap)
        for c, sz in (((x, y + d / 2 + e / 2), (w + 2 * e, e)), ((x, y - d / 2 - e / 2), (w + 2 * e, e)),
                      ((x + w / 2 + e / 2, y), (e, d)), ((x - w / 2 - e / 2, y), (e, d))):
            box(m.tex, (c[0], c[1], h / 2 - 0.01), (sz[0], sz[1], h + 0.02), edge)
    for y in range(-48, 19, 11):  # route chevrons pointing toward the zones (-Y)
        for side in (-1, 1):
            box(m.tex, (side * 1.2, y, 0.2), (0.85, 3.8, 0.04), hx("#6FFFD8"), rz=side * 0.69)


def spore_roots(m, rnd):
    """Glowing spore roots: lines along the walk edges and branching tendrils over the moss."""
    for sx in (-1, 1):
        strip(m.glow(ROOT), [(sx * 7.6, -60), (sx * 7.6, 28)], 0.3, (1, 1, 1), z=0.22)
    for start, ang in (((9, -40), 0.0), ((9, -6), 0.25), ((-9, -40), math.pi), ((-9, -6), math.pi - 0.25),
                       ((9, 20), 0.35), ((-9, 20), math.pi - 0.35), ((0, 58.5), 1.57), ((-28, 52), 2.4), ((28, 52), 0.7)):
        for b in range(2):
            x, y = start
            a = ang + (b - 0.5) * 0.7
            pts = [(x, y)]
            for k in range(7):
                a += rnd.uniform(-0.5, 0.5)
                x, y = x + math.cos(a) * 2.4, y + math.sin(a) * 2.4
                if on_deck(x, y, 0.4) or abs(x) > HX - 2 or abs(y) > HY - 2:
                    break
                pts.append((x, y))
            if len(pts) > 2:
                strip(m.glow(ROOT), pts, 0.45, (1, 1, 1), z=0.03)
                disc(m.glow(ROOT), pts[-1], 0.6, (1, 1, 1), z=0.035, seg=8)


def spawn_and_pads(m):
    # spawn medallion, raised over the walk (0.16) and the hatch deck edge (0.20)
    disc(m.tex, (0, 22), 7.4, hx("#2E2A6E"), z=0.24, seg=48)
    ring_flat(m.tex, (0, 22), 7.4, 8.2, z=0.245, seg=48, col=hx("#B8A8F5"))
    for r, c in ((7.0, ROOT), (6.0, "C79BFF"), (2.6, ROOT)):
        ring_flat(m.glow(c), (0, 22), r - 0.3, r, z=0.27, seg=56)
    plus_one(m, (0, 22), 2.0, "FFFFFF", z=0.27)
    for (x, y, c, c2) in ((40, 44, "FFE45C", "FFFFFF"), (-40, 44, "FF7AC0", "FFFFFF"), (61, 44, "8C7CFF", "FFD84A")):
        ring_flat(m.glow(c), (x, y), 7.0, 7.6, z=0.04, seg=40)
        ring_flat(m.glow(c2), (x, y), 8.1, 8.35, z=0.04, seg=40)
    ring_flat(m.glow("FFD84A"), (-60, 44), 7.3, 7.8, z=0.04, seg=40)  # VIP altar pad


def banks(m, rnd, stud):
    """Lavender crystal banks with mint caps past the hub walls, stepping up and away."""
    col = lambda co: mix(hx("#9C86EE"), CLIFF, clamp(0.4 + co.z / 18 + 0.15 * fbm(co * 0.1, 2)))
    runs = []
    for i in range(7):  # behind the hatch garden (+Y)
        runs.append(((i - 3) * 22, 1, 22))
    for sx in (-1, 1):
        for j in range(6):  # sides
            runs.append((sx, (j - 2.5) * 22, 22, "side"))
    for x, y, *rest in runs:
        if rest and rest[-1] == "side":
            sx, yy, L = x, y, rest[0]
            for level in range(1 + (int(yy) * 7 % 5) // 2 + 1):
                xx = sx * (HX + 4 + 6 + level * 8)
                z = level * 5
                box(m.rim, (xx, yy, z + 2.5), (12, L, 5 + 0.5), col)
                box(m.rim, (xx, yy, z + 5.3), (12, L, 0.8), CAP if level % 2 == 0 else hx("#7FE8D0"))
        else:
            xx, L = x, rest[0]
            for level in range(1 + (int(xx) * 3 % 5) // 2 + 1):
                yy = HY + 4 + 6 + level * 8
                z = level * 5
                box(m.rim, (xx, yy, z + 2.5), (L, 12, 5 + 0.5), col)
                box(m.rim, (xx, yy, z + 5.3), (L, 12, 0.8), CAP if level % 2 == 0 else hx("#7FE8D0"))
    for sx in (-1, 1):  # front shoulders beside the trail to Zone 21 (|x| 45..74+, y < -61)
        for level in range(3):
            x0 = 47 + level * 6
            box(m.rim, (sx * (x0 + 104) / 2, -HY - 6 - level * 3, level * 5 + 2.5), (104 - x0, 10, 5.5), col)
            box(m.rim, (sx * (x0 + 104) / 2, -HY - 6 - level * 3, level * 5 + 5.3), (104 - x0, 10, 0.8), CAP)
    # crystal clusters on the banks
    for k in range(26):
        a = rnd.uniform(0, 6.28)
        x, y = rnd.uniform(-100, 100), rnd.uniform(-75, 90)
        if abs(x) < HX + 6 and y < HY + 6:
            continue
        if y < -HY and abs(x) < 50:
            continue
        for q in range(4):
            d = Vector((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), 1)).normalized()
            K.crystal(m.glass("CDBFFF", 0.55) if q % 2 else m.rim, Vector((x + rnd.uniform(-2, 2), y + rnd.uniform(-2, 2), 4)), d, rnd.uniform(5, 13), rnd.uniform(1.0, 2.0), color=mix(CLIFF, hx("#E9E2FF"), rnd.random()))


def spore_tree(m, x, y, h, cap, glow, seed):
    """Alien spore stalk: curving lilac stem, puffy cap with glowing spore dots."""
    rnd = random.Random(seed)
    tube(m.rim, [(x, y, -0.5), (x + rnd.uniform(-3, 3), y + rnd.uniform(-3, 3), h * 0.5), (x, y, h)], [h * 0.06, h * 0.045, h * 0.05], lambda t: mix(hx("#9C86EE"), hx("#E9E2FF"), t), seg=10)
    r = h * 0.32
    lump(m.rim, (x, y, h - r * 0.1), r, lambda co: mix(shade(cap, 0.75), shade(cap, 1.15), clamp((co.z - h + r * 0.3) / (r * 0.8))), seed=seed, sz=0.55, sub=2, amp=0.08, seat=False)
    for k in range(9):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0.2, 0.8) * r
        z = h - r * 0.1 + r * 0.55 * math.sqrt(max(0, 1 - (d / r) ** 2)) * 0.95
        ball(m.glow(glow), (x + math.cos(a) * d, y + math.sin(a) * d, z), r * rnd.uniform(0.07, 0.11), (1, 1, 1), sub=1, sz=0.5)


def pod_shell(m, x, y, s, rz, seed):
    """A broken piece of the crashed spore pod's hull lying in the moss."""
    bm = K.new_bm()
    lathe(bm, [(0.1, 0), (s * 0.5, s * 0.08), (s * 0.85, s * 0.3), (s, s * 0.6)], (0, 0, 0), seg=14, sx=1.0, sy=0.6,
          col=lambda z, a: mix(hx("#7FE8D0"), hx("#E9E2FF"), 0.5 + 0.5 * math.sin(a * 5 + z)))
    M = Matrix.Translation((x, y, -0.4)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(0.5, 4, "X")
    for v in bm.verts:
        v.co = M @ v.co
    K.merge_into(m.rim, bm)
    bm.free()


def plus_one(m, c, s, hexc, z):
    """The game's "+1", readable from the spawn looking toward the zones' hub side (+Y)."""
    x, y = c
    strip(m.glow(hexc), [(x + s * 1.1, y), (x + s * 0.1, y)], s * 0.28, (1, 1, 1), z=z)
    strip(m.glow(hexc), [(x + s * 0.6, y - s * 0.5), (x + s * 0.6, y + s * 0.5)], s * 0.28, (1, 1, 1), z=z)
    digit_flat(m.glow(hexc), "1", (x - s * 0.7, y), s * 1.5, s * 0.28, right=Vector((-1, 0, 0)), upv=Vector((0, 1, 0)), z=z)


def hub2_ground(stud=False):
    m = ArenaMold("hub2_ground", 9201, half=HX)
    m.cam_dist = 1.0
    m.views = (("front", (0.0, 0.85, 1.1)), ("back", (0.3, -0.5, 1.3)))
    rnd = random.Random(92)
    floor(m, stud)
    decks(m)
    spore_roots(m, rnd)
    spawn_and_pads(m)
    for x, y in ((-30, -60), (30, -60)):  # trail mouth markers to Zone 21
        disc(m.glow(ROOT), (x, y + 1.5), 0.6, (1, 1, 1), z=0.04, seg=10)
    # flat lilac mold specks over the moss (off the walkways)
    for _ in range(50):
        x, y = rnd.uniform(-72, 72), rnd.uniform(-59, 59)
        if on_deck(x, y) or math.hypot(x, y - 22) < 10:
            continue
        disc(m.tex, (x, y), rnd.uniform(0.5, 1.6), rnd.choice((hx("#C79BFF"), hx("#E9C6FF"), hx("#7FE8D0"))), z=0.01, seg=9, wob=0.4, seed=rnd.randint(0, 999))
    # --- outside the hub walls ---
    box(m.rim, (0, 0, -1.2), (230, 200, 1.0), hx("#33B5A0"))
    banks(m, rnd, stud)
    for k, (x, y, h, cap, g) in enumerate((
            (-104, 30, 40, hx("#C79BFF"), "F2D9FF"), (104, -10, 44, hx("#FF8FD0"), "FFE0F2"),
            (-98, -50, 34, hx("#6FE9FF"), "D9FBFF"), (100, 60, 38, hx("#C79BFF"), "F2D9FF"),
            (-60, 96, 46, hx("#FFB86F"), "FFF0D9"), (40, 98, 42, hx("#6FE9FF"), "D9FBFF"),
            (-20, 104, 36, hx("#FF8FD0"), "FFE0F2"), (96, -64, 30, hx("#FFB86F"), "FFF0D9"))):
        spore_tree(m, x, y, h, cap, g, 920 + k)
    for k, (x, y, s, rz) in enumerate(((-92, 70, 14, 0.4), (88, 84, 12, 2.2), (-104, -10, 10, 1.2), (106, 26, 11, 4.0))):
        pod_shell(m, x, y, s, rz, 940 + k)
    for k in range(10):
        a = 2 * math.pi * k / 10 + 0.3
        x, y = math.cos(a) * 112, math.sin(a) * 96
        if y < -60 and abs(x) < 50:
            continue
        mold_growth(m, (x, y), rnd.uniform(5, 8), 960 + k, base=rnd.choice((hx("#8E5CF5"), hx("#2FB89A"), hx("#C79BFF"))), tip=hx("#F2FFF8"), glow=rnd.choice(("6FFFD8", "E9B8FF")), spikes=7, z=0)
    for k in range(90):
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(90, 120)
        ball(m.glow(rnd.choice(("6FFFD8", "E9B8FF", "FFF0A8"))), (math.cos(a) * r, math.sin(a) * r * 0.85, rnd.uniform(4, 50)), rnd.uniform(0.3, 0.8), (1, 1, 1), sub=0)
    m.bg = (0.62, 0.66, 0.92)
    return m


ASSETS_H = [("hub2_ground", hub2_ground)]
