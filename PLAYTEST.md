# Playtest checklist: +1 Mold Evolution

Run this before calling a build playable. Every line is a pass/fail check.

## Setup

1. Open `MoldEvolution-Run-Playtest.rbxl` in Studio. If testing source edits in another place, connect Studio to `rojo serve` first.
2. Press **Play** (solo).
3. Studio test helpers (server view command bar, Studio only):
   ```lua
   game.ServerStorage.DevCommand:Invoke("dump")          -- summary of your data
   game.ServerStorage.DevCommand:Invoke("coins", 100000)
   game.ServerStorage.DevCommand:Invoke("xp", 99999)     -- jumps to Level 100
   game.ServerStorage.DevCommand:Invoke("trained", 5000)
   game.ServerStorage.DevCommand:Invoke("clear", 5)      -- zonesCleared = 5
   ```
   Without "Enable Studio Access to API Services", data is not saved (Output warns once). That is expected.

## 1. Boot

| # | Check | Pass when |
| --- | --- | --- |
| 1.1 | Server build stamp | Output shows `[Mold Evolution] Server started - BUILD m3` |
| 1.2 | Client build stamp | Output shows `[Mold Evolution] Client started - BUILD m3` |
| 1.3 | No errors | No red errors and no `[Boot] ... failed` warnings in Output |
| 1.4 | Placeholders | `ReplicatedStorage/Assets/<type>/<id>` exists for every model-type manifest ID |
| 1.5 | World | `Workspace/World` has `Hub` and `Zone01`..`Zone20` |

## 2. Hub

| # | Check | Pass when |
| --- | --- | --- |
| 2.1 | Spawn | You spawn in the hub, on the ground, not falling |
| 2.2 | Mold ladder | Behind spawn, 4 lit steps of 5 molds, cheapest on the left of the lowest step. Each price plate shows name, multiplier, price (Bread = FREE). A bouncing NEXT marker sits over the cheapest mold you do not own. The top step is walkable. |
| 2.3 | Training path | Left of spawn: two rows of round pads facing the path, Petri Dish nearest spawn, VIP altar at the end. Each object shows its rate or requirement. |
| 2.4 | Eggs and stations | Right of spawn: the 3 eggs stand in a row inside the hatch garden and each Hatch prompt works from the garden's front. Fuse, Rebirth and VIP are beside the gate approach. |
| 2.5 | Fight entrance | The path straight ahead leads to Bread Box and shows the recommended IS. |
| 2.6 | HUD | IS and coins are the two big numbers bottom-left (top-left on a phone), each with its details in small text under it. Level bar bottom-centre. PC: REBIRTH / STORE / SPORES on the right, clear of the chat window. Phone: nothing under the thumbstick or jump button, every button at least 44 px tall. |
| 2.7 | Wearing | The equipped mold appears on the character. |

## 3. Training

| # | Check | Pass when |
| --- | --- | --- |
| 3.1 | Standing still | On the Petri Dish pad with no boost, Trained increases by 4 each second without input. The pad gets a pulsing ring, TRAINING! pops once, and a green +4 rises each second. |
| 3.2 | Bonus input | Clicking or tapping the world on a pad adds 1 Trained per accepted input, shown as a yellow +1. The server accepts at most two bonus inputs per second. |
| 3.3 | Leaving or opening a menu | Stepping off immediately stops gains, removes the ring and pops STOPPED. Clicking or tapping an open menu does not count as bonus input. |
| 3.4 | Locked tier | Wet Sponge at 0 rebirths shows the 2-rebirth requirement and grants no gains. The VIP altar requires VIP. |
| 3.5 | IS shown | HUD IS = Trained x mold x (1+spores) x (1+0.01 Level) x (1+0.02 Rebirths) x VIP. |

## 4. Zones and fights

| # | Check | Pass when |
| --- | --- | --- |
| 4.1 | Enter Zone 1 | Walking into the hub gate opens the IS comparison. Confirming starts a fight with 7 units. |
| 4.2 | One-way progress | The far gate is unavailable until all 7 units are infected. |
| 4.3 | Units and aura | Units move smoothly. Walking near them drains their bars automatically. The green footprint brightens when dealing damage. |
| 4.3a | Chasing | Walk into the arena: the nearest units (at most 3) turn and walk at you; the rest keep the zone's pattern. Walking away always outpaces them. Step back to the entrance and they return to their pattern. |
| 4.3b | Wind-up and lunge | A unit that gets close stops, glows red, leans back and shakes, and a red strip on the ground points at you and follows you. The strip turns bright yellow just before the dash (the aim is locked). Stepping out of the strip then makes it miss; standing in it gets you hit. |
| 4.3c | Hits match the screen | A hit only happens when a unit visibly touches you, and a lunge that visibly misses never hits. Repeat with Studio's network simulation at about 150 ms. |
| 4.4 | Safe entrance | Standing at the entrance takes no hits and cannot reach units with the aura. |
| 4.5 | Zone 1 at 40 IS | The boss takes five seconds of sustained aura contact. Collision damage still applies if you touch it. |
| 4.6 | Infect | Empty bar removes a unit and grants XP. The coin balance stays the same throughout the fight. |
| 4.7 | Collision and health | Touching a unit costs health and grants short invulnerability. There is no regeneration during the fight. |
| 4.8 | First-zone disinfection | Return to the entrance with full health. Already infected units stay gone and survivors refill. |
| 4.9 | Clear | Infecting the last unit shows ZONE N CLEARED! and the payout as big text with no box (the arena stays visible), and updates highest cleared zone. The zone stays clear while you decide. |
| 4.10 | Cash out | Stepping onto the gold pad pays the shown amount once and returns you to the hub. |
| 4.11 | Continue | The next gate shows recommended IS and the amount at risk. Clearing the next zone replaces the previous offer. |
| 4.12 | Risk and exit | Getting disinfected after continuing ends the run and forfeits unbanked coins. Exiting or resetting also forfeits unbanked coins. |
| 4.13 | Zone 20 | The final zone has a cash-out pad and its units cycle through patterns. |
| 4.14 | Other players | Two players can see each other in an arena. Each player has their own enemies, cash-out amount and access to the next gate. Your units chase only you; the other player's units never appear on your screen. |

## 5. Molds

| # | Check | Pass when |
| --- | --- | --- |
| 5.1 | Too poor | Buying with too few coins says the price, nothing changes |
| 5.2 | Buy | With coins: price deducted, mold owned and worn, IS multiplied |
| 5.3 | Switch | Equipping an owned mold is free and changes IS |
| 5.4 | Inventory screen | Lists molds with price and multiplier, owned/worn state correct |

## 6. Eggs, spores, fusing

| # | Check | Pass when |
| --- | --- | --- |
| 6.1 | Hatch 1x | At an egg with coins: price deducted, one spore of that egg's rarities. The screen dims, the egg drops in, shakes three times (harder each time, glowing more for better rarities), cracks with a flash, then the spore spins with its rarity and name for about 2 s. The result line in the egg screen fills in afterwards. |
| 6.1a | Skip | Tapping during the shake jumps to the reveal. Tapping during the reveal closes it, but not in its first half second. |
| 6.1b | Legendary+ | Legendary, Mythic and Secret get bigger rays, "RARITY!" and a 3 s hold, even during auto-hatch. (`DevCommand` coins + Egg 3 is the quickest way to see one.) |
| 6.1c | Multi and repeat | 3x: three eggs side by side crack one after another and all three spores show together. Pressing Hatch again or auto-hatch: hatches queue and play the short version; nothing piles up. |
| 6.2 | Too far | Hatching away from the egg does nothing |
| 6.3 | 3x without pass | Refused / offers the pass |
| 6.4 | Equip | Up to 3 spores (4 with VIP, 6 when filled); IS rises by their power |
| 6.5 | Slot limit | Equipping past the slot count is refused |
| 6.6 | Fuse | At the Fuse Station, 5 unequipped identical = 1 Gold; 5 Gold = 1 Rainbow |
| 6.7 | Fuse equipped | Equipped copies are not consumed |
| 6.8 | Trailing spores | Equipped spores follow behind the character, hopping while you run and floating when you stop. Running stretches them into a trail. A sharp turn swings them round behind you (they never pass through you). |
| 6.9 | Spores: 6, respawn, teleport | With 6 equipped they form two rows. After a reset or entering a zone they appear behind you at once (no flying across the map). Equipping one more does not reset the others. A second player sees your spores trailing too. |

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

### 2026-11-30, BUILD m3 section 1 (hub and training), Studio solo, placeholders only

Run in a fresh `rojo build` place, so Selim's imported art was not present (placeholders).

- 1.1-1.3 pass: both stamps, no errors.
- 2.1-2.5 pass: spawn view shows training left, gate ahead, hatch garden right. Ladder reads left to right from spawn; a character walked from spawn to the top step in 1.9 s (feet at 6.4 studs) and the top molds' prompts were in reach. NEXT marker on Blue (350) for a new player.
- 2.4: eggs at x 40, z -10 / 0 / 10 inside the garden footprint; hatched Egg 1 from 9 studs away (Crumb, coins deducted).
- 3.1-3.4 pass: +4/s on the Petri Dish, ring and pops seen, Wet Sponge shows "Requires 2 rebirths".
- 4.1 pass: the moved gate offers Zone 1 and entering starts the fight.
- Not checked: Selim's real hub art under the new lighting (hub_ground's baked paths and the shop facade were made for the old layout), phone view.

### 2026-11-30, BUILD m3 section 2 (UI), Studio solo, placeholders only

- PC (Studio window) and iPhone 17 Pro in the Device Simulator (750 x 381, landscape). Phone layout switched on by itself.
- 2.6 pass: stat stack readable on both; phone stats, STORE / SPORES and boosts clear of the thumbstick and jump button; level bar bottom-centre.
- Found and fixed: Roblox's chat window covers the top-left on PC and took the STORE click; PC menu buttons moved to the right column, level bar to bottom-centre, chat window 80% size.
- Found and fixed: Egg 1's prompt answered when standing at Egg 2 (14-stud prompts, eggs 10 apart); egg prompts now reach 7 studs. Re-tested: Egg 2 opens Egg 2.
- 4.9 pass: ZONE 1 CLEARED! / +170 COINS READY TO BANK shown as text, arena visible; banking shows +170 COINS / BANKED.
- Store, Spores, Hatch, gate and fight HUD checked in the new style; tabs and boosts raised to 44 px.
