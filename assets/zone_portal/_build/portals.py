# portals.py - the 20 zone portals. Same footprint for every portal (8.6 wide, ~12 tall,
# hub row spacing is 10 studs) so the row stays tidy; each has its own themed arch,
# a swirling vortex in the zone colour and the zone number in glowing digits on the
# keystone. Face = -Y = LookVector (the side players walk into). Pivot at the centre.
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/zone_portal/_build --module portals --out <dir> --tex 1024 --budget 14000

import math
import os
import random
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "spore", "_build"))
import moldkit as K  # noqa: E402
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from designs_rest import fib_dirs, puffs, orbit_points, drip, crown, snowflake, branch  # noqa: E402
from spores_a import float_spores, sporangium  # noqa: E402

UP = Vector((0, 0, 1))
FWD = Vector((0, -1, 0))
W_IN = 3.0    # half inner width of the opening
H_COL = 6.2   # height where the arch starts
SEG7 = {  # a b c d e f g
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
    "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}


def arch_path(n=40, inset=0.0):
    w = W_IN + inset
    pts = [Vector((-w, 0, 0.6)), Vector((-w, 0, H_COL * 0.5))]
    for k in range(n + 1):
        a = math.pi - math.pi * k / n
        pts.append(Vector((math.cos(a) * w, 0, H_COL + math.sin(a) * w * 1.05)))
    pts += [Vector((w, 0, H_COL * 0.5)), Vector((w, 0, 0.6))]
    return pts


def digit(bm, ch, c, h, t, n=FWD):
    """Seven-segment digit centred at c, height h, segment thickness t, facing n."""
    w = h * 0.55
    segs = {
        "a": ((0, h / 2), (w, t)), "g": ((0, 0), (w, t)), "d": ((0, -h / 2), (w, t)),
        "f": ((-w / 2, h / 4), (t, h / 2)), "b": ((w / 2, h / 4), (t, h / 2)),
        "e": ((-w / 2, -h / 4), (t, h / 2)), "c": ((w / 2, -h / 4), (t, h / 2)),
    }
    for s in SEG7[ch]:
        (x, z), (sx, sz) = segs[s]
        K.add_box(bm, Matrix.Translation(c + Vector((x, 0, z))) @ Matrix.Diagonal((sx, t * 0.6, sz, 1)))


def number(m, zone, c, h, hexc):
    s = str(zone)
    gap = h * 0.75
    x0 = -(len(s) - 1) * gap / 2
    for i, ch in enumerate(s):
        digit(m.glow(hexc), ch, c + Vector((x0 + i * gap, 0, 0)), h, h * 0.16)


def portal(zone, seed, frame_col, frame_col2, vortex, vortex2, glow, base_col=hx("#6E737A"), frame_r=0.5, square=False):
    m = K.Mold(f"zone_{zone:02d}_portal", seed)
    m.size = 12.4
    m.max_x = 9.4
    m.budget = 14000
    m.detail = {"scale": 6.0, "strength": 0.2, "speck": "#FFFFFF", "speck_scale": 30.0, "speck_amt": 0.05}
    # steps
    for k, (w, d, h) in enumerate(((8.6, 2.6, 0.3), (7.8, 2.0, 0.3))):
        K.add_box(m.tex, Matrix.Translation((0, -0.2 * k, 0.15 + 0.3 * k)) @ Matrix.Diagonal((w, d, h, 1)), color=shade(base_col, 1.0 + 0.12 * k))
    K.add_box(m.glow(glow), Matrix.Translation((0, -1.31, 0.15)) @ Matrix.Diagonal((8.4, 0.02, 0.06, 1)))
    # frame
    pts = arch_path()
    if square:
        pts = [Vector((-W_IN, 0, 0.6)), Vector((-W_IN, 0, H_COL + 2.6)), Vector((W_IN, 0, H_COL + 2.6)), Vector((W_IN, 0, 0.6))]
        for a, b in zip(pts, pts[1:]):
            K.add_box(m.tex, Matrix.Translation((a + b) / 2) @ Matrix.Diagonal((abs(b.x - a.x) + frame_r * 2, frame_r * 2, abs(b.z - a.z) + frame_r * 2, 1)), color=frame_col)
    else:
        K.add_tube(m.tex, pts, [frame_r] * len(pts), 12, color=lambda t: mix(frame_col, frame_col2, 0.5 + 0.5 * math.sin(t * 20)), cap_start=True, point_end=False)
        K.add_tube(m.glow(glow), [p + Vector((0, -frame_r * 0.9, 0)) for p in arch_path(40, -frame_r * 0.9)], [0.06] * len(pts), 5, cap_start=False, point_end=False)
    # vortex: layered glass discs + spiral arms + rings
    top = H_COL + 3.15 if not square else H_COL + 2.6
    cz = (0.6 + top) / 2
    sz = (top - 0.6) / 2

    def disc(bm, r_scale, y):
        K.add_uvs(bm, Matrix.Translation((0, y, cz)) @ Matrix.Diagonal((W_IN * r_scale, 0.05, sz * r_scale, 1)), 32, 16, 1.0)

    disc(m.glass(vortex, 0.55), 0.98, 0.0)
    disc(m.glass(vortex2, 0.4), 0.7, -0.08)
    for arm in range(5):
        spts = []
        for i in range(30):
            t = i / 29
            a = arm * 2 * math.pi / 5 + t * 4.2
            spts.append(Vector((math.cos(a) * W_IN * 0.92 * (1 - t), -0.12 - 0.05 * t, cz + math.sin(a) * sz * 0.92 * (1 - t))))
        K.add_tube(m.glow(glow if arm % 2 else vortex2), spts, [0.09 * (1 - 0.7 * i / 29) for i in range(30)], 5, point_end=True)
    for k, s in enumerate((0.85, 0.6, 0.35)):
        rpts = [Vector((math.cos(2 * math.pi * i / 48) * W_IN * s, -0.06, cz + math.sin(2 * math.pi * i / 48) * sz * s)) for i in range(49)]
        K.add_tube(m.glow(glow), rpts, [0.03] * 49, 4, cap_start=False, point_end=False)
    K.add_uvs(m.glow("FFFFFF"), Matrix.Translation((0, -0.2, cz)) @ Matrix.Diagonal((0.5, 0.1, 0.5, 1)), 16, 8, 1.0)
    # keystone plaque with the zone number
    kc = Vector((0, -frame_r * 0.6, top + (0.0 if square else 0.05)))
    K.add_box(m.tex, Matrix.Translation(kc) @ Matrix.Diagonal((1.7, 0.5, 1.25, 1)), color=frame_col2)
    K.add_box(m.tex, Matrix.Translation(kc + Vector((0, -0.2, 0))) @ Matrix.Diagonal((1.45, 0.2, 1.0, 1)), color=hx("#14121A"))
    number(m, zone, kc + Vector((0, -0.33, 0)), 0.72, glow)
    float_spores(m, glow, 14, (0, -0.6, cz), 4.0, seed + 1, 0.06, 0.12)
    m._cz, m._top, m.glow_hex = cz, top, glow
    return m


def deco(v, m):
    """True for frame verts that themed recolouring may touch (not the steps or keystone)."""
    return v.co.z > 0.65 and not (abs(v.co.x) < 0.95 and v.co.z > m._top - 0.75 and v.co.y < 0.3)


def pillars_tops(m):
    return [Vector((s * W_IN, 0, H_COL * 0.5)) for s in (-1, 1)]


# ------------------------------------------------------------- the zones ---
def p01():
    m = portal(1, 3101, hx("#B8722C"), hx("#E3A85A"), "7CFF6B", "C8FFB0", "9CFF4A", base_col=hx("#8A6A4A"), frame_r=0.6)
    # moldy toast slices on the pillars, fuzz all along the crust
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.1, 1.2)) @ Matrix.Rotation(s * 0.2, 4, "Y") @ Matrix.Diagonal((1.3, 0.25, 1.3, 1)), color=hx("#E8C27A"))
        K.ring_tube(m.tex, Vector((s * W_IN, -0.25, 1.2)), FWD, 0.62, 0.08, 24, 5, color=hx("#9A5A22"))
    puffs(m, m.tex, 160, 3102, lambda p, n: n.z > 0.1 and p.z > 1.5 and abs(p.y) < 1.0, 0.08, 0.22, lambda p, k: mix(hx("#3FAE5A"), hx("#D8FFC8"), k), big=0.18)
    for i, (p, n) in enumerate(K.surface_points(m.tex, 10, 3103, lambda p, n: n.z > 0.5 and p.z > 6.5)):
        sporangium(m.tex, p, n, 0.7, hx("#E0F5C8"), hx("#8FE08A"), r=0.05, hr=0.16)
    return m


def p02():
    m = portal(2, 3201, hx("#F2F6FA"), hx("#C9D6E2"), "8FE6FF", "E0FAFF", "BDF4FF", base_col=hx("#B9C8D6"), square=True, frame_r=0.55)
    # fridge door handle, magnets, icicles, frost
    K.add_tube(m.tex, [Vector((W_IN + 0.75, -0.3, 3.0)), Vector((W_IN + 0.85, -0.4, 4.0)), Vector((W_IN + 0.75, -0.3, 5.0))], [0.12] * 3, 8, color=lambda t: hx("#9AA3AE"), point_end=False)
    for k, (x, z, c) in enumerate(((-W_IN - 0.1, 7.5, "#E53935"), (-W_IN, 4.6, "#FFD54A"), (W_IN, 7.0, "#43A047"), (0.9, H_COL + 2.7, "#1E88E5"))):
        K.add_ico(m.tex, Matrix.Translation((x, -0.62, z)), 1, 0.25, color=hx(c))
    for k in range(14):
        x = -W_IN + k * (2 * W_IN / 13)
        K.add_cone(m.glass("E0F8FF", 0.7), K.frame(Vector((x, -0.3, H_COL + 2.05)), -UP), 0.12, 0.0, 0.4 + 0.3 * (k % 3), 6, smooth=False)
    for k in range(6):
        K.add_box(m.glass("DFF6FF", 0.65), Matrix.Translation((math.cos(k) * 3.6, -0.8, 0.85 + (k % 2) * 0.4)) @ Matrix.Rotation(k, 4, "Z") @ Matrix.Scale(0.45, 4))
    for p in orbit_points(Vector((0, -0.8, m._cz)), FWD, 4.2, 6, 0.3):
        snowflake(m.glow("FFFFFF"), p, FWD, 0.35, 0.05)
    return m


def p03():
    m = portal(3, 3301, hx("#FFFFFF"), hx("#4DD0E1"), "4DD0E1", "D0FAFF", "7FF8FF", base_col=hx("#E0F2F1"), frame_r=0.6)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:  # tile checker on the frame
        if deco(v, m):
            c = hx("#FFFFFF") if (int(v.co.x * 2.5 + 50) + int(v.co.z * 2.5)) % 2 else hx("#4DD0E1")
            v[lay] = (*K.lin(c), 1.0)
    # rubber duck on top, shower head, bubbles
    d = Vector((0, -0.2, m._top + 1.05))
    K.add_ico(m.tex, Matrix.Translation(d) @ Matrix.Diagonal((1.2, 1.0, 0.8, 1)), 2, 0.6, color=hx("#FFD600"))
    K.add_ico(m.tex, Matrix.Translation(d + Vector((0.4, -0.2, 0.55))), 2, 0.38, color=hx("#FFD600"))
    K.add_cone(m.tex, K.frame(d + Vector((0.5, -0.55, 0.5)), Vector((0.2, -1, 0))), 0.15, 0.05, 0.3, 8, color=hx("#FF8F00"))
    K.add_ico(m.tex, Matrix.Translation(d + Vector((0.3, -0.5, 0.65))), 1, 0.07, color=hx("#111111"))
    K.add_tube(m.tex, [Vector((-W_IN - 0.4, 0, 8.5)), Vector((-W_IN + 0.6, -0.8, 9.0)), Vector((-W_IN + 1.2, -1.3, 8.6))], [0.1] * 3, 8, color=lambda t: hx("#B0BEC5"), point_end=False)
    K.add_cone(m.tex, K.frame(Vector((-W_IN + 1.2, -1.3, 8.6)), -UP), 0.3, 0.45, 0.2, 16, color=hx("#B0BEC5"))
    for k, d2 in enumerate(fib_dirs(16, 3302, 0.3)):
        p = Vector((d2.x * 4.2, -1.0 + d2.y * 0.6, m._cz + d2.z * 5.0))
        K.add_uvs(m.glass("E6F7FF", 0.35), Matrix.Translation(p), 14, 8, 0.2 + 0.1 * (k % 3))
    return m


def p04():
    m = portal(4, 3401, hx("#B0BEC5"), hx("#ECEFF1"), "2979FF", "E8F0FF", "82B1FF", base_col=hx("#90A4AE"), frame_r=0.7)
    # washing machine porthole: extra chrome ring + bolts, socks on a line
    c = Vector((0, -0.3, m._cz))
    for k in range(12):
        a = 2 * math.pi * k / 12
        K.add_ico(m.tex, Matrix.Translation(c + Vector((math.cos(a) * (W_IN + 0.25), -0.4, math.sin(a) * ((m._top - 0.6) / 2 + 0.25)))), 1, 0.13, color=hx("#455A64"))
    line = [Vector((-W_IN - 0.6, -0.8, 9.2)), Vector((0, -1.0, 8.6)), Vector((W_IN + 0.6, -0.8, 9.2))]
    K.add_tube(m.tex, line, [0.03] * 3, 5, color=lambda t: hx("#ECEFF1"), point_end=False)
    for k, (x, col) in enumerate(((-2.4, "#E53935"), (-1.0, "#FFD54A"), (1.2, "#43A047"), (2.5, "#AB47BC"))):
        z = 9.0 - 0.4 * (1 - abs(x) / 3)
        K.add_tube(m.tex, [Vector((x, -0.95, z)), Vector((x, -0.95, z - 0.9)), Vector((x + 0.35, -0.95, z - 1.1))], [0.17, 0.16, 0.14], 8, color=lambda t, cc=col: hx(cc), point_end=False)
    for i in range(6):
        b = Vector((math.sin(i) * 3.3, -0.6, 0.8))
        K.add_tube(m.glass("FFFFFF", 0.3), [b + Vector((0.1 * math.sin(j + i), 0, j * 0.6)) for j in range(5)], [0.12 + 0.08 * j for j in range(5)], 8)
    return m


def p05():
    m = portal(5, 3501, hx("#8D3B2B"), hx("#B5543F"), "9575CD", "E1D4FF", "B39DDB", base_col=hx("#5D4037"), frame_r=0.65)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:  # bricks
        if deco(v, m):
            row = int(v.co.z * 2.2)
            off = 0.5 * (row % 2)
            mortar = (abs((v.co.z * 2.2) % 1 - 0.5) > 0.42) or (abs(((v.co.x * 1.2 + off) % 1) - 0.5) > 0.44)
            if mortar:
                v[lay] = (*K.lin(hx("#BCAAA4")), 1.0)
    # cobwebs, hanging lantern, pipe
    for s in (-1, 1):
        c = Vector((s * (W_IN - 0.2), -0.7, H_COL + 2.2))
        for k in range(5):
            a = math.pi * (0.5 + s * 0.5) + s * (-0.2 - k * 0.3)
            K.add_tube(m.glass("FFFFFF", 0.6), [c, c + Vector((math.cos(a) * 1.6 * s * -1 if False else math.cos(a) * 1.6, 0, -abs(math.sin(a)) * 1.6))], [0.015, 0.015], 3, point_end=False)
        for r in (0.5, 1.0, 1.4):
            pts = [c + Vector((-s * math.sin(t) * r, 0, -math.cos(t) * r)) for t in (0.2, 0.6, 1.0, 1.4)]
            K.add_tube(m.glass("FFFFFF", 0.6), pts, [0.012] * 4, 3, point_end=False)
    lan = Vector((W_IN + 1.1, -0.8, 7.0))
    K.add_tube(m.tex, [Vector((W_IN + 0.5, -0.2, 8.2)), Vector((W_IN + 1.1, -0.8, 8.2)), lan + UP * 0.5], [0.04] * 3, 5, color=lambda t: hx("#3E2723"), point_end=False)
    K.add_box(m.tex, Matrix.Translation(lan) @ Matrix.Diagonal((0.5, 0.5, 0.7, 1)), color=hx("#3E2723"))
    K.add_ico(m.glow("FFB74D"), Matrix.Translation(lan), 1, 0.2)
    K.add_tube(m.tex, [Vector((-W_IN - 1.0, 0.3, 0.6)), Vector((-W_IN - 1.0, 0.3, 8.5)), Vector((-W_IN + 0.5, 0.3, 9.6))], [0.2] * 3, 10, color=lambda t: hx("#6D4C41"), point_end=False)
    return m


def p06():
    m = portal(6, 3601, hx("#8D6E63"), hx("#BCAAA4"), "FFB300", "FFF3C4", "FFD54F", base_col=hx("#6D4C41"), square=True, frame_r=0.55)
    # attic beams, round window, stacked boxes, a teddy
    K.add_box(m.tex, Matrix.Translation((0, 0.2, H_COL + 3.4)) @ Matrix.Diagonal((9.0, 0.6, 0.4, 1)), color=hx("#6D4C41"))
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * 2.5, 0.2, H_COL + 3.9)) @ Matrix.Rotation(-s * 0.5, 4, "Y") @ Matrix.Diagonal((5.2, 0.5, 0.35, 1)), color=hx("#795548"))
    for k, (x, z, w) in enumerate(((-W_IN - 1.0, 0.95, 1.2), (-W_IN - 1.0, 2.05, 0.95), (W_IN + 1.0, 0.95, 1.1))):
        K.add_box(m.tex, Matrix.Translation((x, -0.4, z)) @ Matrix.Rotation(k * 0.2, 4, "Z") @ Matrix.Scale(w, 4), color=hx("#C8A26A"))
        K.add_box(m.tex, Matrix.Translation((x, -0.4 - w / 2, z)) @ Matrix.Diagonal((w * 0.9, 0.02, 0.12, 1)), color=hx("#A1887F"))
    t = Vector((W_IN + 1.0, -0.6, 2.05))
    K.add_ico(m.tex, Matrix.Translation(t), 2, 0.42, color=hx("#A1662F"))
    K.add_ico(m.tex, Matrix.Translation(t + UP * 0.6), 2, 0.32, color=hx("#A1662F"))
    for s in (-1, 1):
        K.add_ico(m.tex, Matrix.Translation(t + Vector((s * 0.25, 0, 0.88))), 1, 0.12, color=hx("#A1662F"))
    K.ring_tube(m.tex, Vector((0, 0.35, m._top + 0.9)), FWD, 0.55, 0.1, 24, 6, color=hx("#5D4037"))
    K.add_uvs(m.glow("FFE0A0"), Matrix.Translation((0, 0.35, m._top + 0.9)) @ Matrix.Diagonal((0.5, 0.05, 0.5, 1)), 16, 6, 1.0)
    return m


def p07():
    m = portal(7, 3701, hx("#455A64"), hx("#FFC400"), "FF6D00", "FFE0B2", "FF9E40", base_col=hx("#546E7A"), square=True, frame_r=0.55)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:  # hazard stripes on the girders
        if deco(v, m) and abs(v.co.y) < 0.6:
            if int((v.co.x + v.co.z) * 1.6 + 100) % 2:
                v[lay] = (*K.lin(hx("#FFC400")), 1.0)
            else:
                v[lay] = (*K.lin(hx("#212121")), 1.0)
    # tires stack, wrench, warning beacons
    for k in range(3):
        K.ring_tube(m.tex, Vector((-W_IN - 1.0, -0.3, 0.75 + k * 0.5)), UP, 0.5, 0.22, 24, 8, color=hx("#212121"))
    K.add_box(m.tex, Matrix.Translation((W_IN + 1.0, -0.4, 2.0)) @ Matrix.Rotation(0.4, 4, "Y") @ Matrix.Diagonal((0.25, 0.1, 2.4, 1)), color=hx("#B0BEC5"))
    K.ring_tube(m.tex, Vector((W_IN + 1.45, -0.4, 3.1)), FWD, 0.3, 0.1, 16, 5, color=hx("#B0BEC5"))
    for s in (-1, 1):
        K.add_uvs(m.glow("FF6D00"), Matrix.Translation((s * W_IN, -0.2, H_COL + 3.3)) @ Matrix.Diagonal((1, 1, 1.3, 1)), 12, 8, 0.25)
    return m


def p08():
    m = portal(8, 3801, hx("#2E7D32"), hx("#66BB6A"), "AEEA00", "F4FF81", "C6FF00", base_col=hx("#6D8B4A"), frame_r=0.75)
    puffs(m, m.tex, 220, 3802, lambda p, n: p.z > 0.8, 0.15, 0.35, lambda p, k: mix(hx("#1B5E20"), hx("#7CB342"), k), big=0.25)
    rnd = random.Random(3803)
    for k, (p, n) in enumerate(K.surface_points(m.tex, 26, 3804, lambda p, n: p.y < -0.3 and p.z > 1.0)):
        col = ("FF4081", "FFEB3B", "FFFFFF", "E040FB")[k % 4]
        for j in range(5):
            a = 2 * math.pi * j / 5
            K.add_ico(m.tex, Matrix.Translation(p + n * 0.15 + Vector((math.cos(a) * 0.12, 0, math.sin(a) * 0.12))), 1, 0.09, color=hx("#" + col))
        K.add_ico(m.glow("FFEB3B"), Matrix.Translation(p + n * 0.2), 0, 0.06)
    # garden gnome + sprinkler
    g = Vector((W_IN + 1.1, -0.6, 0.9))
    K.add_ico(m.tex, Matrix.Translation(g), 2, 0.4, color=hx("#1E88E5"))
    K.add_ico(m.tex, Matrix.Translation(g + UP * 0.55), 2, 0.25, color=hx("#FFCCBC"))
    K.add_cone(m.tex, Matrix.Translation(g + UP * 0.7), 0.3, 0.0, 0.8, 12, color=hx("#E53935"))
    K.add_cone(m.tex, K.frame(g + Vector((0, -0.2, 0.35)), Vector((0, -0.3, -1))), 0.2, 0.0, 0.5, 10, color=hx("#FFFFFF"))
    return m


def p09():
    m = portal(9, 3901, hx("#78909C"), hx("#B0BEC5"), "1DE9B6", "C8FFF4", "64FFDA", base_col=hx("#607D8B"), frame_r=0.7)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:  # cobbled river stone
        if deco(v, m):
            d0, d1, _ = cells(v.co * 1.6, 9)
            v[lay] = (*K.lin(mix(hx("#78909C"), hx("#455A64"), sstep(0.08, 0.0, d1 - d0))), 1.0)
    # pond at the base with lily pads, reeds, a frog
    K.add_cone(m.glass("4DD0E1", 0.55), Matrix.Translation((0, -1.6, 0.05)), 4.2, 4.2, 0.05, 40)
    for k in range(6):
        a = math.pi * (1.1 + 0.8 * k / 5)
        p = Vector((math.cos(a) * 3.0, -1.6 + math.sin(a) * 0.8 - 0.5, 0.12))
        K.add_cone(m.tex, K.frame(p, UP, twist=k), 0.55, 0.55, 0.04, 20, color=hx("#43A047"))
        if k % 2:
            for j in range(6):
                K.add_cone(m.tex, K.frame(p + UP * 0.05, Vector((math.cos(j), math.sin(j), 1.5)), scale=(1, 0.4, 1)), 0.1, 0.0, 0.3, 6, color=hx("#F8BBD0"))
    for s in (-1, 1):
        for k in range(5):
            b = Vector((s * (W_IN + 0.9 + 0.15 * k), -0.4 + 0.1 * k, 0.6))
            top = b + Vector((s * 0.2, 0, 1.8 + 0.5 * (k % 2)))
            K.add_tube(m.tex, [b, top], [0.05, 0.03], 5, color=lambda t: hx("#689F38"))
            if k % 2:
                K.add_tube(m.tex, [top - UP * 0.6, top - UP * 0.1], [0.1, 0.1], 6, color=lambda t: hx("#6D4C41"), point_end=False)
    f = Vector((-2.6, -2.0, 0.25))
    K.add_ico(m.tex, Matrix.Translation(f) @ Matrix.Diagonal((1.2, 1, 0.8, 1)), 2, 0.3, color=hx("#7CB342"))
    for s in (-1, 1):
        K.add_ico(m.tex, Matrix.Translation(f + Vector((s * 0.15, -0.15, 0.25))), 1, 0.1, color=hx("#FFFFFF"))
    return m


def p10():
    m = portal(10, 4001, hx("#FFFFFF"), hx("#E53935"), "FFEA00", "FFFDE7", "FFD600", base_col=hx("#424242"), frame_r=0.55, square=True)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:
        if deco(v, m):
            v[lay] = (*K.lin(hx("#FFFFFF") if int((v.co.x - v.co.z) * 1.4 + 100) % 2 else hx("#E53935")), 1.0)
    # traffic lights on both sides, cones, road markings
    for s in (-1, 1):
        b = Vector((s * (W_IN + 1.1), -0.2, 0.6))
        K.add_tube(m.tex, [b, b + UP * 6.5], [0.1, 0.1], 8, color=lambda t: hx("#424242"), point_end=False)
        box = b + UP * 6.6
        K.add_box(m.tex, Matrix.Translation(box) @ Matrix.Diagonal((0.6, 0.5, 1.5, 1)), color=hx("#212121"))
        for k, c in enumerate(("FF1744", "FFEA00", "00E676")):
            K.add_uvs(m.glow(c), Matrix.Translation(box + Vector((0, -0.26, 0.45 - k * 0.45))) @ Matrix.Diagonal((0.17, 0.04, 0.17, 1)), 12, 6, 1.0)
        K.add_cone(m.tex, Matrix.Translation((s * (W_IN + 0.3), -1.7, 0.6)), 0.35, 0.05, 1.0, 12, color=lambda t: hx("#FF6D00") if int(t * 4) % 2 == 0 else hx("#FFFFFF"))
    for k in range(4):
        K.add_box(m.tex, Matrix.Translation((-3 + k * 2, -1.31, 0.32)) @ Matrix.Diagonal((1.0, 0.02, 0.08, 1)), color=hx("#FFFFFF"))
    return m


def p11():
    m = portal(11, 4101, hx("#1565C0"), hx("#42A5F5"), "FF7043", "FFE0D6", "FF8A65", base_col=hx("#B0BEC5"), square=True, frame_r=0.6)
    # lockers as pillars, apple, chalkboard plaque, food tray
    for s in (-1, 1):
        for k in range(3):
            K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.62, 1.6 + k * 2.4)) @ Matrix.Diagonal((0.9, 0.04, 2.1, 1)), color=hx("#1976D2"))
            for j in range(4):
                K.add_box(m.tex, Matrix.Translation((s * W_IN, -0.66, 2.3 + k * 2.4 - j * 0.12)) @ Matrix.Diagonal((0.6, 0.02, 0.04, 1)), color=hx("#0D47A1"))
    a = Vector((0, -0.4, m._top + 1.2))
    K.add_ico(m.tex, Matrix.Translation(a), 2, 0.6, color=hx("#E53935"))
    K.add_tube(m.tex, [a + UP * 0.5, a + Vector((0.08, 0, 0.85))], [0.05, 0.04], 5, color=lambda t: hx("#5D4037"), point_end=False)
    K.add_cone(m.tex, K.frame(a + Vector((0.15, 0, 0.75)), Vector((1, 0, 0.5)), scale=(1, 0.3, 1)), 0.18, 0.0, 0.45, 8, color=hx("#43A047"))
    t = Vector((-W_IN - 1.0, -0.6, 1.6))
    K.add_box(m.tex, Matrix.Translation(t) @ Matrix.Rotation(-0.4, 4, "X") @ Matrix.Diagonal((1.4, 1.0, 0.08, 1)), color=hx("#FF8A65"))
    for k, c in enumerate(("#FFEB3B", "#8BC34A", "#FFFFFF")):
        K.add_ico(m.tex, Matrix.Translation(t + Vector((-0.4 + k * 0.4, -0.1, 0.15))), 1, 0.17, color=hx(c))
    return m


def p12():
    m = portal(12, 4201, hx("#ECEFF1"), hx("#FF4081"), "FF4081", "FFE0F0", "FF80AB", base_col=hx("#CFD8DC"), square=True, frame_r=0.55)
    # shelf pillars stocked with products, neon OPEN sign, shopping cart
    rnd = random.Random(4202)
    for s in (-1, 1):
        for k in range(4):
            z = 1.4 + k * 1.9
            K.add_box(m.tex, Matrix.Translation((s * (W_IN + 0.9), -0.2, z - 0.5)) @ Matrix.Diagonal((1.2, 1.0, 0.06, 1)), color=hx("#B0BEC5"))
            for j in range(3):
                c = ("#E53935", "#FFD54A", "#43A047", "#1E88E5", "#AB47BC")[rnd.randrange(5)]
                K.add_box(m.tex, Matrix.Translation((s * (W_IN + 0.9) - 0.4 + j * 0.4, -0.4, z - 0.15)) @ Matrix.Diagonal((0.3, 0.3, 0.6, 1)), color=hx(c))
    K.add_box(m.tex, Matrix.Translation((0, -0.4, m._top + 1.25)) @ Matrix.Diagonal((3.2, 0.2, 0.95, 1)), color=hx("#212121"))
    K.ring_tube(m.glow("FF4081"), Vector((0, -0.52, m._top + 1.25)), FWD, 0.35, 0.05, 20, 4)
    for k, x in enumerate((-1.0, 0.0, 1.0)):
        K.add_box(m.glow(("FFEA00", "00E5FF", "FF4081")[k]), Matrix.Translation((x, -0.52, m._top + 1.25)) @ Matrix.Diagonal((0.5, 0.03, 0.5, 1)))
    cart = Vector((0, -2.0, 0.8))
    for s in (-1, 1):
        for t in (-0.4, 0.4):
            K.add_cone(m.tex, K.frame(Vector((s * 0.5 + 2.4, -2.0 + t, 0.4)), Vector((1, 0, 0))), 0.1, 0.1, 0.06, 10, color=hx("#212121"))
    for k in range(5):
        K.add_box(m.tex, Matrix.Translation((2.4, -2.0, 0.65 + k * 0.15)) @ Matrix.Diagonal((1.2, 1.1, 0.03, 1)), color=hx("#B0BEC5"))
    return m


def p13():
    m = portal(13, 4301, hx("#FFC928"), hx("#FFE082"), "FFEA00", "FFFDE7", "FFE57F", base_col=hx("#B08A3A"), frame_r=0.85)
    K.displace(m.tex, lambda co, n: -0.25 * sstep(0.22, 0.12, cells(co * 0.9, 4)[0]) if co.z > 0.7 else 0.0)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:
        if deco(v, m) and cells(v.co * 0.9, 4)[0] < 0.18:
            v[lay] = (*K.lin(hx("#D9A21B")), 1.0)
    # gears + conveyor belt at the base
    for k, (x, z, r) in enumerate(((-W_IN - 0.9, 8.0, 0.8), (W_IN + 0.9, 7.2, 0.6), (W_IN + 1.0, 8.4, 0.4))):
        c = Vector((x, 0.0, z))
        K.add_cone(m.tex, K.frame(c, FWD), r, r, 0.2, 24, color=hx("#9E9E9E"), smooth=False)
        for j in range(10):
            a = 2 * math.pi * j / 10
            K.add_box(m.tex, Matrix.Translation(c + Vector((math.cos(a) * r, -0.1, math.sin(a) * r))) @ Matrix.Rotation(-a, 4, "Y") @ Matrix.Diagonal((0.25, 0.2, 0.2, 1)), color=hx("#9E9E9E"))
    K.add_box(m.tex, Matrix.Translation((0, -1.6, 0.4)) @ Matrix.Diagonal((8.4, 0.9, 0.25, 1)), color=hx("#424242"))
    for k in range(4):
        K.add_box(m.tex, Matrix.Translation((-3 + k * 2, -1.6, 0.68)) @ Matrix.Diagonal((0.9, 0.7, 0.3, 1)), color=hx("#FFC928"))
    return m


def p14():
    m = portal(14, 4401, hx("#E0E0E0"), hx("#00897B"), "00E676", "D7FFE9", "69F0AE", base_col=hx("#616161"), frame_r=0.7)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:  # subway tile + green stripe
        if deco(v, m):
            c = hx("#ECEFF1")
            if 4.4 < v.co.z < 5.0 or abs(v.co.z - (H_COL + 3.0)) < 0.25:
                c = hx("#00897B")
            elif abs((v.co.z * 3) % 1 - 0.5) > 0.45:
                c = hx("#9E9E9E")
            v[lay] = (*K.lin(c), 1.0)
    # rails, tunnel lights, station sign
    for x in (-0.9, 0.9):
        K.add_box(m.tex, Matrix.Translation((x, -1.0, 0.65)) @ Matrix.Diagonal((0.15, 3.5, 0.15, 1)), color=hx("#9E9E9E"))
    for k in range(4):
        K.add_box(m.tex, Matrix.Translation((0, -2.3 + k * 0.9, 0.58)) @ Matrix.Diagonal((2.4, 0.3, 0.08, 1)), color=hx("#5D4037"))
    for s in (-1, 1):
        for k in range(3):
            K.add_uvs(m.glow("FFF59D"), Matrix.Translation((s * (W_IN + 0.62), -0.2, 2.0 + k * 2.0)) @ Matrix.Diagonal((0.12, 0.2, 0.3, 1)), 10, 6, 1.0)
    K.add_box(m.tex, Matrix.Translation((0, -0.6, m._top + 1.2)) @ Matrix.Diagonal((2.8, 0.15, 0.6, 1)), color=hx("#212121"))
    K.add_ico(m.glow("00E676"), Matrix.Translation((-1.0, -0.7, m._top + 1.2)), 1, 0.2)
    return m


def p15():
    m = portal(15, 4501, hx("#FAFAFA"), hx("#C8E6C9"), "76FF03", "E6FFCC", "B2FF59", base_col=hx("#8D6E63"), frame_r=0.4)
    # glass greenhouse panes over the arch, potted plants, hanging vines
    for k in range(-3, 4):
        K.add_box(m.glass("E0FFE8", 0.3), Matrix.Translation((k * 1.25, 0.4, 9.6)) @ Matrix.Rotation(0.0, 4, "Y") @ Matrix.Diagonal((1.15, 1.5, 0.05, 1)))
        K.add_box(m.tex, Matrix.Translation((k * 1.25 + 0.6, 0.4, 9.6)) @ Matrix.Diagonal((0.08, 1.6, 0.1, 1)), color=hx("#FAFAFA"))
    for s in (-1, 1):
        p = Vector((s * (W_IN + 1.0), -0.6, 0.6))
        K.add_cone(m.tex, Matrix.Translation(p), 0.4, 0.55, 0.8, 16, color=hx("#D84315"))
        for j in range(7):
            a = 2 * math.pi * j / 7
            K.add_tube(m.tex, [p + UP * 0.8, p + UP * 1.6 + Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.3))], [0.08, 0.02], 5, color=lambda t: mix(hx("#2E7D32"), hx("#9CCC65"), t))
        K.add_ico(m.glow("FF4081"), Matrix.Translation(p + UP * 2.1), 1, 0.2)
    for k in range(8):
        x = -W_IN + k * (2 * W_IN / 7)
        top = Vector((x, -0.2, H_COL + math.sqrt(max(0.0, W_IN ** 2 - x ** 2)) * 1.05 - 0.3))
        pts = [top - UP * j * 0.4 + Vector((0.08 * math.sin(j + k), 0, 0)) for j in range(5)]
        K.add_tube(m.tex, pts, [0.05] * 5, 5, color=lambda t: hx("#43A047"))
        for p in pts[1::2]:
            K.add_cone(m.tex, K.frame(p, Vector((1, -0.5, 0.3)), scale=(1, 0.3, 1)), 0.12, 0.0, 0.25, 6, color=hx("#66BB6A"))
    return m


def p16():
    m = portal(16, 4601, hx("#37474F"), hx("#90A4AE"), "40C4FF", "E1F5FE", "80D8FF", base_col=hx("#455A64"), square=True, frame_r=0.6)
    # glass tower pillars with lit windows, antenna with blinking red light, helipad H
    for s in (-1, 1):
        for k in range(10):
            for j in range(2):
                lit = (k * 3 + j + (s > 0)) % 4 != 0
                K.add_box(m.glow("FFF59D") if lit else m.glass("80D8FF", 0.5), Matrix.Translation((s * W_IN - 0.2 + j * 0.4, -0.63, 1.3 + k * 0.78)) @ Matrix.Diagonal((0.28, 0.02, 0.5, 1)))
    K.add_tube(m.tex, [Vector((0, 0, m._top + 0.6)), Vector((0, 0, m._top + 2.4))], [0.08, 0.04], 6, color=lambda t: hx("#B0BEC5"), point_end=False)
    K.add_ico(m.glow("FF1744"), Matrix.Translation((0, 0, m._top + 2.45)), 1, 0.15)
    for k in range(3):
        K.ring_tube(m.tex, Vector((0, 0, m._top + 1.0 + k * 0.45)), UP, 0.25 - k * 0.05, 0.03, 12, 4, color=hx("#B0BEC5"))
    K.add_cone(m.tex, Matrix.Translation((0, -1.3, 0.6)), 1.1, 1.1, 0.04, 32, color=hx("#424242"))
    for x in (-0.35, 0.35):
        K.add_box(m.glow("FFEA00"), Matrix.Translation((x, -1.3, 0.66)) @ Matrix.Diagonal((0.12, 0.9, 0.02, 1)))
    K.add_box(m.glow("FFEA00"), Matrix.Translation((0, -1.3, 0.66)) @ Matrix.Diagonal((0.7, 0.12, 0.02, 1)))
    return m


def p17():
    m = portal(17, 4701, hx("#B3E5FC"), hx("#E1F5FE"), "00E5FF", "E0FFFF", "84FFFF", base_col=hx("#90A4AE"), frame_r=0.65)
    rnd = random.Random(4702)
    for k, (p, n) in enumerate(K.surface_points(m.tex, 30, 4703, lambda p, n: p.z > 1.0 and n.y > -0.95)):
        K.crystal(m.glass(("B3E5FC", "E1F5FE", "80DEEA")[k % 3], 0.65), p - n * 0.1, n + UP * 0.4, 0.6 + rnd.random() * 0.9, 0.15, seg=6)
    for s in (-1, 1):
        panel = Vector((s * (W_IN + 1.1), -0.5, 2.2))
        K.add_box(m.tex, Matrix.Translation(panel) @ Matrix.Diagonal((0.9, 0.5, 2.6, 1)), color=hx("#ECEFF1"))
        for k in range(4):
            K.add_box(m.glow(("00E5FF", "76FF03", "FF1744", "FFEA00")[k]), Matrix.Translation(panel + Vector((0, -0.26, 0.8 - k * 0.45))) @ Matrix.Diagonal((0.5, 0.02, 0.18, 1)))
    for p in orbit_points(Vector((0, -0.9, m._cz)), FWD, 4.3, 8, 0.2):
        snowflake(m.glow("FFFFFF"), p, FWD, 0.3, 0.05)
    return m


def p18():
    m = portal(18, 4801, hx("#1C1210"), hx("#3E2A22"), "FF3D00", "FFD180", "FF6E40", base_col=hx("#2A1A14"), frame_r=0.85)
    crack = lambda co: sstep(0.07, 0.0, ridge(co * 0.8, 3, 4))
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:
        if deco(v, m):
            v[lay] = (*K.lin(mix(hx("#1C1210"), hx("#FF6A00"), crack(v.co))), 1.0)
    for p, n in K.surface_points(m.tex, 1200, 4802, lambda p, n: crack(p) > 0.8 and p.z > 0.7)[:150]:
        K.add_ico(m.glow("FF7A1A"), Matrix.Translation(p + n * 0.02), 0, 0.07)
    for s in (-1, 1):
        b = Vector((s * W_IN, -0.1, H_COL + 2.0 + (0.0 if s < 0 else 0.4)))
        for layer, (hexc, L, r) in enumerate((("FF3D00", 2.2, 0.45), ("FF9100", 1.6, 0.3), ("FFE14D", 1.0, 0.18))):
            for j in range(3):
                K.add_cone(m.glow(hexc), K.frame(b + Vector((math.cos(j * 2.1) * 0.2, math.sin(j * 2.1) * 0.2, 0.3)), UP + Vector((s * 0.15, 0, 0))), r, 0.0, L, 6)
    K.add_cone(m.glow("FF6A00"), Matrix.Translation((0, -1.6, 0.31)), 3.8, 3.8, 0.03, 32)
    float_spores(m, "FFB000", 24, (0, -0.6, m._cz), 4.5, 4803, 0.05, 0.1)
    return m


def p19():
    m = portal(19, 4901, hx("#ECEFF1"), hx("#B0BEC5"), "B388FF", "F3E5FF", "D1C4E9", base_col=hx("#90A4AE"), frame_r=0.6)
    # panel lines, satellite dish, moon, star sparkles
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:
        if deco(v, m) and abs((v.co.z * 1.2) % 1 - 0.5) > 0.46:
            v[lay] = (*K.lin(hx("#607D8B")), 1.0)
    for s in (-1, 1):
        K.add_box(m.glow("7C4DFF"), Matrix.Translation((s * W_IN, -0.62, 3.0)) @ Matrix.Diagonal((0.3, 0.02, 3.4, 1)))
    d = Vector((W_IN + 0.8, 0.0, m._top + 0.4))
    K.add_tube(m.tex, [Vector((W_IN, 0, H_COL + 1.5)), d], [0.08, 0.06], 6, color=lambda t: hx("#B0BEC5"), point_end=False)
    K.add_uvs(m.tex, K.frame(d, Vector((-0.4, -1, 0.8)), scale=(0.9, 0.9, 0.3)), 20, 8, 1.0, color=hx("#ECEFF1"))
    K.add_ico(m.glow("FF1744"), Matrix.Translation(d + Vector((-0.2, -0.5, 0.5))), 1, 0.08)
    mo = Vector((-W_IN - 0.2, 0.2, m._top + 0.6))
    K.add_ico(m.tex, Matrix.Translation(mo), 3, 0.7, color=hx("#E0E0E0"))
    for k in range(5):
        K.add_uvs(m.tex, K.frame(mo + (Vector((math.cos(k * 1.3), -1, math.sin(k * 1.7))).normalized() * 0.68), Vector((math.cos(k * 1.3), -1, math.sin(k * 1.7))), scale=(0.18, 0.18, 0.04)), 10, 4, 1.0, color=hx("#9E9E9E"))
    for k, d2 in enumerate(fib_dirs(14, 4902, 0.3)):
        p = Vector((d2.x * 4.6, -0.8, m._cz + d2.z * 5.5))
        K.star_shape(m.glow("FFFFFF"), p, FWD, 0.2 + 0.1 * (k % 2))
    return m


def p20():
    m = portal(20, 5001, hx("#141018"), hx("#FFC21A"), "7C4DFF", "FF4DD2", "FFD23F", base_col=hx("#1A1024"), frame_r=0.85)
    lay = K.col_layer(m.tex)
    for v in m.tex.verts:  # black-and-gold banding
        if deco(v, m):
            v[lay] = (*K.lin(hx("#FFC21A") if int(v.co.z * 1.6 + abs(v.co.x) * 0.5) % 3 == 0 else hx("#141018")), 1.0)
    crown(m, Vector((0, -0.2, m._top + 0.75)), 0.85, 1.2, spikes=10)
    # rainbow halo arcs over the arch + orbiting planets + sparkle storm
    bands = ["FF3B3B", "FF9A1F", "FFE53B", "4DFF6A", "36D6FF", "5B6BFF", "C04DFF"]
    for b, hexc in enumerate(bands):
        r = W_IN + 1.15 - b * 0.14
        pts = [Vector((math.cos(math.pi * t / 30) * r, 0.5, H_COL + math.sin(math.pi * t / 30) * r * 1.05)) for t in range(31)]
        K.add_tube(m.glow(hexc), pts, [0.07] * 31, 5, point_end=False)
    for k, p in enumerate(orbit_points(Vector((0, -0.8, m._cz)), Vector((0, -1, 0.15)), 4.5, 6, 0.3)):
        K.add_ico(m.tex, Matrix.Translation(p), 2, 0.3 - 0.03 * (k % 3), color=hx("#" + ("FF7A1A", "4DE6FF", "B06BFF", "FFE14D", "FF4DD2", "7CFF6B")[k]))
    for k, d2 in enumerate(fib_dirs(18, 5002, 0.3)):
        p = Vector((d2.x * 4.8, -1.0, m._cz + d2.z * 5.8))
        K.star_shape(m.glow("FFFFFF" if k % 3 else "FFE36B"), p, FWD, 0.25 + 0.1 * (k % 2))
    return m


_MAN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "design", "asset_manifest.csv")
PORTAL_IDS = [l.split(",")[0] for l in open(_MAN, encoding="utf-8") if l.split(",")[1:2] == ["zone_portal"]]


def _named(fn, pid):
    def f():
        m = fn()
        m.id = pid
        return m
    return f


ASSETS = [(PORTAL_IDS[i], _named(fn, PORTAL_IDS[i])) for i, fn in enumerate([p01, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16, p17, p18, p19, p20])]
