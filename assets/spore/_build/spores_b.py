# spores_b.py - spores 13-23 (Epic, Legendary, Mythic, Secret).
# Each tier is louder: Epic = glow + glass, Legendary = elemental crowns and orbits,
# Mythic = cosmic, Secret = rule-breaking (voxels, rainbow sky, a black hole).

import math
import random

import bmesh
from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells
from designs_rest import fib_dirs, puffs, hairs, orbit_points, drip, branch, snowflake, crown
from designs import chaikin, extrude_outline
from spores_a import new, face, feet, float_spores, sporangium, roundcube, UP, FWD


# ============================================================ E13 SLIMELING ===
def spore_e13_slimeling():
    m = new("spore_e13_slimeling", 4113, 2.4)
    m.detail = {"scale": 9.0, "strength": 0.2, "speck": "#F0FF9C", "speck_scale": 30.0, "speck_amt": 0.12}
    s1, s2 = hx("#1F9E3A"), hx("#6BF04A")
    core = K.blob(r=0.62, sz=0.85, sub=3, amp=0.1, freq=2.4, seed=1131)
    K.paint(core, lambda co, n: mix(s1, s2, sstep(-0.3, 0.4, fbm(co * 3, 3, 4))))
    m.tex = core
    lobes = [(Vector((math.cos(k * 1.05), math.sin(k * 1.05), -0.5)).normalized(), 0.14, 0.28) for k in range(6)]
    shell = K.blob(r=1.0, sz=0.82, sub=3, amp=0.05, freq=1.8, seed=1132, seat=-0.74, lobes=lobes)
    gl = m.glass("5CFF6B", 0.5)
    K.merge_into(gl, shell)
    tree = K.bvh(shell)
    shell.free()
    # glowing heart nucleus
    K.add_ico(m.glow("FF4FA3"), Matrix.Translation((0, 0.15, 0.05)) @ Matrix.Diagonal((1, 0.8, 1, 1)), 2, 0.2)
    for k, d in enumerate(fib_dirs(14, 1133)):
        K.add_ico(m.glow("E4FF6B"), Matrix.Translation(Vector((d.x * 0.8, d.y * 0.8, d.z * 0.62))), 1, 0.04 + 0.025 * (k % 3))
    # slime-droplet crown
    for k in range(7):
        a = 2 * math.pi * k / 7
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, 1.0)))
        top = loc + (nrm * 0.3 + UP).normalized() * (0.3 + 0.12 * (k % 2))
        K.add_tube(gl, [loc - nrm * 0.04, top], [0.08, 0.04], 6, point_end=False)
        K.add_ico(m.glow("B8FF5C"), Matrix.Translation(top + UP * 0.05), 1, 0.07)
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.5
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.3)))
        if loc.y < -0.6 and abs(loc.x) < 0.5:
            continue
        drip(gl, loc - nrm * 0.03, 0.3 + 0.12 * (k % 2), 0.07, None, seed=k)
    K.flat_ring(gl, Vector((0, 0, -0.78)), UP, 0.7, 1.35, 40, 0.02)
    # two eyes on wobbly stalks
    fwd = Vector((0, -1, 0.1)).normalized()
    for k, x in enumerate((-0.35, 0.38)):
        loc, nrm = K.hit_dir(tree, Vector((x, -0.5, 0.65)))
        top = loc + Vector((x * 0.5, -0.2, 0.55 + 0.1 * k))
        K.add_tube(core, [loc - nrm * 0.15, loc.lerp(top, 0.5) + Vector((x * 0.2, 0, 0)), top], [0.07, 0.06, 0.055], 6, color=s2, point_end=False)
        r = 0.22
        ec = top + UP * r * 0.6
        K.add_uvs(core, K.frame(ec, fwd, scale=(r, r, r)), 16, 10, 1.0, color=K.WHITE)
        K.add_uvs(core, K.frame(ec + fwd * r * 0.82, fwd, scale=(r * 0.55, r * 0.55, r * 0.25)), 12, 8, 1.0, color=hx("#D81B60"))
        K.add_uvs(core, K.frame(ec + fwd * r * 0.95, fwd, scale=(r * 0.3, r * 0.3, r * 0.15)), 12, 8, 1.0, color=K.INK)
        K.add_ico(core, Matrix.Translation(ec + fwd * r * 1.02 + Vector((-r * 0.2, 0, r * 0.25))), 1, r * 0.12, color=K.WHITE)
    K.mouth(m, tree, z=-0.22, w=0.38, curve=0.2, thick=0.07, color=hx("#0F3D0A"), grin=True, fangs=2, fang_len=0.12)
    return m


# ======================================================== E14 ZOMBIE SPROUT ===
def spore_e14_zombie_sprout():
    m = new("spore_e14_zombie_sprout", 4214, 2.5)
    m.detail = {"scale": 15.0, "strength": 0.3, "speck": "#B6FF7A", "speck_scale": 40.0, "speck_amt": 0.06}
    cap1, cap2, stem1, stem2, band, stitch = hx("#6B4E8A"), hx("#9B7FBF"), hx("#A9B88E"), hx("#7D8F66"), hx("#E8E0C8"), hx("#1E1626")
    bm = m.tex
    # stem body
    stem = K.blob(r=0.55, sx=1.0, sy=0.9, sz=1.1, sub=3, amp=0.06, freq=2.2, seed=1141, seat=-0.55)
    K.paint(stem, lambda co, n: mix(stem1, stem2, sstep(-0.2, 0.5, fbm(co * 4, 3, 2))))
    K.merge_into(bm, stem)
    stree = K.bvh(stem)
    stem.free()
    # cap (squashed dome) with a bite missing
    cap = K.blob(r=1.0, sz=0.5, sub=3, amp=0.06, freq=2.0, seed=1142, seat=-0.05)
    for v in cap.verts:
        v.co.z += 0.62
    K.paint(cap, lambda co, n: mix(mix(cap1, cap2, sstep(-0.2, 0.5, fbm(co * 3, 3, 3))), hx("#C8B6E0"), sstep(0.35, 0.6, fbm(co * 5, 2, 8)) * 0.5))
    K.merge_into(bm, cap)
    ctree = K.bvh(cap)
    cap.free()
    # gills under the cap
    for k in range(24):
        a = 2 * math.pi * k / 24
        K.add_box(bm, Matrix.Translation((math.cos(a) * 0.62, math.sin(a) * 0.62, 0.6)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.65, 0.025, 0.06, 1)), color=hx("#4A3560"))
    # stitches across the cap
    for k in range(7):
        t = -0.55 + k * 0.18
        loc, nrm, _, _ = ctree.ray_cast(Vector((t, -0.25 + t * 0.3, 5)), Vector((0, 0, -1)))
        if loc is None:
            continue
        K.add_box(bm, K.frame(loc, nrm, twist=0.6) @ Matrix.Diagonal((0.22, 0.035, 0.04, 1)), color=stitch)
    K.add_tube(bm, [ctree.ray_cast(Vector((x, -0.25 + x * 0.3, 5)), Vector((0, 0, -1)))[0] + UP * 0.01 for x in (-0.6, -0.3, 0.0, 0.3, 0.55)], [0.025] * 5, 5, color=lambda t: stitch, point_end=False)
    # bandage wraps
    K.ring_tube(bm, Vector((0, 0, -0.1)), Vector((0.1, 0, 1)), 0.6, 0.06, 32, 6, color=band)
    K.ring_tube(bm, Vector((0, 0, -0.32)), Vector((-0.12, 0, 1)), 0.62, 0.05, 32, 6, color=shade(band, 0.9))
    # zombie arms reaching forward
    for s in (-1, 1):
        a0 = Vector((s * 0.48, -0.1, -0.05))
        pts = [a0, a0 + Vector((s * 0.15, -0.3, 0.05)), a0 + Vector((s * 0.12, -0.65, 0.1))]
        K.add_tube(bm, pts, [0.11, 0.1, 0.09], 7, color=lambda t: stem1, point_end=False)
        hand = pts[-1] + Vector((0, -0.08, 0))
        K.add_ico(bm, Matrix.Translation(hand), 1, 0.12, color=stem2)
        for f in range(3):
            K.add_cone(bm, K.frame(hand + Vector((s * 0.0 + (f - 1) * 0.06, -0.06, 0.0)), Vector(((f - 1) * 0.3, -1, -0.1))), 0.035, 0.02, 0.14, 5, color=stem2)
    feet(m, stem2, xs=(-0.25, 0.25), z=-0.55, y=-0.2, r=0.15)
    # glowing toxic spores puffing off the cap
    float_spores(m, "8CFF4A", 12, (0, 0, 1.0), 1.0, 1143, 0.035, 0.07)
    for k, (p, n) in enumerate(K.surface_points(bm, 10, 1144, lambda p, n: n.z > 0.6 and p.z > 0.85)):
        K.add_ico(m.glow("B8FF6A"), Matrix.Translation(p + n * 0.02), 1, 0.05)
    # face: one big glowing eye, one button eye, stitched mouth
    loc, nrm = K.hit_front(stree, 0.2, 0.18)
    K.add_uvs(bm, K.frame(loc + nrm * 0.05, nrm, scale=(0.24, 0.24, 0.14)), 14, 8, 1.0, color=hx("#1A1A1A"))
    K.add_uvs(m.glow("9CFF3A"), K.frame(loc + nrm * 0.12, nrm, scale=(0.17, 0.17, 0.12)), 14, 8, 1.0)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation(loc + nrm * 0.24 + Vector((-0.05, 0, 0.05))), 0, 0.035)
    loc, nrm = K.hit_front(stree, -0.22, 0.22)
    K.add_cone(bm, K.frame(loc, nrm), 0.15, 0.15, 0.06, 16, color=hx("#E0457B"))
    for dx, dz in ((-0.05, 0.05), (0.05, 0.05), (-0.05, -0.05), (0.05, -0.05)):
        K.add_ico(bm, Matrix.Translation(loc + nrm * 0.07 + Vector((dx, 0, dz))), 0, 0.025, color=stitch)
    K.mouth(m, stree, z=-0.12, w=0.25, curve=-0.02, thick=0.035, color=stitch)
    for k in range(5):
        loc, nrm = K.hit_front(stree, -0.2 + k * 0.1, -0.12)
        K.add_box(bm, K.frame(loc + nrm * 0.02, nrm) @ Matrix.Diagonal((0.02, 0.12, 0.03, 1)), color=stitch)
    return m


# ============================================================= E15 GLOW CAP ===
def spore_e15_glow_cap():
    m = new("spore_e15_glow_cap", 4315, 2.6)
    m.detail = {"scale": 12.0, "strength": 0.22, "speck": "#9FF6FF", "speck_scale": 40.0, "speck_amt": 0.06}
    cap1, cap2, stem1, stem2 = hx("#1A2A7A"), hx("#3A5BD9"), hx("#E6F0FF"), hx("#AFC6EE")
    bm = m.tex
    stem = K.blob(r=0.48, sz=1.15, sub=3, amp=0.04, freq=2.0, seed=1151, seat=-0.55)
    K.paint(stem, lambda co, n: mix(stem1, stem2, sstep(-0.3, 0.6, fbm(co * 4, 2, 2) - co.z * 0.3)))
    K.merge_into(bm, stem)
    stree = K.bvh(stem)
    stem.free()
    cap = K.blob(r=1.05, sz=0.55, sub=4, amp=0.04, freq=1.8, seed=1152, seat=-0.08)
    for v in cap.verts:
        v.co.z += 0.65
    K.paint(cap, lambda co, n: mix(cap1, cap2, sstep(0.6, 1.1, co.z + 0.2 * fbm(co * 3, 2, 3))))
    K.merge_into(bm, cap)
    ctree = K.bvh(cap)
    # glowing spots on the cap
    for k, (p, n) in enumerate(K.surface_points(cap, 22, 1153, lambda p, n: n.z > 0.25)):
        r = 0.07 + 0.06 * ((k * 5) % 4) / 3
        K.add_uvs(m.glow(("4DF2FF", "B06BFF", "7CFFB2")[k % 3]), K.frame(p + n * 0.01, n, scale=(r, r, r * 0.45)), 10, 6, 1.0)
    cap.free()
    # glowing gill ring + drooping light strands
    K.flat_ring(m.glow("6FE8FF"), Vector((0, 0, 0.6)), UP, 0.45, 1.0, 48, 0.03)
    for k in range(12):
        a = 2 * math.pi * k / 12
        base = Vector((math.cos(a) * 0.95, math.sin(a) * 0.95, 0.6))
        L = 0.35 + 0.25 * (k % 3) / 2
        pts = [base + Vector((0, 0, -L * t)) + Vector((math.cos(a), math.sin(a), 0)) * 0.05 * math.sin(t * 3) for t in (0, 0.33, 0.66, 1.0)]
        K.add_tube(m.glass("7FE0FF", 0.5), pts, [0.02] * 4, 5, point_end=False)
        K.add_ico(m.glow("C8FAFF"), Matrix.Translation(pts[-1] - UP * 0.03), 1, 0.045)
    # baby glow caps at the base
    for k, (x, y, s) in enumerate(((-0.75, -0.15, 0.32), (0.7, 0.1, 0.26), (0.35, 0.65, 0.22), (-0.45, 0.55, 0.2))):
        base = Vector((x, y, -0.55))
        top = base + UP * s * 1.3
        K.add_tube(bm, [base, top], [s * 0.18, s * 0.15], 6, color=lambda t: stem1, point_end=False)
        K.add_uvs(m.glow(("4DF2FF", "B06BFF")[k % 2]), Matrix.Translation(top) @ Matrix.Diagonal((1, 1, 0.55, 1)), 12, 6, s * 0.55)
    float_spores(m, "8FF8FF", 14, (0, 0, 0.6), 1.45, 1154, 0.03, 0.06)
    K.flat_ring(m.glass("4DF2FF", 0.3), Vector((0, 0, -0.56)), UP, 0.5, 1.4, 48, 0.02)
    face(m, stree, z=0.0, sep=0.22, r=0.2, iris=hx("#2C49C8"), mz=-0.24, mw=0.15, curve=0.07, blush_col=hx("#A9C2FF"))
    return m


# ========================================================== L16 FROST BLOOM ===
def spore_l16_frost_bloom():
    m = new("spore_l16_frost_bloom", 5116, 2.7)
    m.detail = {"scale": 10.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.12}
    ice1, ice2, snow = hx("#7FC9F5"), hx("#CFF0FF"), hx("#FFFFFF")
    bm = K.blob(r=0.72, sub=3, amp=0.05, freq=2.2, seed=1161)
    K.paint(bm, lambda co, n: mix(ice1, ice2, sstep(-0.4, 0.6, co.z + 0.3 * fbm(co * 3, 3, 2))))
    m.tex = bm
    tree = K.bvh(bm)
    puffs(m, bm, 40, 1162, lambda p, n: n.z > 0.6, 0.05, 0.12, lambda p, k: mix(snow, ice2, k * 0.5), big=0.12)
    # crystal petals: two rings of glass shards, flower-like, behind the face plane
    glass = m.glass("9FE6FF", 0.55)
    for ring_i, (n_p, L, el, r0) in enumerate(((10, 1.05, 0.15, 0.55), (8, 0.8, 0.55, 0.45))):
        for k in range(n_p):
            a = 2 * math.pi * k / n_p + ring_i * 0.3
            d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el) * 0.6 + 0.35, math.sin(el)))
            if d.y < -0.2 and abs(math.sin(a)) > 0.7 and math.sin(a) < 0:
                continue
            K.crystal(glass, Vector((0, 0.1, 0)) + d.normalized() * r0, d, L, 0.14, seg=6, tip=0.4)
    # crown of ice spikes
    for k in range(7):
        a = math.pi * (0.15 + 0.7 * k / 6)
        d = Vector((math.cos(a) * 0.5, 0.1, 1)).normalized()
        L = 0.55 + 0.3 * (1 - abs(k - 3) / 3)
        K.crystal(m.glass("E0F8FF", 0.7), Vector((math.cos(a) * 0.3, 0.05, 0.55)), d, L, 0.08, seg=6, tip=0.45)
    K.crystal(m.glow("BDF4FF"), Vector((0, 0.05, 0.62)), UP, 0.85, 0.09, seg=6, tip=0.5)
    # icicles hanging below
    for k in range(9):
        a = 2 * math.pi * k / 9 + 0.2
        p = Vector((math.cos(a) * 0.55, math.sin(a) * 0.55, -0.45))
        if p.y < -0.4 and abs(p.x) < 0.3:
            continue
        K.add_cone(glass, K.frame(p, -UP), 0.07, 0.0, 0.3 + 0.15 * (k % 3), 6, smooth=False)
    # orbiting snowflakes
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.1)), Vector((0.2, 0.15, 1)), 1.6, 6, 0.3)):
        snowflake(m.glow("FFFFFF" if k % 2 else "BDF4FF"), p, (p - Vector((0, 0, 0.1))).normalized() + FWD * 0.5, 0.16, 0.03)
    float_spores(m, "E8FBFF", 14, (0, 0, 0.2), 1.25, 1163, 0.02, 0.045)
    face(m, tree, z=0.02, sep=0.28, r=0.25, iris=hx("#2E7FD9"), mz=-0.3, mw=0.15, curve=0.08, blush_col=hx("#FFB3D9"))
    return m


# ============================================================ L17 LAVA PUFF ===
def spore_l17_lava_puff():
    m = new("spore_l17_lava_puff", 5217, 2.7)
    m.detail = {"scale": 14.0, "strength": 0.35, "speck": "#FF6A00", "speck_scale": 45.0, "speck_amt": 0.08}
    rock1, rock2, hot, hot2 = hx("#1C1210"), hx("#3E2A22"), hx("#FF5A00"), hx("#FFC23A")
    bm = K.blob(r=0.9, sub=3, amp=0.1, freq=2.6, seed=1171, seat=-0.8)
    crack = lambda co: sstep(0.07, 0.0, ridge(co * 1.6, 3, 4))
    K.displace(bm, lambda co, n: -0.05 * crack(co))
    K.paint(bm, lambda co, n: mix(mix(rock1, rock2, sstep(-0.3, 0.5, fbm(co * 4, 3, 2))), mix(hot, hot2, crack(co)), crack(co)))
    m.tex = bm
    tree = K.bvh(bm)
    # neon beads along the cracks so they actually glow in game
    for p, n in K.surface_points(bm, 900, 1172, lambda p, n: crack(p) > 0.75 and not (p.y < -0.5 and abs(p.x) < 0.5 and -0.4 < p.z < 0.4))[:110]:
        K.add_ico(m.glow("FF7A1A"), Matrix.Translation(p + n * 0.01), 0, 0.035)
    # flame crown: 3 layers of cones
    for layer, (hexc, n_f, Lb, rr) in enumerate((("FF3D00", 9, 0.75, 0.16), ("FF9100", 7, 0.6, 0.13), ("FFE14D", 5, 0.45, 0.1))):
        for k in range(n_f):
            a = 2 * math.pi * k / n_f + layer * 0.35
            base = Vector((math.cos(a) * (0.5 - layer * 0.12), math.sin(a) * (0.5 - layer * 0.12) + 0.05, 0.62 + layer * 0.06))
            d = (UP + Vector((math.cos(a), math.sin(a), 0)) * 0.25 + Vector((0.08 * math.sin(k * 3), 0, 0))).normalized()
            L = Lb * (0.8 + 0.4 * ((k * 7) % 5) / 4)
            K.add_cone(m.glow(hexc), K.frame(base, d, twist=a), rr, 0.0, L, 6)
    # magma drips + embers
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.4
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.25)))
        if loc.y < -0.6 and abs(loc.x) < 0.5:
            continue
        drip(m.glow("FF6A00"), loc - nrm * 0.02, 0.25 + 0.1 * (k % 2), 0.05, None, seed=k)
    float_spores(m, "FFB000", 16, (0, 0, 0.6), 1.5, 1173, 0.025, 0.055)
    # orbiting obsidian chunks
    for k, p in enumerate(orbit_points(Vector((0, 0, 0)), Vector((0.25, 0.1, 1)), 1.5, 4, 0.2)):
        K.add_ico(bm, Matrix.Translation(p) @ Matrix.Rotation(k, 4, "X"), 1, 0.16, color=rock2)
        K.add_ico(m.glow("FF5A00"), Matrix.Translation(p + Vector((0, -0.1, 0.08))), 0, 0.05)
    ey = face(m, tree, z=0.05, sep=0.32, r=0.27, glow="FFD23A", mz=-0.32, mw=0.32, curve=0.16, mouth_col=hx("#FF7A00"), fangs=4, blush=False)
    K.brows(m, ey, rock1, angle=0.45, w=1.0, h=0.2, lift=1.05, tree=tree)
    return m


# ============================================================= L18 MYCELIAN ===
def spore_l18_mycelian():
    m = new("spore_l18_mycelian", 5318, 2.8)
    m.detail = {"scale": 12.0, "strength": 0.25, "speck": "#BFFFF2", "speck_scale": 40.0, "speck_amt": 0.1}
    c1, c2 = hx("#C9B48A"), hx("#F2E6C8")
    bm = K.blob(r=0.62, sub=3, amp=0.08, freq=2.4, seed=1181)
    K.paint(bm, lambda co, n: mix(c1, c2, sstep(-0.3, 0.5, fbm(co * 4, 3, 2) + co.z * 0.3)))
    m.tex = bm
    tree = K.bvh(bm)
    # glowing mycelium cage: geodesic web
    web = m.glow("E8FFF8")
    nodes = fib_dirs(26, 1182)
    R = 1.05
    for i, a in enumerate(nodes):
        ds = sorted(range(len(nodes)), key=lambda j: (nodes[j] - a).length)[1:4]
        for j in ds:
            if j < i:
                continue
            p0, p1 = a * R, nodes[j] * R
            mid = (p0 + p1) / 2 * 1.04
            K.add_tube(web, [p0, mid, p1], [0.018, 0.022, 0.018], 4, point_end=False)
    for k, a in enumerate(nodes):
        K.add_ico(m.glow(("4DFFE1", "7CFFB2", "B06BFF")[k % 3]), Matrix.Translation(a * R), 1, 0.055)
    # jellyfish tendrils of hyphae trailing down
    rnd = random.Random(1183)
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.2
        p = Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, -0.4))
        if p.y < -0.3 and abs(p.x) < 0.25:
            continue
        branch(m.glass("CFFFF0", 0.6), p, Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, -1)), 0.8, 0.04, 1, 1184 + k,
               lambda dep, t: (1, 1, 1), tipfn=lambda pt, d: K.add_ico(m.glow("4DFFE1"), Matrix.Translation(pt), 1, 0.05), spread=0.5, up=-0.4, kids=2, seg=4, steps=3)
    # tiny mushrooms on the head
    for i, (p, n) in enumerate(K.surface_points(bm, 7, 1185, lambda p, n: n.z > 0.55)):
        top = p + (n + UP).normalized() * (0.18 + 0.06 * (i % 3))
        K.add_tube(bm, [p, top], [0.03, 0.025], 5, color=lambda t: c2, point_end=False)
        K.add_uvs(m.glow(("7CFFB2", "4DFFE1")[i % 2]), Matrix.Translation(top) @ Matrix.Diagonal((1, 1, 0.55, 1)), 10, 6, 0.08)
    float_spores(m, "BFFFF2", 16, (0, 0, 0), 1.45, 1186, 0.02, 0.045)
    face(m, tree, z=0.05, sep=0.24, r=0.22, iris=hx("#14A58A"), mz=-0.22, mw=0.13, curve=0.07, blush_col=hx("#FFB3C6"))
    return m


# ============================================================ M19 MOON DUST ===
def spore_m19_moon_dust():
    m = new("spore_m19_moon_dust", 6119, 2.8)
    m.detail = {"scale": 14.0, "strength": 0.2, "speck": "#FFFFFF", "speck_scale": 50.0, "speck_amt": 0.1}
    g1, g2, g3 = hx("#9DA3B8"), hx("#D8DCEB"), hx("#F7F8FF")
    bm = K.blob(r=0.8, sub=4, amp=0.03, freq=2.0, seed=1191)
    crater = lambda co: cells(co * 2.6, 6)[0]
    K.displace(bm, lambda co, n: -0.08 * sstep(0.28, 0.1, crater(co)) + 0.03 * sstep(0.32, 0.28, crater(co)) * sstep(0.22, 0.28, crater(co)))
    K.paint(bm, lambda co, n: mix(mix(g2, g3, sstep(-0.3, 0.5, fbm(co * 3, 3, 1))), g1, sstep(0.28, 0.12, crater(co))))
    m.tex = bm
    tree = K.bvh(bm)
    # crescent horns
    for s in (-1, 1):
        pts = [Vector((s * (0.45 + 0.35 * math.sin(t * 1.4)), 0.1, 0.55 + 0.8 * t - 0.25 * t * t)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        K.add_tube(m.glow("FFF2B0"), pts, [0.12, 0.13, 0.1, 0.07, 0.03], 8)
    # tilted planetary ring + mini moons
    K.flat_ring(m.glass("C9B8FF", 0.45), Vector((0, 0.05, -0.05)), Vector((0.25, 0.2, 1)), 1.05, 1.5, 64, 0.03)
    K.ring_tube(m.glow("E6DEFF"), Vector((0, 0.05, -0.05)), Vector((0.25, 0.2, 1)), 1.5, 0.02, 64, 5)
    for k, p in enumerate(orbit_points(Vector((0, 0.05, -0.05)), Vector((0.25, 0.2, 1)), 1.28, 4, 0.4)):
        K.add_ico(bm, Matrix.Translation(p), 2, 0.12 - 0.02 * (k % 2), color=(g2, hx("#FFD0E8"), hx("#C8E6FF"), g3)[k])
    # star field
    for k, d in enumerate(fib_dirs(10, 1192, 0.2)):
        if d.y < -0.4 and abs(d.z) < 0.5:
            continue
        p = d * 1.75
        K.star_shape(m.glow("FFFFFF" if k % 3 else "FFE36B"), p, d, 0.09 + 0.05 * (k % 2))
    float_spores(m, "D9D2FF", 14, (0, 0, 0), 1.3, 1193, 0.02, 0.04)
    # sleepy happy eyes with star highlights
    ey = K.eyes(m, tree, sep=0.3, z=0.05, r=0.27, iris=hx("#4B3FA8"), star=False)
    for c, nrm, r in ey:
        K.star_shape(m.glow("FFFFFF"), c + nrm * r * 0.95 + Vector((-r * 0.25, 0, r * 0.25)), nrm, r * 0.35)
    K.mouth(m, tree, z=-0.3, w=0.15, curve=0.08, thick=0.045)
    K.blush(m, tree, sep=0.62, z=-0.18, r=0.11, color=hx("#C9A8FF"))
    return m


# ============================================================= M20 STARLING ===
def spore_m20_starling():
    m = new("spore_m20_starling", 6220, 3.6)
    m.detail = {"scale": 10.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.12}
    y1, y2, edge = hx("#FFC21A"), hx("#FFE97A"), hx("#FF8A00")
    pts = []
    for k in range(10):
        a = math.pi / 2 + math.pi * k / 5
        r = 1.0 if k % 2 == 0 else 0.48
        pts.append((math.cos(a) * r, math.sin(a) * r))
    outline = chaikin(pts, 2)
    extrude_outline(m, outline, 0.55, lambda co: mix(edge, y1, 0.4), lambda co: mix(y1, y2, sstep(0.6, 0.0, math.hypot(co.x, co.z))), bevel=0.2)
    bm = m.tex
    # puff the middle out so it is chubby
    for v in bm.verts:
        r = math.hypot(v.co.x, v.co.z)
        v.co.y *= 1.0 + 0.9 * sstep(0.7, 0.0, r)
    bm.normal_update()
    tree = K.bvh(bm)
    # glowing outline
    out3 = [Vector((x * 1.02, -0.02, z * 1.02)) for x, z in outline] + [Vector((outline[0][0] * 1.02, -0.02, outline[0][1] * 1.02))]
    K.add_tube(m.glow("FFF4B0"), out3, [0.035] * len(out3), 5, cap_start=False, point_end=False)
    # comet tail behind
    for k, (hexc, off) in enumerate((("FFE36B", 0.0), ("FF9EE6", 0.18), ("8FE8FF", -0.18))):
        tail = [Vector((off * (t * 1.4), 0.35 + t * 1.2, -0.1 + 0.2 * t * t + off * 0.3)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        K.add_tube(m.glass(hexc, 0.5), tail, [0.32, 0.26, 0.18, 0.1, 0.03], 8)
        for t in (0.35, 0.65, 0.9):
            K.star_shape(m.glow("FFFFFF"), tail[int(t * 4)] + Vector((0.15, 0, 0.1)), FWD, 0.07)
    # halo and orbiting mini stars
    K.ring_tube(m.glow("FFF1A8"), Vector((0, 0.1, 1.25)), Vector((0, 0.3, 1)), 0.38, 0.035, 36, 6)
    for k, p in enumerate(orbit_points(Vector((0, 0, 0)), Vector((0.2, 0.3, 1)), 1.45, 5, 0.5)):
        K.star_shape(m.glow(("FFE36B", "FF9EE6", "8FE8FF", "FFFFFF", "B8FF8F")[k]), p, (p).normalized() + FWD, 0.14, 5, 0.35)
    face(m, tree, z=0.05, sep=0.25, r=0.22, iris=hx("#C2410C"), mz=-0.24, mw=0.15, curve=0.09, blush_col=hx("#FF8A8A"))
    return m


# =============================================================== S21 GLITCH ===
def spore_s21_glitch():
    m = new("spore_s21_glitch", 7121, 2.9)
    m.detail = {"scale": 6.0, "strength": 0.08}
    mag, cyan, deep, mid = hx("#FF2BD6"), hx("#21F3FF"), hx("#14082A"), hx("#5B2BD9")
    bm = m.tex
    v = 0.2
    rnd = random.Random(7122)
    cubes = []
    for ix in range(-5, 6):
        for iy in range(-5, 6):
            for iz in range(-5, 6):
                p = Vector((ix, iy, iz)) * v
                d = Vector((p.x / 1.0, p.y / 0.9, p.z / 0.95)).length
                if d > 1.0 + 0.12 * fbm(p * 2, 2, 3):
                    continue
                if d < 0.7:
                    continue  # hollow
                cubes.append(p)
    for p in cubes:
        t = sstep(-0.8, 0.9, p.z + 0.4 * fbm(p * 3, 2, 5))
        c = mix(deep, mid, t)
        if rnd.random() < 0.08:
            c = mag if rnd.random() < 0.5 else cyan
        K.add_box(bm, Matrix.Translation(p) @ Matrix.Scale(v * 0.98, 4), color=c)
    # chromatic-aberration ghosts: offset neon slices
    for k in range(9):
        z = -0.8 + k * 0.2
        off = Vector((0.12 * math.sin(k * 2.3), -0.02, 0))
        if k % 3 == 0:
            continue
        K.add_box(m.glow("FF2BD6" if k % 2 else "21F3FF"), Matrix.Translation(Vector((off.x - 0.1, 0.05, z))) @ Matrix.Diagonal((2.0 - abs(z), 1.6, 0.03, 1)))
    # floating pixel fragments
    for k, d in enumerate(fib_dirs(22, 7123, 0.3)):
        p = d * (1.35 + 0.25 * rnd.random())
        s = 0.08 + 0.08 * rnd.random()
        K.add_box(m.glow(("FF2BD6", "21F3FF", "FFFFFF", "B6FF3A")[k % 4]), Matrix.Translation(p) @ Matrix.Rotation(k * 0.4, 4, "Z") @ Matrix.Scale(s, 4))
    # big pixel eyes (blocky, glowing) and a pixel grin
    for s in (-1, 1):
        for ex in range(2):
            for ez in range(3):
                K.add_box(m.glow("FFFFFF"), Matrix.Translation((s * 0.32 + (ex - 0.5) * 0.12, -0.95, 0.12 + (ez - 1) * 0.12)) @ Matrix.Scale(0.11, 4))
        K.add_box(bm, Matrix.Translation((s * 0.32 + 0.06, -1.0, 0.12)) @ Matrix.Scale(0.1, 4), color=K.INK)
    for k, (x, z) in enumerate(((-0.3, -0.3), (-0.18, -0.4), (-0.06, -0.4), (0.06, -0.4), (0.18, -0.4), (0.3, -0.3))):
        K.add_box(m.glow("21F3FF"), Matrix.Translation((x, -0.93, z)) @ Matrix.Scale(0.11, 4))
    # glitched halo: broken ring segments
    for k in range(10):
        if k in (2, 6):
            continue
        a0 = 2 * math.pi * k / 10
        pts = [Vector((math.cos(a0 + t * 0.5) * 0.55, math.sin(a0 + t * 0.5) * 0.55 + 0.1, 1.35 + (0.06 if k % 3 == 0 else 0))) for t in (0, 0.5, 1)]
        K.add_tube(m.glow("FF2BD6" if k % 2 else "21F3FF"), pts, [0.035] * 3, 4, point_end=False)
    # error badge "!" floating
    K.add_box(m.glow("FFE600"), Matrix.Translation((0.95, -0.2, 1.05)) @ Matrix.Diagonal((0.09, 0.09, 0.3, 1)))
    K.add_box(m.glow("FFE600"), Matrix.Translation((0.95, -0.2, 0.8)) @ Matrix.Scale(0.09, 4))
    m.budget = 12000
    return m


# ========================================================= S22 RAINBOW PUFF ===
def spore_s22_rainbow_puff():
    m = new("spore_s22_rainbow_puff", 7222, 3.0)
    m.detail = {"scale": 10.0, "strength": 0.12, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.12}
    pastel = [hx("#FFD1DC"), hx("#FFE8C2"), hx("#FFF8C2"), hx("#D4FFD8"), hx("#CDEFFF"), hx("#E3D4FF")]
    bm = K.blob(r=0.75, sx=1.25, sz=0.8, sub=3, amp=0.04, freq=2.0, seed=1221)
    K.paint(bm, lambda co, n: mix(hx("#FFFFFF"), pastel[int((co.x + 1.2) * 2.3) % 6], 0.55))
    m.tex = bm
    for k, d in enumerate(fib_dirs(26, 1222)):
        if d.z < -0.35 or (d.y < -0.5 and abs(d.x) < 0.5 and d.z < 0.55):
            continue
        p = Vector((d.x * 0.95, d.y * 0.6, d.z * 0.6 + 0.05))
        K.add_ico(bm, Matrix.Translation(p), 2, 0.35 + 0.12 * ((k * 3) % 4) / 3, color=mix(hx("#FFFFFF"), pastel[k % 6], 0.6))
    tree = K.bvh(bm)
    # big rainbow arc over the cloud
    bands = ["FF3B3B", "FF9A1F", "FFE53B", "4DFF6A", "36D6FF", "5B6BFF", "C04DFF"]
    for b, hexc in enumerate(bands):
        r = 1.75 - b * 0.11
        pts = [Vector((math.cos(math.pi * t / 30) * r, 0.25, math.sin(math.pi * t / 30) * r - 0.45)) for t in range(31)]
        K.add_tube(m.glow(hexc), pts, [0.055] * len(pts), 6, point_end=False)
    # little clouds at the arc feet
    for s in (-1, 1):
        for k in range(4):
            K.add_ico(bm, Matrix.Translation((s * 1.55 + (k - 1.5) * 0.17, 0.25, -0.45 + 0.05 * (k % 2))), 2, 0.18, color=hx("#FFFFFF"))
    # rainbow rain drips under the cloud
    for k, x in enumerate((-0.8, -0.45, -0.1, 0.25, 0.6, 0.9)):
        drip(m.glow(bands[k]), Vector((x, 0.15, -0.5)), 0.25 + 0.12 * (k % 2), 0.045, None, seed=k)
    # sparkles everywhere
    for k, d in enumerate(fib_dirs(14, 1223, 0.25)):
        p = Vector((d.x * 1.9, d.y * 1.2, d.z * 1.3 + 0.2))
        K.star_shape(m.glow(("FFFFFF", "FFE36B", "FF9EE6")[k % 3]), p, (p).normalized() + FWD * 0.5, 0.08 + 0.06 * (k % 2))
    face(m, tree, z=0.05, sep=0.32, r=0.26, iris=hx("#C04DFF"), mz=-0.27, mw=0.17, curve=0.09, blush_col=hx("#FF8FB0"))
    return m


# ======================================================= S23 VOID SPORELING ===
def spore_s23_void_sporeling():
    m = new("spore_s23_void_sporeling", 7323, 3.0)
    m.detail = {"scale": 18.0, "strength": 0.25, "speck": "#B04DFF", "speck_scale": 60.0, "speck_amt": 0.06}
    v1, v2 = hx("#05030A"), hx("#1C0B33")
    bm = K.blob(r=0.72, sub=3, amp=0.03, freq=2.0, seed=1231)
    K.paint(bm, lambda co, n: mix(v1, v2, sstep(0.2, 0.9, -n.y * 0.4 + fbm(co * 5, 3, 3) * 0.6)))
    m.tex = bm
    tree = K.bvh(bm)
    # event-horizon glow rim (thin glow shell behind)
    K.ring_tube(m.glow("B04DFF"), Vector((0, 0.1, 0)), FWD, 0.8, 0.04, 48, 6)
    # accretion disks, tilted, layered glass + glow edges
    for k, (hexc, r_in, r_out, nrm) in enumerate((("FF7A1A", 1.0, 1.55, Vector((0.15, 0.35, 1))), ("B04DFF", 1.6, 2.0, Vector((-0.1, 0.4, 1))))):
        K.flat_ring(m.glass(hexc, 0.5), Vector((0, 0.05, 0)), nrm, r_in, r_out, 72, 0.025)
        K.ring_tube(m.glow("FFC24D" if k == 0 else "E6B8FF"), Vector((0, 0.05, 0)), nrm, r_in, 0.02, 72, 5)
    # orbiting void shards
    for k, p in enumerate(orbit_points(Vector((0, 0.05, 0)), Vector((0.15, 0.35, 1)), 1.3, 7, 0.3)):
        K.crystal(m.glow(("B04DFF", "6B2BFF", "FF4DD2")[k % 3]), p, (p + Vector((0, 0, 0.6))).normalized(), 0.32, 0.06, seg=5, tip=0.5)
    # void tendrils with glowing tips
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.3
        base = Vector((math.cos(a) * 0.5, math.sin(a) * 0.5 + 0.1, -0.45))
        if base.y < -0.3 and abs(base.x) < 0.3:
            continue
        pts = [base + Vector((math.cos(a) * 0.15 * t + 0.08 * math.sin(t * 5 + k), math.sin(a) * 0.15 * t, -0.35 * t)) for t in (0, 0.5, 1, 1.5, 2)]
        K.add_tube(bm, pts, [0.09, 0.075, 0.06, 0.04, 0.02], 6, color=lambda t: mix(v2, hx("#3A1466"), t))
        K.add_ico(m.glow("E14DFF"), Matrix.Translation(pts[-1]), 1, 0.05)
    # crown of dark horns
    for s in (-1, 1):
        pts = [Vector((s * 0.35, 0.05, 0.55)), Vector((s * 0.55, 0.0, 0.85)), Vector((s * 0.5, 0.05, 1.15)), Vector((s * 0.35, 0.1, 1.3))]
        K.add_tube(bm, pts, [0.12, 0.09, 0.05, 0.02], 7, color=lambda t: mix(v2, hx("#5A1FA8"), t))
    K.crystal(m.glow("FF4DD2"), Vector((0, -0.2, 0.7)), Vector((0, -0.2, 1)), 0.4, 0.07, seg=6, tip=0.45)
    # swallowed star specks
    float_spores(m, "E6D4FF", 20, (0, 0, 0), 2.2, 1232, 0.02, 0.04)
    ey = face(m, tree, z=0.08, sep=0.27, r=0.24, glow="D14DFF", mz=-0.26, mw=0.22, curve=0.12, mouth_col=hx("#B04DFF"), fangs=2, blush=False)
    for c, nrm, r in ey:
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(c + nrm * r * 0.82 + Vector((0, 0, 0))) @ Matrix.Diagonal((0.35, 0.35, 1.0, 1)), 1, r * 0.55)
    K.brows(m, ey, v1, angle=0.4, w=1.0, h=0.18, lift=1.05, glow="7A2BFF", tree=tree)
    return m


BASE = [
    ("spore_e13_slimeling", spore_e13_slimeling),
    ("spore_e14_zombie_sprout", spore_e14_zombie_sprout),
    ("spore_e15_glow_cap", spore_e15_glow_cap),
    ("spore_l16_frost_bloom", spore_l16_frost_bloom),
    ("spore_l17_lava_puff", spore_l17_lava_puff),
    ("spore_l18_mycelian", spore_l18_mycelian),
    ("spore_m19_moon_dust", spore_m19_moon_dust),
    ("spore_m20_starling", spore_m20_starling),
    ("spore_s21_glitch", spore_s21_glitch),
    ("spore_s22_rainbow_puff", spore_s22_rainbow_puff),
    ("spore_s23_void_sporeling", spore_s23_void_sporeling),
]
