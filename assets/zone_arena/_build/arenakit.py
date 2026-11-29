# arenakit.py - shared pieces for the 20 zone arenas and the hub ground.
#
# Designed in STUDS (m.scale = 1). The walkable floor top is z = 0 and the pivot is
# 0.5 below it (m.origin), because WorldService does floor:PivotTo(centre - 0.5) and the
# installer adds an invisible 90 x 1 x 90 "Floor" collider at the pivot.
# Blender -> Roblox once placed: +Y = Roblox +Z (the entrance side), +X = Roblox -X.
#   entrance (spawn)     Blender (0, +42)
#   back-to-hub pad      Blender (-37, +37)  (a grey pad the game adds; keep it clear)
#   unit area            |x|, |y| <= 32
#   invisible walls      at +-45, 20 tall; everything past them is scenery only
# Two textured parts: "Body" (the floor) and "Rim" (walls and props), each <= 19k tris.

import math
import random

import bmesh
from mathutils import Matrix, Vector

import moldkit as K
from moldkit import hx, mix, shade, fbm, clamp

UP = Vector((0, 0, 1))
HALF = 45.0
SEG7 = {
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
    "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}


class ArenaMold(K.Mold):
    def __init__(self, aid, seed, half=HALF):
        super().__init__(aid, seed)
        self.rim = K.new_bm()
        self.origin = (0.0, 0.0, -0.5)
        self.scale = 1.0
        self.half = half
        self.budget = 19000
        self.tex_size = 1024  # Roblox caps textures at 1024
        self.detail = {"scale": 0.35, "strength": 0.22, "speck": "#FFFFFF", "speck_scale": 4.0, "speck_amt": 0.04}
        self.cam_dist = 1.05
        self.views = (("front", (0.0, 1.0, 0.95)), ("back", (0.55, -0.75, 1.1)))

    def parts(self):
        yield ("Body", "tex", None, None, self.tex)
        yield ("Rim", "tex", None, None, self.rim)
        for h, bm in self._glow.items():
            yield (f"Glow_{h}", "glow", h, None, bm)
        for (h, a), bm in self._glass.items():
            yield (f"Glass_{h}_{a}", "glass", h, a, bm)


# ------------------------------------------------------------- primitives ---
DECAL_SPACING = 4.0


def _fz(z):
    """Floor decals are authored 0.01-0.05 above the floor; spread them 4x so the
    layers never depth-fight at a distance (Roblox) while keeping their order."""
    return z * DECAL_SPACING if 0 < z < 0.2 else z


def _col(c, co):
    return c(co) if callable(c) else c


def poly(bm, pts, col):
    lay = K.col_layer(bm)
    vs = []
    for p in pts:
        v = bm.verts.new(Vector((p[0], p[1], _fz(p[2]))))
        v[lay] = (*K.lin(_col(col, v.co)), 1.0)
        vs.append(v)
    bm.faces.new(vs)
    return vs


def box(bm, c, s, col, rz=0.0, rx=0.0, ry=0.0):
    M = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Diagonal((s[0], s[1], s[2], 1))
    return K.add_box(bm, M, color=col)


def cyl(bm, c, r, h, col, seg=12, r2=None, smooth=True, axis=None, cap=True):
    M = K.frame(Vector(c), axis) if axis is not None else Matrix.Translation(Vector(c))
    return K.add_cone(bm, M, r, r if r2 is None else r2, h, seg=seg, color=col, smooth=smooth, cap=cap)


def ball(bm, c, r, col, sub=1, sx=1.0, sy=1.0, sz=1.0):
    M = Matrix.Translation(Vector(c)) @ Matrix.Diagonal((sx, sy, sz, 1))
    return K.add_ico(bm, M, sub=sub, r=r, color=col)


def lump(bm, c, r, col, seed=0, sx=1.0, sy=1.0, sz=1.0, sub=1, amp=0.18, freq=1.3, seat=True, rz=0.0):
    """Low-poly displaced blob merged into bm (rocks, bread, foliage, mold)."""
    b = K.blob(r=1.0, sx=sx, sy=sy, sz=sz, sub=sub, amp=amp, freq=freq, seed=seed)
    lay = K.col_layer(b)
    R = Matrix.Rotation(rz, 3, "Z")
    for v in b.verts:
        if seat and v.co.z < -0.15:
            v.co.z = -0.15 + (v.co.z + 0.15) * 0.15
        v.co = Vector(c) + (R @ v.co) * r
        v[lay] = (*K.lin(_col(col, v.co)), 1.0)
    K.merge_into(bm, b)
    b.free()


def lathe(bm, profile, c=(0, 0, 0), seg=20, col=None, smooth=True, sx=1.0, sy=1.0):
    """Surface of revolution around Z. profile = [(radius, z)], col = tuple or fn(z, angle)."""
    lay = K.col_layer(bm)
    c = Vector(c)
    rings = []
    for r, z in profile:
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            v = bm.verts.new(c + Vector((math.cos(a) * r * sx, math.sin(a) * r * sy, z)))
            cc = col(z, a) if callable(col) else col
            v[lay] = (*K.lin(cc), 1.0)
            ring.append(v)
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(seg):
            j = (k + 1) % seg
            f = bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
            f.smooth = smooth
    for ring, z, flip in ((rings[0], profile[0][1], True), (rings[-1], profile[-1][1], False)):
        cv = bm.verts.new(c + Vector((0, 0, z)))
        cc = col(z, 0) if callable(col) else col
        cv[lay] = (*K.lin(cc), 1.0)
        for k in range(seg):
            j = (k + 1) % seg
            f = bm.faces.new((ring[j], ring[k], cv) if flip else (ring[k], ring[j], cv))
            f.smooth = smooth


def tube(bm, pts, r, col, seg=8, cap=True):
    radii = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    return K.add_tube(bm, [Vector(p) for p in pts], radii, seg, color=col, cap_start=cap, point_end=False)


def strip(bm, pts, w, col, z=0.03):
    """Flat ribbon along a 2D polyline at height z (floor markings, lava cracks)."""
    z = _fz(z)
    pts = [Vector((p[0], p[1], z)) for p in pts]
    lay = K.col_layer(bm)
    left, right = [], []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        t = (b - a)
        t.z = 0
        t = t.normalized() if t.length > 1e-6 else Vector((1, 0, 0))
        n = Vector((-t.y, t.x, 0)) * (w / 2)
        for lst, q in ((left, p + n), (right, p - n)):
            v = bm.verts.new(q)
            v[lay] = (*K.lin(_col(col, q)), 1.0)
            lst.append(v)
    for i in range(len(pts) - 1):
        bm.faces.new((right[i], right[i + 1], left[i + 1], left[i]))


def disc(bm, c, r, col, z=0.02, seg=18, wob=0.0, seed=0, sx=1.0, sy=1.0):
    """Flat (optionally wobbly) disc lying on the floor: puddles, stains, rugs."""
    lay = K.col_layer(bm)
    z = _fz(z)
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(3)]
    ctr = bm.verts.new(Vector((c[0], c[1], z)))
    ctr[lay] = (*K.lin(_col(col, ctr.co)), 1.0)
    ring = []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        rr = r * (1 + wob * (0.5 * math.sin(3 * a + ph[0]) + 0.3 * math.sin(5 * a + ph[1]) + 0.2 * math.sin(7 * a + ph[2])))
        v = bm.verts.new(Vector((c[0] + math.cos(a) * rr * sx, c[1] + math.sin(a) * rr * sy, z)))
        v[lay] = (*K.lin(_col(col, v.co)), 1.0)
        ring.append(v)
    for k in range(seg):
        bm.faces.new((ctr, ring[k], ring[(k + 1) % seg]))


def ring_flat(bm, c, r_in, r_out, z=0.03, seg=48, col=(1, 1, 1)):
    K.flat_ring(bm, Vector((c[0], c[1], _fz(z))), UP, r_in, r_out, seg=seg, thick=0.04, color=col)


# ---------------------------------------------------------------- floors ---
def base_slab(m, col, half=None, depth=1.0):
    h = half or m.half
    box(m.tex, (0, 0, -depth / 2 - 0.15), (h * 2, h * 2, depth), col)


def floor_tiles(m, n, colfn, grout, inset=0.08, half=None, var=0.07, seed=0):
    """n x n square tiles; colfn(i, j, cx, cy) -> sRGB. Tiles sit on a grout slab."""
    h = half or m.half
    base_slab(m, grout, h)
    s = 2 * h / n
    for i in range(n):
        for j in range(n):
            x0, y0 = -h + i * s, -h + j * s
            cx, cy = x0 + s / 2, y0 + s / 2
            c = colfn(i, j, cx, cy)
            fn = (lambda co, c=c: shade(c, 1 + var * fbm(co * 0.15, 2, seed)))
            poly(m.tex, [(x0 + inset, y0 + inset, 0), (x0 + s - inset, y0 + inset, 0), (x0 + s - inset, y0 + s - inset, 0), (x0 + inset, y0 + s - inset, 0)], fn)


def floor_planks(m, w, colfn, gap_col, length=(6, 14), half=None, along="x", seed=0, gap=0.1):
    """Wooden planks in rows of width w with staggered joints. colfn(row, k, rnd) -> sRGB."""
    h = half or m.half
    base_slab(m, gap_col, h)
    rnd = random.Random(seed)
    rows = int(round(2 * h / w))
    for r in range(rows):
        a0 = -h + r * w
        pos = -h
        k = 0
        while pos < h - 0.01:
            L = min(rnd.uniform(*length), h - pos)
            if h - (pos + L) < 2:
                L = h - pos
            c = colfn(r, k, rnd)
            grain = (lambda co, c=c, s=rnd.uniform(0, 50): shade(c, 1 + 0.12 * math.sin((co.x if along == "x" else co.y) * 1.7 + s + 2.0 * fbm(co * 0.4, 2))))
            if along == "x":
                pts = [(pos + gap, a0 + gap, 0), (pos + L - gap, a0 + gap, 0), (pos + L - gap, a0 + w - gap, 0), (pos + gap, a0 + w - gap, 0)]
            else:
                pts = [(a0 + gap, pos + gap, 0), (a0 + w - gap, pos + gap, 0), (a0 + w - gap, pos + L - gap, 0), (a0 + gap, pos + L - gap, 0)]
            # subdivide long planks so the grain gradient survives the bake
            nseg = max(1, int(L / 3))
            for q in range(nseg):
                t0, t1 = q / nseg, (q + 1) / nseg
                if along == "x":
                    xa, xb = pos + gap + (L - 2 * gap) * t0, pos + gap + (L - 2 * gap) * t1
                    poly(m.tex, [(xa, a0 + gap, 0), (xb, a0 + gap, 0), (xb, a0 + w - gap, 0), (xa, a0 + w - gap, 0)], grain)
                else:
                    ya, yb = pos + gap + (L - 2 * gap) * t0, pos + gap + (L - 2 * gap) * t1
                    poly(m.tex, [(a0 + gap, ya, 0), (a0 + w - gap, ya, 0), (a0 + w - gap, yb, 0), (a0 + gap, yb, 0)], grain)
            pos += L
            k += 1


def floor_hex(m, r, colfn, grout, half=None, inset=0.12, slab=True):
    """Hexagon tiles of circumradius r. colfn(q, s, cx, cy) -> sRGB."""
    h = half or m.half
    if slab:
        base_slab(m, grout, h)
    dx = r * 1.5
    dy = r * math.sqrt(3)
    q = 0
    x = -h
    while x <= h + r:
        y = -h + (dy / 2 if q % 2 else 0)
        s = 0
        while y <= h + r:
            pts = []
            for k in range(6):
                a = math.pi / 3 * k
                px = max(-h, min(h, x + math.cos(a) * (r - inset)))
                py = max(-h, min(h, y + math.sin(a) * (r - inset)))
                pts.append((px, py, 0))
            # skip hexes squashed to nothing at the border
            if (max(p[0] for p in pts) - min(p[0] for p in pts)) > 0.3 and (max(p[1] for p in pts) - min(p[1] for p in pts)) > 0.3:
                ded = []
                for p in pts:
                    if not ded or (Vector(p) - Vector(ded[-1])).length > 1e-4:
                        ded.append(p)
                if len(ded) >= 3 and (Vector(ded[0]) - Vector(ded[-1])).length > 1e-4:
                    c = colfn(q, s, x, y)
                    poly(m.tex, ded, (lambda co, c=c: shade(c, 1 + 0.08 * fbm(co * 0.2, 2))))
            y += dy
            s += 1
        x += dx
        q += 1


def floor_grid_fn(m, n, fn, half=None):
    """Dense floor grid coloured per vertex: fn(x, y) -> sRGB (grass, asphalt, ice, agar)."""
    h = half or m.half
    lay = K.col_layer(m.tex)
    s = 2 * h / n
    vs = [[None] * (n + 1) for _ in range(n + 1)]
    for i in range(n + 1):
        for j in range(n + 1):
            x, y = -h + i * s, -h + j * s
            v = m.tex.verts.new(Vector((x, y, 0)))
            v[lay] = (*K.lin(fn(x, y)), 1.0)
            vs[i][j] = v
    for i in range(n):
        for j in range(n):
            m.tex.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    box(m.tex, (0, 0, -0.55), (2 * h, 2 * h, 1.0), shade(fn(0, 0), 0.6))


# ------------------------------------------------------- arena furniture ---
def digit_flat(bm, ch, c, h, t, right=Vector((-1, 0, 0)), upv=Vector((0, -1, 0)), z=0.035):
    """Seven-segment digit lying on the floor, readable from the entrance (+Y)."""
    w = h * 0.55
    segs = {
        "a": ((0, h / 2), (w, t)), "g": ((0, 0), (w, t)), "d": ((0, -h / 2), (w, t)),
        "f": ((-w / 2, h / 4), (t, h / 2)), "b": ((w / 2, h / 4), (t, h / 2)),
        "e": ((-w / 2, -h / 4), (t, h / 2)), "c": ((w / 2, -h / 4), (t, h / 2)),
    }
    cc = Vector((c[0], c[1], z))
    for s in SEG7[ch]:
        (x, y), (sx, sy) = segs[s]
        p = cc + right * x + upv * y
        hx_, hy_ = sx / 2, sy / 2
        q = [p - right * hx_ - upv * hy_, p + right * hx_ - upv * hy_, p + right * hx_ + upv * hy_, p - right * hx_ + upv * hy_]
        poly(bm, [(v.x, v.y, z) for v in q], (1, 1, 1))


def digit_wall(bm, ch, c, h, t, depth=0.4):
    """Seven-segment digit standing up, facing -Y (readable from inside the arena)."""
    w = h * 0.55
    segs = {
        "a": ((0, h / 2), (w, t)), "g": ((0, 0), (w, t)), "d": ((0, -h / 2), (w, t)),
        "f": ((-w / 2, h / 4), (t, h / 2)), "b": ((w / 2, h / 4), (t, h / 2)),
        "e": ((-w / 2, -h / 4), (t, h / 2)), "c": ((w / 2, -h / 4), (t, h / 2)),
    }
    for s in SEG7[ch]:
        (x, z), (sx, sz) = segs[s]
        box(bm, Vector(c) + Vector((x, 0, z)), (sx, depth, sz), (1, 1, 1))


def number_flat(m, zone, c, h, hexc):
    s = str(zone)
    gap = h * 0.75
    x0 = (len(s) - 1) * gap / 2
    for i, ch in enumerate(s):
        digit_flat(m.glow(hexc), ch, (c[0] + x0 - i * gap, c[1]), h, h * 0.16)


def number_wall(m, zone, c, h, hexc):
    s = str(zone)
    gap = h * 0.75
    x0 = -(len(s) - 1) * gap / 2
    for i, ch in enumerate(s):
        digit_wall(m.glow(hexc), ch, Vector(c) + Vector((x0 + i * gap, 0, 0)), h, h * 0.16)


def emblem(m, zone, glow, glow2=None, r=9.0):
    """Centre medallion: double neon ring, ticks and the zone number on the floor."""
    glow2 = glow2 or glow
    disc(m.tex, (0, 0), r + 2.2, hx("#17141F"), z=0.012, seg=48)
    ring_flat(m.tex, (0, 0), r + 2.2, r + 2.8, z=0.014, seg=48, col=hx("#3A3346"))
    ring_flat(m.glow(glow), (0, 0), r - 0.35, r, seg=64)
    ring_flat(m.glow(glow2), (0, 0), r - 1.6, r - 1.25, seg=64)
    for k in range(24):
        a = 2 * math.pi * k / 24
        L = 1.2 if k % 3 == 0 else 0.6
        p0 = (math.cos(a) * (r + 0.4), math.sin(a) * (r + 0.4))
        p1 = (math.cos(a) * (r + 0.4 + L), math.sin(a) * (r + 0.4 + L))
        strip(m.glow(glow2), [p0, p1], 0.22, (1, 1, 1), z=0.035)
    number_flat(m, zone, (0, 0), r * 0.85, glow)


def unit_zone_outline(m, glow, d=33.5, dash=3.0, gap=1.6, w=0.3):
    """Dashed neon square around the unit area; outside it, by the entrance, is safe."""
    for side in range(4):
        L = 2 * d
        t = -d
        while t < d - 0.1:
            t1 = min(t + dash, d)
            if side == 0:
                pts = [(t, -d), (t1, -d)]
            elif side == 1:
                pts = [(t, d), (t1, d)]
            elif side == 2:
                pts = [(-d, t), (-d, t1)]
            else:
                pts = [(d, t), (d, t1)]
            strip(m.glow(glow), pts, w, (1, 1, 1), z=0.03)
            t = t1 + gap
    for sx in (-1, 1):
        for sy in (-1, 1):
            disc(m.glow(glow), (sx * d, sy * d), 0.7, (1, 1, 1), z=0.035, seg=10)


def entrance_pad(m, glow, y=41.5):
    """Spawn medallion at the entrance plus chevrons pointing into the arena."""
    ring_flat(m.glow(glow), (0, y), 2.6, 3.0, seg=36)
    ring_flat(m.glow(glow), (0, y), 1.2, 1.45, seg=24)
    for k in range(3):
        yy = y - 5 - k * 2.2
        strip(m.glow(glow), [(-1.6, yy + 1.0), (0, yy), (1.6, yy + 1.0)], 0.35, (1, 1, 1), z=0.03)


def edge_trim(m, c1, c2, w=1.2, half=None, n=36):
    """Two-tone trim band around the inner edge of the floor (raised 0.02)."""
    h = half or m.half
    s = 2 * h / n
    for k in range(n):
        c = c1 if k % 2 == 0 else c2
        a, b = -h + k * s, -h + (k + 1) * s
        for pts in (
            [(a, -h, 0.02), (b, -h, 0.02), (b, -h + w, 0.02), (a, -h + w, 0.02)],
            [(a, h - w, 0.02), (b, h - w, 0.02), (b, h, 0.02), (a, h, 0.02)],
            [(-h, a, 0.02), (-h + w, a, 0.02), (-h + w, b, 0.02), (-h, b, 0.02)],
            [(h - w, a, 0.02), (h, a, 0.02), (h, b, 0.02), (h - w, b, 0.02)],
        ):
            poly(m.tex, pts, c)


def walls(m, h, colfn, inner=45.5, thick=2.0, seg=10, skip=None, z0=-1.0, cap_col=None):
    """Perimeter wall made of segments (each its own colour). colfn(side, k, z) -> sRGB."""
    L = 2 * (inner + thick)
    s = L / seg
    for side in range(4):
        for k in range(seg):
            t = -inner - thick + (k + 0.5) * s
            if side == 0:
                c, sz = (t, -inner - thick / 2), (s, thick, h - z0)
            elif side == 1:
                c, sz = (t, inner + thick / 2), (s, thick, h - z0)
            elif side == 2:
                c, sz = (-inner - thick / 2, t), (thick, s, h - z0)
            else:
                c, sz = (inner + thick / 2, t), (thick, s, h - z0)
            if skip and skip(side, c):
                continue
            col = (lambda co, side=side, k=k: colfn(side, k, co.z))
            box(m.rim, (c[0], c[1], (h + z0) / 2), sz, col)
            if cap_col is not None:
                box(m.rim, (c[0], c[1], h + 0.25), (sz[0] + 0.3, sz[1] + 0.3, 0.5), cap_col)


def gate_skip(side, c, w=9.0):
    return side == 1 and abs(c[0]) < w


def gate(m, zone, frame_col, frame_col2, glow, y=47.0, w=8.0, h=14.0, r=0.9, vortex=None):
    """Entrance arch behind the spawn with the zone number facing into the arena."""
    pts = [Vector((-w, y, -0.5)), Vector((-w, y, h * 0.55))]
    n = 28
    for k in range(n + 1):
        a = math.pi - math.pi * k / n
        pts.append(Vector((math.cos(a) * w, y, h * 0.55 + math.sin(a) * w * 0.95)))
    pts += [Vector((w, y, h * 0.55)), Vector((w, y, -0.5))]
    tube(m.rim, pts, r, lambda t: mix(frame_col, frame_col2, 0.5 + 0.5 * math.sin(t * 26)), seg=10)
    inner = [Vector((p.x * (w - r) / w, y - r * 0.8, p.z if p.z < h * 0.55 else h * 0.55 + (p.z - h * 0.55) * (w - r) / w)) for p in pts]
    tube(m.glow(glow), inner, 0.12, (1, 1, 1), seg=5, cap=False)
    for sx in (-1, 1):
        box(m.rim, (sx * w, y, 0.2), (r * 3.2, r * 3.2, 1.4), shade(frame_col, 0.8))
        box(m.rim, (sx * w, y, h * 0.55 + 0.2), (r * 2.8, r * 2.8, 0.8), shade(frame_col2, 0.9))
        ball(m.glow(glow), (sx * w, y - r * 1.2, h * 0.55 + 1.2), 0.55, (1, 1, 1), sub=1)
    top = h * 0.55 + w * 0.95
    box(m.rim, (0, y, top + 1.6), (6.4, 1.6, 4.4), shade(frame_col, 0.75))
    box(m.rim, (0, y - 0.55, top + 1.6), (5.6, 0.6, 3.6), hx("#15131C"))
    number_wall(m, zone, (0, y - 0.95, top + 1.6), 2.8, glow)
    if vortex:
        # back "door" of the gate: a glowing film so the gate reads as the way home
        lay_pts = [Vector((p.x * 0.92, y + 0.3, max(0.05, p.z))) for p in pts[1:-1]]
        bm = m.glass(vortex, 0.45)
        lay = K.col_layer(bm)
        cv = bm.verts.new(Vector((0, y + 0.3, h * 0.45)))
        ring = [bm.verts.new(p) for p in lay_pts]
        for v in ring + [cv]:
            v[lay] = (1, 1, 1, 1)
        for i in range(len(ring) - 1):
            bm.faces.new((cv, ring[i + 1], ring[i]))
    return top


def backdrop(m, colfn, d=82.0, h=42.0, sides=(0, 2, 3), seg=8, thick=3.0):
    """Giant room walls far behind the arena (the player is a tiny mold in a huge world).
    sides: 0 = back (-Y), 1 = entrance side (+Y), 2 = -X, 3 = +X. colfn(side, k, co)."""
    L = 2 * d
    s = L / seg
    for side in sides:
        for k in range(seg):
            t = -d + (k + 0.5) * s
            if side == 0:
                c, sz = (t, -d), (s, thick, h)
            elif side == 1:
                c, sz = (t, d), (s, thick, h)
            elif side == 2:
                c, sz = (-d, t), (thick, s, h)
            else:
                c, sz = (d, t), (thick, s, h)
            box(m.rim, (c[0], c[1], h / 2 - 1), sz, (lambda co, side=side, k=k: colfn(side, k, co)))
    outer_ground(m, (lambda co: colfn(-1, 0, co)), d)


def outer_ground(m, col, d=82.0, h=HALF, top=-0.02):
    """Ground ring between the floor edge and the backdrop (flush with the floor)."""
    w = d - h
    for c, sz in (((0, -(h + w / 2)), (2 * d, w, 1)), ((0, h + w / 2), (2 * d, w, 1)),
                  ((-(h + w / 2), 0), (w, 2 * h, 1)), ((h + w / 2, 0), (w, 2 * h, 1))):
        box(m.rim, (c[0], c[1], top - 0.5), sz, col)


def rim_spots(rnd, n, rmin=48.0, rmax=62.0, avoid_gate=11.0, avoid=()):
    """Random spots in the square ring outside the walls (Chebyshev distance)."""
    out = []
    tries = 0
    while len(out) < n and tries < n * 60:
        tries += 1
        x, y = rnd.uniform(-rmax, rmax), rnd.uniform(-rmax, rmax)
        d = max(abs(x), abs(y))
        if d < rmin or d > rmax:
            continue
        if y > 0 and abs(x) < avoid_gate:
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < r * r for a, b, r in avoid):
            continue
        out.append((x, y))
    return out


def corners(d=56.0):
    return [(-d, -d), (d, -d), (-d, d), (d, d)]


def lamp(m, c, h, glow, pole=hx("#3A3F4A"), head=None, r=0.9):
    x, y = c
    cyl(m.rim, (x, y, -0.5), 0.35, h + 0.5, pole, seg=8)
    cyl(m.rim, (x, y, -0.5), 0.9, 0.9, shade(pole, 0.8), seg=8)
    cyl(m.rim, (x, y, h), r * 1.1, 0.4, head or shade(pole, 1.2), seg=10)
    ball(m.glow(glow), (x, y, h - 0.2), r, (1, 1, 1), sub=1, sz=0.8)


def motes(m, hexc, n, seed, rmin=46.0, rmax=64.0, zmin=3.0, zmax=22.0, rad=(0.18, 0.45)):
    rnd = random.Random(seed)
    for x, y in rim_spots(rnd, n, rmin, rmax, avoid_gate=0):
        ball(m.glow(hexc), (x, y, rnd.uniform(zmin, zmax)), rnd.uniform(*rad), (1, 1, 1), sub=0)


def mold_growth(m, c, r, seed, base=hx("#5FBF3A"), tip=hx("#C8FF5A"), glow="B6FF3B", spikes=6, z=0.0):
    """Our mold taking over the scenery: fuzzy lumps, spore stalks with glowing heads."""
    rnd = random.Random(seed)
    x, y = c
    for k in range(4):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0, r * 0.6)
        rr = r * rnd.uniform(0.35, 0.6)
        lump(m.rim, (x + math.cos(a) * d, y + math.sin(a) * d, z), rr,
             (lambda co, zz=z, rr=rr: mix(shade(base, 0.7), tip, clamp((co.z - zz) / (rr * 1.2)) * 0.8 + 0.1 * fbm(co * 2.0, 2, seed))),
             seed=seed + k, sz=0.8, sub=1, amp=0.25, freq=2.0)
    for k in range(spikes):
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(0, r * 0.7)
        h = r * rnd.uniform(0.8, 1.6)
        bx, by = x + math.cos(a) * d, y + math.sin(a) * d
        lean = Vector((rnd.uniform(-0.25, 0.25), rnd.uniform(-0.25, 0.25), 1)).normalized()
        cyl(m.rim, (bx, by, z), r * 0.07, h, shade(base, 0.9), seg=5, r2=r * 0.04, axis=lean)
        top = Vector((bx, by, z)) + lean * h
        ball(m.glow(glow), top, r * rnd.uniform(0.12, 0.2), (1, 1, 1), sub=1)


def crate(m, c, s, col, rz=0.0, band=None):
    x, y, z = c
    box(m.rim, (x, y, z + s / 2), (s, s, s), lambda co: shade(col, 1 + 0.1 * math.sin(co.z * 4 + co.x * 2)), rz=rz)
    b = band or shade(col, 0.6)
    for zz in (0.12, 0.88):
        box(m.rim, (x, y, z + s * zz), (s * 1.04, s * 1.04, s * 0.1), b, rz=rz)


def barrel(m, c, r, h, col, band=hx("#3A3F4A"), seg=14, top=None):
    x, y, z = c
    lathe(m.rim, [(r * 0.9, 0), (r, h * 0.25), (r * 1.06, h * 0.5), (r, h * 0.75), (r * 0.9, h)], (x, y, z), seg=seg, col=col)
    for zz in (0.18, 0.82):
        cyl(m.rim, (x, y, z + h * zz - 0.08), r * (1.06 if zz == 0.5 else 1.02), 0.16, band, seg=seg)
    if top:
        disc(m.rim, (x, y), r * 0.85, top, z=z + h + 0.01, seg=seg)


def bubbles(m, hexc, alpha, n, seed, center, spread, zr=(1, 12), rr=(0.4, 1.4)):
    rnd = random.Random(seed)
    for _ in range(n):
        p = (center[0] + rnd.uniform(-spread, spread), center[1] + rnd.uniform(-spread, spread), rnd.uniform(*zr))
        ball(m.glass(hexc, alpha), p, rnd.uniform(*rr), (1, 1, 1), sub=1)


def noise_col(c1, c2, scale=0.15, seed=0, k=1.0):
    return lambda co: mix(c1, c2, clamp(0.5 + k * fbm(co * scale, 3, seed)))
