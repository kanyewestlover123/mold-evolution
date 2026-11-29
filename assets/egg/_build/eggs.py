# eggs.py - the 3 hub eggs, each on its own pedestal. Hatch spores, so every egg is a
# spore incubator that gets more insane: Egg 1 mossy forest egg, Egg 2 crystal arcane
# egg, Egg 3 cosmic galaxy egg in a golden cage.
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/egg/_build --module eggs --out <dir> --tex 1024 --budget 16000

import math
import os
import random
import sys

import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "spore", "_build"))
import moldkit as K  # noqa: E402
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from designs_rest import fib_dirs, puffs, orbit_points, drip, crown, snowflake  # noqa: E402
from spores_a import sporangium, float_spores  # noqa: E402

UP = Vector((0, 0, 1))
FWD = Vector((0, -1, 0))


def egg_bm(r=1.0, h=1.35, sub=4, seed=0, amp=0.0, z0=0.0):
    bm = K.new_bm()
    bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1.0)
    for v in bm.verts:
        d = v.co.normalized()
        w = 1.0 - 0.2 * d.z
        k = 1.0 + (K.fbm(d * 3, 3, seed) * amp if amp else 0)
        v.co = Vector((d.x * r * w * k, d.y * r * w * k, z0 + d.z * r * h * (1.0 if d.z > 0 else 0.85)))
    for f in bm.faces:
        f.smooth = True
    bm.normal_update()
    return bm


def pedestal(m, levels, col_fn, z=0.0):
    """levels: list of (r_bottom, r_top, height, seg). Returns top z."""
    for rb, rt, h, seg in levels:
        K.add_cone(m.tex, Matrix.Translation((0, 0, z)), rb, rt, h, seg, color=lambda t, z0=z, hh=h: col_fn(z0 + t * hh), smooth=seg > 12)
        z += h
    return z


def crack_lines(m, tree, z, hexc, n=7, seed=0, amp=0.18, center=Vector((0, 0, 0))):
    rnd = random.Random(seed)
    pts = []
    for k in range(n * 4 + 1):
        a = 2 * math.pi * k / (n * 4)
        zz = z + (amp if k % 4 == 2 else -amp * 0.4 if k % 4 == 0 else 0) * (0.7 + 0.6 * rnd.random())
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), 0)), center=Vector((center.x, center.y, zz)))
        if loc is not None:
            pts.append(loc + nrm * 0.015)
    if len(pts) > 3:
        K.add_tube(m.glow(hexc), pts, [0.035] * len(pts), 5, cap_start=False, point_end=False)


# ============================================================== EGG 1 =======
def egg_01():
    m = K.Mold("egg_01", 9001)
    m.size = 6.5
    m.pivot = "center"
    m.detail = {"scale": 10.0, "strength": 0.25, "speck": "#4E3A22", "speck_scale": 40.0, "speck_amt": 0.12}
    stone1, stone2, moss1, moss2 = hx("#7B7E86"), hx("#A9ADB6"), hx("#3E8E3A"), hx("#8BD45A")
    shell1, shell2, spot = hx("#E9E0C2"), hx("#C9D99A"), hx("#5E8C3A")
    top = pedestal(m, [(1.55, 1.45, 0.35, 10), (1.3, 1.15, 0.5, 10), (1.2, 1.4, 0.25, 10)],
                   lambda z: mix(mix(stone1, stone2, sstep(-0.2, 0.5, math.sin(z * 9))), moss1, sstep(0.75, 1.05, z) * 0.6))
    egg = egg_bm(1.0, 1.35, seed=901, amp=0.02, z0=top + 1.05)
    ec = Vector((0, 0, top + 1.05))

    def shell(co, n):
        c = mix(shell1, shell2, sstep(-0.4, 0.6, fbm(co * 2, 3, 2) + (co.z - ec.z) * 0.3))
        s = sstep(0.2, 0.12, cells(co * 2.2, 5)[0])
        return mix(c, mix(spot, moss1, sstep(-0.2, 0.3, fbm(co * 6, 2, 4))), s * 0.9)

    K.paint(egg, shell)
    K.merge_into(m.tex, egg)
    tree = K.bvh(egg)
    egg.free()
    # glowing crack band (something is about to hatch)
    crack_lines(m, tree, ec.z + 0.45, "9CFF4A", 6, 902, 0.2, ec)
    crack_lines(m, tree, ec.z - 0.25, "6BFF7A", 5, 903, 0.12, ec)
    # moss creeping up from the base of the egg + pedestal
    puffs(m, m.tex, 120, 904, lambda p, n: n.z > 0.2 and (p.z < ec.z - 0.6 or abs(p.z - top) < 0.15), 0.05, 0.16, lambda p, k: mix(moss1, moss2, k), big=0.15)
    # mushrooms and sporangia ring on the pedestal
    for k in range(9):
        a = 2 * math.pi * k / 9 + 0.2
        p = Vector((math.cos(a) * 1.25, math.sin(a) * 1.25, top))
        if k % 3 == 0:
            tp = p + UP * (0.35 + 0.15 * (k % 2))
            K.add_tube(m.tex, [p, tp], [0.06, 0.05], 6, color=lambda t: hx("#F2E8CC"), point_end=False)
            K.add_uvs(m.tex, Matrix.Translation(tp) @ Matrix.Diagonal((1, 1, 0.55, 1)), 14, 8, 0.2, color=hx("#D9472B"))
            for j in range(5):
                b = j * 1.25 + k
                K.add_ico(m.tex, Matrix.Translation(tp + Vector((math.cos(b) * 0.12, math.sin(b) * 0.12, 0.08))), 0, 0.03, color=K.WHITE)
        else:
            tpt = sporangium(m.tex, p, UP, 0.45 + 0.15 * (k % 2), hx("#E0F5C8"), moss2, r=0.03, hr=0.09)
            K.add_ico(m.glow("C8FF7A"), Matrix.Translation(tpt + UP * 0.12), 0, 0.035)
    # vines wrapping the egg
    for s in range(3):
        pts = []
        for i in range(14):
            t = i / 13
            a = s * 2.1 + t * 4.0
            zz = ec.z - 1.1 + t * 1.9
            loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), 0)), center=Vector((0, 0, zz)))
            if loc is not None:
                pts.append(loc + nrm * 0.05)
        K.add_tube(m.tex, pts, [0.06 * (1 - 0.5 * i / len(pts)) for i in range(len(pts))], 6, color=lambda t: mix(moss1, moss2, t))
        for i in range(2, len(pts) - 1, 3):
            K.add_cone(m.tex, K.frame(pts[i], (pts[i] - Vector((0, 0, pts[i].z))).normalized() + UP * 0.5, scale=(1, 0.3, 1)), 0.12, 0.0, 0.22, 6, color=moss2)
    # rune ring on the pedestal
    for k in range(12):
        a = 2 * math.pi * k / 12
        K.add_box(m.glow("8CFF5A"), Matrix.Translation((math.cos(a) * 1.21, math.sin(a) * 1.21, 0.6)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.04, 0.16, 0.22 if k % 2 else 0.12, 1)))
    float_spores(m, "B6FF8F", 18, ec, 1.9, 905, 0.04, 0.08)
    return m


# ============================================================== EGG 2 =======
def egg_02():
    m = K.Mold("egg_02", 9002)
    m.size = 7.0
    m.detail = {"scale": 8.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 36.0, "speck_amt": 0.1}
    stone1, stone2, gold1, gold2 = hx("#2B2F5C"), hx("#4A4F8F"), hx("#C98A1A"), hx("#FFD45A")
    c1, c2, c3 = hx("#2E5BFF"), hx("#7A4DFF"), hx("#4DE6FF")
    top = pedestal(m, [(1.65, 1.55, 0.3, 8), (1.35, 1.2, 0.55, 8), (1.25, 1.5, 0.25, 8)],
                   lambda z: mix(stone1, stone2, sstep(0.0, 1.0, z) * 0.6 + 0.2 * sstep(-0.3, 0.3, math.sin(z * 14))))
    # gold trims
    for zz, r in ((0.3, 1.58), (0.85, 1.25), (1.1, 1.52)):
        K.ring_tube(m.tex, Vector((0, 0, zz)), UP, r, 0.05, 8, 6, color=gold2)
    ec = Vector((0, 0, top + 1.15))
    egg = egg_bm(1.0, 1.4, seed=911, z0=ec.z)

    def shell(co, n):
        sw = math.sin(math.atan2(co.y, co.x) * 3 + (co.z - ec.z) * 4)
        c = mix(c1, c2, sstep(-0.6, 0.6, sw + 0.4 * fbm(co * 2, 3, 3)))
        return mix(c, c3, sstep(0.55, 0.9, fbm(co * 3, 3, 5)))

    K.paint(egg, shell)
    K.merge_into(m.tex, egg)
    tree = K.bvh(egg)
    egg.free()
    # gold filigree bands with gems
    for zz in (-0.55, 0.15, 0.85):
        pts = []
        for k in range(49):
            a = 2 * math.pi * k / 48
            loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), 0)), center=Vector((0, 0, ec.z + zz + 0.08 * math.sin(a * 6))))
            pts.append(loc + nrm * 0.03)
        K.add_tube(m.tex, pts, [0.05] * len(pts), 6, color=lambda t: gold2, cap_start=False, point_end=False)
        for k in range(6):
            p = pts[k * 8]
            K.add_ico(m.glow(("FF3FD0", "3FE0FF", "FFE14D")[k % 3]), Matrix.Translation(p + (p - Vector((0, 0, p.z))).normalized() * 0.04), 1, 0.07)
    # crystal shards bursting from the top
    K.crystal(m.glass("9FD8FF", 0.6), ec + UP * 1.2, UP, 0.9, 0.14, seg=6)
    for k in range(5):
        a = 2 * math.pi * k / 5
        base = ec + Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1.05))
        K.crystal(m.glass(("B08CFF", "8FE8FF")[k % 2], 0.6), base, Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1)), 0.6, 0.1, seg=6)
    # crystals around the pedestal
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.3
        base = Vector((math.cos(a) * 1.35, math.sin(a) * 1.35, top - 0.05))
        K.crystal(m.glass(("7A9CFF", "C08CFF")[k % 2], 0.65), base, Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 1)), 0.5 + 0.25 * (k % 3) / 2, 0.11, seg=6)
    # orbiting rune ring + shards
    K.ring_tube(m.glow("8FB8FF"), ec, Vector((0.1, 0.2, 1)), 1.75, 0.03, 64, 5)
    for k, p in enumerate(orbit_points(ec, Vector((0.1, 0.2, 1)), 1.75, 8, 0.2)):
        K.crystal(m.glow(("4DE6FF", "B06BFF")[k % 2]), p - UP * 0.15, UP, 0.35, 0.07, seg=5, tip=0.5)
    K.ring_tube(m.glow("C8A0FF"), ec + UP * 0.2, Vector((-0.2, 0.1, 1)), 2.05, 0.02, 64, 5)
    # floating glyph stones around the base
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.5
        p = Vector((math.cos(a) * 1.95, math.sin(a) * 1.95, top * 0.6 + 0.2 * (k % 2)))
        K.add_box(m.tex, Matrix.Translation(p) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.08, 0.32, 0.4, 1)), color=stone2)
        K.add_box(m.glow("6FD8FF"), Matrix.Translation(p + Vector((math.cos(a), math.sin(a), 0)) * 0.05) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.02, 0.12, 0.25, 1)))
    float_spores(m, "BFE6FF", 20, ec, 2.2, 912, 0.03, 0.07)
    return m


# ============================================================== EGG 3 =======
def egg_03():
    m = K.Mold("egg_03", 9003)
    m.size = 7.6
    m.detail = {"scale": 6.0, "strength": 0.1, "speck": "#FFFFFF", "speck_scale": 70.0, "speck_amt": 0.2}
    base1, base2, gold1, gold2 = hx("#120A24"), hx("#2A1450"), hx("#C98A1A"), hx("#FFD45A")
    top = pedestal(m, [(1.75, 1.6, 0.35, 32), (1.35, 1.15, 0.6, 32), (1.2, 1.6, 0.3, 32)],
                   lambda z: mix(base1, base2, sstep(0.0, 1.2, z)))
    for zz, r in ((0.35, 1.62), (0.95, 1.18), (1.25, 1.62)):
        K.ring_tube(m.tex, Vector((0, 0, zz)), UP, r, 0.06, 40, 6, color=gold2)
    K.ring_tube(m.glow("FF4DD2"), Vector((0, 0, 0.65)), UP, 1.3, 0.03, 40, 5)
    ec = Vector((0, 0, top + 1.2))
    egg = egg_bm(1.0, 1.42, seed=921, z0=ec.z)

    def galaxy(co, n):
        p = co - ec
        a = math.atan2(p.y, p.x)
        arm = math.sin(a * 2 + p.length * 5 + fbm(co * 2, 2, 3) * 2)
        c = mix(hx("#0B0620"), hx("#3A1A8F"), sstep(-0.2, 0.8, arm))
        c = mix(c, hx("#FF4DD2"), sstep(0.6, 0.95, arm + fbm(co * 4, 2, 7) * 0.4) * 0.7)
        c = mix(c, hx("#4DE6FF"), sstep(0.5, 0.8, fbm(co * 3, 3, 9)) * 0.5)
        return c

    K.paint(egg, galaxy)
    K.merge_into(m.tex, egg)
    tree = K.bvh(egg)
    egg.free()
    # golden cage: meridians + rings
    for k in range(8):
        a = 2 * math.pi * k / 8
        pts = []
        for i in range(21):
            el = -1.25 + 2.5 * i / 20
            d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
            loc, nrm = K.hit_dir(tree, d, center=ec)
            pts.append(loc + nrm * 0.08)
        K.add_tube(m.tex, pts, [0.045] * len(pts), 6, color=lambda t: gold2, cap_start=False, point_end=False)
    for zz in (-0.7, 0.0, 0.75):
        pts = []
        for k in range(49):
            a = 2 * math.pi * k / 48
            loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), 0)), center=ec + UP * zz)
            pts.append(loc + nrm * 0.09)
        K.add_tube(m.tex, pts, [0.055] * len(pts), 6, color=lambda t: gold2, cap_start=False, point_end=False)
        for k in range(8):
            K.add_ico(m.glow(("FF3FD0", "3FE0FF", "FFE14D", "7CFF6B")[k % 4]), Matrix.Translation(pts[k * 6] * 1.0), 1, 0.07)
    # star specks inside the shell (as neon dots)
    for p, n in K.surface_points(egg_bm(1.0, 1.42, sub=2, z0=ec.z), 60, 922):
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + n * 0.01), 0, 0.02 + 0.02 * ((int(p.x * 100) % 3) / 2))
    # crown on top
    crown(m, ec + UP * 1.35, 0.42, 0.55, spikes=8)
    # planets orbiting on two tilted rings
    for ring_i, (nrm, R, cols) in enumerate(((Vector((0.2, 0.3, 1)), 2.1, ("FF7A1A", "4DE6FF", "B06BFF")), (Vector((-0.3, 0.1, 1)), 2.5, ("FFE14D", "FF4DD2")))):
        K.ring_tube(m.glow("E6D4FF"), ec, nrm, R, 0.025, 72, 5)
        for k, p in enumerate(orbit_points(ec, nrm, R, len(cols), 0.4 + ring_i)):
            K.add_ico(m.tex, Matrix.Translation(p), 2, 0.2 - 0.03 * k, color=hx("#" + cols[k]))
            if k == 0:
                K.flat_ring(m.glass("FFD9A0", 0.6), p, Vector((0.3, 0.2, 1)), 0.27, 0.4, 32, 0.02)
    # star sparkles
    for k, d in enumerate(fib_dirs(12, 923, 0.2)):
        p = ec + Vector((d.x * 2.4, d.y * 2.4, d.z * 2.6))
        if p.z < top:
            continue
        K.star_shape(m.glow("FFFFFF" if k % 3 else "FFE36B"), p, d, 0.16 + 0.08 * (k % 2))
    # floating rainbow shards around the pedestal
    for k in range(7):
        a = 2 * math.pi * k / 7
        p = Vector((math.cos(a) * 2.0, math.sin(a) * 2.0, 0.5 + 0.25 * (k % 2)))
        K.crystal(m.glow(("FF3B3B", "FF9A1F", "FFE53B", "4DFF6A", "36D6FF", "5B6BFF", "C04DFF")[k]), p, UP + Vector((math.cos(a), math.sin(a), 0)) * 0.3, 0.45, 0.08, seg=5, tip=0.5)
    return m


ASSETS = [("egg_01", egg_01), ("egg_02", egg_02), ("egg_03", egg_03)]
