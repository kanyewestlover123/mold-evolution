# moldkit.py - procedural building blocks for the Mold Evolution molds.
# Runs inside Blender (bpy). Everything is built with bmesh, no operators,
# so it is deterministic and headless-safe. Authored in STUDS; export scales
# nothing: Roblox Import 3D reads 1 unit as 1 stud (install_molds.luau re-checks via markers).
# Front of every mold faces Blender -Y (lands at Roblox -Z, the look vector).

import math
import random

import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

LAYER = "Col"


# ---------------------------------------------------------------- colour ---
def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4))


def lin(c):
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)


def clamp(x, a=0.0, b=1.0):
    return a if x < a else b if x > b else x


def sstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0)) if e1 != e0 else (1.0 if x >= e1 else 0.0)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = clamp(t)
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def shade(c, k):
    """k<1 darker, k>1 lighter (toward white)."""
    if k <= 1:
        return tuple(x * k for x in c)
    return mix(c, (1, 1, 1), k - 1)


# ----------------------------------------------------------------- noise ---
def fbm(p, octaves=4, seed=0):
    off = Vector((seed * 17.31, seed * -9.17, seed * 5.73))
    s = 0.0
    a = 1.0
    f = 1.0
    norm = 0.0
    for _ in range(octaves):
        s += a * noise.noise(p * f + off)
        norm += a
        a *= 0.5
        f *= 2.03
    return s / norm


def ridge(p, octaves=3, seed=0):
    """0 at the ridge lines, ~1 away from them."""
    return abs(fbm(p, octaves, seed))


def cells(p, seed=0):
    off = Vector((seed * 3.7, seed * 1.3, -seed * 2.9))
    d, pts = noise.voronoi(p + off, distance_metric="DISTANCE")
    return d[0], d[1], pts[0]


# ----------------------------------------------------------------- bmesh ---
def new_bm():
    bm = bmesh.new()
    bm.verts.layers.float_color.new(LAYER)
    return bm


def col_layer(bm):
    return bm.verts.layers.float_color[LAYER]


def _paint_verts(bm, verts, fn):
    lay = col_layer(bm)
    for v in verts:
        c = fn(v.co) if callable(fn) else fn
        v[lay] = (*lin(c), 1.0)


def _faces_of(verts):
    out = set()
    for v in verts:
        out.update(v.link_faces)
    return out


def _finish(bm, verts, color, smooth):
    if color is not None:
        _paint_verts(bm, verts, color)
    for f in _faces_of(verts):
        f.smooth = smooth
    return verts


def frame(p, n, twist=0.0, scale=(1, 1, 1)):
    """Matrix placing local +Z along normal n at point p."""
    q = Vector(n).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    return (
        Matrix.Translation(p)
        @ q
        @ Matrix.Rotation(twist, 4, "Z")
        @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1))
    )


def add_ico(bm, M, sub=1, r=1.0, color=None, smooth=True):
    v = bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=r, matrix=M)["verts"]
    return _finish(bm, v, color, smooth)


def add_uvs(bm, M, u=12, vseg=8, r=1.0, color=None, smooth=True):
    v = bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=vseg, radius=r, matrix=M)["verts"]
    return _finish(bm, v, color, smooth)


def add_cone(bm, M, r1, r2, d, seg=6, color=None, smooth=True, cap=True):
    """Cone/cylinder from local z=0 (radius r1) to z=d (radius r2).
    color may be fn(t) with t 0 at base, 1 at tip."""
    MM = M @ Matrix.Translation((0, 0, d / 2))
    v = bmesh.ops.create_cone(
        bm, cap_ends=cap, cap_tris=True, segments=seg, radius1=r1, radius2=r2, depth=d, matrix=MM
    )["verts"]
    if callable(color):
        base = M @ Vector((0, 0, 0))
        axis = (M @ Vector((0, 0, d))) - base
        l2 = axis.length_squared or 1e-9
        fn = color
        return _finish(bm, v, lambda co: fn(clamp((co - base).dot(axis) / l2)), smooth)
    return _finish(bm, v, color, smooth)


def add_box(bm, M, color=None, smooth=False):
    v = bmesh.ops.create_cube(bm, size=1.0, matrix=M)["verts"]
    return _finish(bm, v, color, smooth)


def add_tube(bm, pts, radii, seg=6, color=None, smooth=True, cap_start=True, point_end=True):
    """Tube through pts with per-point radii, parallel-transport frames.
    color may be fn(t) with t = 0..1 along the tube."""
    n = len(pts)
    pts = [Vector(p) for p in pts]
    tangents = []
    for i in range(n):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        tangents.append((b - a).normalized())
    ref = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
    nrm = tangents[0].cross(ref).normalized()
    rings = []
    lay = col_layer(bm)
    total = sum((pts[i + 1] - pts[i]).length for i in range(n - 1)) or 1.0
    acc = 0.0
    allv = []
    for i in range(n):
        if i > 0:
            acc += (pts[i] - pts[i - 1]).length
            t0 = tangents[i - 1]
            t1 = tangents[i]
            ax = t0.cross(t1)
            if ax.length > 1e-6:
                ang = t0.angle(t1)
                nrm = Matrix.Rotation(ang, 3, ax.normalized()) @ nrm
        bino = tangents[i].cross(nrm).normalized()
        ring = []
        r = radii[i]
        tt = acc / total
        for k in range(seg):
            a = 2 * math.pi * k / seg
            co = pts[i] + (nrm * math.cos(a) + bino * math.sin(a)) * r
            vv = bm.verts.new(co)
            ring.append(vv)
            allv.append((vv, tt))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(seg):
            a = rings[i][k]
            b = rings[i][(k + 1) % seg]
            c = rings[i + 1][(k + 1) % seg]
            d = rings[i + 1][k]
            f = bm.faces.new((a, b, c, d))
            f.smooth = smooth
    if cap_start:
        cv = bm.verts.new(pts[0] - tangents[0] * radii[0] * 0.3)
        allv.append((cv, 0.0))
        for k in range(seg):
            f = bm.faces.new((rings[0][(k + 1) % seg], rings[0][k], cv))
            f.smooth = smooth
    end = bm.verts.new(pts[-1] + tangents[-1] * (radii[-1] * (1.5 if point_end else 0.3)))
    allv.append((end, 1.0))
    for k in range(seg):
        f = bm.faces.new((rings[-1][k], rings[-1][(k + 1) % seg], end))
        f.smooth = smooth
    if color is not None:
        for vv, tt in allv:
            c = color(tt) if callable(color) else color
            vv[lay] = (*lin(c), 1.0)
    return [vv for vv, _ in allv]


# ------------------------------------------------------------ blob body ---
def blob(
    r=1.5,
    sx=1.0,
    sy=1.0,
    sz=1.0,
    sub=4,
    amp=0.08,
    freq=1.6,
    seed=0,
    lobes=None,
    seat=None,
    seat_soft=0.12,
):
    """Displaced icosphere. lobes: list of (dir, height, width_radians)."""
    bm = new_bm()
    bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1.0)
    for v in bm.verts:
        d = v.co.normalized()
        k = 1.0 + fbm(d * freq, 4, seed) * amp * 2
        if lobes:
            for ld, h, w in lobes:
                ang = d.angle(ld)
                k += h * math.exp(-((ang / w) ** 2))
        v.co = Vector((d.x * r * sx * k, d.y * r * sy * k, d.z * r * sz * k))
    if seat is not None:
        for v in bm.verts:
            if v.co.z < seat:
                v.co.z = seat + (v.co.z - seat) * seat_soft
    for f in bm.faces:
        f.smooth = True
    bm.normal_update()
    return bm


def displace(bm, fn):
    """fn(co, normal) -> offset along normal."""
    bm.normal_update()
    offs = [(v, fn(v.co.copy(), v.normal.copy())) for v in bm.verts]
    for v, o in offs:
        v.co += v.normal * o
    bm.normal_update()


def paint(bm, fn):
    """fn(co, normal) -> sRGB tuple."""
    bm.normal_update()
    lay = col_layer(bm)
    for v in bm.verts:
        v[lay] = (*lin(fn(v.co, v.normal)), 1.0)


def merge_into(dst, src):
    """Copy all geometry (with colours) of src into dst."""
    tmp = src.copy()
    me_verts = {}
    lay_s = col_layer(tmp)
    lay_d = col_layer(dst)
    for v in tmp.verts:
        nv = dst.verts.new(v.co)
        nv[lay_d] = v[lay_s]
        me_verts[v] = nv
    for f in tmp.faces:
        nf = dst.faces.new([me_verts[v] for v in f.verts])
        nf.smooth = f.smooth
    tmp.free()


def bvh(bm):
    bm.normal_update()
    return BVHTree.FromBMesh(bm)


def hit_front(tree, x, z, from_y=-50.0, direction=(0, 1, 0)):
    loc, nrm, _, _ = tree.ray_cast(Vector((x, from_y, z)), Vector(direction))
    return loc, nrm


def hit_dir(tree, d, center=Vector((0, 0, 0)), dist=50.0):
    d = Vector(d).normalized()
    loc, nrm, _, _ = tree.ray_cast(center + d * dist, -d)
    return loc, nrm


def surface_points(bm, count, seed=0, pred=None, tries=40):
    rnd = random.Random(seed)
    tris = []
    for f in bm.faces:
        vs = [v.co for v in f.verts]
        for i in range(1, len(vs) - 1):
            a, b, c = vs[0], vs[i], vs[i + 1]
            area = (b - a).cross(c - a).length / 2
            if area > 0:
                tris.append((a, b, c, f.normal.copy(), area))
    total = sum(t[4] for t in tris)
    cum = []
    s = 0.0
    for t in tris:
        s += t[4]
        cum.append(s)
    import bisect

    out = []
    attempts = 0
    while len(out) < count and attempts < count * tries:
        attempts += 1
        x = rnd.random() * total
        a, b, c, n, _ = tris[min(bisect.bisect_left(cum, x), len(tris) - 1)]
        u = rnd.random()
        v = rnd.random()
        if u + v > 1:
            u, v = 1 - u, 1 - v
        p = a + (b - a) * u + (c - a) * v
        if pred is None or pred(p, n):
            out.append((p, n))
    return out


# ---------------------------------------------------------------- faces ---
WHITE = hx("#FFFFFF")
INK = hx("#14121A")


def eyes(
    m,
    tree,
    sep=0.5,
    z=0.25,
    r=0.38,
    iris=hx("#2B2B3A"),
    style="cute",
    glow=None,
    look=(0.0, 0.0),
    sink=0.4,
    squash=0.8,
    pupil_r=0.5,
    star=False,
    sizes=(1.0, 1.0),
):
    """Two big readable eyes on the front surface. Returns eye centres."""
    out = []
    for i, side in enumerate((-1, 1)):
        rr = r * sizes[i]
        loc, nrm = hit_front(tree, side * sep, z)
        if loc is None:
            continue
        nrm = (nrm + Vector((0, -0.6, 0))).normalized()
        c = loc + nrm * (rr * (1 - sink) * 0.6)
        M = frame(c, nrm, scale=(rr, rr, rr * squash))
        if glow:
            add_uvs(m.glow(glow), M, 16, 10, 1.0)
            out.append((c, nrm, rr))
            if star:
                star_shape(m.glow("#FFFFFF"), c + nrm * rr * squash * 0.95, nrm, rr * 0.55)
            continue
        add_uvs(m.tex, M, 16, 10, 1.0, color=WHITE)
        off = Vector((look[0], 0, look[1])) * rr * 0.35
        ic = c + nrm * (rr * squash * 0.78) + off
        Mi = frame(ic, nrm, scale=(rr * 0.62, rr * 0.62, rr * 0.3))
        add_uvs(m.tex, Mi, 14, 8, 1.0, color=iris)
        pc = ic + nrm * (rr * 0.12)
        Mp = frame(pc, nrm, scale=(rr * 0.62 * pupil_r, rr * 0.62 * pupil_r, rr * 0.2))
        add_uvs(m.tex, Mp, 12, 8, 1.0, color=INK)
        hl = pc + nrm * (rr * 0.12) + Vector((-0.28 * rr, 0, 0.3 * rr))
        add_ico(m.tex, Matrix.Translation(hl), 1, rr * 0.16, color=WHITE)
        hl2 = pc + nrm * (rr * 0.1) + Vector((0.2 * rr, 0, -0.22 * rr))
        add_ico(m.tex, Matrix.Translation(hl2), 1, rr * 0.07, color=WHITE)
        out.append((c, nrm, rr))
    return out


def brows(m, eye_list, color, angle=0.45, w=1.1, h=0.22, lift=1.05, glow=None, tree=None):
    for i, (c, nrm, r) in enumerate(eye_list):
        side = -1 if i == 0 else 1
        p = c + Vector((0, -0.05, r * lift))
        n = nrm
        if tree is not None:
            loc, nn = hit_front(tree, p.x, p.z)
            if loc is not None:
                p = loc + nn * r * 0.2
                n = nn
        q = n.to_track_quat("-Y", "Z").to_matrix().to_4x4()
        M = (
            Matrix.Translation(p)
            @ q
            @ Matrix.Rotation(side * -angle, 4, "Y")
            @ Matrix.Diagonal((r * w * 1.8, r * 0.35, r * h * 2, 1))
        )
        if glow:
            add_box(m.glow(glow), M)
        else:
            add_box(m.tex, M, color=color, smooth=False)


def mouth(m, tree, z=-0.35, w=0.45, curve=0.18, thick=0.07, color=INK, fangs=0, fang_color=WHITE, fang_len=0.22, grin=False):
    pts = []
    N = 11
    for i in range(N):
        t = i / (N - 1) * 2 - 1
        x = t * w
        zz = z - curve * (1 - t * t) if curve >= 0 else z + (-curve) * (t * t)
        loc, nrm = hit_front(tree, x, zz)
        if loc is None:
            continue
        pts.append(loc + nrm * thick * 0.4)
    if len(pts) < 3:
        return
    radii = [thick * (0.6 + 0.4 * math.sin(math.pi * i / (len(pts) - 1))) for i in range(len(pts))]
    if grin:
        radii = [thick * 1.6 * (0.5 + 0.5 * math.sin(math.pi * i / (len(pts) - 1))) for i in range(len(pts))]
    add_tube(m.tex, pts, radii, 6, color=color, point_end=False)
    if fangs:
        idxs = [int(round((k + 1) * (len(pts) - 1) / (fangs + 1))) for k in range(fangs)]
        for k in idxs:
            p = pts[k]
            M = frame(p + Vector((0, -0.02, 0)), Vector((0, -0.25, -1)), scale=(1, 1, 1))
            add_cone(m.tex, M, thick * 1.1, 0.0, fang_len, 4, color=fang_color, smooth=False)


def blush(m, tree, sep=0.85, z=-0.15, r=0.18, color=hx("#FF8FB0")):
    for side in (-1, 1):
        loc, nrm = hit_front(tree, side * sep, z)
        if loc is None:
            continue
        M = frame(loc + nrm * 0.01, nrm, scale=(r, r * 0.7, 0.04))
        add_uvs(m.tex, M, 10, 6, 1.0, color=color)


def star_shape(bm, c, n, r, points=4, thick=0.25):
    """Flat sparkle star facing n."""
    M = frame(c, n)
    lay = col_layer(bm)
    center_f = bm.verts.new(M @ Vector((0, 0, r * thick)))
    center_b = bm.verts.new(M @ Vector((0, 0, -r * thick)))
    ring = []
    for k in range(points * 2):
        a = math.pi * k / points
        rr = r if k % 2 == 0 else r * 0.32
        ring.append(bm.verts.new(M @ Vector((math.cos(a) * rr, math.sin(a) * rr, 0))))
    for k in range(len(ring)):
        a = ring[k]
        b = ring[(k + 1) % len(ring)]
        bm.faces.new((a, b, center_f))
        bm.faces.new((b, a, center_b))
    for v in ring + [center_f, center_b]:
        v[lay] = (1, 1, 1, 1)


def crystal(bm, base, direction, length, radius, seg=6, color=None, tip=0.35, smooth=False):
    """Hexagonal crystal: prism plus pointed tip."""
    d = Vector(direction).normalized()
    M = frame(base, d)
    body = length * (1 - tip)
    add_cone(bm, M, radius * 0.85, radius, body, seg, color=color, smooth=smooth, cap=True)
    Mt = M @ Matrix.Translation((0, 0, body))
    add_cone(bm, Mt, radius, 0.0, length * tip, seg, color=color, smooth=smooth, cap=True)


def ring_tube(bm, center, normal, radius, thick, seg=48, tseg=8, color=None, wobble=0.0, seed=0):
    q = Vector(normal).normalized().to_track_quat("Z", "Y").to_matrix()
    pts = []
    for k in range(seg + 1):
        a = 2 * math.pi * k / seg
        rr = radius * (1 + wobble * math.sin(a * 3 + seed))
        pts.append(Vector(center) + q @ Vector((math.cos(a) * rr, math.sin(a) * rr, 0)))
    # closed: build as tube and stitch ends by overlapping the first point
    return add_tube(bm, pts, [thick] * len(pts), tseg, color=color, cap_start=False, point_end=False)


def flat_ring(bm, center, normal, r_in, r_out, seg=64, thick=0.03, color=None):
    """Flat planetary ring (annulus with a little thickness)."""
    q = Vector(normal).normalized().to_track_quat("Z", "Y").to_matrix()
    lay = col_layer(bm)
    top_i, top_o, bot_i, bot_o = [], [], [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        ci = q @ Vector((math.cos(a) * r_in, math.sin(a) * r_in, 0))
        co = q @ Vector((math.cos(a) * r_out, math.sin(a) * r_out, 0))
        up = q @ Vector((0, 0, thick / 2))
        top_i.append(bm.verts.new(Vector(center) + ci + up))
        top_o.append(bm.verts.new(Vector(center) + co + up))
        bot_i.append(bm.verts.new(Vector(center) + ci - up))
        bot_o.append(bm.verts.new(Vector(center) + co - up))
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((top_i[k], top_o[k], top_o[j], top_i[j]))
        bm.faces.new((bot_i[j], bot_o[j], bot_o[k], bot_i[k]))
        bm.faces.new((top_o[k], bot_o[k], bot_o[j], top_o[j]))
        bm.faces.new((top_i[j], bot_i[j], bot_i[k], top_i[k]))
    if color is not None:
        for lst in (top_i, top_o, bot_i, bot_o):
            for i, v in enumerate(lst):
                c = color(i / seg, lst is top_o or lst is bot_o) if callable(color) else color
                v[lay] = (*lin(c), 1.0)


# ----------------------------------------------------------------- model ---
class Mold:
    """Collects geometry: one textured body, plus Neon (glow) and glass parts."""

    def __init__(self, mid, seed):
        self.id = mid
        self.seed = seed
        self.rnd = random.Random(seed)
        self.tex = new_bm()
        self._glow = {}
        self._glass = {}
        self.seat = -1.5
        self.size = 3.2

    def glow(self, hexc):
        hexc = hexc.upper().lstrip("#")
        if hexc not in self._glow:
            self._glow[hexc] = new_bm()
        return self._glow[hexc]

    def glass(self, hexc, alpha):
        key = (hexc.upper().lstrip("#"), int(round(alpha * 100)))
        if key not in self._glass:
            self._glass[key] = new_bm()
        return self._glass[key]

    def parts(self):
        yield ("Body", "tex", None, None, self.tex)
        for h, bm in self._glow.items():
            yield (f"Glow_{h}", "glow", h, None, bm)
        for (h, a), bm in self._glass.items():
            yield (f"Glass_{h}_{a}", "glass", h, a, bm)

    def all_bms(self):
        return [p[4] for p in self.parts()]
