# designs_rest.py - molds 02-20 plus the shared helpers, and the MOLDS list.
# Escalation: 1-5 grounded, 6-10 bigger silhouettes, 11-15 glow and structures,
# 16-20 legendary (orbits, crowns, light everywhere).

import math
import random as _random

import bmesh as _b
from mathutils import Matrix, Vector

import moldkit as K
from designs import chaikin, extrude_outline, mold_01_bread
from moldkit import cells, fbm, hx, mix, ridge, shade, sstep

UP = Vector((0, 0, 1))
INK_L = hx("#1A1420")


# ================================================================ helpers ===
def fib_dirs(n, seed=0, jitter=0.0):
    rnd = _random.Random(seed)
    ga = math.pi * (3 - math.sqrt(5))
    out = []
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(max(0.0, 1 - z * z))
        a = ga * i
        v = Vector((math.cos(a) * r, math.sin(a) * r, z))
        if jitter:
            v += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * jitter
        out.append(v.normalized())
    return out


def not_face(p, n, w=0.95, lo=-0.8, hi=0.8):
    return not (p.y < 0 and abs(p.x) < w and lo < p.z < hi and n.y < -0.2)


def puffs(m, src, count, seed, pred, rmin, rmax, colfn, big=0.22, sink=0.45, dst=None):
    dst = dst if dst is not None else m.tex
    pts = K.surface_points(src, count, seed, pred)
    rnd = _random.Random(seed + 1)
    for p, n in pts:
        r = rmin + (rmax - rmin) * rnd.random()
        sub = 2 if r >= big else (1 if r >= big * 0.4 else 0)
        K.add_ico(dst, Matrix.Translation(p + n * r * (1 - sink)), sub, r, color=colfn(p, rnd.random()))
    return pts


def hairs(m, src, count, seed, pred, lmin, lmax, r, colfn, seg=4, tilt=0.25, dst=None, up=0.0):
    dst = dst if dst is not None else m.tex
    pts = K.surface_points(src, count, seed, pred)
    rnd = _random.Random(seed + 2)
    for p, n in pts:
        L = lmin + (lmax - lmin) * rnd.random()
        d = (n + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1) + up)) * tilt).normalized()
        k = rnd.random()
        K.add_cone(dst, K.frame(p - n * 0.02, d, twist=rnd.random() * 6), r, 0.0, L, seg, color=(lambda kk: (lambda t: colfn(t, kk)))(k))
    return pts


def branch(bm, start, d, length, r, depth, seed, colfn, tipfn=None, spread=0.6, up=0.25, kids=2, seg=5, steps=4, wig=0.25):
    rnd = _random.Random(seed)
    dirv = Vector(d).normalized()
    p = Vector(start)
    pts = [p.copy()]
    for _ in range(steps):
        dirv = (dirv + Vector((rnd.uniform(-wig, wig), rnd.uniform(-wig, wig), rnd.uniform(-wig * 0.4, wig) + up * 0.3))).normalized()
        p = p + dirv * length / steps
        pts.append(p.copy())
    radii = [r * (1 - 0.5 * i / steps) for i in range(steps + 1)]
    K.add_tube(bm, pts, radii, seg, color=lambda t: colfn(depth, t), point_end=(depth == 0 and tipfn is None))
    if depth > 0:
        for k in range(kids):
            nd = (dirv + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 1))) * spread).normalized()
            branch(bm, pts[-1], nd, length * 0.68, radii[-1] * 1.05, depth - 1, seed * 7 + k + 1, colfn, tipfn, spread, up, kids, seg, steps, wig)
    elif tipfn:
        tipfn(pts[-1], dirv)


def orbit_points(center, normal, radius, n, phase=0.0):
    q = Vector(normal).normalized().to_track_quat("Z", "Y").to_matrix()
    return [
        Vector(center) + q @ Vector((math.cos(phase + 2 * math.pi * k / n) * radius, math.sin(phase + 2 * math.pi * k / n) * radius, 0))
        for k in range(n)
    ]


def heart(bm, c, n, r):
    q = K.frame(c, n)
    side = (q.to_3x3() @ Vector((1, 0, 0))).normalized()
    upv = (q.to_3x3() @ Vector((0, 1, 0))).normalized()
    for s in (-1, 1):
        K.add_ico(bm, Matrix.Translation(c + side * s * r * 0.5 + upv * r * 0.25), 1, r * 0.62)
    K.add_cone(bm, K.frame(c + upv * r * 0.2, -upv), r * 0.95, 0.0, r * 1.25, 8)


def snowflake(bm, c, n, r, arm=0.07):
    M = K.frame(c, n)
    for k in range(6):
        rot = M @ Matrix.Rotation(math.pi * k / 3, 4, "Z")
        K.add_box(bm, rot @ Matrix.Translation((r * 0.5, 0, 0)) @ Matrix.Diagonal((r, arm, arm * 0.7, 1)))
        for sgn in (-1, 1):
            b = rot @ Matrix.Translation((r * 0.62, 0, 0)) @ Matrix.Rotation(sgn * 0.8, 4, "Z") @ Matrix.Translation((r * 0.16, 0, 0))
            K.add_box(bm, b @ Matrix.Diagonal((r * 0.32, arm * 0.8, arm * 0.6, 1)))


def crown(m, center, radius, height, spikes=8, gold=hx("#FFC93C"), gems=("FF3F7F", "3FE0FF", "7CFF6B", "FFE14D"), big_gem="FF2FD0"):
    bm = m.tex
    K.add_cone(bm, Matrix.Translation(center), radius, radius * 1.12, height * 0.45, 28, color=lambda t: mix(shade(gold, 0.8), gold, t))
    K.ring_tube(bm, center + UP * height * 0.02, UP, radius * 1.01, height * 0.08, 40, 6, color=shade(gold, 0.75))
    K.ring_tube(bm, center + UP * height * 0.45, UP, radius * 1.12, height * 0.07, 40, 6, color=shade(gold, 1.15))
    for k in range(spikes):
        a = 2 * math.pi * k / spikes + math.pi / 2
        base = center + Vector((math.cos(a) * radius * 1.06, math.sin(a) * radius * 1.06, height * 0.4))
        d = (UP + Vector((math.cos(a), math.sin(a), 0)) * 0.22).normalized()
        L = height * (1.05 if k % 2 == 0 else 0.75)
        K.add_cone(bm, K.frame(base, d, twist=a), radius * 0.26, 0.0, L, 4, color=lambda t: mix(gold, shade(gold, 1.25), t), smooth=False)
        K.add_ico(m.glow(gems[k % len(gems)]), Matrix.Translation(base + d * (L + radius * 0.1)), 1, radius * 0.13)
        gp = center + Vector((math.cos(a) * radius * 1.1, math.sin(a) * radius * 1.1, height * 0.22))
        K.add_ico(m.glow(gems[(k + 1) % len(gems)]), Matrix.Translation(gp), 1, radius * 0.09)
    front = center + Vector((0, -radius * 1.16, height * 0.25))
    K.crystal(m.glow(big_gem), front - Vector((0, 0, height * 0.18)), Vector((0, -0.25, 1)), height * 0.55, radius * 0.16, seg=6)


def drip(bm, start, length, r, color, seg=6, wobble=0.04, seed=0):
    rnd = _random.Random(seed)
    pts = [start + Vector((rnd.uniform(-wobble, wobble), rnd.uniform(-wobble, wobble), -length * t)) for t in (0, 0.3, 0.6, 0.85, 1.0)]
    K.add_tube(bm, pts, [r * 1.1, r * 0.75, r * 0.6, r * 0.75, r * 0.9], seg, color=color, point_end=False)
    K.add_ico(bm, Matrix.Translation(pts[-1] - Vector((0, 0, r * 0.4))), 1, r * 1.15, color=color)


def std_blob(m, r=1.5, sz=0.88, seat=-1.12, **kw):
    m.seat = seat
    m.tex = K.blob(r=r, sz=sz, seat=seat, **kw)
    return m.tex


def skip_front(loc, w=0.6):
    return loc.y < -0.9 and abs(loc.x) < w
