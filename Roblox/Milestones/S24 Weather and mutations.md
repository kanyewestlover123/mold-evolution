# S24 Weather and mutations

#roblox #throw-seeds #milestone

Rows 14 and 15 of [[S17-S24 Twenty zones and 1000x cooler plan]]. Built 2026-11-18. **Waiting for Selim's playtest.**

## What was built

**Four new bright events** (each has a sky change, a world effect, its own mutation, a countdown banner with an emoji, and a plant dance):

| Event | World | Mutation | Weight |
|---|---|---|---|
| 🌸 Bloom Festival | petal storm, flowers popping from the ground | Blooming ×8 | 3 |
| 🍬 Candy Rain | candy sprinkles falling like rain, bouncing | Sugared ×20 | 2 |
| ✨ Aurora Day | pastel ribbons across the sky, sparkles | Aurora ×50 | 1 |
| 🌅 Golden Hour | evening sun, gold haze, sun rays, gold motes | Radiant ×60 | 1 |

- Each event's mutation chance is 25%. Events now come every 12 to 18 minutes.
- **Two new random mutations** join the group of mutations that never stack: Diamond ×50 (1 in 10,000) and Galaxy ×100 (1 in 50,000). Both get at least the beam reveal (level 4). The sky flash and the beam share level 4, so the two look the same when they land.
- **Every new mutation has its own look on the plant:**
  - Diamond: ice-aqua crystal, plus a floating spinning gem.
  - Galaxy: cobalt with pink pieces, a star ring and orbiting stars.
  - Blooming: flowers growing on it, drifting petals.
  - Sugared: sugar glaze, sprinkles, sparkle.
  - Aurora: a colour band looping over its head.
  - Radiant: warm gold, a sunburst behind it.
- The props were made in Blender (`tools/s24_blender_props.py`) and the effects code is in `MutationLooks.lua`. Every number is in `Config.MutationLooks`, `Config.WeatherFx`, `Config.WeatherArt` and `Config.Weather`.
- Two Studio test switches are in `Config.Testing`: `StudioMutation` and `StudioWeatherMutation`. Both are left off. `Config.Weather.StudioOrder` makes Studio play the four new events in turn.

## Changed after the live check (2026-11-18)

- **Purple fix.** Galaxy and Diamond mixed cool blues into pink plants and came out lilac. All the mixes were retuned, and a new test checks every piece of every plant with every look.
- **Candy Rain** sprinkles barely showed. They're now slower, bigger and fall further.
- **Aurora** sky ribbons were hidden behind the valley walls and faded into the haze. They now follow the camera's tilt and hang 120 studs away. The plant's Aurora loop is now plain, stronger colours.
- **Golden Hour** barely showed. It now has gold haze, glare and sun rays (one is added if the place has none), and Selim chose **B: evening sun**: the sun drops to late afternoon for the event.
- Blooming flowers and Sugared sprinkles are bigger. The Galaxy ring's stars repeat more often around it.
- **Changes to earlier systems:** the weather code (S7) now also fades sky haze, glare, time of day and warm shade. Events from earlier milestones keep the place's own values.

## Skills used

- roblox-code: all four checks. rojo build, all 37 suites and check.luau pass; selene and stylua show nothing new.
- roblox-vfx: particles, beams and loops.
- roblox-map: the event effects follow the camera, and the ribbons sit in front of the hills.
- roblox-ui: the banner spec `tools/ui_check/s24_specs.py`. All four new banners fit.
- roblox-animation: the event dances, with no snapping at 60 or 15 fps.
- roblox-3d-model: Blender props.
- roblox-texture-gen: Pollinations' default model now asks for payment, and its free model gave a watermarked image that doesn't tile. Both textures were drawn in code instead (`tools/s24_textures.py`) and uploaded with Selim's OK. The Galaxy star ring uses its texture. The aurora curtain texture was too faint live, so the sky ribbons use plain colour for now.

## Seen live in Studio Play

All four events, all six looks up close, and the countdown banners. Pictures are in `References/Images/S24/`.
**Not seen live:** a real Diamond or Galaxy beam reveal from a throw, the phone frame rate, and the final versions of the ribbons, sprinkles and evening sun after their last settings change (they're covered by tests).

## What to test

1. Press Play and wait. In Studio the four new events come in turn, starting 20 s after you press Play. Check each one's sky, world effect and banner.
2. During an event, throw. Do your plants get that event's look? For a sure result, set `Config.Testing.StudioWeatherMutation = true`.
3. Set `Config.Testing.StudioMutation = "Galaxy"`, then `"Diamond"`, and throw. You should see the beam reveal and the plant look. Set it back to `""` afterwards.
4. In the garden, plants dance differently in each event.
5. **The playtest question:** does a weather event make the whole server throw at once?

## Open questions for Selim

- **Aurora texture:** make a stronger version of the curtain texture for the sky ribbons (you'd see it before upload), or keep plain colour?
- **Bought-weather banner (older than S24):** on a small phone, "BLOOM FESTIVAL by <name> 2:59 | Rain next" shrinks to 9 px. Should I shorten it?
- Still open from before: Starry's lilac colour, and the Epic ring.

## Where

Worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, **uncommitted**. Before copies are in `build/s24-before/`. Not pushed, merged or published.
