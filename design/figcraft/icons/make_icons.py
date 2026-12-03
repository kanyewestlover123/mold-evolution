"""HUD and store icons for +1 Mold Evolution, in the style of the Shop UI tutorial
references (red basket, gold padlock, gift, cash stack): chunky glossy objects,
a thick dark ink outline, a light-to-saturated body gradient, a darker side face
for depth and a white gloss highlight.

Writes one 256x256 SVG per icon to design/figcraft/icons/svg/. The SVGs are
imported into "Mold Evolution UI remake.figcraft" (page "Icons (reference
style)"), reviewed there and exported to design/figcraft/icons/png/.

Icon names match Ui.icon() names in src/client/Ui.luau.
"""

import math
import os
import re

OUT = os.path.join(os.path.dirname(__file__), "svg")
INK = "#1B1030"
W = 9  # outline weight at 256 px


def svg(name, defs, body):
    text = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" '
        'viewBox="0 0 256 256">\n'
        f"<defs>{defs}</defs>\n{body}\n</svg>\n"
    )
    with open(os.path.join(OUT, f"{name}.svg"), "w", encoding="utf-8") as f:
        f.write(text)


def lin(gid, stops, x1=0, y1=0, x2=0, y2=1):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return (
        f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}'
        "</linearGradient>"
    )


def rad(gid, stops, cx=0.35, cy=0.3, r=0.8):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return f'<radialGradient id="{gid}" cx="{cx}" cy="{cy}" r="{r}">{s}</radialGradient>'


def ink(extra=""):
    m = re.search(r'stroke-width="([0-9.]+)"', extra)
    width = m.group(1) if m else W
    extra = re.sub(r'stroke-width="[0-9.]+"', "", extra)
    return f'stroke="{INK}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round" {extra}'


def gloss(cx, cy, rx, ry, rot=-25, op=0.55):
    return (
        f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#FFFFFF" '
        f'opacity="{op}" transform="rotate({rot} {cx} {cy})"/>'
    )


def sparkle(cx, cy, r, color="#FFFFFF", op=1.0):
    k = r * 0.28
    d = (
        f"M{cx},{cy - r} Q{cx + k},{cy - k} {cx + r},{cy} Q{cx + k},{cy + k} {cx},{cy + r} "
        f"Q{cx - k},{cy + k} {cx - r},{cy} Q{cx - k},{cy - k} {cx},{cy - r} Z"
    )
    return f'<path d="{d}" fill="{color}" opacity="{op}" {ink("stroke-width=\"4\"")}/>'


def ring_path(cx, cy, r, a0, a1):
    x0, y0 = cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0))
    x1, y1 = cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1))
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return f"M{x0:.1f},{y0:.1f} A{r},{r} 0 {large} 1 {x1:.1f},{y1:.1f}"


def arrow_head(cx, cy, r, a, size, color):
    # Wide triangle whose base sits on the arc end, pointing clockwise.
    ra = math.radians(a)
    x, y = cx + r * math.cos(ra), cy + r * math.sin(ra)
    tx, ty = -math.sin(ra), math.cos(ra)  # clockwise tangent (y down)
    nx, ny = math.cos(ra), math.sin(ra)
    tip = (x + tx * size * 1.25, y + ty * size * 1.25)
    b1 = (x + nx * size, y + ny * size)
    b2 = (x - nx * size, y - ny * size)
    pts = " ".join(f"{px:.1f},{py:.1f}" for px, py in (tip, b1, b2))
    return f'<polygon points="{pts}" fill="{color}" {ink()}/>'


def thick_stroke(d, width, color, hi=None):
    out = f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{width + 2 * W}" stroke-linecap="round" stroke-linejoin="round"/>'
    out += f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
    if hi:
        out += f'<path d="{d}" fill="none" stroke="{hi}" stroke-width="{max(3, width * 0.28):.0f}" stroke-linecap="round" opacity="0.7" transform="translate(-2 -{width * 0.22:.0f})"/>'
    return out


def scallop(cx, cy, r, bumps, depth, phase=0.0):
    pts = []
    for i in range(bumps):
        a0 = 2 * math.pi * i / bumps + phase
        a1 = 2 * math.pi * (i + 1) / bumps + phase
        am = (a0 + a1) / 2
        p0 = (cx + r * math.cos(a0), cy + r * math.sin(a0))
        pm = (cx + (r + depth) * math.cos(am), cy + (r + depth) * math.sin(am))
        p1 = (cx + r * math.cos(a1), cy + r * math.sin(a1))
        if i == 0:
            pts.append(f"M{p0[0]:.1f},{p0[1]:.1f}")
        pts.append(f"Q{pm[0]:.1f},{pm[1]:.1f} {p1[0]:.1f},{p1[1]:.1f}")
    return " ".join(pts) + " Z"


def eye(cx, cy, rx, ry, look=(3, 4)):
    return (
        f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#FFFFFF" {ink("stroke-width=\"6\"")}/>'
        f'<ellipse cx="{cx + look[0]}" cy="{cy + look[1]}" rx="{rx * 0.55}" ry="{ry * 0.6}" fill="{INK}"/>'
        f'<circle cx="{cx + look[0] - rx * 0.2}" cy="{cy + look[1] - ry * 0.25}" r="{rx * 0.2}" fill="#FFFFFF"/>'
    )


# ---------------------------------------------------------------- store: basket (matches the reference basket)
def store():
    defs = (
        lin("rim", [(0, "#FF8FB3"), (1, "#E3245E")])
        + lin("body", [(0, "#FF5C90"), (0.6, "#E8255F"), (1, "#B3123F")])
        + lin("handle", [(0, "#F4F7FB"), (1, "#9AA6B8")])
    )
    body = []
    body.append(thick_stroke("M70,104 C70,30 186,30 186,104", 18, "url(#handle)", "#FFFFFF"))
    body.append(f'<path d="M48,80 L208,80 L226,102 L30,102 Z" fill="#7E0C30" {ink()}/>')
    body.append(
        f'<path d="M42,122 L214,122 L196,222 Q194,234 182,234 L74,234 Q62,234 60,222 Z" fill="url(#body)" {ink()}/>'
    )
    # Woven holes, shrinking toward the bottom like the reference.
    for r, (y, h) in enumerate(((134, 24), (166, 22), (196, 20))):
        left = 42 + (y - 122) * 18 / 102 + 12
        right = 214 - (y - 122) * 18 / 102 - 12
        n = 5
        gap = 8
        w = (right - left - gap * (n - 1)) / n
        for c in range(n):
            x = left + c * (w + gap)
            body.append(
                f'<rect x="{x:.1f}" y="{y}" width="{w:.1f}" height="{h}" rx="4" fill="#8E0E36" stroke="{INK}" stroke-width="4"/>'
            )
    body.append(f'<rect x="24" y="92" width="208" height="34" rx="12" fill="url(#rim)" {ink()}/>')
    body.append('<rect x="36" y="98" width="150" height="8" rx="4" fill="#FFFFFF" opacity="0.6"/>')
    body.append('<path d="M62,132 L74,132 L70,222 L64,222 Z" fill="#FFFFFF" opacity="0.35"/>')
    body.append(sparkle(214, 58, 14))
    svg("store", defs, "".join(body))


# ---------------------------------------------------------------- spores: fluffy spore critter
def spores():
    defs = rad("fuzz", [(0, "#F4FFE0"), (0.45, "#9BF06A"), (1, "#2E9E1A")], 0.35, 0.3, 0.85)
    body = []
    # Stalks with little spore balls.
    for x0, x1, y1, col in ((104, 86, 46, "#FF7AD9"), (128, 130, 34, "#FFE45C"), (152, 172, 48, "#7AD7FF")):
        body.append(thick_stroke(f"M{x0},96 Q{(x0 + x1) / 2},{(96 + y1) / 2 - 6} {x1},{y1}", 7, "#7BEA8E"))
        body.append(f'<circle cx="{x1}" cy="{y1}" r="13" fill="{col}" {ink("stroke-width=\"6\"")}/>')
        body.append(f'<circle cx="{x1 - 4}" cy="{y1 - 4}" r="4" fill="#FFFFFF" opacity="0.8"/>')
    body.append(f'<path d="{scallop(128, 150, 80, 16, 14, 0.1)}" fill="url(#fuzz)" {ink()}/>')
    for sx, sy, sr in ((88, 186, 7), (178, 182, 6), (160, 208, 5), (100, 126, 5), (190, 140, 5)):
        body.append(f'<circle cx="{sx}" cy="{sy}" r="{sr}" fill="#D9FFB8" opacity="0.9"/>')
    body.append(gloss(98, 112, 30, 16, -30, 0.55))
    body.append(eye(104, 148, 22, 26, (4, 5)))
    body.append(eye(154, 148, 22, 26, (4, 5)))
    body.append('<ellipse cx="82" cy="182" rx="12" ry="7" fill="#FF7AA8" opacity="0.75"/>')
    body.append('<ellipse cx="176" cy="182" rx="12" ry="7" fill="#FF7AA8" opacity="0.75"/>')
    body.append(f'<path d="M114,190 Q129,204 144,190" fill="none" {ink("stroke-width=\"7\"")}/>')
    body.append(sparkle(214, 92, 13))
    svg("spores", defs, "".join(body))


# ---------------------------------------------------------------- rebirth: glowing orb with cycle arrows
def rebirth():
    defs = (
        rad("orb", [(0, "#FFFFFF"), (0.3, "#9FF3FF"), (0.7, "#2E8BFF"), (1, "#1A3FB8")], 0.36, 0.32, 0.8)
        + rad("core", [(0, "#FFF6B0"), (1, "#FFB800")], 0.4, 0.35, 0.7)
    )
    body = []
    cx, cy = 128, 132
    body.append(f'<circle cx="{cx}" cy="{cy}" r="64" fill="url(#orb)" {ink()}/>')
    # A little mold sprout growing inside the orb (new life).
    body.append(f'<path d="M128,166 Q122,140 130,118" fill="none" stroke="{INK}" stroke-width="20" stroke-linecap="round"/>')
    body.append('<path d="M128,166 Q122,140 130,118" fill="none" stroke="#7BEA8E" stroke-width="10" stroke-linecap="round"/>')
    body.append(f'<path d="M130,126 Q98,96 86,116 Q100,140 130,126 Z" fill="#3FD10F" {ink("stroke-width=\"6\"")}/>')
    body.append(f'<path d="M130,120 Q160,88 176,106 Q160,132 130,120 Z" fill="#3FD10F" {ink("stroke-width=\"6\"")}/>')
    body.append(gloss(104, 106, 20, 11, -35, 0.7))
    r = 96
    gold = "#FFC21A"
    body.append(thick_stroke(ring_path(cx, cy, r, 190, 312), 22, gold, "#FFF1A8"))
    body.append(thick_stroke(ring_path(cx, cy, r, 10, 132), 22, gold, "#FFF1A8"))
    body.append(arrow_head(cx, cy, r, 312, 26, gold))
    body.append(arrow_head(cx, cy, r, 132, 26, gold))
    body.append(sparkle(222, 196, 13))
    body.append(sparkle(34, 64, 11))
    svg("rebirth", defs, "".join(body))


# ---------------------------------------------------------------- teleport: swirl portal in an arch
def teleport():
    defs = (
        lin("arch", [(0, "#D8B4FF"), (0.5, "#8A3CF5"), (1, "#4E14B0")])
        + rad("void", [(0, "#FFFFFF"), (0.25, "#7AF2FF"), (0.6, "#5A2DE0"), (1, "#24085C")], 0.5, 0.55, 0.6)
        + lin("step", [(0, "#F2E6FF"), (1, "#A88BD6")])
    )
    body = []
    arch = "M48,226 L48,112 A80,80 0 0 1 208,112 L208,226 Z"
    inner = "M76,226 L76,116 A52,52 0 0 1 180,116 L180,226 Z"
    body.append(f'<path d="{arch}" fill="url(#arch)" {ink()}/>')
    body.append(f'<path d="{inner}" fill="url(#void)" {ink("stroke-width=\"6\"")}/>')
    # Spiral arms.
    for k, col in enumerate(("#FFFFFF", "#FF8CF7")):
        pts = []
        for i in range(60):
            t = i / 59
            a = t * 3.2 * math.pi + k * math.pi
            rr = 4 + t * 46
            pts.append((128 + rr * math.cos(a), 156 + rr * math.sin(a) * 1.15))
        d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)
        body.append(f'<path d="{d}" fill="none" stroke="{col}" stroke-width="7" stroke-linecap="round" opacity="0.85"/>')
    # Stone blocks on the arch.
    for a in (200, 240, 270, 300, 340):
        x = 128 + 66 * math.cos(math.radians(a))
        y = 112 + 66 * math.sin(math.radians(a))
        body.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="7" fill="#F0E0FF" stroke="{INK}" stroke-width="4"/>')
    body.append('<path d="M58,120 A70,70 0 0 1 100,52" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" opacity="0.55"/>')
    body.append(f'<rect x="30" y="214" width="196" height="26" rx="9" fill="url(#step)" {ink()}/>')
    body.append(sparkle(214, 48, 14))
    body.append(sparkle(36, 70, 10))
    svg("teleport", defs, "".join(body))


# ---------------------------------------------------------------- coin: thick gold coin with the diamond stamp
def coin_shapes(cx, cy, r, edge, idp):
    out = []
    out.append(f'<ellipse cx="{cx}" cy="{cy + edge}" rx="{r}" ry="{r}" fill="#B35A00" {ink()}/>')
    out.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r}" ry="{r}" fill="url(#{idp}face)" {ink()}/>')
    out.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r * 0.74}" ry="{r * 0.74}" fill="url(#{idp}inner)" stroke="#B86A00" stroke-width="{r * 0.07:.1f}"/>')
    s = r * 0.36
    out.append(
        f'<rect x="{cx - s}" y="{cy - s}" width="{2 * s}" height="{2 * s}" rx="{s * 0.28}" fill="#FFF6D0" '
        f'transform="rotate(45 {cx} {cy})" {ink(f"stroke-width=\"{max(4, r * 0.08):.0f}\"")}/>'
    )
    out.append(gloss(cx - r * 0.38, cy - r * 0.42, r * 0.32, r * 0.14, -40, 0.7))
    return "".join(out)


def coin_defs(idp):
    return rad(f"{idp}face", [(0, "#FFF3A6"), (0.5, "#FFC21A"), (1, "#F08A00")], 0.35, 0.3, 0.85) + rad(
        f"{idp}inner", [(0, "#FFE27A"), (1, "#FFA800")], 0.4, 0.35, 0.8
    )


def coin():
    svg("coin", coin_defs("c"), coin_shapes(126, 118, 98, 18, "c") + sparkle(216, 40, 15))


# ---------------------------------------------------------------- infection (strength): slime mold blob
def infection():
    defs = rad("slime", [(0, "#E6FFCC"), (0.4, "#5BE33A"), (1, "#138A2C")], 0.35, 0.3, 0.85)
    body = []
    d = (
        "M40,182 C30,120 70,52 128,52 C186,52 226,120 216,182 "
        "C214,204 204,212 196,206 C194,228 176,232 172,214 C168,226 148,230 146,214 "
        "C140,236 112,236 108,214 C104,228 82,226 82,210 C70,218 52,212 52,200 C42,200 40,192 40,182 Z"
    )
    body.append(f'<path d="{d}" fill="url(#slime)" {ink()}/>')
    for sx, sy, sr in ((76, 120, 9), (170, 96, 7), (190, 150, 10), (64, 168, 6), (150, 186, 6)):
        body.append(f'<circle cx="{sx}" cy="{sy}" r="{sr}" fill="#B6FF6E" stroke="{INK}" stroke-width="3"/>')
    body.append(gloss(94, 86, 30, 14, -28, 0.6))
    # Determined eyes (brows) for "strength".
    body.append(eye(102, 136, 20, 22, (3, 3)))
    body.append(eye(154, 136, 20, 22, (3, 3)))
    body.append(f'<path d="M80,108 L120,118" {ink("stroke-width=\"10\"")}/>')
    body.append(f'<path d="M176,108 L136,118" {ink("stroke-width=\"10\"")}/>')
    body.append(f'<path d="M108,176 Q128,192 148,176" fill="#7E1030" {ink("stroke-width=\"6\"")}/>')
    body.append(sparkle(212, 50, 14))
    svg("infection", defs, "".join(body))


# ---------------------------------------------------------------- training boost: lightning bolt
def bolt_path(dx=0, dy=0):
    pts = [(150, 18), (64, 140), (120, 140), (96, 238), (196, 102), (138, 102), (172, 18)]
    return "M" + " L".join(f"{x + dx},{y + dy}" for x, y in pts) + " Z"


def training_boost():
    defs = lin("bolt", [(0, "#FFF7B0"), (0.5, "#FFD500"), (1, "#FF9F00")], 0, 0, 0.3, 1)
    body = [
        f'<path d="{bolt_path(10, 10)}" fill="#C46A00" {ink()}/>',
        f'<path d="{bolt_path()}" fill="url(#bolt)" {ink()}/>',
        '<path d="M150,32 L162,32 L118,108 L104,108 Z" fill="#FFFFFF" opacity="0.6"/>',
        sparkle(214, 196, 15),
        sparkle(48, 54, 11),
    ]
    svg("trainingBoost", defs, "".join(body))


# ---------------------------------------------------------------- coin boost: coin stack with an up arrow
def coin_boost():
    defs = coin_defs("s") + lin("arrow", [(0, "#D9FFB0"), (1, "#22A300")])
    body = []
    for y in (196, 168, 140):
        body.append(f'<ellipse cx="106" cy="{y + 14}" rx="76" ry="30" fill="#B35A00" {ink()}/>')
        body.append(f'<ellipse cx="106" cy="{y}" rx="76" ry="30" fill="url(#sface)" {ink()}/>')
        body.append(f'<ellipse cx="106" cy="{y}" rx="50" ry="18" fill="none" stroke="#C47800" stroke-width="5"/>')
    body.append(gloss(76, 132, 22, 7, -8, 0.7))
    arrow = "M190,28 L240,92 L210,92 L210,150 L170,150 L170,92 L140,92 Z"
    body.append(f'<path d="{arrow}" fill="url(#arrow)" {ink()}/>')
    body.append('<path d="M190,44 L160,84 L176,84 Z" fill="#FFFFFF" opacity="0.6"/>')
    body.append(sparkle(36, 70, 13))
    svg("coinBoost", defs, "".join(body))


# ---------------------------------------------------------------- vip: jewelled crown
def vip():
    defs = lin("crown", [(0, "#FFF3A6"), (0.45, "#FFC21A"), (1, "#E07800")]) + lin("band", [(0, "#FFD84D"), (1, "#C46A00")])
    body = []
    crown = "M30,96 L76,150 L128,66 L180,150 L226,96 L208,196 L48,196 Z"
    body.append(f'<path d="{crown}" fill="url(#crown)" {ink()}/>')
    body.append(f'<rect x="40" y="184" width="176" height="40" rx="10" fill="url(#band)" {ink()}/>')
    for x, y in ((30, 92), (128, 60), (226, 92)):
        body.append(f'<circle cx="{x}" cy="{y}" r="15" fill="#FFE27A" {ink()}/>')
        body.append(f'<circle cx="{x - 4}" cy="{y - 5}" r="5" fill="#FFFFFF" opacity="0.8"/>')
    for x, col in ((84, "#FF2E63"), (128, "#2E8BFF"), (172, "#3FD10F")):
        body.append(f'<rect x="{x - 12}" y="192" width="24" height="24" rx="5" fill="{col}" transform="rotate(45 {x} 204)" {ink("stroke-width=\"5\"")}/>')
    body.append('<path d="M128,86 L150,130 L132,130 Z" fill="#FFFFFF" opacity="0.5"/>')
    body.append('<rect x="52" y="190" width="70" height="6" rx="3" fill="#FFFFFF" opacity="0.6"/>')
    body.append(sparkle(216, 40, 14))
    svg("vip", defs, "".join(body))


# ---------------------------------------------------------------- slot fill: gold padlock (matches the reference padlock)
def slot_fill():
    defs = (
        lin("lock", [(0, "#FFF0A0"), (0.5, "#FFC21A"), (1, "#E08A00")])
        + lin("shackle", [(0, "#E8F4FF"), (1, "#7FA7C8")])
        + lin("plus", [(0, "#D9FFB0"), (1, "#22A300")])
    )
    body = []
    body.append(thick_stroke("M80,118 L80,86 A46,46 0 0 1 172,86 L172,96", 22, "url(#shackle)", "#FFFFFF"))
    body.append(f'<rect x="44" y="110" width="168" height="126" rx="26" fill="#B35A00" {ink()}/>')
    body.append(f'<rect x="44" y="104" width="168" height="120" rx="26" fill="url(#lock)" {ink()}/>')
    body.append(f'<path d="M128,140 m-18,0 a18,18 0 1 1 36,0 a18,18 0 0 1 -8,15 l6,30 l-32,0 l6,-30 a18,18 0 0 1 -8,-15 Z" fill="#D9262E" {ink("stroke-width=\"6\"")}/>')
    body.append('<rect x="58" y="116" width="80" height="10" rx="5" fill="#FFFFFF" opacity="0.6"/>')
    body.append(f'<circle cx="204" cy="74" r="34" fill="url(#plus)" {ink()}/>')
    body.append(f'<path d="M204,56 L204,92 M186,74 L222,74" fill="none" stroke="#FFFFFF" stroke-width="11" stroke-linecap="round"/>')
    svg("slotFill", defs, "".join(body))


# ---------------------------------------------------------------- eggs
def egg(cx, cy, rx, ry, fill_id, spots, rot=0):
    d = (
        f"M{cx},{cy - ry} C{cx + rx * 0.9},{cy - ry} {cx + rx * 1.05},{cy + ry * 0.2} {cx + rx},{cy + ry * 0.35} "
        f"C{cx + rx * 0.9},{cy + ry} {cx - rx * 0.9},{cy + ry} {cx - rx},{cy + ry * 0.35} "
        f"C{cx - rx * 1.05},{cy + ry * 0.2} {cx - rx * 0.9},{cy - ry} {cx},{cy - ry} Z"
    )
    out = f'<g transform="rotate({rot} {cx} {cy})">'
    out += f'<path d="{d}" fill="url(#{fill_id})" {ink()}/>'
    for sx, sy, sr, col in spots:
        out += f'<circle cx="{cx + sx * rx}" cy="{cy + sy * ry}" r="{sr * rx}" fill="{col}" stroke="{INK}" stroke-width="4"/>'
    out += gloss(cx - rx * 0.4, cy - ry * 0.45, rx * 0.25, ry * 0.15, -30, 0.65)
    return out + "</g>"


def egg_defs():
    return (
        rad("eggA", [(0, "#FFFFFF"), (0.6, "#F3F7E8"), (1, "#C9D6B0")], 0.35, 0.3, 0.9)
        + rad("eggB", [(0, "#FFE3F7"), (1, "#E87AD9")], 0.35, 0.3, 0.9)
        + rad("eggC", [(0, "#FFF8C0"), (1, "#FFB800")], 0.35, 0.3, 0.9)
    )


def hatch3x():
    green = [(-0.3, 0.1, 0.16, "#5BE33A"), (0.35, -0.2, 0.12, "#5BE33A"), (0.15, 0.5, 0.1, "#5BE33A")]
    pink = [(-0.2, 0.2, 0.16, "#C400C4"), (0.3, -0.25, 0.12, "#C400C4")]
    gold = [(0.2, 0.15, 0.16, "#F08A00"), (-0.3, -0.25, 0.12, "#F08A00")]
    body = [
        egg(64, 140, 44, 58, "eggB", pink, -14),
        egg(192, 140, 44, 58, "eggC", gold, 14),
        egg(128, 150, 56, 74, "eggA", green),
        sparkle(220, 46, 14),
        sparkle(36, 56, 10),
    ]
    svg("hatch3x", egg_defs(), "".join(body))


def auto_hatch():
    green = [(-0.3, 0.1, 0.16, "#5BE33A"), (0.35, -0.2, 0.12, "#5BE33A"), (0.15, 0.5, 0.1, "#5BE33A")]
    body = [egg(128, 136, 52, 70, "eggA", green)]
    blue = "#3DA0FF"
    cx, cy, r = 128, 132, 100
    body.append(thick_stroke(ring_path(cx, cy, r, 196, 318), 18, blue, "#CFEFFF"))
    body.append(thick_stroke(ring_path(cx, cy, r, 16, 138), 18, blue, "#CFEFFF"))
    body.append(arrow_head(cx, cy, r, 318, 23, blue))
    body.append(arrow_head(cx, cy, r, 138, 23, blue))
    svg("autoHatch", egg_defs(), "".join(body))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for fn in (store, spores, rebirth, teleport, coin, infection, training_boost, coin_boost, vip, slot_fill, hatch3x, auto_hatch):
        fn()
    print("wrote", sorted(os.listdir(OUT)))
