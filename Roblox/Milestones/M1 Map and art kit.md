---
tags: [roblox, siege-engine, milestone]
---
# M1. Map and art kit

Status: **Done** (approved 2026-11-13, moved on to [[M2 The launch]]). The layout was later made compact, with one shared slingshot and Sell stall, after the M2 playtest; see [[M2 The launch]].

Brief: section 3 (map) in the art style of section 2. See [[SIEGE_ENGINE_BUILD_BRIEF|Build brief]].

## What was built

All of it is made by [[MapBuilder]] from numbers in [[Config]]:

- Hub ridge with lime checkered stud grass and a fenced edge (invisible wall so nobody falls off).
- 8 plots, 4 each side of a central plaza. Each has an orange/yellow checkered launch pad, a giant wooden Y slingshot (about 25 studs tall) with a red band and pouch, a Ball Shop stall with a blue/white awning, a pedestal with the dimmed Iron Ball and "$60" floating above it, a Sell stall, and a 56 by 56 fenced pen with an "Empty Plot" sign over the gate.
- Crank training area in the plaza: the 5 crank stations from the brief, each bigger and brighter than the last, on glowing rings with "FREE +1 XP / rep", "$50 +2 XP / rep" and so on. Gold and Dragon Bone sparkle.
- Spawn point in the plaza.
- 3 empty leaderboards on the back cliff: Most Critters, Top Money, Biggest Hit.
- The valley: 6 bands, each with a white line and its name floating above in 3 spots across. The ground colour changes per band (green, darker green, sand, snow, orange lava, pale cloud) with matching decorations along the sides.
- Stepped brown dirt cliffs with grass tops, grass drips and trees all around.
- Blocky clouds and always-sunny lighting.

Checked outside Studio with Lune: the map builds with no errors, about 2,450 parts.

## Changes from the brief

- The brief says the ground is lime green. I tinted each band's ground to match its biome (sand, snow and so on) so you can tell bands apart from the pad. To go back to all green, set each band's `GroundA` and `GroundB` in [[Config]] to the Farmland colours.
- Not in the brief, but added for later milestones: the "Empty Plot" sign over each pen gate (will show the owner's name).

## What to test

1. In Studio, click **Play**. You should spawn on the yellow pad in the middle of the plaza.
2. Walk the ridge end to end. Does it look like the reference (bright, blocky, studded)?
3. Check one plot up close: slingshot, Ball Shop, dimmed Iron Ball with "$60", Sell stall, pen with its gate.
4. Walk to the training area. Can you read the price on each ring?
5. Stand on a launch pad and look down the valley. Can you see the band names and the colour changes?
6. Phone check: on the **Test** tab, open the device dropdown (next to Play) and pick a phone, or publish and play on your real phone. Is it smooth?
7. Try to walk off the ridge edge. You shouldn't be able to.

## Playtest results

Approved: you said "start m2" on 2026-11-13. No changes were asked for.
