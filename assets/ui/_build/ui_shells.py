# ui_shells.py - the 18 Mold Evolution UI shells (ui_icons is images, see icons.py).
#
# CONTRACT (src/client/Ui.luau): the game clones ReplicatedStorage/Assets/ui/<id>, sets its
# Position and Size itself, then adds its own labels (white GothamBold, no stroke), bars and
# buttons as children at ZIndex 1. So every shell is a DECORATIVE container:
#   <id>  (transparent root, any size)
#     Back   ZIndex 0  glow, shadow, slime drips, face, gloss, pattern, shine  -> behind content
#     Front  ZIndex 2  badges that hang OUTSIDE the edges (never over the text area)
#     Juice  LocalScript, cosmetic motion (see juice.luau)
# Everything is Scale or edge-relative, so any size the code picks works. The top-right
# corner of the screens stays clear for the game's "X" close button.
#
#   python assets/ui/_build/ui_shells.py      -> assets/ui/install_ui.luau + assets/ui/previews/

import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from uitree import (Node, frame, corner, grad, stroke, text, to_lua, render_shell, C3)  # noqa: E402

OUT = os.path.normpath(os.path.join(HERE, ".."))
STROKE = 3  # one stroke weight across the whole HUD


# --------------------------------------------------------------- palette ---
T = {
    "toxic": dict(face=("#1F6B3A", "#0B2A17"), stroke=["#D4FF4F", "#5BE33A", "#1E8C2E"], glow="#7CFF4A", drip="#58D930", pat="#B6FF3B"),
    "gold": dict(face=("#6B4A12", "#2E1D05"), stroke=["#FFF3A6", "#FFC928", "#C27C0E"], glow="#FFD23F", drip="#FFC928", pat="#FFE57F"),
    "blue": dict(face=("#1D4E8C", "#0B1E3D"), stroke=["#B3E5FF", "#40A8FF", "#1A5BB8"], glow="#40C4FF", drip="#40A8FF", pat="#80D8FF"),
    "boost": dict(face=("#5A1E8C", "#22093D"), stroke=["#FFB3F5", "#E040FB", "#7B1FA2"], glow="#EA80FC", drip="#E040FB", pat="#F3B3FF"),
    "vip": dict(face=("#FFD54F", "#E09A00"), stroke=["#E1BEE7", "#9C27B0", "#4A148C"], glow="#FFD23F", drip="#FFC928", pat="#FFFFFF"),
    "health": dict(face=("#7A1426", "#2E050D"), stroke=["#FFB3C1", "#FF3D5A", "#A0102A"], glow="#FF5272", drip="#FF3D5A", pat="#FF8FA3"),
    "danger": dict(face=("#7A0F1E", "#1A0206"), stroke=["#E0FFFF", "#18FFFF", "#00838F"], glow="#18FFFF", drip="#18FFFF", pat="#84FFFF"),
    "victory": dict(face=("#2E7D32", "#0B2E10"), stroke=["#FFFDE7", "#FFD23F", "#F57F17"], glow="#FFD23F", drip="#7CFF4A", pat="#FFF59D"),
    "legend": dict(face=("#8C3A00", "#2E1000"), stroke=["#FFF8E1", "#FFB300", "#E65100"], glow="#FFB300", drip="#FFB300", pat="#FFE082"),
    "secret": dict(face=("#2A0A4A", "#05010C"), stroke=["#FF5252", "#FFD740", "#69F0AE", "#40C4FF", "#E040FB", "#FF5252"], glow="#E040FB", drip="#B388FF", pat="#FFFFFF"),
    "egg": dict(face=("#4A2E7A", "#1A0F33"), stroke=["#FFF8E1", "#FFD54F", "#FF8F00"], glow="#FFD54F", drip="#FFD54F", pat="#FFF8E1"),
    "bag": dict(face=("#164D33", "#071A10"), stroke=["#E6FF8A", "#7CFF4A", "#2E7D32"], glow="#7CFF4A", drip="#58D930", pat="#B6FF3B"),
    "store": dict(face=("#5C1442", "#1F0516"), stroke=["#FFF3A6", "#FFC928", "#FF4081"], glow="#FF4081", drip="#FF4081", pat="#FFC1E3"),
    "fuse": dict(face=("#3D2A08", "#120B02"), stroke=["#FFD23F", "#FF5252", "#E040FB", "#40C4FF", "#69F0AE", "#FFD23F"], glow="#FFD23F", drip="#FFC928", pat="#FFE57F"),
    "cosmic": dict(face=("#311B92", "#0A0424"), stroke=["#FF80AB", "#B388FF", "#40C4FF", "#69F0AE", "#FF80AB"], glow="#B388FF", drip="#B388FF", pat="#E1BEE7"),
    "portal": dict(face=("#4A148C", "#14002E"), stroke=["#E1BEE7", "#B388FF", "#651FFF"], glow="#B388FF", drip="#B388FF", pat="#D1C4E9"),
    "tag": dict(face=("#2E7D32", "#123D16"), stroke=["#F4FF81", "#C6FF00", "#558B2F"], glow="#C6FF00", drip="#9CCC65", pat="#F4FF81"),
    "enemy": dict(face=("#2A0E12", "#0E0406"), stroke=["#FF8A80", "#FF1744", "#B71C1C"], glow="#FF1744", drip="#FF1744", pat="#FF8A80"),
}
INK = "#0A0A10"


# ------------------------------------------------------------ decorations ---
def circle(name, pos, size, colors, anchor=(0.5, 0.5), z=1, strokeT=STROKE, strokeC=INK, rot=90, yy=True, kids=None, **extra):
    f = frame(name, pos, size, anchor, "#FFFFFF", 0, z, yy=yy, **extra)
    f.add(corner(0.5), grad(colors, rot))
    if strokeT:
        f.add(stroke(strokeT, strokeC))
    f.add(*(kids or []))
    return f


def gloss_dot(z=5):
    return frame("Gloss", (0.3, 0, 0.26, 0), (0.32, 0, 0.2, 0), (0.5, 0.5), "#FFFFFF", 0.35, z, children=[corner(0.5)])


def sparkle(name, pos, s, color="#FFFFFF", rot=0, z=6, speed=1.2, phase=0.0):
    """Four-point twinkle: two crossed tapered bars."""
    f = frame(name, pos, (s, 0, s, 0), (0.5, 0.5), "#FFFFFF", 1, z, rot=rot, yy=True,
              Attributes={"Breathe": speed, "Phase": phase})
    for k, (sx, sy) in enumerate(((1.0, 0.16), (0.16, 1.0))):
        bar = frame(f"Ray{k}", (0.5, 0, 0.5, 0), (sx, 0, sy, 0), (0.5, 0.5), color, 0, 1)
        bar.add(corner(0.5), grad([(0, "#FFFFFF"), (1, "#FFFFFF")], 0 if k == 0 else 90, transp=[(0, 1), (0.5, 0), (1, 1)]))
        f.add(bar)
    f.add(frame("Core", (0.5, 0, 0.5, 0), (0.28, 0, 0.28, 0), (0.5, 0.5), color, 0, 2, children=[corner(0.5)]))
    return f


def rays(name, n, colors, size=3.2, speed=18, z=0, t=0.25, width=0.07):
    """Sunburst behind a reveal: a square container of thin rays, spinning."""
    f = frame(name, (0.5, 0, 0.5, 0), (size, 0, size, 0), (0.5, 0.5), "#FFFFFF", 1, z, yy=True, Attributes={"SpinSpeed": speed})
    for k in range(n):
        col = colors[k % len(colors)]
        r = frame(f"Ray{k}", (0.5, 0, 0.5, 0), (1, 0, width, 0), (0.5, 0.5), col, t, 1, rot=k * 180.0 / n)
        r.add(grad([(0, "#FFFFFF"), (1, "#FFFFFF")], 0, transp=[(0, 1), (0.3, 0.55), (0.5, 0.05), (0.7, 0.55), (1, 1)]))
        f.add(r)
    return f


def drips(th, xs, seed, h=(10, 22), z=3):
    rnd = random.Random(seed)
    out = []
    for i, x in enumerate(xs):
        hh = rnd.uniform(*h)
        w = rnd.uniform(7, 11)
        d = frame(f"Drip{i}", (x, 0, 1, -8), (0, w, 0, hh + 8), (0.5, 0), th["drip"], 0, z)
        d.add(corner(0.5), grad([(0, "#FFFFFF"), (1, "#B0B0B0")], 0))
        d.add(frame("Bulb", (0.5, 0, 1, 0), (0, w * 1.45, 0, w * 1.45), (0.5, 0.75), th["drip"], 0, 1,
                    children=[corner(0.5), grad([(0, "#FFFFFF"), (1, "#A0A0A0")], 45),
                              frame("Shine", (0.32, 0, 0.3, 0), (0.3, 0, 0.3, 0), (0.5, 0.5), "#FFFFFF", 0.2, 2, children=[corner(0.5)])]))
        out.append(d)
    return out


def speckles(th, n, seed, z=5, t=0.86, rmax=9):
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        s = rnd.uniform(3, rmax)
        out.append(frame(f"Spore{i}", (rnd.uniform(0.04, 0.96), 0, rnd.uniform(0.15, 0.9), 0), (0, s, 0, s), (0.5, 0.5), th["pat"], t, z, children=[corner(0.5)]))
    return out


MAX_KEYPOINTS = 20  # Roblox's limit for one ColorSequence


def stripes(name, pos, size, c1, c2, n=9, rot=45, z=5, t=0.0, radius=4):
    # Each hard-edged band takes 2 keypoints, so at most 10 bands fit. Asking for
    # more used to cut the list at 20, which stopped the gradient short of 1.0 (an
    # error in Roblox) and left the rest of the bar one flat colour.
    n = min(n, MAX_KEYPOINTS // 2)
    keys = []
    for i in range(n):
        a, b = i / n, (i + 1) / n
        col = c1 if i % 2 == 0 else c2
        keys += [(a, col), (b - 1e-3 if i < n - 1 else 1, col)]
    assert len(keys) <= MAX_KEYPOINTS and keys[0][0] == 0 and keys[-1][0] == 1, name
    f = frame(name, pos, size, (0, 0), "#FFFFFF", t, z)
    f.add(corner(0, radius), grad(keys, rot))
    return f


def mold_mascot(name, pos, s, body="#5BE33A", dark="#1E8C2E", z=3, anchor=(0.5, 0.5)):
    """Our hero: a lumpy mold blob with big eyes and a grin."""
    f = frame(name, pos, (s, 0, s, 0), anchor, "#FFFFFF", 1, z, yy=True, Attributes={"Bob": 2.0, "Phase": 0.3})
    for i, (x, y, r) in enumerate(((0.5, 0.58, 0.86), (0.28, 0.32, 0.42), (0.55, 0.22, 0.46), (0.78, 0.36, 0.38))):
        f.add(circle(f"Lump{i}", (x, 0, y, 0), (r, 0, r, 0), [(0, body), (1, dark)], z=1 + (i == 0) * 0, strokeT=STROKE))
    f.add(circle("BodyFill", (0.5, 0, 0.58, 0), (0.8, 0, 0.8, 0), [(0, body), (1, dark)], z=2, strokeT=0))
    for sx in (-1, 1):
        f.add(circle(f"Eye{sx}", (0.5 + sx * 0.16, 0, 0.52, 0), (0.24, 0, 0.3, 0), [(0, "#FFFFFF"), (1, "#E0E0E0")], z=3, strokeT=2, yy=True,
                     kids=[circle("Pupil", (0.55, 0, 0.58, 0), (0.55, 0, 0.55, 0), [(0, "#20202A"), (1, "#000000")], z=1, strokeT=0,
                                  kids=[frame("Glint", (0.32, 0, 0.3, 0), (0.35, 0, 0.35, 0), (0.5, 0.5), "#FFFFFF", 0, 1, children=[corner(0.5)])])]))
    f.add(frame("Grin", (0.5, 0, 0.75, 0), (0.3, 0, 0.1, 0), (0.5, 0.5), "#3A0A12", 0, 3, children=[corner(0.5)]))
    f.add(frame("Tongue", (0.54, 0, 0.78, 0), (0.12, 0, 0.06, 0), (0.5, 0.5), "#FF6F91", 0, 4, children=[corner(0.5)]))
    return f


def coin(name, pos, s, z=3, anchor=(0.5, 0.5)):
    c = circle(name, pos, (s, 0, s, 0), [(0, "#FFF3A6"), (0.5, "#FFC928"), (1, "#C27C0E")], anchor=anchor, z=z, strokeC="#5A3500",
               Attributes={"Bob": 1.5, "Phase": 0.0})
    c.add(circle("Rim", (0.5, 0, 0.5, 0), (0.72, 0, 0.72, 0), [(0, "#E8A317"), (1, "#FFE57F")], z=1, strokeT=2, strokeC="#A86A00"))
    c.add(frame("Gem", (0.5, 0, 0.5, 0), (0.3, 0, 0.3, 0), (0.5, 0.5), "#FFF8E1", 0, 2, rot=45, children=[corner(0, 2), stroke(2, "#A86A00")]))
    c.add(gloss_dot())
    return c


def heart(name, pos, s, col=("#FF8FA3", "#FF1744", "#B0102A"), z=3):
    f = frame(name, pos, (s, 0, s, 0), (0.5, 0.5), "#FFFFFF", 1, z, yy=True, Attributes={"Breathe": 1.4, "Phase": 0.0})
    for layer, (k, cols) in enumerate(((1.0, [(0, INK), (1, INK)]), (0.8, [(0, col[0]), (0.6, col[1]), (1, col[2])]))):
        g = frame(f"Layer{layer}", (0.5, 0, 0.5, 0), (k, 0, k, 0), (0.5, 0.5), "#FFFFFF", 1, layer + 1)
        for i, (x, y) in enumerate(((0.3, 0.36), (0.7, 0.36))):
            g.add(frame(f"Lobe{i}", (x, 0, y, 0), (0.5, 0, 0.5, 0), (0.5, 0.5), "#FFFFFF", 0, 1, children=[corner(0.5), grad(cols, 90)]))
        g.add(frame("Point", (0.5, 0, 0.56, 0), (0.5, 0, 0.5, 0), (0.5, 0.5), "#FFFFFF", 0, 1, rot=45, children=[corner(0, 3), grad(cols, 45)]))
        f.add(g)
    f.add(frame("Gloss", (0.3, 0, 0.3, 0), (0.18, 0, 0.12, 0), (0.5, 0.5), "#FFFFFF", 0.15, 5, rot=-30, children=[corner(0.5)]))
    return f


def crown(name, pos, s, z=3, gem="#E040FB"):
    f = frame(name, pos, (s, 0, s * 0.7, 0), (0.5, 1), "#FFFFFF", 1, z, yy=True, Attributes={"Bob": 1.5, "Phase": 0.6})
    gold = [(0, "#FFF3A6"), (0.5, "#FFC928"), (1, "#C27C0E")]
    for i, x in enumerate((0.18, 0.5, 0.82)):
        f.add(frame(f"Spike{i}", (x, 0, 0.5, 0), (0.34, 0, 0.34, 0), (0.5, 0.5), "#FFFFFF", 0, 1, rot=45, yy=True,
                    children=[corner(0, 2), grad(gold, 45), stroke(STROKE, "#5A3500")]))
        f.add(circle(f"Ball{i}", (x, 0, 0.18, 0), (0.18, 0, 0.18, 0), gold, z=2, strokeT=2, strokeC="#5A3500"))
    f.add(frame("Band", (0.5, 0, 1, 0), (1, 0, 0.5, 0), (0.5, 1), "#FFFFFF", 0, 3, children=[corner(0, 3), grad(gold, 90), stroke(STROKE, "#5A3500")]))
    for i, (x, c) in enumerate(((0.25, "#40C4FF"), (0.5, gem), (0.75, "#69F0AE"))):
        f.add(circle(f"Gem{i}", (x, 0, 0.75, 0), (0.22, 0, 0.22, 0), [(0, "#FFFFFF"), (0.4, c), (1, c)], z=4, strokeT=2, strokeC="#5A3500"))
    return f


def bolt(name, pos, s, z=3):
    f = frame(name, pos, (s * 0.7, 0, s, 0), (0.5, 0.5), "#FFFFFF", 1, z, yy=True, Attributes={"Breathe": 2.0})
    y = [(0, "#FFFDE7"), (0.5, "#FFEA00"), (1, "#FF9100")]
    for layer, k in enumerate((1.0, 0.72)):
        cols = [(0, INK), (1, INK)] if layer == 0 else y
        for i, (x, yy, w, h, r) in enumerate(((0.62, 0.27, 0.36, 0.55, 22), (0.5, 0.5, 0.75, 0.16, -18), (0.38, 0.73, 0.36, 0.55, 22))):
            f.add(frame(f"L{layer}P{i}", (x, 0, yy, 0), (w * (k + (1 - k) * 0.4), 0, h * k + (0.06 if layer == 0 else 0), 0), (0.5, 0.5), "#FFFFFF", 0, layer + 1, rot=r,
                        children=[corner(0, 2), grad(cols, 90)]))
    return f


def egg(name, pos, s, z=3):
    f = frame(name, pos, (s * 0.78, 0, s, 0), (0.5, 0.5), "#FFFFFF", 0, z, yy=True, Attributes={"Breathe": 0.9})
    f.add(corner(0.5), grad([(0, "#FFFFFF"), (0.5, "#FFE9B0"), (1, "#E0A84A")], 90), stroke(STROKE, "#4A2A00"))
    rnd = random.Random(4)
    for i in range(6):
        f.add(frame(f"Spot{i}", (rnd.uniform(0.25, 0.75), 0, rnd.uniform(0.3, 0.85), 0), (0.14, 0, 0.11, 0), (0.5, 0.5), "#B388FF", 0.1, 1, children=[corner(0.5)]))
    for i, (x, y, r) in enumerate(((0.3, 0.45, 35), (0.45, 0.42, -35), (0.6, 0.45, 35), (0.74, 0.42, -35))):
        f.add(frame(f"Crack{i}", (x, 0, y, 0), (0.2, 0, 0.05, 0), (0.5, 0.5), "#4A2A00", 0, 2, rot=r))
    f.add(frame("Glow", (0.5, 0, 0.43, 0), (0.55, 0, 0.04, 0), (0.5, 0.5), "#FFEA00", 0, 3))
    f.add(gloss_dot())
    return f


def ring_badge(name, pos, s, cols, z=3, n=3, speed=60):
    f = frame(name, pos, (s, 0, s, 0), (0.5, 0.5), "#FFFFFF", 1, z, yy=True)
    for i in range(n):
        k = 1 - i * 0.24
        r = frame(f"Ring{i}", (0.5, 0, 0.5, 0), (k, 0, k, 0), (0.5, 0.5), cols[i % len(cols)], 1, i + 1, Attributes={"SpinSpeed": speed * (1 if i % 2 == 0 else -1.4)})
        r.add(corner(0.5), stroke(STROKE + 1, cols[i % len(cols)], colors=[(0, "#FFFFFF"), (0.5, cols[i % len(cols)]), (1, "#000000")], rot=0))
        f.add(r)
    f.add(circle("Core", (0.5, 0, 0.5, 0), (0.3, 0, 0.3, 0), [(0, "#FFFFFF"), (1, cols[0])], z=n + 2, strokeT=0, Attributes={"Breathe": 1.5}))
    return f


def text_badge(name, pos, s, txt, cols, z=3, strokeC=INK):
    c = circle(name, pos, (s, 0, s, 0), cols, z=z, strokeC=strokeC)
    c.add(text("Glyph", txt, (0.5, 0, 0.52, 0), (0.78, 0, 0.62, 0), (0.5, 0.5), strokeT=0, strokeC=INK, z=2))
    c.add(gloss_dot())
    return c


# ------------------------------------------------------------------ shell ---
def shell(sid, w, h, th, radius=(0, 16), drip_xs=(), seed=0, shine=4.5, glow=True, pop=False, pattern=0, header=None, band=None):
    root = frame(sid, (0, 0, 0, 0), (0, w, 0, h), (0, 0), "#000000", 1, 1, Attributes={"Pop": pop} if pop else None)
    if not pop:
        root.props.pop("Attributes")
    back = frame("Back", (0, 0, 0, 0), (1, 0, 1, 0), (0, 0), "#000000", 1, 0)
    front = frame("Front", (0, 0, 0, 0), (1, 0, 1, 0), (0, 0), "#000000", 1, 2)
    rad = corner(*radius)
    if glow:
        back.add(frame("Glow", (0.5, 0, 0.5, 0), (1, 18, 1, 18), (0.5, 0.5), th["glow"], 0.7, 1,
                       children=[corner(radius[0], radius[1] + 9)], Attributes={"Pulse": 0.6, "PulseMin": 0.55, "PulseMax": 0.88}))
    back.add(frame("Shadow", (0, 0, 0, 6), (1, 0, 1, 0), (0, 0), "#000000", 0.45, 2, children=[corner(*radius)]))
    back.add(*drips(th, drip_xs, seed))
    face = frame("Face", (0, 0, 0, 0), (1, 0, 1, 0), (0, 0), "#FFFFFF", 0, 4)
    face.add(corner(*radius), grad([(0, th["face"][0]), (1, th["face"][1])], 90),
             stroke(STROKE, INK, colors=[(i / (len(th["stroke"]) - 1), c) for i, c in enumerate(th["stroke"])], rot=90,
                    attrs={"GradSpin": 40} if len(th["stroke"]) > 3 else None))
    back.add(face)
    back.add(frame("Gloss", (0, 4, 0, 3), (1, -8, 0.42, 0), (0, 0), "#FFFFFF", 0, 5,
                   children=[corner(radius[0], max(0, radius[1] - 3)), grad([(0, "#FFFFFF"), (1, "#FFFFFF")], 90, transp=[(0, 0.72), (1, 1)])]))
    if header:  # a darker title band behind the game's Title label (top 14..40 px)
        back.add(frame("Header", (0, 8, 0, 10), (1, -16, 0, header), (0, 0), "#000000", 0.55, 5, children=[corner(0, 10)]))
    if band:
        back.add(band)
    if pattern:
        back.add(*speckles(th, pattern, seed + 7))
    if shine:
        back.add(frame("Shine", (0, 0, 0, 0), (1, 0, 1, 0), (0, 0), "#FFFFFF", 0, 6,
                       children=[corner(*radius), grad([(0, "#FFFFFF"), (1, "#FFFFFF")], 20, transp=[(0, 1), (0.4, 1), (0.47, 0.55), (0.5, 0.35), (0.53, 0.55), (0.6, 1), (1, 1)],
                                                       offset=(-1.2, 0), attrs={"Shine": shine})]))
    root.add(back, front)
    return root, back, front


# ------------------------------------------------- preview content (code) ---
def p_text(name, txt, pos, size):
    return text(name, txt, pos, size, color="#FFFFFF", font="GothamBold", strokeT=1, preview=True)


def p_bar(name, pos, size, color, frac=0.72):
    b = frame(name, pos, size, (0, 0), "#282828", 0, 1, preview=True)
    b.add(frame("Fill", (0, 0, 0, 0), (frac, 0, 1, 0), (0, 0), color, 0, 1))
    return b


def p_button(name, txt, pos, size):
    b = frame(name, pos, size, (0, 0), "#3C3C4B", 0, 1, preview=True)
    b.add(text("T", txt, (0, 0, 0, 0), (1, 0, 1, 0), font="GothamBold"))
    return b


# ----------------------------------------------------------------- shells ---
def ui_is_display():
    th = T["toxic"]
    r, back, front = shell("ui_is_display", 320, 56, th, drip_xs=(0.2, 0.34, 0.62, 0.8), seed=1, pattern=10)
    front.add(mold_mascot("Mascot", (0, 10, 0.5, 0), 1.45, anchor=(1, 0.5)), text_badge("PlusOne", (1, 22, 0.5, 0), 0.95, "+1", [(0, "#FFF3A6"), (0.5, "#FFC928"), (1, "#C27C0E")]))
    front.add(sparkle("Sparkle1", (0.12, 0, 0, -4), 0.5, "#E6FF8A", phase=0.2), sparkle("Sparkle2", (0.9, 0, 1, 2), 0.4, "#FFFFFF", rot=20, phase=0.7))
    r.add(p_text("Value", "IS 12.4M   (mold x250)", (0, 0, 0.25, 0), (1, 0, 0.45, 0)),
          p_text("Detail", "Trained 48.2K | Spores +3.5 | Rebirths 12", (0, 0, 0.7, 0), (1, 0, 0.28, 0)))
    return r, 320, 56


def ui_coins():
    th = T["gold"]
    r, back, front = shell("ui_coins", 180, 40, th, radius=(0.5, 0), seed=2, shine=3.5, pattern=6)
    front.add(coin("Coin", (0, -12, 0.5, 0), 1.35), coin("Coin2", (0, -36, 0.5, 10), 0.8, z=2))
    front.add(sparkle("Sparkle1", (1, -14, 0, -2), 0.6, "#FFF59D", phase=0.4))
    r.add(p_text("Value", "1.2M coins", (0, 0, 0.3, 0), (1, 0, 0.7, 0)))
    return r, 180, 40


def ui_xp_level():
    th = T["blue"]
    r, back, front = shell("ui_xp_level", 320, 30, th, radius=(0.5, 0), seed=3, shine=5.5)
    front.add(text_badge("Badge", (0, -16, 0.5, 0), 1.5, "XP", [(0, "#B3E5FF"), (0.5, "#40A8FF"), (1, "#1A5BB8")]))
    front.add(sparkle("Sparkle1", (1, -6, 0, 0), 0.7, "#B3E5FF", phase=0.1))
    r.add(p_text("Value", "Level 37  (8.1K / 12K XP)", (0, 0, 0, 0), (1, 0, 0, 14)), p_bar("Bar", (0, 4, 0, 14), (1, -8, 0, 12), "#5AAAFF"))
    return r, 320, 30


def ui_boosts():
    th = T["boost"]
    band = stripes("Stripes", (0, 6, 0, 6), (1, -12, 1, -12), "#FFFFFF", "#E040FB", n=10, rot=60, z=5, t=0.93, radius=12)
    r, back, front = shell("ui_boosts", 180, 74, th, seed=4, shine=4.0, band=band)
    front.add(bolt("Bolt", (0, -10, 0, 8), 0.55), sparkle("Sparkle1", (1, -4, 1, -2), 0.3, "#F3B3FF", phase=0.5))
    r.add(p_text("Value", "Training 3x  |  Coins 2x", (0, 0, 0, 14), (1, 0, 0, 28)),
          p_button("BuyTraining", "+ Train", (0, 4, 1, -24), (0.5, -6, 0, 20)), p_button("BuyCoin", "+ Coins", (0.5, 2, 1, -24), (0.5, -6, 0, 20)))
    return r, 180, 74


def ui_vip_badge():
    th = T["vip"]
    r, back, front = shell("ui_vip_badge", 80, 28, th, radius=(0.5, 0), seed=5, shine=2.5, pop=True)
    for c in back.children:
        if c.name == "Face":
            c.add(stroke(STROKE, INK, colors=[(0, "#E1BEE7"), (0.5, "#9C27B0"), (1, "#4A148C")]))
            c.children = [k for k in c.children if not (k.cls == "UIStroke" and k is not c.children[-1])]
    front.add(crown("Crown", (0.5, 0, 0, 6), 1.3), sparkle("S1", (0, 2, 0.2, 0), 0.6, "#FFFFFF", phase=0.1), sparkle("S2", (1, -2, 0.85, 0), 0.5, "#FFF59D", phase=0.6))
    r.add(text("Value", "VIP", (0, 0, 0.3, 0), (1, 0, 0.7, 0), color="#4A148C", font="GothamBold", preview=True))
    return r, 80, 28


def ui_health_bar():
    th = T["health"]
    r, back, front = shell("ui_health_bar", 320, 40, th, radius=(0, 14), drip_xs=(0.15, 0.4, 0.7, 0.88), seed=6, shine=5.0)
    front.add(heart("Heart", (0, -16, 0.55, 0), 1.25), sparkle("S1", (0.5, 0, 0, -2), 0.4, "#FFB3C1", phase=0.3))
    r.add(p_text("Value", "4. Laundry Room", (0, 0, 0, 0), (1, 0, 0, 14)), p_bar("Bar", (0, 4, 0, 16), (1, -8, 0, 18), "#5ADC6E", 0.64),
          p_button("Leave", "Leave", (1, 6, 0, 0), (0, 70, 0, 40)))
    return r, 320, 40


def ui_enemy_bar():
    th = T["enemy"]
    root = frame("ui_enemy_bar", (0, 0, 0, 0), (0, 120, 0, 16), (0, 0), "#000000", 1, 1)
    root.add(frame("Back", (0, 0, 0, 0), (1, 0, 1, 0), (0, 0), "#000000", 1, 0, children=[
        frame("Face", (0, 0, 0, 0), (1, 0, 1, 0), (0, 0), "#FFFFFF", 0, 1, children=[
            corner(0.5), grad([(0, th["face"][0]), (1, th["face"][1])], 90),
            stroke(2, INK, colors=[(0, th["stroke"][0]), (0.5, th["stroke"][1]), (1, th["stroke"][2])])]),
        frame("Gloss", (0, 2, 0, 1), (1, -4, 0.45, 0), (0, 0), "#FFFFFF", 0, 2, children=[corner(0.5), grad([(0, "#FFFFFF"), (1, "#FFFFFF")], 90, transp=[(0, 0.6), (1, 1)])]),
    ]))
    bar = p_bar("Bar", (0, 1, 0, 1), (1, -2, 1, -2), "#E64646", 0.55)
    bar.props["ZIndex"] = 1
    root.add(bar)
    return root, 120, 16


def overlay_base(sid, th, seed, ray_cols=None, ray_n=0, spin=14, stars=6):
    r, back, front = shell(sid, 400 if "reveal" not in sid else 440, 100 if "reveal" not in sid else 120, th, radius=(0, 20), seed=seed, shine=2.6, pop=True, pattern=8)
    if ray_cols:
        back.children.insert(0, rays("Rays", ray_n, ray_cols, size=3.4, speed=spin))
        back.children.insert(0, rays("Rays2", ray_n, ray_cols[::-1], size=2.6, speed=-spin * 1.6, t=0.4, width=0.05))
    rnd = random.Random(seed)
    for i in range(stars):
        side = i % 2
        front.add(sparkle(f"Star{i}", (rnd.uniform(0.02, 0.2) if side == 0 else rnd.uniform(0.8, 0.98), 0, rnd.choice((rnd.uniform(-0.25, 0.05), rnd.uniform(0.95, 1.2))), 0),
                          rnd.uniform(0.25, 0.5), rnd.choice(("#FFFFFF", th["pat"], th["glow"])), rot=rnd.uniform(0, 45), phase=rnd.uniform(0, 1), speed=rnd.uniform(0.8, 1.8)))
    return r, back, front


def ui_disinfected():
    th = T["danger"]
    r, back, front = overlay_base("ui_disinfected", th, 8, stars=0)
    back.add(stripes("HazardTop", (0, 10, 0, 7), (1, -20, 0, 9), "#FFD600", "#111111", n=19, rot=60, z=6),
             stripes("HazardBottom", (0, 10, 1, -16), (1, -20, 0, 9), "#FFD600", "#111111", n=19, rot=60, z=6))
    rnd = random.Random(81)
    for i in range(9):
        x = rnd.choice((rnd.uniform(-0.07, 0.0), rnd.uniform(1.0, 1.07)))
        s = rnd.uniform(0.18, 0.42)
        front.add(circle(f"Bubble{i}", (x, 0, rnd.uniform(0.0, 1.0), 0), (s, 0, s, 0), [(0, "#FFFFFF"), (1, "#18FFFF")], z=2, strokeT=2, strokeC="#E0FFFF",
                         kids=[gloss_dot()], BackgroundTransparency=0.55, Attributes={"Bob": rnd.uniform(3, 6), "Phase": rnd.uniform(0, 3)}))
    for i, (x, rot) in enumerate(((0.02, -20), (0.98, 20))):  # spray droplets streaking in
        for k in range(3):
            front.add(frame(f"Streak{i}{k}", (x, 0, 0.3 + k * 0.2, 0), (0, 26, 0, 5), (0.5, 0.5), "#84FFFF", 0.2, 1, rot=rot, children=[corner(0.5)]))
    r.add(p_text("Value", "DISINFECTED!\nRespawning at the entrance...", (0, 0, 0.2, 0), (1, 0, 0.7, 0)))
    return r, 400, 100


def ui_zone_cleared():
    th = T["victory"]
    r, back, front = overlay_base("ui_zone_cleared", th, 9, ray_cols=["#FFD23F", "#FFF59D", "#7CFF4A"], ray_n=12, stars=8)
    front.add(crown("Crown", (0.5, 0, 0, 8), 0.75, gem="#7CFF4A"))
    rnd = random.Random(91)
    for i in range(14):  # confetti
        x = rnd.uniform(-0.05, 1.05)
        y = rnd.choice((rnd.uniform(-0.45, -0.05), rnd.uniform(1.05, 1.4)))
        front.add(frame(f"Confetti{i}", (x, 0, y, 0), (0, rnd.uniform(6, 10), 0, rnd.uniform(3, 5)), (0.5, 0.5), rnd.choice(("#FF4081", "#FFD23F", "#40C4FF", "#7CFF4A", "#E040FB")),
                        0, 1, rot=rnd.uniform(0, 180), Attributes={"Bob": rnd.uniform(2, 5), "Phase": rnd.uniform(0, 3)}))
    r.add(p_text("Value", "ZONE CLEARED!\nPortal to zone 5 is open", (0, 0, 0.2, 0), (1, 0, 0.7, 0)))
    return r, 400, 100


def ui_reveal_legendary():
    th = T["legend"]
    r, back, front = overlay_base("ui_reveal_legendary", th, 10, ray_cols=["#FFB300", "#FFF8E1", "#FF6D00"], ray_n=14, spin=22, stars=10)
    front.add(crown("Crown", (0.5, 0, 0, 8), 0.6, gem="#FF6D00"))
    r.add(p_text("Value", "Legendary!\nMagma Spore", (0, 0, 0.15, 0), (1, 0, 0.8, 0)))
    return r, 440, 120


def ui_reveal_secret():
    th = T["secret"]
    rainbow = ["#FF5252", "#FFD740", "#69F0AE", "#40C4FF", "#E040FB"]
    r, back, front = overlay_base("ui_reveal_secret", th, 11, ray_cols=rainbow, ray_n=20, spin=30, stars=16)
    for c in back.children:
        if c.name == "Glow":
            c.props["Size"] = type(c.props["Size"])(1, 34, 1, 34)
    rnd = random.Random(111)
    for i in range(24):  # starfield inside the face
        s = rnd.uniform(1.5, 4)
        back.add(frame(f"Star{i}", (rnd.uniform(0.03, 0.97), 0, rnd.uniform(0.08, 0.92), 0), (0, s, 0, s), (0.5, 0.5), "#FFFFFF", rnd.uniform(0.1, 0.6), 5,
                       children=[corner(0.5)], Attributes={"Pulse": rnd.uniform(0.5, 2), "PulseMin": 0.0, "PulseMax": 0.9}))
    front.add(crown("Crown", (0.5, 0, 0, 10), 0.7, gem="#FF5252"))
    r.add(p_text("Value", "Secret!\nCosmic Overmind", (0, 0, 0.15, 0), (1, 0, 0.8, 0)))
    return r, 440, 120


def ui_egg_hatch():
    th = T["egg"]
    r, back, front = shell("ui_egg_hatch", 320, 220, th, radius=(0, 18), seed=12, pattern=16, header=30)
    front.add(egg("Egg", (0, 2, 0, 4), 0.3), sparkle("S1", (0, 34, 0, -6), 0.12, "#FFF8E1", phase=0.3))
    r.add(p_text("Title", "Egg 2  (25K coins)", (0, 0, 0, 14), (1, 0, 0, 26)), p_button("Close", "X", (1, -30, 0, 2), (0, 28, 0, 28)))
    for i, (x, t) in enumerate(((0, "Hatch 1"), (0.34, "Hatch 3"), (0.68, "Auto: off"))):
        r.add(p_button(f"B{i}", t, (x, 6 + x * 0, 0, 46), (0.32, -4, 0, 36)))
    r.add(text("Results", "Rare  Pond Puff\nEpic  Rusty Gear\nRare  Wet Boot", (0, 6, 0, 90), (1, -12, 1, -96), font="GothamBold", preview=True))
    return r, 320, 220


def ui_inventory():
    th = T["bag"]
    r, back, front = shell("ui_inventory", 440, 400, th, radius=(0, 20), drip_xs=(0.12, 0.3, 0.55, 0.76, 0.9), seed=13, pattern=24, header=30, shine=6)
    front.add(mold_mascot("Mascot", (0, 4, 0, 4), 0.16), sparkle("S1", (0, 60, 0, -4), 0.07, "#E6FF8A", phase=0.4))
    for i, (x, y) in enumerate(((0, 14), (1, -14))):
        back.add(circle(f"Bolt{i}", (x, 14 if x == 0 else -14, 1, -14), (0, 10, 0, 10), [(0, "#E6FF8A"), (1, "#2E7D32")], z=7, strokeT=2, yy=False))
    r.add(p_text("Title", "Spores  4 / 6 equipped", (0, 0, 0, 14), (1, 0, 0, 26)), p_button("Close", "X", (1, -30, 0, 2), (0, 28, 0, 28)))
    for i in range(6):
        r.add(p_button(f"Row{i}", f"Spore {i + 1}  x{3 + i}   power +{0.5 * (i + 1):.1f}", (0, 4, 0, 80 + i * 44), (1, -8, 0, 40)))
    return r, 440, 400


def ui_store():
    th = T["store"]
    band = stripes("HeaderStripes", (0, 8, 0, 8), (1, -16, 0, 32), "#FF4081", "#C2185B", n=14, rot=60, z=5, t=0.2, radius=10)
    r, back, front = shell("ui_store", 480, 340, th, radius=(0, 20), seed=14, pattern=14, band=band, shine=4.0)
    for i, (x, y, s) in enumerate(((0, 2, 0.13), (0, 30, 0.1), (0, 16, 0.08))):
        front.add(coin(f"Coin{i}", (0, x + 6 + i * 12, 0, y + 2), s * 1.0, z=3 + i))
    front.add(frame("Gem", (0, 46, 0, 4), (0, 22, 0, 22), (0.5, 0.5), "#FFFFFF", 0, 6, rot=45,
                    children=[corner(0, 4), grad([(0, "#E1F5FE"), (0.5, "#40C4FF"), (1, "#01579B")], 45), stroke(STROKE, INK)], Attributes={"Breathe": 1.2}))
    front.add(sparkle("S1", (0, 70, 0, -6), 0.06, "#FFF3A6", phase=0.2), sparkle("S2", (0.4, 0, 1, 6), 0.05, "#FFC1E3", phase=0.8))
    r.add(p_text("Title", "Store", (0, 0, 0, 10), (1, 0, 0, 30)), p_button("Close", "X", (1, -30, 0, 2), (0, 28, 0, 28)))
    for i, t in enumerate(("VIP  x1.25 IS, coins, XP", "Training boost +1x", "Coin boost +1x", "Fill spore slots", "3x hatch", "Auto hatch")):
        r.add(p_button(f"Row{i}", t, (0, 4, 0, 46 + i * 46), (1, -8, 0, 42)))
    return r, 480, 340


def ui_fuse():
    th = T["fuse"]
    r, back, front = shell("ui_fuse", 360, 240, th, radius=(0, 18), seed=15, pattern=12, header=30, pop=True)
    f = frame("FuseBadge", (0, 8, 0, 8), (0.22, 0, 0.22, 0), (0.5, 0.5), "#FFFFFF", 1, 3, yy=True)
    f.add(circle("A", (0.32, 0, 0.5, 0), (0.62, 0, 0.62, 0), [(0, "#FFF3A6"), (1, "#C27C0E")], z=1),
          circle("B", (0.68, 0, 0.5, 0), (0.62, 0, 0.62, 0), [(0, "#FF80AB"), (0.5, "#B388FF"), (1, "#40C4FF")], z=2),
          text("Plus", "+", (0.5, 0, 0.5, 0), (0.5, 0, 0.5, 0), (0.5, 0.5), strokeT=0, z=3))
    front.add(f, sparkle("S1", (0, 70, 0, -4), 0.07, "#FFD23F", phase=0.4))
    r.add(p_text("Title", "Fuse: 5 = 1 Gold, 5 Gold = 1 Rainbow", (0, 0, 0, 14), (1, 0, 0, 26)), p_button("Close", "X", (1, -30, 0, 2), (0, 28, 0, 28)))
    return r, 360, 240


def ui_rebirth():
    th = T["cosmic"]
    r, back, front = shell("ui_rebirth", 360, 240, th, radius=(0, 18), seed=16, pattern=18, header=30, pop=True)
    back.children.insert(0, rays("Rays", 16, ["#B388FF", "#FF80AB", "#40C4FF"], size=1.6, speed=10, t=0.6))
    front.add(ring_badge("RebirthRing", (0, 10, 0, 10), 0.26, ["#FF80AB", "#B388FF", "#40C4FF"]), sparkle("S1", (0, 76, 0, -4), 0.07, "#FFFFFF", phase=0.5))
    r.add(p_text("Title", "Rebirth #13", (0, 0, 0, 14), (1, 0, 0, 26)), p_button("Close", "X", (1, -30, 0, 2), (0, 28, 0, 28)),
          p_text("Body", "Resets Trained IS and Level\nKeeps coins, molds, spores, zones\n+2% IS forever", (0, 10, 0, 60), (1, -20, 0, 100)),
          p_button("Go", "REBIRTH!", (0.5, -80, 1, -54), (0, 160, 0, 40)))
    return r, 360, 240


def ui_portal_recommended():
    th = T["portal"]
    r, back, front = shell("ui_portal_recommended", 300, 80, th, radius=(0, 16), seed=17, pattern=8, pop=True)
    front.add(ring_badge("Vortex", (0, -38, 0.5, 0), 1.2, ["#B388FF", "#E1BEE7", "#651FFF"], speed=90))
    r.add(p_text("Value", "7. Garage\nRecommended IS 2.4M", (0, 0, 0.12, 0), (1, 0, 0.76, 0)))
    return r, 300, 80


def ui_shop_mold():
    th = T["tag"]
    r, back, front = shell("ui_shop_mold", 220, 80, th, radius=(0, 14), seed=18, shine=3.0, pattern=6)
    back.add(circle("Hole", (0, 14, 0.5, 0), (0, 12, 0, 12), [(0, "#000000"), (1, "#1B1B1B")], z=7, strokeT=2, strokeC="#C6FF00", yy=False))
    front.add(coin("Coin", (1, -2, 1, -2), 0.5), sparkle("Sparkle", (1, -6, 0, 4), 0.5, "#F4FF81", phase=0.3))
    r.add(p_text("Value", "Blue Mold\nx4  |  2.5K", (0, 20, 0.1, 0), (1, -30, 0.8, 0)))
    return r, 220, 80


SHELLS = [ui_is_display, ui_coins, ui_xp_level, ui_boosts, ui_vip_badge, ui_health_bar, ui_enemy_bar, ui_disinfected,
          ui_zone_cleared, ui_reveal_legendary, ui_reveal_secret, ui_egg_hatch, ui_inventory, ui_store, ui_fuse, ui_rebirth,
          ui_portal_recommended, ui_shop_mold]


# ------------------------------------------------------------------ build ---
INSTALL_HEAD = '''-- install_ui.luau  (GENERATED by assets/ui/_build/ui_shells.py - edit that, not this)
-- Builds the Mold Evolution UI shells into ReplicatedStorage/Assets/ui, replacing the
-- plain placeholder frames. Paste into View > Command Bar and press Enter (or run it
-- through the Studio MCP). Safe to run again: it replaces only these shells.
-- Nothing in src/ changes: Assets.ui(id) picks the real shell up automatically.
--
-- Each shell is a decorative container. The game sets its Position/Size and adds its
-- own text, bars and buttons on top (ZIndex 1); the art sits in "Back" (ZIndex 0,
-- behind) and "Front" (ZIndex 2, badges that hang outside the edges). "Juice" is a
-- cosmetic LocalScript (pop-in, shine sweeps, spinning rays, pulsing glows) that runs
-- once the game clones the shell into PlayerGui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JUICE = [==[
%s]==]

local function build(spec)
	local inst = Instance.new(spec[1])
	local target: any = inst
	for k, v in spec[2] do
		target[k] = v
	end
	if spec.attrs then
		for k, v in spec.attrs do
			inst:SetAttribute(k, v)
		end
	end
	if spec.kids then
		for _, c in spec.kids do
			build(c).Parent = inst
		end
	end
	return inst
end

local SHELLS = {
'''

INSTALL_TAIL = '''}

local assets = ReplicatedStorage:FindFirstChild("Assets")
if not assets then
	assets = Instance.new("Folder")
	assets.Name = "Assets"
	assets.Parent = ReplicatedStorage
end
local folder = assets:FindFirstChild("ui")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "ui"
	folder.Parent = assets
end

local n = 0
for _, spec in SHELLS do
	local shell = build(spec)
	local juice = Instance.new("LocalScript")
	juice.Name = "Juice"
	juice.Source = JUICE
	juice.Parent = shell
	local old = folder:FindFirstChild(shell.Name)
	if old then
		old:Destroy()
	end
	shell.Parent = folder
	n += 1
end
print(("[install_ui] installed %d UI shells into ReplicatedStorage.Assets.ui"):format(n))
'''


def main():
    from PIL import Image, ImageDraw, ImageFont
    juice = open(os.path.join(HERE, "juice.luau"), encoding="utf-8").read()
    built = [(fn.__name__,) + fn() for fn in SHELLS]
    lua = INSTALL_HEAD % juice + "".join("\t" + to_lua(node, "\t") + ",\n" for _, node, w, h in built) + INSTALL_TAIL
    with open(os.path.join(OUT, "install_ui.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write(lua)
    prev = os.path.join(OUT, "previews")
    os.makedirs(prev, exist_ok=True)
    tiles = []
    for name, node, w, h in built:
        pad = 90 if ("reveal" in name or "cleared" in name or "disinfected" in name or "health" in name) else 60
        img = render_shell(node, w, h, scale=2, pad=pad)
        img.save(os.path.join(prev, f"{name}.png"))
        tiles.append((name, img))
        print("preview", name, img.size)
    # overview sheet
    cols = 3
    cw = 1100
    rows = []
    for i in range(0, len(tiles), cols):
        rows.append(tiles[i:i + cols])
    sheet_h = 0
    lay = []
    for row in rows:
        hmax = 0
        for name, img in row:
            s = min(1.0, (cw / cols - 20) / img.width)
            hmax = max(hmax, int(img.height * s) + 34)
        lay.append(hmax)
        sheet_h += hmax
    sheet = Image.new("RGB", (cw, sheet_h), (18, 20, 30))
    d = ImageDraw.Draw(sheet)
    f = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 18)
    y = 0
    for row, hmax in zip(rows, lay):
        for k, (name, img) in enumerate(row):
            s = min(1.0, (cw / cols - 20) / img.width)
            im = img.resize((int(img.width * s), int(img.height * s)))
            x = int(k * cw / cols + 10)
            sheet.paste(im.convert("RGB"), (x, y + 30))
            d.text((x, y + 6), name, fill=(235, 235, 245), font=f)
        y += hmax
    sheet.save(os.path.join(prev, "_all.png"))
    print("sheet", sheet.size, "lua", len(lua))


if __name__ == "__main__":
    main()
