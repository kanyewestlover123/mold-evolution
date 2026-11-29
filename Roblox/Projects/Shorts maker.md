---
tags: [roblox, throw-seeds, marketing, shorts]
---
# Shorts maker

Made 2026-11-18. Turns a gameplay clip and a list of subtitle lines into a finished vertical short (1080×1920, 30 fps) for YouTube Shorts, TikTok and Reels. What to film and what the subtitles say is in [[Shorts plan]].

Folder: `Projects/shorts-maker/`. Built with Remotion (free for teams of up to 3).

## What every short gets

- Your clip, either **fill** (cropped to the full phone screen, best for phone recordings) or **fit** (the whole clip in the middle on a blurred copy, best for PC recordings).
- **Burned-in subtitles** in Fredoka, the game's own font: white with a thick black outline. Each line pops in. Words in `*stars*` turn yellow. The first line can be the big tilted **hook** line.
- **No game name** (Selim, 2026-11-19): `"tag": ""` shows no name tag, so viewers comment "game name?". Typing text in `"tag"` would bring back a green name tag in the corner.
- **No end card**: `"endSeconds": 0`, so the short ends on the plant itself. (A number above 0 would bring back an end card over the last seconds.)
- A **.srt subtitle file** to upload to YouTube next to the video.

## Your part (no coding)

1. Record gameplay (how: see [[Shorts plan#How to film (no coding)]]).
2. Put the video file in `Projects/shorts-maker/public/clips/`.
3. Tell Claude which short it's for (for example "make short 3 from galaxy.mp4"). Claude writes the short's file, renders it and checks it.

The finished video and its subtitle file land in `Projects/shorts-maker/out/`.

## If you want to change a short yourself

Each short is one small file in `Projects/shorts-maker/shorts/`. Open it in Notepad. The parts you'd change:

| Setting | What it does |
|---|---|
| `"text"` | the subtitle words. `*word*` = yellow, `\n` = new line |
| `"start"`, `"end"` | when that subtitle shows, in seconds |
| `"hook": true` | makes that line the big first line |
| `"captionY"` | how high the subtitles sit (400 = high, 1400 = low) |
| `"layout"` | `"fill"` or `"fit"` |
| `"focusX"` | fill only: which part of the clip shows (0 left, 0.5 middle, 1 right) |
| `"trimStart"` | seconds to skip at the start of your clip |
| `"seconds"` | how long the short is |
| `"tag"` | name tag in the corner; keep it `""` (no name) |
| `"endSeconds"`, `"endQuestion"`, `"endLine"` | end card; keep `"endSeconds": 0` so the short ends on the plant |

Then run these in PowerShell inside the `shorts-maker` folder:

- `npm run dev` opens a preview in your browser where you can scrub through every short.
- `npx remotion render <short name> out/<short name>.mp4` makes the video.
- `npm run srt` makes the subtitle files.

## Finished shorts

Recorded in Studio on 2026-11-19 (current game, no sound: this PC has no way to record sound).

| Short | File | Length | What's in it |
|---|---|---|---|
| 9,989X LUCK | `out/01-9989x-luck.mp4` + `.srt` | 25.5 s | full-power throw through all 20 zones, luck climbing to 9,989X, the crack, HUGE and 1 IN 20K, ends on the GALAXY CRADLE OF LIFE |
| I got a Galaxy plant | `out/02-galaxy-plant.mp4` + `.srt` | 26.6 s | reveal first (HUGE, 1 IN 30K), the throw, the crack, GALAXY TOPAZ TULIP, ends on a camera orbit of the giant plant in the garden |

Re-cut 2026-11-19 after Selim's notes: no game name anywhere (titles too), and both end on the plant. The 9,989X short was re-recorded (take 3, `public/clips/studio-maxpower-take3.mp4`, cut `cut-9989x-luck-v2.mp4`) after the reveal camera fix, because the first take's plant was hidden inside the end wall.

Post titles are in each short's file (`"title"`). Add a trending sound in the TikTok / YouTube app when you post.

**How they were recorded (so it can be repeated):** in the open Studio copy only, Config was changed to `Save.Enabled = false` (a fresh profile, nothing reaches your real save), `StudioMutation = "Galaxy"`, `StudioMaxPower = true` (takes 1 and 3) or `StudioThrowPower = 4000` (take 2, lands in Crystal Cliffs); take 3 also `StudioRevealLevel = 4`, and `ValleyTour = false`. The ADMIN button was hidden while playing. Afterwards Config was put back and checked: same length and checksum as before. The Studio window was recorded with ffmpeg's window capture (`gfxcapture`), so other windows on top don't show. Raw takes and cuts are in `public/clips/` (not in Git, they're big).

Because the Galaxy was set by the test switch, the subtitles only say what's on screen ("1 IN 30K", "GALAXY TOPAZ TULIP"); nothing claims it was lucky or a first try.

**Found while recording, fixed 2026-11-19:** a full-power throw lands at the very end of zone 20, and the reveal camera swung into the valley's end wall, hiding the plant. Fixed in the game (see [[Critters]], "Reveal camera stays out of walls"); take 3 shows the plant in full.

## The sample

`shorts/00-sample-first-throw.json` makes `out/00-sample-first-throw.mp4`, an 11.5 s "MY FIRST THROW EVER" short. **It's only for checking the look.** The footage is an old Studio recording from 2026-11-16 (the game before S21), cut out of a desktop recording, so it's low resolution and has no sound. Don't post it.

## Files

- `src/Short.tsx`: the layout (clip, subtitles, tag, end card).
- `src/schema.ts`: the list of settings a short can have.
- `src/Root.tsx`: lists every short. A new short gets one line here (Claude does this).
- `scripts/srt.mjs`: writes the .srt files.

#roblox #throw-seeds #marketing
