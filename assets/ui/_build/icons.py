# icons.py - ui_icons: the game icon (512) and three 1920x1080 thumbnails.
# Composites the transparent Blender renders (icon_renders.py) over drawn backgrounds:
# sunbursts, radial glows, spore particles and big outlined slime-gradient title text.
#   blender --background --python assets/ui/_build/icon_renders.py   (once, or when models change)
#   python assets/ui/_build/icons.py

import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "icons"))
REN = os.path.join(OUT, "_renders")
FONT = os.path.join(os.path.expanduser("~"), ".claude", "skills", "roblox-ui", "references", "fonts", "FredokaOne-Regular.ttf")
if not os.path.exists(FONT):
    FONT = "C:/Windows/Fonts/arialbd.ttf"


def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def vgrad(w, h, stops):
    """Vertical multi-stop gradient image."""
    col = Image.new("RGB", (1, h))
    px = col.load()
    for j in range(h):
        t = j / max(1, h - 1)
        for k in range(len(stops) - 1):
            t0, c0 = stops[k]
            t1, c1 = stops[k + 1]
            if t0 <= t <= t1:
                px[0, j] = lerp(hx(c0), hx(c1), (t - t0) / max(1e-6, t1 - t0))
                break
    return col.resize((w, h))


def radial(w, h, cx, cy, r, inner, outer, power=1.6):
    small = Image.new("RGB", (w // 8, h // 8))
    px = small.load()
    for j in range(small.height):
        for i in range(small.width):
            d = math.hypot(i * 8 - cx, j * 8 - cy) / r
            px[i, j] = lerp(hx(inner), hx(outer), min(1, d) ** (1 / power))
    return small.resize((w, h), Image.BICUBIC)


def sunburst(w, h, cx, cy, n, color, alpha, spin=0.0):
    layer = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(layer)
    R = math.hypot(w, h)
    for k in range(n):
        a0 = spin + 2 * math.pi * k / n
        a1 = a0 + math.pi / n
        d.polygon([(cx, cy), (cx + math.cos(a0) * R, cy + math.sin(a0) * R), (cx + math.cos(a1) * R, cy + math.sin(a1) * R)],
                  fill=hx(color) + (alpha,))
    # fade rays toward the edges
    mask = radial(w, h, cx, cy, R * 0.55, "#FFFFFF", "#000000", 1.0).convert("L")
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    return layer


def glow(img, radius, color, strength=1.0):
    """Coloured outer glow from an RGBA image's alpha (same size; pad first if it must spill)."""
    a = img.getchannel("A").filter(ImageFilter.GaussianBlur(radius))
    a = a.point(lambda v: min(255, int(v * strength)))
    g = Image.new("RGBA", img.size, hx(color) + (0,))
    g.putalpha(a)
    return g


def padded(img, p):
    out = Image.new("RGBA", (img.width + 2 * p, img.height + 2 * p))
    out.alpha_composite(img, (p, p))
    return out


def sparkle(d, x, y, s, color="#FFFFFF"):
    c = hx(color) + (255,)
    d.polygon([(x, y - s), (x + s * 0.18, y - s * 0.18), (x + s, y), (x + s * 0.18, y + s * 0.18), (x, y + s),
               (x - s * 0.18, y + s * 0.18), (x - s, y), (x - s * 0.18, y - s * 0.18)], fill=c)
    d.ellipse([x - s * 0.2, y - s * 0.2, x + s * 0.2, y + s * 0.2], fill=(255, 255, 255, 255))


def particles(img, n, seed, colors, rmin=3, rmax=12, area=None, blur=True):
    w, h = img.size
    rnd = random.Random(seed)
    layer = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(layer)
    x0, y0, x1, y1 = area or (0, 0, w, h)
    for _ in range(n):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        r = rnd.uniform(rmin, rmax)
        c = hx(rnd.choice(colors))
        d.ellipse([x - r, y - r, x + r, y + r], fill=c + (rnd.randint(110, 230),))
        d.ellipse([x - r * 0.45 - r * 0.2, y - r * 0.45 - r * 0.2, x - r * 0.1, y - r * 0.1], fill=(255, 255, 255, 160))
    if blur:
        img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(4)))
    img.alpha_composite(layer)


def sparkles(img, n, seed, colors, smin, smax, area=None):
    rnd = random.Random(seed)
    w, h = img.size
    layer = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(layer)
    x0, y0, x1, y1 = area or (0, 0, w, h)
    for _ in range(n):
        sparkle(d, rnd.uniform(x0, x1), rnd.uniform(y0, y1), rnd.uniform(smin, smax), rnd.choice(colors))
    img.alpha_composite(glow(layer, 6, "#FFFFFF", 1.5))
    img.alpha_composite(layer)


def cutout(name, height=None, width=None):
    im = Image.open(os.path.join(REN, f"{name}.png")).convert("RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    if height:
        im = im.resize((int(im.width * height / im.height), height), Image.LANCZOS)
    elif width:
        im = im.resize((width, int(im.height * width / im.width)), Image.LANCZOS)
    return im


def paste_hero(base, im, x, y, glow_col, glow_r=28, shadow=True):
    """Paste centred at x, bottom at y, with coloured glow and a contact shadow."""
    px, py = int(x - im.width / 2), int(y - im.height)
    if shadow:
        sh = Image.new("RGBA", base.size)
        ImageDraw.Draw(sh).ellipse([x - im.width * 0.42, y - im.height * 0.05, x + im.width * 0.42, y + im.height * 0.07], fill=(0, 0, 0, 150))
        base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(max(4, im.width // 25))))
    g = Image.new("RGBA", base.size)
    g.alpha_composite(im, (px, py))
    base.alpha_composite(glow(g, glow_r, glow_col, 2.2))
    base.alpha_composite(g)


def title(text, size, fill_stops, outline="#14051F", ow=None, tilt=0, shine=True, drips=0, drip_col=None, seed=1):
    """Big chunky text: gradient fill, thick dark outline, inner highlight, drop shadow, optional slime drips."""
    f = ImageFont.truetype(FONT, size)
    ow = ow or max(4, size // 9)
    tmp = ImageDraw.Draw(Image.new("L", (1, 1)))
    l, t, r, b = tmp.textbbox((0, 0), text, font=f)
    pad = ow * 3 + size // 2
    W, H = r - l + pad * 2, b - t + pad * 2
    m = Image.new("L", (W, H))
    ImageDraw.Draw(m).text((pad - l, pad - t), text, font=f, fill=255)
    out_m = Image.new("L", (W, H))
    ImageDraw.Draw(out_m).text((pad - l, pad - t), text, font=f, fill=255, stroke_width=ow, stroke_fill=255)
    if drips:
        rnd = random.Random(seed)
        dm = ImageDraw.Draw(m)
        do = ImageDraw.Draw(out_m)
        bb = m.getbbox()
        cols = [i for i in range(bb[0], bb[2], 3) if m.getpixel((i, min(H - 1, pad - t + (b - t) - 4))) > 0]
        for _ in range(drips):
            if not cols:
                break
            x = rnd.choice(cols)
            y0 = pad - t + (b - t) - size * 0.12
            L = rnd.uniform(0.15, 0.42) * size
            wdt = rnd.uniform(0.05, 0.08) * size
            dm.rounded_rectangle([x - wdt / 2, y0, x + wdt / 2, y0 + L], radius=wdt / 2, fill=255)
            dm.ellipse([x - wdt * 0.75, y0 + L - wdt * 0.9, x + wdt * 0.75, y0 + L + wdt * 0.6], fill=255)
            do.rounded_rectangle([x - wdt / 2 - ow, y0, x + wdt / 2 + ow, y0 + L + ow], radius=wdt / 2 + ow, fill=255)
            do.ellipse([x - wdt * 0.75 - ow, y0 + L - wdt * 0.9 - ow, x + wdt * 0.75 + ow, y0 + L + wdt * 0.6 + ow], fill=255)
    img = Image.new("RGBA", (W, H))
    # drop shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh.putalpha(out_m.filter(ImageFilter.GaussianBlur(ow * 0.6)).point(lambda v: int(v * 0.7)))
    img.alpha_composite(sh, (int(ow * 0.4), int(ow * 0.9)))
    # outline with a lighter bevel line on top
    o = Image.new("RGBA", (W, H), hx(outline) + (255,))
    o.putalpha(out_m)
    img.alpha_composite(o)
    # gradient fill
    bb = m.getbbox()
    g = vgrad(W, bb[3] - bb[1] + 1, fill_stops)
    fill = Image.new("RGBA", (W, H))
    fill.paste(g, (0, bb[1]))
    fill.putalpha(m)
    img.alpha_composite(fill)
    if shine:  # glossy top highlight: the fill mask shifted down, clipped to the upper half
        hl = Image.new("L", (W, H))
        hl.paste(m, (0, int(size * 0.06)))
        inner = ImageChops.multiply(m, ImageChops.invert(hl))
        top = Image.new("L", (W, H))
        ImageDraw.Draw(top).rectangle([0, 0, W, bb[1] + (bb[3] - bb[1]) * 0.55], fill=255)
        inner = ImageChops.multiply(inner, top).filter(ImageFilter.GaussianBlur(1.2))
        wl = Image.new("RGBA", (W, H), (255, 255, 255, 0))
        wl.putalpha(inner.point(lambda v: int(v * 0.85)))
        img.alpha_composite(wl)
        # broad gloss band
        band = Image.new("L", (W, H))
        ImageDraw.Draw(band).rectangle([0, bb[1], W, bb[1] + (bb[3] - bb[1]) * 0.38], fill=90)
        band = ImageChops.multiply(band, m)
        wl2 = Image.new("RGBA", (W, H), (255, 255, 255, 0))
        wl2.putalpha(band)
        img.alpha_composite(wl2)
    if tilt:
        img = img.rotate(tilt, resample=Image.BICUBIC, expand=True)
    return img.crop(img.getchannel("A").getbbox())


def badge_plus1(d_size):
    """Gold '+1' coin badge with a burst behind it."""
    S = d_size
    img = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(img)
    cx = cy = S / 2
    pts = []
    for k in range(32):
        r = S * (0.5 if k % 2 == 0 else 0.4)
        a = math.pi * k / 16
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(pts, fill=hx("#14051F") + (255,))
    pts2 = [(cx + (x - cx) * 0.9, cy + (y - cy) * 0.9) for x, y in pts]
    burst = Image.new("RGBA", (S, S))
    ImageDraw.Draw(burst).polygon(pts2, fill=(255, 255, 255, 255))
    g = vgrad(S, S, [(0, "#FFF7B0"), (0.5, "#FFC928"), (1, "#E07800")]).convert("RGBA")
    g.putalpha(burst.getchannel("A"))
    img.alpha_composite(g)
    t = title("+1", int(S * 0.5), [(0, "#FFFFFF"), (0.5, "#C8FF6A"), (1, "#3FBF1F")], ow=int(S * 0.045))
    img.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))
    return img


def logo(w):
    """'+1 MOLD EVOLUTION' lockup."""
    mold = title("MOLD", int(w * 0.24), [(0, "#F4FF9A"), (0.45, "#7CFF3A"), (1, "#1E9C2E")], drips=7, seed=3, tilt=3)
    evo = title("EVOLUTION", int(w * 0.12), [(0, "#FFFFFF"), (0.4, "#E9B3FF"), (1, "#8E24D8")], tilt=3)
    plus = badge_plus1(int(w * 0.27))
    H = mold.height + evo.height
    img = Image.new("RGBA", (w + plus.width, H + plus.height // 3))
    img.alpha_composite(mold, (int(plus.width * 0.72), 0))
    img.alpha_composite(evo, (int(plus.width * 0.72 + (mold.width - evo.width) / 2), int(mold.height * 0.84)))
    img.alpha_composite(plus, (0, int(mold.height * 0.02)))
    img = padded(img.crop(img.getchannel("A").getbbox()), 50)
    out = Image.new("RGBA", img.size)
    out.alpha_composite(glow(img, 18, "#B6FF3B", 1.3))
    out.alpha_composite(img)
    return out


def vignette(img, k=0.55):
    w, h = img.size
    v = radial(w, h, w / 2, h / 2, math.hypot(w, h) * 0.55, "#FFFFFF", "#000000", 1.2).convert("L")
    v = v.point(lambda x: int(255 - (255 - x) * k))
    dark = Image.new("RGBA", img.size, (0, 0, 0, 255))
    dark.putalpha(ImageChops.invert(v))
    img.alpha_composite(dark)


# ------------------------------------------------------------------ icon ---
def icon():
    S = 1024
    img = radial(S, S, S * 0.5, S * 0.55, S * 0.75, "#7B2BD9", "#14052E").convert("RGBA")
    img.alpha_composite(sunburst(S, S, S * 0.5, S * 0.58, 18, "#C9A2FF", 70, 0.1))
    img.alpha_composite(sunburst(S, S, S * 0.5, S * 0.58, 18, "#7CFF3A", 40, 0.1 + math.pi / 18))
    # glowing agar disc the king sits on
    disc = Image.new("RGBA", (S, S))
    ImageDraw.Draw(disc).ellipse([S * 0.12, S * 0.78, S * 0.88, S * 1.02], fill=hx("#7CFF3A") + (200,))
    img.alpha_composite(disc.filter(ImageFilter.GaussianBlur(40)))
    particles(img, 46, 7, ["#B6FF3B", "#FFD23F", "#7CF7FF", "#FF80AB"], 4, 14)
    king = cutout("hero_king", width=int(S * 0.9))
    paste_hero(img, king, S * 0.5, S * 0.94, "#E9B3FF", 34)
    sparkles(img, 9, 11, ["#FFFFFF", "#FFF59D", "#B6FF3B"], 14, 34, (40, 40, S - 40, S * 0.6))
    plus = badge_plus1(int(S * 0.36)).rotate(-12, resample=Image.BICUBIC)
    padded = Image.new("RGBA", (plus.width + 120, plus.height + 120))
    padded.alpha_composite(plus, (60, 60))
    img.alpha_composite(glow(padded, 22, "#FFD23F", 1.6), (int(S * 0.02) - 60, int(S * 0.02) - 60))
    img.alpha_composite(padded, (int(S * 0.02) - 60, int(S * 0.02) - 60))
    vignette(img, 0.6)
    # rounded-square frame so it reads well on the Roblox grid
    frame = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(frame)
    d.rounded_rectangle([10, 10, S - 10, S - 10], radius=120, outline=hx("#B6FF3B") + (255,), width=14)
    img.alpha_composite(glow(frame, 10, "#B6FF3B", 2))
    img.alpha_composite(frame)
    return img.convert("RGB").resize((512, 512), Image.LANCZOS)


# ------------------------------------------------------------ thumbnails ---
def thumb_evolve():
    W, H = 1920, 1080
    img = vgrad(W, H, [(0, "#2A0B52"), (0.55, "#5B1FA8"), (1, "#0E2A12")]).convert("RGBA")
    img.alpha_composite(sunburst(W, H, W * 0.78, H * 0.62, 24, "#FFD23F", 55))
    img.alpha_composite(sunburst(W, H, W * 0.78, H * 0.62, 24, "#B6FF3B", 30, math.pi / 24))
    floor = Image.new("RGBA", (W, H))
    ImageDraw.Draw(floor).ellipse([-200, H * 0.8, W + 200, H * 1.35], fill=hx("#3FBF1F") + (230,))
    img.alpha_composite(floor.filter(ImageFilter.GaussianBlur(30)))
    particles(img, 80, 21, ["#B6FF3B", "#FFD23F", "#7CF7FF", "#FF80AB", "#E9B3FF"], 4, 16)
    line = cutout("lineup", width=int(W * 0.96))
    # glowing evolution arrows behind the lineup
    arr = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(arr)
    y = H * 0.74
    for k, x in enumerate((0.18, 0.32, 0.47, 0.63)):
        X = W * x + 40
        s = 26 + k * 8
        d.polygon([(X - s, y - s), (X + s * 0.4, y), (X - s, y + s), (X - s * 0.4, y)], fill=hx("#FFE57F") + (255,))
    img.alpha_composite(glow(arr, 10, "#FFD23F", 2))
    img.alpha_composite(arr)
    paste_hero(img, line, W * 0.5, H * 0.97, "#FFFFFF", 22)
    sparkles(img, 14, 23, ["#FFFFFF", "#FFF59D", "#B6FF3B"], 12, 34, (0, 0, W, H * 0.6))
    lg = logo(1000)
    img.alpha_composite(lg, (int(W / 2 - lg.width / 2), -16))
    tag = title("EVOLVE YOUR MOLD!", 74, [(0, "#FFFFFF"), (1, "#FFD23F")], tilt=0)
    img.alpha_composite(tag, (int(W / 2 - tag.width / 2), lg.height - 60))
    vignette(img, 0.5)
    return img.convert("RGB")


def thumb_infect():
    W, H = 1920, 1080
    img = Image.new("RGBA", (W, H))
    left = radial(W, H, W * 0.24, H * 0.6, W * 0.6, "#3FBF1F", "#0B2410").convert("RGBA")
    right = radial(W, H, W * 0.76, H * 0.6, W * 0.6, "#18C8FF", "#06142E").convert("RGBA")
    m = Image.new("L", (W, H))
    ImageDraw.Draw(m).polygon([(0, 0), (W * 0.56, 0), (W * 0.44, H), (0, H)], fill=255)
    img = Image.composite(left, right, m.filter(ImageFilter.GaussianBlur(3)))
    img.alpha_composite(sunburst(W, H, W * 0.24, H * 0.6, 16, "#B6FF3B", 40))
    img.alpha_composite(sunburst(W, H, W * 0.76, H * 0.6, 16, "#84FFFF", 40, 0.2))
    # lightning split down the middle
    bolt = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(bolt)
    pts = [(W * 0.56, -10), (W * 0.5, H * 0.3), (W * 0.535, H * 0.33), (W * 0.47, H * 0.65), (W * 0.505, H * 0.68), (W * 0.44, H + 10)]
    d.line(pts, fill=(255, 255, 255, 255), width=14, joint="curve")
    img.alpha_composite(glow(bolt, 22, "#FFE57F", 3))
    img.alpha_composite(bolt)
    particles(img, 40, 31, ["#B6FF3B", "#7CFF3A"], 5, 18, (0, 0, W * 0.45, H))
    particles(img, 40, 32, ["#84FFFF", "#FFFFFF"], 5, 18, (W * 0.55, 0, W, H))
    # infection aura around the hero
    aura = Image.new("RGBA", (W, H))
    ad = ImageDraw.Draw(aura)
    cx, cy, r = W * 0.25, H * 0.74, 360
    ad.ellipse([cx - r, cy - r * 0.32, cx + r, cy + r * 0.32], outline=hx("#B6FF3B") + (255,), width=12)
    ad.ellipse([cx - r * 0.96, cy - r * 0.3, cx + r * 0.96, cy + r * 0.3], fill=hx("#B6FF3B") + (60,))
    img.alpha_composite(glow(aura, 16, "#B6FF3B", 2.4))
    img.alpha_composite(aura)
    mini = cutout("minions", width=int(W * 0.5))
    paste_hero(img, mini, W * 0.73, H * 1.0, "#84FFFF", 14)
    boss = cutout("boss", height=int(H * 0.72))
    paste_hero(img, boss, W * 0.76, H * 0.86, "#FF4081", 26)
    hero = cutout("hero_bread", height=int(H * 0.6))
    paste_hero(img, hero, W * 0.25, H * 0.86, "#B6FF3B", 30)
    vs = padded(title("VS", 240, [(0, "#FFFFFF"), (0.5, "#FFE57F"), (1, "#FF6D00")], tilt=-8), 80)
    img.alpha_composite(glow(vs, 26, "#FF6D00", 2), (int(W * 0.5 - vs.width / 2), int(H * 0.36) - 80))
    img.alpha_composite(vs, (int(W * 0.5 - vs.width / 2), int(H * 0.36) - 80))
    t = title("INFECT THEM ALL!", 150, [(0, "#F4FF9A"), (0.5, "#7CFF3A"), (1, "#1E9C2E")], drips=9, seed=5, tilt=2)
    img.alpha_composite(t, (int(W / 2 - t.width / 2), 18))
    sparkles(img, 10, 33, ["#FFFFFF", "#FFF59D"], 12, 30, (0, H * 0.25, W, H * 0.7))
    vignette(img, 0.5)
    return img.convert("RGB")


def thumb_hatch():
    W, H = 1920, 1080
    img = radial(W, H, W * 0.5, H * 0.55, W * 0.6, "#FF9E40", "#2A0B52").convert("RGBA")
    img.alpha_composite(sunburst(W, H, W * 0.5, H * 0.55, 28, "#FFF59D", 80))
    img.alpha_composite(sunburst(W, H, W * 0.5, H * 0.55, 14, "#FF4081", 40, 0.11))
    # rainbow halo
    halo = Image.new("RGBA", (W, H))
    hd = ImageDraw.Draw(halo)
    for i, c in enumerate(("#FF5252", "#FFD740", "#69F0AE", "#40C4FF", "#E040FB")):
        r = 470 - i * 22
        hd.ellipse([W / 2 - r, H * 0.55 - r, W / 2 + r, H * 0.55 + r], outline=hx(c) + (200,), width=18)
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(6)))
    particles(img, 90, 41, ["#FFD23F", "#FF80AB", "#7CF7FF", "#B6FF3B", "#E9B3FF"], 4, 16)
    eggs = cutout("eggs", width=int(W * 0.66))
    paste_hero(img, eggs, W * 0.5, H * 0.78, "#FFF59D", 30)
    spores = cutout("spores", width=int(W * 0.86))
    paste_hero(img, spores, W * 0.5, H * 1.0, "#FFFFFF", 16)
    sparkles(img, 22, 43, ["#FFFFFF", "#FFF59D", "#FF80AB", "#84FFFF"], 14, 40, (0, 0, W, H * 0.8))
    t = title("HATCH SECRET SPORES!", 140, [(0, "#FFFFFF"), (0.45, "#FFE57F"), (1, "#FF6D00")], tilt=-2)
    img.alpha_composite(t, (int(W / 2 - t.width / 2), 20))
    vignette(img, 0.45)
    return img.convert("RGB")


def main():
    os.makedirs(OUT, exist_ok=True)
    outs = {"icon_512.png": icon(), "thumb_01_evolve.png": thumb_evolve(), "thumb_02_infect.png": thumb_infect(), "thumb_03_hatch.png": thumb_hatch()}
    for n, im in outs.items():
        im.save(os.path.join(OUT, n), optimize=True)
        print("saved", n, im.size)
    # preview sheet
    sheet = Image.new("RGB", (1940, 1110), (18, 20, 30))
    sheet.paste(outs["icon_512.png"].resize((540, 540)), (220, 10))
    for (x, y), n in zip(((980, 10), (10, 560), (980, 560)), ("thumb_01_evolve.png", "thumb_02_infect.png", "thumb_03_hatch.png")):
        sheet.paste(outs[n].resize((950, 534)), (x, y))
    sheet.save(os.path.join(OUT, "_all.png"))


if __name__ == "__main__":
    main()
