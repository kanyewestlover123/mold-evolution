# Playtest checklist: +1 Mold Evolution

Run this before calling a build playable. Every line is a pass/fail check.

## Setup

1. Pull the latest `main` or download [the combined handoff place](playtest/MoldEvolution-Combined-Handoff.rbxl) from GitHub using **Download raw file**.
2. Open the `.rbxl` in Roblox Studio and press **Play**. The file already includes the game scripts and Studio assets.
3. Check **View > Output** for the server and client build stamps in section 1. For a quick review, start with the Store and HUD (2.6), training stations (2.3 and section 3), equipped molds (section 5), and the aura in Zone 1 (4.3).
4. In the server view's Command Bar, Studio test helpers can advance the local test:
   ```lua
   game.ServerStorage.DevCommand:Invoke("dump")          -- summary of your data
   game.ServerStorage.DevCommand:Invoke("coins", 35000000000) -- enough to try Bread, Pink and King Cosmic
   game.ServerStorage.DevCommand:Invoke("xp", 99999)     -- jumps to Level 100
   game.ServerStorage.DevCommand:Invoke("trained", 5000)
   game.ServerStorage.DevCommand:Invoke("rebirths", 500) -- opens every training tier
   game.ServerStorage.DevCommand:Invoke("clear", 5)      -- zonesCleared = 5
   ```
   Without "Enable Studio Access to API Services", data is not saved (Output warns once). That is expected.

## Package code and assets

Use the latest asset-bearing Studio place as the base. Rojo supplies the source trees. The packaging script preserves the asset catalog and verifies the code and assets in the combined file. Choose a new output path for each pack, then replace the tracked copy after verification.

```powershell
$build = Join-Path $env:TEMP ("mold-handoff-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $build | Out-Null
rojo build -o "$build/Code.rbxl"
lune run scripts/package_place playtest/MoldEvolution-Combined-Handoff.rbxl "$build/Code.rbxl" "$build/MoldEvolution-Combined-Handoff.rbxl"
```

If the packer says `Incomplete asset base: effect` or `audio`, the base place is older than the training absorb pieces. Add them without Studio, then pack from the new file:

```powershell
lune run scripts/install_into_place assets/effect/install_effects_train.luau <old place> <new place>
```

The designer is a Roblox Studio collaborator. For a file-based test, share the combined .rbxl so they can open it directly in Studio and press Play. For a shared test, update the intended Team Create test place with the combined build, then have the designer open that place in Studio. Coordinate with them first if they have edits in progress.

In either test, confirm the server and client build stamps and check that the molds, eggs and arenas render from the designer's session. If the build stamp matches and art is missing, check the asset IDs and the test experience's asset permissions.

## 1. Boot

| # | Check | Pass when |
| --- | --- | --- |
| 1.1 | Server build stamp | Output shows `[Mold Evolution] Server started - BUILD combined-handoff` |
| 1.2 | Client build stamp | Output shows `[Mold Evolution] Client started - BUILD combined-handoff` |
| 1.3 | No errors | No red errors and no `[Boot] ... failed` warnings in Output |
| 1.4 | Placeholders | `ReplicatedStorage/Assets/<type>/<id>` exists for every model-type manifest ID |
| 1.5 | World | `Workspace/World` has `Hub` and `Zone01`..`Zone20` |

## 2. Hub

| # | Check | Pass when |
| --- | --- | --- |
| 2.1 | Spawn | You spawn in the hub, on the ground, not falling |
| 2.2 | Mold shop | Behind spawn, 20 stands in a compact four-row market. Each sign shows name, multiplier and price (Bread = FREE). |
| 2.3 | Training deck | Starter pad is on the left near spawn. All 10 tiers and the VIP altar show their rate or requirement. The starter platform is low and plain. Higher ranks add studs, pylons and lighting. |
| 2.4 | Eggs and stations | Eggs are across from training. Fuse, Rebirth and VIP stations are visible off the main route. |
| 2.5 | Fight entrance | The path straight ahead leads to Bread Box and shows the recommended IS. |
| 2.6 | HUD | Coins, IS, level and XP are readable. The storefront, spores and rebirth shortcuts open the matching panels. The Store shows VIP, boosts, slot unlocks and hatching. |
| 2.7 | Mold body | The visible player is the equipped mold. Movement and training animate the mold body, and the normal avatar stays hidden after respawn. |
| 2.8 | Perimeter | The hub, crossings and all 20 arenas have 32-stud walls with clear gate openings. |

## 3. Training

| # | Check | Pass when |
| --- | --- | --- |
| 3.1 | Standing still | At the Petri Dish with no boost, Trained increases by 4 each second without input. |
| 3.2 | Bonus input | Clicking or tapping the world on a pad adds 1 Trained per accepted input. The server accepts at most two bonus inputs per second. |
| 3.3 | Leaving or opening a menu | Stepping off immediately stops gains. Clicking or tapping an open menu does not count as bonus input. |
| 3.4 | Locked tier | Wet Sponge at 0 rebirths shows the 2-rebirth requirement and grants no gains. The VIP altar requires VIP. |
| 3.5 | Strength shown | HUD strength = Trained. Buying or wearing a mold, equipping spores, rebirthing and VIP leave strength unchanged and raise the "Training multiplier" line; training then gains rep x multiplier. Level adds nothing. |
| 3.6 | Absorb | Each gain squashes the object, sends orbs into the mold one after another and floats one green "+N" up from the object. The mold swells slightly per landing with a spark and a blip. The "+N" amounts add up to the strength gained. |
| 3.7 | Absorb by tier | Tiers 1-3: 2 to 5 plain orbs. Tiers 4-7: trails. Tiers 8-10: 10 to 14 big orbs, a ring flash and a very slight shake. VIP altar: the same in gold. The blip is higher at higher tiers. |
| 3.8 | Absorb while clicking fast | Fewer orbs per gain, no lag, readable numbers. After stepping off: no orbs left, and the mold and the object are back to normal size. |

## 4. Zones and fights

| # | Check | Pass when |
| --- | --- | --- |
| 4.1 | Enter Zone 1 | Walking through the hub gate starts a fight with 7 units. The gate shows suggested IS before entry. |
| 4.2 | One-way progress | The far gate is unavailable until all 7 units are infected. |
| 4.3 | Units and aura | Units move smoothly. Walking near them drains their bars automatically. The outer ring shows attack range and the aura brightens on enemy contact. |
| 4.4 | Safe entrance | Standing at the entrance takes no hits and cannot reach units with the aura. |
| 4.5 | Zone 1 at suggested IS | The boss takes about eight seconds of sustained aura contact. Collision damage still applies if you touch it. |
| 4.6 | Infect | Empty bar removes a unit and grants XP. The coin balance stays the same throughout the fight. |
| 4.7 | Collision and health | Touching a unit costs health and grants short invulnerability. There is no regeneration during the fight. |
| 4.8 | Disinfection | In any zone, including Zone 1, the run ends and you return to the hub with full health after the DISINFECTED! text. |
| 4.9 | Clear | The last infection updates highest cleared zone. The payout appears on the pad and the next gate opens without a popup. |
| 4.10 | Cash out | Stepping onto the gold pad pays the shown amount once and returns you to the hub. |
| 4.11 | Continue | The next gate shows recommended IS and the amount at risk. Clearing the next zone replaces the previous offer. |
| 4.12 | Risk and exit | Getting disinfected after continuing ends the run and forfeits unbanked coins. Exiting or resetting also forfeits unbanked coins. |
| 4.13 | Zone 20 | The final zone has a cash-out pad and its units cycle through patterns. |
| 4.14 | Other players | Two players can see each other in an arena. Each player has their own enemies, cash-out amount and access to the next gate. |

## 5. Molds

| # | Check | Pass when |
| --- | --- | --- |
| 5.1 | Too poor | Buying with too few coins says the price, nothing changes |
| 5.2 | Buy | With coins: price deducted, mold owned and worn, IS multiplied |
| 5.3 | Switch | Equipping an owned mold is free and changes IS. Compare Bread, Pink and King Cosmic in the same spot to see the increase in body size. |
| 5.4 | Inventory screen | Lists molds with price and multiplier, owned/worn state correct |

## 6. Eggs, spores, fusing

| # | Check | Pass when |
| --- | --- | --- |
| 6.1 | Hatch 1x | At an egg with coins: price deducted, one spore of that egg's rarities, result shown |
| 6.2 | Too far | Hatching away from the egg does nothing |
| 6.3 | 3x without pass | Refused / offers the pass |
| 6.4 | Equip | Up to 3 spores (4 with VIP, 6 when filled); IS rises by their power |
| 6.5 | Slot limit | Equipping past the slot count is refused |
| 6.6 | Fuse | At the Fuse Station, 5 unequipped identical = 1 Gold; 5 Gold = 1 Rainbow |
| 6.7 | Fuse equipped | Equipped copies are not consumed |
| 6.8 | Worn spores | Equipped spores float around the character |

## 7. Rebirth

| # | Check | Pass when |
| --- | --- | --- |
| 7.1 | Too low | Below Level 100: "Rebirth needs Level 100." |
| 7.2 | Rebirth | At Level 100: rebirths +1, Trained and Level reset, coins/molds/spores/zones kept |
| 7.3 | Tier unlock | After 2 rebirths the Wet Sponge grants 8 Trained per second without a boost |
| 7.4 | XP curve | XP needed for Level 100 rises 5% per rebirth |

## 8. Store (Studio grants free while product IDs are 0)

| # | Check | Pass when |
| --- | --- | --- |
| 8.1 | VIP | IS x1.25, slots 4, mold prices -10%, VIP altar trains x350 |
| 8.2 | Training boost | Each buy: 2x, 3x ... 6x, then "already at 6x" |
| 8.3 | Coin boost | Same steps; cash-out payouts scale with it |
| 8.4 | Slot fill | Slots go to 6, then "All 6 slots are already open." |
| 8.5 | 3x hatch / auto-hatch | Buttons work after the pass; auto-hatch stops with a message when broke |

## 9. Persistence (needs API access on, or a published place)

| # | Check | Pass when |
| --- | --- | --- |
| 9.1 | Save on leave | Stop, Play again: coins, molds, spores, zones, purchases are back |
| 9.2 | Offline mode | With API access off, a single warning and play continues |

## 10. World 2: Planet Sterilia

Dev shortcuts (Studio command bar, server view): `DevCommand:Invoke("clear", 20)` opens World 2, `("world", 2)` goes to its hub, `("zone", 21)` starts a run in Zone 21, `("mold", 11)` wears mold 11.

| # | Check | Pass when |
| --- | --- | --- |
| 10.1 | Portal closed | In Zone 20 before any Zone 20 clear: the far-wall World Portal sign is red "Clear Zone 20 to open"; walking in says "Clear Zone 20 to open the portal." and nothing else happens |
| 10.2 | Portal open | Clear Zone 20, walk into the portal without cashing out: the payout is banked ("Banked N coins."), then "Welcome to Planet Sterilia!" and you stand in the World 2 hub facing its gate |
| 10.3 | Hub layout | From the World 2 spawn: mold shop deck on the left (molds 11-20, 2 rows of 5, cheapest nearest spawn), training on the right, eggs behind, Fuse / Rebirth / Teleport in the back corners, teal floor and lavender cliffs |
| 10.4 | Stations | World 2's eggs hatch, its Fuse Station fuses, its Rebirth Station rebirths, its training pads train (same tiers as World 1) |
| 10.5 | Zone 21 run | The hub gate shows ZONE 21 - CRASH CRATER and is open; walk in, clear it, the next gate opens to Zone 22; cash out returns you to the **World 2** hub |
| 10.6 | Death in World 2 | Get disinfected in Zone 21+: back to the **World 2** hub. Reset the character (Esc > Reset) in World 2: you respawn in the World 2 hub |
| 10.7 | World switch | Teleport menu: two world tabs. World 2's tab says LOCKED before Zone 20 is cleared, and its hub row cannot be pressed. After: World 1 hub row takes you back to World 1, World 2 hub row takes you to World 2, both free. Zones 21-40 rows unlock one by one and cost coins |
| 10.8 | Molds 11-20 | Buy and wear mold 11 in the World 2 shop: the aura grows; mold 20's aura is the largest; any owned mold can be worn in either world; the inventory shows all 20 |
| 10.9 | Tiers | Zone 21-22 gates suggest mold tier 11, Zone 39-40 tier 20; wearing mold 10 in Zone 21 still drains units, only slower |
| 10.10 | World 1 unchanged | World 1's hub, gates 1-20, cash-outs and teleports behave exactly as before |

## 11. Playtime gifts

Server Command Bar helpers: `game.ServerStorage.DevCommand:Invoke("playtime", 60)` adds 60 minutes, and `Invoke("newgifts")` ends the 20 hours.

- [ ] 11.1 The REWARDS button counts down from 5:00, then shows CLAIM! and the number of ready gifts.
- [ ] 11.2 FREE GIFTS shows 12 boxes with their prizes and running countdowns. Text fits on PC and phone.
- [ ] 11.3 Coin gifts pay once, even on a double click. Egg and spore gifts play the hatch animation.
- [ ] 11.4 Gift 10 is a Gold Legendary and gift 12 is a Mythic.
- [ ] 11.5 During a run the CLAIM buttons are grey and the server refuses claims.
- [ ] 11.6 After `newgifts`, ready gifts you had not opened are added once and the countdown restarts at 5:00.
- [ ] 11.7 In a place that saves: leave and rejoin. Time played, opened gifts and boost time left are kept.
- [ ] 11.8 Gifts 1, 5, 7 and 11 start timed boosts. Each shows a countdown beside the strength plate, and training, cash-out or XP goes up by that much until it ends. `Invoke("skipboosts", 4)` runs them down by 4 minutes.

## Results log

Record each run: date, build stamp, who ran it, failures with the check number.

### 2026-11-28, BUILD m1 (historical)

Sections 1-8 run. Section 9 not run: the place is not published, so DataStores are off (9.2 passes: one warning, play continues). Multiplayer visibility (other players see you, never your units) not run: the MCP playtest is solo only.

Found and fixed in this run (all re-tested and passing):

| Check | Problem | Fix |
| --- | --- | --- |
| 4.4 | Units came 9.9 studs from the entrance, inside the 10-stud aura: free risk-free draining | `unitMargin` 10 -> 13 (12.6-stud gap), plus a spec that fails if layout or aura make it unsafe again |
| 2.2-2.5, 4.5 | Hub signs and placeholder labels were fixed pixel sizes and piled on top of each other; unit health bars did not render (AlwaysOnTop) | Signs, labels and unit bars sized in studs; bars no longer AlwaysOnTop |
| 5.4, 6.x, 8.x | Inventory, store and egg screens could all be open at once, HUD text showed through them | One screen at a time, drawn above the HUD, opaque while placeholder |
| 8.5 | Auto-hatch button stayed "ON" after the server stopped it | New `AutoHatch` server->client event keeps the button in sync |
| 6.2 | Hatching away from the egg failed silently | "Walk up to Egg N to hatch it." |
| 6.6 | No message on a successful fuse; fusing a Rainbow said "need 5 copies" | "Fused 5 X into 1 Gold X!" and "Rainbow is the top version" |
| 2.6 | On a short window the coins/boost panels overlapped the Inventory/Store buttons | Coins, boosts and VIP badge moved top-right |

Known and left as is:

- The hub portals are 2 studs apart, so walking along the portal row touches neighbours and shows "Clear X first." for locked ones. Expected portal behaviour; spacing is the friend's hub layout call.
- After a clear, the next attempt of the same zone starts 4 s later wherever the player stands (spawn protection covers the first 2 s). Repeat clears are the farming loop.
- `ContentId: rbxassetid://203785492 ... Asset type does not match` in Output is not from this project's code (no reference in `src/`); it comes from Studio or a plugin.

### 2026-11-30, BUILD m2, Studio solo

- Verified starter passive training (+4 after one second) and a bonus input (+1).
- At 40 starting IS, cleared Zone 1 in about 17 seconds. The next gate refused entry before the clear.
- Verified the 170-coin Zone 1 cash-out, then a separate run that continued to Zone 2 and banked 467 coins total.
- Verified that disinfection after continuing returned the player to the hub with their banked balance intact.
- Checked 895 floor locations across the hub route and all 20 arenas.
- Mobile touch, multiplayer and published DataStore persistence remain to be tested.

### 2026-12-06, BUILD combined-handoff (World 2), Studio solo, run by Claude on Lord's PC

Combined place packed from `MoldEvolution-art.rbxl`. Both build stamps show and boot reports 0 placeholders. Section 10 all pass:

- 10.1-10.2: before the Zone 20 clear, walking into the World Portal keeps you in Zone 20. After the clear, it moves you to the World 2 hub at (4000, 3, 22).
- 10.3: the World 2 hub matches World 1's layout from spawn, with a teal floor and lavender cliffs. The shop holds molds 11-20.
- 10.4: in World 2, training gave +12 in 3 s on pad 1. Egg 1 hatched 3 times. The Fuse Station gave the copies message next to it and "Fuse at the Fuse Station" away from it. Rebirth 1 went through. Buying and wearing mold 11 worked.
- 10.5: the gate shows ZONE 21 - CRASH CRATER. The run cleared and the next gate opened. Cash-out banked the payout and returned you to the World 2 hub.
- 10.6: being disinfected in Zone 23 and a character reset both return you to the World 2 hub.
- 10.7: both world tabs show. Before the Zone 20 clear, World 2 shows LOCKED with "Clear Zone 20 to open this world". The server refuses `TravelWorld(2)` and moves back a client that teleports itself into World 2. Once open, the hub rows travel both ways for free, and zone rows 21+ unlock one at a time with prices.
- 10.8-10.9: aura radius is 7.5 on mold 1, 14.8 on mold 10, 15.7 on mold 11 and 23.0 on mold 20. Zones 21-22 recommend tier 11 and zones 39-40 tier 20. Mold 10 in Zone 21 deals half damage.
- 10.10: World 1's Zone 1 run, clear and 170-coin cash-out still return you to the World 1 hub.
- No script errors. Only the placeholder sound logs and the old `rbxassetid://203785492` warning appear.

Not run: phone layout, multiplayer, DataStore persistence. Balance and UI notes are in HANDOFF (6 December).

### 2026-12-06, cleanup pass (performance and bug fixes), Studio solo, run by Claude on Lord's PC

Changed scripts loaded into the combined place, then repacked with `scripts/package_place` (381 assets verified).

- Zone 1 run: units moved, the aura infected all 7, the exit opened, cash-out banked the payout and ended the run.
- Bought and wore mold 3. Egg 3 hatched a Frost Bloom, Equip Best wore it, and only this player got the hatch sound.
- Hub: spinning rings turn, and all 22 signs in range bob.
- `zone 21` with mold 11: the World 2 run starts at x = 4000 with 7 units. The HUD and the gate popup show the shared number format (10M, 43B, x61K).
- No script errors. Only the placeholder sound logs and the old `rbxassetid://203785492` warning appear.

### 2026-12-07, training absorb animation, Studio solo, run by Claude on Lord's PC

Checks 3.6-3.8 at Petri Dish, Sewer Grate, Cosmic Spore Reactor and the VIP altar, standing still and sending ten taps a second. Real mouse clicks were also checked at the Reactor.

- The "+N" amounts matched the trained strength exactly at each pad.
- Most orbs in the air at once: 2, 8, 13 and 13. The mold never passed 1.06x. The slowest frame was 45 ms, and most runs stayed at 60 fps.
- After stepping off: no orbs left, and the mold, its joint, the object and the camera were back to their exact starting values.
- Also checked: mold 20 (14 parts) at a World 2 pad, changing mold while training, and dying mid-wave.
- No script errors. Only the placeholder sound logs and the old `rbxassetid://203785492` warning appear.

Not run: phone layout and multiplayer. How the blip sounds needs a listen: only its loading, length and pitch were measured.

### 2026-12-07, playtime gifts, Studio solo, run by Claude on Lord's PC

- 11.1-11.6 passed on PC. The button, menu text and a Legendary gift also passed on a simulated Galaxy A06.
- The server ignored claims for a gift that was not ready, one already opened, and invalid gift numbers.
- `newgifts` with 9 ready gifts unopened added exactly their 17,340 coins and 5 spores, once.
- No script errors. Only the placeholder sound logs and the old `rbxassetid://203785492` warning appear.

Not run: 11.7 (Studio does not save this place) and multiplayer.

### 2026-12-07, timed boost gifts, Studio solo, run by Claude on Lord's PC

- 11.8: at the Petri Dish, training went from 4 to 8 a second with gift 1, then 12 with gift 11. When the 3x ended the 2x carried on, then training was back to 4.
- A Zone 1 clear with both boosts offered 340 coins (170 without) and gave 170 XP (85 without).
- No script errors.

Not run: 11.7 and the boost plates on a phone.
