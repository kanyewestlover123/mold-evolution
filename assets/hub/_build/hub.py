# hub.py - hub set pieces (WorldService places each with its bottom on the ground and no
# rotation, so the model's LookVector points to world -Z).
#   hub_mold_shop       giant storefront facade BEHIND the 20 mold stands; it faces +Z
#                       (toward spawn), so it is authored facing Blender +Y.
#   hub_egg_area        hatchery nest plaza under the 3 egg pedestals (symmetric)
#   hub_fuse_station    5-into-1 fusion machine with gold and rainbow output
#   hub_rebirth_station rebirth ring portal with rising energy
#   hub_vip_area        gold VIP gate with velvet ropes and a red carpet
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/hub/_build --module hub --out <dir> --tex 1024 --budget 16000

import math
import os
import random
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "spore", "_build"))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "egg", "_build"))
import moldkit as K  # noqa: E402
from moldkit import hx, mix, shade, sstep, fbm, ridge, cells  # noqa: E402
from designs_rest import fib_dirs, puffs, orbit_points, drip, crown, snowflake  # noqa: E402
from spores_a import float_spores, sporangium  # noqa: E402
from eggs import egg_bm  # noqa: E402

UP = Vector((0, 0, 1))
FWD = Vector((0, -1, 0))
BACK = Vector((0, 1, 0))
RAINBOW = ["FF3B3B", "FF9A1F", "FFE53B", "4DFF6A", "36D6FF", "5B6BFF", "C04DFF"]

# block letters on a 3x5 grid (for signs). '#' = filled cell
FONT = {
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"], "O": ["###", "#.#", "#.#", "#.#", "###"],
    "L": ["#..", "#..", "#..", "#..", "###"], "D": ["##.", "#.#", "#.#", "#.#", "##."],
    "S": ["###", "#..", "###", "..#", "###"], "H": ["#.#", "#.#", "###", "#.#", "#.#"],
    "P": ["###", "#.#", "###", "#..", "#.."], "V": ["#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
    "I": ["###", ".#.", ".#.", ".#.", "###"], "F": ["###", "#..", "##.", "#..", "#.."],
    "U": ["#.#", "#.#", "#.#", "#.#", "###"], "E": ["###", "#..", "##.", "#..", "###"],
    "R": ["##.", "#.#", "##.", "#.#", "#.#"], "B": ["##.", "#.#", "###", "#.#", "##."],
    "T": ["###", ".#.", ".#.", ".#.", ".#."], "G": ["###", "#..", "#.#", "#.#", "###"],
    "A": [".#.", "#.#", "###", "#.#", "#.#"], "C": ["###", "#..", "#..", "#..", "###"],
    "Y": ["#.#", "#.#", ".#.", ".#.", ".#."], "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#"],
    " ": ["...", "...", "...", "...", "..."],
}


def text(bm, s, c, cell, depth, facing=FWD):
    """Block letters centred at c on the XZ plane, pushed out toward `facing` (+-Y)."""
    sgn = 1 if facing.y > 0 else -1
    widths = [len(FONT[ch][0]) for ch in s]
    total = sum(widths) + len(s) - 1
    x0 = 0
    for ch, w in zip(s, widths):
        for r, row in enumerate(FONT[ch]):
            for k, cc in enumerate(row):
                if cc != "#":
                    continue
                x = (x0 + k - (total - 1) / 2) * cell
                if sgn > 0:
                    x = -x  # read correctly when seen from +Y
                z = (2 - r) * cell
                K.add_box(bm, Matrix.Translation(c + Vector((x, 0, z))) @ Matrix.Diagonal((cell * 0.96, depth, cell * 0.96, 1)))
        x0 += w + 1


def motes(m, hexc, n, center, radius, seed, rmin, rmax, floor=0.8):
    """Floating glow motes, never below `floor` (keeps the model's bottom on the ground)."""
    rnd = random.Random(seed)
    c = Vector(center)
    for d in fib_dirs(n * 2, seed, 0.2):
        p = c + d * radius * (0.85 + 0.3 * rnd.random())
        if p.z < floor:
            continue
        K.add_ico(m.glow(hexc), Matrix.Translation(p), 1, rmin + (rmax - rmin) * rnd.random())


def new(hid, seed, size):
    m = K.Mold(hid, seed)
    m.size = size
    m.budget = 16000
    m.detail = {"scale": 4.0, "strength": 0.15, "speck": "#FFFFFF", "speck_scale": 30.0, "speck_amt": 0.04}
    return m


# =================================================================== SHOP ===
def hub_mold_shop():
    m = new("hub_mold_shop", 7701, 206.0)
    m.views = (("front", Vector((-0.2, 1.0, 0.35))), ("back", Vector((0.5, -1.0, 0.4))))
    m.cam_dist = 0.75
    wall1, wall2, trim, awn1, awn2 = hx("#3A2A4A"), hx("#5A3E6E"), hx("#FFC21A"), hx("#7CFF6B"), hx("#FFFFFF")
    W, H = 100.0, 16.0
    # main facade wall with a stepped top
    K.add_box(m.tex, Matrix.Translation((0, -1.5, H / 2)) @ Matrix.Diagonal((W * 2, 3.0, H, 1)), color=wall1)
    K.add_box(m.tex, Matrix.Translation((0, -1.5, H + 1.5)) @ Matrix.Diagonal((W * 1.3, 3.0, 3.0, 1)), color=wall2)
    K.add_box(m.tex, Matrix.Translation((0, -1.5, H + 4.5)) @ Matrix.Diagonal((W * 0.6, 3.0, 3.5, 1)), color=wall1)
    for z, w in ((0.6, W * 2), (H, W * 2), (H + 3.0, W * 1.3), (H + 6.25, W * 0.6)):
        K.add_box(m.tex, Matrix.Translation((0, 0.05, z)) @ Matrix.Diagonal((w, 0.4, 0.5, 1)), color=trim)
    # 20 glowing alcoves behind each stand (stands are 10 studs apart, x = -95..95)
    for i in range(20):
        x = -95 + i * 10
        K.add_box(m.tex, Matrix.Translation((x, 0.1, 6.5)) @ Matrix.Diagonal((7.0, 0.3, 9.0, 1)), color=shade(wall1, 0.6))
        K.ring_tube(m.glow(("7CFF6B", "4DE6FF", "FF4DD2", "FFE14D")[i // 5]), Vector((x, 0.3, 9.0)), BACK, 2.6, 0.12, 32, 5)
        K.add_box(m.tex, Matrix.Translation((x, 0.35, 2.2)) @ Matrix.Diagonal((7.4, 0.5, 0.4, 1)), color=trim)
        # tier gem above each alcove (4 tiers of 5 molds)
        K.crystal(m.glow(("7CFF6B", "4DE6FF", "FF4DD2", "FFE14D")[i // 5]), Vector((x, 0.5, 11.6)), UP, 1.6, 0.45, seg=6)
    # striped scalloped awning across the whole front
    for k in range(52):
        x = -W + (k + 0.5) * (2 * W / 52)
        col = awn1 if k % 2 == 0 else awn2
        K.add_box(m.tex, Matrix.Translation((x, 2.2, H - 0.4)) @ Matrix.Rotation(-0.45, 4, "X") @ Matrix.Diagonal((2 * W / 52, 4.8, 0.2, 1)), color=col)
        K.add_uvs(m.tex, Matrix.Translation((x, 4.25, H - 1.45)) @ Matrix.Diagonal((1.0, 0.35, 0.6, 1)), 12, 6, 1.9, color=col)
    # giant sign MOLD SHOP with glow
    K.add_box(m.tex, Matrix.Translation((0, 0.3, H + 4.5)) @ Matrix.Diagonal((58, 0.6, 5.2, 1)), color=hx("#141018"))
    text(m.glow("7CFF6B"), "MOLD SHOP", Vector((0, 0.75, H + 4.5)), 1.0, 0.4, facing=BACK)
    for s in (-1, 1):
        K.add_ico(m.glow("FFE14D"), Matrix.Translation((s * 31, 0.9, H + 4.5)), 2, 1.3)
    # giant mold mascot blobs on the roof corners
    for s in (-1, 1):
        c = Vector((s * 88, -1.5, H + 4.5))
        b = K.blob(r=4.0, sz=0.85, sub=3, amp=0.08, seed=7702 + s)
        for v in b.verts:
            v.co += c
        K.paint(b, lambda co, n: mix(hx("#3FAE5A"), hx("#8FE08A"), sstep(-0.3, 0.5, fbm(co * 0.5, 3, 2))))
        K.merge_into(m.tex, b)
        b.free()
        for e in (-1, 1):
            K.add_uvs(m.tex, Matrix.Translation(c + Vector((e * 1.4, 3.3, 0.8))), 14, 8, 1.1, color=K.WHITE)
            K.add_uvs(m.tex, Matrix.Translation(c + Vector((e * 1.4, 4.2, 0.8))), 12, 6, 0.6, color=K.INK)
        for k in range(8):
            a = 2 * math.pi * k / 8
            top = c + Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, 3.0 + 1.5 * (k % 2)))
            K.add_tube(m.tex, [c + Vector((math.cos(a) * 2, math.sin(a) * 2, 2.5)), top], [0.25, 0.18], 6, color=lambda t: hx("#E0F5C8"), point_end=False)
            K.add_ico(m.glow("B6FF8F"), Matrix.Translation(top), 1, 0.6)
    # pillars with spore lamps between every 5 stands
    for k in range(5):
        x = -100 + k * 50
        K.add_box(m.tex, Matrix.Translation((x, 0.6, H / 2)) @ Matrix.Diagonal((2.2, 1.6, H, 1)), color=wall2)
        K.add_ico(m.glow("FFE14D"), Matrix.Translation((x, 1.8, H * 0.7)), 2, 0.9)
        K.add_uvs(m.glass("FFF3B0", 0.4), Matrix.Translation((x, 1.8, H * 0.7)), 16, 8, 1.3)
    # roof-line string lights
    for k in range(70):
        x = -W + k * (2 * W / 69)
        K.add_ico(m.glow(RAINBOW[k % 7]), Matrix.Translation((x, 0.4, H + 0.2 - 0.4 * abs(math.sin(k * 0.45)))), 1, 0.35)
    return m


# =============================================================== EGG AREA ===
def hub_egg_area():
    m = new("hub_egg_area", 7801, 46.0)
    m.views = (("front", Vector((0.25, -1.0, 0.7))), ("back", Vector((-0.4, 1.0, 0.6))))
    m.cam_dist = 1.5
    straw1, straw2, moss1, moss2 = hx("#C9A24A"), hx("#E8C878"), hx("#3E8E3A"), hx("#8BD45A")
    # mossy round plaza (the eggs stand on it) with a straw nest ring
    pl = K.blob(r=1.0, sx=21.0, sy=19.0, sz=0.3, sub=4, amp=0.0, seed=7802, seat=-0.05, seat_soft=0.0)
    K.paint(pl, lambda co, n: mix(moss1, moss2, sstep(-0.3, 0.5, fbm(co * 0.25, 3, 2))))
    K.merge_into(m.tex, pl)
    pl.free()
    rnd = random.Random(7803)
    for k in range(260):
        a = rnd.uniform(0, 2 * math.pi)
        rr = rnd.uniform(0.92, 1.08)
        p = Vector((math.cos(a) * 21.5 * rr, math.sin(a) * 19.5 * rr, 0.3 + rnd.random() * 1.2))
        d = Vector((math.cos(a + rnd.uniform(1.2, 1.9)), math.sin(a + rnd.uniform(1.2, 1.9)), rnd.uniform(-0.2, 0.3)))
        K.add_cone(m.tex, K.frame(p, d), 0.12, 0.08, rnd.uniform(2.0, 3.5), 4, color=mix(straw1, straw2, rnd.random()))
    # cracked giant eggshell halves + shell shards
    for s in (-1, 1):
        c = Vector((s * 17.0, -10.0, 0.3))
        shell = egg_bm(2.2, 1.35, sub=3, seed=7804 + s, z0=0.0)
        keep = [v for v in shell.verts if v.co.z > 0.4 + 0.5 * math.sin(math.atan2(v.co.y, v.co.x) * 7)]
        import bmesh
        bmesh.ops.delete(shell, geom=keep, context="VERTS")
        for v in shell.verts:
            v.co = Matrix.Rotation(s * 0.5, 3, "Y") @ v.co + c + UP * 1.5
        K.paint(shell, lambda co, n: hx("#F5EFE6"))
        K.merge_into(m.tex, shell)
        shell.free()
        K.add_ico(m.glow("B6FF8F"), Matrix.Translation(c + UP * 1.5), 2, 1.0)
    for k in range(18):
        a = rnd.uniform(0, 2 * math.pi)
        p = Vector((math.cos(a) * rnd.uniform(6, 18), math.sin(a) * rnd.uniform(6, 16), 0.4))
        K.add_uvs(m.tex, K.frame(p, Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1)), scale=(0.8, 0.6, 0.25)), 8, 4, 1.0, color=hx("#F5EFE6"))
    # glowing mushroom clusters + sporangia around the rim
    for k in range(14):
        a = 2 * math.pi * k / 14
        p = Vector((math.cos(a) * 18.5, math.sin(a) * 16.5, 0.3))
        if k % 2:
            h = 1.5 + (k % 3) * 0.6
            K.add_tube(m.tex, [p, p + UP * h], [0.25, 0.2], 8, color=lambda t: hx("#F2E8CC"), point_end=False)
            K.add_uvs(m.glow(("4DF2FF", "B06BFF", "7CFFB2")[k % 3]), Matrix.Translation(p + UP * h) @ Matrix.Diagonal((1, 1, 0.5, 1)), 14, 8, 1.0)
        else:
            sporangium(m.tex, p, UP, 2.5, hx("#E0F5C8"), moss2, r=0.15, hr=0.45)
    # glowing path stones toward the front edge
    for k in range(6):
        K.add_cone(m.tex, Matrix.Translation((math.sin(k) * 1.5, -19 + k * 2.5 - 6, 0.25)), 1.1, 1.0, 0.15, 10, color=hx("#9AA0A6"))
        K.ring_tube(m.glow("B6FF8F"), Vector((math.sin(k) * 1.5, -19 + k * 2.5 - 6, 0.42)), UP, 1.0, 0.06, 16, 4)
    motes(m, "D8FFC8", 30, (0, 0, 2.0), 16.0, 7805, 0.15, 0.3)
    return m


# =========================================================== FUSE STATION ===
def hub_fuse_station():
    m = new("hub_fuse_station", 7901, 14.0)
    metal1, metal2, gold, brass = hx("#3A3F5A"), hx("#8A90B0"), hx("#FFC21A"), hx("#C98A1A")
    # base platform
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0)), 6.5, 6.2, 0.5, 6, color=metal1, smooth=False)
    K.ring_tube(m.glow("FFD23F"), Vector((0, 0, 0.52)), UP, 6.0, 0.08, 6, 5)
    # central fusion chamber: glass dome over a cauldron
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.5)), 2.6, 3.0, 2.2, 32, color=lambda t: mix(metal1, metal2, t))
    K.ring_tube(m.tex, Vector((0, 0, 2.7)), UP, 3.0, 0.2, 32, 6, color=gold)
    K.add_uvs(m.glass("FFE9A0", 0.35), Matrix.Translation((0, 0, 2.7)) @ Matrix.Diagonal((1, 1, 1.1, 1)), 32, 16, 2.8)
    # swirling gold + rainbow energy inside
    for arm in range(6):
        pts = [Vector((math.cos(arm + t * 5) * 2.2 * (1 - t * 0.7), math.sin(arm + t * 5) * 2.2 * (1 - t * 0.7), 2.9 + t * 2.4)) for t in [i / 15 for i in range(16)]]
        K.add_tube(m.glow("FFD23F" if arm % 2 else RAINBOW[arm % 7]), pts, [0.12] * 16, 5)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation((0, 0, 3.3)), 2, 0.8)
    K.add_ico(m.glow("FFE14D"), Matrix.Translation((0, 0, 3.3)), 2, 1.1)
    # 5 input pods around (5 identical spores -> 1), with pipes into the chamber
    for k in range(5):
        a = 2 * math.pi * k / 5 + math.pi / 2 + math.pi
        p = Vector((math.cos(a) * 5.0, math.sin(a) * 5.0, 0.5))
        K.add_cone(m.tex, Matrix.Translation(p), 0.9, 0.8, 1.4, 16, color=lambda t: mix(metal1, metal2, t))
        K.add_uvs(m.glass("E6F7FF", 0.35), Matrix.Translation(p + UP * 2.4), 16, 8, 0.95)
        K.add_ico(m.glow("7CFF6B"), Matrix.Translation(p + UP * 2.4), 2, 0.45)
        K.ring_tube(m.glow("7CFF6B"), p + UP * 1.4, UP, 0.85, 0.06, 20, 4)
        K.add_tube(m.tex, [p + UP * 1.2, p * 0.7 + UP * 3.2, Vector((math.cos(a) * 2.6, math.sin(a) * 2.6, 3.4))], [0.25, 0.25, 0.25], 10, color=lambda t: brass, point_end=False)
        K.add_tube(m.glow("B6FF8F"), [p + UP * 1.2, p * 0.7 + UP * 3.2, Vector((math.cos(a) * 2.6, math.sin(a) * 2.6, 3.4))], [0.1] * 3, 5, point_end=False)
    # output crown: gold orb and rainbow orb floating above, halo rings
    out = Vector((0, 0, 7.6))
    K.add_ico(m.tex, Matrix.Translation(out + Vector((-1.2, 0, 0))), 2, 0.75, color=gold)
    K.add_ico(m.glow("FFF1A8"), Matrix.Translation(out + Vector((-1.2, -0.5, 0.3))), 1, 0.2)
    for b, hexc in enumerate(RAINBOW):
        K.ring_tube(m.glow(hexc), out + Vector((1.2, 0, 0)), FWD, 0.75 - b * 0.09, 0.05, 24, 4)
    K.ring_tube(m.glow("FFE36B"), out + UP * 0.2, UP, 2.6, 0.1, 48, 5)
    K.ring_tube(m.glow("FF4DD2"), out, Vector((0.2, 0.1, 1)), 3.2, 0.06, 48, 5)
    # big "5 > 1" arrows on the front plinth
    K.add_box(m.tex, Matrix.Translation((0, -5.3, 1.4)) @ Matrix.Diagonal((5.0, 0.6, 1.8, 1)), color=hx("#141018"))
    for k in range(5):
        K.add_ico(m.glow("7CFF6B"), Matrix.Translation((-2.0 + k * 0.4, -5.65, 1.4)), 1, 0.16)
    K.add_cone(m.glow("FFD23F"), K.frame(Vector((0.1, -5.65, 1.4)), Vector((1, 0, 0))), 0.4, 0.0, 0.7, 3)
    K.add_ico(m.glow("FFD23F"), Matrix.Translation((1.6, -5.65, 1.4)), 2, 0.45)
    for d in fib_dirs(14, 7902, 0.2):
        p = out + d * 4.0
        if p.z > 1:
            K.star_shape(m.glow("FFFFFF"), p, d, 0.35)
    motes(m, "FFE9A0", 24, (0, 0, 4.0), 6.0, 7903, 0.1, 0.2)
    return m


# ======================================================== REBIRTH STATION ===
def hub_rebirth_station():
    m = new("hub_rebirth_station", 8001, 15.0)
    stone1, stone2, gold = hx("#1E1436"), hx("#3A2A66"), hx("#FFC21A")
    # tiered circular dais
    for k, (r, h) in enumerate(((6.5, 0.4), (5.4, 0.4), (4.3, 0.4))):
        K.add_cone(m.tex, Matrix.Translation((0, 0, k * 0.4)), r, r * 0.98, h, 48, color=lambda t: mix(stone1, stone2, t))
        K.ring_tube(m.glow(("C04DFF", "FF4DD2", "FFE14D")[k]), Vector((0, 0, k * 0.4 + 0.41)), UP, r * 0.97, 0.06, 64, 4)
    # rune circle on top
    for k in range(16):
        a = 2 * math.pi * k / 16
        K.add_box(m.glow("FF9CF0"), Matrix.Translation((math.cos(a) * 3.4, math.sin(a) * 3.4, 1.22)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Diagonal((0.15, 0.6 if k % 2 else 0.3, 0.03, 1)))
    # the rebirth ring: big vertical gold ring with energy
    c = Vector((0, 0.5, 6.6))
    K.ring_tube(m.tex, c, FWD, 4.8, 0.45, 64, 10, color=gold)
    K.ring_tube(m.glow("FF4DD2"), c + FWD * 0.3, FWD, 4.3, 0.12, 64, 5)
    K.ring_tube(m.glow("C04DFF"), c + FWD * 0.3, FWD, 5.3, 0.1, 64, 5)
    K.add_uvs(m.glass("E6B8FF", 0.4), Matrix.Translation(c) @ Matrix.Diagonal((4.3, 0.08, 4.3, 1)), 32, 16, 1.0)
    for arm in range(7):
        pts = []
        for i in range(24):
            t = i / 23
            a = arm * 2 * math.pi / 7 - t * 4.0
            pts.append(c + Vector((math.cos(a) * 4.1 * (1 - t), -0.15, math.sin(a) * 4.1 * (1 - t))))
        K.add_tube(m.glow(RAINBOW[arm]), pts, [0.15 * (1 - 0.7 * i / 23) for i in range(24)], 5)
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation(c + FWD * 0.3), 2, 0.9)
    # ring supports: two clawed pillars
    for s in (-1, 1):
        b = Vector((s * 4.6, 0.5, 1.2))
        K.add_tube(m.tex, [b, b + Vector((s * 0.4, 0, 1.6)), c + Vector((s * 4.9, 0, -2.0))], [0.55, 0.45, 0.4], 10, color=lambda t: mix(stone2, gold, t), point_end=False)
    # rising rebirth arrows (chevrons) + spiral of light up through the ring
    for k in range(4):
        z = 2.0 + k * 2.2
        for s in (-1, 1):
            K.add_box(m.glow("FFE14D"), Matrix.Translation((s * 0.55, -0.6, z)) @ Matrix.Rotation(s * -0.8, 4, "Y") @ Matrix.Diagonal((1.4, 0.15, 0.3, 1)))
    sp = [Vector((math.cos(t * 8) * 1.4, math.sin(t * 8) * 1.4, 1.3 + t * 11)) for t in [i / 40 for i in range(41)]]
    K.add_tube(m.glow("FF9CF0"), sp, [0.08] * 41, 5)
    # crown of floating crystals above + phoenix-like wing fins of glass
    crown(m, c + UP * 5.0, 0.9, 1.1, spikes=8)
    for s in (-1, 1):
        for k in range(5):
            a = 0.3 + k * 0.22
            base = c + Vector((s * 4.9, 0.3, 0.5 + k * 0.6))
            d = Vector((s * math.cos(a), 0.2, math.sin(a)))
            K.add_cone(m.glass(("FF4DD2", "C04DFF", "FFB0F0")[k % 3], 0.55), K.frame(base, d, scale=(1, 0.25, 1)), 0.6, 0.0, 3.0 - k * 0.3, 8)
    for d in fib_dirs(18, 8002, 0.2):
        p = c + d * 6.5
        if p.z > 1:
            K.star_shape(m.glow("FFFFFF" if p.x > 0 else "FFE36B"), p, d, 0.4)
    motes(m, "F0C8FF", 30, c, 6.0, 8003, 0.1, 0.22)
    return m


# =============================================================== VIP AREA ===
def hub_vip_area():
    m = new("hub_vip_area", 8101, 16.0)
    gold, gold2, velvet, marble = hx("#FFC21A"), hx("#FFE38A"), hx("#B0102E"), hx("#F2ECF7")
    # marble floor + red carpet
    K.add_box(m.tex, Matrix.Translation((0, 0, 0.15)) @ Matrix.Diagonal((15.0, 10.0, 0.3, 1)), color=marble)
    K.add_box(m.tex, Matrix.Translation((0, -1.0, 0.32)) @ Matrix.Diagonal((3.4, 12.0, 0.05, 1)), color=velvet)
    for s in (-1, 1):
        K.add_box(m.tex, Matrix.Translation((s * 1.75, -1.0, 0.34)) @ Matrix.Diagonal((0.15, 12.0, 0.04, 1)), color=gold)
    # golden gate arch
    pts = [Vector((-4.2, 0, 0.3)), Vector((-4.2, 0, 6.0))] + [Vector((math.cos(math.pi - math.pi * k / 20) * 4.2, 0, 6.0 + math.sin(math.pi - math.pi * k / 20) * 2.6)) for k in range(21)] + [Vector((4.2, 0, 6.0)), Vector((4.2, 0, 0.3))]
    K.add_tube(m.tex, pts, [0.55] * len(pts), 12, color=lambda t: mix(gold, gold2, 0.5 + 0.5 * math.sin(t * 30)), cap_start=True, point_end=False)
    K.add_tube(m.glow("FFE36B"), [p + Vector((0, -0.5, 0)) for p in pts], [0.08] * len(pts), 5, cap_start=False, point_end=False)
    # VIP sign on top with a crown
    K.add_box(m.tex, Matrix.Translation((0, -0.2, 9.6)) @ Matrix.Diagonal((5.6, 0.6, 2.6, 1)), color=hx("#2A0F3A"))
    K.ring_tube(m.tex, Vector((0, -0.55, 9.6)), FWD, 1.0, 0.1, 4, 4, color=gold)
    text(m.glow("FFD23F"), "VIP", Vector((0, -0.6, 9.6)), 0.38, 0.25)
    crown(m, Vector((0, -0.2, 11.0)), 1.1, 1.4, spikes=10)
    # velvet rope stanchions along the carpet
    for s in (-1, 1):
        posts = [Vector((s * 2.4, y, 0.3)) for y in (-7.0, -4.5, -2.0)]
        for p in posts:
            K.add_cone(m.tex, Matrix.Translation(p), 0.25, 0.12, 1.6, 12, color=gold)
            K.add_ico(m.tex, Matrix.Translation(p + UP * 1.7), 1, 0.2, color=gold2)
        for a, b in zip(posts, posts[1:]):
            mid = (a + b) / 2 + UP * 1.0
            K.add_tube(m.tex, [a + UP * 1.5, mid, b + UP * 1.5], [0.09] * 3, 8, color=lambda t: velvet, point_end=False)
    # gold coin fountains + gem pillars at the corners
    for s in (-1, 1):
        c = Vector((s * 6.0, 2.5, 0.3))
        K.add_cone(m.tex, Matrix.Translation(c), 1.4, 1.2, 0.8, 24, color=marble)
        K.add_cone(m.glow("FFD23F"), Matrix.Translation(c + UP * 0.8), 1.1, 1.1, 0.05, 24)
        for k in range(8):
            a = 2 * math.pi * k / 8
            arc = [c + UP * 1.0 + Vector((math.cos(a) * t * 1.0, math.sin(a) * t * 1.0, math.sin(t * math.pi) * 2.0)) for t in (0, 0.33, 0.66, 1.0)]
            K.add_tube(m.glow("FFE36B"), arc, [0.08] * 4, 5)
        K.add_cone(m.tex, Matrix.Translation(c + UP * 0.8), 0.25, 0.2, 2.5, 12, color=gold)
        K.crystal(m.glow(("FF3FD0", "3FE0FF")[s > 0]), c + UP * 3.3, UP, 1.6, 0.4, seg=6)
    # sparkles + floating crowns
    for d in fib_dirs(20, 8102, 0.2):
        p = Vector((d.x * 7.5, d.y * 4.5, 5.5 + d.z * 5.0))
        if p.z > 1:
            K.star_shape(m.glow("FFFFFF" if d.x > 0 else "FFE36B"), p, (p - Vector((0, 0, 5))).normalized(), 0.35)
    motes(m, "FFE9A0", 30, (0, 0, 5.0), 7.0, 8103, 0.1, 0.2)
    return m


ASSETS = [
    ("hub_mold_shop", hub_mold_shop),
    ("hub_egg_area", hub_egg_area),
    ("hub_fuse_station", hub_fuse_station),
    ("hub_rebirth_station", hub_rebirth_station),
    ("hub_vip_area", hub_vip_area),
]
