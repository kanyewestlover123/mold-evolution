"""S16: generate the effect textures used by the dopamine pass.

All textures are white with an alpha channel so Roblox Color/ImageColor3 tints them.
Run: python tools/s16_make_textures.py  -> assets/s16/*.png
"""
import math
import os
import random

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "s16")
os.makedirs(OUT, exist_ok=True)


def save(name, alpha):
    a = np.clip(alpha, 0, 1)
    img = np.zeros((a.shape[0], a.shape[1], 4), dtype=np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, name + ".png"))
    print("wrote", name, a.shape)


def grid(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return (x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1  # -1..1


# 1. rain streak: thin vertical line, faint tail at the top, bright rounded head at the bottom
w, h = 32, 256
x, y = grid(w, h)
across = np.clip(1 - np.abs(x) / 0.95, 0, 1) ** 0.6  # uses the whole width so it stays visible far away
along = 0.25 + 0.75 * np.clip((y + 1) / 2, 0, 1) ** 1.2  # faint tail at the top -> solid at the bottom
end = np.clip((1 - y) / 0.06, 0, 1) * np.clip((y + 1) / 0.1, 0, 1)
save("rain_streak2", across * along * end)

# 2. ripple ring: a thin soft ring, slightly thicker on one side (looks like a splash ring)
s = 128
x, y = grid(s, s)
r = np.sqrt(x * x + y * y)
ring = np.exp(-((r - 0.78) / 0.07) ** 2)
inner = np.exp(-((r - 0.55) / 0.05) ** 2) * 0.35
save("ripple", ring + inner)

# 3. soft dot for splash droplets and motes
x, y = grid(64, 64)
r = np.sqrt(x * x + y * y)
save("dot", np.clip(1 - r, 0, 1) ** 1.5)

# 4. sunburst: 14 rays, alternating wide/thin, bright core, fade to the edge
s = 512
x, y = grid(s, s)
r = np.sqrt(x * x + y * y)
ang = np.arctan2(y, x)
n = 14
phase = (ang / (2 * math.pi) * n) % 1.0
idx = np.floor((ang / (2 * math.pi) * n) % n).astype(int)
width = np.where(idx % 2 == 0, 0.32, 0.16)
ray = np.clip(1 - np.abs(phase - 0.5) / width, 0, 1)
ray = np.clip(ray * 3, 0, 1) * np.where(idx % 2 == 0, 1.0, 0.7)
fall = np.clip(1 - r, 0, 1) ** 0.9
core = np.exp(-(r / 0.22) ** 2)
save("sunburst", np.clip(ray * fall + core * 0.9, 0, 1) * (r < 1))

# 5. speed lines: radial streaks around the screen edge, clear middle (TFFA reveal card)
s = 1024
x, y = grid(s, s)
r = np.sqrt(x * x + y * y)
ang = (np.arctan2(y, x) + math.pi) / (2 * math.pi)  # 0..1
rnd = random.Random(16)
lines = np.zeros_like(r)
for _ in range(90):
    c = rnd.random()
    wdt = rnd.uniform(0.0015, 0.006)
    start = rnd.uniform(0.62, 0.95)
    d = np.abs(((ang - c + 0.5) % 1.0) - 0.5)
    taper = np.clip((r - start) / 0.35, 0, 1)
    lines = np.maximum(lines, np.clip(1 - d / (wdt * (0.3 + taper)), 0, 1) * taper)
save("speedlines", lines * 0.9)

# 6. four-point glint with a soft halo
s = 128
x, y = grid(s, s)
ax, ay = np.abs(x), np.abs(y)
star = np.clip(1 - (np.sqrt(ax) + np.sqrt(ay)) / 0.95, 0, 1) ** 0.8
halo = np.exp(-((x * x + y * y) / 0.08)) * 0.45
save("glint", np.clip(star * 1.6 + halo, 0, 1))

# 7. chunky stud square (confetti, cash bits): a square with a lighter raised stud
s = 64
x, y = grid(s, s)
sq = ((np.abs(x) < 0.86) & (np.abs(y) < 0.86)).astype(np.float32)
save("square", sq)

# 8. soft round cloud puff for the weather deck
s = 256
x, y = grid(s, s)
acc = np.zeros_like(x)
for cx, cy, rr in [(-0.35, 0.15, 0.45), (0.05, -0.05, 0.6), (0.42, 0.18, 0.42), (0.0, 0.3, 0.5)]:
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
    acc = np.maximum(acc, np.clip(1 - d / rr, 0, 1) ** 0.6)
acc *= np.clip((0.62 - y) / 0.25, 0, 1)  # flat-ish bottom
save("cloud", acc)
