# Mold Evolution playtest handoff

## Start here: Selim, 6 December 2026

Everything below this section is history. This section is what you need now.

### What changed since your last pass

- **Playtime gifts (7 December, Lord's request).** A new REWARDS button opens FREE GIFTS: 12 free gifts for time played, from 5 minutes to 3.5 hours, each with a live countdown.
  - Gifts give timed boosts (like 2x training speed for 5 minutes), coins, egg hatches or a guaranteed spore (the last is a Mythic). Running boosts count down beside the strength plate.
  - They open in the hub only, and a new set starts 20 hours after the last one started.
  - The button counts down to the next gift, then shows how many are ready.
  - The HUD now has 5 buttons: one column on PC, two rows (3 and 2) on touch screens.
  - The five gift boxes are in `assets/ui/gifts/`. Its README says how to replace one without touching code.
  - Numbers are placeholders in the `Rewards` tab. Design: `Roblox/Design/UI library/Playtime gifts (Mold Evolution).md`.
- **Training absorb animation (7 December, Lord's spec).** Every gain the server confirms squashes the training object and streams glowing orbs from it into the mold. The mold swells about 6% as orbs land, with a spark and a blip, and one green "+N" floats up from the object.
  - Tiers 1-3: 2 to 5 plain orbs. Tiers 4-7: 6 to 9 with trails. Tiers 8-10: 10 to 14 big ones with trails, a ring flash and a very slight screen shake. The VIP altar is tier 10 in gold.
  - Clicking fast splits one wave's orbs between the gains and merges the pulses. Pulses restart, so the mold never balloons.
  - It replaces the old "+N" over your head and the floor waves and sparks around the mold. The mold's hop stays. Only you see your own orbs.
  - New assets: `fx_train_orb`, `fx_train_trail`, `fx_train_ring`, `fx_train_pop` and `sfx_train_absorb`, built by `assets/effect/install_effects_train.luau`. Its header says what each piece must be if you replace one under the same ID.
  - Tuning is `GameConfig.absorb`, the rules are `Core/Absorb`, and the drawing is `AbsorbController`.
- **World 2, Planet Sterilia, is in and playable.**
  - Clear Zone 20, then walk into the World Portal in Zone 20's far wall to reach the World 2 hub (Spore Pod Colony).
  - World 2 has zones 21-40, and its hub shop sells molds 11-20.
  - The Teleport menu has a tab for each world.
  - Theme: `Roblox/Design/Mold Evolution World 2 theme.md`.
- **All World 2 art exists.** Lord's Claude built it in Blender with your kit, in new `_w2` files only. Your own build files were not touched.
  - Arenas: `assets/zone_arena/_build/arenas_w2*.py` and `hub2_ground.py`
  - Portals: `assets/zone_portal/_build/portals_w2.py`
  - Hub stations, shop and World Portal: `assets/hub/_build/hub2.py`
  - Units: `assets/unit/_build/units_w2*.py` (characters listed in `assets/unit/README.md`)
  - Effects: `assets/effect/_build/effects_w2.py` and `assets/effect/install_effects_w2.luau`
  - It is imported into the art place and into the playtest place.
- **Polish pass (6 December, Lord's side), checked in Studio Play:**
  - The HATCH SPORES title floats 5 studs higher, clear of the EGG 2 sign, in both hubs.
  - A locked world's Teleport tab shows only the world name. "(LOCKED)" ran past the tab's edge; the dark tab and the hub row ("CLEAR ZONE 20 TO OPEN THIS WORLD") already say it is locked.
  - The Store panel is 8 px shorter (12 px card gaps) and centred, so its bottom outline no longer touches the screen edge on a landscape phone.
  - The HUD strength number sits 4 px higher and one size smaller, so long values ("123.5M") clear the STRENGTH caption and the tilted MULTI chip.
  - The fight objective panel ("ZONE 1 - BREAD BOX", "7 ENEMIES LEFT", cash-out lines) and the hatch result's rarity line are uppercase like the rest of the UI.
  - On touch screens the four HUD buttons (Store, Spores, Rebirth, Teleport) sit in a 2×2 block in the top-right corner. A single column reached down into the jump button. PC keeps the column.
  - The menu shade now dims the whole screen. It used to stop at the safe area, which left a bright strip under the Roblox top bar.
  - 3x hatch result plates are 214 px wide (were 178), so long spore names fit.
  - The HUD hides during the hatch reveal and comes back when it closes. On phones the stat column and button dock covered the outer rewards.
  - Also checked in this pass, no changes needed: auto-hatch STOP AUTO stops the queue; the Fuse Station opens the fuse screen, and 5 identical spores fuse into a Gold; the World Portal stays shut before Zone 20 is cleared and takes you to the World 2 hub after.
- **Hub pass (4 December).** Floating signs, a 2×5 mold shop, a brighter palette (`Shared/Config/HubPalette.luau`), and the Teleport Station in the old VIP corner. Details are in "Lord's hub pass, 4 December" below.

### How to play it

1. Pull `main` and open `playtest/MoldEvolution-Combined-Handoff.rbxl` in Studio.
2. Press Play. Output should show `BUILD combined-handoff` for both server and client, and "0 placeholders".
3. To jump straight to World 2, run these in the server Command Bar:
   ```lua
   game.ServerStorage.DevCommand:Invoke("clear", 20) -- opens World 2
   game.ServerStorage.DevCommand:Invoke("world", 2)  -- go to its hub
   game.ServerStorage.DevCommand:Invoke("zone", 21)  -- start a run in Zone 21
   game.ServerStorage.DevCommand:Invoke("mold", 11)  -- own and wear mold 11
   ```
4. The full check list is section 10 of `PLAYTEST.md`. It all passed on 6 December.

### Your to-do, in order

1. **Review the World 2 art in game:** hub, World Portal, portals, arenas 21-40, units 21-40 and effects `fx_21`-`fx_40`. For each piece, do one of these:
   - approve it;
   - change its `_w2` build file;
   - replace it with your own model under **the same ID**.

   When a row is right, set its `status` in `design/asset_manifest.csv` to `review` and tell Lord. Lord sets `final` after checking it in game. Today every World 2 row is `in_progress` with you as owner.
2. **Approve or replace `hub_teleport_station`.** It is from the 4 December pass and is still waiting on you.
3. **UI fixes, all in your lane:**
   - `ui_teleport` has no designed shell yet. It is still a placeholder row and the menu uses the built-in look.
   - `assets/ui/_build/juice.luau` still has the "ambiguous syntax" lines (116-123, `(inst :: X).Prop = ...`), so the shell animations do not run. The fix is described under "Selim's UI shells are now used in game" below.
4. **Check the HUD and menus on a phone layout** (Studio Device Emulator). Nobody has checked this yet.
5. **Sound is on hold, except the training blip** (`sfx_train_absorb`), which Lord asked for. Lord said not to add other sound yet. The other 16 `sfx_*` and `music_*` rows stay `placeholder` until he asks.

### If you rebuild or re-import a model

- Keep the ID, the pivot and the facing. Then the code needs no change.
- Import 3D in Studio has traps. See `Roblox/References/Skills/mold-evolution-world-builder/references/world2-build-log.md`, "Studio pass":
  - do one pack per Studio session;
  - untick "Upload to Roblox";
  - run `assets/_kit/install_assets.luau` after each pack.
- Is a rebuilt model's floating bits (motes, bubbles, sparkles) different now? Tell Lord. His Claude re-measures them for `src/client/SparkleParts.luau`, which is code (Lord's lane). `scripts/measure_sparkles.luau` does the measuring.

### What is left for the game (not yours)

- **Lord: balance (economy pass done 11 December, needs a playtest).**
  - Coins follow their own curve: 40 for Zone 1, x1.6 per zone, 3.65B for Zone 40. Mold k costs about 5 clears of zone 2k-3 (mold 20: 4.5B). A plain Zone 21 clear (485K) no longer buys even mold 11 (940K).
  - Unit health grows x1.75 per zone in World 1 and x1.5 per zone in World 2. Zone 40's total health is about 2.3e11, far below 2^53.
  - Eggs cost 160, 18K and 5.1M, the same in both hubs. Spore power per rarity: 0.25, 0.5, 1, 2, 4, 10, 25 (Gold x2, Rainbow x4). Teleport price factor 0.5.
  - Coins are whole numbers capped at 2^53 - 1, and broken saved numbers are repaired on load.
  - `lune run sim` plays a free player through all 40 zones: World 1 in about 1 hour, all 40 in about 6.5 hours, early rebirths every 4-10 minutes. `tests/Progression.spec.luau` fails the checks if a sheet change breaks that.
- **Lord: Robux.** Prices set 11 December (placeholders): 3x Hatch 149, Auto Hatch 249, slot packs 199 / 299 / 399 (299 kept for VIPs missing 2 slots). Every ID in `Monetization.luau` is still 0: passes and products can only be created once the place is published, then paste their IDs there.
- **UI shells (11 December):** the Juice motion script parses again, and the hazard stripes fit Roblox's 20 keypoints and end at 1.0 (fixed in `assets/ui/_build`, `install_ui.luau` regenerated). Note: the live menus use the built-in stud look (`Theme.panel`) and never load the `ui_*` shells, so a `ui_teleport` shell would not show in game.
- **Both of you, once the place is published:** a multiplayer test and a test that progress saves.
- **Later:** sound, then a publish.

---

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

## Status of this pass (Lord's side, build m3)

Done in sections, each playtested in Studio before the next.

### Section 1: hub and training (items 1-5), done

- **1. Mold ladder:** 4 walkable steps of 5 molds behind spawn, cheapest on the left of the lowest step, each step lit in its tier colour (your shop's green / cyan / pink / gold). Each mold has a tilted price plate on the step's front edge (still shows OWNED / EQUIPPED / affordable per player). A bouncing **NEXT** marker sits over the cheapest mold you do not own yet.
- **2. Tighter hub:** walls 220 -> 136 studs. From spawn (facing the gate): training path on the left, Zone 1 gate 62 studs ahead, hatch garden on the right, Fuse / Rebirth / VIP beside the gate approach, mold ladder behind. All positions are in `GameConfig.hub`.
- **3. Eggs:** the garden faces the plaza and the 3 eggs stand in a row inside it (10 studs apart). Hatch prompts checked from the garden's front.
- **4. Training:** each station is now a round pad beside the path with the object behind it facing you. Standing on it: a pulsing ring, a TRAINING! pop, a green +N per second; each accepted click/tap: a yellow +N; stepping off: STOPPED. The old centre-screen gain number is gone.
- **5. Materials:** cream sand paths with a dark border (like the reference), neon route chevrons, slate ladder steps, and a lighting setup (sky, soft atmosphere, light bloom, colour correction) now in `default.project.json`.

**Needs your art pass (I could not see it):** your imported-art place is not on this PC, so I tested with placeholders. Two pieces were made for the old layout:
- `hub_ground`: its baked mycelium paths point to the old station spots. New layout: spawn (0, 16), plaza (0, 0), gate (0, -46), training path x -62..-18 along z = 0 (pads at z = +/-9), garden centred (38, 0), Fuse (26, -34), Rebirth (-26, -36), VIP (47, -40), ladder x -24..24, z 28..60.
- `hub_mold_shop`: now a backdrop behind the top step at half scale (`GameConfig.hub.ladder.facadeScale`); its 20 alcoves no longer line up with stands.
- Please check the colours with your real art under the new lighting.

### Section 2: UI (items 6-8), done

- **6. No popup boxes for feedback:** zone clear, disinfected and banking now show as big outlined text with no box that pops, holds and fades (`Ui.announce`), below the objective line so the arena stays visible. Server messages are a short line with no box (`Ui.notice`). Decision screens (gate, rebirth, menus) stay as panels.
- **7. Bottom-left HUD:** IS and coins are the two big numbers; Trained / Mold / Spores sit under IS, the coin boost (or a banking hint) under coins. On phones the stack moves top-left, STORE / SPORES go under it, and the boost buttons go under REBIRTH, so nothing sits under the thumbstick or jump button. The level bar is bottom-centre like the reference. On PC the chat window covers the top-left, so REBIRTH / STORE / SPORES are a right-hand column.
- **8. Menus restyled (roblox-ui skill rules):** navy panels with one 3 px outline everywhere, a big white title over a thin bar in the menu's colour, cards with a dark face outlined in their colour (rarity, product), coloured text for card names and odds, plain buttons without stud dots, 44 px close buttons and tabs, and padded lists so outlines are not clipped.
- Also fixed: egg prompts overlapped (Egg 1 answered at Egg 2); they now reach 7 studs.
- Checked on PC and an iPhone 17 Pro in Studio's Device Simulator. Not checked on a real phone. The hatch result line and the Legendary+ reveal are still the old ones; the hatch animation (item 11) replaces them in section 3.

### Section 3: combat and spores (items 9-11), built, not yet checked in Studio

Built in a cloud session with no Studio, so none of this has been playtested yet. The 83 headless specs pass (`lune run test`), the place builds (`rojo build`) and the code is formatted. selene could not fetch its Roblox library there; the new files were linted with a stand-in. **Run PLAYTEST 4.3a-4.3c, 4.14, 6.1-6.1c, 6.8 and 6.9 before calling it done.**

- **9. Units chase and attack** (`Core/Chase`, tuning in `GameConfig.units.ai`): units keep their zone pattern until you come near. Then the 3 nearest walk at you, slower than you so backing off always works. When close they wind up: they stop, glow, lean back and shake, and a strip on the ground shows where they will dash. The strip follows you, then turns yellow for the last 0.25 s when the aim locks. A sidestep then dodges. After a dash they pause, then chase again. Units that cannot reach you give up for 3 s. Nobody chases a player at the entrance or for 3 s after being disinfected.
  - Units can now use most of the arena (7 studs from the side and far walls). The entrance side keeps the old limit, so the entrance stays safe (checked by a spec).
  - The server moves the units and sends the owner a ~50-byte snapshot every tick (20 a second) (an unreliable remote). The client draws them 0.1 s in the past, blending snapshots. Aura and hits are judged against where the client was showing the units (0.1 s plus ping, at most 0.35 s), so a touch on screen is a touch on the server. Each player's units and fight stay their own.
- **10. Trailing spores** (`Core/Follow`, `SporeFollowController`, tuning in `GameConfig.sporeFollow`): the server no longer welds spores on. It writes the equipped spore IDs on the character, and every client draws them following in up to two rows behind the player. They use springs (later spores lag more, so they stretch into a trail), hop while running, float at rest and lean into the run. The group turns at a capped rate, so a sharp turn swings them round instead of through you. They snap into place after a respawn or teleport.
- **11. Hatch animation** (`HatchAnimation`, timing in `GameConfig.hatch.animation`): dim screen, the egg drops in, three harder shakes with a glow in the best rarity's colour, a crack with a flash, then the rolled spore spins in front of rays with its rarity and name. In a 3x hatch the eggs crack one after another. Hatches queue, and while more are waiting the short version plays (1.35 s, under the 1.5 s auto-hatch interval). Legendary+ always gets the full build-up and a 3 s hold. A tap skips to the reveal. This replaces the old result popup and Legendary reveal box.

**New placeholder IDs in the manifest (your art can replace them):** `fx_unit_windup` (plays on a unit for its wind-up), `fx_egg_open` (burst at the hub egg when it cracks), `sfx_unit_windup`, `sfx_egg_shake`. The wind-up strip and glow are drawn in code as gameplay readouts, like the aura ring, and stay even after the effect lands.

Also: `Manifest.luau` was re-exported. Your status updates in the CSV (placeholder -> in_progress) had never been exported. Nothing reads that field, so nothing changes in game.

### Extra: Lord's playtest notes, 30 November (gates, wording, teleport)

- **Gate popup:** the green button says ENTER ZONE whenever you are at or above the recommended strength. It only says RISK IT & ENTER (or ENTER ANYWAY in the hub) when you are under it. The popup closes once you walk 18 studs from the gate (`GameConfig.portalCloseDistance`).
- **Plain English everywhere:** "IS" is now "strength" on every screen and sign ("Recommended strength: 77", "Your strength: 8.1K", "891 STRENGTH" on the HUD). "10375% of recommended" now reads "You are 103 times stronger than recommended". Also LV became Level, bank became cash out, pass became game pass, and server messages are full sentences.
- **Zone screens (like the reference's stage doors):** each arena's next-zone gate is now a doorway in the middle of the far wall. A see-through screen across it shows the zone number, name and recommended strength. Each player sees it red, saying "Infect every enemy in Zone N", until they clear the zone. Then it turns blue and says "Walk in to enter". The screen is solid. Walking into it opens the gate popup. Going in shows the zone name across the top of the screen. The hub's Zone 1 gate uses the same screen and is always open.
- **Teleport menu:** a new TELEPORT button (beside REBIRTH on PC, beside STORE on phones, hidden during a run) lists Zones 2-20. A zone opens once you have cleared the zone before it in any run. Paying coins starts a fresh run there. Price = `GameConfig.teleport.priceFactor` (placeholder 1) x the zone before's base clear payout, so Zone 2 is 170 and Zone 4 is 1.3K. **Lord:** please tune this, and move it into the sheet when the Params tab gets a row for it.

**For Selim:** new UI placeholder `ui_teleport` (manifest row added). The arena gate moved from (14, -38) to the centre of the far wall, (0, -43.5) from the arena centre, so `zone_XX_portal` art now stands there. The screen, its frame and the dark doorway behind it are code-built parts in front of your portal art.

### Cleanup pass (before Selim starts)

A bug hunt and tidy-up of all of `src/`. No gameplay or art changes. Placeholder IDs and the manifest did not change.

- **Saving:** if an autosave was still writing when a player left, it could finish after the final save and re-lock the record, keeping the player out of every other server for 5 minutes. The final save now waits for it. Leaving during a shutdown no longer saves twice.
- **Sounds:** `sfx_purchase` and `sfx_rebirth` were played on the server, so everyone in the place heard every purchase. They now go to the buying player only (new `Sfx` remote).
- **Units:** zones whose pattern jumps (lanes wrap at the edge, Zone 20 switches pattern) teleported units across the arena, and lag compensation could count that sweep as a hit on the player. Units now walk to the new spot. There is a new spec for this.
- **Banking:** the BANKED announcement used to be found by matching the text of a chat message. It is now its own fight event (`FightEvent "banked"`).
- **Numbers:** one formatter for both sides (`Shared/Format`). It keeps one decimal below 1000, so a 1.5x mold no longer shows as "x1". UI text now reads VIP x1.25, +2% per rebirth, max x6 boost, 6 slots and Level 100 from config instead of having them typed in.
- **Removed dead code:** unit coin rewards (units only give XP, and coins come from cashing out; `Economy.unitReward` is now `Economy.unitXp`), `Economy.zoneUnlocked`, `Assets.typeOf`, `PlayerService.isVip`, `WorldService.short`, the unused `studs` argument on `Theme.block` and unused UI palette entries.

All gates are green (`python scripts/check.py`, 85 specs). Not replayed in Studio yet: check a purchase sound, banking, and Zones 10, 16 and 20 the next time you play.

### Selim's UI shells are now used in game

*(Changed again in the next section: menus now use the built-in stud look. HUD panels still use shells.)*

`Ui.panel` and `Ui.screen` now use the designed shell from `ReplicatedStorage/Assets/ui/<id>` when it is there and fall back to the built-in look when it is not. The XP bar, VIP badge, health bar, enemy bars, store, inventory, fuse, egg hatch, rebirth and zone gate screens use shells. `ui_teleport` has no shell yet. Zone clear, disinfected and the reveals stay as text with no box (section 2), so `ui_zone_cleared`, `ui_disinfected`, `ui_reveal_*`, `ui_is_display`, `ui_coins`, `ui_boosts` and `ui_shop_mold` are not used. The store grid now fits 3 columns, so all 6 products show.

**For Selim, two bugs in `assets/ui` (I patched the installed copies in my place, not your files):**
- `install_ui.luau` errors with "ColorSequence must end at time=1.0". Three hazard-stripe gradients have more than Roblox's 20 keypoints and get cut before 1.0. Cap the stripes so the sequence ends at 1.0 within 20 keypoints.
- `_build/juice.luau` does not parse. Lines starting with `(inst :: X).Prop = ...` right after another statement are "ambiguous syntax" in Luau, so no shell animation runs. Write them as `local target = inst :: X` then `target.Prop = ...`.

### Lord's playtest fixes and UI restyle, 30 November

- **Training "+N":** it always said +4 because it showed raw training reps (pad 1 gives 4 a second). It now shows the strength you actually gain: training x mold x spores x level x rebirths x VIP. That matches how fast the STRENGTH counter rises. A new player (Bread, Level 0) still sees +4, because that is the real gain at the start. Code: `PlayerService.strengthPerTrained`, used by `TrainingService`.
- **Behind the hub gate:** players could walk into the strip behind the Zone 1 gate. An invisible wall (`HubGateBackWall`, `WorldService`) right behind the doorway now closes it, wall to wall and taller than any jump.
- **First-steps hint:** "Train on a pad to the left · Zone 1 straight ahead" now hides once the player has trained, this session or ever (from saved data: trained above the start value, or any rebirth).
- **New UI look**, copied from Lord's two reference recordings and the vault's stud-UI notes: flat bright faces with embossed studs, a lit strip on top, a dark lip along the bottom, a thick ink outline, and a squash when pressed. No colour fades.
  - Menus have a coloured stud title bar with the title on the left and a red X, over a dark body. Code: `Ui.screen`, `Ui.title`, `Ui.close`.
  - HUD: four square icon tiles (Store, Spores, Rebirth, Teleport). They sit left on PC and top right on phones. Rebirth gets a bouncing "!" when ready. The boost buttons show the next step and its price ("x2 TRAINING · R$ 3").
  - Store: BOOSTS and PASSES sections, with one bright tile per product. Tiles are built once and update in place.
  - Rebirth: NOW / AFTER REBIRTH strength cards, a level bar, and a button that turns blue when you can rebirth.
- **Menus no longer use the installed shells.** Lord did not like how they read, so `Ui.screen` uses the built-in look even when a `ui_*` shell is installed. To switch the shells back on, set `USE_SCREEN_SHELLS = true` at the top of `src/client/Ui.luau`. HUD panels (`Ui.panel`: XP bar, VIP badge, health and enemy bars) still use shells.
- **Cleanup:**
  - `Ui.pop` no longer adds a second UIScale to a frame that already has one (the hatch reveal did this, and Roblox honours only one).
  - Close buttons and titles go through one helper each instead of special-casing the name "Close" inside `Ui.button`.
  - The unused `ReadyBadge` colour is removed.

**For Selim: the icons are placeholders, please design them.** Every icon on the HUD tiles, the boost buttons and the store tiles is an emoji drawn as text, standing in until you make real ones. They are not final art. Each one has a manifest ID (status `placeholder`, owner you):

| ID | Placeholder | Where |
| --- | --- | --- |
| `ui_icon_store` | 🛒 | HUD Store tile |
| `ui_icon_spores` | 🍄 | HUD Spores tile |
| `ui_icon_rebirth` | 🔄 | HUD Rebirth tile |
| `ui_icon_teleport` | 🌀 | HUD Teleport tile |
| `ui_icon_training_boost` | ⚡ | HUD training offer and store tile |
| `ui_icon_coin_boost` | 💰 | HUD coin offer and store tile |
| `ui_icon_slot_fill` | ➕ | Store, Fill Slots |
| `ui_icon_vip` | 👑 | Store, VIP |
| `ui_icon_hatch3x` | 🥚 | Store, 3x Hatch |
| `ui_icon_auto_hatch` | 🔁 | Store, Auto Hatch |

To deliver one, put an `ImageLabel` (transparent background) named exactly the ID in `ReplicatedStorage/Assets/ui/`, then set its status in the manifest. `Ui.icon` picks it up automatically: no code change. The code sets its position and size, so design square icons. The emoji and IDs live in one table, `Theme.icons` in `src/client/Theme.luau`.

**Checks:** all gates green (`python scripts/check.py`, 85 specs). Seen in Studio Play:
- the HUD on PC and in the phone layout
- the store (both sections)
- the rebirth screen, before and after Level 100
- training showing +4, then +8 at Level 100
- the hint hiding after training
- the gate wall stopping a walk and a jump
- after the cleanup: the Spores, Fuse, Teleport and Zone 1 gate menus, with no script errors

Not opened live: the egg menu (it uses the same title and close helpers). Not tried on a real phone.

### Merge of Selim's combined handoff into m3, 1 December

Selim's `main` commit (b43b41d, "Combine Mold Evolution gameplay, art, and Studio handoff") rebuilt the m3 handoff items on his side, starting before Lord's 30 November work. Lord's calls for this merge:

- **UI is Selim's, wholesale.** `src/client` is exactly Selim's version, with one addition: `init.client.luau` plays the purchase and rebirth sounds the server sends to one player (`Sfx` remote). Gone with Lord's UI: the stud-style HUD tiles, store and rebirth screens, emoji icon placeholders, the Teleport menu (client, server remote and `Economy.teleportPrice`), the hub NEXT marker and training "+N" pop-ups (`HubController`), Lord's hatch animation, the gate popup and the "strength" wording on screens.
- **Selim's rule changes are adopted** and written into CLAUDE.md: aura size grows with the worn mold, zones cap damage for molds under the recommended tier, the rebirth level target rises (100, 125, 175, 225…), and equipped spores circle the body instead of trailing (`Core/Follow` and `SporeFollowController` removed).
- **Hub, training and world are Selim's** (`WorldService`, `TrainingService`, `GameConfig`), so the ladder and pad layout from section 1 is replaced by his.
- **Kept from Lord's side:** the save lock-out fix (`DataService`), per-player purchase and rebirth sounds, `Shared/Format` for coin text, the clearer server messages, units walking across pattern jumps (`Core/Chase`), `Economy.unitXp`, and the lighting in `default.project.json`.
- **Manifest:** removed the rows only the replaced UI and animation used (`ui_icon_*`, `fx_unit_windup`, `fx_egg_open`, `sfx_unit_windup`, `sfx_egg_shake`). `ui_teleport` stays because Selim's `Ui.luau` names it.

All gates green (`python scripts/check.py`, 76 specs). Not played in Studio after the merge.

### Lord's playtest fixes, 1 December

- **Strength only grows from training.** Level no longer adds +1% strength (`Core/Strength`): XP from fights only counts toward rebirth, so clearing a zone never raises strength. CLAUDE.md and PLAYTEST 3.5 updated. **Lord:** the sheet's Simulator tab still has the level term.
- **Level panel:** now small, under the boost buttons on the left, so the middle of the screen stays clear. The green "Petri Dish · +4/sec, Click for a bonus" line is gone; the hint panel hides while training.
- **+N each second:** while training, the server sends the strength that second's training added (`TrainingGain` remote) and the client pops "+N" over the character once a second. Bonus clicks only bump the counter.
- **Trainer signs:** show the tier multiplier ("x8"), not raw training per second. Six signs (Wet Sponge, Compost Heap, Rotten Log, Glowing Spore Pod, Crystal Cave Vent, Lava Vent) showed as empty boxes: a TextScaled label first laid out while out of range never got text. Pixel-sized signs (`sign` with `lineHeight`) now use a fixed text size and grow to fit their text.

Checked in Studio Play: all 11 trainer signs render and fit, "+4" arrives once a second on the Petri Dish, Level 0 -> 100 leaves strength unchanged, no script errors.

### Lord's playtest fixes, 1 December (second pass)

- **No standing text mid-screen.** The "Training ← · Zone 1 straight ahead" line is gone. That spot only shows a short line while you stand on a pad you cannot use yet ("Requires 2 rebirths").
- **Enemies left moved to the left column**, into the boost buttons' slot (hidden during a run). The box shows the zone name over "7 enemies left" (or the coins at risk, or the cash-out line). The level panel moves down under it during a run.
- **No fuse button in the Spores menu.** Fusing is only at the hub's Fuse Station, which still opens the fuse screen.
- **Only training raises strength.** Strength is now the trained total. The mold, spores, rebirths and VIP make up a **training multiplier** that scales every rep (`Strength.trainingMultiplier`, `Progression.gainPerRep`). The HUD shows "Training multiplier ×N" under strength. The rebirth screen says "+2% training multiplier". **Lord:** old saves keep their trained number, so a player who wore a high mold sees lower strength after this update. The sheet's Simulator tab still uses the old formula.
- **Health bar:** it was the same red as the enemy bars and carried the zone name, so it read like an enemy's. Now it says YOUR HEALTH with "65 / 100 HP", has a thicker bar that goes green → yellow → red, and flashes with a red "-14" on each hit.
- **Zone 5 was nearly impossible with a low mold.** Zone 5 recommends mold tier 3. On mold 2 the old rule capped aura damage so the boss needed 30 s inside the aura however strong you were (~64 s of contact for the whole zone). The cap is now a penalty: aura damage × `GameConfig.fight.underTierDamageFactor` (placeholder 0.5) per missing tier, so more strength always wins. Gate screens say "STRENGTH" instead of "IS".
- **Dev commands (Studio only):** `DevCommand:Invoke("zone", 5)` starts a run in any zone, `DevCommand:Invoke("mold", 3)` owns and wears a mold.

Checked in Studio Play: no middle text in the hub; Zone 1 and 3 show the left box; wearing mold 2 kept strength at 10 and training then gave 40/s; a hit showed "-14" and the bar went yellow; Zone 5 on mold 2 with 2M strength cleared in about 6 s; no script errors. Not checked on a phone layout.

### Selim's layout pass and Teleport Station, 3 December

- **Hub layout:** mold shop on the left deck, training on the right deck, eggs in the back garden, Fuse + VIP in the back-left corner, Rebirth + VIP altar in the back-right corner.
- **Auras:** solid shaded disc per mold (`src/client/MoldThemes.luau`) with per-mold particles. **Moving sparkles:** `SparkleController` animates the floating bits baked into the voxel models (list in `SparkleParts`, re-measure with `scripts/measure_sparkles.luau`).
- **Teleport Station is back (Selim asked for it).** It is your 30 November teleport, restored and given a place in the hub: `hub_teleport_station` stands beside the walk just before the Zone 1 gate (placeholder, new manifest row), and the HUD TELEPORT tile opens the same menu. Zones 2-20; a zone opens once the zone before it was cleared in any run; paying starts a fresh run there with nothing at stake (a disinfect retries from the entrance, like Zone 1). Server: `TeleportZone` remote in `ZoneService`, rules in `Economy.teleportPrice` / `Economy.canTeleport` (specs back in `tests/Economy.spec.luau`). Price = `GameConfig.teleport.priceFactor` (placeholder 1) x the zone before's base clear payout. CLAUDE.md now says runs can start at a later zone through the station and coins also pay for it. **Lord:** please confirm the rule and tune the price, and move it into the sheet when the Params tab gets a row for it.
- Checked in Studio: station prompt and HUD tile open the menu, locked zones show "CLEAR ZONE N TO UNLOCK", buying Zone 3 took 467 coins and started the Zone 3 run at its entrance, and the tile hides during the run.

### Lord's hub pass, 4 December

- **Signs are floating text now.** No boxes or plates behind world signs. Names stay white with a black outline. The state line is **green** when the thing is available to you and **red** when it is not:
  - molds: price, or Owned / Equipped / Free (green if owned or affordable)
  - training pads: rebirths needed
  - eggs: price
  - the cash-out pad: red until you clear the zone, then green with the payout
  
  Code: `Shared/SignText` builds them and `SignController` colours them per player from their own state. The server tags each sign `StudSign` with a `SignKind` attribute.
- **Only molds 1 to 10 are in the game for now.** `GameConfig.molds.activeCount = 10`, read through the new `Core/Molds` (shop, inventory, aura size, dev commands, effects). Molds 11 to 20 stay in the sheet, the manifest and the art place, untouched, for later. A save wearing a parked mold switches to its best owned active mold. Aura size now runs from mold 1 to mold 10.
- **Mold shop: 2 rows of 5,** read left to right from the main walk, cheapest nearest spawn; the back row is raised on a riser. Layout numbers are in `GameConfig.hub.moldShop`.
- **Hub recolour.** Bright, vibrant colours from a colour-theory pass, saved to the vault as [Mold Evolution color theory](Roblox/Design/Mold%20Evolution%20color%20theory.md) for anything designed from now on:
  - mold shop: violet deck, hot-pink plinths
  - training: aqua deck, white pad rims, vivid tier-coloured pads
  - eggs: sunny yellow and orange garden
  - cliffs: soft periwinkle so they recede
  
  All colours are in `Shared/Config/HubPalette.luau`. Lighting was retuned in `default.project.json`: brighter, colour correction saturation 0.2, lighter bloom, thin haze.
- **Teleport Station replaces the VIP stand** in the back-left corner (`GameConfig.hub.teleport`, facing the plaza). VIP is sold only in the in-game store. The VIP Spore Altar training pad stays. The station is a new Blender model, `assets/hub/_build/hub_teleport.py` (Selim's kit, his files untouched). It has:
  - an indigo hex dais with gold trim and a gold TELEPORT nameplate
  - a glowing rune pad and three curved pylons with crystals
  - a glass beam with a light spiral
  - three warp rings and an orb crown
  - floor chevrons
  
  12,400 triangles, 14 × 13 × 16 studs. In game, `SpinController` (list in `SpinParts`) spins the rings and spiral locally with a gentle bob and adds a rising particle column. `SparkleParts` animates its motes. The prompt and the HUD tile open the same Teleport menu.
- **Disinfected = back to the hub,** in every zone. The run ends, unbanked coins are lost, and the screen says DISINFECTED! with the coins lost or "BACK TO THE HUB". The Zone 1 retry and its countdown ring are gone. CLAUDE.md and PLAYTEST 4.8 are updated.

**For Selim:**
- `hub_teleport_station` is in the art place (`MoldEvolution-art.rbxl`) and in the manifest as `in_progress`. I made it for Lord in Blender with your kit. Approve it, tweak `hub_teleport.py`, or replace it under the same ID.
- The meshes were uploaded with Studio's Import 3D to the account signed into Studio on Lord's PC.
- `hub_vip_area` is no longer placed. Its art and manifest row stay.
- The hub colours moved to `HubPalette`. Change colours there, following the vault note.

**Checks:** all gates green (`python scripts/check.py`). Seen in Studio Play:
- mold signs: white names, red prices you cannot afford, green EQUIPPED
- the 2 × 5 shop from the walk
- training signs in green and red
- a death in Zone 4 landing at the hub spawn with "DISINFECTED! / BACK TO THE HUB"
- the recoloured hub
- the Teleport Station: spinning rings, the particle column and sparkles, the TELEPORT sign; its prompt opens the Teleport menu
- no new script errors (the old `rbxassetid://203785492` content warning is still there)

Not checked on a phone layout.

### World 2: Planet Sterilia, 5 December

Built from the approved theme (`Roblox/Design/Mold Evolution World 2 theme.md`) and decisions D1-D10 in CLAUDE.md. Everything below was built and checked **headlessly on this PC**: no Studio, no playtest. Lord and Selim run the playtest (PLAYTEST section 10).

**Rules and code**
- `GameConfig.worlds` lists both worlds: zones, molds, origin and hub prefix. World 2 is zones 21-40 and molds 11-20 at origin (4000, 0, 0). Pure rules are in `Core/Worlds`. `Core/Molds` and `Core/Aura` are world-aware: aura runs from mold 1 to mold 20, and recommended tiers are global (zones 21-22 recommend mold 11, ..., zone 40 recommends mold 20).
- Sheet: Zones rows 21-40 and a `World` column. The health curve is a placeholder (D8): **Lord retunes it**.
- `WorldService` builds both hubs from the World 1 layout, offset by the origin. Each hub has its own spawn, shop (its world's 10 molds), eggs, pads and Fuse, Rebirth and Teleport stations. World 2 uses the World 2 palette (`HubPalette.forWorld`).
- **World Portal** (D1): in Zone 20's far wall. Once Zone 20 is cleared, walking in banks the cleared run's payout and goes to the World 2 hub. The server checks it.
- **Teleport Station world switch** (D7): world tabs, free hub travel (`TravelWorld` remote), and the selected world's zones. Locked worlds show what opens them.
- Death and cash-out return the player to the hub of their current world. Respawn uses `RespawnLocation`, with a server fallback move.
- Server checks: World 2 gates, the shop (World 2 molds need World 2 open) and `zonesCleared` (rises one zone at a time).
- Dev command: `world <n>`.
- Specs: `tests/Worlds.spec.luau` (10 tests). `python scripts/check.py` is green (89 tests).

**Art (procedural Blender on Selim's kit, new `_w2` build files only)**
- Arenas 31-40 and `hub2_ground`: built, voxel pass, reviewed in the local viewer and on the contact sheet.
- Arenas 21-30: built, voxel pass, reviewed on the contact sheet.
- Portals 21-40, the hub2 stations and mold shop, and the World Portal: same footprint, pivot and facing as the World 1 pieces; spinning rings and sparkles registered.
- Units `unit_21`-`unit_40` (60, small / medium / boss): built, voxel pass, reviewed on `assets/unit/previews/_all_w2.png` and the voxel sheet. Every part is under 20,000 triangles (largest 19,000 after the voxel pass). Characters are listed in `assets/unit/README.md`.
- Attack effects `fx_21`-`fx_40`: `assets/effect/install_effects_w2.luau`, previews in `assets/effect/previews`.

**Studio pass (5-6 December, Lord's PC, where Studio is allowed):** the `_w2` voxel GLBs are imported into `MoldEvolution-art.rbxl` and installed (hub 7, units 60, portals 20, arenas 20, every MeshId `rbxassetid://`), and the 20 attack effects are installed. How it went and what to avoid: `Roblox/References/Skills/mold-evolution-world-builder/references/world2-build-log.md`.

### World 2 playtest and handoff place, 6 December

- **Combined place rebuilt** from the art place: `playtest/MoldEvolution-Combined-Handoff.rbxl` now carries both worlds' art (381 assets, 0 placeholders at boot). `scripts/package_place.luau` checks the two-world minimums (units 120, portals 40, arenas 40, hub 14, effects 46).
- **World 2 sparkles measured** in Studio (`SparkleParts`). The measure script now counts a piece as floating only when its centre **and** its six outermost vertices are clear of the rest of the model, so crowns, visors and cones glued at one edge stop showing up. A few hits are left out by design: the glass ground rings under units 25, 32 and 39, the crystal ring round the Zone 40 boss, the teleport station's spinning warp ring (already in `SpinParts`), the rebirth station's white orb (off-centre, it would drift out of its ring) and the hub floor (World 1's floor has none either). `hub_world_portal` keeps its designed motes.
- **PLAYTEST section 10 run in Studio Play on the combined place: all pass.** See the results log.
- **Sound:** none added, on purpose (Lord, 6 December). Sounds stay as logging no-ops.

**For Lord (numbers, your call):**
- World 2's placeholder curve is far off the mold ladder. Zone 21 pays 104B coins per clear, and the Zone 21 teleport costs 37.8B, but mold 20 costs only 30B, so the whole World 2 shop is bought after one clear.
- From Zone 33 on, the payout is above 2^53 (about 9.0e15), the largest whole number a Luau number holds exactly. Coins there stop counting in single coins. Zone 40 pays 2.3e19.
- Retune the Zones and Molds tabs (D8) before shipping.

**For Selim (UI, small):**
- In the Teleport menu, "PLANET STERILIA (LOCKED)" runs past the right edge of its tab.
- In both hubs, the HATCH SPORES title sits on top of the EGG 2 sign.
