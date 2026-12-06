# units_w2_b.py - World 2 (Planet Sterilia) disinfectant units, zones 31-40.
# Same contract and helpers as units_w2_a.py (see there). Zone 40 is World 2's final boss.

import math
import random

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, sstep, fbm
from designs_rest import fib_dirs, orbit_points, crown
from spores_a import roundcube, teardrop
from units_w2_a import (UP, FWD, INDIGO, METAL, lathe, bubbles, arms, legs, unit, face, belt, tier_extras_w2,
                        shell, arc_pts, body_blob)


def jagged(a, b, n, amp, seed, bulge=Vector((0, 0, 0))):
    rnd = random.Random(seed)
    pts = []
    for i in range(n + 1):
        t = i / n
        p = a.lerp(b, t) + bulge * math.sin(t * math.pi)
        if 0 < i < n:
            p += Vector((rnd.uniform(-amp, amp), rnd.uniform(-amp, amp), rnd.uniform(-amp, amp)))
        pts.append(p)
    return pts


def fan(m, c, n, r, blades, blade_col, ring_col, hub_glow):
    K.ring_tube(m.tex, c, n, r, r * 0.12, 32, 6, color=ring_col)
    for k in range(blades):
        M = K.frame(c, n, twist=2 * math.pi * k / blades)
        K.add_box(m.tex, M @ Matrix.Translation((r * 0.5, 0, 0)) @ Matrix.Rotation(0.5, 4, "X") @ Matrix.Diagonal((r * 0.85, r * 0.32, 0.03, 1)), color=blade_col)
    K.add_ico(m.glow(hub_glow), Matrix.Translation(c), 1, r * 0.2)


# ============================================================ 31 STEAM MOPS ===
def z31(tier):
    """Steam Mop: a pink water-tank body on a steam-mop pad, popping steam rings out of its vents."""
    m = unit(31, tier, 31100)
    acc = "F7459B"
    m.detail = {"scale": 10.0, "strength": 0.12, "speck": "#FFFFFF", "speck_scale": 45.0, "speck_amt": 0.04}
    p1, p2, white, pad, deep = hx("#FF8EC4"), hx("#F7459B"), hx("#FFF0F7"), hx("#9FEFFF"), hx("#B81F7A")
    # mop pad with fringe and glowing vents
    pb = K.blob(r=1.0, sx=1.15, sy=0.72, sz=0.15, sub=3, amp=0.0, seed=3101)
    roundcube(pb, 6.0, 1.0)
    for v in pb.verts:
        v.co += Vector((0, 0, 0.16))
    K.paint(pb, lambda co, n: mix(pad, white, sstep(0.0, 0.8, n.z)))
    K.merge_into(m.tex, pb)
    pb.free()
    for k in range(40):
        a = 2 * math.pi * k / 40
        d = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((d.x * 1.12, d.y * 0.7, 0.12))
        K.add_tube(m.tex, [base, base + d * 0.14 + Vector((0, 0, -0.08))], [0.035, 0.03], 4, color=lambda t: white, point_end=False)
    for x in (-0.7, -0.35, 0.35, 0.7):
        K.add_box(m.glow(acc), Matrix.Translation((x, -0.55, 0.31)) @ Matrix.Diagonal((0.18, 0.08, 0.02, 1)))
    # swivel neck + tank body
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.28)), 0.28, 0.2, 0.2, 16, color=METAL)
    lathe(m.tex, [(0.0, 0.46), (0.55, 0.48), (0.68, 0.66), (0.7, 1.75), (0.58, 2.0), (0.25, 2.12), (0.0, 2.14)], 28,
          color=lambda z, a: mix(p2, p1, sstep(0.5, 1.9, z) * 0.6 + 0.4 * sstep(0.3, 0.9, math.cos(a + 1.2))))
    tree = K.bvh(m.tex)
    belt(m, 0.62, 0.69, 0.14)
    K.add_box(m.glass("BFF4FF", 0.5), Matrix.Translation((0, 0.68, 1.2)) @ Matrix.Diagonal((0.32, 0.06, 0.95, 1)))
    K.add_box(m.tex, Matrix.Translation((0, 0.66, 1.0)) @ Matrix.Diagonal((0.26, 0.04, 0.5, 1)), color=hx("#5CD6FF"))
    # handle with a D grip
    K.add_tube(m.tex, [Vector((0, 0.1, 2.08)), Vector((0, 0.22, 2.6)), Vector((0, 0.32, 2.98))], [0.07, 0.07, 0.07], 10, color=lambda t: white, point_end=False)
    K.ring_tube(m.tex, Vector((0, 0.34, 3.14)), Vector((1, 0, 0)), 0.17, 0.05, 20, 6, color=p2)
    # steam rings popping out of the vents, puff columns at the corners
    for k in range(2 + tier):
        s = (-1, 1)[k % 2]
        c = Vector((s * (0.75 + 0.12 * (k // 2)), -0.25 + 0.25 * (k // 2), 0.55 + 0.42 * k))
        K.ring_tube(m.glass("FFFFFF", 0.5), c, Vector((s * 0.35, -0.2, 1)), 0.22 + 0.06 * k, 0.05, 24, 6)
    for k, (x, y) in enumerate(((-1.0, 0.55), (1.0, 0.55), (-1.0, -0.55), (1.0, -0.55))[: 2 + tier]):
        for i in range(4):
            K.add_ico(m.glass("FFF4FA", 0.4), Matrix.Translation((x + 0.06 * math.sin(i + k), y, 0.45 + i * 0.28)), 2, 0.12 + i * 0.05)
    arms(m, 0.7, 1.3, p2, white, reach=0.45)
    face(m, tree, tier, 1.32, 0.27, 0.2, hx("#880E4F"), acc, 0.86, 0.26)
    tier_extras_w2(m, tier, 2.15, 0.78, acc, pod_z=1.2, pod_x=0.86, spike_z=(1.0, 1.9))
    return m


# ========================================================== 32 AIR PURIFIERS ===
def z32(tier):
    """Air Purifier: an orange purifier tower with a blossom fan on top and sweeping side fans."""
    m = unit(32, tier, 32100)
    acc = "F78245"
    m.detail = {"scale": 12.0, "strength": 0.12}
    o1, o2, cream, deep, mint = hx("#FFA56E"), hx("#F78245"), hx("#FFF3E6"), hx("#C2361F"), hx("#5CF2C2")
    body = K.blob(r=1.0, sub=4, amp=0.0, seed=3201)
    roundcube(body, 9.0, 1.0)
    for v in body.verts:
        v.co = Vector((v.co.x * 0.85, v.co.y * 0.72, v.co.z * 1.15 + 1.35))
    K.paint(body, lambda co, n: mix(mix(o2, o1, sstep(-0.4, 0.6, n.z)), cream, sstep(0.85, 0.98, n.z)))
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    # front intake grille + air-quality light strip
    for k in range(5):
        K.add_box(m.tex, Matrix.Translation((0, -0.73, 0.45 + k * 0.12)) @ Matrix.Diagonal((0.95, 0.04, 0.06, 1)), color=deep)
    K.add_box(m.glow(acc), Matrix.Translation((0, -0.74, 1.05)) @ Matrix.Diagonal((0.6, 0.03, 0.05, 1)))
    # filter panel on the back
    for i in range(3):
        for j in range(4):
            K.add_box(m.tex, Matrix.Translation((-0.4 + i * 0.4, 0.73, 0.65 + j * 0.35)) @ Matrix.Diagonal((0.34, 0.04, 0.3, 1)), color=mint if (i + j) % 2 else cream)
    # blossom fan on top
    top = Vector((0, 0, 2.52))
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.25
        K.add_ico(m.tex, Matrix.Translation(top + Vector((math.cos(a) * 0.62, math.sin(a) * 0.52, 0.02))) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.32, 0.18, 0.05, 1)), 2, 1.0, color=hx("#FFD0E8"))
    K.add_cone(m.tex, Matrix.Translation(top - UP * 0.05), 0.5, 0.5, 0.1, 28, color=deep)
    fan(m, top + UP * 0.08, UP, 0.45, 5, cream, o2, acc)
    # side fans on arms that sweep the air
    for s in (-1, 1):
        a0 = Vector((s * 0.82, 0, 1.45))
        c = Vector((s * 1.35, -0.25, 1.55))
        K.add_tube(m.tex, [a0, a0 + Vector((s * 0.3, -0.05, 0.0)), c - Vector((s * 0.08, -0.03, 0))], [0.08, 0.07, 0.07], 8, color=lambda t: METAL, point_end=False)
        n = Vector((s * 0.45, -1, 0.1)).normalized()
        K.add_cone(m.tex, K.frame(c - n * 0.08, n), 0.36, 0.36, 0.08, 24, color=o2)
        fan(m, c + n * 0.04, n, 0.32, 6, cream, deep, acc)
        for k in range(1 + tier):
            ctr = c + n * (0.45 + 0.3 * k)
            pts = [ctr + Vector((s * 0.45 * math.cos(t), 0.0, 0.25 * math.sin(t * 2) - 0.1 * k)) for t in (-1.2, -0.6, 0.0, 0.6, 1.2)]
            K.add_tube(m.glass(acc, 0.4), pts, [0.015, 0.05, 0.07, 0.05, 0.015], 8)
    legs(m, (-0.45, 0.45), o2, h=0.22, foot=deep)
    face(m, tree, tier, 1.72, 0.3, 0.21, hx("#BF360C"), acc, 1.3, 0.28)
    tier_extras_w2(m, tier, 2.68, 0.9, acc, pod_z=0.95, pod_x=1.0, crown_r=0.4, spike_z=(1.0, 2.2))
    return m


# ========================================================= 33 SQUEEGEE BOTS ===
def z33(tier):
    """Squeegee Bot: a lime wheeled bot pushing a wide squeegee blade, leaving clean lane streaks."""
    m = unit(33, tier, 33100)
    acc = "DAF745"
    m.detail = {"scale": 12.0, "strength": 0.12}
    y1, y2, blade, wheel, aqua = hx("#EEFF7A"), hx("#C8EB2E"), hx("#2E3FD9"), hx("#3A2BB8"), hx("#45D8F7")
    body = K.blob(r=1.0, sub=4, amp=0.0, seed=3301)
    roundcube(body, 7.0, 1.0)
    for v in body.verts:
        v.co = Vector((v.co.x * 0.95, v.co.y * 0.75, v.co.z * 0.8 + 1.15))
    K.paint(body, lambda co, n: mix(y2, y1, sstep(-0.4, 0.6, n.z)))
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    belt(m, 0.62, 0.95, 0.14, sx=1.0, sy=0.78)
    # big side wheels
    for s in (-1, 1):
        c = Vector((s * 0.98, 0.1, 0.38))
        K.add_cone(m.tex, K.frame(c - Vector((s * 0.12, 0, 0)), Vector((s, 0, 0))), 0.38, 0.38, 0.24, 24, color=wheel)
        K.add_cone(m.tex, K.frame(c + Vector((s * 0.12, 0, 0)), Vector((s, 0, 0))), 0.16, 0.16, 0.04, 16, color=y1)
        for k in range(10):
            a = 2 * math.pi * k / 10
            K.add_box(m.tex, Matrix.Translation(c + Vector((0, math.cos(a) * 0.39, math.sin(a) * 0.39))) @ Matrix.Rotation(a, 4, "X") @ Matrix.Diagonal((0.26, 0.06, 0.04, 1)), color=hx("#5B4CE0"))
    # squeegee: arms push a wide blade (wider each tier)
    W = 1.05 + 0.25 * tier
    bar = Vector((0, -1.05, 0.62))
    for s in (-1, 1):
        a0 = Vector((s * 0.9, -0.2, 1.1))
        K.add_tube(m.tex, [a0, a0 + Vector((s * 0.2, -0.45, -0.15)), Vector((s * 0.75, -1.0, 0.68))], [0.08, 0.075, 0.07], 8, color=lambda t: aqua, point_end=False)
        K.add_ico(m.tex, Matrix.Translation((s * 0.75, -1.02, 0.66)), 1, 0.11, color=y1)
    K.add_tube(m.tex, [bar + Vector((-W, 0, 0)), bar + Vector((W, 0, 0))], [0.07, 0.07], 10, color=lambda t: y1, point_end=False)
    K.add_box(m.tex, Matrix.Translation(bar + Vector((0, -0.02, -0.15))) @ Matrix.Diagonal((2 * W, 0.08, 0.22, 1)), color=blade)
    K.add_box(m.tex, Matrix.Translation(bar + Vector((0, -0.06, -0.3))) @ Matrix.Diagonal((2 * W, 0.04, 0.1, 1)), color=hx("#5C6CFF"))
    for k in range(int(4 + 3 * tier)):
        x = -W + 0.15 + (2 * W - 0.3) * k / max(1, 3 + 3 * tier)
        K.add_ico(m.glass("C8F6FF", 0.6), Matrix.Translation(bar + Vector((x, -0.12, -0.4))) @ Matrix.Diagonal((1, 1, 1.4, 1)), 1, 0.05)
    # mini squeegee "hair" on the head
    K.add_tube(m.tex, [Vector((0, 0.05, 1.82)), Vector((0, 0.05, 2.1))], [0.06, 0.05], 8, color=lambda t: aqua, point_end=False)
    K.add_box(m.tex, Matrix.Translation((0, 0.05, 2.14)) @ Matrix.Diagonal((1.0, 0.12, 0.1, 1)), color=y1)
    K.add_box(m.tex, Matrix.Translation((0, 0.05, 2.24)) @ Matrix.Diagonal((0.95, 0.06, 0.12, 1)), color=blade)
    # clean lane streaks on the floor
    for k in range(2 + tier * 2):
        x = (-0.6, 0.6, -1.2, 1.2, 0.0, -1.6)[k]
        K.add_box(m.glass("E2FCFF", 0.45), Matrix.Translation((x, 0.6, 0.02)) @ Matrix.Diagonal((0.16, 2.2, 0.02, 1)))
        K.add_ico(m.glow(acc), Matrix.Translation((x, 1.75, 0.04)), 0, 0.04)
    face(m, tree, tier, 1.3, 0.32, 0.22, hx("#33691E"), acc, 0.86, 0.3)
    tier_extras_w2(m, tier, 2.32, 0.95, acc, pod_z=1.15, pod_x=1.02, crown_r=0.4)
    return m


# ======================================================= 34 CHROME SCRUBBERS ===
def z34(tier):
    """Chrome Scrubber: a mirror-chrome racer on wire-brush wheels with a steel-wool bumper."""
    m = unit(34, tier, 34100)
    acc = "48F745"
    m.detail = {"scale": 6.0, "strength": 0.06}
    hi, mid, lo, low2, stripe = hx("#F4FBFF"), hx("#A9C9F5"), hx("#4F6BD6"), hx("#CBD8FF"), hx("#48F745")

    def chrome(co, n):
        if abs(co.x) > 0.08 and abs(co.x) < 0.2 and n.z > 0.25:
            return stripe
        if n.z >= -0.05:
            return mix(lo, mix(mid, hi, sstep(0.4, 0.9, n.z)), sstep(-0.05, 0.35, n.z))
        return mix(lo, low2, sstep(-0.05, -0.6, n.z))

    body = body_blob(m, chrome, 0.98, 3401, r=1.0, sx=0.85, sy=1.3, sz=0.66, sub=4, amp=0.0)
    for v in body.verts:  # pointed nose forward
        if v.co.y < 0:
            v.co.z -= (v.co.y ** 2) * 0.08
    K.paint(body, chrome)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    # four wire-brush wheels
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = Vector((sx * 0.84, sy * 0.75, 0.36))
            K.add_cone(m.tex, K.frame(c - Vector((sx * 0.12, 0, 0)), Vector((sx, 0, 0))), 0.3, 0.3, 0.24, 20, color=hx("#3A2BB8"))
            K.add_cone(m.tex, K.frame(c + Vector((sx * 0.12, 0, 0)), Vector((sx, 0, 0))), 0.14, 0.14, 0.03, 14, color=stripe)
            for k in range(12):
                a = 2 * math.pi * k / 12
                d = Vector((0, math.cos(a), math.sin(a)))
                K.add_cone(m.tex, K.frame(c + d * 0.26, d), 0.03, 0.0, 0.14, 4, color=lambda t: mix(mid, stripe, t), smooth=False)
    # steel-wool bumper ball
    bc = Vector((0, -1.2, 0.5))
    K.add_ico(m.tex, Matrix.Translation(bc), 2, 0.24, color=mid)
    for k, d in enumerate(fib_dirs(26, 3402, 0.2)):
        K.add_cone(m.tex, K.frame(bc + d * 0.2, d), 0.035, 0.0, 0.16, 4, color=lambda t: mix(mid, hi, t), smooth=False)
    # spoiler, twin exhausts with green flames, speed trails
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * 0.45, 1.15, 1.45)) @ Matrix.Diagonal((0.06, 0.12, 0.35, 1)), color=lo)
        p = Vector((s * 0.3, 1.25, 0.72))
        K.add_cone(m.tex, K.frame(p, Vector((0, 1, 0))), 0.1, 0.12, 0.25, 12, color=hi)
        for hexc, L, r in ((acc, 0.4 + 0.08 * tier, 0.12), ("C8FFC0", 0.25 + 0.05 * tier, 0.06)):
            K.add_cone(m.glow(hexc), K.frame(p + Vector((0, 0.25, 0)), Vector((0, 1, 0))), r, 0.0, L, 8)
    K.add_box(m.tex, Matrix.Translation((0, 1.2, 1.65)) @ Matrix.Diagonal((1.45, 0.38, 0.07, 1)), color=stripe)
    for k in range(2 + tier * 2):
        x = (-0.75, 0.75, -0.95, 0.95, -0.5, 0.5)[k]
        z = (1.05, 1.05, 0.6, 0.6, 1.4, 1.4)[k]
        K.add_tube(m.glass(acc, 0.4), [Vector((x, 0.95, z)), Vector((x * 1.05, 1.35, z)), Vector((x * 1.1, 1.7 + 0.1 * (k % 2), z))], [0.06, 0.045, 0.012], 8)
    face(m, tree, tier, 1.08, 0.3, 0.2, hx("#1B5E20"), acc, 0.72, 0.3)
    tier_extras_w2(m, tier, 1.62, 0.9, acc, head=(0, -0.2), pod_z=0.95, pod_x=0.98, spike_y=0.85, spike_z=(1.0, 1.5))
    return m


# =============================================================== 35 IONIZERS ===
def z35(tier):
    """Ionizer: a mint orb on a tesla-coil base, crackling ion bolts and charged + particles."""
    m = unit(35, tier, 35100)
    acc = "45F7D5"
    m.detail = {"scale": 10.0, "strength": 0.1}
    m1, m2, line, coil, deep = hx("#EAFFFB"), hx("#7FFFE6"), hx("#1FA88F"), hx("#5A7BFF"), hx("#2A3FC2")
    lathe(m.tex, [(0.0, 0.0), (0.78, 0.0), (0.82, 0.12), (0.62, 0.22), (0.45, 0.32), (0.4, 0.52)], 28, color=lambda z, a: mix(deep, coil, sstep(0.0, 0.4, z)))
    for k in range(4):
        K.ring_tube(m.tex, Vector((0, 0, 0.3 + 0.06 * k)), UP, 0.46 - 0.02 * k, 0.03, 24, 4, color=hx("#FF8AD8"))
    body = body_blob(m, lambda co, n: line if abs(math.sin((co.z - 1.3) * 7.5)) < 0.1 else mix(m2, m1, sstep(-0.5, 0.7, n.z)), 1.32, 3501, r=0.86, sub=4, amp=0.0)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    # emitter rod + glowing tip
    K.add_tube(m.tex, [Vector((0, 0, 2.1)), Vector((0, 0, 2.55))], [0.07, 0.05], 8, color=lambda t: coil, point_end=False)
    top = Vector((0, 0, 2.65))
    K.add_ico(m.glow(acc), Matrix.Translation(top), 2, 0.16)
    K.ring_tube(m.tex, Vector((0, 0, 2.4)), UP, 0.16, 0.03, 16, 4, color=hx("#FFD200"))
    # ion bolts arcing down to the base (never in front of the face)
    angles = [a for a in (0.2, 2.9, 1.3, 1.85, 5.6, 3.8, 0.75, 2.4) if math.sin(a) > -0.55][: 2 + tier * 2]
    for k, a in enumerate(angles):
        end = Vector((math.cos(a) * 0.82, math.sin(a) * 0.82, 0.14))
        bulge = Vector((math.cos(a), math.sin(a), 0)) * 0.95
        pts = jagged(top, end, 9, 0.08, 3502 + k, bulge)
        K.add_tube(m.glow(acc), pts, [0.03] * len(pts), 5, point_end=False)
        K.add_tube(m.glass("C8FFF4", 0.3), pts, [0.07] * len(pts), 6, point_end=False)
    # charged particles with + signs
    for k, p in enumerate(orbit_points(Vector((0, 0, 1.35)), Vector((0.15, 0.1, 1)), 1.35, 4 + tier * 2, 0.4)):
        K.add_ico(m.glass("E6FFFA", 0.45), Matrix.Translation(p), 1, 0.13)
        for ax in ((0.16, 0.03, 0.04), (0.04, 0.03, 0.16)):
            K.add_box(m.glow("FFFFFF" if k % 2 else acc), Matrix.Translation(p + Vector((0, -0.12, 0))) @ Matrix.Diagonal((*ax, 1)))
    for k in range(2 + tier):
        K.ring_tube(m.glass(acc, 0.4), Vector((0, 0, 0.03)), UP, 1.05 + 0.3 * k, 0.03, 48, 5)
    # electrode arms
    for s in (-1, 1):
        a0 = Vector((s * 0.8, 0, 1.2))
        tip = a0 + Vector((s * 0.4, -0.35, 0.05))
        K.add_tube(m.tex, [a0, a0 + Vector((s * 0.2, -0.1, -0.05)), tip], [0.07, 0.06, 0.06], 8, color=lambda t: coil, point_end=False)
        K.add_ico(m.glow(acc), Matrix.Translation(tip), 1, 0.1)
    face(m, tree, tier, 1.42, 0.3, 0.22, hx("#00695C"), acc, 0.98, 0.3)
    tier_extras_w2(m, tier, 2.18, 0.88, acc, pod_z=1.0, pod_x=0.98, crown_r=0.36, spike_z=(1.0, 1.9))
    return m


# ======================================================== 36 ANTISEPTIC EELS ===
def z36(tier):
    """Antiseptic Eel: a coiled glowing deep-sea eel rearing its head to lob antiseptic arcs."""
    m = unit(36, tier, 36100)
    acc = "4587F7"
    m.detail = {"scale": 10.0, "strength": 0.12, "speck": "#BFE0FF", "speck_scale": 40.0, "speck_amt": 0.06}
    e1, e2, belly, fin, deep = hx("#62A2FF"), hx("#2E5FE0"), hx("#C4E4FF"), hx("#7FF0FF"), hx("#1B2FA8")
    # coil on the floor rising into the neck
    pts, radii = [], []
    N = 30
    for i in range(N + 1):
        t = i / N
        ang = math.pi / 2 + 2 * math.pi * 1.25 * t
        rr = 1.0 - 0.3 * t
        pts.append(Vector((math.cos(ang) * rr, math.sin(ang) * rr * 0.95, 0.12 + 0.1 * t + 0.25 * t * t)))
        radii.append(0.05 + 0.22 * t)
    neck = [Vector((-0.55, 0.12, 0.62)), Vector((-0.3, 0.25, 0.98)), Vector((-0.05, 0.18, 1.32)), Vector((0, 0.0, 1.55))]
    pts += neck
    radii += [0.28, 0.29, 0.3, 0.3]
    K.add_tube(m.tex, pts, radii, 12, color=lambda t: mix(e2, e1, 0.4 + 0.6 * math.sin(t * 40) ** 2 * 0.4 + 0.3 * t), point_end=False)
    # bioluminescent spots + dorsal fin along the body
    for i in range(3, len(pts) - 1, 3):
        d = (pts[i + 1] - pts[i - 1]).normalized()
        side = d.cross(UP).normalized()
        for s in (-1, 1):
            K.add_ico(m.glow(acc if (i // 3) % 2 else "9FE8FF"), Matrix.Translation(pts[i] + side * s * radii[i] * 0.95 + UP * radii[i] * 0.2), 0, 0.035 + 0.04 * radii[i])
        K.add_cone(m.tex, K.frame(pts[i] + UP * radii[i] * 0.8, UP - d * 0.6, scale=(0.25, 1, 1)), radii[i] * 0.8, 0.0, radii[i] * 0.9, 4, color=fin, smooth=False)
    # head with a long snout and frilly gill fins
    hb = body_blob(m, lambda co, n: belly if (n.z < -0.3 and n.y < 0.3) else mix(e2, e1, sstep(-0.3, 0.7, n.z)), 0.0, 3601, r=0.55, sx=0.85, sy=1.1, sz=0.75, sub=4, amp=0.0)
    for v in hb.verts:
        v.co += Vector((0, -0.18, 1.78))
    K.paint(hb, lambda co, n: belly if (n.z < -0.3 and n.y < 0.3) else mix(e2, e1, sstep(-0.3, 0.7, n.z)))
    K.merge_into(m.tex, hb)
    tree = K.bvh(hb)
    hb.free()
    for s in (-1, 1):
        K.add_cone(m.tex, K.frame(Vector((s * 0.44, 0.05, 1.82)), Vector((s, 0.6, 0.4)), scale=(1, 0.25, 1)), 0.25, 0.0, 0.45, 5, color=fin, smooth=False)
        K.add_ico(m.glow(acc), Matrix.Translation((s * 0.62, 0.2, 1.98)), 0, 0.05)
    # lure on a stalk (deep-sea glow)
    K.add_tube(m.tex, [Vector((0, -0.1, 2.15)), Vector((0, -0.35, 2.5)), Vector((0, -0.65, 2.55))], [0.035, 0.03, 0.025], 5, color=lambda t: fin, point_end=False)
    K.add_ico(m.glow("9FE8FF"), Matrix.Translation((0, -0.7, 2.5)), 1, 0.09)
    # antiseptic globs lobbed from the mouth in high arcs, splashing on the floor
    for k in range(1 + tier):
        a = (-0.75, 0.75, 0.0)[k]
        d = Vector((math.sin(a), -math.cos(a), 0))
        arc = [Vector((0, -0.75, 1.62)) + d * (t * 1.75) + UP * (math.sin(t * math.pi) * 0.75 - t * 1.5) for t in [i / 9 for i in range(10)]]
        for i, p in enumerate(arc[1:-1]):
            K.add_uvs(m.glass("8FD3FF", 0.55), Matrix.Translation(p), 12, 6, 0.06 + 0.012 * i)
            if i % 2 == 0:
                K.add_ico(m.glow(acc), Matrix.Translation(p), 0, 0.03 + 0.006 * i)
        splat = Vector((arc[-1].x, arc[-1].y, 0.04))
        K.add_uvs(m.glass("8FD3FF", 0.5), Matrix.Translation(splat) @ Matrix.Diagonal((1, 1, 0.35, 1)), 14, 6, 0.22)
        K.ring_tube(m.glow(acc), splat, UP, 0.3, 0.025, 24, 4)
    bubbles(m, (5, 9, 14)[tier], (0, 0, 1.3), 1.4, 3603, hexc="D6ECFF", rmin=0.04, rmax=0.1)
    face(m, tree, tier, 1.9, 0.22, 0.17, hx("#0D47A1"), acc, 1.62, 0.25)
    tier_extras_w2(m, tier, 2.2, 0.9, acc, head=(0, -0.15), pod_z=0.55, pod_x=0.95, crown_r=0.32, spike_y=0.32, spike_z=(0.75, 1.3))
    return m


# ======================================================== 37 PLASMA CLEANERS ===
def z37(tier):
    """Plasma Cleaner: a hovering violet capsule with a plasma ball dome and rotating plasma beams."""
    m = unit(37, tier, 37100)
    acc = "9645F7"
    m.detail = {"scale": 10.0, "strength": 0.1}
    v1, v2, white, coil, deep = hx("#B888FF"), hx("#8A3DF0"), hx("#F3EBFF"), hx("#FF7AE6"), hx("#4A1FB8")
    lathe(m.tex, [(0.0, 0.35), (0.45, 0.38), (0.72, 0.55), (0.8, 0.9), (0.78, 1.5), (0.6, 1.72), (0.5, 1.78), (0.0, 1.79)], 28,
          color=lambda z, a: mix(v2, v1, sstep(0.4, 1.6, z) * 0.6 + 0.4 * sstep(0.3, 0.9, math.cos(a + 1.2))))
    tree = K.bvh(m.tex)
    K.ring_tube(m.glow(acc), Vector((0, 0, 1.62)), UP, 0.66, 0.035, 32, 5)
    # plasma ball in a glass dome
    K.ring_tube(m.tex, Vector((0, 0, 1.79)), UP, 0.5, 0.06, 28, 6, color=METAL)
    K.add_uvs(m.glass("E6D6FF", 0.3), Matrix.Translation((0, 0, 1.82)) @ Matrix.Diagonal((1, 1, 0.95, 1)), 20, 12, 0.5)
    core = Vector((0, 0, 1.95))
    K.add_ico(m.glow("C69BFF"), Matrix.Translation(core), 2, 0.2)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation(core), 1, 0.09)
    for k, d in enumerate(fib_dirs(6, 3702)):
        if d.z < -0.3:
            continue
        pts = jagged(core, core + d * 0.44, 4, 0.05, 3703 + k)
        K.add_tube(m.glow("E0C2FF"), pts, [0.02] * len(pts), 4, point_end=False)
    # waist emitter ring with rotating plasma beams
    K.ring_tube(m.tex, Vector((0, 0, 1.0)), UP, 0.84, 0.07, 36, 6, color=coil)
    nb = 2 + tier * 2
    for k in range(nb):  # spread around the back and sides, flaring outward, never across the face
        a = -math.pi / 2 + (k + 1) * 2 * math.pi / (nb + 1)
        d = Vector((math.cos(a), math.sin(a), 0))
        tang = Vector((-math.sin(a), math.cos(a), 0)) * (1 if d.x >= 0 else -1)
        base = Vector((0, 0, 1.0)) + d * 0.88
        K.add_ico(m.tex, Matrix.Translation(base), 1, 0.11, color=white)
        L = 0.85 + 0.2 * tier
        end = base + (d * 0.7 + tang * 0.5).normalized() * L
        K.add_tube(m.glow(acc), [base, end], [0.06, 0.02], 6, point_end=False)
        K.add_tube(m.glass("D6B8FF", 0.35), [base, end], [0.13, 0.05], 8, point_end=False)
    # hover thruster
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.2)), 0.25, 0.4, 0.17, 20, color=deep)
    K.ring_tube(m.glow(acc), Vector((0, 0, 0.22)), UP, 0.33, 0.035, 24, 4)
    K.add_cone(m.glass("C69BFF", 0.35), K.frame(Vector((0, 0, 0.2)), -UP), 0.22, 0.42, 0.18, 16, cap=False)
    arms(m, 0.8, 1.3, v2, coil, reach=0.45)
    face(m, tree, tier, 1.2, 0.3, 0.21, hx("#4A148C"), acc, 0.74, 0.3)
    tier_extras_w2(m, tier, 2.35, 0.85, acc, pod_z=1.25, pod_x=0.95, crown_r=0.4, spike_z=(0.9, 1.6))
    return m


# ======================================================== 38 LASER SCRUBBERS ===
def z38(tier):
    """Laser Scrubber: a hexagonal pink turret on a bristle skirt, firing volleys of laser bolts."""
    m = unit(38, tier, 38100)
    acc = "F745C7"
    m.detail = {"scale": 10.0, "strength": 0.1}
    p1, p2, white, deep = hx("#FF96E3"), hx("#E53BB8"), hx("#FFF0FB"), hx("#8A1F9E")
    lathe(m.tex, [(0.0, 0.35), (0.8, 0.36), (0.92, 0.5), (0.92, 1.6), (0.8, 1.75), (0.0, 1.76)], 6, smooth=False,
          color=lambda z, a: white if (z < 0.48 or z > 1.66) else mix(p2, p1, sstep(0.5, 1.5, z)))
    tree = K.bvh(m.tex)
    lathe(m.glow(acc), [(0.93, 1.52), (0.95, 1.55), (0.95, 1.58), (0.93, 1.61)], 6, smooth=False)
    # turret dome + main laser barrel
    K.add_uvs(m.tex, Matrix.Translation((0, 0.05, 1.76)) @ Matrix.Diagonal((1, 1, 0.6, 1)), 20, 10, 0.5, color=white)
    K.add_tube(m.tex, [Vector((0, -0.25, 1.98)), Vector((0, -0.95, 2.02))], [0.1, 0.09], 12, color=lambda t: METAL, point_end=False)
    for k in range(3):
        K.ring_tube(m.tex, Vector((0, -0.45 - 0.18 * k, 1.99 + 0.006 * k)), FWD, 0.11, 0.025, 16, 4, color=p2)
    K.add_cone(m.glow(acc), K.frame(Vector((0, -0.95, 2.02)), FWD), 0.08, 0.08, 0.04, 12)
    barrels = [Vector((0, -1.0, 2.02))]
    if tier >= 1:
        for s in (-1, 1):
            b0 = Vector((s * 0.72, -0.2, 1.88))
            K.add_box(m.tex, Matrix.Translation(b0 + Vector((0, 0.15, -0.05))) @ Matrix.Diagonal((0.3, 0.5, 0.25, 1)), color=white)
            K.add_tube(m.tex, [b0, b0 + Vector((0, -0.6, 0))], [0.07, 0.065], 10, color=lambda t: METAL, point_end=False)
            barrels.append(b0 + Vector((0, -0.62, 0)))
    # laser bolt volleys
    for bi, b in enumerate(barrels):
        for k in range(2 + tier):
            p = b + Vector((0, -0.35 - 0.45 * k, 0.0))
            K.add_tube(m.glow(acc), [p, p + Vector((0, -0.28, 0))], [0.05, 0.05], 8, point_end=True)
            K.add_tube(m.glass("FFC2EE", 0.35), [p + Vector((0, 0.04, 0)), p + Vector((0, -0.3, 0))], [0.1, 0.1], 8)
    # prism crystals on the shoulders
    for s in (-1, 1):
        for j in range(2):
            K.crystal(m.glass(("FFC2EE", "C2F4FF")[j], 0.6), Vector((s * (0.55 + 0.15 * j), 0.35, 1.74)), Vector((s * 0.4, 0.2, 1)), 0.4 - 0.1 * j, 0.09, seg=6)
    # bristle skirt base
    for k in range(36):
        a = 2 * math.pi * k / 36
        p = Vector((math.cos(a) * 0.78, math.sin(a) * 0.78, 0.4))
        K.add_cone(m.tex, K.frame(p, Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, -1))), 0.05, 0.02, 0.4, 4, color=hx("#FFD0F2"))
    arms(m, 0.92, 1.15, p2, white, reach=0.4)
    face(m, tree, tier, 1.12, 0.28, 0.2, deep, acc, 0.7, 0.3)
    tier_extras_w2(m, tier, 2.12, 0.9, acc, head=(0, 0.15), pod_z=1.05, pod_x=1.05, crown_r=0.38, spike_z=(0.9, 1.6))
    return m


# =========================================================== 39 CLEAN KNIGHTS ===
def z39(tier):
    """Clean Knight: a white enamel knight with a coral plume, scrub-brush shield and brush lance."""
    m = unit(39, tier, 39100)
    acc = "F75645"
    m.detail = {"scale": 10.0, "strength": 0.1, "speck": "#FFFFFF", "speck_scale": 50.0, "speck_amt": 0.05}
    a1, a2, red, gold, visor = hx("#FFF7F4"), hx("#FFC4B8"), hx("#F75645"), hx("#FFC93C"), hx("#2B1F66")
    torso = body_blob(m, lambda co, n: mix(a2, a1, sstep(-0.5, 0.5, n.z)), 1.15, 3901, r=1.0, sx=0.82, sy=0.68, sz=0.62, sub=4, amp=0.0)
    K.merge_into(m.tex, torso)
    torso.free()
    # tabard with a scrub-brush emblem
    K.add_box(m.tex, Matrix.Translation((0, -0.62, 0.95)) @ Matrix.Diagonal((0.7, 0.06, 0.85, 1)), color=red)
    K.add_box(m.tex, Matrix.Translation((0, -0.66, 1.08)) @ Matrix.Diagonal((0.38, 0.04, 0.12, 1)), color=a1)
    for k in range(6):
        K.add_cone(m.tex, K.frame(Vector((-0.15 + k * 0.06, -0.67, 1.02)), -UP), 0.018, 0.012, 0.18, 4, color=gold)
    # helmet with a dark visor band
    lathe(m.tex, [(0.0, 1.66), (0.5, 1.68), (0.56, 1.88), (0.58, 2.3), (0.5, 2.5), (0.3, 2.62), (0.0, 2.66)], 28,
          color=lambda z, a: mix(a2, a1, sstep(1.7, 2.4, z)))
    K.add_box(m.tex, Matrix.Translation((0, -0.53, 2.16)) @ Matrix.Diagonal((0.85, 0.12, 0.3, 1)), color=visor)
    tree = K.bvh(m.tex)
    K.ring_tube(m.tex, Vector((0, 0, 1.7)), UP, 0.52, 0.05, 28, 5, color=gold)
    K.add_box(m.tex, Matrix.Translation((0, -0.58, 2.42)) @ Matrix.Diagonal((0.06, 0.04, 0.22, 1)), color=gold)
    # plume
    plume = [Vector((0, 0.0, 2.68)), Vector((0, 0.25, 2.82)), Vector((0, 0.55, 2.7)), Vector((0, 0.75, 2.4)), Vector((0, 0.82, 2.1))]
    for i, p in enumerate(plume):
        K.add_ico(m.tex, Matrix.Translation(p), 2, 0.17 - 0.02 * i, color=mix(red, hx("#FF9A7A"), i / 4))
    # pauldrons
    for s in (-1, 1):
        K.add_ico(m.tex, Matrix.Translation((s * 0.78, 0, 1.52)) @ Matrix.Diagonal((1, 0.9, 0.6, 1)), 2, 0.32, color=a1)
        K.ring_tube(m.tex, Vector((s * 0.78, 0, 1.44)), UP, 0.3, 0.035, 20, 4, color=red)
    # scrub-brush shield (left) and brush lance (right)
    sc = Vector((-1.12, -0.35, 1.05))
    sh = K.blob(r=1.0, sx=0.1, sy=0.5, sz=0.65, sub=3, amp=0.0, seed=3902)
    rot = Matrix.Rotation(-0.6, 4, "Z")
    for v in sh.verts:
        v.co = rot @ v.co + sc
    K.paint(sh, lambda co, n: red if (co - sc).length < 0.5 else gold)
    K.merge_into(m.tex, sh)
    sh.free()
    sn = (rot @ Vector((-1, 0, 0))).normalized() + Vector((0, -0.4, 0))
    sn.normalize()
    K.ring_tube(m.tex, sc + sn * 0.05, sn, 0.42, 0.035, 28, 4, color=gold)
    K.add_box(m.tex, K.frame(sc + sn * 0.1, sn) @ Matrix.Diagonal((0.42, 0.12, 0.06, 1)), color=a1)
    for k in range(5):
        K.add_cone(m.tex, K.frame(sc + sn * 0.12 + Vector((0, 0, -0.08)) + (rot @ Vector((0, 1, 0))) * (-0.16 + 0.08 * k), sn - UP * 0.2), 0.02, 0.0, 0.2, 4, color=a1)
    hand = Vector((1.05, -0.45, 1.05))
    K.add_tube(m.tex, [Vector((0.78, -0.05, 1.35)), Vector((0.98, -0.3, 1.15)), hand], [0.1, 0.09, 0.09], 8, color=lambda t: a1, point_end=False)
    K.add_ico(m.tex, Matrix.Translation(hand), 1, 0.13, color=red)
    tipdir = Vector((0.05, -1, 0.45)).normalized()
    pole0, pole1 = hand - tipdir * 0.5, hand + tipdir * 1.2
    K.add_tube(m.tex, [pole0, pole1], [0.05, 0.05], 8, color=lambda t: gold, point_end=False)
    K.add_cone(m.tex, K.frame(pole1, tipdir), 0.14, 0.14, 0.38, 14, color=red)
    for k in range(16):
        a = 2 * math.pi * k / 16
        M = K.frame(pole1, tipdir, twist=a)
        for j in range(2):
            K.add_cone(m.tex, M @ Matrix.Translation((0.12, 0, 0.08 + 0.2 * j)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), 0.02, 0.0, 0.18, 4, color=a1)
    # legs, sabatons and the marching ring dashes
    legs(m, (-0.32, 0.32), a1, h=0.55, r=0.13, foot=visor)
    for k in range(1 + tier):
        R = 1.35 + 0.28 * k
        for j in range(14):
            a0 = 2 * math.pi * j / 14 + k * 0.2
            K.add_tube(m.glass(acc, 0.45), arc_pts((0, 0), R, 0.03, a0, a0 + 0.25, 4), [0.035] * 4, 4, point_end=False)
    face(m, tree, tier, 2.17, 0.2, 0.15, hx("#B71C1C"), acc, 1.9, 0.2)
    tier_extras_w2(m, tier, 2.66, 0.85, acc, head=(0, -0.05), pod_z=1.15, pod_x=1.05, crown_r=0.36, spike_y=0.6, spike_z=(0.9, 1.6))
    return m


# =========================================================== 40 QUEEN CLEANSER ===
def _icon(m, kind, p):
    """Mini versions of earlier World 2 attacks orbiting the Queen (combined pattern)."""
    if kind == 0:  # suds bubble
        K.add_uvs(m.glass("E9E2FF", 0.4), Matrix.Translation(p), 14, 8, 0.17)
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-0.06, -0.1, 0.06))), 0, 0.035)
    elif kind == 1:  # laser bolt
        K.add_tube(m.glow("F745C7"), [p - Vector((0.15, 0, 0)), p + Vector((0.15, 0, 0))], [0.05, 0.05], 8)
    elif kind == 2:  # plasma orb
        K.add_ico(m.glow("C69BFF"), Matrix.Translation(p), 1, 0.09)
        K.add_uvs(m.glass("E6D6FF", 0.35), Matrix.Translation(p), 14, 8, 0.15)
    elif kind == 3:  # steam ring
        K.ring_tube(m.glass("FFFFFF", 0.5), p, Vector((0.3, -0.4, 1)), 0.14, 0.04, 20, 5)
    elif kind == 4:  # lemon polish drop
        d = teardrop(0.1, sub=2, point=1.7, seed=4)
        for v in d.verts:
            v.co = Vector((v.co.x, -v.co.y, -v.co.z)) + p
        K.merge_into(m.glass("FFE84A", 0.65), d)
        d.free()
    elif kind == 5:  # ion bolt
        pts = jagged(p + Vector((0, 0, 0.2)), p - Vector((0, 0, 0.2)), 4, 0.06, 4005)
        K.add_tube(m.glow("45F7D5"), pts, [0.03] * len(pts), 4, point_end=False)
    elif kind == 6:  # sponge cube
        K.add_box(m.tex, Matrix.Translation(p) @ Matrix.Diagonal((0.22, 0.16, 0.16, 1)), color=hx("#F7AE45"))
        K.add_box(m.tex, Matrix.Translation(p + Vector((0, 0, 0.1))) @ Matrix.Diagonal((0.22, 0.16, 0.05, 1)), color=hx("#3FE08A"))
    else:  # buffer disc
        K.add_cone(m.tex, K.frame(p, Vector((0.2, -0.3, 1))), 0.16, 0.15, 0.06, 16, color=hx("#FF7AD9"))


def z40(tier):
    """Queen Cleanser: World 2's final boss, a regal gowned queen with a spray scepter, a cape,
    a ruff collar and every earlier World 2 attack orbiting her."""
    m = unit(40, tier, 40100)
    acc = "F7E945"
    m.detail = {"scale": 10.0, "strength": 0.08, "speck": "#FFFFFF", "speck_scale": 55.0, "speck_amt": 0.06}
    gown, g2, pink, gold, cape, skin = hx("#FFF39A"), hx("#FFD83A"), hx("#FF5CC6"), hx("#FFB82E"), hx("#8448FF"), hx("#FFDDB0")

    def gown_col(z, a):
        if z < 0.2:
            return gold
        if math.sin(a * 6) > 0.55 and z < 1.4:
            return pink
        return mix(g2, gown, sstep(0.2, 1.5, z))

    lathe(m.tex, [(1.05, 0.04), (1.1, 0.14), (0.98, 0.5), (0.8, 0.95), (0.6, 1.35), (0.45, 1.62), (0.4, 1.72)], 36, color=gown_col)
    K.ring_tube(m.tex, Vector((0, 0, 0.17)), UP, 1.08, 0.05, 48, 5, color=gold)
    K.ring_tube(m.tex, Vector((0, 0, 0.95)), UP, 0.8, 0.035, 40, 4, color=gold)
    for k in range(12):
        a = 2 * math.pi * k / 12
        K.add_ico(m.glow(acc if k % 2 else "FF8AD8"), Matrix.Translation((math.cos(a) * 1.1, math.sin(a) * 1.1, 0.26)), 0, 0.05)
    # bodice, sleeves, head
    lathe(m.tex, [(0.4, 1.7), (0.47, 1.86), (0.44, 2.05), (0.3, 2.2), (0.15, 2.3)], 28, color=lambda z, a: g2 if z < 2.0 else gold)
    hb = body_blob(m, lambda co, n: skin, 2.68, 4001, r=0.47, sx=1.0, sy=0.95, sz=1.0, sub=4, amp=0.0)
    K.merge_into(m.tex, hb)
    tree = K.bvh(hb)
    hb.free()
    # foam bun hair
    for k, d in enumerate(fib_dirs(16, 4002)):
        if d.y < -0.35 and d.z < 0.65:
            continue
        if d.z < -0.2:
            continue
        K.add_ico(m.tex, Matrix.Translation(Vector((0, 0.05, 2.75)) + Vector((d.x * 0.45, d.y * 0.42 + 0.06, d.z * 0.42))), 2, 0.15 + 0.03 * (k % 3), color=mix(pink, hx("#FFFFFF"), 0.3 * (k % 3)))
    # ruff collar fanning behind the head + cape
    shell(m.glass("FFE45C", 0.55), [(0.32, 2.2), (0.6, 2.65), (0.74, 3.05)], math.radians(15), math.radians(165), 0.03, 24)
    K.add_tube(m.tex, arc_pts((0, 0), 0.74, 3.05, math.radians(15), math.radians(165), 14), [0.04] * 14, 5, color=lambda t: gold, point_end=False)
    shell(m.tex, [(0.5, 2.15), (0.72, 1.5), (1.02, 0.7), (1.2, 0.06)], math.radians(28), math.radians(152), 0.05, 24,
          color=lambda z, a: mix(cape, pink, sstep(2.0, 0.2, z) * 0.45))
    K.add_tube(m.tex, arc_pts((0, 0), 1.2, 0.08, math.radians(28), math.radians(152), 16), [0.045] * 16, 5, color=lambda t: gold, point_end=False)
    for s in (-1, 1):
        K.add_ico(m.tex, Matrix.Translation((s * 0.45, 0, 2.08)), 2, 0.17, color=pink)
        hand = Vector((s * 0.88, -0.38, 1.55))
        K.add_tube(m.tex, [Vector((s * 0.5, -0.02, 2.0)), Vector((s * 0.72, -0.15, 1.75)), hand], [0.09, 0.08, 0.07], 8, color=lambda t: gown, point_end=False)
        K.add_ico(m.tex, Matrix.Translation(hand), 1, 0.09, color=skin)
    # spray scepter (right) and cleansing orb (left)
    r0, r1 = Vector((0.9, -0.42, 0.95)), Vector((0.98, -0.46, 2.55))
    K.add_tube(m.tex, [r0, r1], [0.045, 0.045], 8, color=lambda t: gold, point_end=False)
    K.add_box(m.tex, Matrix.Translation(r1 + Vector((0, -0.08, 0.1))) @ Matrix.Diagonal((0.2, 0.36, 0.2, 1)), color=pink)
    K.add_cone(m.tex, K.frame(r1 + Vector((0, -0.28, 0.12)), FWD), 0.05, 0.035, 0.12, 8, color=gold)
    K.crystal(m.glow(acc), r1 + Vector((0, 0, 0.18)), UP, 0.45, 0.09, seg=6)
    K.add_cone(m.glass("FFF6A8", 0.3), K.frame(r1 + Vector((0, -0.4, 0.12)), Vector((0, -1, 0.1))), 0.04, 0.3 + 0.12 * tier, 0.7 + 0.3 * tier, 14, cap=False)
    oc = Vector((-0.92, -0.42, 1.68))
    K.add_uvs(m.glass("FFFBD0", 0.4), Matrix.Translation(oc), 16, 10, 0.2)
    K.add_ico(m.glow(acc), Matrix.Translation(oc), 1, 0.1)
    K.ring_tube(m.tex, oc, Vector((0.3, 0.2, 1)), 0.21, 0.025, 20, 4, color=gold)
    # tiara on small / medium (the boss wears the big crown from the tier kit)
    if tier < 2:
        crown(m, Vector((0, 0.02, 3.08)), 0.22, 0.26, spikes=6)
    # combined pattern: earlier attacks orbit her
    n = (3, 5, 8)[tier]
    for k, p in enumerate(orbit_points(Vector((0, 0, 1.55)), Vector((0.08, 0.12, 1)), 1.5, n, 0.5)):
        _icon(m, k % 8, p + UP * 0.2 * (k % 2))
    if tier == 2:
        # halo of light behind the crown, crystal throne shards around her
        K.ring_tube(m.glow(acc), Vector((0, 0.42, 3.0)), Vector((0, 1, 0)), 0.75, 0.04, 48, 5)
        for k in range(12):
            a = 2 * math.pi * k / 12
            M = K.frame(Vector((0, 0.43, 3.0)), Vector((0, 1, 0)), twist=a)
            K.add_box(m.glow("FFF6A8"), M @ Matrix.Translation((0.95, 0, 0)) @ Matrix.Diagonal((0.28, 0.05, 0.02, 1)))
        for k in range(10):
            a = 2 * math.pi * k / 10 + 0.3
            if math.sin(a) < -0.7:
                continue
            p = Vector((math.cos(a) * 1.75, math.sin(a) * 1.75, 0.0))
            K.crystal(m.glass(("FFF27A", "FFB3F0", "C2F4FF")[k % 3], 0.6), p, Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)), 0.7 + 0.3 * (k % 2), 0.13, seg=6)
    face(m, tree, tier, 2.72, 0.2, 0.16, hx("#6A1B9A"), acc, 2.47, 0.2)
    tier_extras_w2(m, tier, 3.1, 0.92, acc, head=(0, 0.02), pod_z=1.15, pod_x=0.95, crown_r=0.36, spike_y=0.95, spike_z=(1.0, 2.0))
    return m


ZONES_B = [z31, z32, z33, z34, z35, z36, z37, z38, z39, z40]
