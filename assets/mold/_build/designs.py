# designs.py - the 20 molds. Each function returns a moldkit.Mold.
# Design units are free; build.py rescales to m.size studs with the seat at -1.5.
# Escalation: tiers 1-5 grounded, 6-10 bigger silhouettes, 11-15 glow and
# structures, 16-20 legendary (orbits, crowns, light everywhere).

import math

from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, sstep, clamp, fbm, ridge, cells

UP = Vector((0, 0, 1))


def chaikin(pts, it=3):
    for _ in range(it):
        out = []
        n = len(pts)
        for i in range(n):
            a = pts[i]
            b = pts[(i + 1) % n]
            out.append((a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25))
            out.append((a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75))
        pts = out
    return pts


def extrude_outline(m, outline, thick, crust_col, face_col, bevel=0.22, rings=(0.93, 0.85, 0.77, 0.69, 0.61, 0.53, 0.45, 0.37, 0.29, 0.21, 0.13, 0.06)):
    """Solid slab from a 2D outline in XZ, rounded edges, interior face verts.
    crust_col/face_col: fn(co) -> colour."""
    bm = m.tex
    lay = K.col_layer(bm)
    n = len(outline)
    P = [Vector((x, 0, z)) for x, z in outline]
    cx = sum(p.x for p in P) / n
    cz = sum(p.z for p in P) / n
    C = Vector((cx, 0, cz))
    N = []
    for i in range(n):
        t = P[(i + 1) % n] - P[i - 1]
        nn = Vector((t.z, 0, -t.x)).normalized()
        if (P[i] - C).dot(nn) < 0:
            nn = -nn
        N.append(nn)
    R = 6
    wall = []
    for r in range(R + 1):
        phi = -math.pi / 2 + math.pi * r / R
        y = math.sin(phi) * thick / 2
        o = (math.cos(phi) - 1) * bevel
        row = []
        for i in range(n):
            co = P[i] + N[i] * o
            co.y = y
            v = bm.verts.new(co)
            row.append(v)
        wall.append(row)
    for r in range(R):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((wall[r][i], wall[r][j], wall[r + 1][j], wall[r + 1][i])).smooth = True
    for v in [v for row in wall for v in row]:
        v[lay] = (*K.lin(crust_col(v.co)), 1.0)

    def face(edge_row, y, flip):
        prev = edge_row
        for s in rings:
            row = []
            for i in range(n):
                e = edge_row[i].co
                co = Vector((C.x + (e.x - C.x) * s, y, C.z + (e.z - C.z) * s))
                v = bm.verts.new(co)
                v[lay] = (*K.lin(face_col(co) if s < 0.95 else crust_col(co)), 1.0)
                row.append(v)
            for i in range(n):
                j = (i + 1) % n
                q = (prev[i], prev[j], row[j], row[i])
                bm.faces.new(q[::-1] if flip else q).smooth = True
            prev = row
        cv = bm.verts.new(Vector((C.x, y, C.z)))
        cv[lay] = (*K.lin(face_col(cv.co)), 1.0)
        for i in range(n):
            j = (i + 1) % n
            t = (prev[i], prev[j], cv)
            bm.faces.new(t[::-1] if flip else t).smooth = True

    before = set(bm.faces)
    face(wall[0], -thick / 2, False)
    face(wall[R], thick / 2, True)
    slab = [f for f in bm.faces]
    import bmesh as _bm

    _bm.ops.recalc_face_normals(bm, faces=slab)
    bm.normal_update()
    return C


# --------------------------------------------------------------- 01 BREAD ---
def mold_01_bread():
    m = K.Mold("mold_01_bread", 101)
    m.size = 3.1
    m.seat = 0.0
    m.detail = {"scale": 14.0, "strength": 0.22, "speck": "#F4FFF0", "speck_scale": 40.0, "speck_amt": 0.1}
    crumb = hx("#F3DDA8")
    crust = hx("#B8692C")
    crust_hi = hx("#D9893C")
    mold_a = hx("#4FA36A")
    mold_b = hx("#9AD6A0")
    mold_c = hx("#2F7A5E")
    fuzz_w = hx("#E8F7E4")

    def moldmask(co):
        return sstep(0.02, 0.16, fbm(co * 0.95, 3, 7) + (co.z - 1.9) * 0.22 + (0.08 if co.x > 0.4 else 0))

    def moldcol(co):
        t = fbm(co * 4.0, 3, 3)
        c = mix(mold_c, mold_a, sstep(-0.3, 0.1, t))
        c = mix(c, mold_b, sstep(0.05, 0.35, t))
        sp = fbm(co * 11.0, 2, 9)
        return mix(c, fuzz_w, sstep(0.28, 0.42, sp))

    def crust_c(co):
        b = mix(crust, crust_hi, sstep(-0.2, 0.3, fbm(co * 3.0, 3, 1)))
        return mix(b, moldcol(co), moldmask(co))

    def crumb_c(co):
        pores = fbm(co * 9.0, 2, 5)
        b = mix(crumb, shade(crumb, 0.86), sstep(0.15, 0.35, pores))
        return mix(b, moldcol(co), moldmask(co) * 0.95)

    outline = chaikin(
        [
            (-1.12, 0.0),
            (1.12, 0.0),
            (1.18, 1.45),
            (1.48, 1.72),
            (1.56, 2.2),
            (1.25, 2.72),
            (0.55, 2.98),
            (-0.55, 2.98),
            (-1.25, 2.72),
            (-1.56, 2.2),
            (-1.48, 1.72),
            (-1.18, 1.45),
        ],
        3,
    )
    extrude_outline(m, outline, 1.0, crust_c, crumb_c)
    # raise the mold: fuzzy areas swell outward
    bm = m.tex
    K.displace(bm, lambda co, n: moldmask(co) * (0.05 + 0.05 * fbm(co * 6, 2, 2)) + 0.012 * fbm(co * 8, 2, 4))
    tree = K.bvh(bm)

    # fuzz tufts over the moldy areas, densest on top
    rnd = m.rnd
    pts = K.surface_points(bm, 180, 11, lambda p, n: moldmask(p) > 0.55 and n.y < 0.5)
    for p, n in pts:
        r = 0.05 + rnd.random() * 0.07 + max(0, p.z - 2.2) * 0.05
        col = mix(mold_a, fuzz_w, rnd.random() * 0.8)
        K.add_ico(bm, Matrix.Translation(p + n * r * 0.4), 1 if r > 0.09 else 0, r, color=col)
    # a fuzzy mold eruption bursting off the top crust
    top = K.surface_points(bm, 26, 12, lambda p, n: n.z > 0.5 and p.z > 2.5)
    for i, (p, n) in enumerate(top):
        r = 0.12 + rnd.random() * 0.14
        K.add_ico(bm, Matrix.Translation(p + n * r * 0.5), 2 if r > 0.22 else 1, r, color=mix(mold_a, mold_b, rnd.random()))
    # spore stalks (conidiophores) with puffy heads
    for k in range(9):
        a = -1.1 + 2.2 * k / 8
        loc, nrm = K.hit_dir(tree, (a * 0.9, 0.15 * math.sin(k * 2.1), 1.0), Vector((0, 0, 1.6)))
        if loc is None:
            continue
        h = 0.45 + 0.35 * abs(math.sin(k * 1.7)) + (0.25 if k in (3, 5) else 0)
        d = (nrm + Vector((a * 0.25, 0, 0.6))).normalized()
        pts2 = [loc + d * h * t + Vector((0, 0, 0.08 * math.sin(t * 3 + k))) for t in (0, 0.33, 0.66, 1.0)]
        K.add_tube(bm, pts2, [0.05, 0.045, 0.04, 0.035], 5, color=lambda t: mix(fuzz_w, mold_b, t), point_end=False)
        head = pts2[-1]
        K.add_ico(bm, Matrix.Translation(head), 1, 0.15, color=mix(mold_b, fuzz_w, 0.4))
        for j in range(5):
            ang = j * 2 * math.pi / 5 + k
            off = Vector((math.cos(ang) * 0.13, math.sin(ang) * 0.13, 0.05 + 0.05 * (j % 2)))
            K.add_ico(bm, Matrix.Translation(head + off), 0, 0.075, color=mix(mold_a, fuzz_w, 0.3 + 0.1 * j))
    # face on the crumb
    ey = K.eyes(m, tree, sep=0.52, z=1.75, r=0.36, iris=hx("#3C7D4E"), look=(0.1, -0.1))
    K.brows(m, ey, hx("#6B3A17"), angle=-0.2, w=0.9, h=0.16, lift=1.2, tree=tree)
    K.mouth(m, tree, z=1.08, w=0.32, curve=0.16, thick=0.06, color=hx("#5A2A12"))
    K.blush(m, tree, sep=0.95, z=1.25, r=0.17)
    return m


