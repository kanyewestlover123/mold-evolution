# Mold Evolution playtest handoff

30 November 2026 · Build m2

The m2 commit on this branch is the build I played. The list below is for the next pass. Start with [the reference recording](Roblox/References/Videos/30.11.2026_00.47.08_REC.mp4). The hub and stage gate are around 0:04–0:09, the arena and cash-out are around 0:10–0:34, and the hub, egg area and tiered displays are around 0:35–0:50. Use the recording for layout and pacing, with Mold Evolution's own art.

## Hub and training

1. Put the molds on a ladder of ascending tiers like the display in the video. Keep all 20 molds in progression order and make the next upgrade easy to spot.
2. Tighten the hub. It still feels too big, and the routes and station placement are too far from the reference. Get the spacing and sightlines right from spawn before polishing the scenery.
3. Put all three eggs inside their hatch garden and line them up with the garden's pedestals. Check the approach and prompts in Play mode.
4. Redo the training platforms. They feel awkward to use and look out of place. Give the player a clear spot to stand and obvious feedback when passive training starts, bonus input lands, and they step off.
5. Polish the hub materials and textures. Some colors look off in Studio. Check the ground, paths, platforms and surrounding props together under the in-game lighting.

## UI

6. Remove the big popup boxes for moment-to-moment feedback. For a zone clear, prefer short on-screen text that shows the payout and leaves the arena visible. Apply that same restraint to other feedback popups.
7. Redo the bottom-left HUD. Make IS and coins easy to read at a glance, with smaller details grouped under the stat they belong to. Check it on phone so it stays clear of the movement control.
8. Restyle the remaining boxes and menus using the installed Roblox UI skill. The current panels feel generic. Use the reference hierarchy, outlines and spacing, then check readability at desktop and phone sizes.

## Combat and spores

9. Make NPCs follow the player and actively attack. They should react to where you move and have a readable approach or wind-up. Check that the aura and collision timing agree with what the player sees, and that each player's fight stays independent.
10. Make spores trail behind the player with visible follow motion when running and turning. Check multiple equipped spores, tight turns and respawns. They currently look welded to the player's side.
11. Add an egg hatch animation. Start with an egg beat, build anticipation, then reveal the actual rolled spore long enough to read it. See the Inferno egg and Winged egg clips in the [animation reference index](Roblox/References/References.md#animation-and-effects-direction--selim-2026-11-15). Check one hatch, multi-hatch and repeat hatching.

Review the installed [Roblox skill pack](Roblox/References/Skills/roblox-ai-skills/skills) before the pass, especially map, code, UI, animation, VFX, 3D models and textures. Use the [playtest checklist](PLAYTEST.md) for the existing training, automatic aura and cash-out flow. Verify the revisions in Studio before handing back the build.
