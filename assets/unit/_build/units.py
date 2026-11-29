# units.py - the 60 disinfectant enemies: 20 zones x small / medium / boss.
# Every zone has its own character. Tiers escalate on the same character:
#   small  = the base cleaner with an angry face
#   medium = + armour belt with hazard stripes, side gear, more glow
#   boss   = + crown / horns, glowing eyes, fangs, aura ring, orbiting hazard orbs
# Sizes (studs, largest side) match the collision radius in GameConfig.units:
# small 4, medium 6, boss 10. Face = -Y = Roblox LookVector. Pivot at the centre.
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/unit/_build --module units --out <dir> --tex 1024 --budget 14000

import math
import os
import random
import sys

import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "spore", "_build"))
import moldkit as K  # noqa: E402
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from designs_rest import fib_dirs, puffs, hairs, orbit_points, drip, crown, snowflake  # noqa: E402
from spores_a import float_spores, roundcube  # noqa: E402

UP = Vector((0, 0, 1))
FWD = Vector((0, -1, 0))
SIZES = (4.0, 6.0, 10.0)
TIERS = ("small", "medium", "boss")


# ---------------------------------------------------------------- helpers ---
def lathe(bm, profile, seg=24, color=None, smooth=True, center=Vector((0, 0, 0)), sx=1.0, sy=1.0):
    """Surface of revolution around Z. profile = [(radius, z), ...] bottom to top.
    color: fn(z, angle) -> sRGB, or a tuple."""
    lay = K.col_layer(bm)
    rings = []
    for r, z in profile:
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            v = bm.verts.new(center + Vector((math.cos(a) * r * sx, math.sin(a) * r * sy, z)))
            if color is not None:
                c = color(z, a) if callable(color) else color
                v[lay] = (*K.lin(c), 1.0)
            ring.append(v)
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(seg):
            j = (k + 1) % seg
            f = bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
            f.smooth = smooth
    for ring, z, flip in ((rings[0], profile[0][1], True), (rings[-1], profile[-1][1], False)):
        c = bm.verts.new(center + Vector((0, 0, z)))
        if color is not None:
            cc = color(z, 0) if callable(color) else color
            c[lay] = (*K.lin(cc), 1.0)
        for k in range(seg):
            j = (k + 1) % seg
            f = bm.faces.new((ring[j], ring[k], c) if flip else (ring[k], ring[j], c))
            f.smooth = smooth
    bm.normal_update()


def angry_face(m, tree, tier, z, sep, r, iris=hx("#C62828"), brow=hx("#1A1A1A"), mz=None, mw=None, glow_eye=None):
    glow = glow_eye if tier == 2 else None
    ey = K.eyes(m, tree, sep=sep, z=z, r=r, iris=iris, glow=glow, look=(0, -0.1))
    if glow:
        for c, nrm, rr in ey:
            K.add_ico(m.glow("FFFFFF"), Matrix.Translation(c + nrm * rr * 0.75), 1, rr * 0.35)
    K.brows(m, ey, brow, angle=0.5, w=1.15, h=0.22, lift=0.95, tree=tree)
    K.mouth(m, tree, z=mz if mz is not None else z - r * 2.0, w=mw if mw is not None else sep * 0.9, curve=-0.08, thick=r * 0.18,
            fangs=(0, 2, 4)[tier], fang_len=r * 0.6, grin=tier == 2)
    return ey


def hazard_belt(m, z, r, seg=32, h=0.18, c1=hx("#FFD200"), c2=hx("#1A1A1A"), sx=1.0, sy=1.0):
    lathe(m.tex, [(r, z - h / 2), (r * 1.04, z - h / 2 + 0.02), (r * 1.04, z + h / 2 - 0.02), (r, z + h / 2)], seg,
          color=lambda zz, a: c1 if int((a / (2 * math.pi)) * 16 + zz * 0) % 2 == 0 else c2, smooth=False, sx=sx, sy=sy)


def _ext(m):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for bm in m.all_bms():
        for v in bm.verts:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    return max(hi - lo)


def tier_extras(m, tier, top, rad, accent, metal=hx("#5A6170"), crown_r=None):
    """Generic escalation on top of the zone design. top = head top z, rad = body radius.
    The extras add size on top of the body (the body keeps the tier size)."""
    e0 = _ext(m)
    _tier_extras(m, tier, top, rad, accent, metal, crown_r)
    m.size *= _ext(m) / e0


def _tier_extras(m, tier, top, rad, accent, metal, crown_r):
    if tier >= 1:
        # side cannisters / shoulder pods with glowing caps
        for s in (-1, 1):
            c = Vector((s * rad * 1.08, 0.15, top * 0.55))
            K.add_cone(m.tex, K.frame(c - UP * 0.25, UP), rad * 0.22, rad * 0.22, 0.5, 14, color=lambda t: mix(metal, shade(metal, 1.4), t))
            K.add_ico(m.glow(accent), Matrix.Translation(c + UP * 0.3), 1, rad * 0.16)
            K.ring_tube(m.tex, c, UP, rad * 0.23, 0.03, 16, 4, color=hx("#FFD200"))
        # antenna pair
        for s in (-1, 1):
            b = Vector((s * rad * 0.35, 0.1, top - 0.05))
            t = b + Vector((s * 0.2, 0.05, 0.55))
            K.add_tube(m.tex, [b, t], [0.04, 0.025], 5, color=lambda tt: metal, point_end=False)
            K.add_ico(m.glow(accent), Matrix.Translation(t), 1, 0.07)
    if tier == 2:
        cr = crown_r or rad * 0.45
        crown(m, Vector((0, 0.05, top + 0.05)), cr, cr * 1.3, spikes=8)
        # aura ring under the boss + orbiting hazard orbs
        K.ring_tube(m.glow(accent), Vector((0, 0, 0.05)), UP, rad * 1.45, 0.05, 64, 5)
        K.flat_ring(m.glass(accent, 0.35), Vector((0, 0, 0.03)), UP, rad * 1.1, rad * 1.45, 64, 0.02)
        for k, p in enumerate(orbit_points(Vector((0, 0, top * 0.55)), Vector((0.1, 0.15, 1)), rad * 1.55, 5, 0.3)):
            K.add_ico(m.tex, Matrix.Translation(p), 2, rad * 0.12, color=hx("#FFD200"))
            K.add_ico(m.glow(accent), Matrix.Translation(p + FWD * rad * 0.1), 1, rad * 0.06)
        # big boss spikes on the back
        for k in range(5):
            a = math.pi * (0.2 + 0.6 * k / 4)
            base = Vector((math.cos(a) * rad * 0.6, rad * 0.75, top * (0.35 + 0.4 * math.sin(a))))
            K.add_cone(m.tex, K.frame(base, Vector((math.cos(a) * 0.6, 1, 0.5))), rad * 0.12, 0.0, rad * 0.55, 6, color=lambda t: mix(metal, accent_rgb(accent), t), smooth=False)


def accent_rgb(h):
    return hx("#" + h)


def bubbles(m, n, center, radius, seed, hexc="E6F7FF", alpha=0.35, rmin=0.06, rmax=0.16):
    rnd = random.Random(seed)
    for d in fib_dirs(n, seed, 0.25):
        p = Vector(center) + d * radius * (0.9 + 0.25 * rnd.random())
        r = rmin + (rmax - rmin) * rnd.random()
        K.add_uvs(m.glass(hexc, alpha), Matrix.Translation(p), 12, 6, r)
        K.add_ico(m.glow("FFFFFF"), Matrix.Translation(p + Vector((-r * 0.4, -r * 0.6, r * 0.4))), 0, r * 0.2)


def arms(m, rad, z, col, hand_col=None, reach=0.5, r=0.09):
    hand_col = hand_col or col
    for s in (-1, 1):
        a0 = Vector((s * rad * 0.95, 0, z))
        pts = [a0, a0 + Vector((s * 0.35, -0.15, -0.1)), a0 + Vector((s * 0.5, -reach, 0.1))]
        K.add_tube(m.tex, pts, [r, r * 0.9, r * 0.85], 7, color=lambda t: col, point_end=False)
        K.add_ico(m.tex, Matrix.Translation(pts[-1] + Vector((0, -0.06, 0))), 1, r * 1.5, color=hand_col)


def legs(m, xs, col, z0=0.0, h=0.35, r=0.12, foot=hx("#1A1A1A")):
    for x in xs:
        K.add_tube(m.tex, [Vector((x, 0, z0 + h)), Vector((x, 0, z0 + 0.08))], [r, r * 0.9], 7, color=lambda t: col, point_end=False)
        K.add_ico(m.tex, Matrix.Translation((x, -0.06, z0 + 0.06)) @ Matrix.Diagonal((1.2, 1.6, 0.6, 1)), 1, r * 1.5, color=foot)


def unit(zone, tier, seed):
    m = K.Mold(f"unit_{zone:02d}_{TIERS[tier]}", seed + tier)
    m.size = SIZES[tier]
    m.budget = (9000, 11000, 14000)[tier]
    m.tex_size = (512, 1024, 1024)[tier]
    return m


# ============================================================ 01 DISH SOAP ===
def z01(tier):
    m = unit(1, tier, 10100)
    m.detail = {"scale": 10.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.06}
    g1, g2, cap = hx("#2ECC71"), hx("#A8F0C0"), hx("#F2F2F2")
    prof = [(0.75, 0.3), (0.82, 0.5), (0.85, 1.2), (0.8, 1.7), (0.55, 2.0), (0.3, 2.15), (0.28, 2.3)]
    lathe(m.tex, prof, 28, color=lambda z, a: mix(g1, g2, sstep(0.4, 1.9, z) * 0.5 + 0.3 * sstep(0.3, 0.9, math.cos(a + 1.2))), sx=1.0, sy=0.62)
    lathe(m.tex, [(0.32, 2.28), (0.34, 2.45), (0.2, 2.6), (0.12, 2.75)], 20, color=cap)
    K.add_box(m.tex, Matrix.Translation((0, -0.5, 1.05)) @ Matrix.Diagonal((1.15, 0.05, 0.7, 1)), color=hx("#FFFFFF"))
    K.add_box(m.tex, Matrix.Translation((0, -0.53, 1.05)) @ Matrix.Diagonal((0.9, 0.02, 0.18, 1)), color=hx("#E53935"))
    tree = K.bvh(m.tex)
    legs(m, (-0.4, 0.4), g1, h=0.32)
    arms(m, 0.8, 1.3, g1, hx("#FFD54A"))
    bubbles(m, (8, 14, 24)[tier], (0, 0, 1.4), 1.4, 101)
    # soap bars it slides around
    for k in range(tier + 1):
        a = 2.4 + k * 1.2
        p = Vector((math.cos(a) * 1.4, math.sin(a) * 0.8, 0.25))
        K.add_box(m.tex, Matrix.Translation(p) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.6, 0.35, 0.22, 1)), color=hx("#FF8FC8"))
    angry_face(m, tree, tier, 1.55, 0.3, 0.22, iris=hx("#1B5E20"), mz=0.72, mw=0.25, glow_eye="7CFF6B")
    tier_extras(m, tier, 2.75, 0.85, "7CFF6B")
    return m


# ========================================================= 02 VINEGAR SPRAY ===
def z02(tier):
    m = unit(2, tier, 10200)
    m.detail = {"scale": 8.0, "strength": 0.1}
    liq, liq2, trig, white = hx("#E0A030"), hx("#FFD27A"), hx("#E53935"), hx("#F5F5F5")
    lathe(m.glass("FFF3D6", 0.45), [(0.7, 0.25), (0.78, 0.4), (0.78, 1.5), (0.6, 1.8), (0.32, 2.0)], 28)
    lathe(m.tex, [(0.68, 0.27), (0.74, 0.4), (0.74, 1.2), (0.5, 1.25)], 24, color=lambda z, a: mix(liq, liq2, sstep(0.3, 1.2, z)))
    # trigger head
    K.add_box(m.tex, Matrix.Translation((0, -0.1, 2.25)) @ Matrix.Diagonal((0.55, 0.9, 0.45, 1)), color=trig)
    K.add_cone(m.tex, K.frame(Vector((0, -0.55, 2.3)), FWD), 0.1, 0.07, 0.3, 10, color=white)
    K.add_tube(m.tex, [Vector((0, -0.35, 2.0)), Vector((0, -0.5, 1.75)), Vector((0, -0.42, 1.55))], [0.08, 0.08, 0.07], 8, color=lambda t: trig, point_end=False)
    lathe(m.tex, [(0.34, 1.95), (0.36, 2.05)], 16, color=white)
    tree = K.bvh(m.tex)
    # spray cone mist from the nozzle
    K.add_cone(m.glass("FFF6E0", 0.25), K.frame(Vector((0, -0.85, 2.3)), Vector((0, -1, 0.05))), 0.05, 0.6 + 0.2 * tier, 1.1 + 0.3 * tier, 16, cap=False)
    for k in range(6 + tier * 4):
        K.add_ico(m.glass("FFE6B0", 0.5), Matrix.Translation((math.sin(k * 2.1) * 0.35, -1.2 - (k % 4) * 0.2, 2.3 + math.cos(k * 1.7) * 0.3)), 0, 0.05)
    legs(m, (-0.35, 0.35), white, h=0.28)
    arms(m, 0.75, 1.2, trig)
    angry_face(m, tree, tier, 1.25, 0.28, 0.2, iris=hx("#8D5A00"), mz=0.6, mw=0.22, glow_eye="FFB300")
    tier_extras(m, tier, 2.5, 0.8, "FFB300")
    return m


# ================================================================ 03 BLEACH ===
def z03(tier):
    m = unit(3, tier, 10300)
    m.detail = {"scale": 10.0, "strength": 0.12, "speck": "#BFE6FF", "speck_scale": 40.0, "speck_amt": 0.05}
    w1, w2, blue, blue2 = hx("#F5F7FA"), hx("#D6DEE8"), hx("#1E63D6"), hx("#5AA2FF")
    jug = K.blob(r=1.0, sx=0.9, sy=0.7, sz=1.05, sub=4, amp=0.01, seed=301)
    roundcube(jug, 5.0, 0.9)
    for v in jug.verts:
        v.co += Vector((0, 0, 1.1))
    K.paint(jug, lambda co, n: mix(w1, w2, sstep(0.3, -0.6, n.z)))
    K.merge_into(m.tex, jug)
    jug.free()
    # handle loop + cap
    K.add_tube(m.tex, [Vector((0.45, 0.2, 1.95)), Vector((0.75, 0.25, 2.25)), Vector((0.95, 0.25, 1.9)), Vector((0.85, 0.2, 1.4))], [0.12] * 4, 10, color=lambda t: w1, point_end=False)
    lathe(m.tex, [(0.3, 2.05), (0.33, 2.15), (0.33, 2.4), (0.3, 2.45)], 20, color=blue)
    # label with a wave
    K.add_box(m.tex, Matrix.Translation((0, -0.72, 1.0)) @ Matrix.Diagonal((1.1, 0.04, 0.75, 1)), color=blue)
    K.add_tube(m.tex, [Vector((-0.5 + 0.1 * i, -0.75, 1.0 + 0.08 * math.sin(i * 1.5))) for i in range(11)], [0.04] * 11, 5, color=lambda t: blue2, point_end=False)
    tree = K.bvh(m.tex)
    # splash arcs it lobs
    for k in range(1 + tier):
        a = 0.6 + k * 1.4
        arc = [Vector((math.cos(a) * (0.4 + t * 1.2), math.sin(a) * (0.4 + t * 1.2) + 0.2, 2.45 + math.sin(t * math.pi) * 0.9 - t * 1.2)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        K.add_tube(m.glass("CFF0FF", 0.5), arc, [0.12, 0.11, 0.1, 0.08, 0.05], 8)
        K.add_ico(m.glass("CFF0FF", 0.5), Matrix.Translation(arc[-1]), 1, 0.12)
    legs(m, (-0.45, 0.45), w2, h=0.25)
    arms(m, 0.9, 1.3, w1, blue)
    angry_face(m, tree, tier, 1.75, 0.3, 0.2, iris=blue, mz=1.38, mw=0.25, glow_eye="5AA2FF")
    tier_extras(m, tier, 2.45, 0.9, "5AA2FF")
    return m


# =================================================== 04 HOT-WASH DETERGENT ===
def z04(tier):
    m = unit(4, tier, 10400)
    m.detail = {"scale": 6.0, "strength": 0.1, "speck": "#FFFFFF", "speck_scale": 40.0, "speck_amt": 0.08}
    c1, c2, c3 = hx("#2979FF"), hx("#FF6D00"), hx("#E8F0FF")
    pod = K.blob(r=1.0, sx=1.0, sy=0.85, sz=0.8, sub=4, amp=0.02, seed=401, seat=-0.6)
    for v in pod.verts:
        v.co += Vector((0, 0, 1.0))
    K.paint(pod, lambda co, n: c1 if math.sin(math.atan2(co.y, co.x) * 2 + co.z * 3) > 0.3 else (c2 if math.sin(math.atan2(co.y, co.x) * 2 + co.z * 3) < -0.3 else c3))
    K.merge_into(m.tex, pod)
    tree = K.bvh(pod)
    pod.free()
    K.add_uvs(m.glass("DCEBFF", 0.35), Matrix.Translation((0, 0, 1.0)) @ Matrix.Diagonal((1.0, 0.85, 0.8, 1)), 24, 14, 1.08)
    # steam vents on top pulsing
    for k in range(3 + tier):
        a = 2 * math.pi * k / (3 + tier) + 0.4
        b = Vector((math.cos(a) * 0.45, math.sin(a) * 0.35 + 0.1, 1.7))
        K.add_cone(m.tex, K.frame(b, UP), 0.12, 0.09, 0.2, 10, color=hx("#9AA3AE"))
        pts = [b + UP * 0.2 + Vector((0.08 * math.sin(i * 1.5 + k), 0, i * 0.3)) for i in range(6)]
        K.add_tube(m.glass("FFFFFF", 0.3), pts, [0.08 + i * 0.05 for i in range(6)], 8)
    K.add_ico(m.glow("FF8A3D"), Matrix.Translation((0, 0.2, 1.05)), 2, 0.35)
    legs(m, (-0.4, 0.4), c1, h=0.3)
    arms(m, 0.95, 1.05, c3, c2)
    angry_face(m, tree, tier, 1.15, 0.32, 0.22, iris=hx("#0D47A1"), mz=0.68, mw=0.3, glow_eye="FF8A3D")
    tier_extras(m, tier, 1.85, 1.0, "FF8A3D")
    return m


# ========================================================== 05 BORAX POWDER ===
def z05(tier):
    m = unit(5, tier, 10500)
    m.detail = {"scale": 14.0, "strength": 0.25, "speck": "#FFFFFF", "speck_scale": 50.0, "speck_amt": 0.15}
    box1, box2, label, top = hx("#1E88E5"), hx("#0D5CB5"), hx("#FFFFFF"), hx("#FFC107")
    K.add_box(m.tex, Matrix.Translation((0, 0, 1.15)) @ Matrix.Diagonal((1.3, 0.85, 1.7, 1)), color=box1)
    # bevel look: darker edges
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * 0.66, 0, 1.15)) @ Matrix.Diagonal((0.04, 0.88, 1.72, 1)), color=box2)
    # open flap top spewing powder
    K.add_box(m.tex, Matrix.Translation((0, 0.2, 2.15)) @ Matrix.Rotation(-0.6, 4, "X") @ Matrix.Diagonal((1.3, 0.5, 0.04, 1)), color=top)
    K.add_box(m.tex, Matrix.Translation((0, -0.6, 2.05)) @ Matrix.Rotation(0.7, 4, "X") @ Matrix.Diagonal((1.3, 0.4, 0.04, 1)), color=top)
    K.add_box(m.tex, Matrix.Translation((0, -0.44, 1.35)) @ Matrix.Diagonal((1.0, 0.02, 0.5, 1)), color=label)
    K.star_shape(m.tex, Vector((0, -0.46, 1.35)), FWD, 0.2, 6)
    tree = K.bvh(m.tex)
    # powder clouds
    for k in range(8 + tier * 6):
        d = fib_dirs(8 + tier * 6, 501, 0.3)[k]
        if d.z < -0.2:
            continue
        p = Vector((d.x * 1.0, d.y * 0.7, 2.2 + d.z * 0.7 + 0.4))
        K.add_ico(m.glass("FFFFFF", 0.55), Matrix.Translation(p), 2, 0.2 + 0.12 * (k % 3))
    puffs(m, m.tex, 30, 502, lambda p, n: n.z > 0.8 and p.z > 2.0, 0.05, 0.12, lambda p, k: hx("#FFFFFF"))
    legs(m, (-0.4, 0.4), box2, h=0.3)
    arms(m, 0.65, 1.3, box1, label)
    angry_face(m, tree, tier, 1.8, 0.3, 0.22, iris=hx("#0D47A1"), mz=0.85, mw=0.3, glow_eye="8FD8FF")
    tier_extras(m, tier, 2.3, 0.8, "8FD8FF")
    return m


# ===================================================== 06 HYDROGEN PEROXIDE ===
def z06(tier):
    m = unit(6, tier, 10600)
    m.detail = {"scale": 10.0, "strength": 0.15}
    br1, br2, cap, label = hx("#5D3A1A"), hx("#8A5A2B"), hx("#F5F5F5"), hx("#FFFFFF")
    lathe(m.tex, [(0.7, 0.3), (0.78, 0.45), (0.78, 1.5), (0.5, 1.85), (0.3, 2.0), (0.3, 2.15)], 28, color=lambda z, a: mix(br1, br2, 0.3 + 0.5 * sstep(0.2, 0.9, math.cos(a + 1.0))))
    lathe(m.tex, [(0.33, 2.1), (0.35, 2.45), (0.3, 2.5)], 20, color=cap)
    K.add_box(m.tex, Matrix.Translation((0, -0.76, 1.0)) @ Matrix.Diagonal((1.0, 0.04, 0.8, 1)), color=label)
    K.add_box(m.tex, Matrix.Translation((0, -0.79, 1.15)) @ Matrix.Diagonal((0.7, 0.02, 0.14, 1)), color=hx("#1565C0"))
    tree = K.bvh(m.tex)
    # fizzing bubble rings rising from the cap
    for k in range(1 + tier):
        K.ring_tube(m.glass("E6F7FF", 0.5), Vector((0, 0, 2.8 + k * 0.5)), UP, 0.4 + k * 0.25, 0.06, 32, 6)
    bubbles(m, (10, 18, 28)[tier], (0, 0, 2.3), 0.9, 601, rmin=0.05, rmax=0.13)
    legs(m, (-0.4, 0.4), br1, h=0.3)
    arms(m, 0.78, 1.2, br2, cap)
    angry_face(m, tree, tier, 1.6, 0.28, 0.2, iris=hx("#3E2723"), mz=0.6, mw=0.22, glow_eye="9FE8FF")
    tier_extras(m, tier, 2.5, 0.8, "9FE8FF")
    return m


# ======================================================= 07 PRESSURE WASHER ===
def z07(tier):
    m = unit(7, tier, 10700)
    m.detail = {"scale": 12.0, "strength": 0.2, "speck": "#222222", "speck_scale": 45.0, "speck_amt": 0.1}
    y1, y2, blk, metal = hx("#FFC400"), hx("#E0A000"), hx("#222222"), hx("#9AA3AE")
    body = K.blob(r=1.0, sx=1.2, sy=0.8, sz=0.75, sub=4, amp=0.01, seed=701)
    roundcube(body, 5.0, 0.9)
    for v in body.verts:
        v.co += Vector((0, 0, 1.05))
    K.paint(body, lambda co, n: mix(y1, y2, sstep(0.2, -0.5, n.z)))
    K.merge_into(m.tex, body)
    body.free()
    tree = K.bvh(m.tex)
    # wheels, motor grill, hose reel
    for s in (-1, 1):
        K.add_cone(m.tex, K.frame(Vector((s * 1.15, 0.2, 0.35)), Vector((s, 0, 0))), 0.35, 0.35, 0.2, 20, color=blk)
        K.add_cone(m.tex, K.frame(Vector((s * 1.36, 0.2, 0.35)), Vector((s, 0, 0))), 0.15, 0.15, 0.03, 12, color=metal)
    for k in range(5):
        K.add_box(m.tex, Matrix.Translation((-0.5 + k * 0.25, 0.62, 1.15)) @ Matrix.Diagonal((0.08, 0.04, 0.6, 1)), color=blk)
    K.ring_tube(m.tex, Vector((0, 0.75, 1.1)), Vector((0, 1, 0)), 0.45, 0.1, 24, 6, color=blk)
    # lance/wand + water beam
    wand0 = Vector((0.9, -0.3, 1.2))
    wand1 = Vector((1.3, -1.3, 1.25))
    K.add_tube(m.tex, [Vector((0.6, 0.0, 1.6)), Vector((0.95, -0.2, 1.4)), wand0], [0.06, 0.06, 0.06], 8, color=lambda t: blk, point_end=False)
    K.add_tube(m.tex, [wand0, wand1], [0.05, 0.05], 8, color=lambda t: metal, point_end=False)
    K.add_tube(m.glass("8FE6FF", 0.55), [wand1, wand1 + Vector((0.1, -1.0 - tier * 0.5, -0.05))], [0.06, 0.12 + tier * 0.05], 10, point_end=False)
    K.add_tube(m.glow("CFF6FF"), [wand1, wand1 + Vector((0.1, -1.0 - tier * 0.5, -0.05))], [0.025, 0.04], 6, point_end=False)
    # hose to a tank on the back
    lathe(m.tex, [(0.3, 1.8), (0.32, 1.9), (0.32, 2.3), (0.15, 2.45)], 16, color=metal, center=Vector((0, 0.3, 0)))
    angry_face(m, tree, tier, 1.25, 0.38, 0.24, iris=hx("#0D47A1"), mz=0.75, mw=0.35, glow_eye="4DE6FF")
    tier_extras(m, tier, 2.45, 1.15, "4DE6FF")
    return m


# ======================================================= 08 FUNGICIDE SPRAY ===
def z08(tier):
    m = unit(8, tier, 10800)
    m.detail = {"scale": 10.0, "strength": 0.15}
    t1, t2, blk, skull = hx("#7CB342"), hx("#4E7A22"), hx("#263238"), hx("#FFFFFF")
    lathe(m.tex, [(0.0, 0.3), (0.7, 0.32), (0.85, 0.6), (0.88, 1.4), (0.75, 1.85), (0.35, 2.05), (0.0, 2.08)], 28, color=lambda z, a: mix(t1, t2, sstep(0.3, 0.9, math.cos(a + 1.5)) * 0.5))
    lathe(m.tex, [(0.28, 2.0), (0.3, 2.2)], 16, color=blk)
    # pump handle
    K.add_tube(m.tex, [Vector((0, 0, 2.2)), Vector((0, 0, 2.7))], [0.06, 0.06], 8, color=lambda t: blk, point_end=False)
    K.add_box(m.tex, Matrix.Translation((0, 0, 2.75)) @ Matrix.Diagonal((0.7, 0.12, 0.12, 1)), color=blk)
    # skull & crossbones label
    K.add_ico(m.tex, Matrix.Translation((0, -0.85, 1.2)), 1, 0.2, color=skull)
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((0, -0.86, 0.95)) @ Matrix.Rotation(s * 0.6, 4, "Y") @ Matrix.Diagonal((0.55, 0.05, 0.08, 1)), color=skull)
    tree = K.bvh(m.tex)
    # rotating sprinkler wand: a T on a hose with arcs of spray
    hub = Vector((0, 0, 3.1))
    K.add_tube(m.tex, [Vector((0.4, 0.3, 1.8)), Vector((0.3, 0.3, 2.6)), hub], [0.05] * 3, 6, color=lambda t: blk, point_end=False)
    for k in range(2 + tier):
        a = 2 * math.pi * k / (2 + tier)
        tip = hub + Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, 0))
        K.add_tube(m.tex, [hub, tip], [0.05, 0.05], 6, color=lambda t: hx("#9AA3AE"), point_end=False)
        arc = [tip + Vector((math.cos(a) * t * 1.0 - math.sin(a) * t * 0.4, math.sin(a) * t * 1.0 + math.cos(a) * t * 0.4, -t * t * 0.8)) for t in (0, 0.33, 0.66, 1.0)]
        K.add_tube(m.glass("B8FF6A", 0.45), arc, [0.04, 0.07, 0.09, 0.05], 8)
    legs(m, (-0.4, 0.4), t2, h=0.3)
    arms(m, 0.85, 1.2, t1, blk)
    angry_face(m, tree, tier, 1.65, 0.32, 0.21, iris=hx("#33691E"), mz=0.6, mw=0.28, glow_eye="B8FF3A")
    tier_extras(m, tier, 2.8, 0.9, "B8FF3A")
    return m


# ======================================================== 09 COPPER SULFATE ===
def z09(tier):
    m = unit(9, tier, 10900)
    m.detail = {"scale": 8.0, "strength": 0.2, "speck": "#E0FFFF", "speck_scale": 40.0, "speck_amt": 0.1}
    c1, c2, c3 = hx("#0D47A1"), hx("#1E88E5"), hx("#4DD0E1")
    body = K.blob(r=1.0, sz=1.0, sub=2, amp=0.15, freq=1.5, seed=901)
    for v in body.verts:
        v.co += Vector((0, 0, 1.1))
    for f in body.faces:
        f.smooth = False
    K.paint(body, lambda co, n: mix(c1, c2, sstep(-0.4, 0.6, fbm(co * 2, 2, 2) + n.z * 0.3)))
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    rnd = random.Random(902)
    # crystal growth all over (glass + glow cores)
    for k, d in enumerate(fib_dirs(14 + tier * 8, 903, 0.15)):
        if d.y < -0.55 and abs(d.z) < 0.5:
            continue
        loc, nrm = K.hit_dir(tree, d, center=Vector((0, 0, 1.1)))
        L = 0.4 + rnd.random() * 0.6
        K.crystal(m.glass(("4DD0E1", "2979FF", "80DEEA")[k % 3], 0.6), loc - nrm * 0.1, nrm + UP * 0.3, L, 0.12, seg=6)
        if k % 3 == 0:
            K.crystal(m.glow("8CF2FF"), loc - nrm * 0.1, nrm + UP * 0.3, L * 0.8, 0.05, seg=6)
    # falling crystals + ripple rings on the floor
    for k in range(1 + tier):
        p = Vector((math.cos(k * 2.4) * 1.3, math.sin(k * 2.4) * 1.0, 2.6 + k * 0.3))
        K.crystal(m.glass("4DD0E1", 0.65), p, -UP, 0.5, 0.12, seg=6)
        K.ring_tube(m.glass("8CF2FF", 0.5), Vector((p.x, p.y, 0.05)), UP, 0.4 + 0.2 * k, 0.03, 32, 5)
        K.ring_tube(m.glass("8CF2FF", 0.35), Vector((p.x, p.y, 0.05)), UP, 0.7 + 0.2 * k, 0.025, 32, 5)
    legs(m, (-0.4, 0.4), c1, h=0.35, foot=c2)
    arms(m, 0.95, 1.1, c2, c3)
    angry_face(m, tree, tier, 1.3, 0.32, 0.22, iris=hx("#006064"), mz=0.75, mw=0.3, glow_eye="8CF2FF")
    tier_extras(m, tier, 2.1, 1.0, "8CF2FF")
    return m


# ======================================================== 10 AMMONIA CLEANER ===
def z10(tier):
    m = unit(10, tier, 11000)
    m.detail = {"scale": 12.0, "strength": 0.2, "speck": "#222222", "speck_scale": 45.0, "speck_amt": 0.1}
    o1, o2, blk, metal = hx("#FF6F00"), hx("#E65100"), hx("#212121"), hx("#B0BEC5")
    body = K.blob(r=1.0, sx=0.95, sy=1.3, sz=0.7, sub=4, amp=0.01, seed=1001)
    roundcube(body, 5.0, 0.9)
    for v in body.verts:
        v.co += Vector((0, 0, 1.0))
    K.paint(body, lambda co, n: mix(o1, o2, sstep(0.2, -0.6, n.z)))
    K.merge_into(m.tex, body)
    body.free()
    # cab with windshield (eyes go here), beacon light, brushes
    K.add_box(m.tex, Matrix.Translation((0, -0.6, 1.9)) @ Matrix.Diagonal((1.5, 0.9, 0.6, 1)), color=o1)
    K.add_box(m.glass("A8E6FF", 0.5), Matrix.Translation((0, -1.06, 1.95)) @ Matrix.Diagonal((1.3, 0.04, 0.45, 1)))
    lathe(m.tex, [(0.15, 2.2), (0.15, 2.3)], 12, color=blk, center=Vector((0, -0.6, 0)))
    K.add_uvs(m.glow("FFB300"), Matrix.Translation((0, -0.6, 2.42)) @ Matrix.Diagonal((1, 1, 1.2, 1)), 12, 8, 0.15)
    for s in (-1, 1):
        c = Vector((s * 0.85, -1.15, 0.35))
        K.add_cone(m.tex, K.frame(c, UP), 0.45, 0.45, 0.1, 20, color=blk)
        for k in range(16):
            a = 2 * math.pi * k / 16
            K.add_cone(m.tex, K.frame(c + Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, 0.05)), Vector((math.cos(a), math.sin(a), -0.6))), 0.03, 0.0, 0.3, 4, color=hx("#FFD54F"))
        for t in (-0.8, 0.8):
            K.add_cone(m.tex, K.frame(Vector((s * 1.0, t, 0.3)), Vector((s, 0, 0))), 0.3, 0.3, 0.18, 16, color=blk)
    # hazard stripes on the back
    for k in range(6):
        K.add_box(m.tex, Matrix.Translation((-0.75 + k * 0.3, 1.3, 0.9)) @ Matrix.Rotation(0.6, 4, "Y") @ Matrix.Diagonal((0.12, 0.03, 0.6, 1)), color=blk)
    # ammonia fume cloud from the exhaust
    for i in range(4 + tier * 2):
        K.add_ico(m.glass("E8FFF0", 0.35), Matrix.Translation((0.55 + 0.1 * i, 1.0 + 0.15 * i, 2.0 + i * 0.25)), 2, 0.18 + i * 0.05)
    lathe(m.tex, [(0.1, 1.6), (0.12, 2.0)], 10, color=metal, center=Vector((0.55, 0.95, 0)))
    tree = K.bvh(m.tex)
    angry_face(m, tree, tier, 1.95, 0.35, 0.2, iris=hx("#BF360C"), mz=1.15, mw=0.4, glow_eye="FFB300")
    tier_extras(m, tier, 2.5, 1.0, "FFB300")
    return m


# ======================================================= 11 SANITIZER FOAM ===
def z11(tier):
    m = unit(11, tier, 11100)
    m.detail = {"scale": 8.0, "strength": 0.12}
    b1, b2, pump = hx("#80DEEA"), hx("#26C6DA"), hx("#F5F5F5")
    lathe(m.glass("CFFAFF", 0.45), [(0.7, 0.3), (0.75, 0.45), (0.75, 1.6), (0.5, 1.85), (0.25, 1.95)], 28)
    lathe(m.tex, [(0.68, 0.32), (0.72, 0.45), (0.72, 1.3), (0.45, 1.35)], 24, color=lambda z, a: mix(b2, b1, sstep(0.3, 1.3, z)))
    lathe(m.tex, [(0.28, 1.9), (0.3, 2.1), (0.12, 2.15), (0.1, 2.4)], 16, color=pump)
    K.add_box(m.tex, Matrix.Translation((0, -0.2, 2.45)) @ Matrix.Diagonal((0.3, 0.65, 0.15, 1)), color=pump)
    tree = K.bvh(m.tex)
    # foam blob head + splitting foam blobs around
    for k, d in enumerate(fib_dirs(14, 1102)):
        if d.z < 0:
            continue
        K.add_ico(m.tex, Matrix.Translation(Vector((d.x * 0.35, -0.55 + d.y * 0.2, 2.45 + d.z * 0.25))), 2, 0.16 + 0.06 * (k % 3), color=hx("#FFFFFF"))
    for k in range(3 + tier * 3):
        a = 2 * math.pi * k / (3 + tier * 3)
        p = Vector((math.cos(a) * 1.4, math.sin(a) * 1.1, 0.3 + (k % 2) * 0.5))
        for j in range(4):
            K.add_ico(m.tex, Matrix.Translation(p + Vector((math.cos(j * 1.6) * 0.15, math.sin(j * 1.6) * 0.15, (j % 2) * 0.12))), 2, 0.18 - 0.03 * j, color=hx("#FFFFFF"))
    bubbles(m, (6, 12, 20)[tier], (0, 0, 1.4), 1.3, 1103)
    legs(m, (-0.35, 0.35), b2, h=0.3)
    arms(m, 0.75, 1.2, b2, pump)
    angry_face(m, tree, tier, 1.45, 0.28, 0.2, iris=hx("#00838F"), mz=0.6, mw=0.24, glow_eye="7FF8FF")
    tier_extras(m, tier, 2.5, 0.8, "7FF8FF")
    return m


# ============================================================== 12 UV LAMPS ===
def z12(tier):
    m = unit(12, tier, 11200)
    m.detail = {"scale": 10.0, "strength": 0.15}
    p1, p2, metal, blk = hx("#311B92"), hx("#5E35B1"), hx("#B0BEC5"), hx("#212121")
    lathe(m.tex, [(0.0, 0.25), (0.8, 0.27), (0.85, 0.45), (0.5, 0.6), (0.3, 0.65)], 24, color=lambda z, a: metal)
    K.add_tube(m.tex, [Vector((0, 0, 0.6)), Vector((0, 0.1, 1.2)), Vector((0, 0, 1.5))], [0.12, 0.1, 0.12], 10, color=lambda t: metal, point_end=False)
    head = K.blob(r=1.0, sx=1.0, sy=0.75, sz=0.65, sub=4, amp=0.01, seed=1201)
    for v in head.verts:
        v.co += Vector((0, 0, 2.05))
    K.paint(head, lambda co, n: mix(p1, p2, sstep(-0.3, 0.6, n.z)))
    K.merge_into(m.tex, head)
    tree = K.bvh(head)
    head.free()
    # UV tubes under the hood + rotating beams
    for k in range(3):
        K.add_tube(m.glow("B388FF"), [Vector((-0.75, -0.1 + k * 0.2, 1.45)), Vector((0.75, -0.1 + k * 0.2, 1.45))], [0.06, 0.06], 8, point_end=False)
    for k in range(2 + tier * 2):
        a = 2 * math.pi * k / (2 + tier * 2) + 0.3
        d = Vector((math.cos(a), math.sin(a), -0.35)).normalized()
        K.add_cone(m.glass("D1A8FF", 0.25), K.frame(Vector((0, 0, 1.45)), d), 0.15, 0.55 + tier * 0.15, 1.8 + tier * 0.6, 14, cap=False)
    # side lamp ears
    for s in (-1, 1):
        K.add_cone(m.tex, K.frame(Vector((s * 1.0, 0, 2.1)), Vector((s, 0, 0.2))), 0.22, 0.32, 0.3, 16, color=blk)
        K.add_cone(m.glow("E1B8FF"), K.frame(Vector((s * 1.3, 0, 2.16)), Vector((s, 0, 0.2))), 0.28, 0.28, 0.03, 16)
    angry_face(m, tree, tier, 2.15, 0.32, 0.22, iris=hx("#4A148C"), mz=1.85, mw=0.28, glow_eye="E1B8FF")
    tier_extras(m, tier, 2.7, 1.0, "B388FF")
    return m


# ===================================================== 13 STEAM PASTEURIZER ===
def z13(tier):
    m = unit(13, tier, 11300)
    m.detail = {"scale": 10.0, "strength": 0.2, "speck": "#5D4037", "speck_scale": 45.0, "speck_amt": 0.08}
    cu1, cu2, steel, blk = hx("#B87333"), hx("#E09A5B"), hx("#B0BEC5"), hx("#263238")
    lathe(m.tex, [(0.0, 0.3), (0.75, 0.32), (0.9, 0.55), (0.92, 1.6), (0.75, 2.0), (0.35, 2.2), (0.0, 2.22)], 28, color=lambda z, a: mix(cu1, cu2, 0.3 + 0.5 * sstep(0.2, 0.9, math.cos(a + 1.0))))
    for zz in (0.6, 1.1, 1.6):
        K.ring_tube(m.tex, Vector((0, 0, zz)), UP, 0.93, 0.05, 32, 5, color=shade(cu1, 0.7))
        for k in range(12):
            a = 2 * math.pi * k / 12
            K.add_ico(m.tex, Matrix.Translation((math.cos(a) * 0.96, math.sin(a) * 0.96, zz)), 0, 0.04, color=shade(cu1, 0.6))
    tree = K.bvh(m.tex)
    # pressure gauge with glowing needle
    K.add_cone(m.tex, K.frame(Vector((0.55, -0.7, 1.75)), Vector((0.5, -1, 0.3))), 0.22, 0.22, 0.08, 20, color=steel)
    K.add_cone(m.tex, K.frame(Vector((0.59, -0.78, 1.78)), Vector((0.5, -1, 0.3))), 0.17, 0.17, 0.02, 20, color=hx("#FFFFFF"))
    K.add_box(m.glow("FF3B3B"), K.frame(Vector((0.6, -0.81, 1.8)), Vector((0.5, -1, 0.3)), twist=0.7) @ Matrix.Diagonal((0.15, 0.02, 0.02, 1)))
    # pipes, valve wheel, steam whistle
    K.add_tube(m.tex, [Vector((0.85, 0.3, 1.2)), Vector((1.25, 0.3, 1.2)), Vector((1.25, 0.3, 2.3)), Vector((0.6, 0.3, 2.5))], [0.09] * 4, 10, color=lambda t: steel, point_end=False)
    K.ring_tube(m.tex, Vector((-0.95, 0, 1.3)), Vector((1, 0, 0)), 0.25, 0.04, 20, 5, color=hx("#C62828"))
    for k in range(4):
        a = k * math.pi / 2
        K.add_box(m.tex, Matrix.Translation((-0.95, math.cos(a) * 0.12, 1.3 + math.sin(a) * 0.12)) @ Matrix.Rotation(a, 4, "X") @ Matrix.Diagonal((0.03, 0.03, 0.25, 1)), color=hx("#C62828"))
    lathe(m.tex, [(0.1, 2.2), (0.1, 2.6), (0.16, 2.7), (0.05, 2.85)], 12, color=cu2)
    for k in range(3 + tier * 2):
        a = k * 1.3
        b = Vector((0.0, 0.0, 2.85))
        pts = [b + Vector((0.15 * math.sin(i * 1.4 + a), 0.15 * math.cos(i * 1.2 + a), i * 0.35)) for i in range(6)]
        K.add_tube(m.glass("FFFFFF", 0.3), pts, [0.06 + i * 0.07 for i in range(6)], 8)
    # conveyor treads instead of legs
    for s in (-1, 1):
        K.add_tube(m.tex, [Vector((s * 0.6, -0.5, 0.15)), Vector((s * 0.6, 0.5, 0.15))], [0.18, 0.18], 12, color=lambda t: blk, cap_start=True, point_end=False)
    arms(m, 0.92, 1.25, steel, blk)
    angry_face(m, tree, tier, 1.25, 0.32, 0.22, iris=hx("#4E342E"), mz=0.75, mw=0.3, glow_eye="FFB070")
    tier_extras(m, tier, 2.85, 0.95, "FF8A3D", metal=steel)
    return m


# ========================================================= 14 OZONE MACHINES ===
def z14(tier):
    m = unit(14, tier, 11400)
    m.detail = {"scale": 12.0, "strength": 0.15}
    w1, w2, blk, scr = hx("#ECEFF1"), hx("#B0BEC5"), hx("#263238"), hx("#00E5FF")
    body = K.blob(r=1.0, sx=1.1, sy=0.8, sz=0.95, sub=4, amp=0.01, seed=1401)
    roundcube(body, 6.0, 1.0)
    for v in body.verts:
        v.co += Vector((0, 0, 1.15))
    K.paint(body, lambda co, n: mix(w1, w2, sstep(0.2, -0.6, n.z)))
    K.merge_into(m.tex, body)
    body.free()
    tree = K.bvh(m.tex)
    # vents, display, antenna with emitter rings
    for k in range(6):
        K.add_box(m.tex, Matrix.Translation((-0.5 + k * 0.2, -0.82, 0.55)) @ Matrix.Diagonal((0.08, 0.03, 0.35, 1)), color=blk)
    K.add_box(m.glow("00E5FF"), Matrix.Translation((0, -0.82, 0.95)) @ Matrix.Diagonal((0.6, 0.02, 0.12, 1)))
    K.add_tube(m.tex, [Vector((0, 0, 2.05)), Vector((0, 0, 2.9))], [0.06, 0.05], 8, color=lambda t: blk, point_end=False)
    K.add_ico(m.glow("00E5FF"), Matrix.Translation((0, 0, 2.95)), 2, 0.14)
    for k in range(2 + tier * 2):
        K.ring_tube(m.glow("00E5FF") if k % 2 == 0 else m.glass("80F4FF", 0.4), Vector((0, 0, 2.95)), Vector((0, 0.3, 1)), 0.4 + k * 0.4, 0.03, 48, 5)
    # ozone wave rings rolling forward
    for k in range(1 + tier):
        K.ring_tube(m.glass("A6F6FF", 0.35), Vector((0, -1.2 - k * 0.5, 1.0)), Vector((0, 1, 0)), 0.8 + k * 0.35, 0.05, 48, 6)
    for s in (-1, 1):
        K.add_cone(m.tex, K.frame(Vector((s * 0.6, 0, 0.18)), UP), 0.25, 0.2, 0.08, 14, color=blk)
    arms(m, 1.05, 1.3, w2, blk)
    angry_face(m, tree, tier, 1.6, 0.35, 0.22, iris=hx("#006064"), mz=1.25, mw=0.3, glow_eye="00E5FF")
    tier_extras(m, tier, 2.1, 1.05, "00E5FF")
    return m


# ========================================================== 15 CHLORINE MIST ===
def z15(tier):
    m = unit(15, tier, 11500)
    m.detail = {"scale": 10.0, "strength": 0.15}
    y1, y2, metal, blk = hx("#C6FF00"), hx("#9CCC00"), hx("#90A4AE"), hx("#263238")
    lathe(m.tex, [(0.0, 0.3), (0.55, 0.32), (0.7, 0.55), (0.72, 1.7), (0.55, 2.0), (0.2, 2.1), (0.0, 2.12)], 28, color=lambda z, a: mix(y1, y2, sstep(0.3, 0.9, math.cos(a + 1.3)) * 0.6))
    hazard_belt(m, 1.2, 0.72, 32, 0.25)
    lathe(m.tex, [(0.18, 2.08), (0.2, 2.3), (0.3, 2.35), (0.3, 2.45)], 16, color=metal)
    K.ring_tube(m.tex, Vector((0, 0, 2.5)), UP, 0.25, 0.04, 16, 5, color=hx("#C62828"))
    tree = K.bvh(m.tex)
    # mist banks around (big soft glass blobs)
    for k in range(4 + tier * 3):
        a = 2 * math.pi * k / (4 + tier * 3)
        p = Vector((math.cos(a) * 1.3, math.sin(a) * 1.1, 0.4 + 0.5 * (k % 2)))
        K.add_uvs(m.glass("E6FF8A", 0.25), Matrix.Translation(p) @ Matrix.Diagonal((1.4, 1, 0.7, 1)), 16, 10, 0.35)
    for i in range(5):
        K.add_ico(m.glass("F0FFB0", 0.3), Matrix.Translation((0.1 * math.sin(i), 0, 2.7 + i * 0.3)), 2, 0.15 + i * 0.07)
    legs(m, (-0.35, 0.35), y2, h=0.3)
    arms(m, 0.72, 1.4, metal, blk)
    angry_face(m, tree, tier, 1.6, 0.27, 0.2, iris=hx("#33691E"), mz=0.75, mw=0.24, glow_eye="E6FF3A")
    tier_extras(m, tier, 2.5, 0.75, "E6FF3A")
    return m


# ======================================================== 16 CLEANING DRONES ===
def z16(tier):
    m = unit(16, tier, 11600)
    m.detail = {"scale": 12.0, "strength": 0.15}
    w1, w2, blk, acc = hx("#FAFAFA"), hx("#CFD8DC"), hx("#263238"), hx("#00B0FF")
    body = K.blob(r=1.0, sx=0.85, sy=0.85, sz=0.55, sub=4, amp=0.01, seed=1601)
    for v in body.verts:
        v.co += Vector((0, 0, 1.4))
    K.paint(body, lambda co, n: mix(w1, w2, sstep(0.0, -0.8, n.z)))
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    K.ring_tube(m.glow("00B0FF"), Vector((0, 0, 1.4)), UP, 0.86, 0.04, 40, 5)
    # four rotor arms with spinning-blade discs
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        tip = Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, 1.55))
        K.add_tube(m.tex, [Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, 1.5)), tip], [0.08, 0.07], 8, color=lambda t: blk, point_end=False)
        K.add_cone(m.tex, Matrix.Translation(tip - UP * 0.1), 0.14, 0.14, 0.2, 12, color=blk)
        K.flat_ring(m.glass("CFE9FF", 0.35), tip + UP * 0.12, UP, 0.05, 0.6, 32, 0.01)
        for j in range(2):
            K.add_box(m.tex, Matrix.Translation(tip + UP * 0.13) @ Matrix.Rotation(a + j * math.pi / 2, 4, "Z") @ Matrix.Diagonal((1.1, 0.08, 0.02, 1)), color=w2)
        K.add_ico(m.glow("FF3B3B" if k < 2 else "00E676"), Matrix.Translation(tip - UP * 0.15), 1, 0.06)
    # sprayer nozzle under + dive trail
    K.add_cone(m.tex, K.frame(Vector((0, -0.4, 0.9)), Vector((0, -0.6, -1))), 0.1, 0.06, 0.35, 10, color=blk)
    K.add_cone(m.glass("BFE8FF", 0.3), K.frame(Vector((0, -0.6, 0.6)), Vector((0, -0.5, -1))), 0.05, 0.5, 0.9 + tier * 0.3, 14, cap=False)
    for k in range(tier + 1):
        x = -0.3 + k * 0.3
        K.add_tube(m.glass("FFFFFF", 0.3), [Vector((x, 0.9, 1.4)), Vector((x, 1.5 + k * 0.3, 1.55 + k * 0.1)), Vector((x, 2.2 + k * 0.4, 1.8))], [0.1, 0.08, 0.03], 8)
    # landing skids
    for s in (-1, 1):
        K.add_tube(m.tex, [Vector((s * 0.5, -0.6, 0.3)), Vector((s * 0.5, 0.6, 0.3))], [0.05, 0.05], 8, color=lambda t: blk, point_end=False)
        K.add_tube(m.tex, [Vector((s * 0.4, 0, 1.0)), Vector((s * 0.5, 0, 0.32))], [0.04, 0.04], 6, color=lambda t: blk, point_end=False)
    # single big camera eye (+ brows from angry_face)
    angry_face(m, tree, tier, 1.45, 0.28, 0.22, iris=hx("#01579B"), mz=1.1, mw=0.2, glow_eye="00B0FF")
    tier_extras(m, tier, 1.95, 0.85, "00B0FF")
    return m


# ========================================================== 17 CRYO BLASTERS ===
def z17(tier):
    m = unit(17, tier, 11700)
    m.detail = {"scale": 10.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 50.0, "speck_amt": 0.1}
    b1, b2, metal, frost = hx("#B3E5FC"), hx("#4FC3F7"), hx("#78909C"), hx("#FFFFFF")
    body = K.blob(r=1.0, sx=1.0, sy=0.85, sz=0.95, sub=4, amp=0.03, seed=1701)
    for v in body.verts:
        v.co += Vector((0, 0, 1.15))
    K.paint(body, lambda co, n: mix(mix(b2, b1, sstep(-0.4, 0.5, n.z)), frost, sstep(0.5, 0.8, n.z + fbm(co * 3, 2, 3) * 0.3)))
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    # ice cannon arms
    for s in (-1, 1):
        base = Vector((s * 1.0, -0.1, 1.2))
        K.add_cone(m.tex, K.frame(base, Vector((s * 0.3, -1, 0.1))), 0.28, 0.22, 1.2, 16, color=lambda t: metal)
        for t in (0.3, 0.7):
            K.ring_tube(m.glow("80D8FF"), base + Vector((s * 0.3, -1, 0.1)).normalized() * t * 1.2, Vector((s * 0.3, -1, 0.1)), 0.25, 0.03, 20, 4)
        muzzle = base + Vector((s * 0.3, -1, 0.1)).normalized() * 1.25
        K.add_ico(m.glow("E1F5FE"), Matrix.Translation(muzzle), 1, 0.16)
        for k in range(1 + tier):
            K.crystal(m.glass("CFF4FF", 0.6), muzzle + Vector((s * 0.1 * k, -0.3 - k * 0.5, 0.1 * k)), Vector((s * 0.2, -1, 0.05)), 0.5, 0.1, seg=6)
    # icicle crown + frost spikes
    for k in range(7):
        a = 2 * math.pi * k / 7
        p = Vector((math.cos(a) * 0.55, math.sin(a) * 0.45 + 0.1, 1.95))
        K.crystal(m.glass("E1F5FE", 0.65), p, Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 1)), 0.45 + 0.2 * (k % 2), 0.09, seg=6)
    for k in range(10):
        a = 2 * math.pi * k / 10
        p = Vector((math.cos(a) * 0.9, math.sin(a) * 0.75, 0.6))
        if p.y < -0.5 and abs(p.x) < 0.4:
            continue
        K.add_cone(m.glass("E1F5FE", 0.6), K.frame(p, -UP), 0.07, 0.0, 0.35, 6, smooth=False)
    for k, p in enumerate(orbit_points(Vector((0, 0, 1.2)), UP, 1.6, 4 + tier * 2, 0.2)):
        snowflake(m.glow("FFFFFF"), p, (p - Vector((0, 0, 1.2))).normalized(), 0.18, 0.03)
    legs(m, (-0.4, 0.4), metal, h=0.3, foot=b2)
    angry_face(m, tree, tier, 1.4, 0.32, 0.22, iris=hx("#01579B"), mz=0.85, mw=0.3, glow_eye="80D8FF")
    tier_extras(m, tier, 2.4, 1.0, "80D8FF", metal=metal)
    return m


# ============================================================ 18 FLAME JETS ===
def z18(tier):
    m = unit(18, tier, 11800)
    m.detail = {"scale": 12.0, "strength": 0.3, "speck": "#FF6A00", "speck_scale": 45.0, "speck_amt": 0.06}
    r1, r2, metal, blk = hx("#B71C1C"), hx("#E53935"), hx("#424242"), hx("#1A1A1A")
    lathe(m.tex, [(0.0, 0.3), (0.65, 0.32), (0.8, 0.55), (0.82, 1.7), (0.6, 2.0), (0.0, 2.05)], 28, color=lambda z, a: mix(r1, r2, sstep(0.3, 0.9, math.cos(a + 1.3)) * 0.6))
    hazard_belt(m, 0.8, 0.82, 32, 0.22)
    # fire emblem
    K.add_cone(m.glow("FF6A00"), K.frame(Vector((0, -0.83, 1.35)), FWD, scale=(1, 1.4, 1)), 0.15, 0.0, 0.02, 3)
    tree = K.bvh(m.tex)
    # burner nozzles on top erupting + flamethrower arm
    for k in range(3 + tier * 2):
        a = 2 * math.pi * k / (3 + tier * 2)
        b = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35 + 0.05, 2.0))
        K.add_cone(m.tex, K.frame(b, UP), 0.11, 0.09, 0.25, 10, color=metal)
        for layer, (hexc, L, r) in enumerate((("FF3D00", 0.9, 0.16), ("FF9100", 0.65, 0.11), ("FFE14D", 0.4, 0.07))):
            K.add_cone(m.glow(hexc), K.frame(b + UP * 0.25, UP + Vector((0.1 * math.sin(k * 3), 0, 0))), r, 0.0, L * (1 + 0.3 * tier), 6)
    nozzle = Vector((0.95, -0.95, 1.15))
    K.add_tube(m.tex, [Vector((0.75, 0, 1.2)), Vector((0.95, -0.4, 1.15)), nozzle], [0.1, 0.09, 0.08], 10, color=lambda t: metal, point_end=False)
    for layer, (hexc, L, r) in enumerate((("FF3D00", 1.4, 0.3), ("FF9100", 1.1, 0.2), ("FFE14D", 0.7, 0.1))):
        K.add_cone(m.glow(hexc), K.frame(nozzle, Vector((0.15, -1, 0.05))), 0.08, r, L * (1 + 0.3 * tier), 10)
    float_spores(m, "FFB000", 10 + tier * 8, (0, 0, 2.2), 1.3, 1801, 0.04, 0.07)
    legs(m, (-0.35, 0.35), blk, h=0.3)
    angry_face(m, tree, tier, 1.6, 0.3, 0.22, iris=hx("#E65100"), mz=1.05, mw=0.28, glow_eye="FFB300")
    tier_extras(m, tier, 2.5, 0.85, "FF6A00", metal=metal)
    return m


# =================================================== 19 RADIATION STERILIZER ===
def z19(tier):
    m = unit(19, tier, 11900)
    m.detail = {"scale": 10.0, "strength": 0.15}
    y1, blk, metal, gl = hx("#FFEA00"), hx("#212121"), hx("#607D8B"), "76FF03"
    body = K.blob(r=1.0, sx=0.95, sy=0.95, sz=0.95, sub=4, amp=0.0, seed=1901)
    for v in body.verts:
        v.co += Vector((0, 0, 1.2))

    def rad(co, n):
        a = math.atan2(co.x, -co.y)
        sector = int(((a + math.pi) / (2 * math.pi)) * 6) % 2
        return y1 if (sector == 0 or co.z < 0.6 or co.z > 1.8) else blk

    K.paint(body, rad)
    K.merge_into(m.tex, body)
    tree = K.bvh(body)
    body.free()
    hazard_belt(m, 1.2, 0.96, 40, 0.2)
    # glowing core window on the chest (behind eyes) + top reactor rod
    K.add_cone(m.tex, Matrix.Translation((0, 0, 2.1)), 0.35, 0.3, 0.25, 16, color=metal)
    K.add_tube(m.glow(gl), [Vector((0, 0, 2.3)), Vector((0, 0, 3.0))], [0.12, 0.12], 10, point_end=False)
    K.add_tube(m.glass("CCFF90", 0.4), [Vector((0, 0, 2.3)), Vector((0, 0, 3.05))], [0.2, 0.2], 14, point_end=False)
    # rotating radiation rings
    for k in range(2 + tier):
        nrm = (Vector((1, 0, 0.3)), Vector((0, 1, 0.4)), Vector((0.5, -0.4, 1)), Vector((-0.6, 0.2, 1)))[k]
        K.ring_tube(m.glow(gl), Vector((0, 0, 1.2)), nrm, 1.3 + k * 0.15, 0.04, 64, 5)
        for p in orbit_points(Vector((0, 0, 1.2)), nrm, 1.3 + k * 0.15, 3, k):
            K.add_ico(m.glow("CCFF90"), Matrix.Translation(p), 1, 0.08)
    for k in range(4):
        a = 2 * math.pi * k / 4 + 0.5
        K.add_tube(m.tex, [Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.5)), Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, 0.05))], [0.08, 0.07], 8, color=lambda t: metal, point_end=False)
    angry_face(m, tree, tier, 1.45, 0.33, 0.22, iris=hx("#33691E"), mz=0.9, mw=0.3, glow_eye=gl)
    tier_extras(m, tier, 3.0, 1.0, gl, metal=metal)
    return m


# ========================================================= 20 MEGA STERILIZER ===
def z20(tier):
    m = unit(20, tier, 12000)
    m.detail = {"scale": 8.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 60.0, "speck_amt": 0.1}
    w1, w2, gold, blk, core = hx("#ECEFF1"), hx("#90A4AE"), hx("#FFC107"), hx("#212121"), "FF1744"
    # mech torso
    torso = K.blob(r=1.0, sx=1.15, sy=0.85, sz=0.9, sub=4, amp=0.0, seed=2001)
    roundcube(torso, 4.0, 0.8)
    for v in torso.verts:
        v.co += Vector((0, 0, 1.55))
    K.paint(torso, lambda co, n: mix(w1, w2, sstep(0.0, -0.8, n.z)))
    K.merge_into(m.tex, torso)
    tree = K.bvh(torso)
    torso.free()
    hazard_belt(m, 0.9, 1.0, 40, 0.2, sx=1.12, sy=0.84)
    # chest reactor
    K.add_cone(m.tex, K.frame(Vector((0, -0.82, 1.2)), FWD), 0.32, 0.32, 0.08, 24, color=gold)
    K.add_cone(m.glow(core), K.frame(Vector((0, -0.88, 1.2)), FWD), 0.24, 0.24, 0.04, 24)
    # every earlier weapon bolted on: spray nozzle, UV lamp, flame jet, cryo cannon, drone rotors, rad rod
    K.add_box(m.tex, Matrix.Translation((-1.25, -0.1, 2.2)) @ Matrix.Diagonal((0.4, 0.6, 0.3, 1)), color=hx("#E53935"))
    K.add_cone(m.glass("FFF6E0", 0.25), K.frame(Vector((-1.25, -0.45, 2.2)), Vector((-0.2, -1, 0))), 0.05, 0.4, 0.9, 12, cap=False)
    K.add_cone(m.tex, K.frame(Vector((1.25, -0.1, 2.2)), Vector((0.3, -1, 0.1))), 0.25, 0.2, 1.0, 16, color=w2)
    K.add_ico(m.glow("80D8FF"), Matrix.Translation((1.55, -1.05, 2.3)), 1, 0.15)
    for s in (-1, 1):
        nozzle = Vector((s * 1.25, -0.7, 1.0))
        K.add_tube(m.tex, [Vector((s * 1.05, 0, 1.2)), nozzle], [0.13, 0.11], 10, color=lambda t: blk, point_end=False)
        for hexc, L, r in (("FF3D00", 1.0, 0.25), ("FF9100", 0.75, 0.16), ("FFE14D", 0.45, 0.08)):
            K.add_cone(m.glow(hexc if s < 0 else {"FF3D00": "B388FF", "FF9100": "D1A8FF", "FFE14D": "FFFFFF"}[hexc]), K.frame(nozzle, Vector((s * 0.1, -1, 0))), 0.08, r, L, 10)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        tip = Vector((math.cos(a) * 1.4, math.sin(a) * 1.0 + 0.3, 2.65))
        K.add_tube(m.tex, [Vector((math.cos(a) * 0.6, math.sin(a) * 0.5 + 0.3, 2.4)), tip], [0.06, 0.06], 6, color=lambda t: blk, point_end=False)
        K.flat_ring(m.glass("CFE9FF", 0.35), tip, UP, 0.05, 0.45, 24, 0.01)
    K.add_tube(m.glow("76FF03"), [Vector((0, 0.4, 2.4)), Vector((0, 0.5, 3.2))], [0.1, 0.1], 8, point_end=False)
    for k, nrm in enumerate((Vector((1, 0, 0.3)), Vector((0, 1, 0.4)))):
        K.ring_tube(m.glow(("76FF03", "00E5FF")[k]), Vector((0, 0, 1.55)), nrm, 1.6, 0.035, 64, 5)
    # mech legs
    for s in (-1, 1):
        K.add_tube(m.tex, [Vector((s * 0.55, 0, 0.75)), Vector((s * 0.7, -0.15, 0.4)), Vector((s * 0.65, 0, 0.12))], [0.2, 0.18, 0.16], 10, color=lambda t: w2, point_end=False)
        K.add_box(m.tex, Matrix.Translation((s * 0.65, -0.1, 0.08)) @ Matrix.Diagonal((0.45, 0.65, 0.16, 1)), color=blk)
        K.add_ico(m.tex, Matrix.Translation((s * 0.7, -0.15, 0.4)), 1, 0.2, color=gold)
    # visor head
    head = Vector((0, -0.1, 2.75))
    K.add_uvs(m.tex, Matrix.Translation(head) @ Matrix.Diagonal((1.0, 0.85, 0.75, 1)), 20, 12, 0.45, color=w1)
    K.add_box(m.glow(core), Matrix.Translation(head + Vector((0, -0.38, 0.02))) @ Matrix.Diagonal((0.7, 0.04, 0.14, 1)))
    htree = K.bvh(m.tex)
    angry_face(m, tree, tier, 1.95, 0.42, 0.2, iris=hx("#B71C1C"), mz=1.62, mw=0.35, glow_eye=core)
    tier_extras(m, tier, 3.25, 1.15, core, metal=w2, crown_r=0.38)
    return m


ZONES = [z01, z02, z03, z04, z05, z06, z07, z08, z09, z10, z11, z12, z13, z14, z15, z16, z17, z18, z19, z20]
ASSETS = []
for i, fn in enumerate(ZONES):
    for t in range(3):
        ASSETS.append((f"unit_{i + 1:02d}_{TIERS[t]}", (lambda f, tt: lambda: f(tt))(fn, t)))
