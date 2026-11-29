# molds_c.py - molds 13-20 (structures, glow everywhere, legendary tiers).
import bmesh as _b

from designs_rest import K, Matrix, Vector, math, hx, mix, shade, sstep, fbm, ridge, cells, UP
from designs_rest import fib_dirs, not_face, puffs, hairs, branch, orbit_points, snowflake, crown, drip, std_blob, skip_front
from designs import chaikin, extrude_outline


# ========================================================= 13 CHEESE RIND ===
def mold_13_cheese_rind():
    m = K.Mold("mold_13_cheese_rind", 1313)
    m.size = 3.85
    m.seat = 0.0
    m.detail = {"scale": 16.0, "strength": 0.18, "speck": "#FFFFFF", "speck_scale": 45.0, "speck_amt": 0.08}
    ch, ch2, rind, bl, bl2, wb = hx("#FFD54A"), hx("#FFC21A"), hx("#E8A21C"), hx("#3F6FA8"), hx("#7FA9D6"), hx("#F4F7FA")
    holes = [(-0.75, 0.55, 0.28), (0.35, 0.42, 0.2), (0.95, 0.75, 0.15), (-0.1, 1.15, 0.16), (-1.1, 1.45, 0.13), (-0.55, 1.75, 0.1)]

    def hole_f(co):
        best = 0.0
        for x, z, r in holes:
            best = max(best, sstep(r, r * 0.75, math.hypot(co.x - x, co.z - z)))
        return best

    def veins(co):
        return sstep(0.07, 0.0, ridge(co * 1.6, 3, 5))

    def rind_c(co):
        c = mix(rind, ch2, sstep(-0.2, 0.4, fbm(co * 3, 3, 1)))
        c = mix(c, bl, veins(co))
        return mix(c, wb, sstep(0.2, 0.4, fbm(co * 2, 3, 9) + (co.z - 1.6) * 0.3))

    def face_c(co):
        c = mix(ch, ch2, sstep(-0.3, 0.5, fbm(co * 4, 3, 2)))
        c = mix(c, bl2, veins(co) * 0.5)
        return mix(c, shade(ch2, 0.6), hole_f(co))

    outline = chaikin([(-1.6, 0.0), (1.6, 0.0), (1.55, 0.95), (-1.4, 2.2), (-1.6, 2.1)], 3)
    extrude_outline(m, outline, 1.5, rind_c, face_c, bevel=0.18)
    bm = m.tex
    K.displace(bm, lambda co, n: -0.16 * hole_f(co) * (1 if abs(n.y) > 0.7 else 0))
    tree = K.bvh(bm)
    # blue-white mold bloom over the slope
    puffs(m, bm, 130, 131, lambda p, n: n.z > 0.35 and p.z > 0.6 and p.y > -0.45, 0.07, 0.2, lambda p, k: mix(bl2, wb, k) if k > 0.35 else mix(bl, bl2, k * 2), big=0.3)
    for i, (p, n) in enumerate(K.surface_points(bm, 14, 132, lambda p, n: n.z > 0.4 and p.z > 1.0 and p.y > -0.3)):
        h = 0.5 + 0.35 * ((i * 7) % 5) / 4
        top = p + (n + UP).normalized() * h
        K.add_tube(bm, [p, p.lerp(top, 0.5) + Vector((0.04, 0, 0)), top], [0.045, 0.04, 0.035], 5, color=lambda t: mix(wb, bl2, t), point_end=False)
        K.add_ico(bm, Matrix.Translation(top), 1, 0.13, color=mix(bl, bl2, (i % 3) / 2))
        for j in range(4):
            a = j * 1.57 + i
            K.add_ico(bm, Matrix.Translation(top + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.04))), 0, 0.06, color=wb)
    # floating cheese crumbs
    for k, p in enumerate(orbit_points(Vector((0, 0, 1.2)), Vector((0.1, 0.2, 1)), 2.15, 6, 0.9)):
        K.add_box(bm, Matrix.Translation(p) @ Matrix.Rotation(k, 4, "X") @ Matrix.Rotation(k * 0.7, 4, "Z") @ Matrix.Diagonal((0.18, 0.14, 0.12, 1)), color=ch)
    ey = K.eyes(m, tree, sep=0.45, z=0.95, r=0.34, iris=hx("#2E5C99"), look=(0.05, 0))
    K.brows(m, ey, hx("#8A5A00"), angle=0.15, w=0.85, h=0.14, lift=1.2, tree=tree)
    K.mouth(m, tree, z=0.42, w=0.34, curve=0.15, thick=0.06, color=hx("#6B3D00"))
    return m


# =============================================================== 14 SLIME ===
def mold_14_slime():
    m = K.Mold("mold_14_slime", 1414)
    m.size = 3.9
    m.seat = -1.12
    m.detail = {"scale": 9.0, "strength": 0.25, "speck": "#E8FF9C", "speck_scale": 30.0, "speck_amt": 0.12}
    s1, s2 = hx("#2E9E1F"), hx("#5CE33A")
    core = K.blob(r=1.1, sz=0.85, amp=0.1, freq=2.2, seed=141)
    K.paint(core, lambda co, n: mix(s1, s2, sstep(-0.3, 0.4, fbm(co * 3, 3, 4))))
    m.tex = core
    lobes = [(Vector((math.cos(k * 0.9), math.sin(k * 0.9), -0.55)).normalized(), 0.12, 0.25) for k in range(7)]
    shell = K.blob(r=1.5, sz=0.85, amp=0.05, freq=1.8, seed=142, seat=-1.12, lobes=lobes)
    gl = m.glass("6BFF5A", 0.5)
    K.merge_into(gl, shell)
    tree = K.bvh(shell)
    shell.free()
    # splash crown
    for k in range(10):
        a = 2 * math.pi * k / 10
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a) * 0.75, math.sin(a) * 0.75, 1.05)))
        top = loc + (nrm * 0.4 + UP).normalized() * (0.35 + 0.15 * (k % 2))
        K.add_tube(gl, [loc - nrm * 0.05, top], [0.1, 0.05], 6, point_end=False)
        K.add_ico(gl, Matrix.Translation(top + UP * 0.06), 1, 0.09)
    # goo drips
    for k in range(9):
        a = 2 * math.pi * k / 9 + 0.2
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.35)))
        if skip_front(loc):
            continue
        drip(gl, loc - nrm * 0.03, 0.35 + 0.2 * (k % 3) / 2, 0.1, None, seed=k)
    # glowing bubbles suspended inside
    for k, d in enumerate(fib_dirs(12, 5)):
        K.add_ico(m.glow("DFFF7A"), Matrix.Translation(Vector((d.x * 1.22, d.y * 1.22, d.z * 1.0))), 1, 0.06 + 0.03 * (k % 3))
    # three eyes on stalks
    fwd = Vector((0, -1, 0.15)).normalized()
    for k, x in enumerate((-0.55, 0.0, 0.55)):
        loc, nrm = K.hit_dir(tree, Vector((x, -0.55, 0.85)))
        top = loc + Vector((x * 0.5, -0.25, 0.75 + (0.2 if k == 1 else 0)))
        K.add_tube(core, [loc - nrm * 0.2, loc.lerp(top, 0.5) + Vector((x * 0.15, 0, 0)), top], [0.09, 0.075, 0.07], 6, color=s2, point_end=False)
        r = 0.27 if k == 1 else 0.22
        ec = top + UP * r * 0.6
        K.add_uvs(core, K.frame(ec, fwd, scale=(r, r, r)), 16, 10, 1.0, color=K.WHITE)
        K.add_uvs(core, K.frame(ec + fwd * r * 0.82, fwd, scale=(r * 0.55, r * 0.55, r * 0.25)), 12, 8, 1.0, color=hx("#C2185B"))
        K.add_uvs(core, K.frame(ec + fwd * r * 0.95, fwd, scale=(r * 0.3, r * 0.3, r * 0.15)), 12, 8, 1.0, color=K.INK)
        K.add_ico(core, Matrix.Translation(ec + fwd * r * 1.02 + Vector((-r * 0.2, 0, r * 0.25))), 1, r * 0.12, color=K.WHITE)
    K.mouth(m, tree, z=-0.3, w=0.55, curve=0.25, thick=0.09, color=hx("#0F3D0A"), grin=True, fangs=2, fang_len=0.18)
    return m


# ============================================================== 15 ZOMBIE ===
def mold_15_zombie():
    m = K.Mold("mold_15_zombie", 1515)
    m.size = 4.0
    m.detail = {"scale": 15.0, "strength": 0.3, "speck": "#B6FF7A", "speck_scale": 40.0, "speck_amt": 0.05}
    z1, z2, sick, brain, stitch = hx("#8F82A3"), hx("#B9AFC8"), hx("#7FA35A"), hx("#E3A1B4"), hx("#2A1E2E")
    bm = std_blob(m, amp=0.08, freq=1.6, seed=151)
    K.displace(bm, lambda co, n: 0.08 * sstep(0.55, 0.85, co.z) * (1 - ridge(co * 3.2, 2, 6) * 2.2))
    K.paint(
        bm,
        lambda co, n: mix(
            mix(mix(z1, z2, sstep(-0.2, 0.5, fbm(co * 3, 3, 1))), sick, sstep(0.18, 0.4, fbm(co * 1.6, 3, 2))),
            mix(brain, shade(brain, 0.75), sstep(0.15, 0.0, ridge(co * 3.2, 2, 6))),
            sstep(0.5, 0.75, co.z),
        ),
    )
    tree = K.bvh(bm)
    # stitched seam across the head
    pts = []
    for j in range(11):
        a = -1.1 + 2.2 * j / 10
        loc, nrm = K.hit_dir(tree, Vector((math.sin(a), -0.55, math.cos(a) * 0.7 + 0.15)))
        pts.append(loc + nrm * 0.02)
    K.add_tube(bm, pts, [0.03] * 11, 4, color=stitch, point_end=False)
    for j in range(1, 10):
        t = (pts[j + 1] - pts[j - 1]).normalized()
        side = t.cross(pts[j].normalized()).normalized()
        K.add_tube(bm, [pts[j] - side * 0.11, pts[j] + side * 0.11], [0.025, 0.025], 4, color=stitch, point_end=False)

    def club(p, d):
        K.add_uvs(m.glow("FF8A1F"), K.frame(p, d, scale=(0.09, 0.09, 0.16)), 10, 6, 1.0)

    # cordyceps antlers
    for side in (-1, 1):
        loc, nrm = K.hit_dir(tree, Vector((side * 0.45, 0.1, 1)))
        branch(bm, loc - nrm * 0.1, (nrm + Vector((side * 0.6, 0.1, 0.9))).normalized(), 0.95, 0.11, 2, 1500 + side, lambda dep, t: mix(hx("#C9A27A"), hx("#FF9A3D"), t * 0.5 + (2 - dep) * 0.25), club, spread=0.6, up=0.35, kids=2, seg=6)
    for i, d in enumerate(fib_dirs(14, 15)):
        if d.z < -0.1 or d.y < -0.5 or (abs(d.x) < 0.2 and d.z > 0.8):
            continue
        loc, nrm = K.hit_dir(tree, d)
        branch(bm, loc - nrm * 0.05, nrm, 0.42, 0.05, 0, 1600 + i, lambda dep, t: mix(hx("#C9A27A"), hx("#FFB066"), t), club, up=0.4, seg=5)
    # one normal eye, one infected glowing eye
    K.eyes(m, tree, sep=0.5, z=0.08, r=0.36, iris=hx("#C21F1F"), pupil_r=0.3, sizes=(1.0, 0.01))
    loc, nrm = K.hit_front(tree, 0.5, 0.08)
    K.add_uvs(m.glow("FF8A1F"), K.frame(loc + nrm * 0.08, nrm, scale=(0.33, 0.33, 0.22)), 14, 8, 1.0)
    K.ring_tube(bm, loc + nrm * 0.06, nrm, 0.36, 0.05, 24, 5, color=stitch)
    K.mouth(m, tree, z=-0.5, w=0.48, curve=-0.06, thick=0.08, color=hx("#1C1020"), fangs=7, fang_color=hx("#F2EAD3"), fang_len=0.17, grin=True)
    return m


# ============================================================ 16 MYCELIUM ===
def mold_16_mycelium():
    m = K.Mold("mold_16_mycelium", 1616)
    m.size = 4.1
    m.seat = -1.0
    m.detail = {"scale": 16.0, "strength": 0.22, "speck": "#FFFFFF", "speck_scale": 50.0, "speck_amt": 0.1}
    c1, c2, c3 = hx("#6B4A33"), hx("#C9A27A"), hx("#F2E3C9")
    bm = K.blob(r=1.25, sz=0.9, amp=0.08, freq=1.8, seed=161, seat=-1.0)
    m.tex = bm
    K.paint(bm, lambda co, n: mix(mix(c1, c2, sstep(-1.0, 0.1, co.z + fbm(co * 3, 3, 1) * 0.6)), c3, sstep(0.06, 0.0, ridge(co * 2.4, 3, 3))))
    tree = K.bvh(bm)
    # glowing lattice cage
    cage = _b.new()
    _b.ops.create_icosphere(cage, subdivisions=2, radius=1.75)
    cen = Vector((0, 0.08, 0.15))
    pos = {}
    for v in cage.verts:
        d = v.co.normalized()
        rr = 1.75 + 0.18 * fbm(d * 2.0, 2, 4)
        pos[v.index] = cen + Vector((d.x * rr, d.y * rr, d.z * rr * 0.95))

    def blocked(p):
        return p.z < -1.0 or (p.y < -0.55 and abs(p.x) < 1.15 and -0.95 < p.z < 1.0)

    glow = m.glow("BFF6FF")
    for e in cage.edges:
        a, b = pos[e.verts[0].index], pos[e.verts[1].index]
        mid = a.lerp(b, 0.5)
        if blocked(mid) or (a.z < -1.0 and b.z < -1.0):
            continue
        K.add_tube(glow, [a, mid - (mid - cen).normalized() * 0.08, b], [0.03, 0.025, 0.03], 4, point_end=False)
    for p in pos.values():
        if not blocked(p):
            K.add_ico(glow, Matrix.Translation(p), 1, 0.06)
    cage.free()
    # bioluminescent mushrooms
    for i, d in enumerate(fib_dirs(22, 16)):
        if d.z < -0.3 or (d.y < -0.6 and d.z < 0.55):
            continue
        loc, nrm = K.hit_dir(tree, d)
        s = 0.7 + 0.6 * ((i * 11) % 5) / 4
        dd = (nrm + UP * 0.8).normalized()
        top = loc + dd * 0.35 * s
        K.add_tube(bm, [loc - nrm * 0.05, loc.lerp(top, 0.5) + dd.cross(UP) * 0.03, top], [0.05 * s, 0.045 * s, 0.04 * s], 6, color=c3, point_end=False)
        K.add_uvs(m.glow("2EF2C9"), K.frame(top, dd, scale=(0.2 * s, 0.2 * s, 0.11 * s)), 12, 7, 1.0)
        K.add_uvs(bm, K.frame(top - dd * 0.02, dd, scale=(0.17 * s, 0.17 * s, 0.03)), 10, 5, 1.0, color=hx("#0F5E52"))
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.4)), Vector((0.2, -0.1, 1)), 2.25, 10, 0.2)):
        K.add_ico(glow, Matrix.Translation(p + Vector((0, 0, 0.18 * math.sin(k * 1.9)))), 0, 0.05)
    K.eyes(m, tree, sep=0.45, z=0.1, r=0.34, iris=hx("#14A38B"), look=(0, 0.05))
    K.mouth(m, tree, z=-0.4, w=0.28, curve=0.12, thick=0.055, color=hx("#2E1C10"))
    return m


# ================================================================ 17 SNOW ===
def mold_17_snow():
    m = K.Mold("mold_17_snow", 1717)
    m.size = 4.2
    m.detail = {"scale": 14.0, "strength": 0.12, "speck": "#DFF6FF", "speck_scale": 55.0, "speck_amt": 0.2}
    w1, ice, ice2, red = hx("#FFFFFF"), hx("#BFE6FF"), hx("#7CC7F0"), hx("#E23A4A")
    bm = std_blob(m, amp=0.05, freq=1.5, seed=171)
    K.paint(bm, lambda co, n: mix(ice2, mix(ice, w1, sstep(-0.5, 0.4, co.z + fbm(co * 2, 3, 2) * 0.4)), sstep(-1.2, -0.5, co.z)))
    tree = K.bvh(bm)
    puffs(m, bm, 70, 172, lambda p, n: p.z > 0.3 and not_face(p, n), 0.12, 0.26, lambda p, k: mix(w1, ice, k * 0.3))
    gl = m.glass("A8E8FF", 0.55)
    # ice crown
    for k in range(11):
        a = 2 * math.pi * k / 11 + math.pi / 2
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a) * 0.55, math.sin(a) * 0.55, 1)))
        L = 0.75 + (0.4 if k == 0 else 0.25 * ((k * 3) % 3) / 2)
        dd = (UP + Vector((math.cos(a), math.sin(a), 0)) * 0.3).normalized()
        K.crystal(gl, loc - nrm * 0.1, dd, L, 0.13)
        K.crystal(m.glow("E6FBFF"), loc - nrm * 0.1, dd, L * 0.75, 0.045)
    # frost spikes on the back
    for k in range(7):
        a = -1.0 + 2.0 * k / 6
        loc, nrm = K.hit_dir(tree, Vector((math.sin(a), 0.9, 0.1 + 0.25 * math.cos(a * 2))))
        K.crystal(gl, loc - nrm * 0.1, (nrm + Vector((0, 0.3, 0.4))).normalized(), 0.7, 0.12)
    # icicles under the brim
    for k in range(12):
        a = 2 * math.pi * k / 12
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.62)))
        if skip_front(loc, 0.5):
            continue
        K.add_cone(gl, K.frame(loc + nrm * 0.02, Vector((0, 0, -1))), 0.08, 0.0, 0.3 + 0.18 * (k % 3) / 2, 6, smooth=False)
    # cosy knitted scarf with tassels
    pts = []
    for k in range(33):
        a = 2 * math.pi * k / 32
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.55)))
        pts.append(loc + nrm * 0.1)
    K.add_tube(bm, pts, [0.15] * len(pts), 8, color=lambda t: red if int(t * 16) % 2 == 0 else w1, point_end=False, cap_start=False)
    knot, kn = K.hit_dir(tree, Vector((0.55, -0.8, -0.55)))
    for j in range(2):
        tail = [knot + kn * 0.12, knot + kn * 0.2 + Vector((0.1 + j * 0.15, -0.05, -0.35)), knot + kn * 0.25 + Vector((0.18 + j * 0.2, -0.05, -0.75))]
        K.add_tube(bm, tail, [0.13, 0.12, 0.11], 6, color=lambda t: red if int(t * 5) % 2 == 0 else w1, point_end=False)
    # orbiting snowflakes
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.5)), Vector((0.25, 0.15, 1)), 2.15, 7, 0.1)):
        snowflake(m.glow("D9F6FF"), p, Vector((0.2 * math.sin(k), -1, 0.3)), 0.2)
    K.eyes(m, tree, sep=0.5, z=0.12, r=0.37, iris=hx("#2D8FD6"), look=(0.05, 0.05))
    K.mouth(m, tree, z=-0.33, w=0.3, curve=0.14, thick=0.06, color=hx("#1C3A55"))
    K.blush(m, tree, sep=0.95, z=-0.2, r=0.17, color=hx("#9DD7FF"))
    return m


# ================================================================ 18 LAVA ===
def mold_18_lava():
    m = K.Mold("mold_18_lava", 1818)
    m.size = 4.3
    m.seat = -1.12
    m.detail = {"scale": 18.0, "strength": 0.3, "speck": "#FF7A1A", "speck_scale": 50.0, "speck_amt": 0.05}
    ob1, ob2, ember = hx("#1D1414"), hx("#3A2626"), hx("#FF5A00")
    core = K.blob(r=1.38, sz=0.86, amp=0.03, seed=181, seat=-1.0)
    K.merge_into(m.glow("FF6A00"), core)
    core.free()
    # obsidian crust plates, glowing seams between them
    shell = K.blob(r=1.5, sz=0.88, amp=0.06, freq=1.6, seed=182, seat=-1.12)
    seeds = fib_dirs(26, 18, 0.25)
    cell_of = {}
    for f in shell.faces:
        c = f.calc_center_median().normalized()
        cell_of[f.index] = max(range(len(seeds)), key=lambda i: c.dot(seeds[i]))
    m.tex = K.new_bm()
    for ci in range(len(seeds)):
        faces = [f for f in shell.faces if cell_of[f.index] == ci]
        if not faces:
            continue
        sub = K.new_bm()
        vmap = {}
        for f in faces:
            vs = []
            for v in f.verts:
                if v not in vmap:
                    vmap[v] = sub.verts.new(v.co)
                vs.append(vmap[v])
            sub.faces.new(vs).smooth = True
        cen = sum((v.co for v in sub.verts), Vector()) / len(sub.verts)
        for v in sub.verts:
            v.co = cen + (v.co - cen) * 0.9 + cen.normalized() * 0.03
        sub.normal_update()
        _b.ops.solidify(sub, geom=sub.faces[:], thickness=0.14)
        sub.normal_update()
        maxd = max((v.co - cen).length for v in sub.verts) or 1
        K.paint(sub, lambda co, n, cc=cen, md=maxd, s=ci: mix(mix(ob1, ob2, sstep(-0.2, 0.5, fbm(co * 4, 3, s))), ember, sstep(0.72, 1.0, (co - cc).length / md)))
        K.merge_into(m.tex, sub)
        sub.free()
    tree = K.bvh(shell)
    shell.free()

    def flame(base, h, w, hexc, phase):
        pts = [base]
        for i in range(1, 7):
            t = i / 6
            pts.append(base + Vector((0.12 * math.sin(phase + t * 4) * t, 0.1 * math.cos(phase + t * 3) * t, h * t)))
        K.add_tube(m.glow(hexc), pts, [w * (1 - (i / 6) * 0.85) for i in range(7)], 7)

    # flame crown, layered orange over yellow
    for k in range(9):
        a = 2 * math.pi * k / 9 + math.pi / 2
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1)))
        flame(loc - nrm * 0.1, 0.9 + 0.35 * ((k * 4) % 3) / 2 + (0.3 if k == 0 else 0), 0.17, "FF7A00", k)
        flame(loc - nrm * 0.02, 0.6 + 0.2 * (k % 2), 0.09, "FFD23F", k + 1.5)
    # magma drips
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.2
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.35)))
        if skip_front(loc):
            continue
        drip(m.glow("FF6A00"), loc - nrm * 0.03, 0.3 + 0.2 * (k % 3) / 2, 0.08, None, seed=k)
    # ember orbit
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.6)), Vector((0.1, 0.25, 1)), 2.2, 12, 0.3)):
        M = Matrix.Translation(p + Vector((0, 0, 0.25 * math.sin(k * 1.7)))) @ Matrix.Rotation(k, 4, "X") @ Matrix.Rotation(k * 0.5, 4, "Y") @ Matrix.Scale(0.1, 4)
        K.add_box(m.glow("FFB000" if k % 2 else "FF4A00"), M)
    ey = K.eyes(m, tree, sep=0.5, z=0.12, r=0.36, glow="FFE45C", squash=0.6)
    for c, nrm, r in ey:
        K.ring_tube(m.tex, c, nrm, r * 1.05, 0.05, 24, 5, color=ob1)
    K.brows(m, ey, hx("#5A3A30"), angle=0.55, w=1.25, h=0.24, lift=1.0, tree=tree)
    pts = []
    for i in range(11):
        t = i / 10 * 2 - 1
        loc, nrm = K.hit_front(tree, t * 0.5, -0.45 + 0.08 * t * t)
        pts.append(loc + nrm * 0.03)
    K.add_tube(m.glow("FF8A00"), pts, [0.05 + 0.06 * math.sin(math.pi * i / 10) for i in range(11)], 6, point_end=False)
    for i in (2, 4, 6, 8):
        K.add_cone(m.tex, K.frame(pts[i] + Vector((0, -0.04, 0.05)), Vector((0, -0.2, -1))), 0.06, 0.0, 0.18, 4, color=ob2, smooth=False)
    return m


# ================================================================ 19 MOON ===
def mold_19_moon():
    m = K.Mold("mold_19_moon", 1919)
    m.size = 4.8
    m.detail = {"scale": 20.0, "strength": 0.2, "speck": "#FFFFFF", "speck_scale": 60.0, "speck_amt": 0.06}
    s1, s2, s3, mare = hx("#E6E9F2"), hx("#BFC5D6"), hx("#8D95AE"), hx("#7F86A3")
    crater = [(d, 0.18 + 0.2 * ((i * 7) % 5) / 4) for i, d in enumerate(fib_dirs(24, 19, 0.4))]

    def cr(co):
        d = co.normalized()
        h = 0.0
        floor = 0.0
        face = 0.3 if not not_face(co, d) else 1.0
        for cd, r in crater:
            x = d.angle(cd) / (r * 0.75)
            if x < 1.0:
                h += -0.09 * (1 - x * x) * r / 0.3 * face
                floor = max(floor, 1 - x)
            elif x < 1.6:
                h += 0.05 * math.sin((x - 1) / 0.6 * math.pi) * r / 0.3 * face
        return h, floor

    bm = std_blob(m, amp=0.03, freq=1.5, seed=191)
    K.displace(bm, lambda co, n: cr(co)[0])
    K.paint(bm, lambda co, n: mix(mix(mix(s1, s2, sstep(-0.2, 0.4, fbm(co * 3, 3, 1))), mare, sstep(0.2, 0.42, fbm(co * 1.2, 3, 3)) * 0.6), s3, sstep(0.0, 0.6, cr(co)[1]) * 0.6))
    tree = K.bvh(bm)
    # crescent horns
    for side in (-1, 1):
        loc, nrm = K.hit_dir(tree, Vector((side * 0.6, 0.1, 0.8)))
        pts = []
        for i in range(12):
            a = i / 11 * math.pi * 0.95
            pts.append(loc + Vector((side * (0.15 + math.sin(a) * 0.55), 0.05, (1 - math.cos(a)) * 0.55)))
        K.add_tube(m.glow("FFF4B8"), pts, [0.04 + 0.13 * math.sin(math.pi * i / 11) for i in range(12)], 8)
    # tilted orbit ring with mini moons
    rn = Vector((0.22, -0.48, 1)).normalized()
    K.flat_ring(m.glass("CFE3FF", 0.4), Vector((0, 0, 0.25)), rn, 1.8, 2.15, 72, 0.04)
    K.ring_tube(m.glow("E7F0FF"), Vector((0, 0, 0.25)), rn, 2.15, 0.025, 72, 4)
    for k, p in enumerate([q for q in orbit_points(Vector((0, 0, 0.25)), rn, 1.98, 8, 0.0) if q.y > -0.6][::2][:3]):
        mm = K.blob(r=0.22 + 0.06 * k, sub=2, amp=0.15, freq=3.0, seed=190 + k)
        for v in mm.verts:
            v.co += p
        K.paint(mm, lambda co, n, s=k: mix(s2, s3, sstep(-0.1, 0.3, fbm(co * 6, 3, s))))
        K.merge_into(bm, mm)
        mm.free()
    # halo of stars
    for k, p in enumerate(orbit_points(Vector((0, 0.2, 1.4)), Vector((0, 0.3, 1)), 1.0, 8, 0.0)):
        K.star_shape(m.glow("FFFFFF"), p + Vector((0, 0, 0.12 * math.sin(k * 2))), Vector((0, -1, 0.4)), 0.13 + 0.05 * (k % 2))
    ey = K.eyes(m, tree, sep=0.5, z=0.12, r=0.36, iris=hx("#3046A8"), look=(0, 0.1))
    for c, nrm, r in ey:
        K.star_shape(m.glow("FFFFFF"), c + nrm * r * 0.9 + Vector((0.12 * r, 0, 0.2 * r)), nrm, r * 0.22)
    K.mouth(m, tree, z=-0.38, w=0.28, curve=0.12, thick=0.055, color=hx("#2B2F4A"))
    K.blush(m, tree, sep=0.95, z=-0.25, r=0.16, color=hx("#C9D4FF"))
    return m


# ========================================================== 20 KING COSMIC ===
def mold_20_king_cosmic():
    m = K.Mold("mold_20_king_cosmic", 2020)
    m.size = 5.0
    m.detail = {"scale": 10.0, "strength": 0.2, "speck": "#FFFFFF", "speck_scale": 70.0, "speck_amt": 0.22}
    navy, vio, mag, cyan = hx("#0B0F3A"), hx("#5B2BBF"), hx("#FF3FA4"), hx("#3FE0FF")
    bm = std_blob(m, amp=0.05, freq=1.5, seed=201)

    def neb(co, n):
        w = co * 1.2 + Vector((fbm(co * 1.5, 3, 1), fbm(co * 1.5, 3, 2), fbm(co * 1.5, 3, 3))) * 1.6
        a = fbm(w, 4, 5)
        b = fbm(w * 1.7, 3, 6)
        c = mix(navy, vio, sstep(-0.25, 0.25, a))
        c = mix(c, mag, sstep(0.15, 0.4, b) * 0.85)
        return mix(c, cyan, sstep(0.3, 0.5, a) * 0.7)

    K.paint(bm, neb)
    tree = K.bvh(bm)
    loc, nrm = K.hit_dir(tree, Vector((0, 0.05, 1)))
    crown(m, loc - Vector((0, 0, 0.18)), 0.62, 0.85, spikes=8)
    # star crystals erupting from the back
    for k in range(7):
        a = -1.2 + 2.4 * k / 6
        loc2, n2 = K.hit_dir(tree, Vector((math.sin(a) * 0.9, 0.85, 0.15 + 0.3 * math.cos(a * 1.5))))
        dd = (n2 + Vector((0, 0.25, 0.45))).normalized()
        L = 0.8 + 0.35 * math.cos(a)
        K.crystal(m.glass("8FE8FF", 0.55), loc2 - n2 * 0.12, dd, L, 0.15)
        K.crystal(m.glow("E9FDFF"), loc2 - n2 * 0.12, dd, L * 0.8, 0.05)
    # aurora cape flowing down the back
    for j, hexc in enumerate(("FF3FD0", "8A5BFF", "3FE0FF", "8A5BFF", "FF3FD0")):
        x = -0.7 + 0.35 * j
        loc3, n3 = K.hit_dir(tree, Vector((x, 1, 0.4)))
        pts = [loc3 - n3 * 0.1]
        for i in range(8):
            pts.append(pts[-1] + Vector((x * 0.08 + 0.06 * math.sin(i + j), 0.18, -0.22 + 0.04 * math.cos(i * 1.3))))
        K.add_tube(m.glow(hexc), pts, [0.1 * (1 - i / 9) + 0.015 for i in range(9)], 6)
    # planetary rings
    rn1 = Vector((0.22, -0.5, 1)).normalized()
    rn2 = Vector((-0.3, -0.38, 1)).normalized()
    K.flat_ring(m.glass("B49BFF", 0.42), Vector((0, 0, 0.15)), rn1, 1.8, 2.15, 72, 0.04)
    K.ring_tube(m.glow("FFD86B"), Vector((0, 0, 0.15)), rn1, 2.17, 0.03, 72, 4)
    K.ring_tube(m.glow("3FE0FF"), Vector((0, 0, 0.15)), rn2, 1.95, 0.03, 72, 4)
    # orbiting planets
    pcols = [(hx("#FF8A3D"), hx("#FFD08A")), (hx("#3FA9FF"), hx("#B8F0FF")), (hx("#C04BFF"), hx("#FF9BE0"))]
    for k, p in enumerate([q for q in orbit_points(Vector((0, 0, 0.15)), rn1, 1.98, 8, 0.2) if q.y > -0.6][::2][:3]):
        pl = K.blob(r=0.2 + 0.05 * k, sub=2, amp=0.04, seed=210 + k)
        for v in pl.verts:
            v.co += p
        K.paint(pl, lambda co, n, a=pcols[k][0], b=pcols[k][1], s=k: mix(a, b, 0.5 + 0.5 * math.sin(co.z * 22 + fbm(co * 4, 2, s) * 3)))
        K.merge_into(bm, pl)
        pl.free()
        if k == 1:
            K.ring_tube(m.glow("FFFFFF"), p, Vector((0.4, 0, 1)), 0.38, 0.018, 32, 4)
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.6)), Vector((0.1, 0.4, 1)), 2.3, 10, 0.25)):
        K.star_shape(m.glow("FFFFFF"), p + Vector((0, 0, 0.3 * math.sin(k * 1.7))), Vector((0, -1, 0.3)), 0.12 + 0.05 * (k % 3))
    ey = K.eyes(m, tree, sep=0.5, z=0.1, r=0.37, glow="7DF9FF", squash=0.7, star=True)
    K.brows(m, ey, hx("#FFC93C"), angle=0.3, w=1.05, h=0.15, lift=1.12, tree=tree)
    K.mouth(m, tree, z=-0.45, w=0.36, curve=0.1, thick=0.06, color=hx("#FFC93C"))
    return m
