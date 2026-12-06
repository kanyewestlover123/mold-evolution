# hub2.py - World 2 hub set pieces: the Spore Pod Colony on Planet Sterilia.
#
# The crashed spore pod, cracked open and overgrown, is the mold's base: teal alien moss,
# lilac mold colonies, cool lavender crystal (B8A8F5) with mint caps, glowing spore roots.
# Each piece keeps the SAME footprint, pivot and facing as its World 1 counterpart
# (assets/hub/README.md, hub.py, hub_teleport.py) so it drops into the same coordinates,
# and keeps its station's accent family (theming.md): shop pink/violet, eggs sunny yellow,
# fuse gold + rainbow, rebirth gold/pink/violet, teleport indigo/gold.
#
#   hub2_mold_shop        pod-hull storefront, decorated side faces +Z (Blender +Y), 206 wide
#   hub2_egg_area         nest in the cracked spore pod's shell (symmetric plaza, ~45 x 46)
#   hub2_fuse_station     5 seed pods piped by spore roots into a cracked-pod fusion chamber
#   hub2_rebirth_station  crystal dais, gold rebirth ring, crystal spires, pod-petal fins
#   hub2_teleport_station pod beacon tower on an indigo/gold hex dais (spinnable warp rings
#                         use the same Glow colours as hub_teleport_station, so SpinParts /
#                         SparkleParts entries can be copied)
#   hub_world_portal      the walk-in World Portal (~14 x 16): left half World 1's mold
#                         world (amber agar, green fuzz), right half Planet Sterilia
#                         (lavender crystal, teal moss), teal-lilac vortex on both faces.
#                         Glow parts that hold ONLY one moving piece (for SpinParts /
#                         SparkleParts): Glow_5FFFE6 + Glow_C9A0FF vortex arms,
#                         Glow_A8FFF0 + Glow_F2E6FF vortex rings, Glow_C8FFB0 + Glow_E6D6FF motes
#
#   blender -b -t 2 --python assets/_kit/assetbuild.py -- --designs assets/hub/_build \
#       --module hub2 --out <dir> --tex 1024 --budget 16000

import math
import os
import random
import sys

import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hub as H  # noqa: E402  (World 1 hub helpers, not edited)
from hub import K, hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from hub import UP, FWD, BACK, RAINBOW, text, motes, new, fib_dirs, puffs, orbit_points, crown, sporangium, egg_bm  # noqa: E402
from hub_teleport import RING_COLORS, HEX  # noqa: E402

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "zone_portal", "_build"))

# ------------------------------------------------------------ palette ---
MOSS1, MOSS2 = hx("#23B49A"), hx("#7FE8C8")
LILAC1, LILAC2 = hx("#A57BFF"), hx("#D9C2FF")
XTAL, MINT = hx("#B8A8F5"), hx("#9FF5D0")
HULL1, HULL2, HULL_RIB = hx("#7E62D8"), hx("#B79CFF"), hx("#5C46B8")
HULL_IN = hx("#E6FFF4")
INDIGO = hx("#1E1640")
ROOT_GLOW = "7FFFE0"


# ------------------------------------------------------------ helpers ---
def xtal(bm, base, d, L, r, seg=6, body=XTAL, cap=MINT):
    """Lavender crystal with a mint cap."""
    d = Vector(d).normalized()
    M = K.frame(base, d)
    K.add_cone(bm, M, r * 0.85, r, L * 0.68, seg, color=lambda t: mix(shade(body, 0.85), body, t), smooth=False)
    K.add_cone(bm, M @ Matrix.Translation((0, 0, L * 0.68)), r, 0.0, L * 0.32, seg, color=cap, smooth=False)


def cluster(bm, base, size, seed, n=5, spread=0.5):
    rnd = random.Random(seed)
    base = Vector(base)
    xtal(bm, base, UP, size, size * 0.2)
    for k in range(n - 1):
        a = 2 * math.pi * k / (n - 1) + rnd.random()
        d = Vector((math.cos(a) * spread, math.sin(a) * spread, 1.0))
        xtal(bm, base + Vector((math.cos(a), math.sin(a), 0)) * size * 0.18, d, size * rnd.uniform(0.45, 0.75), size * 0.14)


def colony(m, p, r, seed, glow="E0B8FF"):
    """Lilac mold colony: a cluster of fuzzy domes with tiny sporangia."""
    rnd = random.Random(seed)
    p = Vector(p)
    for k in range(5):
        a = 2 * math.pi * k / 5 + rnd.random()
        q = p + Vector((math.cos(a) * r * 0.55, math.sin(a) * r * 0.55, 0))
        K.add_uvs(m.tex, Matrix.Translation(q) @ Matrix.Diagonal((1, 1, 0.6, 1)), 12, 6, r * rnd.uniform(0.4, 0.6), color=mix(LILAC1, LILAC2, rnd.random()))
    K.add_uvs(m.tex, Matrix.Translation(p) @ Matrix.Diagonal((1, 1, 0.7, 1)), 14, 7, r * 0.7, color=LILAC2)
    for k in range(4):
        a = 2 * math.pi * k / 4 + rnd.random()
        b = p + Vector((math.cos(a) * r * 0.4, math.sin(a) * r * 0.4, r * 0.35))
        top = sporangium(m.tex, b, Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 1)), r * 0.9, hx("#F0E6FF"), LILAC1, r=r * 0.05, hr=r * 0.13)
        if k % 2 == 0:
            K.add_ico(m.glow(glow), Matrix.Translation(top), 1, r * 0.1)


def moss_on(m, src, count, seed, pred, rmin, rmax):
    puffs(m, src, count, seed, pred, rmin, rmax, lambda p, k: mix(MOSS1, MOSS2, k), big=rmax * 0.8)


def ribbon(bm, pts, widths, outward, thick, colorfn):
    """A curved strip (a petal / hull plate) through pts, `outward` = its face normal hint."""
    n = len(pts)
    pts = [Vector(p) for p in pts]
    lay = K.col_layer(bm)
    rows = []
    for i in range(n):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        o = Vector(outward(i / (n - 1), pts[i])) if callable(outward) else Vector(outward)
        side = t.cross(o).normalized()
        nrm = side.cross(t).normalized()
        w = widths[i]
        row = []
        for sx, sy in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
            v = bm.verts.new(pts[i] + side * sx * w + nrm * sy * thick / 2)
            v[lay] = (*K.lin(colorfn(i / (n - 1), sx, sy)), 1.0)
            row.append(v)
        rows.append(row)
    for i in range(n - 1):
        for k in range(4):
            a, b = rows[i][k], rows[i][(k + 1) % 4]
            c, d = rows[i + 1][(k + 1) % 4], rows[i + 1][k]
            bm.faces.new((a, b, c, d))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])


def shell_wall(bm, center, rx, ry, a0, a1, seg, height, thick, lean, seed, out_col, in_col, rim_col):
    """Curved cracked shell wall from angle a0 to a1: jagged top, leaning outward."""
    rnd = random.Random(seed)
    lay = K.col_layer(bm)
    c = Vector(center)
    rows = []
    for i in range(seg + 1):
        a = a0 + (a1 - a0) * i / seg
        d = Vector((math.cos(a), math.sin(a), 0))
        h = height(a) * (0.75 + 0.5 * rnd.random()) if 0 < i < seg else height(a) * 0.35
        edge = i in (0, seg)
        base_i = c + Vector((d.x * rx, d.y * ry, 0))
        top_i = base_i + d * lean * h + UP * h
        row = [base_i, top_i, top_i + d * thick, base_i + d * thick * 1.3]
        vs = []
        for j, p in enumerate(row):
            v = bm.verts.new(p)
            if j == 1 or j == 2:
                col = rim_col
            elif j == 0:
                col = in_col
            else:
                col = out_col(a, p)
            v[lay] = (*K.lin(col), 1.0)
            vs.append(v)
        rows.append(vs)
    for i in range(seg):
        for k in range(4):
            a, b = rows[i][k], rows[i][(k + 1) % 4]
            cc, d = rows[i + 1][(k + 1) % 4], rows[i + 1][k]
            bm.faces.new((a, b, cc, d))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])


def pod_cup(m, center, r, h, seed, jag=0.35, teeth=7):
    """Lower half of a cracked spore pod: lilac ribbed outside, mint-cream inside, jagged rim."""
    c = Vector(center)
    cup = K.blob(r=r, sz=h / r, sub=3, amp=0.03, seed=seed)
    kill = [v for v in cup.verts if v.co.z > h * (0.15 + jag * (0.5 + 0.5 * math.sin(math.atan2(v.co.y, v.co.x) * teeth)))]
    bmesh.ops.delete(cup, geom=kill, context="VERTS")
    for v in cup.verts:
        v.co.z = max(v.co.z, -h * 0.95)
    K.paint(cup, lambda co, n: mix(HULL1, HULL2, 0.5 + 0.5 * math.sin(math.atan2(co.y, co.x) * 10)))
    inner = cup.copy()
    for v in inner.verts:
        v.co = Vector((v.co.x * 0.9, v.co.y * 0.9, v.co.z * 0.9 + h * 0.06))
    bmesh.ops.reverse_faces(inner, faces=list(inner.faces))
    K.paint(inner, lambda co, n: HULL_IN)
    for bm in (cup, inner):
        for v in bm.verts:
            v.co = v.co + c + UP * h * 0.95
        K.merge_into(m.tex, bm)
    inner.free()
    cup.free()


# =================================================================== SHOP ===
def hub2_mold_shop():
    """Pod-hull storefront: same 206-wide footprint as hub_mold_shop, decorated side +Y."""
    m = new("hub2_mold_shop", 9101, 206.0)
    m.views = (("front", Vector((-0.2, 1.0, 0.35))), ("back", Vector((0.5, -1.0, 0.4))))
    m.cam_dist = 0.75
    W, Hh = 100.0, 16.0
    gold = hx("#FFC21A")
    # hull wall: ribbed pod plates
    K.add_box(m.tex, Matrix.Translation((0, -1.5, Hh / 2)) @ Matrix.Diagonal((W * 2, 3.0, Hh, 1)), color=HULL1)
    for i in range(21):  # vertical hull ribs between the alcoves
        x = -100 + i * 10
        K.add_tube(m.tex, [Vector((x, 0.0, 0.0)), Vector((x, 0.55, Hh * 0.5)), Vector((x, 0.0, Hh + 0.4))], [0.7, 0.8, 0.7], 8, color=lambda t: mix(HULL_RIB, HULL2, t), point_end=False)
    # rounded hull rim along the top and the cracked crown in the middle
    K.add_cone(m.tex, K.frame(Vector((-W, -1.5, Hh)), Vector((1, 0, 0))), 1.9, 1.9, 2 * W, 16, color=HULL2)
    K.add_box(m.tex, Matrix.Translation((0, -1.5, Hh + 2.6)) @ Matrix.Diagonal((W * 1.2, 2.6, 3.4, 1)), color=HULL1)
    rnd = random.Random(9102)
    for k in range(26):  # jagged shell shards rising from the cracked top
        x = -58 + k * (116 / 25)
        h = 2.5 + 3.5 * abs(math.sin(k * 1.7)) + rnd.random() * 1.5
        K.add_cone(m.tex, K.frame(Vector((x, -1.5 + rnd.uniform(-0.4, 0.4), Hh + 3.6)), Vector((rnd.uniform(-0.3, 0.3), 0, 1)), twist=k), 1.6, 0.15, h, 4, color=lambda t: mix(HULL2, HULL_IN, t), smooth=False)
    for z, w in ((0.6, W * 2), (Hh + 4.3, W * 1.2)):
        K.add_box(m.tex, Matrix.Translation((0, 0.1, z)) @ Matrix.Diagonal((w, 0.4, 0.5, 1)), color=gold)
    # 20 round pod windows (alcoves) behind each stand (x = -95..95), tier gems
    tiers = ("7FFFE0", "4DE6FF", "FF6FE0", "FFE14D")
    for i in range(20):
        x = -95 + i * 10
        K.add_cone(m.tex, K.frame(Vector((x, 0.0, 8.0)), BACK), 3.3, 3.0, 0.4, 32, color=HULL_IN)
        K.add_cone(m.tex, K.frame(Vector((x, 0.2, 8.0)), BACK), 2.7, 2.7, 0.3, 32, color=shade(HULL1, 0.62))
        K.ring_tube(m.glow(tiers[i // 5]), Vector((x, 0.55, 8.0)), BACK, 2.85, 0.14, 32, 5)
        K.add_box(m.tex, Matrix.Translation((x, 0.35, 2.2)) @ Matrix.Diagonal((7.4, 0.5, 0.4, 1)), color=gold)
        xtal(m.glow(tiers[i // 5]), Vector((x, 0.5, 11.6)), UP, 1.6, 0.45)
    # pink / violet petal awning across the front (shop accent family)
    for k in range(52):
        x = -W + (k + 0.5) * (2 * W / 52)
        col = hx("#FF6FD0") if k % 2 == 0 else hx("#A86BFF")
        K.add_box(m.tex, Matrix.Translation((x, 2.2, Hh - 0.4)) @ Matrix.Rotation(-0.45, 4, "X") @ Matrix.Diagonal((2 * W / 52, 4.8, 0.2, 1)), color=col)
        K.add_uvs(m.tex, Matrix.Translation((x, 4.25, Hh - 1.45)) @ Matrix.Diagonal((1.0, 0.35, 0.75, 1)), 12, 6, 1.9, color=col)
    # MOLD SHOP sign on a deep indigo plate
    K.add_box(m.tex, Matrix.Translation((0, 0.3, Hh + 6.8)) @ Matrix.Diagonal((58, 0.6, 5.2, 1)), color=INDIGO)
    K.ring_tube(m.tex, Vector((0, 0.62, Hh + 6.8)), BACK, 1.0, 0.1, 4, 4, color=gold)
    text(m.glow("FF6FE0"), "MOLD SHOP", Vector((0, 0.75, Hh + 6.8)), 1.0, 0.4, facing=BACK)
    for s in (-1, 1):
        K.add_ico(m.glow("FFE14D"), Matrix.Translation((s * 31, 0.9, Hh + 6.8)), 2, 1.3)
    # purple mold mascots on the roof corners
    for s in (-1, 1):
        c = Vector((s * 88, -1.5, Hh + 4.0))
        b = K.blob(r=4.0, sz=0.85, sub=3, amp=0.08, seed=9103 + s)
        for v in b.verts:
            v.co += c
        K.paint(b, lambda co, n: mix(hx("#8A4FE8"), hx("#C79BFF"), sstep(-0.3, 0.5, fbm(co * 0.5, 3, 2))))
        K.merge_into(m.tex, b)
        b.free()
        for e in (-1, 1):
            K.add_uvs(m.tex, Matrix.Translation(c + Vector((e * 1.4, 3.3, 0.8))), 14, 8, 1.1, color=K.WHITE)
            K.add_uvs(m.tex, Matrix.Translation(c + Vector((e * 1.4, 4.2, 0.8))), 12, 6, 0.6, color=K.INK)
        for k in range(8):
            a = 2 * math.pi * k / 8
            top = c + Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, 3.0 + 1.5 * (k % 2)))
            K.add_tube(m.tex, [c + Vector((math.cos(a) * 2, math.sin(a) * 2, 2.5)), top], [0.25, 0.18], 6, color=lambda t: hx("#F0E6FF"), point_end=False)
            K.add_ico(m.glow("E0B8FF" if k % 2 else ROOT_GLOW), Matrix.Translation(top), 1, 0.6)
    # crystal pillars with mint spore lamps between every 5 stands
    for k in range(5):
        x = -100 + k * 50
        K.add_box(m.tex, Matrix.Translation((x, 0.6, Hh / 2)) @ Matrix.Diagonal((2.4, 1.8, Hh, 1)), color=XTAL)
        xtal(m.tex, Vector((x, 0.6, Hh)), UP, 3.2, 1.2)
        K.add_ico(m.glow(ROOT_GLOW), Matrix.Translation((x, 1.9, Hh * 0.7)), 2, 0.9)
        K.add_uvs(m.glass("C8FFF0", 0.4), Matrix.Translation((x, 1.9, Hh * 0.7)), 16, 8, 1.3)
    # overgrowth: teal moss along the rim, lilac mold colonies, crystal clusters at the ends
    rnd = random.Random(9104)
    for k in range(90):
        x = rnd.uniform(-W, W)
        if abs(x) < 30 and rnd.random() < 0.7:
            continue
        K.add_ico(m.tex, Matrix.Translation((x, rnd.uniform(-2.6, 0.2), Hh + 1.6 + rnd.random() * 0.4)), 1, rnd.uniform(0.6, 1.3), color=mix(MOSS1, MOSS2, rnd.random()))
    for k in range(10):
        x = -92 + k * 20.4
        colony(m, Vector((x, -0.6, Hh + 2.0)), 1.6, 9105 + k)
    for s in (-1, 1):
        cluster(m.tex, Vector((s * 101.5, -1.5, 0.0)), 7.0, 9120 + s, n=6)
    # roof-line string lights in the shop palette
    lights = ("FF6FE0", "A86BFF", "7FFFE0", "FFE14D")
    for k in range(70):
        x = -W + k * (2 * W / 69)
        K.add_ico(m.glow(lights[k % 4]), Matrix.Translation((x, 0.6, Hh + 0.2 - 0.4 * abs(math.sin(k * 0.45)))), 1, 0.35)
    return m


# =============================================================== EGG AREA ===
def hub2_egg_area():
    """Nest in the cracked spore pod's shell: teal moss plaza ringed by the pod shell."""
    m = new("hub2_egg_area", 9201, 46.0)
    m.views = (("front", Vector((0.25, -1.0, 0.7))), ("back", Vector((-0.4, 1.0, 0.6))))
    m.cam_dist = 1.5
    pl = K.blob(r=1.0, sx=21.0, sy=19.0, sz=0.3, sub=4, amp=0.0, seed=9202, seat=-0.05, seat_soft=0.0)
    K.paint(pl, lambda co, n: mix(mix(MOSS1, MOSS2, sstep(-0.3, 0.5, fbm(co * 0.25, 3, 2))), LILAC2, 0.55 * sstep(0.25, 0.45, fbm(co * 0.12, 2, 7))))
    K.merge_into(m.tex, pl)
    pl.free()
    # the cracked pod shell around the plaza, open toward the front (-Y)
    gap = 0.62
    a0, a1 = -math.pi / 2 + gap, 1.5 * math.pi - gap
    rib = lambda a, p: mix(HULL1, HULL2, 0.5 + 0.5 * math.sin(a * 22))
    shell_wall(m.tex, (0, 0, 0.0), 21.3, 19.3, a0, a1, 64, lambda a: 3.2 + 3.0 * (0.5 + 0.5 * math.sin(a * 2 + 1.0)), 0.7, 0.18, 9203, rib, hx("#BFF5E0"), hx("#D9C2FF"))
    # glowing cracks running down the outside of the shell
    rnd = random.Random(9204)
    for k in range(9):
        a = a0 + (a1 - a0) * (k + 0.5) / 9
        d = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((d.x * 22.2, d.y * 20.2, 0.3))
        pts = [base + d * 0.25 * j + UP * j * 0.9 + Vector((-d.y, d.x, 0)) * (0.35 if j % 2 else -0.35) for j in range(5)]
        K.add_tube(m.glow("FFE14D"), pts, [0.08] * 5, 4, point_end=True)
    # mint-cream lining fibres inside the rim (the nest) with yellow spore lights
    for k in range(200):
        a = rnd.uniform(a0, a1)
        rr = rnd.uniform(0.9, 0.98)
        p = Vector((math.cos(a) * 21.0 * rr, math.sin(a) * 19.0 * rr, 0.3 + rnd.random() * 0.6))
        d = Vector((math.cos(a + rnd.uniform(1.2, 1.9)), math.sin(a + rnd.uniform(1.2, 1.9)), rnd.uniform(-0.1, 0.3)))
        K.add_cone(m.tex, K.frame(p, d), 0.13, 0.08, rnd.uniform(1.8, 3.0), 4, color=mix(MOSS2, hx("#E6FFF4"), rnd.random()))
    # broken shell shards lying around, and the shell cap tilted at the back
    for k in range(14):
        a = rnd.uniform(0, 2 * math.pi)
        p = Vector((math.cos(a) * rnd.uniform(7, 17), math.sin(a) * rnd.uniform(6, 15), 0.35))
        if p.y < -6 and abs(p.x) < 5:
            continue
        K.add_uvs(m.tex, K.frame(p, Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1)), scale=(1.0, 0.7, 0.25)), 8, 4, 1.0, color=HULL2 if k % 2 else HULL_IN)
    # sunny yellow spore lamps and lavender crystal clusters around the rim
    for k in range(12):
        a = a0 + (a1 - a0) * k / 11
        p = Vector((math.cos(a) * 17.8, math.sin(a) * 15.8, 0.3))
        if k % 2:
            h = 1.6 + (k % 3) * 0.6
            K.add_tube(m.tex, [p, p + UP * h], [0.25, 0.2], 8, color=lambda t: hx("#F2FFF8"), point_end=False)
            K.add_uvs(m.glow(("FFE14D", "FFD23F", "FFF07A")[k % 3]), Matrix.Translation(p + UP * h) @ Matrix.Diagonal((1, 1, 0.5, 1)), 14, 8, 1.0)
        else:
            cluster(m.tex, p, 3.0, 9205 + k, n=5)
    for k, (x, y) in enumerate(((-11, 9), (12, 10), (-15, -4), (15, -5))):
        colony(m, Vector((x, y, 0.35)), 1.4, 9220 + k, glow="FFE14D")
    # glowing spore-root paths from the opening into the nest
    for s in (-1, 0, 1):
        pts = [Vector((s * 1.5 + 0.6 * math.sin(j * 1.3), -18 + j * 3.2, 0.32)) for j in range(6)]
        pts = [Vector((p.x + s * 0.9 * j, p.y, p.z)) for j, p in enumerate(pts)]
        K.add_tube(m.glow(ROOT_GLOW), pts, [0.12] * 6, 5, point_end=True)
    # glowing path stones toward the front edge (same as World 1)
    for k in range(6):
        K.add_cone(m.tex, Matrix.Translation((math.sin(k) * 1.5, -19 + k * 2.5 - 6, 0.25)), 1.1, 1.0, 0.15, 10, color=XTAL)
        K.ring_tube(m.glow("FFE14D"), Vector((math.sin(k) * 1.5, -19 + k * 2.5 - 6, 0.42)), UP, 1.0, 0.06, 16, 4)
    motes(m, "FFF3B0", 30, (0, 0, 2.0), 16.0, 9230, 0.15, 0.3)
    return m


# =========================================================== FUSE STATION ===
def hub2_fuse_station():
    m = new("hub2_fuse_station", 9301, 14.0)
    gold = hx("#FFC21A")
    # crystal hex platform
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0)), 6.5, 6.2, 0.5, 6, color=lambda t: mix(hx("#7563D8"), XTAL, t), smooth=False)
    K.ring_tube(m.glow("FFD23F"), Vector((0, 0, 0.52)), UP, 6.0, 0.08, 6, 5)
    moss_on(m, m.tex, 40, 9302, lambda p, n: n.z > 0.5 and Vector((p.x, p.y, 0)).length > 5.2, 0.15, 0.35)
    # central fusion chamber: a cracked spore pod cup under a gold-tint glass dome
    pod_cup(m, (0, 0, 0.5), 3.0, 2.2, 9303, jag=0.25, teeth=8)
    K.ring_tube(m.tex, Vector((0, 0, 2.7)), UP, 2.95, 0.2, 32, 6, color=gold)
    K.add_uvs(m.glass("FFE9A0", 0.35), Matrix.Translation((0, 0, 2.7)) @ Matrix.Diagonal((1, 1, 1.1, 1)), 32, 16, 2.8)
    for arm in range(6):
        pts = [Vector((math.cos(arm + t * 5) * 2.2 * (1 - t * 0.7), math.sin(arm + t * 5) * 2.2 * (1 - t * 0.7), 2.9 + t * 2.4)) for t in [i / 15 for i in range(16)]]
        K.add_tube(m.glow("FFD23F" if arm % 2 else RAINBOW[arm % 7]), pts, [0.12] * 16, 5)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation((0, 0, 3.3)), 2, 0.8)
    K.add_ico(m.glow("FFE14D"), Matrix.Translation((0, 0, 3.3)), 2, 1.1)
    # 5 seed pods (5 identical spores -> 1), piped in by teal spore roots
    for k in range(5):
        a = 2 * math.pi * k / 5 + math.pi / 2 + math.pi
        p = Vector((math.cos(a) * 5.0, math.sin(a) * 5.0, 0.5))
        pod_cup(m, p, 0.95, 1.1, 9310 + k, jag=0.3, teeth=5)
        K.add_uvs(m.glass("E6FFF6", 0.35), Matrix.Translation(p + UP * 2.2), 16, 8, 0.9)
        K.add_ico(m.glow(ROOT_GLOW), Matrix.Translation(p + UP * 2.2), 2, 0.45)
        K.ring_tube(m.glow(ROOT_GLOW), p + UP * 1.2, UP, 0.95, 0.06, 20, 4)
        path = [p + UP * 1.0, p * 0.7 + UP * 3.2, Vector((math.cos(a) * 2.6, math.sin(a) * 2.6, 3.4))]
        K.add_tube(m.tex, path, [0.28, 0.25, 0.22], 10, color=lambda t: mix(MOSS1, MOSS2, t), point_end=False)
        K.add_tube(m.glow("B6FFE8"), [q + Vector((0, 0, 0.18)) for q in path], [0.08] * 3, 5, point_end=False)
    # output: gold orb and rainbow ring floating above, halo rings (fuse accent family)
    out = Vector((0, 0, 7.6))
    K.add_ico(m.tex, Matrix.Translation(out + Vector((-1.2, 0, 0))), 2, 0.75, color=gold)
    K.add_ico(m.glow("FFF1A8"), Matrix.Translation(out + Vector((-1.2, -0.5, 0.3))), 1, 0.2)
    for b, hexc in enumerate(RAINBOW):
        K.ring_tube(m.glow(hexc), out + Vector((1.2, 0, 0)), FWD, 0.75 - b * 0.09, 0.05, 24, 4)
    K.ring_tube(m.glow("FFE36B"), out + UP * 0.2, UP, 2.6, 0.1, 48, 5)
    K.ring_tube(m.glow("FF4DD2"), out, Vector((0.2, 0.1, 1)), 3.2, 0.06, 48, 5)
    # "5 > 1" plinth on the front
    K.add_box(m.tex, Matrix.Translation((0, -5.3, 1.4)) @ Matrix.Diagonal((5.0, 0.6, 1.8, 1)), color=INDIGO)
    for k in range(5):
        K.add_ico(m.glow(ROOT_GLOW), Matrix.Translation((-2.0 + k * 0.4, -5.65, 1.4)), 1, 0.16)
    K.add_cone(m.glow("FFD23F"), K.frame(Vector((0.1, -5.65, 1.4)), Vector((1, 0, 0))), 0.4, 0.0, 0.7, 3)
    K.add_ico(m.glow("FFD23F"), Matrix.Translation((1.6, -5.65, 1.4)), 2, 0.45)
    # lavender crystal clusters on the back corners
    for k, a in enumerate((math.pi * 0.25, math.pi * 0.75)):
        cluster(m.tex, Vector((math.cos(a) * 4.9, math.sin(a) * 4.9, 0.45)), 2.2, 9320 + k, n=4)
    for d in fib_dirs(14, 9321, 0.2):
        p = out + d * 4.0
        if p.z > 1:
            K.star_shape(m.glow("FFFFFF"), p, d, 0.35)
    motes(m, "FFE9A0", 24, (0, 0, 4.0), 6.0, 9322, 0.1, 0.2)
    return m


# ======================================================== REBIRTH STATION ===
def hub2_rebirth_station():
    m = new("hub2_rebirth_station", 9401, 15.0)
    gold = hx("#FFC21A")
    s1, s2 = hx("#4A3AA8"), hx("#9C88F0")
    for k, (r, h) in enumerate(((6.5, 0.4), (5.4, 0.4), (4.3, 0.4))):
        K.add_cone(m.tex, Matrix.Translation((0, 0, k * 0.4)), r, r * 0.98, h, 48, color=lambda t: mix(s1, s2, t))
        K.ring_tube(m.glow(("C04DFF", "FF4DD2", "FFE14D")[k]), Vector((0, 0, k * 0.4 + 0.41)), UP, r * 0.97, 0.06, 64, 4)
    moss_on(m, m.tex, 40, 9402, lambda p, n: n.z > 0.5 and Vector((p.x, p.y, 0)).length > 5.6, 0.15, 0.32)
    for k in range(16):
        a = 2 * math.pi * k / 16
        K.add_box(m.glow("FF9CF0"), Matrix.Translation((math.cos(a) * 3.4, math.sin(a) * 3.4, 1.22)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.15, 0.6 if k % 2 else 0.3, 0.03, 1)))
    # the gold rebirth ring with energy
    c = Vector((0, 0.5, 6.6))
    K.ring_tube(m.tex, c, FWD, 4.8, 0.45, 64, 10, color=gold)
    K.ring_tube(m.glow("FF4DD2"), c + FWD * 0.3, FWD, 4.3, 0.12, 64, 5)
    K.ring_tube(m.glow("C04DFF"), c + FWD * 0.3, FWD, 5.3, 0.1, 64, 5)
    K.add_uvs(m.glass("E6B8FF", 0.4), Matrix.Translation(c) @ Matrix.Diagonal((4.3, 0.08, 4.3, 1)), 32, 16, 1.0)
    for arm in range(7):
        pts = []
        for i in range(24):
            t = i / 23
            a = arm * 2 * math.pi / 7 - t * 4.0
            pts.append(c + Vector((math.cos(a) * 4.1 * (1 - t), -0.15, math.sin(a) * 4.1 * (1 - t))))
        K.add_tube(m.glow(RAINBOW[arm]), pts, [0.15 * (1 - 0.7 * i / 23) for i in range(24)], 5)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation(c + FWD * 0.3), 2, 0.9)
    # ring supports: lavender crystal spires with mint caps, clusters at their feet
    for s in (-1, 1):
        b = Vector((s * 4.6, 0.5, 1.2))
        K.add_tube(m.tex, [b, b + Vector((s * 0.4, 0, 1.6)), c + Vector((s * 4.9, 0, -2.0))], [0.6, 0.5, 0.42], 6, color=lambda t: mix(s2, XTAL, t), point_end=False, smooth=False)
        xtal(m.tex, c + Vector((s * 5.1, 0, -0.6)), Vector((s * 0.35, 0, 1)), 3.6, 0.42)
        cluster(m.tex, b + Vector((s * 0.6, -0.6, -0.4)), 1.8, 9403 + s, n=4)
    # rising chevrons + light spiral
    for k in range(4):
        z = 2.0 + k * 2.2
        for s in (-1, 1):
            K.add_box(m.glow("FFE14D"), Matrix.Translation((s * 0.55, -0.6, z)) @ Matrix.Rotation(s * -0.8, 4, "Y") @ Matrix.Diagonal((1.4, 0.15, 0.3, 1)))
    sp = [Vector((math.cos(t * 8) * 1.4, math.sin(t * 8) * 1.4, 1.3 + t * 11)) for t in [i / 40 for i in range(41)]]
    K.add_tube(m.glow("FF9CF0"), sp, [0.08] * 41, 5)
    crown(m, c + UP * 5.0, 0.9, 1.1, spikes=8)
    # spore-pod petal fins (lilac and mint glass) fanning out of the ring
    for s in (-1, 1):
        for k in range(5):
            a = 0.3 + k * 0.22
            base = c + Vector((s * 4.9, 0.3, 0.5 + k * 0.6))
            d = Vector((s * math.cos(a), 0.2, math.sin(a)))
            K.add_uvs(m.glass(("C9A8FF", "9FF5D0", "E6B8FF")[k % 3], 0.55), K.frame(base + d * (1.5 - k * 0.15), d, scale=(0.5, 0.14, 1.6 - k * 0.15)), 12, 6, 1.0)
    for d in fib_dirs(18, 9404, 0.2):
        p = c + d * 6.5
        if p.z > 1:
            K.star_shape(m.glow("FFFFFF" if p.x > 0 else "FFE36B"), p, d, 0.4)
    motes(m, "F0C8FF", 30, c, 6.0, 9405, 0.1, 0.22)
    return m


# ======================================================= TELEPORT STATION ===
def hub2_teleport_station():
    """Pod beacon tower: three cracked pod-shell petals hold a beacon pod over the warp pad."""
    m = new("hub2_teleport_station", 9501, 16.0)
    stone1, stone2, stone3 = hx("#1B1A44"), hx("#2C3A8C"), hx("#3E5BC7")
    gold, gold2 = hx("#FFC21A"), hx("#FFE38A")
    # hex launch dais (same footprint as hub_teleport_station)
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0)) @ HEX, 7.0, 6.8, 0.7, 6, color=lambda t: mix(stone1, stone2, t), smooth=False)
    K.ring_tube(m.tex, Vector((0, 0, 0.72)), UP, 6.75, 0.12, 6, 5, color=gold)
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.7)) @ HEX, 5.6, 5.4, 0.6, 6, color=lambda t: mix(stone2, stone3, t), smooth=False)
    K.ring_tube(m.tex, Vector((0, 0, 1.32)), UP, 5.35, 0.12, 6, 5, color=gold)
    K.ring_tube(m.glow("36D6FF"), Vector((0, 0, 0.74)), UP, 6.95, 0.06, 6, 4)
    top = 1.32
    K.flat_ring(m.glow("8FF3FF"), Vector((0, 0, top + 0.02)), UP, 3.6, 4.1, 64, 0.04)
    K.flat_ring(m.glow("FF4DD2"), Vector((0, 0, top + 0.02)), UP, 2.2, 2.4, 64, 0.04)
    for k in range(18):
        a = 2 * math.pi * k / 18
        K.add_box(m.glow("8FF3FF"), Matrix.Translation((math.cos(a) * 3.0, math.sin(a) * 3.0, top + 0.03)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.16, 0.7 if k % 3 == 0 else 0.35, 0.04, 1)))
    K.add_cone(m.glass("8FEFFF", 0.45), Matrix.Translation((0, 0, top)), 2.1, 2.1, 0.06, 48)
    moss_on(m, m.tex, 36, 9502, lambda p, n: n.z > 0.5 and p.z < 0.8 and Vector((p.x, p.y, 0)).length > 6.0, 0.14, 0.3)
    # three pod-shell petals curving up and in (lilac outside, mint-cream inside), gold collars
    for k in range(3):
        a = math.pi / 2 + math.pi + k * 2 * math.pi / 3 + math.pi / 3
        d = Vector((math.cos(a), math.sin(a), 0))
        spine = [d * 4.6 + UP * top, d * 5.0 + UP * 3.6, d * 4.3 + UP * 7.0, d * 2.9 + UP * 10.0, d * 1.6 + UP * 11.6]
        ribbon(m.tex, spine, [0.95, 1.25, 1.2, 0.9, 0.35], d, 0.45,
               lambda t, sx, sy: (HULL_IN if sy < 0 else mix(HULL1, HULL2, 0.5 + 0.5 * math.sin(t * 18))) if abs(sx) else HULL1)
        for i, r in ((1, 0.7), (2, 0.65)):
            K.ring_tube(m.tex, spine[i] + d * 0.05, (spine[i + 1] - spine[i - 1]).normalized(), r, 0.12, 16, 4, color=gold2)
        K.add_tube(m.glow("36D6FF"), [p - d * 0.3 for p in spine[1:4]], [0.08] * 3, 5, point_end=False)
        xtal(m.tex, d * 5.3 + UP * top, (d * 0.4 + UP).normalized(), 2.2, 0.38)
        # teal spore roots spreading from each petal foot over the dais
        for j in (-1, 1):
            side = Vector((-d.y, d.x, 0)) * j
            K.add_tube(m.tex, [d * 4.6 + UP * (top + 0.1), d * 4.0 + side * 1.2 + UP * (top + 0.08), d * 3.2 + side * 2.0 + UP * (top + 0.05)], [0.22, 0.15, 0.08], 6, color=lambda t: mix(MOSS1, MOSS2, t))
    # glass warp beam with a light spiral (same colours as World 1: they spin)
    K.add_cone(m.glass("9FF4FF", 0.35), Matrix.Translation((0, 0, top)), 1.5, 1.2, 9.0, 32)
    spiral = [Vector((math.cos(t * 14) * 1.05 * (1 - t * 0.25), math.sin(t * 14) * 1.05 * (1 - t * 0.25), top + 0.2 + t * 8.6)) for t in [i / 60 for i in range(61)]]
    K.add_tube(m.glow("E8FDFF"), spiral, [0.09] * 61, 5)
    K.add_cone(m.glow("DFFBFF"), Matrix.Translation((0, 0, top)), 0.35, 0.1, 8.8, 12)
    for i, (z, r) in enumerate(((3.6, 3.6), (5.9, 3.1), (8.1, 2.4))):
        c = Vector((0, 0, top + z))
        K.ring_tube(m.glow(RING_COLORS[i]), c, UP, r, 0.16, 64, 6)
        for k in range(6):
            a = 2 * math.pi * k / 6 + i * 0.4
            K.add_box(m.glow(RING_COLORS[i]), Matrix.Translation(c + Vector((math.cos(a) * r, math.sin(a) * r, 0))) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.5, 0.22, 0.5, 1)))
    # the beacon pod on top, cracked open around a glowing core, with antenna whiskers
    orb = Vector((0, 0, top + 11.4))
    pod_cup(m, orb - UP * 1.2, 1.7, 1.35, 9503, jag=0.3, teeth=6)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation(orb + UP * 0.2), 2, 0.85)
    K.add_ico(m.glass("C9F7FF", 0.5), Matrix.Translation(orb + UP * 0.2), 2, 1.3)
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.5
        tip = orb + Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, 1.6))
        K.add_tube(m.tex, [orb + Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, 0.2)), tip], [0.08, 0.05], 6, color=lambda t: gold2, point_end=False)
        K.add_ico(m.glow("FFD23F" if k % 2 else "FF4DD2"), Matrix.Translation(tip), 1, 0.2)
    # TELEPORT on the front step and chevrons into the pad
    front = -6.9 * math.cos(math.pi / 6)
    K.add_box(m.tex, Matrix.Translation((0, front - 0.02, 0.36)) @ Matrix.Diagonal((6.2, 0.12, 0.62, 1)), color=hx("#0F0E2A"))
    text(m.glow("FFD23F"), "TELEPORT", Vector((0, front - 0.1, 0.36)), 0.105, 0.08)
    for k in range(3):
        y = -9.0 + k * 0.95
        for s in (-1, 1):
            K.add_box(m.glow("8FF3FF"), Matrix.Translation((s * 0.45, y, 0.06)) @ Matrix.Rotation(s * 0.75, 4, "Z") @ Matrix.Diagonal((0.18, 1.2, 0.06, 1)))
    for d in fib_dirs(18, 9504, 0.2):
        p = Vector((d.x * 6.0, d.y * 6.0, 6.0 + d.z * 5.0))
        if p.z > 2:
            K.star_shape(m.glow("FFFFFF"), p, (p - Vector((0, 0, 6))).normalized(), 0.35)
    motes(m, "BFF6FF", 30, (0, 0, 6.0), 6.5, 9505, 0.1, 0.2, floor=2.0)
    return m


# =========================================================== WORLD PORTAL ===
def hub_world_portal():
    """Walk-in arch between the worlds. Left half (x<0) World 1, right half Planet Sterilia."""
    import portals as P  # 7-segment digits
    m = new("hub_world_portal", 9601, 16.0)
    m.views = (("front", Vector((0.32, -1.0, 0.3))), ("back", Vector((-0.75, 1.0, 0.45))))
    m.cam_dist = 2.3
    WI, HC, FR = 4.6, 8.2, 1.0
    amber1, amber2 = hx("#E39A3A"), hx("#FFCB6A")
    w1fuzz1, w1fuzz2 = hx("#3FAE5A"), hx("#B6FF8F")

    def side_col(co, w1, w2):
        k = sstep(-0.6, 0.6, co.x)
        return mix(w1, w2, k)

    # wide steps, split amber / lavender
    for k, (w, d, h) in enumerate(((13.0, 4.0, 0.35), (12.0, 3.2, 0.35))):
        K.add_box(m.tex, Matrix.Translation((0, -0.3 * k, 0.175 + 0.35 * k)) @ Matrix.Diagonal((w, d, h, 1)))
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:
        v[lay] = (*K.lin(side_col(v.co, hx("#C98A3A"), hx("#8F7FE0"))), 1.0)
    K.add_box(m.glow("7FFFE0"), Matrix.Translation((0, -2.01, 0.2)) @ Matrix.Diagonal((12.8, 0.02, 0.07, 1)))
    # the arch
    n = 44
    pts = [Vector((-WI, 0, 0.7)), Vector((-WI, 0, HC * 0.5))]
    for k in range(n + 1):
        a = math.pi - math.pi * k / n
        pts.append(Vector((math.cos(a) * WI, 0, HC + math.sin(a) * WI * 1.05)))
    pts += [Vector((WI, 0, HC * 0.5)), Vector((WI, 0, 0.7))]
    n0 = len(m.tex.verts)
    K.add_tube(m.tex, pts, [FR] * len(pts), 14, cap_start=True, point_end=False)
    m.tex.verts.ensure_lookup_table()
    for i in range(n0, len(m.tex.verts)):
        v = m.tex.verts[i]
        co = v.co
        w1 = mix(amber1, amber2, sstep(-0.3, 0.5, fbm(co * 0.9, 3, 5)))
        w2 = mix(XTAL, hx("#DCD2FF"), 0.5 + 0.5 * math.sin(co.z * 2.4 + co.x))
        v[lay] = (*K.lin(side_col(co, w1, w2)), 1.0)
    top = HC + WI * 1.05
    # neon trims on both faces, amber-green left and mint-lilac right
    inner = []
    for k in range(n + 1):
        a = math.pi - math.pi * k / n
        inner.append(Vector((math.cos(a) * (WI - FR * 0.9), 0, HC + math.sin(a) * (WI - FR * 0.9) * 1.05)))
    left = [Vector((-(WI - FR * 0.9), 0, 0.75))] + [p for p in inner if p.x <= 0]
    right = [p for p in inner if p.x >= 0] + [Vector(((WI - FR * 0.9), 0, 0.75))]
    for y in (-FR * 0.9, FR * 0.9):
        K.add_tube(m.glow("B6FF8F"), [p + Vector((0, y, 0)) for p in left], [0.08] * len(left), 5, cap_start=False, point_end=False)
        K.add_tube(m.glow("D2B8FF"), [p + Vector((0, y, 0)) for p in right], [0.08] * len(right), 5, cap_start=False, point_end=False)
    # vortex: teal-lilac glass, spiral arms and rings on BOTH faces
    cz = (0.7 + top) / 2
    sz = (top - 0.7) / 2
    K.add_uvs(m.glass("3FE6D2", 0.55), Matrix.Translation((0, 0, cz)) @ Matrix.Diagonal((WI * 0.98, 0.06, sz * 0.98, 1)), 36, 18, 1.0)
    K.add_uvs(m.glass("C9A8FF", 0.4), Matrix.Translation((0, 0, cz)) @ Matrix.Diagonal((WI * 0.7, 0.1, sz * 0.7, 1)), 32, 16, 1.0)
    for face in (-1, 1):
        for arm in range(5):
            spts = []
            for i in range(32):
                t = i / 31
                a = face * (arm * 2 * math.pi / 5 + t * 4.2)
                spts.append(Vector((math.cos(a) * WI * 0.92 * (1 - t), face * (0.14 + 0.05 * t), cz + math.sin(a) * sz * 0.92 * (1 - t))))
            K.add_tube(m.glow("5FFFE6" if arm % 2 else "C9A0FF"), spts, [0.12 * (1 - 0.7 * i / 31) for i in range(32)], 5, point_end=True)
        for k, s in enumerate((0.85, 0.6, 0.35)):
            rpts = [Vector((math.cos(2 * math.pi * i / 48) * WI * s, face * 0.08, cz + math.sin(2 * math.pi * i / 48) * sz * s)) for i in range(49)]
            K.add_tube(m.glow("A8FFF0" if k % 2 else "F2E6FF"), rpts, [0.035] * 49, 4, cap_start=False, point_end=False)
    K.add_uvs(m.glow("FFFFFF"), Matrix.Translation((0, 0, cz)) @ Matrix.Diagonal((0.7, 0.3, 0.7, 1)), 16, 8, 1.0)
    # keystone: World 1 "1" in green, World 2 "2" in lilac, a diamond between
    # (proud of the frame: the voxel pass thickens the arch and would swallow a flush plaque)
    kc = Vector((0, -FR * 0.6, top + 0.1))
    K.add_box(m.tex, Matrix.Translation(kc + Vector((0, -0.45, 0))) @ Matrix.Diagonal((3.0, 1.5, 1.6, 1)), color=hx("#FFE38A"))
    kc = kc + Vector((0, -1.0, 0))
    K.add_box(m.tex, Matrix.Translation(kc + Vector((0, -0.25, 0))) @ Matrix.Diagonal((2.7, 0.2, 1.3, 1)), color=INDIGO)
    P.digit(m.glow("B6FF8F"), "1", kc + Vector((-0.8, -0.4, 0)), 0.9, 0.15)
    P.digit(m.glow("D2B8FF"), "2", kc + Vector((0.8, -0.4, 0)), 0.9, 0.15)
    K.add_box(m.glow("7FFFE0"), Matrix.Translation(kc + Vector((0, -0.4, 0))) @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((0.3, 0.12, 0.3, 1)))
    # World 1 side: green mold fuzz, sporangia, a bread-crust chunk and glowing mushrooms
    clear = lambda p: not (abs(p.x) < 2.0 and p.z > top - 1.2)
    puffs(m, m.tex, 120, 9602, lambda p, n: clear(p) and p.x < -1.0 and p.z > 1.0 and n.z > -0.2, 0.12, 0.32, lambda p, k: mix(w1fuzz1, w1fuzz2, k), big=0.25)
    for p, nn in K.surface_points(m.tex, 10, 9603, lambda p, n: clear(p) and p.x < -1.5 and n.z > 0.5 and p.z > 4.0):
        sporangium(m.tex, p, nn, 1.1, hx("#E0F5C8"), hx("#8FE08A"), r=0.06, hr=0.2)
    crust = Vector((-WI - 0.85, -1.0, 0.7))
    K.add_box(m.tex, Matrix.Translation(crust + UP * 0.55) @ Matrix.Rotation(0.25, 4, "Z") @ Matrix.Diagonal((1.6, 1.2, 1.1, 1)), color=hx("#F2C47A"))
    K.add_box(m.tex, Matrix.Translation(crust + UP * 1.12) @ Matrix.Rotation(0.25, 4, "Z") @ Matrix.Diagonal((1.75, 1.35, 0.15, 1)), color=hx("#C9782C"))
    for k, (dx, dy, h) in enumerate(((0.3, -0.9, 1.4), (-0.6, -0.5, 1.0), (0.9, 0.2, 2.0))):
        b = crust + Vector((dx, dy, 0))
        K.add_tube(m.tex, [b, b + UP * h], [0.14, 0.12], 8, color=lambda t: hx("#F2E8CC"), point_end=False)
        K.add_uvs(m.glow(("4DF2FF", "7CFFB2", "B6FF8F")[k]), Matrix.Translation(b + UP * h) @ Matrix.Diagonal((1, 1, 0.5, 1)), 14, 8, 0.4)
    # Sterilia side: lavender crystals with mint caps, teal moss, lilac mold, a ringed planet
    on_w2 = lambda p, n: clear(p) and p.x > 1.0 and p.z > 1.0 and n.z > -0.2 and p.x < WI + FR + 0.2
    puffs(m, m.tex, 70, 9604, on_w2, 0.12, 0.3, lambda p, k: mix(LILAC1, LILAC2, k), big=0.24)
    moss_on(m, m.tex, 30, 9610, on_w2, 0.1, 0.22)
    for k, (p, nn) in enumerate(K.surface_points(m.tex, 22, 9605, lambda p, n: clear(p) and p.x > 1.8 and p.z > 1.5 and n.y > -0.9 and n.x > -0.2)):
        xtal(m.tex, p - nn * 0.1, nn + UP * 0.4, 0.8 + 0.4 * (k % 3), 0.18)
    cluster(m.tex, Vector((WI + 1.0, -0.9, 0.7)), 2.6, 9606, n=6)
    colony(m, Vector((WI + 0.7, -1.6, 0.75)), 0.7, 9607)
    planet = Vector((WI + 0.5, 0.2, top + 0.4))
    K.add_ico(m.tex, Matrix.Translation(planet), 3, 0.75, color=hx("#C9A8FF"))
    K.flat_ring(m.glow("7FFFE0"), planet, Vector((0.3, -0.4, 1)), 0.95, 1.15, 48, 0.04)
    mush = Vector((-WI - 0.5, 0.2, top + 0.2))
    K.add_tube(m.tex, [mush - UP * 0.6, mush + UP * 0.2], [0.14, 0.12], 8, color=lambda t: hx("#F2E8CC"), point_end=False)
    K.add_uvs(m.tex, Matrix.Translation(mush + UP * 0.3) @ Matrix.Diagonal((1, 1, 0.55, 1)), 16, 8, 0.75, color=hx("#E8433A"))
    for k in range(5):
        a = 2 * math.pi * k / 5
        K.add_ico(m.tex, Matrix.Translation(mush + Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, 0.6))), 1, 0.11, color=K.WHITE)
    # motes: green on the World 1 side, lilac on the Sterilia side
    rnd = random.Random(9608)
    for d in fib_dirs(44, 9609, 0.25):
        p = Vector((d.x * 6.2, d.y * 1.6 - 0.4, cz + d.z * 7.0))
        if p.z < 1.2 or abs(p.x) < 1.0:
            continue
        K.add_ico(m.glow("C8FFB0" if p.x < 0 else "E6D6FF"), Matrix.Translation(p), 1, 0.07 + 0.07 * rnd.random())
    return m


ASSETS = [
    ("hub2_mold_shop", hub2_mold_shop),
    ("hub2_egg_area", hub2_egg_area),
    ("hub2_fuse_station", hub2_fuse_station),
    ("hub2_rebirth_station", hub2_rebirth_station),
    ("hub2_teleport_station", hub2_teleport_station),
    ("hub_world_portal", hub_world_portal),
]
