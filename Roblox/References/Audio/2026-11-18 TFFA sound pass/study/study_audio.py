"""Measure the sound in the TFFA reference videos.

For each clip: extract mono audio, find every sound onset (spectral flux),
measure each event (level, length, brightness, noisiness, pitch movement),
estimate whether a music bed is running, draw labelled spectrograms, and grab
the video frame at every onset so each sound can be tied to what happened.

usage: python study_audio.py <video> <out_dir> <label>
"""
import json, subprocess, sys, os
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft, medfilt
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from PIL import Image, ImageDraw, ImageFont

video, out, label = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)
SR = 22050
wav = os.path.join(out, f"{label}.wav")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-vn", "-ac", "1", "-ar", str(SR), wav], check=True)
sr, x = wavfile.read(wav)
x = x.astype(np.float64) / 32768.0
dur = len(x) / sr

N, H = 1024, 256
f, t, Z = stft(x, fs=sr, nperseg=N, noverlap=N - H, boundary=None)
M = np.abs(Z) + 1e-9
logM = np.log1p(1000 * M)
flux = np.maximum(0, np.diff(logM, axis=1)).sum(axis=0)
flux = np.concatenate([[0], flux])
flux_s = np.convolve(flux, np.ones(3) / 3, mode="same")
rms = np.sqrt((M ** 2).mean(axis=0))
rms_db = 20 * np.log10(rms + 1e-9)
rms_db -= rms_db.max()  # dB relative to the loudest frame
frame_dt = H / sr

# adaptive threshold: local median + k * MAD
win = int(1.0 / frame_dt) | 1
med = medfilt(flux_s, win)
mad = medfilt(np.abs(flux_s - med), win) + 1e-6
thr = med + 4.0 * mad
gap = int(0.08 / frame_dt)
onsets = []
for i in range(1, len(flux_s) - 1):
    if flux_s[i] > thr[i] and flux_s[i] >= flux_s[i - 1] and flux_s[i] >= flux_s[i + 1] and rms_db[i] > -45:
        if onsets and i - onsets[-1] < gap:
            if flux_s[i] > flux_s[onsets[-1]]:
                onsets[-1] = i
            continue
        onsets.append(i)

centroid = (f[:, None] * M).sum(axis=0) / M.sum(axis=0)
flat = np.exp(np.log(M).mean(axis=0)) / M.mean(axis=0)

def band(lo, hi, i):
    sel = (f >= lo) & (f < hi)
    return float((M[sel, i] ** 2).sum())

def dom_pitch(i):
    sel = (f > 150) & (f < 5000)
    return float(f[sel][np.argmax(M[sel, i])])

events = []
for k, i in enumerate(onsets):
    nxt = onsets[k + 1] if k + 1 < len(onsets) else len(rms_db) - 1
    seg = slice(i, min(nxt, i + int(3.0 / frame_dt)))
    pk = i + int(np.argmax(rms_db[seg]))
    pk_db = rms_db[pk]
    j = pk
    while j < seg.stop - 1 and rms_db[j] > pk_db - 20:
        j += 1
    length = (j - i) * frame_dt
    a = min(i + 3, len(t) - 1)
    b = max(a, min(j - 2, len(t) - 1))
    p0, p1 = dom_pitch(a), dom_pitch(b)
    tot = band(0, 11025, pk) + 1e-12
    events.append({
        "t": round(float(t[i]), 3),
        "peak_db": round(float(pk_db), 1),
        "rise_s": round((pk - i) * frame_dt, 3),
        "length_s": round(length, 3),
        "centroid_hz": int(centroid[pk]),
        "noisiness": round(float(flat[pk]), 3),
        "pitch_start_hz": int(p0), "pitch_end_hz": int(p1),
        "pitch_move": "up" if p1 > p0 * 1.15 else ("down" if p1 < p0 / 1.15 else "flat"),
        "low_pct": int(100 * band(0, 250, pk) / tot),
        "mid_pct": int(100 * band(250, 2500, pk) / tot),
        "high_pct": int(100 * band(2500, 11025, pk) / tot),
    })

# music bed: how often the floor between events stays loud and tonal
floor_frames = rms_db > -35
tonal_frames = flat < 0.15
bed = float((floor_frames & tonal_frames).mean())
# tempo: autocorrelation of the onset envelope, 70..180 BPM
env = flux_s - flux_s.mean()
ac = np.correlate(env, env, mode="full")[len(env) - 1:]
lags = np.arange(len(ac)) * frame_dt
sel = (lags > 60 / 180) & (lags < 60 / 70)
best = lags[sel][np.argmax(ac[sel])]
beat_strength = float(ac[sel].max() / ac[0])

summary = {
    "clip": label, "video": os.path.basename(video), "duration_s": round(dur, 2),
    "onset_count": len(events),
    "events_per_second": round(len(events) / dur, 2),
    "music_bed_fraction": round(bed, 3),
    "beat_bpm_guess": round(60 / best, 1), "beat_strength": round(beat_strength, 3),
    "events": events,
}
with open(os.path.join(out, f"{label}_events.json"), "w") as fh:
    json.dump(summary, fh, indent=1)

# spectrograms in 12 s strips with onset ticks
S = 20 * np.log10(M / M.max())
strip = 12.0
n = int(np.ceil(dur / strip))
for s in range(n):
    t0, t1 = s * strip, min(dur, (s + 1) * strip)
    cols = (t >= t0) & (t < t1)
    fig, ax = plt.subplots(2, 1, figsize=(16, 5), sharex=True, gridspec_kw={"height_ratios": [3, 1]})
    ax[0].imshow(S[:, cols], origin="lower", aspect="auto", extent=[t0, t1, 0, f[-1]], vmin=-80, vmax=0, cmap="magma")
    ax[0].set_ylim(0, 8000)
    ax[0].set_ylabel("Hz")
    ax[1].plot(t[cols], rms_db[cols], lw=0.8)
    ax[1].set_ylim(-60, 2)
    for e in events:
        if t0 <= e["t"] < t1:
            ax[0].axvline(e["t"], color="cyan", lw=0.6)
            ax[1].axvline(e["t"], color="red", lw=0.6)
            ax[0].text(e["t"], 7600, f'{e["t"]:.1f}', color="white", fontsize=6, rotation=90)
    ax[1].set_xlabel("seconds")
    fig.suptitle(f"{label}  {t0:.0f}-{t1:.0f}s")
    fig.tight_layout()
    fig.savefig(os.path.join(out, f"{label}_spec_{s:02d}.png"), dpi=70)
    plt.close(fig)

# frame at every onset, tiled with the time and the event's numbers
frames_dir = os.path.join(out, f"{label}_frames")
os.makedirs(frames_dir, exist_ok=True)
tiles = []
for k, e in enumerate(events):
    p = os.path.join(frames_dir, f"{k:03d}.jpg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(e["t"] + 0.05), "-i", video, "-frames:v", "1", "-vf", "scale=-2:200,format=yuvj420p", p], check=False)
    if os.path.exists(p):
        tiles.append((e, p))
per = 24
for sheet in range(0, len(tiles), per):
    chunk = tiles[sheet:sheet + per]
    w = max(Image.open(p).width for _, p in chunk)
    cols_n = 6
    rows = int(np.ceil(len(chunk) / cols_n))
    img = Image.new("RGB", (cols_n * w, rows * 240), "black")
    d = ImageDraw.Draw(img)
    for idx, (e, p) in enumerate(chunk):
        im = Image.open(p)
        x0, y0 = (idx % cols_n) * w, (idx // cols_n) * 240
        img.paste(im, (x0, y0))
        d.text((x0 + 3, y0 + 202), f'{e["t"]:.2f}s {e["peak_db"]}dB {e["length_s"]}s', fill="yellow")
        d.text((x0 + 3, y0 + 218), f'c{e["centroid_hz"]} n{e["noisiness"]} {e["pitch_move"]}', fill="cyan")
    img.save(os.path.join(out, f"{label}_onsets_{sheet // per:02d}.jpg"), quality=80)

print(json.dumps({k: v for k, v in summary.items() if k != "events"}))
