"""Launch a Seed sound pass: cut, clean and pack the ElevenLabs takes into a few
Roblox audio files, and write the slice table the game reads.

Roblox lets an unverified account upload about 10 audio files a month, so the
short sounds share one file (sfx.ogg) and the game plays a slice of it with
Sound.PlaybackRegion. Loops share loops.ogg (played with LoopRegion). The two
music tracks are their own files so they loop cleanly.

usage (from "Projects/Siege Engine"):
  python -I tools/sound_pack.py <raw_dir> <out_dir>
writes <out_dir>/sfx.ogg, loops.ogg, music_hub.ogg, music_hype.ogg, sound_pack.json
and src/ReplicatedStorage/SoundSprites.lua
"""
import json, os, subprocess, sys
import numpy as np

SR = 44100
GAP = 0.35  # silence between slices, so a slice never bleeds into the next
raw, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)


def load(name, stereo=False):
    ch = 2 if stereo else 1
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(raw, name + ".mp3"), "-ac", str(ch), "-ar", str(SR),
                        "-f", "f32le", "-"], capture_output=True, check=True)
    x = np.frombuffer(r.stdout, dtype=np.float32).astype(np.float64)
    return x.reshape(-1, 2) if stereo else x


def env_db(x):
    win = int(0.01 * SR)
    e = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, mode="same"))
    return 20 * np.log10(e + 1e-9) - 20 * np.log10(np.abs(x).max() + 1e-12)


def fade(x, fin, fout):
    x = x.copy()
    a, b = int(fin * SR), int(fout * SR)
    if a > 0:
        x[:a] *= np.linspace(0, 1, a)
    if b > 0:
        x[-b:] *= np.linspace(1, 0, b) ** 2
    return x


def trim(x, start=0.0, stop=None, cap=None, lead_db=-40.0, tail_db=-48.0):
    """Cut [start, stop], drop the quiet lead-in and the dead tail, cap the length."""
    s = int(start * SR)
    e = len(x) if stop is None else int(stop * SR)
    x = x[s:e]
    d = env_db(x)
    loud = np.where(d > lead_db)[0]
    a = max(0, loud[0] - int(0.005 * SR)) if len(loud) else 0
    alive = np.where(d > tail_db)[0]
    b = min(len(x), alive[-1] + int(0.02 * SR)) if len(alive) else len(x)
    x = x[a:b]
    cut = False
    if cap and len(x) > cap * SR:
        x = x[: int(cap * SR)]
        cut = True
    return fade(x, 0.003, 0.08 if cut else 0.025)


def norm(x, peak_db=-1.0):
    return x * (10 ** (peak_db / 20) / (np.abs(x).max() + 1e-12))


# --- the one-shot sounds -------------------------------------------------------
# name: (source take, start, stop, cap) -- see References/Audio/2026-11-18 ElevenLabs/sound list.json
ONE_SHOTS = {
    "aim_start": ("aim_start", 0, None, 0.35),
    "throw_swish": ("throw_swish", 0, None, 0.4),
    "perfect_sting": ("perfect_sting", 0, None, None),
    "zone_cross": ("zone_cross", 0, None, None),
    "fast_forward": ("fast_forward", 0, None, None),
    "thump": ("train_hit", 0, None, 0.35),  # seed landing + training rep (the 'seed_land' takes came out silent)
    "new_best": ("new_best", 0, None, None),
    "new_zone": ("new_zone", 0, None, None),
    "ready": ("ready", 0, None, 0.3),
    "grow_riser": ("grow_riser", 0, None, None),
    "sprout": ("sprout", 0, None, 0.3),
    "bud": ("bud", 0.55, None, 0.45),  # the take's last pop (its start is a noisy stretch)
    "wake": ("wake", 0, None, None),
    "reveal_boom": ("reveal_boom", 0, None, None),
    "reveal_common": ("reveal_common", 0, None, None),
    "reveal_rare": ("reveal_rare", 0, None, None),
    "reveal_epic": ("reveal_epic", 0, None, None),
    "reveal_legendary": ("reveal_legendary", 0, None, None),
    "reveal_divine": ("reveal_divine", 0, None, None),
    "reveal_secret": ("reveal_secret", 0, None, None),
    "new_plant": ("new_plant", 0, None, None),
    "lucky": ("lucky", 0, None, None),
    "mutation": ("mutation", 0, None, None),
    "mutation_gold": ("mutation_gold", 0, None, None),
    "mutation_rainbow": ("mutation_rainbow", 0, None, None),
    "sky_beam": ("sky_beam", 0, None, None),
    "delivered": ("delivered", 0, None, None),
    "extra_plant": ("extra_plant", 0, None, None),
    "send_home": ("send_home", 0, None, None),
    "arrive_pop": ("arrive_pop", 0, None, 0.25),
    "sold": ("sold", 0, None, None),
    "coin_pop": ("coin_pop", 0, None, 0.45),
    "welcome_collect": ("welcome_collect", 0, None, None),
    "garden_expand": ("garden_expand", 0, None, None),
    "lucky_aura": ("lucky_aura", 0, None, None),
    "click": ("click", 0, None, 0.09),  # TFFA clicks are ~30 ms; keep only the first click
    "open": ("open", 0, None, 0.3),
    "close": ("close", 0, None, 0.3),
    "buy": ("buy", 0, None, None),
    "equip": ("equip", 0, None, 0.3),
    "error": ("error", 0, None, 0.4),
    "toast": ("toast", 0, None, 0.6),
    "quest_done": ("quest_done", 0, None, None),
    "zone_complete": ("zone_complete", 0, None, None),
    "pack_open": ("pack_open", 0, None, 1.3),
    "train_crit": ("train_crit", 0, None, 0.5),
    "level_up": ("level_up", 0, None, None),
    "milestone_level": ("milestone_level", 0, None, None),
    "trainer_upgrade": ("trainer_upgrade", 0, None, None),
    "bubble_appear": ("bubble_appear", 0, None, None),
    "bubble_pop": ("bubble_pop", 0, None, 0.25),
    "training_stop": ("training_stop", 0, None, None),
    "weather_start": ("weather_start", 0, None, None),
    "weather_end": ("weather_end", 0, None, None),
    "announce": ("announce", 0, None, None),
    "server_boost": ("server_boost", 0, None, None),
    "thunder": ("thunder", 0, None, None),
    "meteor": ("meteor", 0, None, None),
}

LOOPS = ["garden_ambience", "rain_loop", "candy_loop", "bloom_loop", "aurora_loop", "golden_loop", "waterfall_loop"]


def made():
    """Sounds made by combining good takes (the direct takes came out as noise)."""
    # distance blip: the bright bell strike at the start of the Common chime, kept short
    bell = load("reveal_common")
    blip = trim(bell, 0, 0.6, cap=0.16)
    blip = fade(blip, 0.002, 0.07)
    # planted: TFFA's 'pop, then a small sparkle' = the arrival pop + a quiet coin ting
    pop = trim(load("arrive_pop"), 0, None, cap=0.22)
    ting = trim(load("coin_pop"), 0, None, cap=0.45) * 0.45
    off = int(0.07 * SR)
    planted = np.zeros(max(len(pop), off + len(ting)))
    planted[: len(pop)] += pop
    planted[off: off + len(ting)] += ting
    return {"distance_blip": blip, "planted": fade(planted, 0.002, 0.04)}


def pack(slices, name, peak_db):
    parts, table, t = [], {}, GAP
    parts.append(np.zeros(int(GAP * SR)))
    for key, x in slices:
        x = norm(x, peak_db)
        n = len(x)
        table[key] = (round(t, 4), round(t + n / SR, 4))
        parts.append(x)
        parts.append(np.zeros(int(GAP * SR)))
        t += n / SR + int(GAP * SR) / SR
    y = np.concatenate(parts)
    path = os.path.join(out, name)
    enc(y, path, stereo=False)
    return table, len(y) / SR


def enc(y, path, stereo):
    data = np.clip(y, -1, 1).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2" if stereo else "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "6", path], input=data, check=True)


def seamless(x, xf):
    """Loop the take: the last xf seconds cross-fade into the start (equal power)."""
    n = int(xf * SR)
    body = x[:-n].copy()
    k = np.linspace(0, np.pi / 2, n)
    if body.ndim == 2:
        k = k[:, None]
    body[:n] = body[:n] * np.sin(k) + x[-n:] * np.cos(k)
    return body


def onset_env(x):
    from scipy.signal import stft
    m = x.mean(axis=1) if x.ndim == 2 else x
    f, t, Z = stft(m, fs=SR, nperseg=2048, noverlap=2048 - 256)
    M = np.log1p(1000 * np.abs(Z))
    fl = np.maximum(0, np.diff(M, axis=1)).sum(0)
    return fl, (t[1] - t[0])


def music_loop(name, bpm, bars, xf):
    x = load(name, stereo=True)
    fl, dt = onset_env(x)
    # first strong beat = where the music really starts
    first = int(np.argmax(fl[: int(1.5 / dt)] > fl.max() * 0.35)) * dt
    beat = 60.0 / bpm
    want = bars * 4 * beat
    # fine-tune the length so the onsets one loop apart line up best
    best, best_l = -1e9, want
    for l in np.arange(want - 0.12, want + 0.12, 0.002):
        a = fl[int(first / dt): int((first + 2.0) / dt)]
        b = fl[int((first + l) / dt): int((first + l + 2.0) / dt)]
        if len(b) < len(a):
            continue
        s = float(np.dot(a - a.mean(), b - b.mean()))
        if s > best:
            best, best_l = s, l
    s0, n = int(first * SR), int(best_l * SR)
    nx = int(xf * SR)
    seg = x[s0: s0 + n + nx]
    if len(seg) < n + nx:  # not enough after the loop end: cross-fade with what we have
        nx = len(seg) - n
    body = seg[:n].copy()
    k = np.linspace(0, np.pi / 2, nx)[:, None]
    body[:nx] = body[:nx] * np.sin(k) + seg[n: n + nx] * np.cos(k)
    body *= 10 ** (-1.0 / 20) / (np.abs(body).max() + 1e-12)
    enc(body.reshape(-1), os.path.join(out, name + ".ogg"), stereo=True)
    return {"start_in_take": round(first, 3), "length": round(len(body) / SR, 4), "bpm": bpm, "bars": bars}


extra = made()
order = list(ONE_SHOTS.keys()) + ["distance_blip", "planted"]
slices = []
for key in order:
    if key in extra:
        slices.append((key, extra[key]))
    else:
        src, a, b, cap = ONE_SHOTS[key]
        slices.append((key, trim(load(src), a, b, cap)))
sfx, sfx_len = pack(slices, "sfx.ogg", -1.0)

loop_slices = []
for key in LOOPS:
    x = load(key)
    loop_slices.append((key, seamless(x, 0.45)))
loops, loops_len = pack(loop_slices, "loops.ogg", -3.0)

music = {
    "music_hub": music_loop("music_hub", 99.4, 9, 0.3),
    "music_hype": music_loop("music_hype", 172.3, 8, 0.12),
}

manifest = {"sfx": sfx, "sfx_length": round(sfx_len, 3), "loops": loops, "loops_length": round(loops_len, 3), "music": music}
with open(os.path.join(out, "sound_pack.json"), "w") as fh:
    json.dump(manifest, fh, indent=1)

# the slice table the game reads (data only, generated: don't edit by hand)
lines = [
    "--!strict",
    "-- SoundSprites: where each sound sits inside the packed audio files (seconds).",
    "-- GENERATED by tools/sound_pack.py from the ElevenLabs takes. Don't edit by hand:",
    "-- re-run the tool. Which asset id each sheet is lives in Config.Sounds.Sheets;",
    "-- volume, pitch and cooldown per moment live in Config.Sounds.Cues.",
    "return {",
]
for sheet, table in (("Sfx", sfx), ("Loops", loops)):
    for key, (a, b) in table.items():
        lines.append(f'\t{key} = {{ Sheet = "{sheet}", From = {a}, To = {b} }},')
for key, m in music.items():
    lines.append(f'\t{key} = {{ Sheet = "{key[6:].capitalize() + "Music"}", From = 0, To = {m["length"]} }},')
lines.append("}")
with open(os.path.join("src", "ReplicatedStorage", "SoundSprites.lua"), "w", newline="\n") as fh:
    fh.write("\n".join(lines) + "\n")
print(json.dumps({"sfx_length": manifest["sfx_length"], "loops_length": manifest["loops_length"], "music": music, "slices": len(sfx)}, indent=1))
