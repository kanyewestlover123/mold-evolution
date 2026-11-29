# training.py - the 10 training objects + the VIP Spore Altar. Each sits on a round
# "training pad" with a tier number ring so tiers read from across the hub; higher
# tiers get bigger, louder and glowier.
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/training_object/_build --module training --out <dir> --tex 1024 --budget 16000

import math
import os
import random
import sys

import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "spore", "_build"))
import moldkit as K  # noqa: E402
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from designs_rest import fib_dirs, puffs, hairs, orbit_points, drip, branch, crown  # noqa: E402
from designs import chaikin, extrude_outline  # noqa: E402
from spores_a import sporangium, float_spores, roundcube  # noqa: E402

UP = Vector((0, 0, 1))
FWD = Vector((0, -1, 0))
TIER_GLOW = ["7CFF6B", "4DE6FF", "B8FF3A", "FFB347", "6BFFB0", "9CFF2A", "FF6BE6", "8FB8FF", "FF6A00", "C04DFF", "FFD23F"]


def new(tid, seed, size):
    m = K.Mold(tid, seed)
    m.size = size
    m.budget = 16000
    return m


def pad(m, tier, r=2.6, col1=hx("#3A3F4A"), col2=hx("#5A6170"), glow=None):
    """Round training pad with a glowing rim and tier pips. Returns top z."""
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0)), r, r * 0.96, 0.25, 40, color=lambda t: mix(col1, col2, t))
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.25)), r * 0.92, r * 0.9, 0.08, 40, color=col2)
    g = glow or TIER_GLOW[(tier - 1) % len(TIER_GLOW)]
    K.ring_tube(m.glow(g), Vector((0, 0, 0.27)), UP, r * 0.95, 0.045, 64, 5)
    n = tier if isinstance(tier, int) else 1
    for k in range(min(n, 10)):
        a = -math.pi / 2 + (k - (min(n, 10) - 1) / 2) * 0.16
        K.add_ico(m.glow(g), Matrix.Translation((math.cos(a) * r * 0.985, math.sin(a) * r * 0.985, 0.12)), 1, 0.07)
    return 0.33


# ========================================================== 01 PETRI DISH ===
def train_01_petri_dish():
    m = new("train_01_petri_dish", 8101, 6.0)
    m.detail = {"scale": 10.0, "strength": 0.2, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.06}
    z = pad(m, 1)
    agar1, agar2 = hx("#F2B84B"), hx("#FFD98A")
    # lab stand under the dish
    K.add_cone(m.tex, Matrix.Translation((0, 0, z)), 1.2, 1.0, 0.35, 24, color=hx("#C9D2DC"))
    z += 0.35
    # agar disc with colonies
    agar = K.new_bm()
    K.add_cone(agar, Matrix.Translation((0, 0, z)), 2.0, 2.0, 0.28, 48)
    K.paint(agar, lambda co, n: mix(agar1, agar2, sstep(-0.3, 0.5, fbm(co * 1.5, 3, 2))))
    K.merge_into(m.tex, agar)
    agar.free()
    rnd = random.Random(8102)
    cols = [hx("#4CAF50"), hx("#2E7DFF"), hx("#E04848"), hx("#F2F2F2"), hx("#8E44AD")]
    for k in range(16):
        a = rnd.uniform(0, 2 * math.pi)
        rr = math.sqrt(rnd.random()) * 1.6
        c = Vector((math.cos(a) * rr, math.sin(a) * rr, z + 0.28))
        R = 0.15 + rnd.random() * 0.25
        col = cols[k % len(cols)]
        K.add_uvs(m.tex, Matrix.Translation(c) @ Matrix.Diagonal((1, 1, 0.35, 1)), 16, 8, R, color=col)
        K.ring_tube(m.tex, c + UP * 0.01, UP, R * 1.05, R * 0.12, 20, 5, color=shade(col, 1.3))
        for j in range(6):
            b = j * 1.05 + k
            K.add_ico(m.tex, Matrix.Translation(c + Vector((math.cos(b) * R * 0.5, math.sin(b) * R * 0.5, R * 0.3))), 0, R * 0.18, color=shade(col, 0.8))
        if k % 4 == 0:
            K.add_ico(m.glow("B6FF8F"), Matrix.Translation(c + UP * (R * 0.5)), 1, 0.06)
    # glass dish wall + tilted lid floating above
    gl = m.glass("DFF6FF", 0.3)
    K.add_cone(gl, Matrix.Translation((0, 0, z - 0.02)), 2.1, 2.1, 0.55, 48, cap=False)
    K.ring_tube(m.glass("FFFFFF", 0.55), Vector((0, 0, z + 0.53)), UP, 2.1, 0.04, 64, 5)
    lid = K.frame(Vector((0.5, 0.6, z + 1.35)), Vector((0.25, 0.3, 1)))
    K.add_cone(gl, lid, 2.15, 2.15, 0.1, 48)
    K.ring_tube(m.glass("FFFFFF", 0.55), lid @ Vector((0, 0, 0)), Vector((0.25, 0.3, 1)), 2.15, 0.04, 64, 5)
    # microscope-style light ring under the dish
    K.ring_tube(m.glow("FFFDE0"), Vector((0, 0, z - 0.05)), UP, 1.9, 0.05, 64, 5)
    float_spores(m, "D8FFC8", 14, (0, 0, z + 0.8), 2.2, 8103, 0.04, 0.08)
    # pipette stand
    K.add_tube(m.tex, [Vector((2.2, -0.6, 0.3)), Vector((2.2, -0.6, 2.6))], [0.05, 0.05], 8, color=lambda t: hx("#9AA3AE"), point_end=False)
    K.add_cone(m.glass("BFF0FF", 0.5), K.frame(Vector((2.0, -0.6, 2.4)), Vector((-0.2, 0, -1))), 0.1, 0.02, 1.2, 10)
    drip(m.glow("7CFF6B"), Vector((1.75, -0.6, 1.15)), 0.12, 0.04, None)
    return m


# =========================================================== 02 WET SPONGE ===
def train_02_wet_sponge():
    m = new("train_02_wet_sponge", 8202, 6.2)
    m.detail = {"scale": 18.0, "strength": 0.3, "speck": "#B38A00", "speck_scale": 50.0, "speck_amt": 0.15}
    z = pad(m, 2)
    y1, y2, sc1, sc2 = hx("#FFD84A"), hx("#FFB91F"), hx("#1F7A3A"), hx("#3DB25C")
    sp = K.blob(r=1.0, sx=2.0, sy=1.25, sz=0.9, sub=4, amp=0.015, seed=821)
    roundcube(sp, 6.0, 1.0)
    for v in sp.verts:
        v.co += Vector((0, 0, z + 0.9))
    K.displace(sp, lambda co, n: -0.1 * sstep(0.17, 0.05, cells(co * 2.0, 5)[0]))

    def col(co, n):
        hole = sstep(0.17, 0.05, cells(co * 2.0, 5)[0])
        c = mix(mix(y1, y2, sstep(-0.3, 0.5, fbm(co * 2, 3, 2))), shade(y2, 0.5), hole)
        return mix(c, mix(sc1, sc2, sstep(-0.3, 0.5, fbm(co * 10, 2, 3))), sstep(z + 1.3, z + 1.45, co.z))

    K.paint(sp, col)
    K.merge_into(m.tex, sp)
    sp.free()
    # foam heap + bubbles
    puffs(m, m.tex, 60, 822, lambda p, n: n.z > 0.75 and p.z > z + 1.6, 0.12, 0.32, lambda p, k: mix(K.WHITE, hx("#DDF3FF"), k), big=0.2)
    for k, d in enumerate(fib_dirs(22, 823, 0.2)):
        if d.z < -0.1:
            continue
        p = Vector((d.x * 2.6, d.y * 1.9, z + 1.0 + d.z * 1.8))
        r = 0.12 + 0.1 * (k % 3)
        K.add_uvs(m.glass("E6F7FF", 0.3), Matrix.Translation(p), 16, 10, r)
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-r * 0.4, -r * 0.6, r * 0.4))), 0, r * 0.2)
    # water puddle + drips + squirts
    K.flat_ring(m.glass("8FD6FF", 0.45), Vector((0, 0, z + 0.01)), UP, 0.2, 2.4, 48, 0.03)
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.2
        drip(m.glass("9FE0FF", 0.6), Vector((math.cos(a) * 1.9, math.sin(a) * 1.2, z + 0.6)), 0.35, 0.06, None, seed=k)
    for s in (-1, 1):
        arc = [Vector((s * (2.0 + t * 0.9), -0.2, z + 1.2 + math.sin(t * math.pi) * 0.9 - t * 0.6)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        K.add_tube(m.glass("BFEFFF", 0.55), arc, [0.1, 0.09, 0.08, 0.06, 0.04], 8)
    return m


# ======================================================== 03 COMPOST HEAP ===
def train_03_compost_heap():
    m = new("train_03_compost_heap", 8303, 6.4)
    m.detail = {"scale": 14.0, "strength": 0.35, "speck": "#2A1A0E", "speck_scale": 40.0, "speck_amt": 0.15}
    z = pad(m, 3, col1=hx("#4A3A2A"), col2=hx("#6E5A44"))
    soil1, soil2 = hx("#3B2614"), hx("#6B4423")
    heap = K.blob(r=1.0, sx=2.1, sy=1.8, sz=1.15, sub=4, amp=0.12, freq=2.5, seed=831, seat=-0.05, seat_soft=0.0)
    for v in heap.verts:
        v.co += Vector((0, 0, z))
    K.paint(heap, lambda co, n: mix(soil1, soil2, sstep(-0.3, 0.5, fbm(co * 2.5, 4, 2))))
    K.merge_into(m.tex, heap)
    tree = K.bvh(heap)
    heap.free()
    rnd = random.Random(832)
    # scraps: banana peels, apple cores, eggshells, leaves
    for k, (p, n) in enumerate(K.surface_points(m.tex, 26, 833, lambda p, n: n.z > 0.3 and p.z > z + 0.2)):
        kind = k % 4
        if kind == 0:  # banana peel: 3 curled strips
            for j in range(3):
                a = j * 2.1 + k
                d = (n + Vector((math.cos(a), math.sin(a), 0)) * 0.9).normalized()
                pts = [p, p + d * 0.25 + UP * 0.15, p + d * 0.45 + UP * 0.05]
                K.add_tube(m.tex, pts, [0.08, 0.07, 0.03], 6, color=lambda t: mix(hx("#FFD93B"), hx("#8A6A1E"), t * 0.7))
        elif kind == 1:  # apple core
            K.add_ico(m.tex, Matrix.Translation(p + n * 0.12 + UP * 0.12) @ Matrix.Diagonal((1, 1, 1.6, 1)), 1, 0.12, color=hx("#F5E6C0"))
            K.add_ico(m.tex, Matrix.Translation(p + n * 0.12 + UP * 0.32), 1, 0.13, color=hx("#D62B2B"))
            K.add_ico(m.tex, Matrix.Translation(p + n * 0.12 - UP * 0.05), 1, 0.12, color=hx("#D62B2B"))
        elif kind == 2:  # eggshell half
            K.add_uvs(m.tex, K.frame(p + n * 0.05, n + Vector((0.3, 0.2, 0)), scale=(0.2, 0.2, 0.14)), 12, 6, 1.0, color=hx("#F5EFE6"))
        else:  # leaf
            K.add_cone(m.tex, K.frame(p + n * 0.02, (n + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0))).normalized(), scale=(1, 0.25, 1)), 0.18, 0.0, 0.45, 6, color=lambda t: mix(hx("#4E8A2E"), hx("#C9A23A"), t))
    # mushrooms and mold
    puffs(m, m.tex, 80, 834, lambda p, n: n.z > 0.2, 0.05, 0.13, lambda p, k: mix(hx("#E8F5D0"), hx("#9FD45A"), k), big=0.12)
    for k, (p, n) in enumerate(K.surface_points(m.tex, 6, 835, lambda p, n: n.z > 0.6 and p.z > z + 0.6)):
        sporangium(m.tex, p, n, 0.5, hx("#F2E8CC"), hx("#8A5A2B"), r=0.05, hr=0.14)
    # rising compost steam (glass) + firefly glows
    for k in range(5):
        a = k * 1.3
        base = Vector((math.cos(a) * 0.8, math.sin(a) * 0.6, z + 1.1))
        pts = [base + Vector((0.15 * math.sin(i * 1.3 + k), 0, i * 0.35)) for i in range(6)]
        K.add_tube(m.glass("F0F0E0", 0.25), pts, [0.12 + i * 0.04 for i in range(6)], 8)
    float_spores(m, "D8FF4A", 18, (0, 0, z + 1.6), 2.4, 836, 0.04, 0.07)
    # wooden fence slats around the back
    for k in range(9):
        a = math.pi * (0.1 + 0.8 * k / 8)
        p = Vector((math.cos(a) * 2.3, math.sin(a) * 2.3, z))
        K.add_box(m.tex, Matrix.Translation(p + UP * 0.55) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.12, 0.38, 1.1 + 0.15 * (k % 2), 1)), color=mix(hx("#7A5230"), hx("#A8784A"), (k % 3) / 2))
    return m


# ========================================================== 04 ROTTEN LOG ===
def train_04_rotten_log():
    m = new("train_04_rotten_log", 8404, 6.6)
    m.detail = {"scale": 12.0, "strength": 0.35, "speck": "#1E140C", "speck_scale": 40.0, "speck_amt": 0.12}
    z = pad(m, 4, col1=hx("#2E3A22"), col2=hx("#4A5A34"))
    bark1, bark2, wood1, wood2 = hx("#3E2A1A"), hx("#5E4128"), hx("#B88A5A"), hx("#D8B080")
    pts = [Vector((-2.2, 0, z + 0.75)), Vector((-0.7, 0.05, z + 0.85)), Vector((0.7, -0.05, z + 0.8)), Vector((2.2, 0, z + 0.72))]
    lg = K.new_bm()
    K.add_tube(lg, pts, [0.8, 0.85, 0.82, 0.78], 28, cap_start=True, point_end=False)
    K.displace(lg, lambda co, n: 0.05 * fbm(Vector((co.x * 0.6, co.y * 4, co.z * 4)), 3, 2))
    K.paint(lg, lambda co, n: mix(mix(bark1, bark2, sstep(-0.2, 0.3, fbm(Vector((co.x * 0.5, co.y * 6, co.z * 6)), 3, 4))), mix(wood1, wood2, 0.5), sstep(0.8, 0.95, abs(n.x))))
    K.merge_into(m.tex, lg)
    lg.free()
    # hollow ends with glowing rings
    for s in (-1, 1):
        c = Vector((s * 2.22, 0, z + 0.74))
        for k, r in enumerate((0.68, 0.5, 0.32)):
            K.ring_tube(m.tex, c + Vector((s * 0.02 * k, 0, 0)), Vector((1, 0, 0)), r, 0.035, 32, 5, color=wood2 if k % 2 else wood1)
        K.add_cone(m.tex, K.frame(c, Vector((s, 0, 0))), 0.25, 0.25, 0.03, 20, color=hx("#140C06"))
        K.add_uvs(m.glow("FFB347" if s < 0 else "7CFFB2"), K.frame(c - Vector((s * 0.1, 0, 0)), Vector((s, 0, 0)), scale=(0.22, 0.22, 0.05)), 12, 6, 1.0)
    # moss, shelf fungi, mushrooms
    puffs(m, m.tex, 160, 841, lambda p, n: n.z > 0.45 and p.z > z + 1.1, 0.06, 0.18, lambda p, k: mix(hx("#3E8E3A"), hx("#9FD45A"), k), big=0.14)
    for k in range(7):
        x = -1.8 + k * 0.6
        side = -1 if k % 2 else 1
        p = Vector((x, side * 0.82, z + 0.65 + 0.15 * (k % 3)))
        K.add_uvs(m.tex, K.frame(p, Vector((0, side, 0.25)), scale=(0.38, 0.28, 0.09)), 16, 6, 1.0, color=mix(hx("#C77A2E"), hx("#F2C27A"), (k % 3) / 2))
        K.ring_tube(m.tex, p + Vector((0, side * 0.05, 0.02)), Vector((0, side, 0.25)), 0.33, 0.025, 20, 4, color=hx("#F5E6C8"))
    for k in range(6):
        p = Vector((-1.6 + k * 0.62, (k % 2 - 0.5) * 0.4, z + 1.55))
        h = 0.35 + 0.25 * (k % 3) / 2
        tp = p + UP * h
        K.add_tube(m.tex, [p, tp], [0.06, 0.05], 6, color=lambda t: hx("#F2E8CC"), point_end=False)
        if k % 2:
            K.add_uvs(m.glow("4DF2FF"), Matrix.Translation(tp) @ Matrix.Diagonal((1, 1, 0.5, 1)), 12, 6, 0.2)
        else:
            K.add_uvs(m.tex, Matrix.Translation(tp) @ Matrix.Diagonal((1, 1, 0.55, 1)), 14, 8, 0.22, color=hx("#D9472B"))
    # broken branch stubs
    branch(m.tex, Vector((0.4, 0.3, z + 1.45)), Vector((0.3, 0.4, 1)), 1.4, 0.13, 1, 842, lambda d, t: mix(bark2, bark1, t), spread=0.7, kids=2, seg=6, steps=3)
    float_spores(m, "C8FFB0", 16, (0, 0, z + 1.4), 2.4, 843, 0.035, 0.07)
    return m


# ========================================================= 05 SEWER GRATE ===
def train_05_sewer_grate():
    m = new("train_05_sewer_grate", 8505, 6.6)
    m.detail = {"scale": 14.0, "strength": 0.35, "speck": "#3A3A3A", "speck_scale": 50.0, "speck_amt": 0.12}
    z = pad(m, 5, col1=hx("#4A4E54"), col2=hx("#6E737A"))
    conc1, conc2, iron1, iron2 = hx("#6E737A"), hx("#9AA0A6"), hx("#2E3236"), hx("#4A5056")
    # concrete slab
    K.add_box(m.tex, Matrix.Translation((0, 0, z + 0.2)) @ Matrix.Diagonal((4.0, 3.2, 0.4, 1)), color=conc2)
    lay = K.col_layer(m.tex)
    # toxic glow pit beneath the grate
    K.add_box(m.glow("6BFF3A"), Matrix.Translation((0, 0, z + 0.36)) @ Matrix.Diagonal((2.4, 1.8, 0.02, 1)))
    # the grate: frame + bars
    K.add_box(m.tex, Matrix.Translation((0, 0, z + 0.45)) @ Matrix.Diagonal((2.7, 2.1, 0.12, 1)), color=iron2)
    for k in range(9):
        x = -1.1 + k * 0.275
        K.add_box(m.tex, Matrix.Translation((x, 0, z + 0.55)) @ Matrix.Diagonal((0.1, 2.0, 0.1, 1)), color=iron1)
    for k in range(3):
        K.add_box(m.tex, Matrix.Translation((0, -0.6 + k * 0.6, z + 0.56)) @ Matrix.Diagonal((2.5, 0.08, 0.08, 1)), color=iron1)
    # pipes coming out of the slab
    for s, col in ((-1, hx("#4A7A3A")), (1, hx("#8A5A2E"))):
        pts = [Vector((s * 1.7, 1.2, z + 0.3)), Vector((s * 1.7, 1.2, z + 1.6)), Vector((s * 1.4, 1.2, z + 2.0)), Vector((s * 0.6, 1.2, z + 2.0))]
        K.add_tube(m.tex, pts, [0.22] * 4, 14, color=lambda t, c=col: c, point_end=False)
        for p in pts[:2]:
            K.ring_tube(m.tex, p + UP * 0.3, UP, 0.25, 0.05, 20, 5, color=shade(col, 0.7))
        drip(m.glow("7CFF3A"), pts[-1] + Vector((0, 0, -0.2)), 0.35, 0.07, None)
    # rising toxic fumes + bubbles
    for k in range(6):
        a = k * 1.05
        base = Vector((math.cos(a) * 0.8, math.sin(a) * 0.6, z + 0.6))
        pts = [base + Vector((0.12 * math.sin(i * 1.4 + k), 0.08 * math.cos(i + k), i * 0.4)) for i in range(7)]
        K.add_tube(m.glass("9CFF4A", 0.3), pts, [0.1 + i * 0.05 for i in range(7)], 8)
    float_spores(m, "B8FF3A", 20, (0, 0, z + 1.6), 1.8, 851, 0.05, 0.09)
    # grime and moss around the edges
    puffs(m, m.tex, 60, 852, lambda p, n: n.z > 0.8 and abs(p.x) > 1.4 and p.z < z + 0.5, 0.05, 0.14, lambda p, k: mix(hx("#3E6E2A"), hx("#8FC24A"), k), big=0.12)
    # warning sign
    K.add_tube(m.tex, [Vector((-1.8, -1.3, z + 0.4)), Vector((-1.8, -1.3, z + 2.2))], [0.05, 0.05], 8, color=lambda t: iron2, point_end=False)
    K.add_box(m.tex, Matrix.Translation((-1.8, -1.36, z + 2.2)) @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((0.55, 0.04, 0.55, 1)), color=hx("#FFD200"))
    K.add_box(m.glow("FF3B3B"), Matrix.Translation((-1.8, -1.39, z + 2.2)) @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((0.42, 0.01, 0.42, 1)))
    K.add_box(m.tex, Matrix.Translation((-1.8, -1.4, z + 2.2)) @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((0.34, 0.01, 0.34, 1)), color=hx("#FFD200"))
    return m


# ======================================================== 06 TOXIC BARREL ===
def barrel(m, c, tilt, col, band, ooze="7CFF3A"):
    M = K.frame(c, tilt)
    K.add_cone(m.tex, M, 0.62, 0.62, 1.6, 24, color=lambda t: mix(col, shade(col, 0.75), sstep(0.3, 0.7, fbm(Vector((t * 4, 0, 0)), 2, 3))))
    for t in (0.15, 0.5, 0.85):
        K.ring_tube(m.tex, M @ Vector((0, 0, 1.6 * t)), (M.to_3x3() @ UP).normalized(), 0.64, 0.05, 24, 5, color=band)
    # hazard trefoil
    hc = M @ Vector((0, -0.63, 0.8))
    nrm = (M.to_3x3() @ Vector((0, -1, 0))).normalized()
    K.add_cone(m.tex, K.frame(hc, nrm), 0.3, 0.3, 0.02, 24, color=hx("#FFD200"))
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 2
        q = K.frame(hc + nrm * 0.025, nrm) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.14, 0, 0))
        K.add_cone(m.tex, q @ Matrix.Diagonal((1.6, 1, 1, 1)), 0.09, 0.09, 0.01, 3, color=K.INK, smooth=False)
    K.add_ico(m.tex, Matrix.Translation(hc + nrm * 0.03), 0, 0.05, color=K.INK)
    top = M @ Vector((0, 0, 1.6))
    K.add_cone(m.glow(ooze), K.frame(top, (M.to_3x3() @ UP)), 0.5, 0.5, 0.03, 20)
    return top


def train_06_toxic_barrel():
    m = new("train_06_toxic_barrel", 8606, 6.8)
    m.detail = {"scale": 12.0, "strength": 0.3, "speck": "#1E1E1E", "speck_scale": 45.0, "speck_amt": 0.1}
    z = pad(m, 6, col1=hx("#2E3A22"), col2=hx("#3E4A2E"))
    goo = "7CFF3A"
    # toxic goo pool
    pool = K.blob(r=1.0, sx=2.3, sy=2.0, sz=0.12, sub=3, amp=0.1, freq=2.2, seed=861, seat=0.0, seat_soft=0.0)
    for v in pool.verts:
        v.co += Vector((0, 0, z))
    K.merge_into(m.glow(goo), pool)
    pool.free()
    t1 = barrel(m, Vector((-0.6, 0.2, z)), UP, hx("#2E6BD9"), hx("#1E3E80"))
    t2 = barrel(m, Vector((0.75, 0.55, z)), Vector((0.15, 0.1, 1)), hx("#D94A2E"), hx("#802A1E"))
    barrel(m, Vector((0.6, -0.9, z + 0.62)), Vector((1, -0.3, 0.05)), hx("#E8C32E"), hx("#8A701E"))
    # stacked third barrel on top
    t3 = barrel(m, Vector((-0.5, 0.25, z + 1.65)), Vector((-0.08, 0.05, 1)), hx("#4AA83A"), hx("#2A602A"))
    # goo pouring out of the tipped barrel + overflows
    spill = [Vector((1.4, -1.1, z + 0.62)), Vector((1.75, -1.25, z + 0.4)), Vector((1.95, -1.3, z + 0.1))]
    K.add_tube(m.glow(goo), spill, [0.25, 0.2, 0.28], 10, point_end=False)
    for top in (t1, t2, t3):
        for k in range(3):
            a = k * 2.1 + top.x
            p = top + Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 0))
            drip(m.glow(goo), p, 0.5 + 0.2 * k, 0.07, None, seed=k)
    # bubbles popping in the pool + fumes
    for k, d in enumerate(fib_dirs(14, 862)):
        if d.z < 0:
            continue
        p = Vector((d.x * 1.9, d.y * 1.6, z + 0.1))
        K.add_uvs(m.glass("B8FF6A", 0.5), Matrix.Translation(p), 12, 6, 0.08 + 0.06 * (k % 3))
    for k in range(5):
        base = t3 + Vector((0.15 * math.cos(k * 1.3), 0.15 * math.sin(k * 1.3), 0.05))
        pts = [base + Vector((0.12 * math.sin(i * 1.3 + k), 0, i * 0.35)) for i in range(6)]
        K.add_tube(m.glass("9CFF4A", 0.3), pts, [0.08 + i * 0.05 for i in range(6)], 8)
    float_spores(m, "D8FF4A", 18, (0, 0, z + 2.0), 2.0, 863, 0.05, 0.09)
    return m


# ==================================================== 07 GLOWING SPORE POD ===
def train_07_glowing_spore_pod():
    m = new("train_07_glowing_spore_pod", 8707, 7.0)
    m.detail = {"scale": 10.0, "strength": 0.25, "speck": "#FFB3F0", "speck_scale": 40.0, "speck_amt": 0.1}
    z = pad(m, 7, col1=hx("#2A1A3A"), col2=hx("#4A2E5E"))
    s1, s2, leaf1, leaf2 = hx("#3A1A5A"), hx("#7A3AA8"), hx("#2E7A5A"), hx("#5ACF8A")
    # alien leaves fanning out
    for k in range(9):
        a = 2 * math.pi * k / 9
        d = Vector((math.cos(a), math.sin(a), 0.35)).normalized()
        base = Vector((0, 0, z + 0.1))
        pts = [base, base + d * 0.9 + UP * 0.3, base + d * 1.7 + UP * 0.25, base + d * 2.2 - UP * 0.1]
        K.add_tube(m.tex, pts, [0.25, 0.32, 0.22, 0.05], 8, color=lambda t: mix(leaf1, leaf2, t))
        K.add_tube(m.glow("6BFFB0"), [p + UP * 0.12 for p in pts[:3]], [0.03] * 3, 4)
    # bulbous stalk + the pod
    stalk = [Vector((0, 0, z)), Vector((0.1, 0, z + 0.9)), Vector((-0.05, 0.05, z + 1.7))]
    K.add_tube(m.tex, stalk, [0.35, 0.28, 0.32], 12, color=lambda t: mix(s1, s2, t), point_end=False)
    pod_c = Vector((0, 0, z + 2.5))
    pod = K.blob(r=0.95, sz=1.2, sub=4, amp=0.05, freq=2.2, seed=871)
    for v in pod.verts:
        v.co += pod_c
    K.paint(pod, lambda co, n: mix(s1, s2, sstep(-0.5, 0.5, math.sin(math.atan2(co.y, co.x) * 6) + fbm(co * 3, 2, 2) * 0.4)))
    K.merge_into(m.tex, pod)
    tree = K.bvh(pod)
    pod.free()
    # glowing seams along the pod ribs
    for k in range(6):
        a = 2 * math.pi * k / 6 + math.pi / 12
        pts = []
        for i in range(13):
            el = -1.2 + 2.4 * i / 12
            loc, nrm = K.hit_dir(tree, Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))), center=pod_c)
            pts.append(loc + nrm * 0.02)
        K.add_tube(m.glow("FF6BE6"), pts, [0.035] * len(pts), 5, point_end=False)
    # glowing bulbs on vines all around
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.4
        base = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, z + 0.2))
        top = Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, z + 1.4 + 0.4 * (k % 3)))
        K.add_tube(m.tex, [base, base.lerp(top, 0.5) + UP * 0.5, top], [0.07, 0.06, 0.05], 6, color=lambda t: leaf1, point_end=False)
        K.add_ico(m.glow(("FF6BE6", "B06BFF", "6BFFE1")[k % 3]), Matrix.Translation(top + UP * 0.12), 2, 0.22)
        K.add_uvs(m.glass("FFD0F5", 0.35), Matrix.Translation(top + UP * 0.12), 14, 8, 0.32)
    # crown of tendrils + pollen
    for k in range(6):
        a = 2 * math.pi * k / 6
        b = pod_c + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 1.0))
        pts = [b, b + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.5)), b + Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, 0.6))]
        K.add_tube(m.tex, pts, [0.06, 0.04, 0.02], 6, color=lambda t: s2)
        K.add_ico(m.glow("FFE14D"), Matrix.Translation(pts[-1]), 1, 0.07)
    float_spores(m, "FFB3F0", 26, pod_c, 2.4, 872, 0.04, 0.08)
    return m


# =================================================== 08 CRYSTAL CAVE VENT ===
def train_08_crystal_cave_vent():
    m = new("train_08_crystal_cave_vent", 8808, 7.2)
    m.detail = {"scale": 10.0, "strength": 0.3, "speck": "#9FD8FF", "speck_scale": 40.0, "speck_amt": 0.08}
    z = pad(m, 8, col1=hx("#1E2440"), col2=hx("#2E3A66"))
    rock1, rock2 = hx("#2A2E44"), hx("#4A5072")
    mound = K.blob(r=1.0, sx=1.9, sy=1.7, sz=0.8, sub=4, amp=0.15, freq=2.4, seed=881, seat=-0.05, seat_soft=0.0)
    for v in mound.verts:
        v.co += Vector((0, 0, z))
    K.paint(mound, lambda co, n: mix(rock1, rock2, sstep(-0.3, 0.5, fbm(co * 2.5, 3, 2))))
    K.merge_into(m.tex, mound)
    mound.free()
    # glowing vent mouth
    K.add_cone(m.tex, Matrix.Translation((0, 0, z + 0.65)), 0.75, 0.55, 0.3, 20, color=rock2)
    K.add_cone(m.glow("BDF4FF"), Matrix.Translation((0, 0, z + 0.93)), 0.5, 0.5, 0.03, 20)
    # light column rising from the vent (glass, layered)
    for k, (r, a) in enumerate(((0.45, 0.25), (0.3, 0.35), (0.16, 0.5))):
        K.add_cone(m.glass("BDE8FF", a), Matrix.Translation((0, 0, z + 0.95)), r, r * 1.6, 3.4 - k * 0.4, 20, cap=False)
    # crystal clusters
    rnd = random.Random(882)
    cols = ["8FB8FF", "C08CFF", "8FF0FF", "FF9CF0"]
    for k in range(26):
        a = rnd.uniform(0, 2 * math.pi)
        rr = 0.7 + rnd.random() * 1.4
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, z + 0.55 - rr * 0.2))
        d = Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, 1)) + Vector((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), 0))
        L = 0.6 + rnd.random() * 1.2 * (1.3 - rr / 2.1)
        K.crystal(m.glass(cols[k % 4], 0.6), base, d, L, 0.1 + L * 0.1, seg=6)
        if k % 3 == 0:
            K.crystal(m.glow(cols[k % 4]), base, d, L * 0.8, 0.05 + L * 0.04, seg=6)
    # giant hero crystals
    for k, (a, L) in enumerate(((2.3, 2.6), (0.6, 2.0), (4.2, 2.2))):
        base = Vector((math.cos(a) * 1.05, math.sin(a) * 1.05, z + 0.4))
        d = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1))
        K.crystal(m.glass(cols[k], 0.65), base, d, L, 0.3, seg=6)
        K.crystal(m.glow(cols[k]), base, d, L * 0.85, 0.12, seg=6)
    # floating shards orbiting the light column
    for k, p in enumerate(orbit_points(Vector((0, 0, z + 2.6)), UP, 1.0, 6, 0.2)):
        K.crystal(m.glow(cols[k % 4]), p - UP * 0.15, UP, 0.4, 0.07, seg=5, tip=0.5)
    float_spores(m, "D8F0FF", 22, (0, 0, z + 2.0), 2.0, 883, 0.03, 0.07)
    return m


# ============================================================ 09 LAVA VENT ===
def train_09_lava_vent():
    m = new("train_09_lava_vent", 8909, 7.4)
    m.detail = {"scale": 12.0, "strength": 0.4, "speck": "#FF6A00", "speck_scale": 45.0, "speck_amt": 0.06}
    z = pad(m, 9, col1=hx("#1C1210"), col2=hx("#3E2A22"))
    rock1, rock2, hot, hot2 = hx("#1C1210"), hx("#3E2A22"), hx("#FF5A00"), hx("#FFC23A")
    crack = lambda co: sstep(0.06, 0.0, ridge(co * 1.2, 3, 4))
    cone = K.new_bm()
    bmesh.ops.create_cone(cone, cap_ends=False, segments=48, radius1=2.3, radius2=0.8, depth=1.6, matrix=Matrix.Translation((0, 0, z + 0.8)))
    bmesh.ops.subdivide_edges(cone, edges=cone.edges[:], cuts=6, use_grid_fill=True)
    for f in cone.faces:
        f.smooth = True
    K.displace(cone, lambda co, n: 0.12 * fbm(co * 1.5, 3, 5) - 0.06 * crack(co))
    K.paint(cone, lambda co, n: mix(mix(rock1, rock2, sstep(-0.3, 0.5, fbm(co * 3, 3, 2))), mix(hot, hot2, crack(co)), crack(co)))
    K.merge_into(m.tex, cone)
    for p, n in K.surface_points(cone, 1500, 891, lambda p, n: crack(p) > 0.8)[:140]:
        K.add_ico(m.glow("FF7A1A"), Matrix.Translation(p + n * 0.01), 0, 0.045)
    cone.free()
    # lava lake in the crater + eruption
    K.add_cone(m.glow("FF6A00"), Matrix.Translation((0, 0, z + 1.5)), 0.8, 0.8, 0.04, 32)
    K.add_cone(m.glow("FFC23A"), Matrix.Translation((0, 0, z + 1.55)), 0.45, 0.45, 0.02, 24)
    for layer, (hexc, n_f, L, r) in enumerate((("FF3D00", 9, 1.8, 0.3), ("FF9100", 7, 1.4, 0.22), ("FFE14D", 5, 1.0, 0.15))):
        for k in range(n_f):
            a = 2 * math.pi * k / n_f + layer * 0.4
            base = Vector((math.cos(a) * (0.5 - layer * 0.15), math.sin(a) * (0.5 - layer * 0.15), z + 1.5))
            d = (UP + Vector((math.cos(a), math.sin(a), 0)) * 0.2).normalized()
            K.add_cone(m.glow(hexc), K.frame(base, d, twist=a), r, 0.0, L * (0.8 + 0.4 * ((k * 3) % 5) / 4), 6)
    # lava rivers flowing down the cone
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        pts = []
        for i in range(8):
            t = i / 7
            rr = 0.8 + 1.5 * t
            aa = a + 0.25 * math.sin(t * 4 + k)
            pts.append(Vector((math.cos(aa) * rr, math.sin(aa) * rr, z + 1.62 - 1.6 * t)))
        K.add_tube(m.glow("FF5A00"), pts, [0.13 - 0.04 * i / 8 for i in range(8)], 6, point_end=False)
    # lava bombs arcing out + embers
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.6
        p = Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, z + 3.0 + 0.4 * (k % 2)))
        K.add_ico(m.tex, Matrix.Translation(p), 1, 0.18, color=rock2)
        K.add_ico(m.glow("FF7A1A"), Matrix.Translation(p - (p - Vector((0, 0, z + 1.5))).normalized() * 0.15), 1, 0.12)
        trail = [p - (p - Vector((0, 0, z + 1.5))).normalized() * (0.2 + 0.25 * i) for i in range(4)]
        K.add_tube(m.glass("FFB070", 0.35), trail, [0.14, 0.11, 0.07, 0.03], 6)
    float_spores(m, "FFB000", 26, (0, 0, z + 2.5), 2.2, 892, 0.03, 0.07)
    return m


# ================================================= 10 COSMIC SPORE REACTOR ===
def train_10_cosmic_spore_reactor():
    m = new("train_10_cosmic_spore_reactor", 9010, 7.8)
    m.detail = {"scale": 8.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 60.0, "speck_amt": 0.12}
    z = pad(m, 10, r=2.8, col1=hx("#140C2A"), col2=hx("#2A1A50"), glow="C04DFF")
    metal1, metal2, gold = hx("#3A3F5A"), hx("#8A90B0"), hx("#FFD45A")
    # reactor base: stepped octagon + pillars
    K.add_cone(m.tex, Matrix.Translation((0, 0, z)), 2.3, 2.0, 0.45, 8, color=lambda t: mix(metal1, metal2, t), smooth=False)
    K.add_cone(m.tex, Matrix.Translation((0, 0, z + 0.45)), 1.6, 1.3, 0.35, 8, color=lambda t: mix(metal2, metal1, t), smooth=False)
    K.ring_tube(m.glow("4DE6FF"), Vector((0, 0, z + 0.47)), UP, 1.9, 0.04, 8, 5)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        base = Vector((math.cos(a) * 1.8, math.sin(a) * 1.8, z + 0.45))
        K.add_cone(m.tex, Matrix.Translation(base), 0.22, 0.16, 3.2, 8, color=lambda t: mix(metal1, metal2, t), smooth=False)
        K.add_tube(m.glow(("4DE6FF", "C04DFF")[k % 2]), [base + Vector((0, 0, 0.3)), base + Vector((0, 0, 3.0))], [0.05, 0.05], 5, point_end=False)
        K.add_ico(m.glow("FFE14D"), Matrix.Translation(base + UP * 3.35), 1, 0.16)
        # energy arcs from pillar tops to the core
        core = Vector((0, 0, z + 2.6))
        top = base + UP * 3.3
        mid = top.lerp(core, 0.5) + Vector((0.2 * math.sin(k * 2), 0.2 * math.cos(k * 2), 0.3))
        K.add_tube(m.glow("BFF6FF"), [top, mid, core], [0.035, 0.05, 0.035], 5, point_end=False)
    # the core: galaxy orb in nested gyro rings
    core = Vector((0, 0, z + 2.6))
    orb = K.blob(r=0.75, sub=4, amp=0.0, seed=901)
    for v in orb.verts:
        v.co += core

    def galaxy(co, n):
        p = co - core
        a = math.atan2(p.y, p.x)
        arm = math.sin(a * 2 + p.length * 6 + p.z * 3)
        c = mix(hx("#0B0620"), hx("#4A1AA8"), sstep(-0.2, 0.8, arm))
        return mix(c, hx("#FF4DD2"), sstep(0.7, 1.0, arm) * 0.7)

    K.paint(orb, galaxy)
    K.merge_into(m.tex, orb)
    orb.free()
    K.add_uvs(m.glass("C9A0FF", 0.35), Matrix.Translation(core), 24, 14, 0.95)
    for k, (nrm, R, hexc) in enumerate(((Vector((1, 0, 0.2)), 1.15, "FFD45A"), (Vector((0, 1, 0.3)), 1.3, "4DE6FF"), (Vector((0.4, -0.3, 1)), 1.45, "FF4DD2"))):
        K.ring_tube(m.tex, core, nrm, R, 0.07, 64, 8, color=gold)
        K.ring_tube(m.glow(hexc), core, nrm, R, 0.03, 64, 5)
        for j, p in enumerate(orbit_points(core, nrm, R, 4, k * 0.5)):
            K.add_ico(m.glow(hexc), Matrix.Translation(p), 1, 0.08)
    # spore beam out of the top + halo
    K.add_cone(m.glass("E6D4FF", 0.3), Matrix.Translation(core + UP * 0.8), 0.3, 0.6, 2.2, 16, cap=False)
    K.ring_tube(m.glow("FFF1A8"), core + UP * 2.0, UP, 0.7, 0.05, 40, 5)
    for k, d in enumerate(fib_dirs(14, 902, 0.2)):
        p = core + d * 2.3
        if p.z < z + 0.8:
            continue
        K.star_shape(m.glow("FFFFFF" if k % 3 else "FFE36B"), p, d, 0.15)
    float_spores(m, "E6D4FF", 24, core, 2.6, 903, 0.04, 0.08)
    return m


# ===================================================== VIP SPORE ALTAR ======
def train_vip_spore_altar():
    m = new("train_vip_spore_altar", 9111, 8.0)
    m.detail = {"scale": 8.0, "strength": 0.15, "speck": "#FFE9A0", "speck_scale": 60.0, "speck_amt": 0.15}
    z = pad(m, 1, r=2.9, col1=hx("#2A0F3A"), col2=hx("#4A1A66"), glow="FFD23F")
    marble1, marble2, gold, gold2, velvet = hx("#F2ECF7"), hx("#CFC2DE"), hx("#FFC21A"), hx("#FFE38A"), hx("#6A1AA8")
    # marble steps with gold trim
    for k, (r, h) in enumerate(((2.4, 0.25), (2.0, 0.25), (1.6, 0.3))):
        K.add_cone(m.tex, Matrix.Translation((0, 0, z)), r, r, h, 48, color=lambda t: mix(marble2, marble1, t))
        K.ring_tube(m.tex, Vector((0, 0, z + h)), UP, r, 0.04, 48, 5, color=gold)
        z += h
    # velvet carpet runner on the front
    K.add_box(m.tex, Matrix.Translation((0, -1.9, 0.3)) @ Matrix.Diagonal((0.9, 1.6, 0.04, 1)), color=velvet)
    # altar block
    K.add_box(m.tex, Matrix.Translation((0, 0, z + 0.55)) @ Matrix.Diagonal((1.8, 1.3, 1.1, 1)), color=marble1)
    K.add_box(m.tex, Matrix.Translation((0, 0, z + 1.14)) @ Matrix.Diagonal((2.0, 1.5, 0.12, 1)), color=gold)
    K.add_box(m.tex, Matrix.Translation((0, -0.66, z + 0.55)) @ Matrix.Diagonal((1.4, 0.02, 0.75, 1)), color=velvet)
    # VIP emblem: big glowing V-shaped crest on the altar front
    for s in (-1, 1):
        K.add_box(m.glow("FFD23F"), Matrix.Translation((s * 0.16, -0.69, z + 0.6)) @ Matrix.Rotation(s * 0.42, 4, "Y") @ Matrix.Diagonal((0.1, 0.02, 0.6, 1)))
    K.star_shape(m.glow("FFFFFF"), Vector((0, -0.71, z + 0.98)), FWD, 0.14, 5)
    z += 1.2
    # crown on a cushion floating above the altar
    K.add_uvs(m.tex, Matrix.Translation((0, 0, z + 0.2)) @ Matrix.Diagonal((1, 1, 0.4, 1)), 20, 10, 0.6, color=velvet)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        K.add_ico(m.tex, Matrix.Translation((math.cos(a) * 0.55, math.sin(a) * 0.55, z + 0.1)), 1, 0.07, color=gold2)
    crown(m, Vector((0, 0, z + 0.55)), 0.4, 0.55, spikes=8)
    # four gold pillars with braziers of purple flame
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        base = Vector((math.cos(a) * 2.25, math.sin(a) * 2.25, 0.3))
        K.add_cone(m.tex, Matrix.Translation(base), 0.2, 0.2, 2.6, 16, color=lambda t: marble1)
        for t in (0.0, 2.6):
            K.ring_tube(m.tex, base + UP * t, UP, 0.24, 0.06, 20, 5, color=gold)
        K.add_cone(m.tex, Matrix.Translation(base + UP * 2.6), 0.18, 0.36, 0.3, 16, color=gold)
        for layer, (hexc, L, r) in enumerate((("B04DFF", 0.8, 0.22), ("FF4DD2", 0.6, 0.15), ("FFE14D", 0.35, 0.09))):
            for j in range(4):
                b = j * 1.57 + layer
                K.add_cone(m.glow(hexc), K.frame(base + UP * 2.9 + Vector((math.cos(b), math.sin(b), 0)) * 0.08 * (2 - layer), UP), r, 0.0, L, 6)
    # gem fountain: orbiting gems + golden halo rings
    core = Vector((0, 0, z + 1.2))
    for k, (nrm, R) in enumerate(((Vector((0.1, 0.2, 1)), 1.4), (Vector((-0.2, 0.1, 1)), 1.7))):
        K.ring_tube(m.glow("FFE36B"), core, nrm, R, 0.03, 64, 5)
        for j, p in enumerate(orbit_points(core, nrm, R, 6, k * 0.5)):
            K.crystal(m.glow(("FF3FD0", "3FE0FF", "7CFF6B", "FFE14D", "B06BFF", "FF7A1A")[j]), p - UP * 0.12, UP, 0.3, 0.08, seg=6, tip=0.45)
    # coin pile on the steps
    rnd = random.Random(9112)
    for k in range(30):
        a = rnd.uniform(-math.pi * 0.9, -math.pi * 0.1)
        rr = 1.7 + rnd.random() * 0.6
        p = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.55 + rnd.random() * 0.1))
        K.add_cone(m.tex, K.frame(p, Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 1))), 0.14, 0.14, 0.04, 14, color=gold)
    for k, d in enumerate(fib_dirs(16, 9113, 0.2)):
        p = core + d * 3.0
        if p.z < 1.0:
            continue
        K.star_shape(m.glow("FFFFFF" if k % 3 else "FFE36B"), p, d, 0.18)
    float_spores(m, "FFE9A0", 26, core, 2.8, 9114, 0.04, 0.08)
    return m


ASSETS = [
    ("train_01_petri_dish", train_01_petri_dish),
    ("train_02_wet_sponge", train_02_wet_sponge),
    ("train_03_compost_heap", train_03_compost_heap),
    ("train_04_rotten_log", train_04_rotten_log),
    ("train_05_sewer_grate", train_05_sewer_grate),
    ("train_06_toxic_barrel", train_06_toxic_barrel),
    ("train_07_glowing_spore_pod", train_07_glowing_spore_pod),
    ("train_08_crystal_cave_vent", train_08_crystal_cave_vent),
    ("train_09_lava_vent", train_09_lava_vent),
    ("train_10_cosmic_spore_reactor", train_10_cosmic_spore_reactor),
    ("train_vip_spore_altar", train_vip_spore_altar),
]
