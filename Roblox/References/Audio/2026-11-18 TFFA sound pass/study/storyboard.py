"""Frames every `step` seconds stacked above the matching spectrogram strip.
usage: python storyboard.py <video> <study_dir> <label> [step]"""
import os, subprocess, sys, glob
from PIL import Image, ImageDraw

video, d, label = sys.argv[1], sys.argv[2], sys.argv[3]
step = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
fd = os.path.join(d, f"{label}_sb")
os.makedirs(fd, exist_ok=True)
for spec in sorted(glob.glob(os.path.join(d, f"{label}_spec_*.png"))):
    s = int(spec[-6:-4])
    t0 = s * 12.0
    times = [t0 + step * k + step / 2 for k in range(int(12 / step))]
    frames = []
    for t in times:
        p = os.path.join(fd, f"{t:07.2f}.jpg")
        subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-ss", str(t), "-i", video, "-frames:v", "1",
                        "-vf", "scale=-2:150,format=yuvj420p", p], check=False)
        if os.path.exists(p):
            frames.append((t, Image.open(p)))
    sp = Image.open(spec)
    # spectrogram plot area spans roughly x=55..1105 of 1120 px at dpi 70
    left, right = 56, 1104
    fw = (right - left) / (12 / step)
    row_h = 150
    out = Image.new("RGB", (sp.width, row_h + 14 + sp.height), "black")
    dr = ImageDraw.Draw(out)
    for t, im in frames:
        im = im.resize((int(fw) - 2, int(im.height * (fw - 2) / im.width)))
        x = int(left + (t - t0 - step / 2) / step * fw)
        out.paste(im, (x, 0))
        dr.text((x + 2, row_h + 1), f"{t:.1f}", fill="yellow")
    out.paste(sp, (0, row_h + 14))
    out.save(os.path.join(d, f"{label}_board_{s:02d}.jpg"), quality=82)
print("ok")
