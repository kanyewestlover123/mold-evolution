"""Find (and fix) flicker in the S19 zone models: two surfaces lying exactly on top of each other.

Roblox draws two faces in the same spot by fighting over which one is in front, so when they
look different (colour, material, see-through, studs) the spot flickers as the camera moves
(roblox-map checklist, pre-S24 finding S19-5).

A pair counts when, inside one model:
  * the two faces point the same way and lie in the same plane (within PLANE_EPS studs),
  * they overlap by more than MIN_AREA square studs,
  * the two pieces move together (same animation group, or both still),
  * and the faces would look different (see `look`).

`find(pieces)` lists the pairs; `fix(pieces)` nudges the smaller piece of each pair outward by
a hair (`nudge`) so it sits clearly in front, and repeats until nothing is left.
Used by tools/s19_zone_models.py (fix, then build) and runnable on its own as a report:
    python tools/s19_flicker.py            # report on assets/s19/zones.json
tools/s19_test.luau checks the shipped ZoneArtData.lua the same way.
"""
import math

# roblox-map's P10 counts faces within 0.06 studs as the same plane. Models are placed as small
# as 0.68x (Config.ZoneArt landmark Scale), so 0.09 here stays over 0.06 once placed.
PLANE_EPS = 0.09     # studs: faces closer than this count as the same plane
MIN_AREA = 0.01      # square studs: smaller overlaps don't show
NUDGE_MIN = 0.1      # studs: smallest nudge (small props); must be more than PLANE_EPS
NUDGE_MAX = 0.25     # studs: biggest nudge (huge landmarks, seen from far away)
NUDGE_PER_STUD = 0.002  # nudge grows with the bigger piece's size: 0.002 x its longest side


def rot_matrix(r):
    rx, ry, rz = r
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    X = ((1, 0, 0), (0, cx, -sx), (0, sx, cx))
    Y = ((cy, 0, sy), (0, 1, 0), (-sy, 0, cy))
    Zm = ((cz, -sz, 0), (sz, cz, 0), (0, 0, 1))

    def mul(a, b):
        return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))
    return mul(mul(X, Y), Zm)


def material(flags):
    """Same order as ZoneArt.newPart: water, bubble, glass, ice, else plastic."""
    for f in 'wbgi':
        if f in flags:
            return f
    return 'p'


def surface(flags, axis, sign):
    """Which Roblox surface a face shows: top studs, bottom inlets, sides smooth."""
    smooth = 's' in flags or material(flags) in 'wbg'
    if axis == 1 and not smooth:
        return 'studs' if sign > 0 else 'inlet'
    return 'smooth'


def look(piece, axis, sign):
    return (tuple(piece['c']), material(piece['f']), surface(piece['f'], axis, sign))


def faces(piece):
    # ZoneArtData.lua keeps 3 decimals (tools/s19_export_zones.py), so check what actually ships
    R = rot_matrix([round(v, 3) for v in piece['r']])
    col = [tuple(R[i][a] for i in range(3)) for a in range(3)]
    h = [v / 2 for v in piece['s']]
    p = piece['p']
    out = []
    for a in range(3):
        for sign in (-1, 1):
            n = tuple(sign * c for c in col[a])
            centre = tuple(p[i] + n[i] * h[a] for i in range(3))
            j, k = [b for b in range(3) if b != a]
            corners = []
            for sj, sk in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                corners.append(tuple(centre[i] + sj * h[j] * col[j][i] + sk * h[k] * col[k][i] for i in range(3)))
            out.append({'axis': a, 'sign': sign, 'n': n, 'd': sum(n[i] * centre[i] for i in range(3)),
                        'corners': corners})
    return out


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _basis(n):
    ref = (1, 0, 0) if abs(n[0]) < 0.9 else (0, 1, 0)
    u = (n[1] * ref[2] - n[2] * ref[1], n[2] * ref[0] - n[0] * ref[2], n[0] * ref[1] - n[1] * ref[0])
    L = math.sqrt(_dot(u, u))
    u = tuple(c / L for c in u)
    v = (n[1] * u[2] - n[2] * u[1], n[2] * u[0] - n[0] * u[2], n[0] * u[1] - n[1] * u[0])
    return u, v


def _area(poly):
    s = 0.0
    for i in range(len(poly)):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % len(poly)]
        s += x1 * y2 - x2 * y1
    return s / 2


def _clip(subject, clipper):
    """Sutherland-Hodgman: the overlap of two convex polygons (counter-clockwise)."""
    out = subject
    for i in range(len(clipper)):
        if not out:
            break
        a, b = clipper[i], clipper[(i + 1) % len(clipper)]

        def inside(p):
            return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]) >= -1e-9

        def cross(p, q):
            dx1, dy1 = q[0] - p[0], q[1] - p[1]
            dx2, dy2 = b[0] - a[0], b[1] - a[1]
            den = dx1 * dy2 - dy1 * dx2
            if abs(den) < 1e-12:
                return q
            t = ((a[0] - p[0]) * dy2 - (a[1] - p[1]) * dx2) / den
            return (p[0] + t * dx1, p[1] + t * dy1)
        inp, out = out, []
        for k in range(len(inp)):
            cur, prev = inp[k], inp[k - 1]
            if inside(cur):
                if not inside(prev):
                    out.append(cross(prev, cur))
                out.append(cur)
            elif inside(prev):
                out.append(cross(prev, cur))
    return out


def overlap(fa, fb):
    u, v = _basis(fa['n'])

    def flat(face):
        poly = [(_dot(c, u), _dot(c, v)) for c in face['corners']]
        return poly if _area(poly) > 0 else poly[::-1]
    poly = _clip(flat(fa), flat(fb))
    return abs(_area(poly)) if len(poly) >= 3 else 0.0


def find(pieces):
    """Every flickering pair in one model: (index a, face a, index b, face b, overlap area)."""
    fs = [faces(p) for p in pieces]
    hits = []
    for a in range(len(pieces)):
        for b in range(a + 1, len(pieces)):
            if pieces[a].get('g') != pieces[b].get('g'):
                continue
            for fa in fs[a]:
                for fb in fs[b]:
                    if _dot(fa['n'], fb['n']) < 1 - 1e-4 or abs(fa['d'] - fb['d']) > PLANE_EPS:
                        continue
                    if look(pieces[a], fa['axis'], fa['sign']) == look(pieces[b], fb['axis'], fb['sign']):
                        continue
                    area = overlap(fa, fb)
                    if area > MIN_AREA:
                        hits.append((a, fa, b, fb, area))
    return hits


def face_clashes(pieces, i, axis, sign):
    """Does this one face of piece i flicker against any other piece?"""
    p = pieces[i]
    fa = [f for f in faces(p) if f['axis'] == axis and f['sign'] == sign][0]
    la = look(p, axis, sign)
    for j, q in enumerate(pieces):
        if j == i or q.get('g') != p.get('g'):
            continue
        for fb in faces(q):
            if _dot(fa['n'], fb['n']) < 1 - 1e-4 or abs(fa['d'] - fb['d']) > PLANE_EPS:
                continue
            if la != look(q, fb['axis'], fb['sign']) and overlap(fa, fb) > MIN_AREA:
                return True
    return False


def _move_face(p, axis, n, amount):
    """Move one face along its outward normal n by amount (negative = inward)."""
    s = list(p['s'])
    s[axis] = round(s[axis] + amount, 3)
    p['s'] = s
    p['p'] = [round(p['p'][j] + n[j] * amount / 2, 3) for j in range(3)]


def nudge(big, small):
    return min(NUDGE_MAX, max(NUDGE_MIN, NUDGE_PER_STUD * max(big['s'] + small['s'])))


def fix(pieces, rounds=6):
    """Stop every flickering pair by moving faces a hair. Returns the moves made.

    The faces that fight form little clusters (e.g. the seven slabs of a stepped roof all end in
    one plane). Each cluster is coloured like a map: the biggest piece stays put (layer 0) and
    every other piece takes the lowest layer none of its rivals has, so neighbours that look
    different always end up at least one nudge apart, and most pieces move one nudge at most.
    A face is pushed out, unless out would land on another face: then it is pulled in instead.
    """
    moves = []
    vol = [p['s'][0] * p['s'][1] * p['s'][2] for p in pieces]
    for _ in range(rounds):
        hits = find(pieces)
        if not hits:
            return moves
        rivals = {}
        face_of = {}
        for a, fa, b, fb, _area_ in hits:
            ka, kb = (a, fa['axis'], fa['sign']), (b, fb['axis'], fb['sign'])
            face_of[ka], face_of[kb] = fa, fb
            rivals.setdefault(ka, set()).add(kb)
            rivals.setdefault(kb, set()).add(ka)
        seen = set()
        for start in sorted(rivals):
            if start in seen:
                continue
            cluster, todo = [], [start]
            seen.add(start)
            while todo:
                k = todo.pop()
                cluster.append(k)
                for r in rivals[k]:
                    if r not in seen:
                        seen.add(r)
                        todo.append(r)
            # biggest piece first (it stays), ties by the order the pieces were authored
            cluster.sort(key=lambda k: (-vol[k[0]], k[0]))
            d = max(nudge(pieces[k[0]], pieces[k[0]]) for k in cluster)
            layer = {}
            for k in cluster:
                used = {layer[r] for r in rivals[k] if r in layer}
                n = 0
                while n in used:
                    n += 1
                layer[k] = n
                if n == 0:
                    continue
                i, axis, sign = k
                f = face_of[k]
                p = pieces[i]
                before = (p['s'], p['p'])
                # out first (the detail sits proud). If that lands on yet another face, try in
                # (when the piece is thick enough), so a small piece isn't pushed out twice.
                amount = n * d
                _move_face(p, axis, f['n'], amount)
                if face_clashes(pieces, i, axis, sign) and before[0][axis] > amount + 0.2:
                    p['s'], p['p'] = before
                    _move_face(p, axis, f['n'], -amount)
                    if face_clashes(pieces, i, axis, sign):
                        p['s'], p['p'] = before
                        _move_face(p, axis, f['n'], amount)  # next round sorts it out
                    else:
                        amount = -amount
                moves.append((i, axis, sign, amount))
    if find(pieces):
        raise RuntimeError('flicker left after %d rounds' % rounds)
    return moves


if __name__ == '__main__':
    import json
    import sys
    from pathlib import Path
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'assets/s19/zones.json'
    data = json.loads(path.read_text())
    bad = 0
    for name, m in data.items():
        hits = find(m['pieces'])
        if hits:
            bad += 1
            ex = ', '.join(sorted({'%s/%s' % (m['pieces'][a]['n'], m['pieces'][b]['n']) for a, _, b, _, _ in hits})[:4])
            print('%-18s zone %2d  %3d pairs  %s' % (name, m['zone'], len(hits), ex))
    print('models with flicker: %d of %d' % (bad, len(data)))
