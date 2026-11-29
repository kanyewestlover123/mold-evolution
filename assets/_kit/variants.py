# variants.py - turn any finished design (a moldkit.Mold) into its Gold or Rainbow version.
#
# Gold:    body re-graded to a polished gold ramp, glow parts go gold, glass goes amber,
#          plus a floating halo, sparkles and orbiting gold coins.
# Rainbow: body hue sweeps around the model, glow parts cycle the rainbow, plus a
#          rainbow arc, a ring of rainbow orbs and big white sparkles.
# Eye whites and pupils are kept so the face still reads.

import colorsys
import math

from mathutils import Matrix, Vector

import moldkit as K

UP = Vector((0, 0, 1))
GOLD_RAMP = [(0.0, K.hx("#4A2600")), (0.35, K.hx("#A86400")), (0.62, K.hx("#FFB300")), (0.85, K.hx("#FFD95A")), (1.0, K.hx("#FFF6C8"))]
RAINBOW = ["FF3B3B", "FF9A1F", "FFE53B", "4DFF6A", "36D6FF", "5B6BFF", "C04DFF"]


def to_srgb(c):
    return tuple(1.055 * (x ** (1 / 2.4)) - 0.055 if x > 0.0031308 else x * 12.92 for x in c)


def ramp(stops, t):
    t = K.clamp(t)
    for i in range(len(stops) - 1):
        a, ca = stops[i]
        b, cb = stops[i + 1]
        if t <= b:
            return K.mix(ca, cb, (t - a) / (b - a))
    return stops[-1][1]


def _keep(c):
    h, s, v = colorsys.rgb_to_hsv(*c)
    return (s < 0.07 and v > 0.93) or v < 0.13


def _recolor_bm(bm, fn):
    lay = K.col_layer(bm)
    for v in bm.verts:
        c = to_srgb(tuple(v[lay][:3]))
        if _keep(c):
            continue
        v[lay] = (*K.lin(fn(c, v.co)), 1.0)


def _bbox(m):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for bm in m.all_bms():
        for v in bm.verts:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    return lo, hi


def _rekey(m, glow_fn, glass_fn):
    old_glow, old_glass = m._glow, m._glass
    m._glow, m._glass = {}, {}
    for i, (h, bm) in enumerate(old_glow.items()):
        nh = h if h == "FFFFFF" else glow_fn(h, i)
        K.merge_into(m.glow(nh), bm)
        bm.free()
    for i, ((h, a), bm) in enumerate(old_glass.items()):
        K.merge_into(m.glass(glass_fn(h, i), a / 100.0), bm)
        bm.free()


def _lum(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def _keep_size(m, ext0):
    lo, hi = _bbox(m)
    m.size = getattr(m, "size", 3.0) * max(hi - lo) / ext0


def gold(m, new_id):
    m.id = new_id
    lo, hi = _bbox(m)
    c = (lo + hi) / 2
    ext = max(hi - lo)
    _recolor_bm(m.tex, lambda col, co: ramp(GOLD_RAMP, 0.3 + _lum(col) * 0.75 + 0.08 * K.fbm(co * 3, 2, 7)))
    _rekey(m, lambda h, i: ("FFD23F", "FFF1A8", "FFB300")[i % 3], lambda h, i: "FFC84A")
    d = dict(getattr(m, "detail", None) or {})
    d["speck"] = "#FFFDE8"
    d["speck_amt"] = max(d.get("speck_amt", 0.1), 0.14)
    d["strength"] = min(d.get("strength", 0.2), 0.2)
    m.detail = d
    # halo
    top = Vector((c.x, c.y, hi.z + ext * 0.12))
    K.ring_tube(m.glow("FFE36B"), top, UP, ext * 0.26, ext * 0.03, 40, 6)
    # sparkles
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.4
        p = c + Vector((math.cos(a) * ext * 0.62, math.sin(a) * ext * 0.62 - ext * 0.05, (k % 3 - 1) * ext * 0.22))
        K.star_shape(m.glow("FFFFFF"), p, (p - c).normalized(), ext * (0.07 if k % 2 else 0.1))
    # orbiting coins
    for k in range(4):
        a = 2 * math.pi * k / 4 + 1.1
        p = c + Vector((math.cos(a) * ext * 0.58, math.sin(a) * ext * 0.58, -ext * 0.12 + (k % 2) * ext * 0.18))
        M = K.frame(p, Vector((math.cos(a), math.sin(a), 0.3)), scale=(1, 1, 1))
        K.add_cone(m.tex, M, ext * 0.07, ext * 0.07, ext * 0.025, 16, color=K.hx("#FFC21A"))
        K.add_cone(m.glow("FFF1A8"), M @ Matrix.Translation((0, 0, ext * 0.026)), ext * 0.035, ext * 0.035, ext * 0.004, 10)
    _keep_size(m, ext)
    return m


def rainbow(m, new_id):
    m.id = new_id
    lo, hi = _bbox(m)
    c = (lo + hi) / 2
    ext = max(hi - lo)

    def rb(col, co):
        h = (math.atan2(co.y - c.y, co.x - c.x) / (2 * math.pi) + (co.z - lo.z) / ext * 0.6) % 1.0
        v = 0.6 + 0.4 * min(1.0, _lum(col) * 1.4)
        return colorsys.hsv_to_rgb(h, 0.72, v)

    _recolor_bm(m.tex, rb)
    _rekey(m, lambda h, i: RAINBOW[i % len(RAINBOW)], lambda h, i: RAINBOW[(i + 3) % len(RAINBOW)])
    d = dict(getattr(m, "detail", None) or {})
    d["speck"] = "#FFFFFF"
    d["speck_amt"] = max(d.get("speck_amt", 0.1), 0.16)
    m.detail = d
    # rainbow arc behind/over the head
    arc_c = Vector((c.x, c.y + ext * 0.2, hi.z - ext * 0.18))
    for b, hexc in enumerate(RAINBOW):
        r = ext * (0.52 - b * 0.04)
        pts = [arc_c + Vector((math.cos(math.pi * t / 24) * r, 0, math.sin(math.pi * t / 24) * r)) for t in range(25)]
        K.add_tube(m.glow(hexc), pts, [ext * 0.022] * len(pts), 6, cap_start=True, point_end=False)
    # ring of rainbow orbs
    for k in range(7):
        a = 2 * math.pi * k / 7
        p = c + Vector((math.cos(a) * ext * 0.6, math.sin(a) * ext * 0.6, -ext * 0.2))
        K.add_ico(m.glow(RAINBOW[k]), Matrix.Translation(p), 1, ext * 0.05)
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.6
        p = c + Vector((math.cos(a) * ext * 0.5, math.sin(a) * ext * 0.5 - ext * 0.1, ext * 0.25))
        K.star_shape(m.glow("FFFFFF"), p, (p - c).normalized(), ext * 0.1)
    _keep_size(m, ext)
    return m
