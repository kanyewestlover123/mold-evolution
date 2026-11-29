# spores_a.py - spores 01-12 (Common, Uncommon, Rare).
# Design units: body radius ~1. assetbuild.py rescales to m.size studs.
# Front (face) points to -Y. Rarity escalation: Common = cute + detailed, Uncommon = props,
# Rare = props + glow accents, Epic+ (spores_b) = glow, glass and orbiting bits everywhere.

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells
from designs_rest import fib_dirs, puffs, hairs, orbit_points, drip, heart
from designs import chaikin, extrude_outline

UP = Vector((0, 0, 1))
FWD = Vector((0, -1, 0))


# ---------------------------------------------------------------- helpers ---
def new(sid, seed, size=2.0):
    m = K.Mold(sid, seed)
    m.size = size
    return m


def roundcube(bm, p=4.0, amt=1.0):
    for v in bm.verts:
        d = v.co
        L = d.length
        if L < 1e-6:
            continue
        n = d / L
        s = (abs(n.x) ** p + abs(n.y) ** p + abs(n.z) ** p) ** (-1.0 / p)
        v.co = d * (1 + (s - 1) * amt)
    bm.normal_update()


def face(m, tree, z=0.1, sep=0.38, r=0.3, iris=hx("#2B2B3A"), mz=-0.32, mw=0.22, curve=0.1, blush_col=hx("#FF8FB0"),
         brow=None, brow_angle=-0.2, fangs=0, look=(0.0, 0.0), mouth_col=K.INK, glow=None, blush=True, thick=0.05):
    ey = K.eyes(m, tree, sep=sep, z=z, r=r, iris=iris, look=look, glow=glow)
    if brow:
        K.brows(m, ey, brow, angle=brow_angle, w=0.9, h=0.16, lift=1.15, tree=tree)
    if mw > 0:
        K.mouth(m, tree, z=mz, w=mw, curve=curve, thick=thick, color=mouth_col, fangs=fangs, fang_len=0.12)
    if blush:
        K.blush(m, tree, sep=sep + r * 1.35, z=mz + 0.12, r=0.12, color=blush_col)
    return ey


def feet(m, color, xs=(-0.4, 0.4), z=-0.85, y=-0.25, r=0.2):
    for x in xs:
        K.add_ico(m.tex, Matrix.Translation((x, y, z)) @ Matrix.Diagonal((1.2, 1.4, 0.7, 1)), 2, r, color=color)


def float_spores(m, hexc, n, center, radius, seed, rmin=0.04, rmax=0.08):
    rnd = random.Random(seed)
    for d in fib_dirs(n, seed, 0.2):
        p = Vector(center) + d * radius * (0.85 + 0.3 * rnd.random())
        K.add_ico(m.glow(hexc), Matrix.Translation(p), 1, rmin + (rmax - rmin) * rnd.random())


def sporangium(bm, base, n, h, stalk, head, r=0.035, hr=0.09):
    top = base + (n + UP).normalized() * h
    mid = base.lerp(top, 0.5) + Vector((0.03, 0, 0))
    K.add_tube(bm, [base, mid, top], [r, r * 0.85, r * 0.7], 5, color=lambda t: stalk, point_end=False)
    K.add_ico(bm, Matrix.Translation(top), 1, hr, color=head)
    return top


# ================================================================ C01 CRUMB ===
def spore_c01_crumb():
    m = new("spore_c01_crumb", 2101, 1.9)
    m.detail = {"scale": 16.0, "strength": 0.28, "speck": "#6B3A12", "speck_scale": 38.0, "speck_amt": 0.12}
    crust, crust2, crumb, g1, g2, g3 = hx("#C9782E"), hx("#8E4A16"), hx("#F2D49B"), hx("#3FAE5A"), hx("#8FE08A"), hx("#D8FFC8")
    bm = K.blob(r=1.0, sx=1.08, sy=0.92, sz=0.82, sub=3, amp=0.14, freq=2.6, seed=211)
    roundcube(bm, 3.5, 0.8)
    K.displace(bm, lambda co, n: -0.05 * sstep(0.2, 0.0, cells(co * 3.2, 4)[0]))

    def col(co, n):
        holes = sstep(0.18, 0.05, cells(co * 3.2, 4)[0])
        c = mix(crust, crust2, sstep(-0.2, 0.5, fbm(co * 3, 3, 1)))
        c = mix(c, crumb, sstep(0.55, 0.85, -n.x) * 0.9)  # broken side shows the soft inside
        c = mix(c, shade(crust2, 0.6), holes * 0.6)
        moss = sstep(0.25, 0.55, co.z + 0.25 * fbm(co * 2.5, 3, 3))
        return mix(c, mix(g1, g2, sstep(-0.2, 0.4, fbm(co * 5, 2, 8))), moss)

    K.paint(bm, col)
    m.tex = bm
    tree = K.bvh(bm)
    puffs(m, bm, 90, 212, lambda p, n: n.z > 0.35 and p.z > 0.3, 0.05, 0.15, lambda p, k: mix(g1, g3, k), big=0.12)
    for i, (p, n) in enumerate(K.surface_points(bm, 7, 213, lambda p, n: n.z > 0.6 and p.z > 0.45)):
        sporangium(bm, p, n, 0.32 + 0.1 * (i % 3), g3, mix(g1, g2, (i % 3) / 2))
    float_spores(m, "B6FF8F", 6, (0, 0, 0.6), 1.25, 214)
    feet(m, crust2, z=-0.78)
    face(m, tree, z=0.05, sep=0.36, r=0.3, iris=hx("#2F7A3A"), mz=-0.36, mw=0.2)
    return m


# ================================================================= C02 FUZZ ===
def spore_c02_fuzz():
    m = new("spore_c02_fuzz", 2202, 2.0)
    m.detail = {"scale": 18.0, "strength": 0.3}
    g1, g2, g3 = hx("#8C8C99"), hx("#C9CBD6"), hx("#F0F2FA")
    bm = K.blob(r=0.9, sub=3, amp=0.05, freq=2.0, seed=221, seat=-0.8)
    K.paint(bm, lambda co, n: mix(g1, g2, sstep(-0.3, 0.5, fbm(co * 4, 3, 2) + co.z * 0.3)))
    m.tex = bm
    tree = K.bvh(bm)
    face_keep = lambda p, n: not (p.y < -0.35 and abs(p.x) < 0.75 and -0.55 < p.z < 0.45)
    hairs(m, bm, 320, 222, face_keep, 0.25, 0.55, 0.035, lambda t, k: mix(mix(g1, g2, k), g3, t), seg=4, tilt=0.35)
    # signature curl on top
    pts = [Vector((0, 0, 0.85))]
    for i in range(1, 12):
        a = i * 0.55
        pts.append(Vector((math.sin(a) * 0.25 * i / 11, -0.05, 0.85 + i * 0.07 - (0.08 * i / 11) ** 2)))
    K.add_tube(bm, pts, [0.07 * (1 - i / 14) for i in range(12)], 6, color=lambda t: mix(g2, g3, t))
    feet(m, g1, z=-0.82, r=0.18)
    ey = face(m, tree, z=0.02, sep=0.34, r=0.32, iris=hx("#5560A8"), mz=-0.34, mw=0.14, curve=0.07)
    # long lashes
    for c, nrm, r in ey:
        for k in range(3):
            a = -0.5 + k * 0.5
            base = c + Vector((math.sin(a) * r * 0.8, -0.02, r * 0.75))
            K.add_cone(bm, K.frame(base, Vector((math.sin(a) * 0.6, -0.3, 1))), 0.025, 0.0, 0.14, 4, color=K.INK)
    return m


# ================================================================= C03 DRIP ===
def teardrop(r=1.0, sub=3, point=1.7, seed=0, amp=0.02):
    bm = K.new_bm()
    import bmesh

    bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1.0)
    for v in bm.verts:
        d = v.co.normalized()
        z = d.z
        k = 1.0 + K.fbm(d * 2.0, 3, seed) * amp
        if z > 0:
            w = (1 - z) ** 0.75
            v.co = Vector((d.x * w * r * k, d.y * w * r * k, z * r * point))
        else:
            v.co = Vector((d.x * r * k, d.y * r * k, z * r * 0.92))
    for f in bm.faces:
        f.smooth = True
    bm.normal_update()
    return bm


def spore_c03_drip():
    m = new("spore_c03_drip", 2303, 2.0)
    m.detail = {"scale": 7.0, "strength": 0.12, "speck": "#FFFFFF", "speck_scale": 26.0, "speck_amt": 0.05}
    w1, w2 = hx("#2F8FE0"), hx("#9AD8FF")
    core = teardrop(0.78, seed=231)
    K.paint(core, lambda co, n: mix(w1, w2, sstep(-0.6, 0.9, co.z + 0.3 * fbm(co * 3, 2, 3))))
    m.tex = core
    shell = teardrop(1.0, seed=232)
    gl = m.glass("7FD3FF", 0.45)
    K.merge_into(gl, shell)
    tree = K.bvh(shell)
    shell.free()
    # specular streak + highlight
    K.add_tube(m.glow("FFFFFF"), [Vector((-0.55, -0.62, 0.35)), Vector((-0.42, -0.72, 0.72)), Vector((-0.22, -0.62, 1.1))], [0.04, 0.05, 0.03], 6)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation((-0.62, -0.62, 0.12)), 1, 0.06)
    # bubbles inside
    for k, d in enumerate(fib_dirs(9, 233)):
        K.add_ico(m.glass("E8F8FF", 0.6), Matrix.Translation(d * 0.62 + Vector((0, 0, 0.1))), 1, 0.05 + 0.03 * (k % 3))
    # splash crown at the base
    for k in range(9):
        a = 2 * math.pi * k / 9
        base = Vector((math.cos(a) * 0.95, math.sin(a) * 0.95, -0.82))
        top = base + Vector((math.cos(a) * 0.25, math.sin(a) * 0.25, 0.25 + 0.1 * (k % 2)))
        K.add_tube(gl, [base, top], [0.07, 0.03], 6, point_end=False)
        K.add_ico(gl, Matrix.Translation(top + UP * 0.05), 1, 0.06)
    K.flat_ring(gl, Vector((0, 0, -0.9)), UP, 0.6, 1.25, 40, 0.03)
    # falling mini drops
    for k, (x, y) in enumerate(((0.75, 0.4), (-0.8, 0.3), (0.5, 0.75))):
        drip(gl, Vector((x, y, -0.2 - 0.15 * k)), 0.12, 0.05, None, seed=k)
    face(m, tree, z=-0.12, sep=0.33, r=0.29, iris=hx("#1D5FA8"), mz=-0.48, mw=0.16, curve=0.09)
    return m


# ================================================================ C04 SPECK ===
def spore_c04_speck():
    m = new("spore_c04_speck", 2404, 1.8)
    m.detail = {"scale": 20.0, "strength": 0.35, "speck": "#4A4A5A", "speck_scale": 50.0, "speck_amt": 0.12}
    b1, b2 = hx("#15141C"), hx("#3A3746")
    bm = K.blob(r=0.82, sub=3, amp=0.06, freq=2.5, seed=241, seat=-0.72)
    K.paint(bm, lambda co, n: mix(b1, b2, sstep(-0.2, 0.6, fbm(co * 5, 3, 1))))
    m.tex = bm
    tree = K.bvh(bm)
    rnd = random.Random(242)
    for d in fib_dirs(46, 243, 0.12):
        if d.y < -0.45 and abs(d.z) < 0.6 and abs(d.x) < 0.7:
            continue
        loc, nrm = K.hit_dir(tree, d)
        L = 0.22 + 0.2 * rnd.random()
        K.add_cone(bm, K.frame(loc - nrm * 0.03, nrm), 0.07, 0.0, L, 5, color=lambda t: mix(b2, b1, t))
    # three orbiting baby specks with glowing cores
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.1)), Vector((0.2, 0.1, 1)), 1.25, 3, 0.6)):
        K.add_ico(bm, Matrix.Translation(p), 2, 0.14, color=b2)
        K.add_ico(m.glow("9CFF6B"), Matrix.Translation(p + Vector((0, -0.12, 0.02))), 1, 0.05)
    feet(m, b2, xs=(-0.3, 0.3), z=-0.75, r=0.15)
    face(m, tree, z=0.05, sep=0.3, r=0.3, iris=hx("#7BD34A"), mz=-0.33, mw=0.13, curve=0.07, mouth_col=hx("#FF7AA8"), thick=0.045)
    return m


# =============================================================== U05 SPONGE ===
def spore_u05_sponge():
    m = new("spore_u05_sponge", 2505, 2.1)
    m.detail = {"scale": 22.0, "strength": 0.3, "speck": "#B38A00", "speck_scale": 55.0, "speck_amt": 0.15}
    y1, y2, sc1, sc2, foam = hx("#FFD84A"), hx("#FFB91F"), hx("#1F7A3A"), hx("#3DB25C"), hx("#FFFFFF")
    bm = K.blob(r=1.0, sx=1.15, sy=0.75, sz=0.7, sub=4, amp=0.02, freq=2.0, seed=251)
    roundcube(bm, 6.0, 1.0)
    K.displace(bm, lambda co, n: -0.07 * sstep(0.16, 0.04, cells(co * 3.8, 5)[0]))

    def col(co, n):
        hole = sstep(0.16, 0.04, cells(co * 3.8, 5)[0])
        c = mix(y1, y2, sstep(-0.3, 0.5, fbm(co * 3, 3, 2)))
        c = mix(c, shade(y2, 0.55), hole)
        top = sstep(0.38, 0.5, co.z)
        return mix(c, mix(sc1, sc2, sstep(-0.3, 0.5, fbm(co * 14, 2, 3))), top)

    K.paint(bm, col)
    m.tex = bm
    tree = K.bvh(bm)
    # foam on top + bubbles around
    puffs(m, bm, 40, 252, lambda p, n: n.z > 0.7 and p.z > 0.5, 0.08, 0.2, lambda p, k: mix(foam, hx("#DDF3FF"), k), big=0.15)
    for k, d in enumerate(fib_dirs(10, 253)):
        if d.y < -0.3:
            continue
        p = Vector((d.x * 1.55, d.y * 1.2, d.z * 1.1 + 0.2))
        r = 0.08 + 0.06 * (k % 3)
        K.add_uvs(m.glass("E6F7FF", 0.35), Matrix.Translation(p), 14, 8, r)
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-r * 0.4, -r * 0.6, r * 0.4))), 0, r * 0.22)
    feet(m, y2, xs=(-0.55, 0.55), z=-0.72, r=0.17)
    for s in (-1, 1):  # little arms
        K.add_tube(bm, [Vector((s * 1.1, -0.1, -0.05)), Vector((s * 1.38, -0.25, 0.1)), Vector((s * 1.5, -0.35, 0.32))], [0.08, 0.07, 0.06], 6, color=lambda t: y2, point_end=False)
        K.add_ico(bm, Matrix.Translation((s * 1.52, -0.38, 0.38)), 1, 0.1, color=y2)
    face(m, tree, z=0.02, sep=0.42, r=0.3, iris=hx("#3A6FD8"), mz=-0.32, mw=0.28, curve=0.14, brow=shade(y2, 0.5), fangs=2)
    return m


# =========================================================== U06 DUST BUNNY ===
def spore_u06_dust_bunny():
    m = new("spore_u06_dust_bunny", 2606, 2.3)
    m.detail = {"scale": 20.0, "strength": 0.3, "speck": "#5E5A66", "speck_scale": 48.0, "speck_amt": 0.12}
    d1, d2, d3, pink = hx("#7D7887"), hx("#B4AFBD"), hx("#E3DEEA"), hx("#FF9EC4")
    bm = K.blob(r=0.85, sz=0.92, sub=3, amp=0.07, freq=2.2, seed=261, seat=-0.72)
    K.paint(bm, lambda co, n: mix(d1, d2, sstep(-0.4, 0.4, fbm(co * 4, 3, 1) + co.z * 0.4)))
    m.tex = bm
    tree = K.bvh(bm)
    keep = lambda p, n: not (p.y < -0.3 and abs(p.x) < 0.7 and -0.5 < p.z < 0.45)
    hairs(m, bm, 240, 262, keep, 0.15, 0.4, 0.03, lambda t, k: mix(mix(d1, d2, k), d3, t), seg=4, tilt=0.6)
    # tall ears with pink inside, one flopped
    for s, flop in ((-1, 0.0), (1, 0.9)):
        base = Vector((s * 0.38, 0.05, 0.62))
        d = (Vector((s * 0.25, 0.05, 1)) + Vector((s * flop, 0, -flop * 0.6))).normalized()
        L = 1.05
        mid = base + d * L * 0.5
        tip = base + d * L + Vector((s * flop * 0.25, 0, -flop * 0.25))
        K.add_tube(bm, [base, mid, tip], [0.16, 0.18, 0.08], 8, color=lambda t: mix(d2, d3, t))
        K.add_tube(bm, [base + FWD * 0.1, mid + FWD * 0.12, tip + FWD * 0.06], [0.08, 0.1, 0.04], 6, color=lambda t: pink)
    # tail
    K.add_ico(bm, Matrix.Translation((0, 0.85, -0.25)), 2, 0.25, color=d3)
    # floating dust motes
    float_spores(m, "F3EEFF", 10, (0, 0, 0.1), 1.35, 264, 0.025, 0.05)
    ey = face(m, tree, z=0.08, sep=0.3, r=0.27, iris=hx("#7A4BB8"), mz=-0.3, mw=0.1, curve=0.03, blush_col=pink)
    loc, nrm = K.hit_front(tree, 0, -0.14)
    K.add_ico(bm, Matrix.Translation(loc + nrm * 0.04) @ Matrix.Diagonal((1.3, 1, 0.9, 1)), 1, 0.07, color=pink)
    loc, nrm = K.hit_front(tree, 0, -0.38)
    for s in (-1, 1):
        K.add_box(bm, Matrix.Translation(loc + nrm * 0.02 + Vector((s * 0.045, 0, -0.06))) @ Matrix.Diagonal((0.08, 0.04, 0.11, 1)), color=K.WHITE)
    feet(m, d2, xs=(-0.35, 0.35), z=-0.74, r=0.18)
    return m


# =========================================================== U07 DAMP PATCH ===
def spore_u07_damp_patch():
    m = new("spore_u07_damp_patch", 2707, 2.3)
    m.detail = {"scale": 12.0, "strength": 0.3, "speck": "#A8E6CF", "speck_scale": 40.0, "speck_amt": 0.08}
    t1, t2, moss, moss2, cap, stem = hx("#1E5A52"), hx("#3E8C6E"), hx("#6BBF3A"), hx("#B4F06A"), hx("#C46A2B"), hx("#F2E6C8")
    lobes = [(Vector((math.cos(a), math.sin(a), -0.2)).normalized(), 0.18, 0.4) for a in (0.3, 1.6, 2.7, 3.9, 5.1)]
    bm = K.blob(r=1.0, sx=1.25, sy=1.1, sz=0.5, sub=4, amp=0.08, freq=1.8, seed=271, lobes=lobes, seat=-0.38, seat_soft=0.05)
    K.paint(bm, lambda co, n: mix(mix(t1, t2, sstep(-0.3, 0.5, fbm(co * 3, 3, 1))), moss, sstep(0.1, 0.4, fbm(co * 4, 3, 5) + co.z * 0.6)))
    m.tex = bm
    tree = K.bvh(bm)
    puffs(m, bm, 70, 272, lambda p, n: n.z > 0.5 and not (p.y < -0.4 and abs(p.x) < 0.8), 0.05, 0.13, lambda p, k: mix(moss, moss2, k), big=0.12)
    # little mushroom grove
    for k, (x, y, h) in enumerate(((-0.75, 0.35, 0.6), (-0.45, 0.6, 0.85), (0.55, 0.45, 0.7), (0.85, 0.15, 0.45), (0.05, 0.75, 0.55))):
        loc, _, _, _ = tree.ray_cast(Vector((x, y, 5)), Vector((0, 0, -1)))
        top = loc + Vector((0.04 * (k % 2), 0, h))
        K.add_tube(bm, [loc, loc.lerp(top, 0.5) + Vector((0.03, 0, 0)), top], [0.07, 0.06, 0.055], 6, color=lambda t: stem, point_end=False)
        K.add_uvs(bm, Matrix.Translation(top) @ Matrix.Diagonal((1, 1, 0.55, 1)), 14, 8, 0.2 + 0.05 * (k % 2), color=cap)
        for j in range(5):
            a = j * 1.26 + k
            K.add_ico(bm, Matrix.Translation(top + Vector((math.cos(a) * 0.13, math.sin(a) * 0.13, 0.07))), 0, 0.03, color=stem)
    # water beads
    for k, (p, n) in enumerate(K.surface_points(bm, 9, 273, lambda p, n: n.z > 0.6)):
        K.add_uvs(m.glass("BFF5FF", 0.5), Matrix.Translation(p + n * 0.04) @ Matrix.Diagonal((1, 1, 0.7, 1)), 12, 6, 0.06 + 0.03 * (k % 2))
    K.flat_ring(m.glass("5FD0C0", 0.35), Vector((0, 0, -0.4)), UP, 0.9, 1.75, 48, 0.02)
    face(m, tree, z=-0.02, sep=0.36, r=0.27, iris=hx("#1F6E5A"), mz=-0.24, mw=0.2, curve=0.08, look=(0, 0.3))
    return m


# ============================================================= U08 OLD SOCK ===
def spore_u08_old_sock():
    m = new("spore_u08_old_sock", 2808, 2.3)
    m.detail = {"scale": 30.0, "strength": 0.25, "speck": "#8A8676", "speck_scale": 60.0, "speck_amt": 0.1}
    wool, wool2, red, cream, mold1, mold2 = hx("#D8D2C2"), hx("#B8B09C"), hx("#D83A3A"), hx("#FFF4DE"), hx("#6E9B3A"), hx("#A8D65A")
    pts = [Vector((0, 0, 1.15)), Vector((0, 0, 0.6)), Vector((0, 0, 0.05)), Vector((0.05, 0, -0.35)), Vector((0.35, 0, -0.62)), Vector((0.8, 0, -0.7)), Vector((1.12, 0, -0.62))]
    radii = [0.5, 0.48, 0.47, 0.46, 0.43, 0.42, 0.38]

    def sock_col(t):
        if t < 0.18:
            return red if int(t * 50) % 2 == 0 else cream
        if t > 0.86:
            return red
        if 0.5 < t < 0.62:
            return red  # heel
        return wool

    K.add_tube(m.tex, pts, radii, 20, color=sock_col, cap_start=False, point_end=False)
    bm = m.tex
    # subdivide-free roughening + mold paint by position
    K.displace(bm, lambda co, n: 0.02 * fbm(co * 6, 2, 3))
    lay = K.col_layer(bm)
    for v in bm.verts:
        c = tuple(v[lay][:3])
        mm = sstep(0.25, 0.45, fbm(v.co * 2.4, 3, 7))
        if mm > 0:
            srgb = tuple(1.055 * (x ** (1 / 2.4)) - 0.055 if x > 0.0031308 else x * 12.92 for x in c)
            v[lay] = (*K.lin(mix(srgb, mix(mold1, mold2, mm), mm * 0.85)), 1.0)
    # cuff ring and opening with mold bursting out
    K.ring_tube(bm, Vector((0, 0, 1.15)), UP, 0.5, 0.08, 32, 6, color=cream)
    K.add_cone(bm, Matrix.Translation((0, 0, 1.0)), 0.45, 0.42, 0.12, 20, color=shade(wool2, 0.5))
    for k, d in enumerate(fib_dirs(26, 281)):
        if d.z < 0.1:
            continue
        p = Vector((d.x * 0.35, d.y * 0.35, 1.12 + d.z * 0.18))
        K.add_ico(bm, Matrix.Translation(p), 1, 0.08 + 0.05 * (k % 3), color=mix(mold1, mold2, (k % 4) / 3))
    # stink waves
    for k in range(3):
        a = k * 2.1
        base = Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 1.3))
        wave = [base + Vector((0.09 * math.sin(i * 1.4 + k), 0, i * 0.12)) for i in range(7)]
        K.add_tube(m.glow("A6FF4D"), wave, [0.03] * 7, 5)
    # hole at the toe with a peeking toe-light
    K.add_uvs(bm, K.frame(Vector((1.25, 0, -0.62)), Vector((1, 0, 0.1)), scale=(0.16, 0.12, 0.05)), 12, 6, 1.0, color=K.INK)
    K.add_ico(m.glow("FFE45C"), Matrix.Translation((1.27, 0, -0.62)), 1, 0.06)
    # patches
    K.add_box(bm, K.frame(Vector((0.42, 0.0, 0.25)), Vector((1, 0.2, 0))) @ Matrix.Diagonal((0.3, 0.3, 0.04, 1)), color=hx("#4A78C8"))
    tree = K.bvh(bm)
    face(m, tree, z=0.45, sep=0.22, r=0.22, iris=hx("#8A5A2B"), mz=0.12, mw=0.17, curve=-0.06, brow=shade(wool2, 0.5), brow_angle=0.3, look=(0.2, 0))
    return m


# ============================================================ R09 POND PUFF ===
def spore_r09_pond_puff():
    m = new("spore_r09_pond_puff", 2909, 2.3)
    m.detail = {"scale": 12.0, "strength": 0.2, "speck": "#FFFFFF", "speck_scale": 34.0, "speck_amt": 0.08}
    b1, b2, belly, pad, pad2, lotus = hx("#1B7FA6"), hx("#4FC7D9"), hx("#E8FBF5"), hx("#2E9A44"), hx("#7CD65B"), hx("#FF8AC2")
    bm = K.blob(r=0.9, sz=0.9, sub=3, amp=0.04, freq=2.0, seed=291)
    K.paint(bm, lambda co, n: mix(mix(b1, b2, sstep(-0.4, 0.6, co.z + 0.2 * fbm(co * 3, 2, 1))), belly, sstep(-0.3, -0.65, co.z) * 0.9 + sstep(0.0, 0.3, -fbm(co * 6, 2, 4)) * 0.0))
    m.tex = bm
    tree = K.bvh(bm)
    # spikes with spots
    for d in fib_dirs(40, 292, 0.1):
        if d.y < -0.5 and abs(d.z) < 0.55:
            continue
        loc, nrm = K.hit_dir(tree, d)
        K.add_cone(bm, K.frame(loc - nrm * 0.02, nrm), 0.05, 0.0, 0.18, 4, color=lambda t: mix(belly, b2, t))
    for p, n in K.surface_points(bm, 22, 293, lambda p, n: n.z > -0.1 and not (p.y < -0.5 and abs(p.x) < 0.6)):
        K.add_uvs(bm, K.frame(p + n * 0.01, n, scale=(0.07, 0.07, 0.02)), 8, 4, 1.0, color=hx("#0E4D6E"))
    # fins + tail
    for s in (-1, 1):
        K.add_cone(bm, K.frame(Vector((s * 0.85, 0, 0)), Vector((s, 0.2, -0.2)), scale=(1, 0.25, 1)), 0.3, 0.05, 0.45, 8, color=lambda t: mix(b2, hx("#FFB347"), t))
    K.add_cone(bm, K.frame(Vector((0, 0.85, 0)), Vector((0, 1, 0.2)), scale=(1, 0.2, 1)), 0.18, 0.42, 0.45, 10, color=lambda t: mix(b2, hx("#FFB347"), t))
    # lily-pad hat with a lotus
    hat_c = Vector((0.1, 0.05, 0.92))
    K.add_cone(bm, K.frame(hat_c, Vector((0.15, 0.1, 1))), 0.62, 0.6, 0.06, 28, color=lambda t: mix(pad, pad2, t))
    for k in range(10):
        a = 2 * math.pi * k / 10
        K.add_box(bm, K.frame(hat_c + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.07)), UP, twist=a) @ Matrix.Diagonal((0.5, 0.015, 0.01, 1)), color=shade(pad, 0.7))
    lc = hat_c + Vector((0.05, 0.05, 0.1))
    for ring_i, (n_pet, L, tilt) in enumerate(((8, 0.32, 0.8), (6, 0.25, 0.45))):
        for k in range(n_pet):
            a = 2 * math.pi * k / n_pet + ring_i * 0.4
            d = Vector((math.cos(a) * math.sin(tilt), math.sin(a) * math.sin(tilt), math.cos(tilt)))
            K.add_cone(bm, K.frame(lc, d, scale=(1, 0.45, 1)), 0.1, 0.0, L, 6, color=lambda t: mix(shade(lotus, 1.3), lotus, t))
    K.add_ico(m.glow("FFE45C"), Matrix.Translation(lc + UP * 0.08), 1, 0.08)
    # orbiting water ring + bubbles
    K.ring_tube(m.glass("8FE6FF", 0.45), Vector((0, 0, -0.1)), Vector((0.15, 0.1, 1)), 1.35, 0.05, 48, 6)
    for k, p in enumerate(orbit_points(Vector((0, 0, -0.1)), Vector((0.15, 0.1, 1)), 1.35, 5, 0.3)):
        K.add_uvs(m.glass("D8F8FF", 0.4), Matrix.Translation(p), 12, 6, 0.1 + 0.03 * (k % 2))
    ey = face(m, tree, z=0.05, sep=0.36, r=0.3, iris=hx("#1E6B8F"), mz=-0.33, mw=0.0)
    loc, nrm = K.hit_front(tree, 0, -0.33)
    K.ring_tube(bm, loc + nrm * 0.05, nrm, 0.07, 0.035, 16, 5, color=hx("#FF7A9A"))
    return m


# =========================================================== R10 CHEESE BIT ===
def spore_r10_cheese_bit():
    m = new("spore_r10_cheese_bit", 3010, 2.3)
    m.detail = {"scale": 16.0, "strength": 0.16, "speck": "#FFFFFF", "speck_scale": 45.0, "speck_amt": 0.06}
    ch, ch2, rind, bl, bl2, wb = hx("#FFD54A"), hx("#FFC21A"), hx("#E89A1C"), hx("#3F6FA8"), hx("#86B2E0"), hx("#F4F7FA")
    holes = [(-0.55, 0.35, 0.2), (0.4, 0.3, 0.14), (0.85, 0.55, 0.1), (-0.15, 0.85, 0.13), (-0.85, 1.05, 0.1)]

    def hole_f(co):
        return max(sstep(r, r * 0.7, math.hypot(co.x - x, co.z - z)) for x, z, r in holes)

    veins = lambda co: sstep(0.06, 0.0, ridge(co * 1.9, 3, 5))
    rind_c = lambda co: mix(mix(rind, ch2, sstep(-0.2, 0.4, fbm(co * 3, 3, 1))), bl, veins(co))
    face_c = lambda co: mix(mix(mix(ch, ch2, sstep(-0.3, 0.5, fbm(co * 4, 3, 2))), bl2, veins(co) * 0.5), shade(ch2, 0.55), hole_f(co))
    outline = chaikin([(-1.25, 0.0), (1.25, 0.0), (1.2, 0.7), (-1.1, 1.65), (-1.25, 1.55)], 3)
    extrude_outline(m, outline, 1.1, rind_c, face_c, bevel=0.14)
    bm = m.tex
    K.displace(bm, lambda co, n: -0.12 * hole_f(co) * (1 if abs(n.y) > 0.7 else 0))
    tree = K.bvh(bm)
    puffs(m, bm, 70, 301, lambda p, n: n.z > 0.35 and p.z > 0.45 and p.y > -0.35, 0.05, 0.14, lambda p, k: mix(bl2, wb, k) if k > 0.4 else mix(bl, bl2, k * 2), big=0.13)
    for i, (p, n) in enumerate(K.surface_points(bm, 8, 302, lambda p, n: n.z > 0.45 and p.z > 0.8 and p.y > -0.25)):
        top = sporangium(bm, p, n, 0.3 + 0.08 * (i % 3), wb, mix(bl, bl2, (i % 3) / 2))
        if i % 3 == 0:
            K.add_ico(m.glow("7FC8FF"), Matrix.Translation(top + UP * 0.08), 0, 0.04)
    # toothpick flag
    tp0 = Vector((-0.75, 0.0, 1.25))
    tp1 = tp0 + Vector((0.1, 0, 0.95))
    K.add_cone(bm, K.frame(tp0, tp1 - tp0), 0.03, 0.02, (tp1 - tp0).length, 6, color=hx("#E8C58A"))
    flag = tp1 - Vector((0, 0, 0.08))
    K.add_box(bm, Matrix.Translation(flag + Vector((0.24, 0, -0.1))) @ Matrix.Rotation(-0.1, 4, "Y") @ Matrix.Diagonal((0.45, 0.02, 0.26, 1)), color=hx("#E53935"))
    K.star_shape(m.glow("FFFFFF"), flag + Vector((0.24, -0.02, -0.1)), FWD, 0.08, 5)
    for k, p in enumerate(orbit_points(Vector((0, 0, 0.75)), Vector((0.1, 0.2, 1)), 1.6, 5, 0.7)):
        K.add_box(bm, Matrix.Translation(p) @ Matrix.Rotation(k, 4, "X") @ Matrix.Rotation(k * 0.7, 4, "Z") @ Matrix.Diagonal((0.14, 0.11, 0.09, 1)), color=ch)
    face(m, tree, z=0.6, sep=0.36, r=0.27, iris=hx("#2E5C99"), mz=0.18, mw=0.24, curve=0.12, brow=hx("#8A5A00"), mouth_col=hx("#6B3D00"))
    return m


# ============================================================= R11 WET BOOT ===
def spore_r11_wet_boot():
    m = new("spore_r11_wet_boot", 3111, 2.4)
    m.detail = {"scale": 14.0, "strength": 0.2, "speck": "#6B4A12", "speck_scale": 40.0, "speck_amt": 0.12}
    y1, y2, sole, mud, capc, dot, stem = hx("#FFC928"), hx("#E89B00"), hx("#3B2A20"), hx("#6E4B2A"), hx("#E23B3B"), hx("#FFFFFF"), hx("#F4EBD0")
    bm = m.tex
    shaft = [Vector((0, 0, -0.55)), Vector((0, 0, 0.1)), Vector((0, 0, 0.75)), Vector((0, 0, 1.15))]
    K.add_tube(bm, shaft, [0.55, 0.52, 0.53, 0.58], 22, color=lambda t: y1, cap_start=True, point_end=False)
    foot = K.blob(r=0.6, sx=1.5, sy=0.95, sz=0.55, sub=3, amp=0.02, seed=311)
    for v in foot.verts:
        v.co += Vector((-0.35, -0.05, -0.75))
    K.merge_into(bm, foot)
    foot.free()
    K.add_box(bm, Matrix.Translation((-0.35, -0.05, -1.05)) @ Matrix.Diagonal((1.85, 1.2, 0.14, 1)), color=sole)
    for k in range(7):
        K.add_box(bm, Matrix.Translation((-1.15 + k * 0.27, -0.05, -1.13)) @ Matrix.Diagonal((0.12, 1.15, 0.06, 1)), color=shade(sole, 0.7))
    lay = K.col_layer(bm)
    for v in bm.verts:
        z = v.co.z
        c = mix(y1, y2, sstep(-0.2, 0.6, fbm(v.co * 3, 3, 2)))
        if v.co.z < -0.98:
            continue
        c = mix(c, mud, sstep(-0.55, -0.85, z + 0.15 * fbm(v.co * 4, 2, 5)))
        v[lay] = (*K.lin(c), 1.0)
    K.ring_tube(bm, Vector((0, 0, 1.15)), UP, 0.58, 0.07, 32, 6, color=y2)
    K.add_cone(bm, Matrix.Translation((0, 0, 1.0)), 0.52, 0.52, 0.12, 22, color=hx("#2A2A2A"))
    # mushrooms growing out of the boot
    for k, (x, y, h, r) in enumerate(((-0.15, 0.1, 0.75, 0.32), (0.25, -0.05, 0.5, 0.22), (0.05, 0.3, 0.35, 0.18))):
        base = Vector((x, y, 1.05))
        top = base + Vector((x * 0.4, 0, h))
        K.add_tube(bm, [base, base.lerp(top, 0.5) + Vector((0.04, 0, 0)), top], [0.08, 0.07, 0.065], 6, color=lambda t: stem, point_end=False)
        K.add_uvs(bm, Matrix.Translation(top) @ Matrix.Diagonal((1, 1, 0.6, 1)), 16, 8, r, color=capc)
        for j in range(7):
            a = j * 0.9 + k
            el = 0.35 + 0.25 * (j % 2)
            K.add_ico(bm, Matrix.Translation(top + Vector((math.cos(a) * r * math.cos(el), math.sin(a) * r * math.cos(el), r * 0.6 * math.sin(el) + 0.01))), 0, r * 0.14, color=dot)
    float_spores(m, "FFE1A0", 6, (0, 0, 1.7), 0.6, 312)
    # puddle + drips
    K.flat_ring(m.glass("8FD6FF", 0.4), Vector((-0.3, 0, -1.18)), UP, 0.3, 1.6, 48, 0.02)
    for k, (x, y) in enumerate(((0.45, -0.3), (-0.4, 0.45), (0.5, 0.35))):
        drip(m.glass("9FE0FF", 0.55), Vector((x * 1.12, y * 1.12, 0.95 - 0.3 * k)), 0.22, 0.05, None, seed=k)
    tree = K.bvh(bm)
    face(m, tree, z=0.35, sep=0.24, r=0.24, iris=hx("#3A6FD8"), mz=0.0, mw=0.2, curve=0.1, brow=shade(y2, 0.5))
    return m


# =========================================================== R12 RUSTY GEAR ===
def spore_r12_rusty_gear():
    m = new("spore_r12_rusty_gear", 3212, 2.4)
    m.detail = {"scale": 18.0, "strength": 0.35, "speck": "#E2752B", "speck_scale": 50.0, "speck_amt": 0.18}
    st1, st2, rust, rust2, moss, moss2 = hx("#6E7378"), hx("#9AA1A8"), hx("#A8461C"), hx("#D9752E"), hx("#4E8A2E"), hx("#9FD45A")
    bm = m.tex
    axis = FWD
    M = K.frame(Vector((0, 0.18, 0)), axis)
    K.add_cone(bm, M, 1.0, 1.0, 0.36, 40, color=st1, smooth=False)
    teeth = 12
    for k in range(teeth):
        a = 2 * math.pi * k / teeth
        p = Vector((math.cos(a) * 1.08, 0, math.sin(a) * 1.08))
        K.add_box(bm, Matrix.Translation(p) @ Matrix.Rotation(-a, 4, "Y") @ Matrix.Diagonal((0.32, 0.36, 0.3, 1)), color=st1)
    K.ring_tube(bm, Vector((0, -0.2, 0)), axis, 0.78, 0.07, 40, 6, color=st2)
    # spokes holes (dark)
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        K.add_uvs(bm, K.frame(Vector((math.cos(a) * 0.62, -0.19, math.sin(a) * 0.62)), axis, scale=(0.13, 0.13, 0.02)), 10, 4, 1.0, color=hx("#1E1A18"))
    K.add_cone(bm, K.frame(Vector((0, -0.2, 0)), axis), 0.32, 0.28, 0.08, 20, color=st2)
    lay = K.col_layer(bm)
    for v in bm.verts:
        c = tuple(v[lay][:3])
        srgb = tuple(1.055 * (x ** (1 / 2.4)) - 0.055 if x > 0.0031308 else x * 12.92 for x in c)
        if sum(srgb) < 0.4:
            continue
        r = sstep(0.0, 0.35, fbm(v.co * 3.0, 3, 9))
        cc = mix(srgb, mix(rust, rust2, sstep(-0.2, 0.4, fbm(v.co * 9, 2, 2))), r)
        v[lay] = (*K.lin(cc), 1.0)
    # bolts on the rim
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.2
        K.add_cone(bm, K.frame(Vector((math.cos(a) * 0.9, -0.19, math.sin(a) * 0.9)), axis), 0.06, 0.06, 0.05, 6, color=st2, smooth=False)
    # a small second gear behind, tilted
    M2 = K.frame(Vector((0.8, 0.55, 0.7)), Vector((0.3, -1, 0.4)))
    K.add_cone(bm, M2, 0.45, 0.45, 0.18, 24, color=rust, smooth=False)
    for k in range(8):
        a = 2 * math.pi * k / 8
        K.add_box(bm, M2 @ Matrix.Translation((math.cos(a) * 0.5, math.sin(a) * 0.5, 0.09)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.15, 0.13, 0.18, 1)), color=rust2)
    tree = K.bvh(bm)
    # moss in the teeth + glowing mushrooms
    puffs(m, bm, 60, 321, lambda p, n: p.z > 0.4 and p.y > -0.15, 0.05, 0.12, lambda p, k: mix(moss, moss2, k), big=0.12)
    for k in range(4):
        a = 0.9 + k * 0.45
        base = Vector((math.cos(a) * 1.15, 0.1, math.sin(a) * 1.15))
        top = base + Vector((math.cos(a), 0, math.sin(a))) * 0.3 + UP * 0.1
        K.add_tube(bm, [base, top], [0.04, 0.035], 5, color=lambda t: hx("#E8F5D0"), point_end=False)
        K.add_uvs(m.glow("7DFFB0"), Matrix.Translation(top) @ Matrix.Diagonal((1, 1, 0.5, 1)), 10, 6, 0.1)
    # oil drip
    drip(m.glass("2B2230", 0.85), Vector((-0.35, -0.22, -0.95)), 0.3, 0.05, None)
    face(m, tree, z=0.3, sep=0.36, r=0.25, iris=hx("#FF8A1F"), mz=-0.18, mw=0.24, curve=0.06, brow=hx("#3A2A20"), brow_angle=0.25, fangs=0, blush=False)
    return m
