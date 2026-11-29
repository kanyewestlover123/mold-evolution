# uitree.py - one UI tree, two outputs: the Studio installer (Luau) and the PNG mockup.
# The mockup is rendered from exactly the nodes the installer builds, so they cannot
# disagree about a size, a colour or a layout (roblox-ui skill rule). Nodes flagged
# preview=True are the CODE's content (labels, bars, buttons the controllers add at
# runtime), drawn only in the mockup so each shell is judged with its real contents.

import math
import os

from PIL import Image, ImageDraw, ImageFont, ImageFilter

FONT_DIR = os.path.join(os.path.expanduser("~"), ".claude", "skills", "roblox-ui", "references", "fonts")
FREDOKA = os.path.join(FONT_DIR, "FredokaOne-Regular.ttf")
GOTHAM = "C:/Windows/Fonts/GOTHICB.TTF"  # stand-in for Enum.Font.GothamBold in previews


# ------------------------------------------------------------------ types ---
class U2:
    def __init__(self, sx=0.0, ox=0.0, sy=0.0, oy=0.0):
        self.v = (sx, ox, sy, oy)


class V2:
    def __init__(self, x, y):
        self.v = (x, y)


class UD:
    def __init__(self, s, o=0.0):
        self.v = (s, o)


class C3:
    def __init__(self, hexc):
        h = hexc.lstrip("#")
        self.rgb = tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class CS:
    def __init__(self, keys):  # [(t, hex)]
        self.keys = [(t, C3(h).rgb) for t, h in keys]


class NS:
    def __init__(self, keys):  # [(t, v)]
        self.keys = list(keys)


class EN:
    def __init__(self, enum, item):
        self.enum, self.item = enum, item


def lerp(a, b, t):
    return a + (b - a) * t


def sample(keys, t):
    t = max(0.0, min(1.0, t))
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t <= t1:
            k = 0 if t1 == t0 else (t - t0) / (t1 - t0)
            if isinstance(a, tuple):
                return tuple(lerp(x, y, k) for x, y in zip(a, b))
            return lerp(a, b, k)
    return keys[-1][1]


# ------------------------------------------------------------------ nodes ---
class Node:
    def __init__(self, cls, name=None, children=None, preview=False, **props):
        self.cls = cls
        self.name = name
        self.props = props
        self.children = list(children or [])
        self.preview = preview

    def add(self, *kids):
        self.children += [k for k in kids if k is not None]
        return self

    def child(self, cls):
        for c in self.children:
            if c.cls == cls:
                return c
        return None


def frame(name, pos=(0, 0, 0, 0), size=(1, 0, 1, 0), anchor=(0, 0), bg="#FFFFFF", t=0.0, z=1, rot=0.0,
          yy=False, xx=False, children=None, preview=False, **extra):
    p = dict(Position=U2(*pos), Size=U2(*size), AnchorPoint=V2(*anchor), BackgroundColor3=C3(bg),
             BackgroundTransparency=t, BorderSizePixel=0, ZIndex=z, Rotation=rot)
    if yy:
        p["SizeConstraint"] = EN("SizeConstraint", "RelativeYY")
    if xx:
        p["SizeConstraint"] = EN("SizeConstraint", "RelativeXX")
    p.update(extra)
    return Node("Frame", name, children, preview, **p)


def corner(s=0.0, o=0.0):
    return Node("UICorner", None, CornerRadius=UD(s, o))


def grad(colors, rot=90, transp=None, offset=(0, 0), attrs=None):
    p = dict(Color=CS(colors), Rotation=rot, Offset=V2(*offset))
    if transp is not None:
        p["Transparency"] = NS(transp)
    if attrs:
        p["Attributes"] = attrs
    return Node("UIGradient", None, **p)


def stroke(thick, color="#000000", t=0.0, colors=None, rot=90, attrs=None):
    s = Node("UIStroke", None, Thickness=thick, Color=C3(color), Transparency=t,
             ApplyStrokeMode=EN("ApplyStrokeMode", "Border"), LineJoinMode=EN("LineJoinMode", "Round"))
    if colors:
        s.add(grad(colors, rot, attrs=attrs))
    return s


def text(name, txt, pos=(0, 0, 0, 0), size=(1, 0, 1, 0), anchor=(0, 0), color="#FFFFFF", font="FredokaOne",
         strokeT=1.0, strokeC="#000000", z=1, rot=0.0, scaled=True, tsize=14, preview=False, yy=False):
    p = dict(Position=U2(*pos), Size=U2(*size), AnchorPoint=V2(*anchor), BackgroundTransparency=1, Text=txt,
             TextColor3=C3(color), Font=EN("Font", font), TextScaled=scaled, TextSize=tsize,
             TextStrokeTransparency=strokeT, TextStrokeColor3=C3(strokeC), ZIndex=z, Rotation=rot)
    if yy:
        p["SizeConstraint"] = EN("SizeConstraint", "RelativeYY")
    return Node("TextLabel", name, None, preview, **p)


# ---------------------------------------------------------------- to Luau ---
def lua_val(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(round(v, 4))
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(v, U2):
        return "UDim2.new(%s, %s, %s, %s)" % tuple(lua_val(x) for x in v.v)
    if isinstance(v, V2):
        return "Vector2.new(%s, %s)" % tuple(lua_val(x) for x in v.v)
    if isinstance(v, UD):
        return "UDim.new(%s, %s)" % tuple(lua_val(x) for x in v.v)
    if isinstance(v, C3):
        return "Color3.fromRGB(%d, %d, %d)" % v.rgb
    if isinstance(v, CS):
        return "ColorSequence.new({%s})" % ", ".join("ColorSequenceKeypoint.new(%s, Color3.fromRGB(%d, %d, %d))" % ((lua_val(t),) + c) for t, c in v.keys)
    if isinstance(v, NS):
        return "NumberSequence.new({%s})" % ", ".join("NumberSequenceKeypoint.new(%s, %s)" % (lua_val(t), lua_val(x)) for t, x in v.keys)
    if isinstance(v, EN):
        return "Enum.%s.%s" % (v.enum, v.item)
    raise TypeError(v)


def to_lua(node, ind="\t"):
    """A nested Luau table: {class, props, children}; the installer's build() walks it."""
    props = []
    if node.name:
        props.append("Name = %s" % lua_val(node.name))
    attrs = node.props.get("Attributes")
    for k, v in node.props.items():
        if k == "Attributes":
            continue
        props.append("%s = %s" % (k, lua_val(v)))
    s = "{ %s, { %s }" % (lua_val(node.cls), ", ".join(props))
    if attrs:
        s += ", attrs = { %s }" % ", ".join("%s = %s" % (k, lua_val(v)) for k, v in attrs.items())
    kids = [c for c in node.children if not c.preview]
    if kids:
        s += ", kids = {\n" + "".join(ind + "\t" + to_lua(c, ind + "\t") + ",\n" for c in kids) + ind + "}"
    return s + " }"


# ---------------------------------------------------------------- to PNG ---
SS = 2  # supersampling


def _font(path, px):
    try:
        return ImageFont.truetype(path, max(1, int(px)))
    except OSError:
        return ImageFont.load_default()


def _rect(node, pr):
    px, py, pw, ph = pr
    sx, ox, sy, oy = node.props.get("Size", U2(1, 0, 1, 0)).v
    ox, oy = ox * SS, oy * SS
    con = node.props.get("SizeConstraint")
    if con and con.item == "RelativeYY":
        w, h = sx * ph + ox, sy * ph + oy
    elif con and con.item == "RelativeXX":
        w, h = sx * pw + ox, sy * pw + oy
    else:
        w, h = sx * pw + ox, sy * ph + oy
    qx, qox, qy, qoy = node.props.get("Position", U2()).v
    qox, qoy = qox * SS, qoy * SS
    ax, ay = node.props.get("AnchorPoint", V2(0, 0)).v
    return (px + qx * pw + qox - ax * w, py + qy * ph + qoy - ay * h, w, h)


def _grad_img(w, h, g, base_rgb, base_a):
    """RGBA image of a UIGradient over a w x h box (multiplies the base colour)."""
    w, h = max(1, int(w)), max(1, int(h))
    rot = math.radians(g.props.get("Rotation", 0))
    dx, dy = math.cos(rot), math.sin(rot)
    ox, oy = g.props.get("Offset", V2(0, 0)).v
    cols = g.props["Color"].keys
    tr = g.props.get("Transparency")
    img = Image.new("RGBA", (w, h))
    px = img.load()
    # sample on a coarse grid then upscale for speed
    gw, gh = max(2, min(w, 96)), max(2, min(h, 96))
    small = Image.new("RGBA", (gw, gh))
    sp = small.load()
    half = abs(dx) * 0.5 + abs(dy) * 0.5
    for j in range(gh):
        for i in range(gw):
            u, v = (i + 0.5) / gw - 0.5 - ox, (j + 0.5) / gh - 0.5 - oy
            t = ((u * dx + v * dy) / (2 * half)) + 0.5
            c = sample(cols, t)
            a = 1 - (sample(tr.keys, t) if tr else 0)
            sp[i, j] = (int(c[0] * base_rgb[0] / 255), int(c[1] * base_rgb[1] / 255), int(c[2] * base_rgb[2] / 255), int(255 * a * base_a))
    return small.resize((w, h), Image.BILINEAR)


def _radius(node, w, h):
    c = node.child("UICorner")
    if not c:
        return 0
    s, o = c.props["CornerRadius"].v
    return min(min(w, h) / 2, s * min(w, h) + o * SS)


def _shape_mask(w, h, r):
    m = Image.new("L", (max(1, int(w)), max(1, int(h))), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, int(w) - 1, int(h) - 1], radius=int(r), fill=255)
    return m


def render(node, canvas, pr, preview=True):
    """Draw node (Frame/TextLabel) with its subtree into canvas (RGBA, already SS-scaled)."""
    if node.preview and not preview:
        return
    if node.cls not in ("Frame", "TextLabel"):
        return
    x, y, w, h = _rect(node, pr)
    rot = node.props.get("Rotation", 0) or 0
    layer = Image.new("RGBA", canvas.size) if rot else canvas
    if node.cls == "Frame":
        bt = node.props.get("BackgroundTransparency", 0)
        r = _radius(node, w, h)
        st = node.child("UIStroke")
        if st and w > 1 and h > 1:
            th = st.props["Thickness"] * SS
            sa = 1 - st.props.get("Transparency", 0)
            ow, oh = w + 2 * th, h + 2 * th
            ring = _shape_mask(ow, oh, r + th if r else 0)
            inner = _shape_mask(w, h, r)
            hole = Image.new("L", ring.size, 0)
            hole.paste(inner, (int(th), int(th)))
            ring = Image.composite(Image.new("L", ring.size, 0), ring, hole)  # ring minus the face
            g = st.child("UIGradient")
            if g:
                fill = _grad_img(ow, oh, g, (255, 255, 255), sa)
            else:
                fill = Image.new("RGBA", ring.size, st.props["Color"].rgb + (int(255 * sa),))
            a = Image.composite(fill.getchannel("A"), Image.new("L", ring.size, 0), ring)
            fill.putalpha(a)
            layer.alpha_composite(fill, (int(x - th), int(y - th)))
        if bt < 1 and w >= 1 and h >= 1:
            base = node.props["BackgroundColor3"].rgb
            g = node.child("UIGradient")
            if g:
                fill = _grad_img(w, h, g, base, 1 - bt)
            else:
                fill = Image.new("RGBA", (max(1, int(w)), max(1, int(h))), base + (int(255 * (1 - bt)),))
            m = _shape_mask(w, h, r)
            a = Image.composite(fill.getchannel("A"), Image.new("L", m.size, 0), m)
            fill.putalpha(a)
            layer.alpha_composite(fill, (int(x), int(y)))
    else:
        txt = node.props.get("Text", "")
        if txt:
            font_name = node.props["Font"].item
            path = FREDOKA if font_name.startswith("Fredoka") else GOTHAM
            lines = txt.split("\n")
            size = h / len(lines) * 0.92 if node.props.get("TextScaled") else node.props.get("TextSize", 14) * SS
            d = ImageDraw.Draw(layer)
            while size > 4:
                f = _font(path, size)
                widths = [d.textlength(l, font=f) for l in lines]
                if max(widths) <= w * 0.98 or not node.props.get("TextScaled"):
                    break
                size *= 0.92
            f = _font(path, size)
            col = node.props["TextColor3"].rgb
            sw = int(max(1, size * 0.08)) if node.props.get("TextStrokeTransparency", 1) < 1 else 0
            lh = size * 1.0
            y0 = y + h / 2 - lh * len(lines) / 2
            for i, l in enumerate(lines):
                tw = d.textlength(l, font=f)
                d.text((x + w / 2 - tw / 2, y0 + i * lh + lh * 0.02), l, font=f, fill=col + (255,), stroke_width=sw, stroke_fill=node.props["TextStrokeColor3"].rgb + (255,))
    kids = [c for c in node.children if c.cls in ("Frame", "TextLabel")]
    kids.sort(key=lambda c: c.props.get("ZIndex", 1))
    for c in kids:
        render(c, layer, (x, y, w, h), preview)
    if rot:
        cx, cy = x + w / 2, y + h / 2
        layer = layer.rotate(-rot, resample=Image.BICUBIC, center=(cx, cy))
        canvas.alpha_composite(layer)


def render_shell(node, w, h, scale=2, pad=60, bg=("#2A3550", "#121826")):
    global SS
    W, H = int((w + 2 * pad) * scale * SS), int((h + 2 * pad) * scale * SS)
    img = Image.new("RGBA", (W, H))
    top, bot = C3(bg[0]).rgb, C3(bg[1]).rgb
    d = ImageDraw.Draw(img)
    for j in range(H):
        c = tuple(int(lerp(a, b, j / H)) for a, b in zip(top, bot))
        d.line([(0, j), (W, j)], fill=c + (255,))
    old = SS
    SS = scale * old
    render(node, img, (pad * SS, pad * SS, w * SS, h * SS))
    SS = old
    return img.resize((W // old, H // old), Image.LANCZOS)
