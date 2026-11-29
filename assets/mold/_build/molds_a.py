# molds_a.py - molds 02-06 (the grounded tiers, already bigger than a basic blob).
from designs_rest import *  # noqa: F401,F403
from designs_rest import K, Matrix, Vector, math, hx, mix, shade, sstep, fbm, ridge, UP
from designs_rest import fib_dirs, not_face, puffs, hairs, orbit_points, drip, std_blob, skip_front


# ================================================================ 02 BLUE ===
def mold_02_blue():
    m = K.Mold("mold_02_blue", 202)
    m.size = 3.15
    m.detail = {"scale": 18.0, "strength": 0.2, "speck": "#EAF6FF", "speck_scale": 45.0, "speck_amt": 0.12}
    deep, mid, light, rim = hx("#1F5FA8"), hx("#2E8BD0"), hx("#7CC8F2"), hx("#F2FAFF")
    bm = std_blob(m, sz=0.82, amp=0.05, freq=1.4, seed=3)

    def col(co, n):
        band = 0.5 + 0.5 * math.sin(co.z * 9 + fbm(co * 2, 2, 1) * 3)
        c = mix(deep, mid, sstep(-0.6, 0.6, co.z + fbm(co * 3, 3, 2) * 0.4))
        c = mix(c, light, band * 0.35 * sstep(-0.9, 0.2, co.z))
        return mix(c, rim, sstep(-0.55, -0.85, co.z))

    K.paint(bm, col)
    tree = K.bvh(bm)
    # white fluffy colony margin
    puffs(m, bm, 70, 21, lambda p, n: -1.05 < p.z < -0.6 and not_face(p, n, 0.8, -1.2, 0.8), 0.1, 0.2, lambda p, k: mix(rim, light, k * 0.35), big=0.17)
    # penicillus brushes: stalk -> metulae -> chains of conidia
    for i, d in enumerate(fib_dirs(26, 4)):
        if d.z < 0.25 or (d.y < -0.55 and d.z < 0.6):
            continue
        loc, nrm = K.hit_dir(tree, d)
        h = 0.55 + 0.25 * ((i * 37) % 7) / 6
        top = loc + (nrm * 0.7 + UP * 0.3).normalized() * h
        K.add_tube(bm, [loc, loc.lerp(top, 0.5) + Vector((0.03, 0, 0)), top], [0.045, 0.04, 0.035], 5, color=lambda t: mix(rim, light, t * 0.4), point_end=False)
        for k in range(3):
            a = k * 2.1 + i
            bd = (UP + Vector((math.cos(a), math.sin(a), 0)) * 0.55).normalized()
            p = top.copy()
            for j in range(4):
                p = p + bd * (0.11 if j else 0.06)
                K.add_ico(bm, Matrix.Translation(p), 0 if j else 1, 0.07 - j * 0.008, color=mix(mid, deep, j / 3) if j else light)
    ey = K.eyes(m, tree, sep=0.5, z=0.12, r=0.37, iris=hx("#1E4E8C"), look=(0.05, 0))
    K.brows(m, ey, hx("#123C6E"), angle=0.18, w=0.85, h=0.14, lift=1.15, tree=tree)
    K.mouth(m, tree, z=-0.45, w=0.36, curve=0.14, thick=0.06)
    K.blush(m, tree, sep=0.95, z=-0.3, r=0.16, color=hx("#9FD6FF"))
    return m


# =============================================================== 03 GREEN ===
def mold_03_green():
    m = K.Mold("mold_03_green", 303)
    m.size = 3.2
    m.seat = -0.5
    m.detail = {"scale": 16.0, "strength": 0.24, "speck": "#E9FFD9", "speck_scale": 50.0, "speck_amt": 0.1}
    g = [hx("#2F8F3A"), hx("#4CB548"), hx("#86D85F"), hx("#C6F59A")]
    tiers = [(1.55, 0.0, 0.55), (1.12, 0.78, 0.55), (0.72, 1.42, 0.6)]
    bm = K.new_bm()
    for ti, (r, z, sz) in enumerate(tiers):
        t = K.blob(r=r, sz=sz, sub=4 if ti == 0 else 3, amp=0.06, freq=2.2, seed=10 + ti, seat=(-0.5) if ti == 0 else None)
        for v in t.verts:
            v.co.z += z
        base = g[ti]
        K.paint(t, lambda co, n, b=base: mix(shade(b, 0.8), mix(b, g[3], 0.35), 0.5 + 0.5 * math.sin(math.hypot(co.x, co.y) * 10 + fbm(co * 3, 2, 3) * 4)))
        K.merge_into(bm, t)
        t.free()
    m.tex = bm
    tree = K.bvh(bm)
    # fluffy rim on every tier
    for ti, (r, z, sz) in enumerate(tiers):
        cnt = [36, 26, 16][ti]
        for k in range(cnt):
            a = 2 * math.pi * (k + 0.3 * (ti % 2)) / cnt
            d = Vector((math.cos(a), math.sin(a), 0))
            if ti == 1 and d.y < -0.75:
                continue
            p = Vector((0, 0, z - 0.05)) + d * r * 0.98
            K.add_ico(bm, Matrix.Translation(p), 1, 0.13 + 0.05 * math.sin(k * 2.7), color=mix(g[min(ti + 1, 3)], g[3], 0.3 + 0.3 * math.sin(k)))
    # spore cloud on the summit
    topc = Vector((0, 0, 2.0))
    for k in range(9):
        a = k * 2.4
        p = topc + Vector((math.cos(a) * 0.32, math.sin(a) * 0.32, 0.1 * math.sin(k * 3)))
        K.add_ico(bm, Matrix.Translation(p), 2, 0.2 + 0.05 * math.sin(k), color=mix(g[3], hx("#FFFFFF"), 0.4 + 0.1 * (k % 3)))
    K.add_ico(bm, Matrix.Translation(topc + UP * 0.22), 2, 0.28, color=hx("#F2FFE6"))
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.4
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, 0.35)), Vector((0, 0, 0.6)))
        top = loc + (nrm + UP * 1.4).normalized() * (0.55 + 0.12 * (k % 3))
        K.add_tube(bm, [loc, loc.lerp(top, 0.5) + Vector((0, 0, 0.05)), top], [0.04, 0.035, 0.03], 5, color=g[3], point_end=False)
        K.add_ico(bm, Matrix.Translation(top), 1, 0.11, color=hx("#FFFFFF"))
    K.eyes(m, tree, sep=0.5, z=0.62, r=0.36, iris=hx("#2C7A2F"), look=(0, -0.05))
    K.mouth(m, tree, z=0.18, w=0.34, curve=0.13, thick=0.06)
    K.blush(m, tree, sep=0.85, z=0.3, r=0.15, color=hx("#B6F08A"))
    return m


# ================================================================= 04 RED ===
def mold_04_red():
    m = K.Mold("mold_04_red", 404)
    m.size = 3.25
    m.detail = {"scale": 12.0, "strength": 0.3, "speck": "#FFB08A", "speck_scale": 38.0, "speck_amt": 0.08}
    crim, red, orange, dark = hx("#8E0F1C"), hx("#D7262E"), hx("#FF7A3C"), hx("#4A0710")
    bm = std_blob(m, amp=0.07, freq=1.8, seed=44)
    K.displace(bm, lambda co, n: -0.06 * ridge(co * 1.6, 3, 4) + 0.03)
    K.paint(bm, lambda co, n: mix(mix(dark, crim, sstep(-1.2, -0.2, co.z)), red, sstep(0.08, 0.5, ridge(co * 1.6, 3, 4))))
    tree = K.bvh(bm)
    rnd = m.rnd
    # bubbling pustules
    for p, n in K.surface_points(bm, 34, 41, lambda p, n: not_face(p, n)):
        r = 0.08 + rnd.random() * 0.14
        K.add_ico(bm, Matrix.Translation(p + n * r * 0.25), 2 if r > 0.15 else 1, r, color=mix(orange, hx("#FFD08A"), rnd.random() * 0.4))
    # thorns
    hairs(m, bm, 60, 42, lambda p, n: not_face(p, n) and p.z > -0.6, 0.18, 0.34, 0.06, lambda t, k: mix(crim, hx("#FFE0B0"), t), seg=5)
    # crest of curved horns sweeping back
    for k in range(7):
        a = -1.2 + 2.4 * k / 6
        loc, nrm = K.hit_dir(tree, Vector((math.sin(a) * 0.9, 0.35, math.cos(a))))
        L = 1.0 - abs(a) * 0.3
        pts = [loc - nrm * 0.1]
        dirv = (nrm + Vector((0, 0.5, 0.3))).normalized()
        for i in range(5):
            dirv = (dirv + Vector((0, 0.35, -0.12 * i))).normalized()
            pts.append(pts[-1] + dirv * L / 5)
        K.add_tube(bm, pts, [0.2, 0.17, 0.13, 0.09, 0.06, 0.03], 7, color=lambda t: mix(dark, hx("#FFC24D"), sstep(0.4, 1.0, t)))
    ey = K.eyes(m, tree, sep=0.5, z=0.12, r=0.37, iris=hx("#FFB000"), pupil_r=0.42)
    K.brows(m, ey, dark, angle=0.55, w=1.15, h=0.2, lift=1.0, tree=tree)
    K.mouth(m, tree, z=-0.48, w=0.45, curve=-0.08, thick=0.07, fangs=4, fang_len=0.2, grin=True)
    return m


# =============================================================== 05 BLACK ===
def mold_05_black():
    m = K.Mold("mold_05_black", 505)
    m.size = 3.3
    m.detail = {"scale": 20.0, "strength": 0.35, "speck": "#4F6B55", "speck_scale": 55.0, "speck_amt": 0.18}
    blk, soot, dgreen = hx("#151816"), hx("#2A2F2C"), hx("#21402C")
    bm = std_blob(m, amp=0.09, freq=2.0, seed=55, sz=0.92)
    K.paint(bm, lambda co, n: mix(mix(blk, soot, sstep(-0.3, 0.4, fbm(co * 3, 3, 5))), dgreen, sstep(0.15, 0.4, fbm(co * 1.5, 3, 6)) * 0.7))
    tree = K.bvh(bm)
    # sooty fuzz
    hairs(m, bm, 260, 51, lambda p, n: not_face(p, n), 0.12, 0.26, 0.04, lambda t, k: mix(blk, mix(soot, dgreen, k), t), seg=4, tilt=0.4)
    # obsidian crest
    for k in range(9):
        a = -1.25 + 2.5 * k / 8
        loc, nrm = K.hit_dir(tree, Vector((math.sin(a), 0.25, math.cos(a))))
        L = 0.85 - abs(a) * 0.25 + (0.15 if k % 2 == 0 else 0)
        K.crystal(bm, loc - nrm * 0.1, (nrm + Vector((0, 0.3, 0.2))).normalized(), L, 0.14, seg=5, color=hx("#2C2840"), tip=0.45)
    # tar drips
    for k in range(9):
        a = 2 * math.pi * k / 9 + 0.3
        loc, nrm = K.hit_dir(tree, Vector((math.cos(a), math.sin(a), -0.45)))
        if skip_front(loc):
            continue
        drip(bm, loc, 0.35 + 0.25 * ((k * 5) % 3) / 2, 0.08, hx("#0E0F10"), seed=k)
    # toxic spore motes
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.35)), Vector((0.2, 0.1, 1)), 2.0, 9, 0.3)):
        K.add_ico(m.glow("7CFF4F"), Matrix.Translation(p + Vector((0, 0, 0.2 * math.sin(k * 2)))), 1, 0.07 + 0.03 * (k % 2))
    ey = K.eyes(m, tree, sep=0.5, z=0.15, r=0.35, glow="7CFF4F", squash=0.55)
    K.brows(m, ey, hx("#46554B"), angle=0.6, w=1.2, h=0.24, lift=0.95, tree=tree)
    K.mouth(m, tree, z=-0.45, w=0.48, curve=-0.1, thick=0.07, color=hx("#050505"), fangs=6, fang_color=hx("#B8FF9E"), fang_len=0.22, grin=True)
    return m


# =========================================================== 06 GRAY FUZZ ===
def mold_06_gray_fuzz():
    m = K.Mold("mold_06_gray_fuzz", 606)
    m.size = 3.4
    m.seat = -0.95
    m.detail = {"scale": 22.0, "strength": 0.25, "speck": "#FFFFFF", "speck_scale": 60.0, "speck_amt": 0.15}
    g0, g1, g2 = hx("#5E6066"), hx("#9EA1A8"), hx("#F4F5F7")
    bm = K.blob(r=1.2, sz=0.92, amp=0.05, seed=66, seat=-0.95)
    m.tex = bm
    K.paint(bm, lambda co, n: mix(g0, g1, sstep(-0.4, 0.4, fbm(co * 3, 3, 1))))
    tree = K.bvh(bm)
    # a huge whiskery mane
    hairs(m, bm, 560, 61, lambda p, n: not_face(p, n, 0.85, -0.65, 0.75), 0.45, 0.95, 0.055, lambda t, k: mix(mix(g0, g1, k), g2, sstep(0.2, 1.0, t)), seg=4, tilt=0.3, up=0.3)
    # long sweeping hyphae
    rnd = m.rnd
    dirs = fib_dirs(18, 7)
    for k in range(18):
        d = dirs[k]
        if d.y < -0.5 and abs(d.z) < 0.6:
            continue
        loc, nrm = K.hit_dir(tree, d)
        pts = [loc]
        dirv = nrm.copy()
        for i in range(6):
            dirv = (dirv + Vector((rnd.uniform(-0.3, 0.3), 0.25, rnd.uniform(-0.2, 0.35)))).normalized()
            pts.append(pts[-1] + dirv * 0.28)
        K.add_tube(bm, pts, [0.05, 0.045, 0.04, 0.035, 0.03, 0.02, 0.012], 4, color=lambda t: mix(g1, g2, t))
    ey = K.eyes(m, tree, sep=0.42, z=0.12, r=0.36, iris=hx("#6A7488"), look=(0, 0.1))
    # bushy brows made of fur
    for c, nrm, r in ey:
        for j in range(9):
            p = c + Vector(((j - 4) * 0.06, -0.08, r * 1.15 + 0.03 * math.sin(j)))
            K.add_cone(bm, K.frame(p, Vector(((j - 4) * 0.08, -0.6, 1))), 0.06, 0.0, 0.28, 4, color=lambda t: mix(g1, g2, t))
    K.mouth(m, tree, z=-0.38, w=0.12, curve=-0.05, thick=0.06)
    return m
