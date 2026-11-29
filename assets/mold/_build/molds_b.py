# molds_b.py - molds 07-12 (bigger silhouettes, first glow, crystals, branching).
from designs_rest import K, Matrix, Vector, math, hx, mix, shade, sstep, fbm, ridge, cells, UP, INK_L
from designs_rest import fib_dirs, not_face, puffs, hairs, branch, orbit_points, heart, drip, std_blob, skip_front


# ============================================================= 07 ORANGE ===
def mold_07_orange():
    m = K.Mold("mold_07_orange", 707)
    m.size = 3.45
    m.detail = {"scale": 14.0, "strength": 0.22, "speck": "#FFE3A1", "speck_scale": 42.0, "speck_amt": 0.1}
    o1, o2, o3, br = hx("#FF8A1F"), hx("#FFB347"), hx("#E25A12"), hx("#8A3A0E")
    bm = std_blob(m, amp=0.05, freq=1.5, seed=77)

    def edge(co):
        f1, f2, _ = cells(co * 3.2, 7)
        return sstep(0.0, 0.12, f2 - f1)

    K.displace(bm, lambda co, n: 0.04 * edge(co))
    K.paint(bm, lambda co, n: mix(mix(o3, mix(o1, o2, sstep(-0.2, 0.6, co.z)), edge(co)), br, sstep(0.3, 0.45, fbm(co * 8, 2, 3)) * 0.5))
    tree = K.bvh(bm)
    # crown of orange-peel cups, each holding glowing spore beads
    for i, d in enumerate(fib_dirs(30, 9)):
        if d.z < 0.35 or (d.y < -0.6 and d.z < 0.7):
            continue
        loc, nrm = K.hit_dir(tree, d)
        s = 0.8 + 0.4 * ((i * 13) % 5) / 4
        dd = (nrm + UP * 0.6).normalized()
        K.add_cone(bm, K.frame(loc - nrm * 0.05, dd), 0.07 * s, 0.3 * s, 0.32 * s, 12, color=lambda t: mix(o3, o2, t))
        lip = loc - nrm * 0.05 + dd * (0.32 * s)
        K.add_uvs(bm, K.frame(lip, dd, scale=(0.27 * s, 0.27 * s, 0.05)), 12, 6, 1.0, color=hx("#FFD24D"))
        rot = K.frame(Vector(), dd).to_3x3()
        for k in range(3):
            a = k * 2.1 + i
            K.add_ico(m.glow("FFE14D"), Matrix.Translation(lip + rot @ Vector((math.cos(a) * 0.1 * s, math.sin(a) * 0.1 * s, 0.05))), 1, 0.055 * s)
    # little orange mushrooms around the base
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.4
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.35)))
        if skip_front(loc, 0.7):
            continue
        dd = (nrm + UP).normalized()
        top = loc + dd * 0.28
        K.add_cone(bm, K.frame(loc, dd), 0.05, 0.04, 0.28, 6, color=hx("#FFF0D6"))
        K.add_uvs(bm, K.frame(top, (nrm + UP * 2).normalized(), scale=(0.17, 0.17, 0.1)), 12, 6, 1.0, color=o3)
    ey = K.eyes(m, tree, sep=0.5, z=0.12, r=0.38, iris=hx("#B84A00"), look=(0, 0.05))
    K.brows(m, ey, br, angle=-0.25, w=0.8, h=0.14, lift=1.25, tree=tree)
    K.mouth(m, tree, z=-0.45, w=0.42, curve=0.22, thick=0.08, grin=True)
    K.blush(m, tree, sep=0.98, z=-0.3, r=0.17, color=hx("#FF5E3A"))
    return m


# ============================================================ 08 GRAY ROT ===
def mold_08_gray_rot():
    m = K.Mold("mold_08_gray_rot", 808)
    m.size = 3.5
    m.detail = {"scale": 16.0, "strength": 0.35, "speck": "#C7FF8A", "speck_scale": 40.0, "speck_amt": 0.06}
    g1, g2, rot, hole = hx("#8D9A86"), hx("#B4BFA9"), hx("#4C5A47"), hx("#1C2219")
    bm = std_blob(m, amp=0.14, freq=1.3, seed=88)

    def holes(co, n):
        f1, f2, _ = cells(co * 1.6, 3)
        return sstep(0.32, 0.18, f1) * (1 if not_face(co, n) else 0)

    def crack(co):
        return sstep(0.06, 0.0, ridge(co * 2.2, 3, 8))

    K.displace(bm, lambda co, n: -0.14 * holes(co, n) - 0.03 * crack(co))
    K.paint(bm, lambda co, n: mix(mix(mix(g1, g2, sstep(-0.2, 0.5, fbm(co * 3, 3, 1))), rot, sstep(0.1, 0.35, fbm(co * 1.4, 3, 2))), hole, max(holes(co, n), crack(co) * 0.8)))
    tree = K.bvh(bm)
    # exposed ribs on both flanks
    for side in (-1, 1):
        for k in range(4):
            z = 0.45 - k * 0.32
            pts = []
            for j in range(9):
                a = -0.9 + 1.8 * j / 8
                loc, nrm = K.hit_dir(tree, Vector((side * math.cos(a) * 0.95, math.sin(a) * 0.95, z / 1.3)))
                pts.append(loc + nrm * 0.05)
            K.add_tube(bm, pts, [0.06] * 9, 6, color=lambda t: mix(hx("#EDE6CF"), hx("#C9BE9B"), abs(t - 0.5) * 2), point_end=False)
    # glowing toxic drips
    for k in range(7):
        a = 2 * math.pi * k / 7
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.3)))
        if skip_front(loc):
            continue
        drip(m.glow("9BFF3A"), loc, 0.3 + 0.2 * (k % 3) / 2, 0.065, None, seed=k)
    # spore cloud hanging over the back
    for k, p in enumerate(orbit_points(Vector((0, 0.3, 1.55)), UP, 0.6, 7, 0.5)):
        K.add_ico(m.glass("B5FF8A", 0.45), Matrix.Translation(p + Vector((0, 0, 0.15 * math.sin(k * 2.3)))), 2, 0.2 + 0.06 * (k % 3))
    K.eyes(m, tree, sep=0.5, z=0.15, r=0.36, iris=hx("#C9B800"), sizes=(1.25, 0.75), look=(0.1, 0))
    K.mouth(m, tree, z=-0.48, w=0.42, curve=-0.04, thick=0.06, color=hx("#2A1F18"))
    for k in range(5):
        x = -0.32 + 0.16 * k
        a, _ = K.hit_front(tree, x, -0.36)
        b, _ = K.hit_front(tree, x, -0.6)
        K.add_tube(bm, [a + Vector((0, -0.05, 0)), b + Vector((0, -0.05, 0))], [0.025, 0.025], 4, color=hx("#2A1F18"), point_end=False)
    return m


# =============================================================== 09 WATER ===
def mold_09_water():
    m = K.Mold("mold_09_water", 909)
    m.size = 3.55
    m.seat = -1.12
    m.detail = {"scale": 10.0, "strength": 0.2, "speck": "#C9F6FF", "speck_scale": 50.0, "speck_amt": 0.08}
    deep, teal, aqua, foam = hx("#0B5C8A"), hx("#11A3C7"), hx("#59D8FF"), hx("#EFFFFF")
    core = K.blob(r=1.05, sz=0.9, amp=0.08, freq=2.0, seed=91)
    K.paint(core, lambda co, n: mix(deep, teal, 0.5 + 0.5 * math.sin(math.atan2(co.y, co.x) * 3 + co.z * 4 + fbm(co * 2, 3, 2) * 5)))
    m.tex = core
    shell = K.blob(r=1.5, sz=0.88, amp=0.04, freq=1.6, seed=92, seat=-1.12)
    K.merge_into(m.glass("59D8FF", 0.38), shell)
    tree = K.bvh(shell)
    shell.free()
    # curling wave crest riding on top
    for j in range(7):
        x = -0.6 + 1.2 * j / 6
        R = 0.55 - abs(x) * 0.25
        pts = []
        for i in range(10):
            a = -0.3 + i * 0.5
            pts.append(Vector((x, 0.35 - math.sin(a) * R * (1 - i * 0.04), 1.2 + (1 - math.cos(a)) * R * 0.5 + i * 0.05)))
        K.add_tube(core, pts, [0.13 - i * 0.011 for i in range(10)], 6, color=lambda t: mix(aqua, foam, sstep(0.5, 1.0, t)))
    # flagella tails
    for side in (-1, 1):
        pts = [Vector((side * 0.4, 1.1, -0.3))]
        for i in range(10):
            pts.append(pts[-1] + Vector((side * 0.05 + 0.08 * math.sin(i * 1.3), 0.22, 0.1 * math.cos(i * 1.1))))
        K.add_tube(core, pts, [0.09 * (1 - i / 11) + 0.01 for i in range(11)], 5, color=lambda t: mix(teal, aqua, t))
    # orbiting bubbles with glints
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.1)), Vector((0.3, -0.2, 1)), 2.05, 10, 0.2)):
        r = 0.1 + 0.07 * (k % 3)
        K.add_ico(m.glass("BDF4FF", 0.45), Matrix.Translation(p), 2, r)
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-0.35 * r, -0.5 * r, 0.45 * r))), 0, r * 0.22)
    K.eyes(m, tree, sep=0.5, z=0.12, r=0.37, iris=hx("#0A6FA0"), look=(0, 0.05))
    K.mouth(m, tree, z=-0.42, w=0.3, curve=0.14, thick=0.06, color=hx("#06344F"))
    K.blush(m, tree, sep=0.95, z=-0.28, r=0.16, color=hx("#7FE7FF"))
    return m


# ================================================================ 10 PINK ===
def mold_10_pink():
    m = K.Mold("mold_10_pink", 1010)
    m.size = 3.6
    m.detail = {"scale": 12.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 48.0, "speck_amt": 0.14}
    p1, p2, p3, mag = hx("#FF9CCB"), hx("#FFC4E1"), hx("#FF5FA2"), hx("#D6247A")
    lobes = [(d, 0.16, 0.38) for d in fib_dirs(14, 3, 0.2) if not (d.y < -0.7)]
    bm = std_blob(m, amp=0.03, freq=1.5, seed=101, lobes=lobes)
    K.paint(bm, lambda co, n: mix(mix(p3, p1, sstep(-1.0, 0.2, co.z)), p2, sstep(0.1, 0.4, fbm(co * 2.5, 3, 4))))
    tree = K.bvh(bm)
    puffs(m, bm, 60, 102, lambda p, n: not_face(p, n) and p.z > -0.4, 0.1, 0.22, lambda p, k: mix(p2, hx("#FFFFFF"), k * 0.5))
    # giant bloom crown of petal fronds
    c = Vector((0, 0.15, 1.42))
    for ring_i, (cnt, tilt, L, w) in enumerate(((12, 1.05, 1.25, 0.34), (9, 0.6, 1.0, 0.28))):
        for k in range(cnt):
            a = 2 * math.pi * (k + 0.5 * ring_i) / cnt
            d = Vector((math.cos(a) * math.sin(tilt), math.sin(a) * math.sin(tilt), math.cos(tilt)))
            M = K.frame(c + d * L * 0.45, d, twist=a + math.pi / 2, scale=(w, w * 0.32, L * 0.55))
            K.add_uvs(bm, M, 12, 8, 1.0, color=lambda co, cc=c, LL=L: mix(p2, mag, sstep(0.2, 1.0, (co - cc).length / LL)))
    for k in range(9):
        a = k * 2.4
        p = c + Vector((math.cos(a) * 0.14, math.sin(a) * 0.14, 0.25 + 0.06 * (k % 3)))
        K.add_ico(m.glow("FF7AD9"), Matrix.Translation(p), 1, 0.08)
        K.add_tube(bm, [c, p], [0.025, 0.02], 4, color=p2, point_end=False)
    # floating heart spores
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.3)), Vector((-0.2, 0.15, 1)), 2.1, 6, 0.6)):
        heart(m.glow("FF5FA2"), p, Vector((0, -1, 0.2)), 0.16)
    ey = K.eyes(m, tree, sep=0.5, z=0.1, r=0.38, iris=hx("#B0136A"), look=(0, 0.08))
    for c2, nrm, r in ey:
        side = 1 if c2.x > 0 else -1
        for j in range(3):
            p = c2 + Vector((side * (0.15 + j * 0.12) * r, -0.04, r * 0.75))
            K.add_cone(bm, K.frame(p, Vector((side * (0.3 + j * 0.35), -0.4, 1))), 0.035, 0.0, 0.16, 4, color=INK_L)
    K.mouth(m, tree, z=-0.42, w=0.3, curve=0.15, thick=0.06, color=hx("#7A1240"))
    K.blush(m, tree, sep=0.95, z=-0.25, r=0.19, color=hx("#FF4F8F"))
    return m


# ============================================================== 11 PURPLE ===
def mold_11_purple():
    m = K.Mold("mold_11_purple", 1111)
    m.size = 3.7
    m.detail = {"scale": 14.0, "strength": 0.25, "speck": "#E7C8FF", "speck_scale": 50.0, "speck_amt": 0.12}
    v1, v2, v3, lav = hx("#3F1A73"), hx("#6B2FA8"), hx("#9B5CE6"), hx("#E3C6FF")
    bm = std_blob(m, amp=0.07, freq=1.6, seed=111)
    K.paint(bm, lambda co, n: mix(mix(v1, v2, sstep(-1.0, 0.3, co.z + fbm(co * 2, 3, 1) * 0.5)), lav, sstep(0.05, 0.0, ridge(co * 1.8, 3, 7)) * 0.8))
    tree = K.bvh(bm)
    rnd = m.rnd

    def cluster(d, n, L, R, spread=0.5):
        loc, nrm = K.hit_dir(tree, Vector(d))
        for k in range(n):
            dd = (nrm + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 1))) * spread).normalized()
            Lk = L * (0.5 + rnd.random() * 0.6) * (1.3 if k == 0 else 1)
            Rk = R * (Lk / L)
            base = loc - nrm * 0.15 + Vector((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), rnd.uniform(-0.08, 0.08)))
            K.crystal(m.glass("C77DFF", 0.62), base, dd, Lk, Rk, seg=6)
            K.crystal(m.glow("F0C8FF"), base, dd, Lk * 0.8, Rk * 0.38, seg=6)

    # geode clusters erupting from the body
    cluster((0, 0.75, 0.75), 7, 1.15, 0.2)
    cluster((0.85, 0.35, 0.55), 5, 0.85, 0.16)
    cluster((-0.85, 0.35, 0.55), 5, 0.85, 0.16)
    cluster((0.0, 0.2, 1.0), 6, 1.0, 0.18, 0.4)
    cluster((0.7, 0.6, -0.4), 3, 0.6, 0.13)
    cluster((-0.7, 0.6, -0.4), 3, 0.6, 0.13)
    # crystal horns
    for side in (-1, 1):
        loc, nrm = K.hit_dir(tree, Vector((side * 0.6, -0.35, 0.75)))
        dd = (nrm + Vector((side * 0.5, 0.2, 0.8))).normalized()
        K.crystal(m.glass("C77DFF", 0.62), loc - nrm * 0.1, dd, 0.9, 0.17)
        K.crystal(m.glow("F0C8FF"), loc - nrm * 0.1, dd, 0.72, 0.06)
    hairs(m, bm, 40, 112, lambda p, n: not_face(p, n), 0.15, 0.28, 0.06, lambda t, k: mix(v3, lav, t), seg=6)
    ey = K.eyes(m, tree, sep=0.5, z=0.1, r=0.37, iris=hx("#8A2BE2"), look=(0.1, 0))
    K.brows(m, ey, v1, angle=0.25, w=1.0, h=0.15, lift=1.12, tree=tree)
    K.mouth(m, tree, z=-0.45, w=0.36, curve=0.1, thick=0.06, fangs=1, fang_len=0.17)
    return m


# ============================================================== 12 YELLOW ===
def mold_12_yellow():
    m = K.Mold("mold_12_yellow", 1212)
    m.size = 3.8
    m.detail = {"scale": 12.0, "strength": 0.2, "speck": "#FFF6C2", "speck_scale": 40.0, "speck_amt": 0.1}
    y1, y2, y3, org = hx("#FFC300"), hx("#FFE14D"), hx("#FFF6B0"), hx("#FF8C00")
    bm = std_blob(m, amp=0.06, freq=1.6, seed=121)
    K.displace(bm, lambda co, n: 0.05 * sstep(0.1, 0.0, ridge(co * 1.5, 3, 2)))
    K.paint(bm, lambda co, n: mix(mix(org, y1, sstep(-1.1, -0.2, co.z)), y3, sstep(0.08, 0.0, ridge(co * 1.5, 3, 2))))
    tree = K.bvh(bm)

    def tip(p, d):
        K.add_ico(m.glow("FFF27A"), Matrix.Translation(p + d * 0.05), 1, 0.08)

    # slime-mold network reaching out in branching tendrils
    seeds = [(1, 0.2, 0.1), (-1, 0.2, 0.1), (0.7, 0.7, 0.6), (-0.7, 0.7, 0.6), (0, 0.9, 0.3), (0.3, 0.2, 1), (-0.3, 0.3, 1), (0.9, 0.3, -0.5), (-0.9, 0.3, -0.5), (0, 1, -0.4)]
    for i, d in enumerate(seeds):
        loc, nrm = K.hit_dir(tree, Vector(d))
        branch(bm, loc - nrm * 0.05, nrm, 0.75, 0.085, 2, 1200 + i, lambda dep, t: mix(y1, y2, t * 0.6 + (2 - dep) * 0.2), tip, spread=0.75, up=0.1, kids=2, seg=5)
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.5)), Vector((0.2, 0.3, 1)), 2.0, 7, 0.4)):
        K.star_shape(m.glow("FFFFFF"), p, Vector((0, -1, 0.3)), 0.12)
    ey = K.eyes(m, tree, sep=0.5, z=0.15, r=0.37, iris=hx("#C77700"), look=(0, 0.1))
    K.brows(m, ey, hx("#9A5A00"), angle=-0.3, w=0.8, h=0.14, lift=1.25, tree=tree)
    loc, nrm = K.hit_front(tree, 0, -0.45)
    K.add_uvs(bm, K.frame(loc - nrm * 0.05, nrm, scale=(0.3, 0.24, 0.12)), 16, 8, 1.0, color=hx("#5A1C00"))
    K.add_uvs(bm, K.frame(loc + nrm * 0.03 + Vector((0, 0, -0.1)), nrm, scale=(0.17, 0.1, 0.06)), 12, 6, 1.0, color=hx("#FF6F7D"))
    return m
