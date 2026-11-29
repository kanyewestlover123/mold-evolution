"""Close look at one window: 8 frames on top, a fine spectrogram and level below.
usage: python zoom.py <video> <wav> <out.jpg> <t0> <t1>"""
import io, subprocess, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from PIL import Image

video, wav, outp, t0, t1 = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5])
sr, x = wavfile.read(wav)
x = x.astype(np.float64) / 32768.0
seg = x[int(t0 * sr):int(t1 * sr)]
f, t, Z = stft(seg, fs=sr, nperseg=512, noverlap=512 - 64, boundary=None)
M = np.abs(Z) + 1e-9
S = 20 * np.log10(M / np.abs(x).max() / 50)
fig, ax = plt.subplots(2, 1, figsize=(16, 6), sharex=True, gridspec_kw={"height_ratios": [3, 1]})
ax[0].imshow(S, origin="lower", aspect="auto", extent=[t0, t1, 0, f[-1]], vmin=-90, vmax=-10, cmap="magma")
ax[0].set_ylim(0, 10000)
lvl = 20 * np.log10(np.sqrt((M ** 2).mean(axis=0)) + 1e-9)
ax[1].plot(t + t0, lvl - lvl.max(), lw=0.8)
ax[1].set_ylim(-50, 2)
ax[1].grid(alpha=0.3)
ax[0].set_xticks(np.arange(np.ceil(t0 * 10) / 10, t1, 0.1), minor=True)
ax[0].grid(which="minor", axis="x", alpha=0.15)
fig.tight_layout()
buf = io.BytesIO()
fig.savefig(buf, dpi=70)
sp = Image.open(buf)
frames = []
n = 8
for k in range(n):
    tt = t0 + (t1 - t0) * (k + 0.5) / n
    r = subprocess.run(["ffmpeg", "-v", "quiet", "-ss", str(tt), "-i", video, "-frames:v", "1", "-vf", "scale=-2:150,format=yuvj420p",
                        "-f", "image2pipe", "-vcodec", "mjpeg", "-"], capture_output=True)
    if r.stdout:
        frames.append(Image.open(io.BytesIO(r.stdout)))
w = sp.width // n
h = max(int(im.height * w / im.width) for im in frames) if frames else 0
out = Image.new("RGB", (sp.width, h + sp.height), "black")
for k, im in enumerate(frames):
    out.paste(im.resize((w - 2, int(im.height * (w - 2) / im.width))), (k * w, 0))
out.paste(sp, (0, h))
out.save(outp, quality=82)
print(outp)
