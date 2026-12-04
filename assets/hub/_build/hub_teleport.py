# hub_teleport.py - the hub Teleport Station (Lord, 4 December 2026).
#
# Built with Selim's kit so it matches the other hub pieces. It stands in the hub's
# back-left corner where the VIP stand was. Front = Blender -Y = Roblox LookVector.
#
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/hub/_build \
#       --module hub_teleport --out <dir> --tex 1024 --budget 16000
#
# Look: a hex launch dais in deep indigo stone with gold trim and a glowing cyan rune
# pad, three curved pylons tipped with crystals, a glass warp beam with a light spiral,
# three floating warp rings stacked over the pad and a spore orb on top. TELEPORT is
# spelled in gold on the front step, and chevrons on the floor point into the pad.
#
# Each warp ring has its own Glow colour, so the client can spin them separately:
#   Glow_2EE6FF  lower ring (cyan)      Glow_3D6BFF  middle ring (blue)
#   Glow_C04DFF  upper ring (violet)    Glow_BFF6FF  floating motes (SparkleParts)
#   Glow_E8FDFF  light spiral in the beam (spins too)

import math
import os
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moldkit as K  # noqa: E402
from moldkit import hx, mix  # noqa: E402
from hub import UP, FWD, text, motes, new, fib_dirs  # noqa: E402

RING_COLORS = ("2EE6FF", "3D6BFF", "C04DFF")
HEX = Matrix.Rotation(math.pi / 6, 4, "Z")  # kit hex cones have a corner at +Y: turn a flat side to the front


def hub_teleport_station():
    m = new("hub_teleport_station", 8201, 16.0)
    stone1, stone2, stone3 = hx("#1B1A44"), hx("#2C3A8C"), hx("#3E5BC7")
    gold, gold2 = hx("#FFC21A"), hx("#FFE38A")

    # --- hex launch dais: two steps, flat side to the front ------------------------
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0)) @ HEX, 7.0, 6.8, 0.7, 6, color=lambda t: mix(stone1, stone2, t), smooth=False)
    K.ring_tube(m.tex, Vector((0, 0, 0.72)), UP, 6.75, 0.12, 6, 5, color=gold)
    K.add_cone(m.tex, Matrix.Translation((0, 0, 0.7)) @ HEX, 5.6, 5.4, 0.6, 6, color=lambda t: mix(stone2, stone3, t), smooth=False)
    K.ring_tube(m.tex, Vector((0, 0, 1.32)), UP, 5.35, 0.12, 6, 5, color=gold)
    K.ring_tube(m.glow("36D6FF"), Vector((0, 0, 0.74)), UP, 6.95, 0.06, 6, 4)

    # glowing rune pad on top: cyan disc ring, runes, inner glass
    top = 1.32
    K.flat_ring(m.glow("8FF3FF"), Vector((0, 0, top + 0.02)), UP, 3.6, 4.1, 64, 0.04)
    K.flat_ring(m.glow("FF4DD2"), Vector((0, 0, top + 0.02)), UP, 2.2, 2.4, 64, 0.04)
    for k in range(18):
        a = 2 * math.pi * k / 18
        K.add_box(
            m.glow("8FF3FF"),
            Matrix.Translation((math.cos(a) * 3.0, math.sin(a) * 3.0, top + 0.03))
            @ Matrix.Rotation(a, 4, "Z")
            @ Matrix.Diagonal((0.16, 0.7 if k % 3 == 0 else 0.35, 0.04, 1)),
        )
    K.add_cone(m.glass("8FEFFF", 0.45), Matrix.Translation((0, 0, top)), 2.1, 2.1, 0.06, 48)

    # --- three curved pylons, tipped with crystals --------------------------------
    for k in range(3):
        a = math.pi / 2 + math.pi + k * 2 * math.pi / 3 + math.pi / 3  # one at the back, two front-sides
        d = Vector((math.cos(a), math.sin(a), 0))
        base = d * 4.6 + UP * top
        pts = [base, base + d * 0.5 + UP * 2.5, d * 4.0 + UP * 6.5, d * 2.9 + UP * 9.6]
        K.add_tube(m.tex, pts, [0.6, 0.5, 0.42, 0.32], 10, color=lambda t: mix(stone2, gold, t * t), point_end=False)
        for i, r in ((1, 0.62), (2, 0.54)):  # gold collars around the pylon at its bends
            K.ring_tube(m.tex, pts[i], (pts[i + 1] - pts[i - 1]).normalized(), r, 0.11, 16, 4, color=gold2)
        K.add_tube(m.glow("36D6FF"), [p + Vector((0, 0, 0)) - d * 0.45 for p in pts[1:]], [0.08] * 3, 5, point_end=False)
        K.crystal(m.glow(("FF4DD2", "36D6FF", "FFD23F")[k]), d * 2.9 + UP * 9.6, (d * -0.5 + UP).normalized(), 1.8, 0.42, seg=6)
        # little rune stone at the pylon foot
        K.add_cone(m.tex, Matrix.Translation(d * 4.6 + UP * top), 0.95, 0.75, 0.5, 6, color=stone1, smooth=False)

    # --- glass warp beam with a light spiral --------------------------------------
    K.add_cone(m.glass("9FF4FF", 0.35), Matrix.Translation((0, 0, top)), 1.5, 1.2, 9.0, 32)
    spiral = [
        Vector((math.cos(t * 14) * 1.05 * (1 - t * 0.25), math.sin(t * 14) * 1.05 * (1 - t * 0.25), top + 0.2 + t * 8.6))
        for t in [i / 60 for i in range(61)]
    ]
    K.add_tube(m.glow("E8FDFF"), spiral, [0.09] * 61, 5)
    K.add_cone(m.glow("DFFBFF"), Matrix.Translation((0, 0, top)), 0.35, 0.1, 8.8, 12)

    # --- three floating warp rings (each its own colour so they can spin) ---------
    for i, (z, r) in enumerate(((3.6, 3.7), (5.9, 3.1), (8.1, 2.5))):
        c = Vector((0, 0, top + z))
        K.ring_tube(m.glow(RING_COLORS[i]), c, UP, r, 0.16, 64, 6)
        # notches on each ring so the spin reads
        for k in range(6):
            a = 2 * math.pi * k / 6 + i * 0.4
            K.add_box(
                m.glow(RING_COLORS[i]),
                Matrix.Translation(c + Vector((math.cos(a) * r, math.sin(a) * r, 0)))
                @ Matrix.Rotation(a, 4, "Z")
                @ Matrix.Diagonal((0.5, 0.22, 0.5, 1)),
            )

    # --- spore orb crown on top ------------------------------------------------------
    orb = Vector((0, 0, top + 10.6))
    K.add_ico(m.glow("FFFFFF"), Matrix.Translation(orb), 2, 0.7)
    K.add_ico(m.glass("C9F7FF", 0.5), Matrix.Translation(orb), 2, 1.15)
    for k in range(6):
        a = 2 * math.pi * k / 6
        K.add_ico(m.glow("FF4DD2" if k % 2 else "36D6FF"), Matrix.Translation(orb + Vector((math.cos(a) * 1.45, math.sin(a) * 1.45, 0))), 1, 0.22)

    # --- TELEPORT on the front step and chevrons into the pad --------------------------
    front = -6.9 * math.cos(math.pi / 6)  # the flat front face of the lower step
    K.add_box(m.tex, Matrix.Translation((0, front - 0.02, 0.36)) @ Matrix.Diagonal((6.2, 0.12, 0.62, 1)), color=hx("#0F0E2A"))
    text(m.glow("FFD23F"), "TELEPORT", Vector((0, front - 0.1, 0.36)), 0.105, 0.08)
    for k in range(3):
        y = -9.0 + k * 0.95
        for s in (-1, 1):
            K.add_box(
                m.glow("8FF3FF"),
                Matrix.Translation((s * 0.45, y, 0.06))
                @ Matrix.Rotation(s * 0.75, 4, "Z")
                @ Matrix.Diagonal((0.18, 1.2, 0.06, 1)),
            )

    # sparkles + motes around the beam
    for d in fib_dirs(18, 8202, 0.2):
        p = Vector((d.x * 6.0, d.y * 6.0, 6.0 + d.z * 5.0))
        if p.z > 2:
            K.star_shape(m.glow("FFFFFF"), p, (p - Vector((0, 0, 6))).normalized(), 0.35)
    motes(m, "BFF6FF", 30, (0, 0, 6.0), 6.5, 8203, 0.1, 0.2, floor=2.0)
    return m


ASSETS = [
    ("hub_teleport_station", hub_teleport_station),
]
