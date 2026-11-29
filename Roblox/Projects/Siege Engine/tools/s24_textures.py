"""S24: draws the two beam textures (aurora curtain, Galaxy starfield ring).

Run:  python tools/s24_textures.py
Writes (into the vault, so they are kept):
  References/Images/S24/aurora_curtain.png   white rays, see-through edges, tiles left-right
  References/Images/S24/galaxy_stars.png     white sparkles on clear, tiles left-right
  References/Images/S24/texture_preview.png  both, tinted the way the game tints them, on the sky

Why drawn and not generated: a Beam texture must tile end to end with no seam and needs a
see-through background. Pollinations' free model returned one watermarked diagonal swoosh that
did neither (its flux model now asks for payment). Drawing them in code makes the seam
impossible. The textures are WHITE: Beam.Color does the colouring, so they can never come out
dark or purple, and Config keeps every colour.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parents[1]
IMG = R.parents[1] / 'References' / 'Images' / 'S24'
IMG.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(24)


def periodic_noise(w, octaves):
    """Smooth 1D noise that wraps exactly at w (sum of integer-frequency sines)."""
    x = np.arange(w) / w * 2 * np.pi
    out = np.zeros(w)
    for f, amp in octaves:
        out += amp * np.sin(f * x + rng.uniform(0, 2 * np.pi))
    return out


def aurora(w=512, h=256):
    # x runs along the beam (must wrap), y across the beam's width (top = sky side).
    rays = 0.5 + 0.22 * periodic_noise(w, [(3, 1), (7, 0.6), (13, 0.5), (29, 0.45), (53, 0.3), (97, 0.2)])
    rays = np.clip(rays, 0, 1) ** 1.8  # sharpen: clear bright rays with soft gaps between
    # the curtain's lower edge waves gently, so the bright hem is not a ruler line
    hem = 0.78 + 0.06 * periodic_noise(w, [(2, 1), (5, 0.5)])
    y = np.linspace(0, 1, h)[:, None]
    # bright near the hem, fading softly up into the sky, short fade below the hem
    above = np.clip(y / hem[None, :], 0, 1) ** 1.6
    below = np.clip(1 - (y - hem[None, :]) / 0.14, 0, 1)
    body = np.where(y <= hem[None, :], above, below)
    a = np.clip(body * (0.25 + 0.95 * rays[None, :]), 0, 1)
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA')


def stars(w=512, h=128, count=64):
    # opaque stars and dots only: a see-through tinted band over blue sky reads lilac
    img = Image.new('RGBA', (w, h), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    for i in range(count):
        # spread evenly along the ring with a little jitter, so stars never clump
        cx, cy = (i + rng.uniform(0.1, 0.9)) * w / count, rng.uniform(h * 0.22, h * 0.78)
        big = rng.random() < 0.3
        r = rng.uniform(9, 14) if big else rng.uniform(3, 5.5)
        for ox in (-w, 0, w):  # draw wrapped copies so the seam cannot cut a star
            x = cx + ox
            if big:  # a chunky four-point sparkle
                t = r * 0.28
                d.polygon([(x, cy - r), (x + t, cy - t), (x + r, cy), (x + t, cy + t),
                           (x, cy + r), (x - t, cy + t), (x - r, cy), (x - t, cy - t)], fill=(255, 255, 255, 255))
            else:  # a square dot, in keeping with the blocky style
                d.rectangle([x - r / 2, cy - r / 2, x + r / 2, cy + r / 2], fill=(255, 255, 255, 230))
    return img


def tinted(tex, colors):
    """Multiply the white texture by a left-to-right colour sequence, like Beam.Color does."""
    w, h = tex.size
    a = np.asarray(tex).astype(float) / 255
    stops = np.linspace(0, 1, len(colors))
    t = np.linspace(0, 1, w)
    c = np.stack([np.interp(t, stops, [col[i] for col in colors]) for i in range(3)], -1) / 255
    out = a.copy()
    out[..., :3] = a[..., :3] * c[None, :, :]
    return Image.fromarray((out * 255).astype(np.uint8), 'RGBA')


au = aurora()
st = stars()
au.save(IMG / 'aurora_curtain.png')
st.save(IMG / 'galaxy_stars.png')

# preview: each texture twice side by side (so a seam would show), tinted, on the game's sky
sky = (195, 232, 240)  # Config.WeatherArt.AuroraDay.Sky
sheet = Image.new('RGBA', (1024, 470), sky + (255,))
ribbon = [(110, 240, 190), (120, 210, 255), (255, 240, 150), (255, 170, 210)]  # Config.WeatherFx.RibbonColors order
pair = Image.new('RGBA', (1024, 256))
pair.paste(au, (0, 0))
pair.paste(au, (512, 0))
rib = tinted(pair, ribbon)
ra = np.asarray(rib).copy()
ra[..., 3] = (ra[..., 3] * 0.65).astype(np.uint8)  # WeatherFx.RibbonTransparency = 0.35
sheet.alpha_composite(Image.fromarray(ra, 'RGBA'), (0, 10))
galaxy_bg = Image.new('RGBA', (1024, 160), (70, 115, 245, 255))  # the Galaxy plant's cobalt (the ring sits in front of it)
sp = Image.new('RGBA', (1024, 128))
sp.paste(st, (0, 0))
sp.paste(st, (512, 0))
ring = [(255, 150, 210), (255, 235, 140), (255, 250, 235), (255, 235, 140), (255, 150, 210)]  # Config.MutationLooks.Galaxy.RingColors
galaxy_bg.alpha_composite(tinted(sp, ring), (0, 16))
sheet.alpha_composite(galaxy_bg, (0, 296))
sheet.convert('RGB').save(IMG / 'texture_preview.png')
print('S24_TEXTURES_OK', au.size, st.size)
