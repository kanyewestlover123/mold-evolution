# sheet.py - contact sheet from renders (system Python + Pillow).
#   python sheet.py <render_dir> <out_png> [--prefix spore_] [--cols 5] [--view front]
import os
import sys

from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
a = sys.argv[3:]
prefix = a[a.index("--prefix") + 1] if "--prefix" in a else ""
cols = int(a[a.index("--cols") + 1]) if "--cols" in a else 5
view = a[a.index("--view") + 1] if "--view" in a else "front"
match = a[a.index("--match") + 1] if "--match" in a else None
exclude = a[a.index("--exclude") + 1].split(",") if "--exclude" in a else []
suf = f"_{view}.png"
ids = sorted({f[: -len(suf)] for f in os.listdir(src) if f.endswith(suf) and f.startswith(prefix)})
if match:
    ids = [i for i in ids if i.endswith(match)]
ids = [i for i in ids if not any(i.endswith(e) for e in exclude)]
tiles = [(i, Image.open(os.path.join(src, i + suf)).convert("RGB")) for i in ids]
w, h = tiles[0][1].size
tw, th = min(w, 320), min(h, 320)
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (tw * cols, (th + 26) * rows), (30, 34, 44))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arialbd.ttf", 15)
except Exception:
    font = ImageFont.load_default()
for k, (i, t) in enumerate(tiles):
    x = (k % cols) * tw
    y = (k // cols) * (th + 26)
    sheet.paste(t.resize((tw, th)), (x, y + 26))
    d.text((x + 6, y + 5), i, fill=(240, 240, 240), font=font)
sheet.save(out)
print(out, len(tiles))
