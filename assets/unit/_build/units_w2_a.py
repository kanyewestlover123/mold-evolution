# units_w2_a.py - World 2 (Planet Sterilia) disinfectant units, zones 21-30, plus the shared
# World 2 helpers that units_w2_b.py uses. Same contract as World 1's units.py:
#   small  = the base cleaner with an angry face
#   medium = + side canisters, hazard trim, antennae, more of its attack prop
#   boss   = + jewelled crown, glowing eyes, fangs, floor aura ring, orbiting orbs, back spikes
# Sizes: small 4, medium 6, boss 10 studs (GameConfig.units radius 2 / 3 / 5). Face = -Y.
# Accent glow = the zone colour from "Mold Evolution World 2 theme.md".
#   blender -b -t 2 --python assets/_kit/assetbuild.py -- --designs assets/unit/_build --module units_w2 --out <dir> --tex 1024 --budget 14000

import math
import random

from mathutils import Matrix, Vector

import units as U  # World 1 helpers (also puts spore/_build on sys.path)
import moldkit as K
from moldkit import hx, mix, shade, sstep, fbm
from designs_rest import fib_dirs, puffs, orbit_points, crown
from spores_a import roundcube, teardrop

UP = U.UP
FWD = U.FWD
lathe, angry_face, hazard_belt, bubbles, arms, legs, unit = U.lathe, U.angry_face, U.hazard_belt, U.bubbles, U.arms, U.legs, U.unit

# World 2 shared tones: no grey or black, shadows shift toward indigo.
BROW = hx("#24124F")
METAL = hx("#8A98E8")  # periwinkle steel
INDIGO = hx("#26145C")


def face(m, tree, tier, z, sep, r, iris, acc, mz, mw):
    return angry_face(m, tree, tier, z, sep, r, iris=iris, brow=BROW, mz=mz, mw=mw, glow_eye=acc)


def belt(m, z, r, h=0.2, sx=1.0, sy=1.0, seg=32):
    hazard_belt(m, z, r, seg, h, c1=hx("#FFD200"), c2=INDIGO, sx=sx, sy=sy)


def tier_extras_w2(m, tier, top, rad, accent, metal=METAL, crown_r=None, head=(0.0, 0.05), pod_z=None,
                   pod_x=None, spike_y=None, spike_z=None):
    """World 1's tier escalation (units.tier_extras) with the anchor points exposed, so the pods,
    crown and back spikes sit on bodies that are not an upright blob (eels, mops, jets).
    head = (x, y) of the crown / antennae, pod_z / pod_x = canister height / side offset,
    spike_y / spike_z = back spike row depth and (z0, z1) height range."""
    e0 = U._ext(m)
    hx_, hy_ = head
    pz = top * 0.55 if pod_z is None else pod_z
    px = rad * 1.08 if pod_x is None else pod_x
    sy_ = rad * 0.75 if spike_y is None else spike_y
    z0, z1 = (top * 0.35, top * 0.75) if spike_z is None else spike_z
    acc = U.accent_rgb(accent)
    if tier >= 1:
        for s in (-1, 1):
            c = Vector((s * px, 0.15, pz))
            K.add_cone(m.tex, K.frame(c - UP * 0.25, UP), rad * 0.22, rad * 0.22, 0.5, 14, color=lambda t: mix(metal, shade(metal, 1.3), t))
            K.add_ico(m.glow(accent), Matrix.Translation(c + UP * 0.3), 1, rad * 0.16)
            K.ring_tube(m.tex, c, UP, rad * 0.23, 0.03, 16, 4, color=hx("#FFD200"))
            K.ring_tube(m.tex, c + UP * 0.18, UP, rad * 0.23, 0.025, 16, 4, color=INDIGO)
        for s in (-1, 1):
            b = Vector((hx_ + s * rad * 0.35, hy_ + 0.05, top - 0.05))
            t = b + Vector((s * 0.2, 0.05, 0.55))
            K.add_tube(m.tex, [b, t], [0.04, 0.025], 5, color=lambda tt: metal, point_end=False)
            K.add_ico(m.glow(accent), Matrix.Translation(t), 1, 0.07)
    if tier == 2:
        cr = crown_r or rad * 0.45
        crown(m, Vector((hx_, hy_, top + 0.05)), cr, cr * 1.3, spikes=8)
        K.ring_tube(m.glow(accent), Vector((0, 0, 0.05)), UP, rad * 1.45, 0.05, 64, 5)
        K.flat_ring(m.glass(accent, 0.35), Vector((0, 0, 0.03)), UP, rad * 1.1, rad * 1.45, 64, 0.02)
        for p in orbit_points(Vector((0, 0, max(top * 0.55, 0.9))), Vector((0.1, 0.15, 1)), rad * 1.55, 5, 0.3):
            K.add_ico(m.tex, Matrix.Translation(p), 2, rad * 0.12, color=hx("#FFD200"))
            K.add_ico(m.glow(accent), Matrix.Translation(p + FWD * rad * 0.1), 1, rad * 0.06)
        for k in range(5):
            a = math.pi * (0.2 + 0.6 * k / 4)
            base = Vector((math.cos(a) * rad * 0.6, sy_, z0 + (z1 - z0) * math.sin(a)))
            K.add_cone(m.tex, K.frame(base, Vector((math.cos(a) * 0.6, 1, 0.5))), rad * 0.12, 0.0, rad * 0.55, 6,
                       color=lambda t: mix(metal, acc, t), smooth=False)
    m.size *= U._ext(m) / e0


def shell(bm, profile, a0, a1, thick, seg=20, color=None, center=Vector((0, 0, 0))):
    """Closed slab following a partial surface of revolution (capes, collars, frills).
    profile = [(radius, z), ...]; angles a0..a1 in radians around Z."""
    lay = K.col_layer(bm)
    outer, inner = [], []
    for r, z in profile:
        ro, ri = [], []
        for k in range(seg + 1):
            a = a0 + (a1 - a0) * k / seg
            d = Vector((math.cos(a), math.sin(a), 0))
            for lst, rr in ((ro, r), (ri, max(r - thick, 0.01))):
                v = bm.verts.new(center + d * rr + Vector((0, 0, z)))
                if color is not None:
                    c = color(z, a) if callable(color) else color
                    v[lay] = (*K.lin(c), 1.0)
                lst.append(v)
        outer.append(ro)
        inner.append(ri)
    n = len(profile)
    for i in range(n - 1):
        for k in range(seg):
            bm.faces.new((outer[i][k], outer[i][k + 1], outer[i + 1][k + 1], outer[i + 1][k])).smooth = True
            bm.faces.new((inner[i][k + 1], inner[i][k], inner[i + 1][k], inner[i + 1][k + 1])).smooth = True
    for i in range(n - 1):  # side edges
        for k, flip in ((0, False), (seg, True)):
            q = (outer[i][k], outer[i + 1][k], inner[i + 1][k], inner[i][k])
            bm.faces.new(q[::-1] if flip else q)
    for i, flip in ((0, False), (n - 1, True)):  # bottom and top rims
        for k in range(seg):
            q = (outer[i][k + 1], outer[i][k], inner[i][k], inner[i][k + 1])
            bm.faces.new(q[::-1] if flip else q)
    bm.normal_update()


def arc_pts(c, r, z, a0, a1, n=9):
    return [Vector((c[0] + math.cos(a0 + (a1 - a0) * i / (n - 1)) * r, c[1] + math.sin(a0 + (a1 - a0) * i / (n - 1)) * r, z)) for i in range(n)]


def body_blob(m, color_fn, z, seed, **kw):
    b = K.blob(seed=seed, **kw)
    for v in b.verts:
        v.co += Vector((0, 0, z))
    K.paint(b, color_fn)
    return b


def front_zone(p, w=0.7, z0=0.6, z1=1.8):
    return p.y < -0.25 and abs(p.x) < w and z0 < p.z < z1


# ======================================================== 21 DUST BUNNIES ===
def z21(tier):
    """Dust Bunny: a fluffy vacuum critter with a dust bag, a suction hose and speed streaks."""
    m = unit(21, tier, 21100)
    acc = "45C2F7"
    m.detail = {"scale": 16.0, "strength": 0.18, "speck": "#FFFFFF", "speck_scale": 55.0, "speck_amt": 0.08}
    f1, f2, f3, pink, deep = hx("#F2F8FF"), hx("#A9DCFF"), hx("#6FBFF5"), hx("#FF9AD5"), hx("#2C5BD6")
    body = body_blob(m, lambda co, n: mix(mix(f3, f2, sstep(-0.7, 0.3, n.z)), f1, sstep(0.2, 0.9, n.z) * 0.6 + sstep(0.3, 0.9, -n.y) * 0.4),
                     1.05, 2101, r=1.0, sx=1.0, sy=0.95, sz=0.88, sub=4, amp=0.05, seat=-0.72)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    # fur tufts everywhere but the face
    puffs(m, body, (60, 80, 100)[tier], 2102, lambda p, n: not front_zone(p, 0.85, 0.5, 1.8) and p.z > 0.4, 0.09, 0.2,
          lambda p, k: mix(f2, f1, 0.4 + 0.6 * k))
    body.free()
    # long ears with pink insides
    for s in (-1, 1):
        pts = [Vector((s * 0.5, 0.1, 1.75)), Vector((s * 0.62, 0.18, 2.25)), Vector((s * 0.78, 0.28, 2.7)), Vector((s * 0.86, 0.34, 2.95))]
        K.add_tube(m.tex, pts, [0.2, 0.25, 0.2, 0.08], 10, color=lambda t: mix(f2, f1, t), point_end=False)
        K.add_tube(m.tex, [p + Vector((0, -0.14, 0)) for p in pts[:3]] + [pts[3] + Vector((0, -0.08, -0.05))], [0.12, 0.16, 0.12, 0.04], 8, color=lambda t: pink, point_end=False)
    # dust bag on the back + suction hose ending in a floor nozzle
    bag = body_blob(m, lambda co, n: mix(hx("#B898FF"), hx("#DCCBFF"), sstep(-0.5, 0.8, n.z)), 1.2, 2103, r=0.5, sx=1.0, sy=0.8, sz=1.1, sub=3, amp=0.08)
    for v in bag.verts:
        v.co += Vector((0, 0.95, 0))
    K.merge_into(m.tex, bag)
    bag.free()
    K.ring_tube(m.tex, Vector((0, 0.95, 1.72)), UP, 0.18, 0.05, 16, 5, color=hx("#FFD200"))
    hose = [Vector((0.35, 1.0, 0.8)), Vector((0.95, 0.6, 0.75)), Vector((1.15, -0.2, 0.55)), Vector((1.05, -0.95, 0.3))]
    K.add_tube(m.tex, hose, [0.1] * 4, 10, color=lambda t: hx("#" + acc) if int(t * 14) % 2 == 0 else deep, point_end=False)
    noz = Vector((1.05, -0.95, 0.3))
    K.add_cone(m.tex, K.frame(noz, Vector((0, -0.6, -1))), 0.12, 0.32, 0.28, 16, color=deep)
    K.add_box(m.glow(acc), K.frame(noz + Vector((0, -0.18, -0.26)), Vector((0, -0.6, -1))) @ Matrix.Diagonal((0.55, 0.06, 0.02, 1)))
    # dust being sucked in
    for k in range(3 + tier * 3):
        a = k * 1.9
        p = noz + Vector((math.cos(a) * (0.3 + 0.08 * k), -0.3 - 0.1 * k, 0.05 + 0.04 * (k % 3)))
        K.add_ico(m.glass("E6DDFF", 0.55), Matrix.Translation(p), 1, 0.08 + 0.025 * (k % 3))
    # speed streaks (it zips in straight lines)
    for k in range(2 + tier * 2):
        x = (-0.9, 0.9, -0.6, 0.6, -1.1, 1.1)[k]
        zz = (1.3, 0.9, 1.7, 0.5, 1.1, 1.5)[k]
        K.add_tube(m.glass(acc, 0.45), [Vector((x, 0.7, zz)), Vector((x * 1.05, 1.4, zz)), Vector((x * 1.1, 2.0 + 0.2 * (k % 2), zz))], [0.07, 0.05, 0.015], 8)
    K.add_ico(m.tex, Matrix.Translation((0, 0.85, 0.5)), 2, 0.25, color=f1)  # cotton tail under the bag
    # nose + whiskers
    loc, nrm = K.hit_front(tree, 0, 1.02)
    K.add_ico(m.tex, Matrix.Translation(loc + nrm * 0.04), 1, 0.09, color=pink)
    for s in (-1, 1):
        for dz in (-0.05, 0.05):
            K.add_tube(m.tex, [loc + Vector((s * 0.12, -0.02, dz)), loc + Vector((s * 0.55, 0.05, dz * 3))], [0.015, 0.01], 4, color=lambda t: INDIGO, point_end=False)
    legs(m, (-0.42, 0.42), f2, h=0.3, foot=deep)
    arms(m, 0.95, 1.0, f2, pink, reach=0.45)
    face(m, tree, tier, 1.32, 0.32, 0.22, hx("#1565C0"), acc, 0.72, 0.28)
    tier_extras_w2(m, tier, 1.95, 1.0, acc, crown_r=0.36)
    return m


# =========================================================== 22 SOAP TOADS ===
def z22(tier):
    """Soap Toad: a squat lilac toad with bubble warts that lobs arcs of suds."""
    m = unit(22, tier, 22100)
    acc = "5B45F7"
    m.detail = {"scale": 9.0, "strength": 0.14, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.05}
    t1, t2, belly, spot, deep = hx("#9C8CFF"), hx("#5B45F7"), hx("#ECE6FF"), hx("#C9BEFF"), hx("#3A22C8")

    def col(co, n):
        if n.y < -0.35 and co.z < 0.95:
            return belly
        c = mix(t2, t1, sstep(-0.4, 0.8, n.z))
        return spot if fbm(co * 2.6, 2, 7) > 0.22 else c

    body = body_blob(m, col, 0.78, 2201, r=1.0, sx=1.18, sy=1.0, sz=0.72, sub=4, amp=0.03, seat=-0.56)
    K.merge_into(m.tex, body)
    puffs(m, body, (14, 20, 28)[tier], 2202, lambda p, n: n.z > 0.5 and p.y > -0.1, 0.06, 0.14, lambda p, k: mix(spot, t1, k))
    body.free()
    # eye bulges on top of the head
    for s in (-1, 1):
        K.add_ico(m.tex, Matrix.Translation((s * 0.45, -0.42, 1.38)), 2, 0.33, color=t1)
    tree = K.bvh(m.tex)
    # throat sac
    K.add_uvs(m.glass("E6DEFF", 0.55), Matrix.Translation((0, -0.82, 0.5)) @ Matrix.Diagonal((1.2, 1.0, 0.85, 1)), 16, 10, 0.27)
    # front legs + big folded hind legs with webbed feet
    for s in (-1, 1):
        K.add_tube(m.tex, [Vector((s * 0.7, -0.45, 0.65)), Vector((s * 0.85, -0.7, 0.3)), Vector((s * 0.85, -0.78, 0.1))], [0.13, 0.11, 0.1], 8, color=lambda t: t2, point_end=False)
        K.add_ico(m.tex, Matrix.Translation((s * 0.88, -0.92, 0.06)) @ Matrix.Diagonal((1.3, 1.5, 0.45, 1)), 1, 0.16, color=deep)
        K.add_ico(m.tex, Matrix.Translation((s * 1.0, 0.35, 0.45)) @ Matrix.Diagonal((0.55, 0.85, 0.5, 1)), 2, 0.6, color=t2)
        K.add_ico(m.tex, Matrix.Translation((s * 1.15, -0.25, 0.06)) @ Matrix.Diagonal((1.4, 1.8, 0.4, 1)), 1, 0.2, color=deep)
    # foam suds on its back
    for k, d in enumerate(fib_dirs(12, 2203)):
        if d.z < 0.2:
            continue
        K.add_ico(m.tex, Matrix.Translation(Vector((d.x * 0.45, 0.35 + d.y * 0.3, 1.42 + d.z * 0.12))), 2, 0.13 + 0.05 * (k % 3), color=hx("#FFFFFF"))
    # lobbed suds: a chain of soap bubbles arcing up from its mouth and splatting as foam
    for k in range(1 + tier):
        a = (-0.5, 0.6, -1.3)[k] + 0.0
        d = Vector((math.sin(a), -math.cos(a), 0))
        start = Vector((d.x * 0.5, -0.85, 1.0))
        arc = [start + d * (t * 1.15) + UP * (math.sin(t * math.pi) * 1.15 - t * 0.95) for t in [i / 9 for i in range(10)]]
        for i, p in enumerate(arc[1:-1]):
            K.add_uvs(m.glass("E3DCFF", 0.45), Matrix.Translation(p), 12, 6, 0.07 + 0.015 * i)
            K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-0.03, -0.05, 0.04))), 0, 0.02 + 0.003 * i)
        splat = Vector((arc[-1].x, arc[-1].y, 0.08))
        for j in range(6):
            K.add_ico(m.tex, Matrix.Translation(splat + Vector((math.cos(j * 1.1) * 0.16, math.sin(j * 1.1) * 0.16, (j % 2) * 0.08))), 2, 0.15 - 0.012 * j, color=hx("#FFFFFF"))
        K.ring_tube(m.glow(acc), splat - UP * 0.05, UP, 0.3, 0.025, 20, 4)
    bubbles(m, (6, 12, 20)[tier], (0, 0, 1.2), 1.5, 2204, hexc="E9E2FF")
    face(m, tree, tier, 1.4, 0.45, 0.22, hx("#311B92"), acc, 0.92, 0.55)
    tier_extras_w2(m, tier, 1.6, 1.1, acc, head=(0, 0.15), pod_z=0.85, pod_x=1.25)
    return m


# ======================================================== 23 BLEACH GEYSERS ===
def z23(tier):
    """Bleach Geyser: a terraced mineral mound with a pulsing bleach jet out of its crater."""
    m = unit(23, tier, 23100)
    acc = "ED45F7"
    m.detail = {"scale": 11.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 45.0, "speck_amt": 0.08}
    w1, pk, mag, deep = hx("#FFF4FF"), hx("#FFC2F9"), hx("#F27BFA"), hx("#A21CC9")
    prof = [(1.02, 0.0), (1.06, 0.12), (1.0, 0.42), (0.92, 0.48), (0.88, 0.82), (0.78, 0.88), (0.72, 1.25), (0.62, 1.32), (0.56, 1.65), (0.46, 1.72), (0.42, 1.95)]
    lathe(m.tex, prof, 32, color=lambda z, a: mix(w1, pk, 0.5 + 0.5 * math.sin(z * 9.0)) if z > 0.1 else mag)
    tree = K.bvh(m.tex)
    # crater rim + fizzing glowing pool
    K.ring_tube(m.tex, Vector((0, 0, 1.95)), UP, 0.42, 0.08, 28, 6, color=mag)
    K.add_cone(m.glow("FF9CFF"), Matrix.Translation((0, 0, 1.93)), 0.38, 0.38, 0.04, 24)
    # mineral crystals on the flanks
    rnd = random.Random(2302)
    for k, d in enumerate(fib_dirs(12 + tier * 6, 2303, 0.15)):
        if d.z < -0.1 or d.z > 0.75 or (d.y < -0.5 and abs(d.x) < 0.6):
            continue
        loc, nrm = K.hit_dir(tree, d, center=Vector((0, 0, 0.9)))
        if loc is None:
            continue
        K.crystal(m.glass(("FFB3FB", "F27BFA", "FFFFFF")[k % 3], 0.65), loc - nrm * 0.05, nrm + UP * 0.6, 0.3 + rnd.random() * 0.3, 0.08, seg=6)
    # pulsing bleach jet
    H = 0.9 + 0.4 * tier
    col = [Vector((0.05 * math.sin(i * 1.7), 0.05 * math.cos(i * 1.3), 1.95 + H * i / 5)) for i in range(6)]
    K.add_tube(m.glass("FFFFFF", 0.55), col, [0.22, 0.2, 0.22, 0.25, 0.28, 0.2], 14)
    K.add_tube(m.glow("FFB8FF"), col, [0.08, 0.08, 0.09, 0.1, 0.1, 0.06], 8)
    for k, d in enumerate(fib_dirs(10, 2304)):
        if d.z < -0.2:
            continue
        K.add_ico(m.glass("FFFFFF", 0.5), Matrix.Translation(col[-1] + d * 0.3), 2, 0.12 + 0.04 * (k % 3))
    for k in range(1 + tier):
        K.ring_tube(m.glow(acc), Vector((0, 0, 2.15 + k * H / (1.5 + tier))), UP, 0.38 + 0.05 * k, 0.035, 32, 5)
    for k in range(2 + tier):
        K.ring_tube(m.glass(acc, 0.4), Vector((0, 0, 0.04)), UP, 1.2 + k * 0.28, 0.03, 48, 5)
    bubbles(m, (8, 14, 22)[tier], (0, 0, 1.5), 1.25, 2305, hexc="FFE6FD", rmin=0.05, rmax=0.12)
    # stubby stone arms
    for s in (-1, 1):
        K.add_tube(m.tex, [Vector((s * 0.82, -0.1, 0.75)), Vector((s * 1.12, -0.3, 0.7)), Vector((s * 1.2, -0.5, 0.82))], [0.14, 0.12, 0.11], 8, color=lambda t: pk, point_end=False)
        K.add_ico(m.tex, Matrix.Translation((s * 1.22, -0.58, 0.88)), 1, 0.16, color=mag)
    face(m, tree, tier, 1.12, 0.28, 0.2, deep, acc, 0.6, 0.38)
    tier_extras_w2(m, tier, 1.98, 0.92, acc, crown_r=0.5, pod_z=0.7, pod_x=1.0)
    return m


# ========================================================= 24 BUBBLE JELLIES ===
def z24(tier):
    """Bubble Jelly: a coral-pink jellyfish bell trailing tentacles and drifting bubbles."""
    m = unit(24, tier, 24100)
    acc = "F7456F"
    m.detail = {"scale": 8.0, "strength": 0.12, "speck": "#FFFFFF", "speck_scale": 35.0, "speck_amt": 0.06}
    c1, c2, c3, deep = hx("#FF7A9A"), hx("#FFC7D6"), hx("#FFE6EE"), hx("#C21F55")
    prof = [(0.95, 1.2), (1.0, 1.35), (0.98, 1.72), (0.86, 2.1), (0.62, 2.42), (0.32, 2.58), (0.0, 2.62)]
    lathe(m.tex, prof, 32, color=lambda z, a: mix(c1, c2, sstep(1.3, 2.5, z)) if math.sin(a * 8) < 0.75 or z < 1.7 else c3)
    tree = K.bvh(m.tex)
    # scalloped rim and a frilly glass skirt
    for k in range(16):
        a = 2 * math.pi * k / 16
        K.add_ico(m.tex, Matrix.Translation((math.cos(a) * 0.96, math.sin(a) * 0.96, 1.2)), 1, 0.11, color=c1 if k % 2 else deep)
    shell(m.glass("FFB3C6", 0.4), [(0.9, 1.22), (1.05, 1.0), (1.12, 0.88)], 0, 2 * math.pi - 0.01, 0.03, 40)
    # bioluminescent dots on the dome
    for k, d in enumerate(fib_dirs(14, 2402)):
        if d.z < 0.25 or (d.y < -0.4 and d.z < 0.7):
            continue
        loc, nrm = K.hit_dir(tree, d, center=Vector((0, 0, 1.6)))
        if loc is not None:
            K.add_ico(m.glow(acc if k % 2 else "FFB3C6"), Matrix.Translation(loc + nrm * 0.02), 1, 0.06)
    # wavy tentacles down to the floor + frilly oral arms
    for k in range(10):
        a = 2 * math.pi * k / 10 + 0.3
        r0 = 0.72
        pts = [Vector((math.cos(a) * (r0 + 0.08 * i), math.sin(a) * (r0 + 0.08 * i), 1.15 - i * 0.22)) + Vector((-math.sin(a), math.cos(a), 0)) * 0.1 * math.sin(i * 1.7 + k) for i in range(6)]
        K.add_tube(m.tex, pts, [0.07, 0.065, 0.06, 0.05, 0.04, 0.03], 6, color=lambda t: mix(c1, c3, t), point_end=False)
        K.add_ico(m.glow(acc), Matrix.Translation(pts[-1]), 0, 0.045)
    for k in range(4):
        a = 2 * math.pi * k / 4 + 0.8
        pts = [Vector((math.cos(a) * 0.25 + 0.08 * math.sin(i * 2 + k), math.sin(a) * 0.25, 1.18 - i * 0.2)) for i in range(5)]
        K.add_tube(m.glass("FF8AA8", 0.55), pts, [0.12, 0.14, 0.12, 0.09, 0.05], 8)
    # drifting bubbles + a few big bubble orbs
    bubbles(m, (8, 14, 22)[tier], (0, 0, 1.6), 1.45, 2403, hexc="FFE0EA")
    for k in range(1 + tier):
        a = 0.9 + k * 2.1
        p = Vector((math.cos(a) * 1.45, math.sin(a) * 1.0, 1.9 + 0.3 * k))
        K.add_uvs(m.glass("FFD1DE", 0.35), Matrix.Translation(p), 16, 10, 0.28)
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-0.1, -0.15, 0.1))), 0, 0.05)
    face(m, tree, tier, 1.72, 0.32, 0.22, deep, acc, 1.42, 0.3)
    tier_extras_w2(m, tier, 2.6, 1.0, acc, crown_r=0.42, pod_z=1.55, spike_z=(1.5, 2.3))
    return m


# ========================================================= 25 SCRUB SPONGES ===
def z25(tier):
    """Scrub Sponge: a porous orange sponge with a mint scour pad, sweeping suds arcs."""
    m = unit(25, tier, 25100)
    acc = "F7AE45"
    m.detail = {"scale": 18.0, "strength": 0.22, "speck": "#E0721C", "speck_scale": 30.0, "speck_amt": 0.18}
    s1, s2, pad, pad2, deep = hx("#FFD066"), hx("#F7AE45"), hx("#3FE08A"), hx("#1FB872"), hx("#D9481F")
    body = body_blob(m, lambda co, n: mix(s2, s1, sstep(-0.5, 0.7, n.z)), 0.0, 2501, r=1.0, sx=1.0, sy=1.0, sz=1.0, sub=4, amp=0.0)
    roundcube(body, 9.0, 1.0)
    for v in body.verts:
        v.co = Vector((v.co.x * 1.12, v.co.y * 0.78, v.co.z * 0.85 + 1.05))
    K.paint(body, lambda co, n: mix(s2, s1, sstep(-0.5, 0.7, n.z)))
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    # pores (sunk dark-orange dimples) avoiding the face
    puffs(m, body, (60, 75, 90)[tier], 2502, lambda p, n: not front_zone(p, 0.7, 0.45, 1.65), 0.035, 0.075, lambda p, k: mix(hx("#E8841F"), hx("#D9681A"), k), sink=0.9)
    body.free()
    # mint scour pad on top with a fibrous surface
    padbm = K.blob(r=1.0, sx=1.12, sy=0.78, sz=0.2, sub=3, amp=0.0, seed=2503)
    roundcube(padbm, 6.0, 1.0)
    for v in padbm.verts:
        v.co += Vector((0, 0, 1.9))
    K.paint(padbm, lambda co, n: mix(pad2, pad, sstep(-0.3, 0.6, n.z + fbm(co * 6, 2, 4) * 0.5)))
    K.merge_into(m.tex, padbm)
    padbm.free()
    for k, d in enumerate(fib_dirs(26, 2504)):
        if d.z < 0:
            continue
        p = Vector((d.x * 0.95, d.y * 0.62, 2.08))
        K.add_cone(m.tex, K.frame(p, Vector((d.x * 0.4, d.y * 0.4, 1))), 0.04, 0.0, 0.12, 4, color=pad, smooth=False)
    # suds on the corners
    for x, y in ((-0.9, -0.5), (0.95, 0.45), (-0.85, 0.5)):
        for j in range(4):
            K.add_ico(m.tex, Matrix.Translation((x + math.cos(j * 1.6) * 0.1, y + math.sin(j * 1.6) * 0.1, 2.05 + 0.08 * (j % 2))), 2, 0.12 - 0.015 * j, color=hx("#FFFFFF"))
    # side-to-side sweep swooshes
    for k in range(1 + tier):
        for s in (-1, 1):
            pts = arc_pts((0, 0), 1.45 + 0.25 * k, 0.45 + 0.35 * k, -0.75, 0.75, 9)
            if s < 0:
                pts = [Vector((-p.x, p.y, p.z)) for p in pts]
            K.add_tube(m.glass(acc, 0.45), pts, [0.02, 0.06, 0.09, 0.1, 0.1, 0.09, 0.07, 0.04, 0.015], 8)
            K.add_ico(m.tex, Matrix.Translation(pts[1] + UP * 0.05), 2, 0.1, color=hx("#FFFFFF"))
    # scrub brush in one hand
    arms(m, 1.05, 1.1, s2, s1, reach=0.5)
    hand = Vector((1.05 + 0.5, -0.5 - 0.06, 1.2))
    K.add_box(m.tex, Matrix.Translation(hand + Vector((0.1, -0.15, 0))) @ Matrix.Diagonal((0.18, 0.42, 0.14, 1)), color=pad2)
    for k in range(8):
        K.add_cone(m.tex, K.frame(hand + Vector((0.1 + (k % 2) * 0.06 - 0.03, -0.32 + (k // 2) * 0.11, -0.06)), -UP), 0.025, 0.02, 0.18, 4, color=hx("#FFFFFF"))
    legs(m, (-0.45, 0.45), s2, h=0.3, foot=deep)
    face(m, tree, tier, 1.3, 0.34, 0.22, hx("#BF360C"), acc, 0.72, 0.34)
    tier_extras_w2(m, tier, 2.15, 1.1, acc)
    return m


# ============================================================ 26 MOP GOLEMS ===
def z26(tier):
    """Mop Golem: a lime mop head with a face, strands cascading into a cyan bucket it wades in."""
    m = unit(26, tier, 26100)
    acc = "AEF745"
    m.detail = {"scale": 10.0, "strength": 0.14, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.05}
    st1, st2, head, bucket, b2 = hx("#F0FFC2"), hx("#C8F76A"), hx("#AEF745"), hx("#3EC7F0"), hx("#1E8FD9")
    # bucket it wades in
    lathe(m.tex, [(0.72, 0.0), (0.76, 0.06), (0.92, 0.78), (0.98, 0.82)], 28, color=lambda z, a: mix(b2, bucket, sstep(0.0, 0.7, z)))
    K.ring_tube(m.tex, Vector((0, 0, 0.82)), UP, 0.97, 0.05, 32, 5, color=hx("#FFD200"))
    K.add_tube(m.tex, arc_pts((0, 0), 0.98, 0.8, 0, math.pi, 12), [0.035] * 12, 5, color=lambda t: hx("#FFD200"), point_end=False)
    # mop head with a face
    hb = body_blob(m, lambda co, n: mix(st2, head, sstep(-0.5, 0.5, n.z)), 1.5, 2601, r=0.78, sx=1.0, sy=0.9, sz=0.95, sub=4, amp=0.04)
    K.merge_into(m.tex, hb)
    tree = K.bvh(hb)
    hb.free()
    # strands: hugging the head and hanging over the bucket rim, short bangs over the brow
    rnd = random.Random(2602)

    def strand_r(z):
        sph = math.sqrt(max(0.0, 0.8 ** 2 - (z - 1.5) ** 2)) + 0.05
        return sph if z >= 1.5 else max(sph, 0.84 + 0.22 * (1.5 - z) / 0.85)

    for k, d in enumerate(fib_dirs((110, 125, 140)[tier], 2603)):
        if d.z < 0.05:
            continue
        a = math.atan2(d.y, d.x)
        z0 = 1.5 + d.z * 0.76
        front = math.sin(a) < -0.55 and abs(math.cos(a)) < 0.62
        c = mix(st1, st2, rnd.random() * 0.6)
        if front:
            if d.z > 0.6:
                start = Vector((math.cos(a) * strand_r(z0), math.sin(a) * strand_r(z0), z0))
                K.add_tube(m.tex, [start, start + Vector((0, -0.1, -0.12)), start + Vector((0.02, -0.14, -0.26))], [0.07, 0.065, 0.045], 6, color=lambda t, c=c: c, point_end=False)
            continue
        zend = 0.58 + 0.12 * rnd.random()
        pts = []
        for i in range(7):
            z = z0 + (zend - z0) * i / 6
            w = 0.03 * math.sin(i * 1.7 + k)
            r = strand_r(z) + 0.02
            pts.append(Vector((math.cos(a + w) * r, math.sin(a + w) * r, z)))
        K.add_tube(m.tex, pts, [0.075, 0.075, 0.072, 0.07, 0.068, 0.065, 0.06], 6, color=lambda t, c=c: c, point_end=False)
    # handle out of the back of the head
    K.add_tube(m.tex, [Vector((0, 0.45, 2.0)), Vector((0.12, 0.62, 2.55)), Vector((0.2, 0.75, 2.95))], [0.08, 0.08, 0.08], 10, color=lambda t: hx("#4FD6C4"), point_end=False)
    K.add_ico(m.tex, Matrix.Translation((0.2, 0.76, 3.0)), 1, 0.12, color=hx("#FFD200"))
    # water: puddle, ripples it wades through, drips
    K.flat_ring(m.glass("8FE3FF", 0.4), Vector((0, 0, 0.02)), UP, 0.7, 1.35, 48, 0.02)
    for k in range(1 + tier):
        K.ring_tube(m.glass(acc, 0.45), Vector((0, 0, 0.04)), UP, 1.45 + 0.25 * k, 0.03, 48, 5)
    for k in range(5 + tier * 3):
        a = 2 * math.pi * k / (5 + tier * 3) + 0.3
        if math.sin(a) < -0.6:
            continue
        p = Vector((math.cos(a) * 0.95, math.sin(a) * 0.85, 0.55))
        K.add_ico(m.glass("9FE8FF", 0.6), Matrix.Translation(p) @ Matrix.Diagonal((1, 1, 1.5, 1)), 1, 0.06)
    # mop-strand arms with tufted hands
    for s in (-1, 1):
        pts = [Vector((s * 0.7, 0, 1.35)), Vector((s * 1.05, -0.15, 1.2)), Vector((s * 1.25, -0.45, 1.25))]
        for j in range(3):
            K.add_tube(m.tex, [p + Vector((0, 0, (j - 1) * 0.06)) for p in pts], [0.05, 0.05, 0.045], 5, color=lambda t: st1, point_end=False)
        K.add_ico(m.tex, Matrix.Translation(pts[-1] + Vector((0, -0.05, 0))), 1, 0.13, color=st2)
    face(m, tree, tier, 1.55, 0.3, 0.22, hx("#33691E"), acc, 1.12, 0.3)
    tier_extras_w2(m, tier, 2.25, 0.95, acc, head=(0, -0.05), pod_z=0.6, pod_x=1.08, crown_r=0.38)
    return m


# ===================================================== 27 LEMON POLISH DROPS ===
def z27(tier):
    """Lemon Polish Drop: a glossy lemon-yellow drop with a leaf sprig, raining polish drops."""
    m = unit(27, tier, 27100)
    acc = "45F76F"
    m.detail = {"scale": 22.0, "strength": 0.1, "speck": "#FFF9C4", "speck_scale": 60.0, "speck_amt": 0.1}
    y1, y2, rind, leaf, deep = hx("#FFE84A"), hx("#FFF7A8"), hx("#FFC21F"), hx("#3FD96A"), hx("#E08A12")
    drop = teardrop(0.95, sub=4, point=1.6, seed=2701, amp=0.02)
    for v in drop.verts:
        v.co += Vector((0, 0, 1.15))
    K.paint(drop, lambda co, n: mix(mix(rind, y1, sstep(-0.6, 0.2, n.z)), y2, sstep(0.3, 0.9, n.z - n.x * 0.4) * 0.6))
    K.merge_into(m.tex, drop)
    tree = K.bvh(drop)
    drop.free()
    # gloss streak and highlight
    K.add_tube(m.glow("FFFFF0"), [Vector((-0.58, -0.58, 1.25)), Vector((-0.48, -0.6, 1.6)), Vector((-0.3, -0.48, 1.95))], [0.035, 0.045, 0.025], 6)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation((-0.66, -0.55, 1.05)), 1, 0.05)
    # stem + two leaves on the tip
    tip = Vector((0, 0, 1.15 + 0.95 * 1.6))
    K.add_tube(m.tex, [tip - UP * 0.08, tip + Vector((0.05, 0, 0.18))], [0.05, 0.04], 6, color=lambda t: hx("#2FB860"), point_end=False)
    for s in (-1, 1):
        b = tip + Vector((0.05, 0, 0.15))
        K.add_ico(m.tex, Matrix.Translation(b + Vector((s * 0.22, 0.05, 0.06))) @ Matrix.Rotation(s * 0.5, 4, "Y") @ Matrix.Diagonal((0.28, 0.12, 0.04, 1)), 2, 1.0, color=leaf)
    # lemon-wheel shoulder pads
    for s in (-1, 1):
        c = Vector((s * 0.9, 0.05, 1.3))
        K.add_cone(m.tex, K.frame(c, Vector((s, 0, 0.3))), 0.26, 0.26, 0.06, 20, color=rind)
        for k in range(8):
            a = 2 * math.pi * k / 8
            M = K.frame(c + Vector((s, 0, 0.3)).normalized() * 0.065, Vector((s, 0, 0.3)), twist=a)
            K.add_cone(m.tex, M @ Matrix.Translation((0.11, 0, 0)), 0.07, 0.07, 0.01, 3, color=y2)
    # polish puddle and falling drop volley
    K.add_cone(m.glass("FFF27A", 0.45), Matrix.Translation((0, 0, 0.0)), 1.15, 1.2, 0.04, 40)
    for k in range(3 + tier * 3):
        a = k * 2.4
        rr = 0.9 + 0.25 * (k % 3)
        p = Vector((math.cos(a) * rr, math.sin(a) * rr * 0.85, 2.6 + 0.35 * (k % 3)))
        d = teardrop(0.12, sub=2, point=1.7, seed=k)
        for v in d.verts:
            v.co = Vector((v.co.x, -v.co.y, -v.co.z)) + p
        K.merge_into(m.glass("FFE84A", 0.65), d)
        d.free()
        K.add_tube(m.glass(acc, 0.4), [p + UP * 0.12, p + UP * 0.5], [0.04, 0.01], 6)
    legs(m, (-0.4, 0.4), rind, h=0.3, foot=leaf)
    arms(m, 0.92, 0.95, rind, leaf, reach=0.45)
    face(m, tree, tier, 1.2, 0.32, 0.22, hx("#2E7D32"), acc, 0.72, 0.3)
    tier_extras_w2(m, tier, 2.75, 0.95, acc, crown_r=0.3, pod_z=1.0, pod_x=1.12, spike_z=(0.9, 1.9))
    return m


# ========================================================= 28 WAX POLISHERS ===
def z28(tier):
    """Wax Polisher: a cyan floor-buffer machine on a spinning pad, flinging extra buffer discs."""
    m = unit(28, tier, 28100)
    acc = "45EEF7"
    m.detail = {"scale": 10.0, "strength": 0.1}
    c1, c2, white, pad, deep = hx("#8FF8FF"), hx("#30C8E8"), hx("#F2FFFF"), hx("#FF7AD9"), hx("#1F6FD9")
    body = body_blob(m, lambda co, n: mix(mix(c2, c1, sstep(-0.5, 0.6, n.z)), white, sstep(0.75, 0.95, n.z)), 1.25, 2801, r=1.0, sx=1.0, sy=0.92, sz=0.75, sub=4, amp=0.0, seat=-0.45)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    belt(m, 0.95, 1.0, 0.16, sy=0.92)
    # spinning polishing pad with grooves
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.02)), 1.18, 1.12, 0.26, 40, color=lambda t: pad)
    for k in range(3):
        K.ring_tube(m.tex, Vector((0, 0, 0.15)), UP, 0.5 + 0.3 * k + 0.12, 0.025, 40, 4, color=hx("#D93FB8"))
    for k in range(6):
        a = 2 * math.pi * k / 6
        K.add_box(m.tex, Matrix.Translation((math.cos(a) * 0.85, math.sin(a) * 0.85, 0.28)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.4, 0.06, 0.04, 1)), color=hx("#FFD200"))
    # motor cap with a glowing ring + handle with grip
    K.add_cone(m.tex, Matrix.Translation((0, 0.05, 1.92)), 0.38, 0.3, 0.2, 20, color=deep)
    K.ring_tube(m.glow(acc), Vector((0, 0.05, 2.0)), UP, 0.36, 0.04, 24, 5)
    K.add_tube(m.tex, [Vector((0, 0.7, 1.45)), Vector((0, 1.0, 2.0)), Vector((0, 1.2, 2.55))], [0.08, 0.08, 0.08], 10, color=lambda t: deep, point_end=False)
    K.add_tube(m.tex, [Vector((-0.45, 1.2, 2.55)), Vector((0.45, 1.2, 2.55))], [0.09, 0.09], 10, color=lambda t: pad, point_end=False, cap_start=True)
    # orbiting extra buffer discs with spin trails
    for k in range(1 + tier * 2):
        a = (2.4, 0.7, 4.0, 1.6, 5.2)[k]
        c = Vector((math.cos(a) * 1.5, math.sin(a) * 1.3, 0.35 + 0.25 * (k % 2)))
        K.add_cone(m.tex, K.frame(c, UP), 0.32, 0.3, 0.1, 24, color=pad if k % 2 == 0 else c1)
        K.add_cone(m.tex, K.frame(c + UP * 0.1, UP), 0.1, 0.08, 0.06, 12, color=deep)
        for j in range(4):
            K.add_box(m.tex, Matrix.Translation(c + UP * 0.11) @ Matrix.Rotation(a + j * math.pi / 4, 4, "Z") @ Matrix.Diagonal((0.55, 0.04, 0.02, 1)), color=white)
        trail = arc_pts((c.x, c.y), 0.45, c.z + 0.05, a + 0.5, a + 2.6, 8)
        K.add_tube(m.glass(acc, 0.45), trail, [0.05, 0.05, 0.045, 0.04, 0.035, 0.03, 0.02, 0.01], 6)
    # glossy wax shine rings on the floor
    for k in range(2 + tier):
        K.flat_ring(m.glass("C8FFFF", 0.35), Vector((0, 0, 0.01)), UP, 1.25 + 0.3 * k, 1.35 + 0.3 * k, 48, 0.02)
    arms(m, 1.0, 1.2, c2, white, reach=0.4)
    face(m, tree, tier, 1.38, 0.34, 0.22, hx("#006064"), acc, 0.98, 0.32)
    tier_extras_w2(m, tier, 2.05, 1.0, acc, pod_z=1.15, spike_z=(1.0, 1.8))
    return m


# ============================================================ 29 RINSE JETS ===
def z29(tier):
    """Rinse Jet: a blue water-scooter pod riding a wave, twin rear jets blasting rinse water."""
    m = unit(29, tier, 29100)
    acc = "455BF7"
    m.detail = {"scale": 10.0, "strength": 0.12, "speck": "#FFFFFF", "speck_scale": 45.0, "speck_amt": 0.04}
    b1, b2, white, aqua, deep = hx("#7C90FF"), hx("#455BF7"), hx("#F0F4FF"), hx("#5CE1FF"), hx("#2A2FC2")
    body = body_blob(m, lambda co, n: white if (co.z < 0.95 and n.y < 0.5) else mix(b2, b1, sstep(-0.3, 0.7, n.z)), 1.25, 2901, r=1.0, sx=0.88, sy=1.22, sz=0.72, sub=4, amp=0.0)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    belt(m, 0.98, 0.9, 0.12, sy=1.24)
    # dorsal fin + side fins
    K.add_cone(m.tex, K.frame(Vector((0, 0.55, 1.8)), Vector((0, 0.6, 1)), scale=(0.25, 1.4, 1)), 0.3, 0.0, 0.55, 4, color=aqua, smooth=False)
    for s in (-1, 1):
        K.add_cone(m.tex, K.frame(Vector((s * 0.82, 0.3, 1.05)), Vector((s, 0.5, -0.2)), scale=(1, 0.3, 1)), 0.3, 0.0, 0.45, 4, color=aqua, smooth=False)
    # twin rear jet nozzles with rinse-water trails
    for s in (-1, 1):
        n0 = Vector((s * 0.38, 1.1, 1.05))
        K.add_cone(m.tex, K.frame(n0, Vector((0, 1, 0))), 0.2, 0.25, 0.3, 16, color=deep)
        K.ring_tube(m.glow(acc), n0 + Vector((0, 0.3, 0)), Vector((0, 1, 0)), 0.22, 0.035, 20, 4)
        for j in range(1 + tier):
            off = Vector((s * 0.12 * j, 0, -0.08 * j))
            pts = [n0 + Vector((0, 0.32, 0)) + off, n0 + Vector((s * 0.05, 0.75, -0.1)) + off * 2, n0 + Vector((s * 0.1, 1.15 + 0.12 * j, -0.28)) + off * 3]
            K.add_tube(m.glass("BFE8FF", 0.5), pts, [0.14, 0.22, 0.26], 10, point_end=False)
            K.add_tube(m.glow("DDF4FF"), pts[:2], [0.05, 0.06], 6)
    # wave crest it rides on, with foam
    K.add_uvs(m.glass("6FC8FF", 0.45), Matrix.Translation((0, 0.15, 0.3)) @ Matrix.Diagonal((1.2, 1.5, 0.32, 1)), 24, 12, 1.0)
    for s in (-1, 1):
        crest = [Vector((s * (1.02 + 0.08 * math.sin(i)), -0.9 + 0.35 * i, 0.4 + 0.12 * math.sin(i * 1.3))) for i in range(7)]
        K.add_tube(m.glass("A8E4FF", 0.5), crest, [0.1, 0.16, 0.2, 0.2, 0.18, 0.13, 0.06], 8)
    for k, d in enumerate(fib_dirs(16, 2902)):
        p = Vector((d.x * 1.1, 0.15 + d.y * 1.35, 0.55))
        if abs(d.z) > 0.5:
            continue
        K.add_ico(m.tex, Matrix.Translation(p), 2, 0.09 + 0.04 * (k % 3), color=white)
    # cheek nozzles spraying forward
    for s in (-1, 1):
        K.add_tube(m.tex, [Vector((s * 0.75, -0.4, 1.0)), Vector((s * 0.95, -0.75, 0.95))], [0.08, 0.07], 8, color=lambda t: deep, point_end=False)
        K.add_cone(m.glass("BFE8FF", 0.4), K.frame(Vector((s * 0.97, -0.8, 0.95)), Vector((s * 0.15, -1, 0))), 0.05, 0.22 + 0.06 * tier, 0.55 + 0.2 * tier, 12, cap=False)
    face(m, tree, tier, 1.3, 0.3, 0.21, hx("#1A237E"), acc, 0.95, 0.28)
    tier_extras_w2(m, tier, 1.95, 0.9, acc, head=(0, -0.25), pod_z=1.05, pod_x=1.0, spike_y=0.7, spike_z=(1.3, 1.9))
    return m


# ======================================================= 30 SAND SCRUBBERS ===
def z30(tier):
    """Sand Scrubber: a sandy violet scarab with a bristle skirt, a gel pump and a sand trail."""
    m = unit(30, tier, 30100)
    acc = "C245F7"
    m.detail = {"scale": 16.0, "strength": 0.2, "speck": "#FFF0FF", "speck_scale": 55.0, "speck_amt": 0.2}
    s1, s2, gel, bristle, deep = hx("#DDA0FF"), hx("#A848E8"), hx("#F3B8FF"), hx("#FF6FD8"), hx("#6A1FC2")
    body = body_blob(m, lambda co, n: mix(s2, s1, sstep(-0.3, 0.8, n.z + 0.3 * fbm(co * 3, 2, 5))), 0.72, 3001, r=1.0, sx=1.12, sy=1.12, sz=0.85, sub=4, amp=0.03, seat=-0.42)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    # shell ridges across the back
    for k in range(3):
        y = 0.1 + k * 0.32
        pts = []
        for i in range(11):
            a = math.pi * i / 10
            d = Vector((math.cos(a), y, math.sin(a) * 0.9))
            loc, nrm = K.hit_dir(tree, d, center=Vector((0, y, 0.72)))
            if loc is not None:
                pts.append(loc + nrm * 0.03)
        if len(pts) > 2:
            K.add_tube(m.tex, pts, [0.06] * len(pts), 6, color=lambda t: deep, point_end=False)
    # bristle skirt
    for k in range(44):
        a = 2 * math.pi * k / 44
        p = Vector((math.cos(a) * 1.0, math.sin(a) * 1.0, 0.35))
        K.add_cone(m.tex, K.frame(p, Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, -1))), 0.05, 0.02, 0.38, 4, color=bristle)
    # gel domes on its back + a sanitizer pump
    for k, (x, y) in enumerate(((-0.55, 0.4), (0.6, 0.3), (0.0, 0.75), (-0.35, 0.95), (0.45, 0.85))[: 3 + tier]):
        loc, nrm = K.hit_dir(tree, Vector((x, y, 0.9)), center=Vector((0, 0, 0.72)))
        if loc is None:
            continue
        K.add_uvs(m.glass("F3B8FF", 0.55), K.frame(loc, nrm, scale=(1, 1, 0.7)), 14, 8, 0.2)
        K.add_ico(m.glow(acc), Matrix.Translation(loc + nrm * 0.08), 1, 0.06)
    lathe(m.tex, [(0.24, 1.42), (0.26, 1.55), (0.12, 1.6), (0.09, 1.85)], 16, color=hx("#FFFFFF"), center=Vector((0, 0.25, 0)))
    K.add_box(m.tex, Matrix.Translation((0, 0.05, 1.9)) @ Matrix.Diagonal((0.18, 0.55, 0.12, 1)), color=hx("#FFFFFF"))
    K.add_tube(m.glass("F3B8FF", 0.6), [Vector((0, -0.22, 1.86)), Vector((0, -0.28, 1.7)), Vector((0.02, -0.3, 1.6))], [0.05, 0.045, 0.06], 8, point_end=False)
    # drifting sand trail
    rnd = random.Random(3002)
    for k in range(8 + tier * 5):
        p = Vector((rnd.uniform(-0.7, 0.7), 1.05 + k * 0.07, 0.06 + rnd.random() * 0.12))
        K.add_ico(m.tex, Matrix.Translation(p) @ Matrix.Diagonal((1, 1, 0.6, 1)), 1, 0.08 + 0.05 * rnd.random(), color=mix(s1, gel, rnd.random()))
    for k in range(1 + tier):
        K.add_tube(m.glass(acc, 0.4), [Vector((-0.6 + 1.2 * k / max(tier, 1), 1.05, 0.25)), Vector((-0.6 + 1.2 * k / max(tier, 1), 1.4, 0.3)), Vector((-0.6 + 1.2 * k / max(tier, 1), 1.75, 0.4))], [0.06, 0.05, 0.015], 8)
    # pincer arms
    for s in (-1, 1):
        b = Vector((s * 0.95, -0.55, 0.65))
        K.add_tube(m.tex, [b, b + Vector((s * 0.25, -0.35, 0.05)), b + Vector((s * 0.15, -0.65, 0.1))], [0.1, 0.09, 0.08], 8, color=lambda t: s2, point_end=False)
        for j in (-1, 1):
            K.add_cone(m.tex, K.frame(b + Vector((s * 0.15, -0.68, 0.1)), Vector((j * 0.4, -1, 0))), 0.07, 0.0, 0.22, 6, color=bristle)
    face(m, tree, tier, 0.95, 0.36, 0.22, hx("#4A148C"), acc, 0.52, 0.36)
    tier_extras_w2(m, tier, 1.6, 1.1, acc, head=(0, -0.05), pod_z=0.95, pod_x=1.12, spike_z=(0.8, 1.35))
    return m


ZONES_A = [z21, z22, z23, z24, z25, z26, z27, z28, z29, z30]
