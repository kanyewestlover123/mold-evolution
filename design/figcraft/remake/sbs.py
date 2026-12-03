"""Side-by-side builder for the Mold Evolution UI remake.
Usage: python sbs.py out.png "Title" current.png remake.png [ref.png|-] "diff 1|diff 2|..."
Columns: CURRENT (in game or mockup) | REMAKE (FigCraft) | TUTORIAL REFERENCE (optional)."""
import sys
from PIL import Image, ImageDraw, ImageFont
ROOT = "C:/Users/Selim/Documents/amdsel-roblox/"
PIX = ImageFont.truetype(ROOT + "design/figcraft/assets/PressStart2P-Regular.ttf", 16)
PIXS = ImageFont.truetype(ROOT + "design/figcraft/assets/PressStart2P-Regular.ttf", 11)
BODY = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 17)
out, title, cur, rem = sys.argv[1:5]
ref = sys.argv[5] if len(sys.argv) > 5 and sys.argv[5] != "-" else None
diffs = [d for d in (sys.argv[6].split("|") if len(sys.argv) > 6 else []) if d]
H = 420
def fit(path):
    im = Image.open(path).convert("RGBA")
    s = H / im.height
    return im.resize((max(1, round(im.width * s)), H), Image.LANCZOS)
cols = [("CURRENT", fit(cur), "#FF6B6B"), ("REMAKE (FIGCRAFT)", fit(rem), "#6DFF2E")]
if ref:
    cols.append(("TUTORIAL REFERENCE", fit(ref), "#7CC4FF"))
pad = 24
W = pad + sum(c[1].width + pad for c in cols)
lines = []
for d in diffs:
    words, cur_line = d.split(), ""
    for w in words:
        t = (cur_line + " " + w).strip()
        if BODY.getlength("•  " + t) > W - 2 * pad:
            lines.append(cur_line); cur_line = w
        else:
            cur_line = t
    lines.append(cur_line)
    lines.append(None)
textH = (36 + sum(26 if l is not None else 6 for l in lines)) if diffs else 0
img = Image.new("RGBA", (W, 70 + H + 50 + textH), "#1E2226")
d = ImageDraw.Draw(img)
def outlined(xy, text, font, fill):
    d.text(xy, text, font=font, fill=fill, stroke_width=3, stroke_fill="black")
outlined((pad, 22), title.upper(), PIX, "white")
x = pad
for name, im, col in cols:
    outlined((x, 62), name, PIXS, col)
    d.rectangle([x - 3, 82, x + im.width + 2, 85 + H + 2], fill="black")
    img.alpha_composite(im, (x, 85))
    x += im.width + pad
y = 85 + H + 30
if diffs:
    outlined((pad, y), "DIFFERENCES FIXED IN THE REMAKE", PIXS, "#FFE27A")
    y += 30
    first = True
    for l in lines:
        if l is None:
            y += 6; first = True; continue
        d.text((pad, y), ("•  " if first else "    ") + l, font=BODY, fill="#EDEDED")
        first = False
        y += 26
img.convert("RGB").save(out)
print(out, img.size)
