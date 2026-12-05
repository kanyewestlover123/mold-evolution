# portals_w2.py - the 20 World 2 (Planet Sterilia) zone portals, zones 21-40.
#
# Same contract and footprint as World 1 (portals.py): at most 9.4 wide, 10-12.4 tall,
# stone steps with a glow strip, a themed arch, a glass vortex in the zone colour with
# 5 spiral glow arms, and the zone number in 7-segment glow digits on the keystone.
# Face = -Y = LookVector. Pivot at the centre. The base portal and the helpers come from
# portals.py (not edited); this module names the World 2 IDs explicitly, because
# portals.py builds its ID list from the manifest, which now has 40 portal rows.
#
#   blender -b -t 2 --python assets/_kit/assetbuild.py -- --designs assets/zone_portal/_build \
#       --module portals_w2 --out <dir> --tex 1024 --budget 14000
#
# Zone colours come from Roblox/Design/Mold Evolution World 2 theme.md. Steps and stone are
# Sterilia lavender crystal / pastel stone (no brown or grey), shaded by hue shifts.

import math
import os
import random
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import portals as P  # noqa: E402  (World 1 portal base + helpers)
from portals import K, hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from portals import fib_dirs, puffs, orbit_points, drip, crown, branch, float_spores, sporangium  # noqa: E402
from portals import UP, FWD, W_IN, H_COL, portal, deco, arch_path  # noqa: E402

ZONE_HEX = {
    21: "45C2F7", 22: "5B45F7", 23: "ED45F7", 24: "F7456F", 25: "F7AE45",
    26: "AEF745", 27: "45F76F", 28: "45EEF7", 29: "455BF7", 30: "C245F7",
    31: "F7459B", 32: "F78245", 33: "DAF745", 34: "48F745", 35: "45F7D5",
    36: "4587F7", 37: "9645F7", 38: "F745C7", 39: "F75645", 40: "F7E945",
}
WHITE = (1.0, 1.0, 1.0)


def hexof(c):
    return "".join(f"{max(0, min(255, round(x * 255))):02X}" for x in c)


def hmix(a, b, t):
    """Hex mix of two hex strings (or 'FFFFFF')."""
    return hexof(mix(hx(a), hx(b), t))


def zone_cols(z):
    """(vortex, vortex2, glow) for zone z: the zone hue, a pale tint, a bright glow."""
    c = ZONE_HEX[z]
    return c, hmix(c, "FFFFFF", 0.72), hmix(c, "FFFFFF", 0.3)


def zportal(z, seed, frame_col, frame_col2, base_col, frame_r=0.6, square=False):
    v1, v2, g = zone_cols(z)
    m = portal(z, seed, hx(frame_col), hx(frame_col2), v1, v2, g, base_col=hx(base_col), frame_r=frame_r, square=square)
    # A second keystone plaque proud of the frame: the voxel pass thickens thick frames
    # enough to swallow portals.py's plaque, so the digits get their dark plate here too.
    kc = Vector((0, -frame_r - 0.32, m._top + (0.0 if square else 0.05)))
    K.add_box(m.tex, Matrix.Translation(kc + Vector((0, 0.12, 0))) @ Matrix.Diagonal((1.75, 0.2, 1.3, 1)), color=hx(frame_col2))
    K.add_box(m.tex, Matrix.Translation(kc) @ Matrix.Diagonal((1.5, 0.2, 1.05, 1)), color=hx("#14121A"))
    P.number(m, z, kc + Vector((0, -0.13, 0)), 0.72, g)
    return m, g


def on_frame(m, p):
    """True for surface points on the arch itself: not the steps, not the keystone plaque."""
    return p.z > 0.75 and not (abs(p.x) < 1.15 and p.z > m._top - 0.85)


def recolor(m, fn, pred=None):
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:
        if deco(v, m) and (pred is None or pred(v)):
            c = fn(v.co)
            if c is not None:
                v[lay] = (*K.lin(c), 1.0)


def bubbles(m, hexc, alpha, n, seed, center, spread, rmin, rmax, zmin=0.7):
    rnd = random.Random(seed)
    c = Vector(center)
    for d in fib_dirs(n * 2, seed, 0.3):
        p = c + Vector((d.x * spread[0], d.y * spread[1], d.z * spread[2]))
        if p.z < zmin:
            continue
        K.add_uvs(m.glass(hexc, alpha), Matrix.Translation(p), 14, 8, rmin + (rmax - rmin) * rnd.random())


def cloud(bm, c, r, seed, color, n=7):
    rnd = random.Random(seed)
    for k in range(n):
        a = 2 * math.pi * k / n
        p = c + Vector((math.cos(a) * r * 0.8, rnd.uniform(-0.2, 0.2) * r, math.sin(a) * r * 0.35 + rnd.uniform(0, 0.2) * r))
        K.add_ico(bm, Matrix.Translation(p), 2, r * rnd.uniform(0.45, 0.65), color=color)
    K.add_ico(bm, Matrix.Translation(c + UP * r * 0.25), 2, r * 0.7, color=color)


def bolt(bm, a, b, seed, r=0.06, kinks=5, amp=0.35):
    rnd = random.Random(seed)
    a, b = Vector(a), Vector(b)
    side = (b - a).cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 1e-6 else Vector((1, 0, 0))
    pts = [a]
    for k in range(1, kinks):
        t = k / kinks
        pts.append(a.lerp(b, t) + side * amp * (1 if k % 2 else -1) * rnd.uniform(0.6, 1.2))
    pts.append(b)
    K.add_tube(bm, pts, [r] * len(pts), 4, point_end=True)


def rock(bm, p, r, seed, c1, c2):
    rnd = random.Random(seed)
    v = K.add_ico(bm, Matrix.Translation(p) @ Matrix.Diagonal((1.0 + rnd.random() * 0.4, 0.8 + rnd.random() * 0.4, 0.6 + rnd.random() * 0.3, 1)), 1, r, smooth=False)
    lay = K.col_layer(bm)
    for vv in v:
        vv[lay] = (*K.lin(mix(c1, c2, sstep(p.z - r * 0.4, p.z + r * 0.5, vv.co.z))), 1.0)


def painted(bm, color, build):
    """Run build() and paint the vertices it added (for kit helpers that paint white)."""
    n0 = len(bm.verts)
    build()
    bm.verts.ensure_lookup_table()
    lay = K.col_layer(bm)
    for i in range(n0, len(bm.verts)):
        bm.verts[i][lay] = (*K.lin(color), 1.0)


def pool(m, hexc, alpha, r, y=-1.6, z=0.05, sy=1.0):
    K.add_cone(m.glass(hexc, alpha), Matrix.Translation((0, y, z)) @ Matrix.Diagonal((1, sy, 1, 1)), r, r, 0.05, 40)


def eyes2(m, c, sep, r, look=FWD):
    for s in (-1, 1):
        e = c + Vector((s * sep, 0, 0))
        K.add_ico(m.tex, Matrix.Translation(e), 1, r, color=K.WHITE)
        K.add_ico(m.tex, Matrix.Translation(e + look * r * 0.7), 1, r * 0.5, color=K.INK)


# ============================================================== the zones ===
def p21():
    """Crash Crater: cracked spore-pod hull arch, smoke, scorched rocks, giant dust pan."""
    m, g = zportal(21, 6101, "#8E6FE0", "#C3A9FF", "#6F5FC8", frame_r=0.75)
    crack = lambda co: sstep(0.07, 0.0, ridge(co * 0.75, 3, 21))
    recolor(m, lambda co: mix(mix(hx("#8E6FE0"), hx("#C3A9FF"), 0.5 + 0.5 * math.sin(co.z * 3.2)), hx("#7FE3FF"), crack(co)))
    for p, n in K.surface_points(m.tex, 900, 6102, lambda p, n: crack(p) > 0.8 and on_frame(m, p) and n.y < 0.3)[:70]:
        K.add_ico(m.glow(g), Matrix.Translation(p + n * 0.03), 0, 0.07)
    # pod-hull rib plates on the pillars
    for s in (-1, 1):
        for k in range(4):
            K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.72, 1.4 + k * 1.3)) @ Matrix.Diagonal((1.25, 0.12, 0.22, 1)), color=hx("#B79CFF"))
    # a cracked pod-shell shard on the top-left shoulder, smoking (lilac-white puffs)
    sh = Vector((-W_IN + 0.2, 0.0, H_COL + 2.4))
    K.add_uvs(m.tex, K.frame(sh, Vector((-0.5, -0.2, 1)), scale=(1.0, 0.8, 0.45)), 14, 8, 0.9, color=hx("#B79CFF"))
    for k in range(3):
        a = k * 2.1
        K.add_cone(m.tex, K.frame(sh + Vector((math.cos(a) * 0.55, math.sin(a) * 0.35, 0.25)), Vector((math.cos(a) * 0.4, math.sin(a) * 0.3, 1))), 0.25, 0.0, 0.7, 4, color=hx("#E6DCFF"), smooth=False)
    for k in range(4):
        c = sh + Vector((-0.25 - 0.2 * k, 0.1, 0.7 + k * 0.42))
        K.add_ico(m.glass("F3EEFF", 0.55), Matrix.Translation(c), 2, 0.3 + 0.08 * k)
    # giant dust pan leaning on the right pillar
    pan = Vector((W_IN + 1.05, -0.7, 0.62))
    K.add_box(m.tex, Matrix.Translation(pan + Vector((0, 0, 0.9))) @ Matrix.Rotation(-0.25, 4, "Y") @ Matrix.Diagonal((1.3, 0.12, 1.8, 1)), color=hx("#5FE3B5"))
    K.add_box(m.tex, Matrix.Translation(pan + Vector((0.2, -0.15, 1.8))) @ Matrix.Rotation(-0.25, 4, "Y") @ Matrix.Diagonal((1.35, 0.3, 0.12, 1)), color=hx("#FF7AC8"))
    K.add_tube(m.tex, [pan + Vector((0.45, -0.1, 1.85)), pan + Vector((0.95, -0.1, 4.6))], [0.11, 0.09], 8, color=lambda t: hx("#FF7AC8"), point_end=False)
    # scorched (indigo) rocks around the steps
    for k, (x, y) in enumerate(((-4.0, -1.1), (-3.3, -1.7), (3.3, -1.75), (-1.8, -1.85))):
        rock(m.tex, Vector((x, y, 0.4)), 0.38 + 0.08 * (k % 2), 6103 + k, hx("#3B2C8A"), hx("#7B66E0"))
    # two little dust-bunny critters on the step
    for k, x in enumerate((-2.3, 2.3)):
        c = Vector((x, -1.25, 0.95))
        K.add_ico(m.tex, Matrix.Translation(c), 2, 0.32, color=hx("#E9E2FF"))
        for s in (-1, 1):
            K.add_cone(m.tex, K.frame(c + Vector((s * 0.12, 0, 0.22)), Vector((s * 0.3, 0, 1))), 0.07, 0.02, 0.35, 6, color=hx("#E9E2FF"))
        eyes2(m, c + Vector((0, -0.27, 0.06)), 0.11, 0.07)
    return m


def p22():
    """Suds Swamp: mossy teal arch with suds foam, bubble lily pads, sponge reeds, a soap toad."""
    m, g = zportal(22, 6201, "#2FB59A", "#7FE0B8", "#4FA7A0", frame_r=0.7)
    puffs(m, m.tex, 100, 6202, lambda p, n: on_frame(m, p) and p.z > 1.2 and abs(p.y) < 1.0 and n.z > -0.3, 0.08, 0.22, lambda p, k: mix(hx("#1F9E86"), hx("#9CF0C8"), k), big=0.2)
    bubbles(m, "F2F0FF", 0.45, 16, 6203, (0, -0.1, H_COL + 2.8), (3.6, 0.6, 1.2), 0.12, 0.32, zmin=H_COL + 1.6)
    pool(m, "8FA0FF", 0.55, 4.2)
    for k in range(5):
        a = math.pi * (1.1 + 0.8 * k / 4)
        p = Vector((math.cos(a) * 3.1, -2.1 + math.sin(a) * 0.4, 0.12))
        K.add_cone(m.tex, K.frame(p, UP, twist=k), 0.55, 0.55, 0.04, 20, color=hx("#3FCF8A"))
        K.add_uvs(m.glass("E6E0FF", 0.45), Matrix.Translation(p + UP * 0.25) @ Matrix.Diagonal((1, 1, 0.75, 1)), 14, 8, 0.32)
    # sponge reeds on both sides
    for s in (-1, 1):
        for k in range(4):
            b = Vector((s * (W_IN + 0.85 + 0.18 * k), -0.4 + 0.15 * k, 0.6))
            top = b + Vector((s * 0.15, 0, 2.0 + 0.5 * (k % 2)))
            K.add_tube(m.tex, [b, top], [0.05, 0.035], 5, color=lambda t: hx("#3FBF7A"))
            K.add_cone(m.tex, Matrix.Translation(top - UP * 0.75), 0.13, 0.13, 0.65, 8, color=hx("#FFE45A"))
            for j in range(3):
                K.add_ico(m.tex, Matrix.Translation(top - UP * (0.2 + 0.2 * j) + Vector((0.0, -0.13, 0))), 0, 0.035, color=hx("#E0A82A"))
    # soap toad sitting on the right shoulder of the arch
    t = Vector((2.35, -0.25, H_COL + 2.95))
    K.add_ico(m.tex, Matrix.Translation(t) @ Matrix.Diagonal((1.25, 1.0, 0.8, 1)), 2, 0.6, color=hx("#43D39E"))
    K.add_ico(m.tex, Matrix.Translation(t + Vector((0, -0.35, -0.12))) @ Matrix.Diagonal((1.0, 0.6, 0.6, 1)), 2, 0.5, color=hx("#D8FFF0"))
    for s in (-1, 1):
        K.add_ico(m.tex, Matrix.Translation(t + Vector((s * 0.32, -0.25, 0.42))), 2, 0.2, color=hx("#43D39E"))
        K.add_ico(m.tex, Matrix.Translation(t + Vector((s * 0.32, -0.38, 0.47))), 1, 0.12, color=K.WHITE)
        K.add_ico(m.tex, Matrix.Translation(t + Vector((s * 0.32, -0.48, 0.47))), 1, 0.06, color=K.INK)
        K.add_ico(m.tex, Matrix.Translation(t + Vector((s * 0.55, -0.25, -0.4))) @ Matrix.Diagonal((1.3, 1.0, 0.5, 1)), 1, 0.22, color=hx("#2FB58A"))
    K.add_uvs(m.glass("F4F2FF", 0.4), Matrix.Translation(t + Vector((0.55, -0.75, 0.15))), 14, 8, 0.28)
    return m


def p23():
    """Bleach Falls: white chalk cliff arch, waterfalls down both sides, fizzing pool."""
    m, g = zportal(23, 6301, "#F6F2FF", "#DCCBFF", "#C9B8F5", frame_r=0.78)
    recolor(m, lambda co: hx("#E4D6FF") if abs((co.z * 1.4 + 0.3 * math.sin(co.x * 2)) % 1 - 0.5) > 0.42 else None)
    # rock cap on top with a spring
    for k, x in enumerate((-2.2, -0.9, 1.1, 2.4)):
        rock(m.tex, Vector((x, 0.15, m._top + 0.15 + 0.1 * (k % 2))), 0.55, 6302 + k, hx("#CDBDFF"), hx("#FBF8FF"))
    # waterfalls pouring down the outside of both pillars
    for s in (-1, 1):
        x = s * (W_IN + 0.95)
        pts = [Vector((s * (W_IN + 0.2), -0.1, H_COL + 2.9)), Vector((x, -0.25, H_COL + 2.2)), Vector((x + s * 0.1, -0.3, 4.0)), Vector((x + s * 0.12, -0.35, 0.7))]
        K.add_tube(m.glass("FBF6FF", 0.6), pts, [0.28, 0.32, 0.36, 0.42], 10, point_end=False)
        for j in range(4):
            K.add_tube(m.glow("FFFFFF"), [p + Vector((s * 0.05 * (j - 1.5), -0.38, 0)) for p in pts[1:]], [0.025] * 3, 4, point_end=False)
        for j in range(5):
            K.add_ico(m.glass("FFFFFF", 0.5), Matrix.Translation((x + s * 0.2 * math.cos(j * 2.0), -0.4 + 0.25 * math.sin(j * 2.0), 0.75)), 1, 0.2 + 0.05 * (j % 2))
    # fizzing pool at the base, tinted the zone colour
    pool(m, "FFD9FC", 0.55, 4.0, sy=0.75)
    rnd = random.Random(6303)
    for k in range(22):
        p = Vector((rnd.uniform(-3.4, 3.4), -1.6 + rnd.uniform(-0.9, 0.6), 0.12 + rnd.random() * 0.9))
        if abs(p.x) < 2.0 and p.z > 0.6:
            continue
        K.add_ico(m.glow("FFFFFF") if k % 3 == 0 else m.glass("FFE6FD", 0.45), Matrix.Translation(p), 1, 0.05 + rnd.random() * 0.1)
    for s in (-1, 1):  # small geyser spouts at the pool corners
        b = Vector((s * 3.2, -2.2, 0.08))
        K.add_cone(m.tex, Matrix.Translation(b), 0.35, 0.18, 0.35, 10, color=hx("#E4D6FF"))
        K.add_cone(m.glass("FFFFFF", 0.5), Matrix.Translation(b + UP * 0.35), 0.14, 0.32, 1.1, 10)
    return m


def p24():
    """Bubble Reef: porous coral arch, branch coral, foam anemones, rising bubbles."""
    m, g = zportal(24, 6401, "#FF7A93", "#FFB3A8", "#F5A8C8", frame_r=0.8)
    K.displace(m.tex, lambda co, n: -0.18 * sstep(0.2, 0.1, cells(co * 1.3, 24)[0]) if co.z > 0.7 else 0.0)
    recolor(m, lambda co: hx("#E8507A") if cells(co * 1.3, 24)[0] < 0.17 else None)
    cols = ("#FF8A5C", "#FF5FA2", "#C77DFF", "#FFB35C")
    # chunky staghorn coral on the shoulders, a brain-coral dome and fan coral on top
    for k, (x, z, d) in enumerate(((-W_IN + 0.3, H_COL + 2.3, (-0.5, 0, 1)), (W_IN - 0.3, H_COL + 2.3, (0.5, 0, 1)))):
        c = hx(cols[k])
        branch(m.tex, Vector((x, 0.0, z)), Vector(d), 1.1, 0.3, 1, 6402 + k, lambda dep, t, cc=c: mix(cc, shade(cc, 1.3), t), spread=0.8, up=0.5, kids=3, seg=8)
    bc = Vector((0.0, 0.2, m._top + 0.95))
    K.add_uvs(m.tex, Matrix.Translation(bc) @ Matrix.Diagonal((1.2, 0.9, 0.6, 1)), 20, 10, 0.7, color=hx("#C77DFF"))
    for j in range(5):
        K.add_tube(m.tex, [bc + Vector((-0.8 + j * 0.4, -0.55, 0.4 * math.sin(j)))] + [bc + Vector((-0.8 + j * 0.4 + 0.1 * math.sin(i * 2 + j), -0.5 + 0.12 * i, 0.55 - 0.05 * i)) for i in range(1, 5)], [0.05] * 5, 4, color=lambda t: hx("#E9B8FF"), point_end=False)
    for s in (-1, 1):
        for j, (dx, h) in enumerate(((0.0, 1.0), (0.35, 0.7), (-0.3, 0.6), (0.15, 0.45))):
            b = Vector((s * (1.45 + dx), 0.15 + 0.1 * j, m._top - 0.2))
            col = hx("#FFB35C" if s < 0 else "#FF5FA2")
            K.add_cone(m.tex, K.frame(b, Vector((s * 0.15 * dx, 0, 1))), 0.17, 0.22, h, 10, color=lambda t, c=col: mix(c, shade(c, 1.3), t))
            K.add_ico(m.glow(g), Matrix.Translation(b + UP * h), 0, 0.09)
    # foam anemones on the pillar fronts
    for s in (-1, 1):
        for k, z in enumerate((2.2, 4.6)):
            b = Vector((s * W_IN, -0.75, z))
            K.add_cone(m.tex, K.frame(b, Vector((s * 0.3, -1, 0.2))), 0.32, 0.38, 0.35, 12, color=hx("#FF8FB8"))
            for j in range(9):
                a = 2 * math.pi * j / 9
                tip = b + Vector((math.cos(a) * 0.45, -0.75, math.sin(a) * 0.45))
                K.add_tube(m.tex, [b + Vector((0, -0.3, 0)), tip], [0.05, 0.035], 5, color=lambda t: mix(hx("#FFFFFF"), hx("#FFC2E0"), t), point_end=False)
                K.add_ico(m.glow(g), Matrix.Translation(tip), 0, 0.05)
    # starfish on the steps + bubbles rising
    for k, x in enumerate((-2.6, 2.9)):
        painted(m.tex, hx("#FF9A3C"), lambda: K.star_shape(m.tex, Vector((x, -1.2, 0.33)), UP, 0.35, points=5, thick=0.3))
    bubbles(m, "FFF0F6", 0.4, 18, 6403, (0, -0.9, m._cz), (4.3, 0.4, 5.0), 0.1, 0.26)
    return m


def p25():
    """Sponge Jungle: yellow kitchen-sponge arch with green scrub top, sponge trees, loofah vines."""
    m, g = zportal(25, 6501, "#FFD84A", "#FFE98A", "#E6C24F", frame_r=0.85)
    K.displace(m.tex, lambda co, n: -0.22 * sstep(0.2, 0.1, cells(co * 1.6, 25)[0]) if co.z > 0.7 else 0.0)
    recolor(m, lambda co: hx("#E8A92A") if cells(co * 1.6, 25)[0] < 0.17 else None)
    # green scourer layer riding over the top of the arch
    for side in (-1, 1):
        top_pts = [p for p in arch_path(40, 0.85) if p.z > H_COL - 0.5 and p.x * side > 1.2]
        K.add_tube(m.tex, top_pts, [0.36] * len(top_pts), 8, color=lambda t: mix(hx("#35C46A"), hx("#6BE08F"), 0.5 + 0.5 * math.sin(t * 40)), point_end=False)
    # sponge trees on both sides
    for s in (-1, 1):
        b = Vector((s * (W_IN + 0.8), 0.5, 0.6))
        K.add_tube(m.tex, [b, b + Vector((s * 0.1, 0, 2.2)), b + Vector((-s * 0.1, 0, 3.6))], [0.24, 0.2, 0.17], 8, color=lambda t: hx("#FFB347"), point_end=False)
        cn = K.blob(r=0.7, sz=0.85, sub=2, amp=0.15, seed=6502 + s)
        for v in cn.verts:
            v.co += b + Vector((0, 0, 4.2))
        K.paint(cn, lambda co, n: hx("#FF9F2E") if cells(co * 2.5, 6)[0] < 0.2 else hx("#FFC24A"))
        K.merge_into(m.tex, cn)
        cn.free()
    # loofah vines hanging inside the arch top
    for k in range(7):
        x = -2.4 + k * 0.8
        z0 = H_COL + math.sqrt(max(0.0, W_IN ** 2 - x ** 2)) * 1.05 - 0.2
        pts = [Vector((x + 0.08 * math.sin(j + k), -0.35, z0 - j * 0.42)) for j in range(4 + (k % 3))]
        K.add_tube(m.tex, pts, [0.05] * len(pts), 5, color=lambda t: hx("#4CC77A"))
        K.add_ico(m.tex, Matrix.Translation(pts[-1] - UP * 0.25) @ Matrix.Diagonal((0.7, 0.7, 1.4, 1)), 1, 0.2, color=hx("#FFF0BC"))
        for p in pts[1::2]:
            K.add_cone(m.tex, K.frame(p, Vector((1, -0.5, 0.3)), scale=(1, 0.3, 1)), 0.12, 0.0, 0.25, 6, color=hx("#6BE08F"))
    return m


def p26():
    """Mop Marsh: blue mop-handle arch draped with mop-head strands, bucket ponds, reeds."""
    m, g = zportal(26, 6601, "#3FA9E0", "#7FD0FF", "#5FBF9A", frame_r=0.45)
    rnd = random.Random(6602)
    # mop head fluffed over the arch: strands fan out, then droop down the outer sides
    for k in range(52):
        t = k / 51
        a = math.pi * (0.02 + 0.96 * t)
        rad = Vector((math.cos(a), 0, math.sin(a)))
        p = Vector((math.cos(a) * (W_IN + 0.3), -0.25 + 0.5 * ((k * 7) % 3) / 2, H_COL + math.sin(a) * (W_IN + 0.3) * 1.05))
        drop = 0.25 + 3.2 * abs(math.cos(a)) ** 2.5 + rnd.random() * 0.3
        pts = [p, p + rad * 0.55 + UP * 0.1, p + rad * 0.85 - UP * drop * 0.6, p + rad * 0.9 - UP * drop]
        col = hx("#EDE6FF") if k % 4 else hx("#C9B8FF")
        K.add_tube(m.tex, pts, [0.12, 0.11, 0.1, 0.09], 5, color=lambda tt, c=col: c, point_end=False)
    # buckets with marsh water
    for k, (x, y, r) in enumerate(((-W_IN - 0.6, -1.3, 0.75), (2.6, -2.0, 0.55))):
        b = Vector((x, y, 0.3 if k == 0 else 0.05))
        K.add_cone(m.tex, Matrix.Translation(b), r * 0.8, r, r * 1.3, 20, color=lambda t: mix(hx("#FF6FB0"), hx("#FF9ACB"), t))
        K.ring_tube(m.tex, b + UP * r * 1.3, UP, r, 0.05, 24, 5, color=hx("#FFD0E8"))
        K.add_cone(m.glass("C8FF8A", 0.6), Matrix.Translation(b + UP * r * 1.1), r * 0.95, r * 0.95, 0.05, 20)
        K.add_tube(m.tex, [b + Vector((-r, 0, r * 1.3)), b + Vector((0, 0, r * 2.1)), b + Vector((r, 0, r * 1.3))], [0.03] * 3, 5, color=lambda t: hx("#7FD0FF"), point_end=False)
    pool(m, "C8FF8A", 0.5, 3.6, y=-1.9, sy=0.6)
    for s in (-1, 1):
        for k in range(5):
            b = Vector((s * (W_IN + 0.9 + 0.12 * k), -0.2 + 0.12 * k, 0.6))
            K.add_tube(m.tex, [b, b + Vector((s * 0.25, 0, 1.6 + 0.4 * (k % 2)))], [0.05, 0.02], 5, color=lambda t: mix(hx("#5FD08A"), hx("#C8FF6A"), t))
    return m


def p27():
    """Citrus Grove: lemon-peel arch, lemon slices, lemon trees, polish puddle."""
    m, g = zportal(27, 6701, "#FFE24A", "#FFF59A", "#9FE07A", frame_r=0.75)
    K.displace(m.tex, lambda co, n: 0.03 * math.sin(co.x * 23) * math.sin(co.z * 21) if co.z > 0.7 else 0.0)
    K.add_tube(m.tex, [p + Vector((0, -0.6, 0)) for p in arch_path(40, -0.55) if p.z > 0.7], [0.12] * 44, 6, color=lambda t: hx("#FFFDF0"), point_end=False)

    def slice_(c, r, n=FWD):
        K.add_cone(m.tex, K.frame(c, n), r, r, 0.12, 28, color=hx("#FFE24A"))
        K.add_cone(m.tex, K.frame(c + n * 0.06, n), r * 0.85, r * 0.85, 0.08, 28, color=hx("#FFFDF0"))
        for j in range(8):
            a = 2 * math.pi * j / 8
            K.add_cone(m.tex, K.frame(c + n * 0.1 + Vector((math.cos(a) * r * 0.42, 0, math.sin(a) * r * 0.42)), n, twist=a), r * 0.3, r * 0.3, 0.04, 3, color=hx("#FFD21F"))
    for s in (-1, 1):
        slice_(Vector((s * W_IN, -0.85, 4.2)), 0.85)
    # lemon trees
    for s in (-1, 1):
        b = Vector((s * (W_IN + 0.85), 0.6, 0.6))
        K.add_tube(m.tex, [b, b + Vector((0, 0, 2.4)), b + Vector((-s * 0.2, 0, 3.8))], [0.17, 0.14, 0.12], 8, color=lambda t: hx("#5BA84A"), point_end=False)
        for k in range(9):
            a = 2 * math.pi * k / 9
            K.add_ico(m.tex, Matrix.Translation(b + Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, 4.1 + 0.35 * math.sin(a * 2)))), 2, 0.45, color=mix(hx("#2FBF5A"), hx("#7FE08A"), (k % 3) / 2))
        for k in range(4):
            a = 2 * math.pi * k / 4 + 0.5
            K.add_ico(m.tex, Matrix.Translation(b + Vector((math.cos(a) * 0.55, -0.55 + math.sin(a) * 0.2, 3.8 + 0.3 * (k % 2)))) @ Matrix.Diagonal((1, 1, 1.3, 1)), 2, 0.2, color=hx("#FFE24A"))
    # lemons on top of the keystone + polish puddle
    for k, x in enumerate((-0.6, 0.0, 0.6)):
        K.add_ico(m.tex, Matrix.Translation((x, -0.2, m._top + 0.75 + 0.15 * (k == 1))) @ Matrix.Diagonal((1.3, 1, 1, 1)), 2, 0.3, color=hx("#FFE24A"))
    K.add_cone(m.tex, K.frame(Vector((0.1, -0.2, m._top + 1.25)), Vector((1, 0, 0.6)), scale=(1, 0.3, 1)), 0.15, 0.0, 0.5, 8, color=hx("#3FCF6A"))
    pool(m, "FFF38A", 0.55, 3.6, y=-1.7, sy=0.65)
    for k in range(6):
        K.add_ico(m.glow("FFF7B0"), Matrix.Translation((-2.5 + k, -1.8 + 0.3 * math.sin(k), 0.12)), 0, 0.08)
    return m


def p28():
    """Wax Peaks: glossy wax arch with drips, wax mountain peaks on top, buffer wheels."""
    m, g = zportal(28, 6801, "#F6E9FF", "#D8C2FF", "#B8A8F5", frame_r=0.8)
    recolor(m, lambda co: mix(hx("#F8EEFF"), hx("#CBB2FF"), 0.5 + 0.5 * math.sin(co.x * 1.5 + co.z * 1.1)))
    for k in range(14):
        a = math.pi * (0.05 + 0.9 * k / 13)
        p = Vector((math.cos(a) * (W_IN + 0.55), -0.35, H_COL + math.sin(a) * (W_IN + 0.55) * 1.05))
        drip(m.tex, p, 0.5 + 0.45 * (k % 3), 0.12, hx("#F3E6FF"), seed=6802 + k)
    # three glossy wax peaks over the keystone, with mint glaze caps
    for k, (x, h, r) in enumerate(((-1.7, 1.9, 1.0), (0.0, 2.7, 1.25), (1.8, 1.6, 0.9))):
        b = Vector((x, 0.45, m._top - 0.2))
        K.add_cone(m.tex, Matrix.Translation(b), r, 0.12, h, 10, color=lambda t: mix(hx("#C9B0FF"), hx("#B8FFE8"), sstep(0.55, 0.75, t)), smooth=False)
    # buffer wheels at the pillar feet
    for s in (-1, 1):
        c = Vector((s * (W_IN + 0.95), -0.5, 1.4))
        K.add_cone(m.tex, K.frame(c, Vector((s, -0.4, 0))), 0.75, 0.75, 0.35, 28, color=hx("#7FE8F0"))
        K.ring_tube(m.tex, c + Vector((s * 0.36, -0.14, 0)), Vector((s, -0.4, 0)), 0.65, 0.12, 28, 6, color=hx("#E8FFFF"))
        K.add_ico(m.glow(g), Matrix.Translation(c + Vector((s * 0.45, -0.18, 0))), 1, 0.18)
        K.add_tube(m.tex, [c, c + Vector((0, 0.2, 1.6))], [0.1, 0.1], 6, color=lambda t: hx("#FF8FD0"), point_end=False)
    # glossy wax drops on the steps
    for k, x in enumerate((-2.8, -1.0, 1.4, 3.0)):
        K.add_uvs(m.tex, Matrix.Translation((x, -1.15, 0.32)) @ Matrix.Diagonal((1, 1, 0.3, 1)), 16, 8, 0.32, color=hx("#F3E6FF"))
    return m


def p29():
    """Rinse River: aqua water arch, flowing glass ribbon, river at the base with a float raft."""
    m, g = zportal(29, 6901, "#5FB8FF", "#BDE6FF", "#7FA8F0", frame_r=0.7)
    recolor(m, lambda co: hx("#E8F6FF") if abs((co.z * 1.3 + 0.4 * math.sin(co.x * 3 + co.z)) % 1 - 0.5) > 0.4 else None)
    ribbon = [p + Vector((0, -0.15, 0)) for p in arch_path(40, 0.95) if p.z > 0.7]
    K.add_tube(m.glass("C6ECFF", 0.5), ribbon, [0.32] * len(ribbon), 10, point_end=False)
    # river running toward the viewer, with white wave lines
    K.add_box(m.glass("6FA4FF", 0.6), Matrix.Translation((0, -2.2, 0.06)) @ Matrix.Diagonal((5.6, 2.8, 0.06, 1)))
    for k in range(6):
        x = -2.2 + k * 0.9
        K.add_tube(m.glow("E6F4FF"), [Vector((x + 0.15 * math.sin(j * 1.7), -1.1 - j * 0.5, 0.11)) for j in range(5)], [0.025] * 5, 4, point_end=False)
    # float raft (mint and pink foam floats) with a little flag
    raft = Vector((2.3, -2.4, 0.15))
    for k in range(4):
        K.add_tube(m.tex, [raft + Vector((-0.7, -0.6 + k * 0.4, 0)), raft + Vector((0.7, -0.6 + k * 0.4, 0))], [0.17] * 2, 10, color=lambda t, kk=k: hx("#5FE3B5" if kk % 2 else "#FF8FC8"), point_end=False)
    K.add_tube(m.tex, [raft + UP * 0.1, raft + UP * 1.6], [0.04, 0.04], 5, color=lambda t: hx("#FFFFFF"), point_end=False)
    K.add_box(m.tex, Matrix.Translation(raft + Vector((0.3, 0, 1.35))) @ Matrix.Diagonal((0.55, 0.04, 0.4, 1)), color=hx("#FFE45A"))
    # rinse jet nozzles on the pillars spraying arcs
    for s in (-1, 1):
        n = Vector((s * (W_IN + 0.5), -0.5, 5.0))
        K.add_cone(m.tex, K.frame(n, Vector((s * 0.4, -1, 0.4))), 0.22, 0.12, 0.45, 10, color=hx("#FFFFFF"))
        arc = [n + Vector((s * (0.3 + t * 0.35), -0.3 - t * 0.9, 0.3 + math.sin(t * math.pi) * 0.9 - t * 4.2)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        K.add_tube(m.glass("D8F2FF", 0.5), arc, [0.07, 0.09, 0.1, 0.11, 0.12], 6, point_end=False)
    return m


def p30():
    """Sanitizer Dunes: rippled pink dune-sand arch with gel pockets, pump-bottle cacti."""
    m, g = zportal(30, 7001, "#F7C6E6", "#FFE2F2", "#E8B4E8", frame_r=0.85)
    recolor(m, lambda co: mix(hx("#F7C6E6"), hx("#E59BD8"), sstep(0.3, 0.9, math.sin(co.z * 5 + math.sin(co.x * 1.7) * 2))))
    for p, n in K.surface_points(m.tex, 14, 7002, lambda p, n: on_frame(m, p) and p.z > 1.5 and n.y < -0.4):
        K.add_uvs(m.glass("D27BFF", 0.6), Matrix.Translation(p + n * 0.02) @ Matrix.Diagonal((1, 0.5, 1, 1)), 12, 6, 0.22)
    # dunes at the base
    for k, (x, y, r) in enumerate(((-3.0, -1.8, 1.2), (3.2, -1.6, 1.0), (0.4, -2.4, 0.8))):
        K.add_uvs(m.tex, Matrix.Translation((x, y, 0.0)) @ Matrix.Diagonal((1.4, 0.8, 0.35, 1)), 20, 10, r, color=hx("#F9D3EC"))
    # pump-bottle cacti
    for s in (-1, 1):
        b = Vector((s * (W_IN + 0.85), 0.3, 0.55))
        h = 3.0 if s < 0 else 2.4
        K.add_cone(m.tex, Matrix.Translation(b), 0.5, 0.48, h, 16, color=lambda t: mix(hx("#3FCF94"), hx("#7FF0BC"), t))
        K.add_uvs(m.glass("C77DFF", 0.55), Matrix.Translation(b + UP * h * 0.45) @ Matrix.Diagonal((1, 1, 1.6, 1)), 14, 8, 0.42)
        for j, z in enumerate((h * 0.45, h * 0.7)):
            d = s * (1 if j == 0 else -1)
            arm = [b + Vector((d * 0.42, -0.1, z)), b + Vector((d * 0.6, -0.35, z)), b + Vector((d * 0.62, -0.4, z + 0.7))]
            K.add_tube(m.tex, arm, [0.18, 0.17, 0.16], 8, color=lambda t: hx("#4FDCA0"), point_end=False)
        top = b + UP * h
        K.add_cone(m.tex, Matrix.Translation(top), 0.22, 0.18, 0.35, 12, color=hx("#FFFFFF"))
        K.add_cone(m.tex, Matrix.Translation(top + UP * 0.35), 0.07, 0.07, 0.35, 8, color=hx("#FFFFFF"))
        K.add_box(m.tex, Matrix.Translation(top + Vector((0, -0.25, 0.75))) @ Matrix.Diagonal((0.18, 0.7, 0.18, 1)), color=hx("#FF7AC8"))
        K.add_ico(m.glass("D27BFF", 0.6), Matrix.Translation(top + Vector((0, -0.65, 0.6))), 1, 0.1)
    return m


def p31():
    """Steam Springs: mint travertine terraces, hot spring pools, steam stacks with puffs."""
    m, g = zportal(31, 7101, "#E6FFF6", "#BFF5E3", "#A8E8D8", frame_r=0.75)
    recolor(m, lambda co: hx("#FFC9E2") if abs((co.z * 1.1) % 1 - 0.5) > 0.43 else None)
    # terraced spring pools at the base
    for k, (r, z) in enumerate(((3.9, 0.04), (2.8, 0.24), (1.8, 0.44))):
        K.add_cone(m.tex, Matrix.Translation((0, -1.8 + k * 0.25, 0)) @ Matrix.Diagonal((1, 0.55, 1, 1)), r + 0.15, r + 0.12, z + 0.08, 32, color=hx("#D8FFF2"))
        K.add_cone(m.glass("FFB8D8", 0.6), Matrix.Translation((0, -1.8 + k * 0.25, z + 0.06)) @ Matrix.Diagonal((1, 0.55, 1, 1)), r, r, 0.05, 32)
    # steam stacks on the pillar tops with rising puffs
    for s in (-1, 1):
        b = Vector((s * (W_IN + 0.15), 0.1, H_COL + 1.8 + (0.3 if s > 0 else 0)))
        K.add_cone(m.tex, Matrix.Translation(b), 0.45, 0.38, 1.2, 14, color=lambda t: mix(hx("#BFF5E3"), hx("#E6FFF6"), t))
        K.ring_tube(m.tex, b + UP * 1.2, UP, 0.4, 0.08, 20, 5, color=hx("#FF8FC0"))
        for k in range(4):
            K.add_ico(m.glass("FFFFFF", 0.5), Matrix.Translation(b + Vector((s * 0.15 * k, 0, 1.6 + k * 0.55))), 2, 0.32 + 0.1 * k)
    # steam rings popping out of the arch
    for k, (x, z) in enumerate(((-1.6, m._top + 0.9), (1.4, m._top + 1.3))):
        K.ring_tube(m.glow(g), Vector((x, -0.2, z)), Vector((0.2, -0.4, 1)), 0.35 + 0.1 * k, 0.05, 24, 4)
    bubbles(m, "FFF4FA", 0.45, 12, 7102, (0, -1.6, 0.9), (3.0, 0.4, 0.6), 0.08, 0.18, zmin=0.5)
    return m


def p32():
    """Filter Forest: pleated filter-panel arch, filter-panel trees, fan blossoms."""
    m, g = zportal(32, 7201, "#FFF4E0", "#FFC9A0", "#F0C8B0", square=True, frame_r=0.6)
    recolor(m, lambda co: hx("#FFB08A") if int((co.x + co.z) * 3.0 + 100) % 2 else hx("#FFF4E6"))
    # filter frame trim
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.62, 4.4)) @ Matrix.Diagonal((1.3, 0.06, 7.6, 1)), color=hx("#FF8A5C"))
        K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.66, 4.4)) @ Matrix.Diagonal((0.9, 0.04, 7.2, 1)), color=hx("#FFF4E6"))
        for k in range(10):
            K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.7, 1.0 + k * 0.72)) @ Matrix.Diagonal((0.85, 0.06, 0.08, 1)), color=hx("#FFC9A0"))
    # filter-panel trees
    for s in (-1, 1):
        b = Vector((s * (W_IN + 1.15), -0.5, 0.6))
        K.add_tube(m.tex, [b, b + UP * 2.3], [0.14, 0.11], 8, color=lambda t: hx("#5FCF9A"), point_end=False)
        for k in range(3):
            K.add_box(m.tex, Matrix.Translation(b + UP * (2.4 + k * 0.55)) @ Matrix.Rotation(k * 0.5, 4, "Z") @ Matrix.Diagonal((1.3 - 0.3 * k, 1.3 - 0.3 * k, 0.4, 1)), color=hx("#FFE6C8" if k % 2 else "#7FE0B0"))
    # fan blossoms: on the top corners and the keystone
    for k, (c, r) in enumerate(((Vector((-W_IN, -0.7, m._top + 0.4)), 0.8), (Vector((W_IN, -0.7, m._top + 0.4)), 0.8), (Vector((0, -0.2, m._top + 1.25)), 0.55))):
        for j in range(5):
            a = 2 * math.pi * j / 5 + k
            K.add_uvs(m.tex, K.frame(c + Vector((math.cos(a) * r * 0.55, 0, math.sin(a) * r * 0.55)), FWD, twist=0, scale=(1, 1, 1)) @ Matrix.Rotation(-a, 4, "Z") @ Matrix.Diagonal((r * 0.55, r * 0.28, 0.06, 1)), 12, 6, 1.0, color=hx("#FF7A9A" if j % 2 else "#FFA05C"))
        K.add_ico(m.glow(g), Matrix.Translation(c + FWD * 0.08), 1, r * 0.2)
        K.ring_tube(m.tex, c, FWD, r * 1.05, 0.04, 28, 4, color=hx("#FFF4E6"))
    float_spores(m, "FFE0C8", 16, (0, -0.6, m._cz), 4.3, 7202, 0.05, 0.1)
    return m


def p33():
    """Squeegee Glassworks: window-pane frame, glass towers, a giant squeegee, shine streaks."""
    m, g = zportal(33, 7301, "#E3E8FF", "#B9C4F5", "#C8D0FA", square=True, frame_r=0.55)
    # window mullion grid on the pillars
    for s in (-1, 1):
        for k in range(4):
            for j in range(2):
                c = Vector((s * W_IN - 0.22 + j * 0.44, -0.6, 1.5 + k * 1.9))
                K.add_box(m.glass("D8F8FF", 0.55), Matrix.Translation(c) @ Matrix.Diagonal((0.36, 0.04, 1.65, 1)))
                K.add_box(m.glow("FFFFFF"), Matrix.Translation(c + Vector((0, -0.03, 0.2))) @ Matrix.Rotation(0.7, 4, "Y") @ Matrix.Diagonal((0.05, 0.02, 0.7, 1)))
    # glass towers flanking the portal
    for s, h in ((-1, 9.4), (1, 7.6)):
        b = Vector((s * (W_IN + 1.05), 0.1, 0.6))
        K.add_box(m.glass("C9F2FF", 0.5), Matrix.Translation(b + UP * h / 2) @ Matrix.Diagonal((0.9, 0.9, h, 1)))
        for k in range(int(h / 1.2) + 1):
            K.add_box(m.tex, Matrix.Translation(b + UP * min(h, k * 1.2)) @ Matrix.Diagonal((1.0, 1.0, 0.1, 1)), color=hx("#B9C4F5"))
        for x in (-0.47, 0.47):
            K.add_box(m.tex, Matrix.Translation(b + Vector((x, -0.47, h / 2))) @ Matrix.Diagonal((0.1, 0.1, h, 1)), color=hx("#9FAFF0"))
        K.add_cone(m.glow(g), Matrix.Translation(b + UP * h), 0.35, 0.0, 0.7, 4, smooth=False)
    # giant squeegee leaning against the right side
    sq = Vector((W_IN + 0.3, -1.35, 0.6))
    K.add_tube(m.tex, [sq, sq + Vector((-0.6, 0, 3.6))], [0.1, 0.1], 8, color=lambda t: hx("#3FCFD0"), point_end=False)
    head = sq + Vector((-0.7, 0, 3.8))
    K.add_box(m.tex, Matrix.Translation(head) @ Matrix.Rotation(0.16, 4, "Y") @ Matrix.Diagonal((1.8, 0.3, 0.28, 1)), color=hx("#E3E8FF"))
    K.add_box(m.tex, Matrix.Translation(head + Vector((0.03, 0, 0.22))) @ Matrix.Rotation(0.16, 4, "Y") @ Matrix.Diagonal((1.85, 0.12, 0.2, 1)), color=hx("#E6F54A"))
    # shine sparkles
    for k, d2 in enumerate(fib_dirs(10, 7302, 0.3)):
        K.star_shape(m.glow("FFFFFF"), Vector((d2.x * 4.0, -0.9, m._cz + d2.z * 5.0)), FWD, 0.22 + 0.08 * (k % 2))
    return m


def p34():
    """Chrome Canyon: banded chrome-strata arch, mirror shards, chrome rings, mesa rocks."""
    m, g = zportal(34, 7401, "#E8EEFF", "#9FB3E8", "#8C9FDE", frame_r=0.85)
    bands = (hx("#F2F5FF"), hx("#B5C4F2"), hx("#8193DC"), hx("#D6DEFF"))
    recolor(m, lambda co: mix(bands[int(co.z * 1.4 + 0.25 * math.sin(co.x * 2)) % 4], WHITE, 0.25 * sstep(0.6, 1.0, math.sin(co.x * 3 + co.z * 2))))
    for k, (p, n) in enumerate(K.surface_points(m.tex, 18, 7402, lambda p, n: on_frame(m, p) and p.z > 1.0 and n.y < 0.2)):
        K.crystal(m.glass(("F4F8FF", "DCE6FF")[k % 2], 0.75), p - n * 0.1, n + UP * 0.3, 0.5 + 0.3 * (k % 3), 0.14, seg=4)
    # chrome arch rings behind the portal
    for k, r in enumerate((W_IN + 1.25, W_IN + 1.6)):
        pts = [Vector((math.cos(math.pi * t / 30) * r, 0.45 + 0.2 * k, H_COL + math.sin(math.pi * t / 30) * r * 1.05)) for t in range(31)]
        K.add_tube(m.tex, pts, [0.12] * 31, 8, color=lambda t: mix(hx("#F4F8FF"), hx("#A8B8EE"), 0.5 + 0.5 * math.sin(t * 25)), point_end=False)
    # stacked strata mesas at the base
    for s in (-1, 1):
        for k in range(3):
            K.add_box(m.tex, Matrix.Translation((s * (W_IN + 0.95), -0.9, 0.35 + k * 0.5)) @ Matrix.Rotation(k * 0.3 * s, 4, "Z") @ Matrix.Diagonal((1.1 - 0.2 * k, 1.0 - 0.15 * k, 0.5, 1)), color=bands[k])
    for k, d2 in enumerate(fib_dirs(10, 7403, 0.3)):
        K.star_shape(m.glow("FFFFFF"), Vector((d2.x * 4.3, -0.9, m._cz + d2.z * 5.2)), FWD, 0.2 + 0.08 * (k % 2))
    return m


def p35():
    """Ion Storm Plains: charged indigo arch with veins, lightning rods, charged clouds, bolts."""
    m, g = zportal(35, 7501, "#3B3FA8", "#5A63D6", "#4A4FB8", frame_r=0.7)
    vein = lambda co: sstep(0.06, 0.0, ridge(co * 0.9, 3, 35))
    recolor(m, lambda co: mix(mix(hx("#3B3FA8"), hx("#6A73E6"), 0.5 + 0.5 * math.sin(co.z * 2)), hx("#7FFFE8"), vein(co)))
    for p, n in K.surface_points(m.tex, 900, 7502, lambda p, n: vein(p) > 0.8 and on_frame(m, p) and n.y < 0.3)[:60]:
        K.add_ico(m.glow(g), Matrix.Translation(p + n * 0.03), 0, 0.06)
    rods = [Vector((-W_IN, 0, H_COL + 2.6)), Vector((W_IN, 0, H_COL + 2.6))]
    for r in rods:
        K.add_tube(m.tex, [r, r + UP * 1.8], [0.09, 0.05], 6, color=lambda t: hx("#FFD54A"), point_end=True)
        K.add_ico(m.glow("E8FFFB"), Matrix.Translation(r + UP * 1.0), 1, 0.15)
        for k in range(3):
            K.ring_tube(m.tex, r + UP * (0.3 + 0.3 * k), UP, 0.18, 0.04, 12, 4, color=hx("#FFE68A"))
    # charged clouds hovering over the arch
    for k, c in enumerate((Vector((-2.3, 0.35, m._top + 2.1)), Vector((2.1, 0.35, m._top + 2.4)))):
        cloud(m.tex, c, 0.75, 7503 + k, hx("#D9CCFF"))
        bolt(m.glow("BFFFF4"), c + Vector((0, -0.3, -0.5)), rods[k] + UP * 1.9, 7505 + k, r=0.05, amp=0.2)
    bolt(m.glow("FFFFFF"), Vector((-0.4, -0.5, m._top + 1.9)), Vector((0.2, -0.5, m._top + 0.5)), 7507, r=0.06, kinks=4, amp=0.25)
    # ion pylons at the step corners
    for s in (-1, 1):
        b = Vector((s * 3.6, -1.6, 0.0))
        K.add_cone(m.tex, Matrix.Translation(b), 0.3, 0.12, 1.4, 6, color=hx("#5A63D6"), smooth=False)
        K.add_ico(m.glow(g), Matrix.Translation(b + UP * 1.55), 1, 0.17)
    float_spores(m, "BFFFF4", 18, (0, -0.6, m._cz), 4.4, 7508, 0.04, 0.09)
    return m


def p36():
    """Antiseptic Abyss: deep trench arch with glowing spots, bioluminescent kelp, coiled eel."""
    m, g = zportal(36, 7601, "#2C2A85", "#4A3FB0", "#3A3490", frame_r=0.8)
    recolor(m, lambda co: mix(hx("#2C2A85"), hx("#5D4FD0"), sstep(-0.3, 0.6, fbm(co * 0.8, 3, 36))))
    for k, (p, n) in enumerate(K.surface_points(m.tex, 50, 7602, lambda p, n: on_frame(m, p) and n.y < 0.3)):
        K.add_ico(m.glow(("5FFFE0", "FF7AE6", g)[k % 3]), Matrix.Translation(p + n * 0.03), 0, 0.06 + 0.04 * (k % 2))
    # bioluminescent kelp up both sides
    rnd = random.Random(7603)
    for s in (-1, 1):
        for k in range(4):
            b = Vector((s * (W_IN + 0.6 + 0.15 * k), -0.4 - 0.2 * (k % 2), 0.6))
            h = 4.0 + rnd.random() * 3.0
            pts = [b + Vector((0.25 * math.sin(j * 1.3 + k), 0, j * h / 6)) for j in range(7)]
            K.add_tube(m.tex, pts, [0.08] * 6 + [0.04], 6, color=lambda t: mix(hx("#1FAF8F"), hx("#5FFFD0"), t), point_end=True)
            for j, p in enumerate(pts[1:-1]):
                K.add_uvs(m.tex, K.frame(p, Vector((s * 1, -0.3, 0.6)), scale=(1, 0.3, 1)), 8, 4, 0.22, color=hx("#2FCF9F"))
                if j % 2:
                    K.add_ico(m.glow("5FFFE0"), Matrix.Translation(p + Vector((s * 0.15, -0.12, 0.1))), 0, 0.07)
    # antiseptic eel coiled over the top
    eel = []
    for i in range(34):
        t = i / 33
        a = math.pi * (1.0 - 0.82 * t)
        eel.append(Vector((math.cos(a) * (W_IN + 0.35), -0.55 + 0.95 * math.sin(math.pi * t) ** 2, H_COL + math.sin(a) * (W_IN + 0.35) * 1.05 + 0.45 + 0.75 * math.sin(math.pi * t) + 0.15 * math.sin(t * 9))))
    K.add_tube(m.tex, eel, [0.12 + 0.2 * math.sin(math.pi * min(1, i / 33 * 1.2)) for i in range(34)], 10, color=lambda t: hx("#FF6FD8") if int(t * 14) % 2 else hx("#9F6BFF"), point_end=False)
    head = eel[-1] + Vector((0.05, -0.15, 0.1))
    K.add_ico(m.tex, Matrix.Translation(head) @ Matrix.Diagonal((1.0, 1.4, 0.9, 1)), 2, 0.34, color=hx("#9F6BFF"))
    for s in (-1, 1):
        K.add_ico(m.glow("C8FF4A"), Matrix.Translation(head + Vector((s * 0.17, -0.38, 0.12))), 1, 0.09)
    K.add_cone(m.tex, K.frame(head + Vector((0, -0.42, -0.12)), FWD), 0.14, 0.0, 0.18, 3, color=K.WHITE, smooth=False)
    for k in range(5):
        K.add_ico(m.glow("C8FF4A"), Matrix.Translation(head + Vector((0.05 * k, -0.55, -0.3 - 0.35 * k))), 0, 0.06)
    return m


def p37():
    """Plasma Fields: tesla coil pillars, crowning plasma spheres, arcs, floating orbs."""
    m, g = zportal(37, 7701, "#5A3FC8", "#8C6BFF", "#6A58C8", frame_r=0.6)
    recolor(m, lambda co: hx("#B79CFF") if abs((co.z * 1.6) % 1 - 0.5) > 0.38 else None)
    for s in (-1, 1):
        for k in range(9):
            K.ring_tube(m.tex, Vector((s * W_IN, 0, 1.0 + k * 0.6)), UP, 0.72, 0.09, 20, 5, color=hx("#FFC94A" if k % 2 else "#FFE68A"))
        c = Vector((s * W_IN, 0, H_COL + 2.75))
        K.ring_tube(m.tex, c, UP, 0.7, 0.28, 28, 8, color=hx("#E0D6FF"))
        K.add_ico(m.glow(g), Matrix.Translation(c + UP * 0.6), 2, 0.38)
        K.add_ico(m.glass("E6D6FF", 0.45), Matrix.Translation(c + UP * 0.6), 2, 0.6)
        bolt(m.glow("F0E6FF"), c + Vector((s * 0.5, -0.2, 0.7)), c + Vector((s * 1.2, -0.3, -1.2)), 7702 + s, r=0.045, kinks=4, amp=0.2)
    bolt(m.glow("F0E6FF"), Vector((-W_IN + 0.4, -0.4, H_COL + 3.4)), Vector((W_IN - 0.4, -0.4, H_COL + 3.4)), 7704, r=0.05, kinks=8, amp=0.3)
    for k, p in enumerate(orbit_points(Vector((0, -0.9, m._cz)), Vector((0, -1, 0.2)), 4.4, 6, 0.4)):
        K.add_ico(m.glow(("C07BFF", "5FE0FF", "FF6FE0")[k % 3]), Matrix.Translation(p), 2, 0.17)
        K.add_ico(m.glass("EADCFF", 0.4), Matrix.Translation(p), 2, 0.3)
    for s in (-1, 1):
        K.add_cone(m.tex, Matrix.Translation((s * 3.5, -1.6, 0.0)), 0.5, 0.35, 0.5, 8, color=hx("#5A3FC8"), smooth=False)
        K.add_ico(m.glow(g), Matrix.Translation((s * 3.5, -1.6, 0.65)), 1, 0.22)
    return m


def p38():
    """Laser Maze: dark violet panel frame with glow edges, prism towers, crossing laser beams."""
    m, g = zportal(38, 7801, "#3A2A90", "#6A4FD0", "#4A3AA0", square=True, frame_r=0.6)
    recolor(m, lambda co: hx("#5A44C0") if (int(co.z * 1.5) + int(co.x * 1.5 + 50)) % 2 else None)
    for s in (-1, 1):
        K.add_box(m.glow(g), Matrix.Translation((s * (W_IN + 0.62), -0.62, 4.4)) @ Matrix.Diagonal((0.05, 0.05, 7.6, 1)))
        K.add_box(m.glow(g), Matrix.Translation((s * (W_IN - 0.62), -0.62, 4.4)) @ Matrix.Diagonal((0.05, 0.05, 7.6, 1)))
    K.add_box(m.glow(g), Matrix.Translation((0, -0.62, H_COL + 3.22)) @ Matrix.Diagonal((7.4, 0.05, 0.05, 1)))
    # prism towers (triangular crystals) on both sides
    tips = []
    for s, h in ((-1, 6.0), (1, 5.0)):
        b = Vector((s * (W_IN + 1.15), -0.3, 0.6))
        K.crystal(m.glass(("FF8AE0", "8AE8FF")[s > 0], 0.6), b, UP, h, 0.5, seg=3, tip=0.25)
        K.add_cone(m.glow(("FF45C7", "45D8FF")[s > 0]), Matrix.Translation(b), 0.18, 0.05, h * 0.9, 6)
        K.add_cone(m.tex, Matrix.Translation(b - UP * 0.05), 0.6, 0.55, 0.3, 3, color=hx("#6A4FD0"), smooth=False)
        tips.append(b + UP * h)
    # laser beams criss-crossing above the arch and low across the steps
    for a, b, c in ((tips[0], Vector((W_IN, -0.5, H_COL + 3.6)), "FF45C7"), (tips[1], Vector((-W_IN, -0.5, H_COL + 3.9)), "45D8FF")):
        K.add_tube(m.glow(c), [a, b], [0.045, 0.045], 5, point_end=False)
    for k, z in enumerate((0.95, 1.35)):
        K.add_tube(m.glow(("FF45C7", "45D8FF")[k]), [Vector((-4.0, -1.0 - 0.3 * k, z)), Vector((-W_IN - 0.4, -0.2, z + 0.4))], [0.035] * 2, 4, point_end=False)
        K.add_tube(m.glow(("45D8FF", "FF45C7")[k]), [Vector((4.0, -1.0 - 0.3 * k, z)), Vector((W_IN + 0.4, -0.2, z + 0.4))], [0.035] * 2, 4, point_end=False)
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * 4.0, -1.15, 0.85)) @ Matrix.Diagonal((0.3, 0.3, 1.1, 1)), color=hx("#3A2A90"))
    return m


def p39():
    """Sterile Citadel: white castle gate with crenellations, side towers, scrub-brush banners."""
    m, g = zportal(39, 7901, "#FBF8FF", "#E2DAFF", "#D8D0F5", square=True, frame_r=0.65)

    def brick(co):
        row = int(co.z * 2.0)
        off = 0.5 * (row % 2)
        mortar = abs((co.z * 2.0) % 1 - 0.5) > 0.42 or abs(((co.x * 1.1 + off) % 1) - 0.5) > 0.45
        return hx("#CFC2FF") if mortar else None
    recolor(m, brick)
    for k in range(7):  # crenellations
        K.add_box(m.tex, Matrix.Translation((-3.3 + k * 1.1, 0.0, H_COL + 3.6)) @ Matrix.Diagonal((0.62, 1.2, 0.6, 1)), color=hx("#F4F0FF"))
    for s in (-1, 1):  # side towers with cone roofs
        b = Vector((s * (W_IN + 0.85), 0.35, 0.6))
        K.add_cone(m.tex, Matrix.Translation(b), 0.62, 0.6, 6.8, 16, color=hx("#F4F0FF"))
        for k in range(4):
            K.add_box(m.tex, Matrix.Translation(b + Vector((0, -0.55, 1.6 + k * 1.4))) @ Matrix.Diagonal((0.18, 0.12, 0.45, 1)), color=hx("#7A6BD8"))
        K.add_cone(m.tex, Matrix.Translation(b + UP * 6.8), 0.72, 0.0, 1.6, 16, color=lambda t: mix(hx("#FF5A45"), hx("#FF9A7A"), t))
        K.add_tube(m.tex, [b + UP * 8.3, b + UP * 9.1], [0.03, 0.03], 4, color=lambda t: hx("#FFE68A"), point_end=False)
        K.add_box(m.tex, Matrix.Translation(b + Vector((0, 0.25, 8.95))) @ Matrix.Diagonal((0.04, 0.5, 0.3, 1)), color=hx("#FF5A45"))
    # scrub-brush banners hanging on the pillar fronts
    for s in (-1, 1):
        c = Vector((s * W_IN, -0.72, 5.8))
        K.add_box(m.tex, Matrix.Translation(c) @ Matrix.Diagonal((1.15, 0.06, 2.6, 1)), color=hx("#FF5A45"))
        K.add_cone(m.tex, K.frame(c + Vector((0, 0, -1.3)), -UP), 0.58, 0.0, 0.5, 4, color=hx("#FF5A45"), smooth=False)
        K.add_box(m.tex, Matrix.Translation(c + Vector((0, 0, 1.33))) @ Matrix.Diagonal((1.3, 0.12, 0.12, 1)), color=hx("#FFE68A"))
        K.add_box(m.tex, Matrix.Translation(c + Vector((0, -0.05, 0.25))) @ Matrix.Diagonal((0.7, 0.05, 0.32, 1)), color=hx("#FFFFFF"))
        for j in range(6):
            K.add_box(m.tex, Matrix.Translation(c + Vector((-0.28 + j * 0.11, -0.06, -0.1))) @ Matrix.Diagonal((0.05, 0.04, 0.4, 1)), color=hx("#FFE68A"))
        K.add_box(m.tex, Matrix.Translation(c + Vector((0, -0.05, 0.62))) @ Matrix.Diagonal((0.12, 0.04, 0.5, 1)), color=hx("#FFFFFF"))
    return m


def p40():
    """Queen Cleanser's Throne: polished crystal arch with gold bands, crown, halo rings."""
    m, g = zportal(40, 8001, "#EEE6FF", "#FFFFFF", "#D8CCFF", frame_r=0.85)
    recolor(m, lambda co: hx("#FFC93C") if int(co.z * 1.2 + abs(co.x) * 0.4) % 4 == 0 else mix(hx("#E2D6FF"), WHITE, 0.5 + 0.5 * math.sin(co.x * 5 + co.z * 4)))
    rnd = random.Random(8002)
    for k, (p, n) in enumerate(K.surface_points(m.tex, 26, 8003, lambda p, n: on_frame(m, p) and n.y > -0.95 and abs(p.x) > 1.2)):
        K.crystal(m.glass(("D8C8FF", "C8F5FF", "FFD8F5")[k % 3], 0.65), p - n * 0.1, n + UP * 0.5, 0.5 + rnd.random() * 0.7, 0.14, seg=6)
    crown(m, Vector((0, -0.2, m._top + 0.75)), 0.85, 1.2, spikes=10, gems=("FFE945", "C8A8FF", "7CFFE0", "FF7AD8"), big_gem="FFE945")
    for k, r in enumerate((1.45, 1.75)):
        K.ring_tube(m.glow(("FFE945", "E0CCFF")[k]), Vector((0, 0.35, m._top + 1.35)), FWD, r, 0.06, 40, 4)
    # throne armrests at the base
    for s in (-1, 1):
        b = Vector((s * (W_IN + 0.95), -0.6, 0.6))
        K.add_box(m.tex, Matrix.Translation(b + UP * 0.55) @ Matrix.Diagonal((0.9, 1.6, 1.1, 1)), color=hx("#E2D6FF"))
        K.add_box(m.tex, Matrix.Translation(b + UP * 1.15) @ Matrix.Diagonal((1.05, 1.75, 0.15, 1)), color=hx("#FFC93C"))
        K.crystal(m.glow(("FF7AD8", "7CFFE0")[s > 0]), b + Vector((0, -0.5, 1.25)), UP, 0.9, 0.2, seg=6)
    for k, d2 in enumerate(fib_dirs(18, 8004, 0.3)):
        K.star_shape(m.glow("FFFFFF" if k % 3 else "FFF38A"), Vector((d2.x * 4.6, -1.0, m._cz + d2.z * 5.6)), FWD, 0.22 + 0.1 * (k % 2))
    return m


SLUGS = {
    21: "crash_crater", 22: "suds_swamp", 23: "bleach_falls", 24: "bubble_reef", 25: "sponge_jungle",
    26: "mop_marsh", 27: "citrus_grove", 28: "wax_peaks", 29: "rinse_river", 30: "sanitizer_dunes",
    31: "steam_springs", 32: "filter_forest", 33: "squeegee_glassworks", 34: "chrome_canyon", 35: "ion_storm_plains",
    36: "antiseptic_abyss", 37: "plasma_fields", 38: "laser_maze", 39: "sterile_citadel", 40: "queen_cleansers_throne",
}
FNS = {21: p21, 22: p22, 23: p23, 24: p24, 25: p25, 26: p26, 27: p27, 28: p28, 29: p29, 30: p30,
       31: p31, 32: p32, 33: p33, 34: p34, 35: p35, 36: p36, 37: p37, 38: p38, 39: p39, 40: p40}
PORTAL_IDS = [f"zone_{z}_{SLUGS[z]}_portal" for z in range(21, 41)]
ASSETS = [(pid, P._named(FNS[z], pid)) for z, pid in zip(range(21, 41), PORTAL_IDS)]
