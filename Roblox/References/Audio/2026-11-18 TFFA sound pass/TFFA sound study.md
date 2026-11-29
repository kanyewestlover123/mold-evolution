---
tags: [roblox, throw-seeds, audio, reference]
---
# TFFA sound study (2026-11-18)

Claude measured the sound in the two Throw Food For Animals gameplay recordings
(and the three S10 TikTok clips) for [[Launch a Seed sound pass]]. Method: the
audio was pulled out with ffmpeg, every sound start was found by machine
(spectral flux), each one measured (loudness, length, brightness, noisiness,
pitch going up or down), and the video frame at each start was put above a
spectrogram so every sound is tied to what happened on screen. Scripts and
pictures are in `study/` next to this note (`study_audio.py`, `storyboard.py`,
`zoom.py`, `z13_*.jpg`, `*_board_*.jpg`, `*_events.json`).

Claude can't hear. Everything below is read from measurements and pictures.

## What TFFA does, moment by moment

| Moment (2026-11-13 clip) | What the sound looks like | Use in Launch a Seed |
| --- | --- | --- |
| Hub, walking (0–9 s, 27–38 s, 62–68 s) | A calm melody under everything: low notes 200–700 Hz, about 15–20 dB under the loudest moments. Never stops in the hub. | Calm, sunny hub music loop |
| Step on the pad, meter running (9–14.5 s) | Loud and busy: drum hits every ~0.33 s plus bright chord stacks at 3–4.5 kHz. Starts the moment the meter appears. | Hype music loop for aim + flight; soft meter tick |
| Throw (14.55 s) | Broadband whoosh, 0.3 s, centred low-mid; then the hype keeps going. | Throw swish, Perfect accent |
| Flight (14.6–16.9 s; 2026-11-14 clip 1–12 s) | Hype music keeps going. On the 2026-11-14 clip, short blips step **up in pitch** (1.5 → 3 kHz, one every ~0.2 s) while the distance counts. A whoosh when the zone changes (7.2 s). | Rising distance blips; zone-crossing whoosh; flight wind |
| Landing (16.9 s) | The hype **cuts off** within 0.1 s and the level drops ~30 dB to near silence. | Landing thud, hype stops |
| Waiting for the animal (17–22 s) | Near silence with soft high chirps (4–4.5 kHz) every ~0.4 s. | Quiet garden ambience while the plant grows |
| Animal appears (22.5 s) | A deep "whoomp": under 500 Hz, swells in 0.3 s, holds ~0.7 s, fades by 24 s. On 2026-11-14 a rising build comes first (14–16 s), then a short silent gap, then the boom, then a 1 s bright shimmer. | Riser → gap → pop/boom → shimmer for the reveal |
| Name + rarity text (25.0 s) | Bright bell chime: sharp start, harmonics to 9 kHz, notes stepping up, 0.6–0.9 s. | Reveal chime per rarity (bigger tier = longer, more layers) |
| Teleport home (26.6–27.9 s) | Rising whoosh over 0.7 s, then a sharp broadband click on arrival. | Send-home whoosh + arrive pop |
| Place animal in pen (30.8 s) | Sharp pop click, then a short sparkle. | Plant placed |
| Training start (39.0 s) | Soft low "poof", 0.5 s. | Training start / each rep thump |
| LEVEL UP! (40.7 s) | Sparkly bell arpeggio, stepping up, 0.6 s, harmonics to 9.5 kHz. | Level up |
| Shop buttons (63–65 s) | Very short crisp clicks, ~30 ms, centred 2.5–4.5 kHz. | All UI clicks |
| Bought Apple! (65.0 s) | High bright held tones (3.4 kHz + 8.4 kHz) for 0.6 s: a "cha-ching" sparkle. | Purchase / money |

## Rules taken from the study

1. **Music changes with what you're doing.** Calm hub music; hype music from the meter until landing; near silence while you wait for the reveal.
2. **Landing is a hard cut.** The hype stops dead, so the quiet makes the reveal feel big.
3. **Reveals are built:** rising build, short silence, low boom, bright shimmer, then the name chime.
4. **Rewards are bright bells** (level up, purchase, name). Clicks are tiny and crisp. Nothing harsh or dark.
5. **Counting goes up in pitch** (distance blips), so progress is heard.
6. Frequent sounds (clicks, reps, blips) are short (under 0.3 s) so repeats don't tire you.
