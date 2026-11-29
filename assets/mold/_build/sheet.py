# sheet.py - contact sheets from the renders (system Python + Pillow).
#   python sheet.py <render_dir> <out_png> [front|pair]
import os
import sys

from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
mode = sys.argv[3] if len(sys.argv) > 3 else "front"
ids = sorted({f[: -len("_front.png")] for f in os.listdir(src) if f.endswith("_front.png")})
tiles = []
for i in ids:
    a = Image.open(os.path.join(src, f"{i}_front.png")).convert("RGB")
    if mode == "pair":
        b = Image.open(os.path.join(src, f"{i}_back.png")).convert("RGB")
        t = Image.new("RGB", (a.width * 2, a.height))
        t.paste(a, (0, 0))
        t.paste(b, (a.width, 0))
    else:
        t = a
    tiles.append((i, t))
cols = 5 if mode == "front" else 2
w, h = tiles[0][1].size
scale = 0.5
tw, th = int(w * scale), int(h * scale)
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (tw * cols, (th + 26) * rows), (30, 34, 44))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arialbd.ttf", 18)
except Exception:
    font = ImageFont.load_default()
for k, (i, t) in enumerate(tiles):
    x = (k % cols) * tw
    y = (k // cols) * (th + 26)
    sheet.paste(t.resize((tw, th)), (x, y + 26))
    d.text((x + 8, y + 4), i, fill=(240, 240, 240), font=font)
sheet.save(out)
print(out, len(tiles))
