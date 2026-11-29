# S16 dopamine pass (Claude) — 2026-11-17

#roblox #throw-seeds #milestone

Branch `claude/s16-dopamine`, commit `6ecf49b`. Not pushed, merged or published.

## What changed (all checked live in Studio Play)
- **Rain**: smooth camera-following particles (far + near layers kept ahead of the lens so no glass bars), ground splashes and ripples, sky clouds.
- **Thunderstorm**: real lightning strikes with sparkles. **Meteor shower**: gold-to-pink shooting stars with trails. **Rainbow** after rain.
- **Reveal**: candy stud burst, speed lines, camera zoom punch, income counts up, NEW! sticker beside the name.
- **Throw**: speed lines build with luck; PERFECT xN streak burst (not caught live: needs back-to-back perfect taps).
- **Money**: "$" bits fly into the money counter, which rolls up and bounces.
- **Garden**: "+$" pops over your plants every 3 s, gold glints on rare plants.
- Fix: "always on top" world labels never drew in this game; pops and the reveal income float now use normal labels.
- Every number is in Config (`WeatherFx`, `Hype`, `Tex`, `GardenArt.Glint*`).

## Tests
`check.luau` and all tool suites pass. Fixed old test mismatches from S15 (luck banner only on lucky throws, mutation text). `hand_delivery_test` failed once at random, then passed twice.

## For Codex (only if Selim says to start)
- The big "efares's Garden" sign blocks the spawn view (reference cross-check).
- New effect textures are in `assets/s16/` (made by `tools/s16_make_textures.py`).

Suggested Current state line: *S16 dopamine pass built on claude/s16-dopamine (6ecf49b), waiting for Selim's playtest.*
