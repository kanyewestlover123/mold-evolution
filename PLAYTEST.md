# Playtest checklist: +1 Mold Evolution

Run this before calling a build playable. Every line is a pass/fail check.

## Setup

1. `rojo serve` running, Studio connected to it (Rojo plugin shows `MoldEvolution`).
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
| 1.1 | Server build stamp | Output shows `[Mold Evolution] Server started - BUILD m1` |
| 1.2 | Client build stamp | Output shows `[Mold Evolution] Client started - BUILD m1` |
| 1.3 | No errors | No red errors and no `[Boot] ... failed` warnings in Output |
| 1.4 | Placeholders | `ReplicatedStorage/Assets/<type>/<id>` exists for every model-type manifest ID |
| 1.5 | World | `Workspace/World` has `Hub` and `Zone01`..`Zone20` |

## 2. Hub

| # | Check | Pass when |
| --- | --- | --- |
| 2.1 | Spawn | You spawn in the hub, on the ground, not falling |
| 2.2 | Mold shop | 20 mold stands in order, each sign shows name, multiplier, price (Bread = FREE) |
| 2.3 | Training | 10 training objects + VIP altar, each sign shows per-rep and rebirths needed |
| 2.4 | Eggs and stations | 3 eggs with prices, Fuse, Rebirth and VIP stations |
| 2.5 | Portals | 20 portals, each shows Recommended IS |
| 2.6 | HUD | Coins, IS, level/XP bar, rebirths, buttons visible and readable |
| 2.7 | Wearing | The Bread mold placeholder sits on your character |

## 3. Training

| # | Check | Pass when |
| --- | --- | --- |
| 3.1 | Tier 1 rep | Using the Petri Dish prompt raises Trained by 1 x boost |
| 3.2 | Rate limit | Spamming reps gains at most 4 per second |
| 3.3 | Locked tier | Wet Sponge at 0 rebirths says "needs 2 rebirths", no gain |
| 3.4 | VIP altar | Non-VIP gets "for VIP owners", no gain |
| 3.5 | IS shown | HUD IS = Trained x mold x (1+spores) x (1+0.01 Level) x (1+0.02 Rebirths) x VIP |

## 4. Zones and fights

| # | Check | Pass when |
| --- | --- | --- |
| 4.1 | Enter zone 1 | Touching portal 1 shows your IS and the recommendation. Enter Zone takes you to the entrance with 7 units (4 small, 2 medium, 1 boss) |
| 4.2 | Locked zone | Touching portal 3 with 0 cleared says "Clear Fridge first.", no teleport |
| 4.3 | Units move | Units follow the zone pattern smoothly; nobody else sees them |
| 4.4 | Safe entrance | Standing at the entrance takes no hits |
| 4.5 | Aura drain | A unit inside the aura loses health at IS per second; its bar drops |
| 4.6 | Infect | Empty bar: unit disappears, coins and XP go up |
| 4.7 | Collision | Touching a unit costs its share of your bar, then ~1s with no hits |
| 4.8 | No regen | Your bar never refills during the attempt |
| 4.9 | Disinfected | Empty bar: "Disinfected!", back at the entrance with a full bar; infected units stay gone, damaged ones are full again |
| 4.10 | Clear | Infecting the boss: "Zone 1 cleared!", zonesCleared = 1, bar full |
| 4.11 | Next portal | The in-arena portal offers Zone 2. Enter Zone takes you there |
| 4.12 | Leave | The Leave button and the Back to hub pad return you to the hub; units vanish |
| 4.13 | Death/reset | Resetting the character ends the fight; units vanish |
| 4.14 | Zone 20 | With `clear 19`, Zone 20 offers entry and its units cycle through patterns |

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
| 7.3 | Tier unlock | After 2 rebirths the Wet Sponge trains (x2) |
| 7.4 | XP curve | XP needed for Level 100 rises 5% per rebirth |

## 8. Store (Studio grants free while product IDs are 0)

| # | Check | Pass when |
| --- | --- | --- |
| 8.1 | VIP | IS x1.25, slots 4, mold prices -10%, VIP altar trains x350 |
| 8.2 | Training boost | Each buy: 2x, 3x ... 6x, then "already at 6x" |
| 8.3 | Coin boost | Same steps; unit coin rewards scale with it |
| 8.4 | Slot fill | Slots go to 6, then "All 6 slots are already open." |
| 8.5 | 3x hatch / auto-hatch | Buttons work after the pass; auto-hatch stops with a message when broke |

## 9. Persistence (needs API access on, or a published place)

| # | Check | Pass when |
| --- | --- | --- |
| 9.1 | Save on leave | Stop, Play again: coins, molds, spores, zones, purchases are back |
| 9.2 | Offline mode | With API access off, a single warning and play continues |

## Results log

Record each run: date, build stamp, who ran it, failures with the check number.

### 2026-11-28, BUILD m1, Claude via Studio MCP (solo, data offline)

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
