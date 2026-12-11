# CLAUDE.md — +1 Mold Evolution (Roblox)

Name: **+1 Mold Evolution**. A +1-style Roblox simulator. You are a mold that takes over 20 small zones by infecting moving disinfectants, trains to get stronger, buys bigger molds, hatches spores, and rebirths often.

Two people build it:

- **Lord: mechanics.** Code, systems, balance numbers. This is the person you work for.
- **Friend: designs.** All art, UI, models, animations, effects and sounds.

Everything numeric below is a placeholder to tune in `balance/balance.xlsx`. Never treat a number here as final.

## Ground rules

1. **You build mechanics only.** Never make final art. Every visual or audio asset is a **placeholder** under a fixed ID from `design/asset_manifest.csv`. The friend replaces the placeholder under the same ID, so no code changes when art lands.
2. **Numbers live in `balance/balance.xlsx`.** Export its tabs to CSV or Luau tables under `src/shared/Config/` and read them from there. Do not hard-code tunable numbers anywhere else.
3. **The lists are contracts:** 20 zones per world (2 worlds, 40 zones), 20 molds (10 per world), 23 spores, 10 training objects plus 1 VIP object, 3 eggs, 12 playtime gifts. World 1 sells molds 1 to 10. Molds 11 to 20 are World 2's molds (Lord, 4 December 2026), sold in the World 2 hub. `GameConfig.worlds` lists each world's zones, molds, origin and hub art (`Core/Worlds`, `Core/Molds`). Never delete mold files. To change a list, update the design doc first, then `design/asset_manifest.csv`, then the code, and tell Lord.
4. **Server-authoritative.** The client sends intent only. The server validates and owns coins, strength, health, hatch rolls, purchases and zone state. Never trust a client number.
5. **Never touch the friend's art folders** except to add a missing placeholder. Never delete a placeholder until its manifest status is `final`.
6. Use strict Luau, ModuleScripts (no `_G`), Rojo project layout, and Roblox-dev skills if they are installed (architecture, security, datastores, performance, UI, testing).
7. Commit small and often, with clear messages, and push after each change.

## Visual review and handoff

- Local repository and file tools are allowed. Keep Roblox Studio and 3D viewer sessions off Selim’s computer. Review 3D changes throughout the pass in a remote viewer.
- Before pushing a handoff, combine current code and the approved Studio assets into one verified Roblox place. Use the combined place for the teammate playtest and for any separately authorized Roblox publish.

## Placeholder convention

- For every manifest ID, create a placeholder named **exactly the ID**: a colored `Part` or `Model` with a `BillboardGui` text label showing the ID. Colors by category: molds green, spores yellow, units red, hub blue, zones purple.
- Put them in `ReplicatedStorage/Assets/<category>/<ID>`.
- Load every asset through one function, `Assets.get(id)`, that returns the real asset if present and the placeholder otherwise.
- UI placeholders are plain labeled frames. Sounds and effects are no-ops that log the ID.
- When the friend delivers an asset, they replace the placeholder with the same name and set `status` in the manifest. Do not rename IDs.

## Core fight rules (the only skill is weaving)

- Each zone is a small arena with **7 units: 4 small, 2 medium, 1 boss**. Units are moving disinfectants that follow a per-zone attack pattern.
- The player has a fixed-size **aura**. While a unit is inside the aura, the server drains that unit's health bar at **IS × the aura damage multiplier per second** (`GameConfig.fight.auraDamageMultiplier`). An empty bar means the unit is infected.
- **Touching a unit is collision damage** to the player's **health bar**. Damage is a % of the bar, set per unit. Short invulnerability window after each touch.
- Everyone has the **same health bar** and the **same movement speed**. Neither is upgradable.
- **Aura size grows with the mold you wear**: smallest on mold 1, largest on the last active mold (mold 20, D4), evenly spaced (`GameConfig.player.minAuraRadius` to `auraRadius`, `Core/Aura`).
- **Zones resist undersized molds.** Each zone has a recommended mold tier (one step per `GameConfig.fight.zonesPerMoldStep` zones). Below it, aura damage is multiplied by `underTierDamageFactor` (placeholder 0.5) for each missing tier. It is a penalty, never a cap: more strength always clears faster.
- **No regeneration during a zone.** Health refills only when the zone is cleared or the player respawns after being disinfected. Units never heal during an attempt.
- When health empties the player is **disinfected**: the run ends and they return to the hub automatically with a full bar, in every zone (Lord, 4 December 2026). Unbanked coins from the run are lost.
- Infecting every unit clears the zone. Each run starts in Zone 1, or at a later zone through the hub's **Teleport Station**: it costs coins (`GameConfig.teleport`) and a zone opens once the zone before it has been cleared in any run. The far side of each arena has a gold cash-out pad and, except in Zone 20, the next gate.
- Each portal shows **Recommended IS** and the **recommended mold tier** (`Core/Aura`). Training is recommended, never required.
- Boss collision damage is a bigger share of the bar than normal units.
- **Decided:** players in the same zone can **see each other**, but every player has **their own NPC units**. Units, their health bars and their attack patterns are per player (spawned and simulated per player on the server, shown only to that player). Other players are visible but never interact with your units or damage you.

## Strength, XP, rebirth

```
Strength (IS) = Trained
Multiplier    = MoldMultiplier x (1 + SporePower) x (1 + 0.02 x Rebirths) x VIP
Gain per rep  = pad tier x training boost x timed boost x Multiplier
```

- `Trained` grows while standing on an unlocked pad. Each second grants four training reps. Click or tap to add one rep at a time, up to two per second. A rep scales with pad tier, training boost and the multiplier. **Only training raises strength.** Molds, spores, rebirths and VIP never add strength directly; they raise the multiplier, so each rep is worth more. Strength and the multiplier are shown to the player.
- Each confirmed gain plays the **absorb animation**: orbs fly from the training object into the mold, and one green "+N" floats up (`Core/Absorb`, `GameConfig.absorb`). Looks only.
- `MoldMultiplier` is the multiplier of the mold the player wears. Mold multipliers are visible in the shop and inventory.
- `SporePower` is the sum of equipped spores' power, including Gold (x2) and Rainbow (x4) versions.
- `Level` comes from XP earned by infecting units. Level adds **no** strength: it only gates rebirth, so clearing zones never raises IS. The level cap is the current rebirth target: 100 before the first rebirth, then 125, 175, 225 (+50 per rebirth).
- `Rebirths` give +2% multiplier each. `VIP` is x1.25 for VIP owners, otherwise x1.
- **Rebirth** needs the current rebirth target level only (100, then 125, then +50 each time; `Progression.rebirthLevel`). It resets `Trained` and level. It keeps coins, molds, spores, zone unlocks and the rebirth count. XP needed per rebirth rises slowly with rebirth count (see the `Rebirth` tab). Rebirths are meant to be frequent, about 5 to 10 minutes early on.
- Rebirths gate training tiers. They do **not** add pet slots.

## Training objects (placeholders in the `Training` tab)

| Tier | Object | Rebirths needed | Strength per rep |
| --- | --- | --- | --- |
| 1 | Petri Dish | 0 | x1 |
| 2 | Wet Sponge | 2 | x2 |
| 3 | Compost Heap | 8 | x4 |
| 4 | Rotten Log | 20 | x8 |
| 5 | Sewer Grate | 40 | x15 |
| 6 | Toxic Barrel | 70 | x30 |
| 7 | Glowing Spore Pod | 110 | x55 |
| 8 | Crystal Cave Vent | 170 | x100 |
| 9 | Lava Vent | 250 | x180 |
| 10 | Cosmic Spore Reactor | 500 | x300 |
| VIP | VIP Spore Altar | 0 (available from the start to VIP owners) | x350 |

## Coins, molds, eggs, spores

- **Coins** are banked by stepping on the gold cash-out pad after clearing a zone. Playtime gifts are the only other source. Continuing puts the current payout at risk and a deeper clear replaces that offer with the deeper zone payout. Cashing out returns the player to the hub. Coins are spent **only on molds, spore eggs and Teleport Station runs**.
- **Molds:** 20 in the sheet, of which the first 10 are in the game for now. The mold shop shows them in 2 rows of 5, read left to right, with price and multiplier visible. Nothing is locked, so any mold can be bought if affordable. The player wears one at a time and can switch freely among owned molds. Mold 1 (Bread) is free. VIP gives a small discount (placeholder 10%). Exact numbers are in the `Molds` tab.
- **Eggs:** 3, all in the hub, none locked. They hatch **spores** (not molds). Spore rarities: Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret.

| Egg | Rarities | Odds, lowest to highest |
| --- | --- | --- |
| Egg 1 | Common to Legendary | 50 / 28 / 14 / 6 / 2 % |
| Egg 2 | Uncommon to Mythic | 50 / 28 / 14 / 6 / 2 % |
| Egg 3 | Rare to Secret | 50 / 28 / 14 / 7 / 1 % |

- **Spores:** 23, listed in the manifest. The player starts with **3 equip slots**, and the cap is **always 6**. Duplicates stack freely. Rolls happen on the server only.
- **Fusing** is free: 5 identical spores become 1 Gold (x2 power), and 5 Golds become 1 Rainbow (x4 power). Fusing happens only at the hub's Fuse Station; the Spores menu has no fuse button.
- **Hatching:** 1x is free. 3x hatch and auto-hatch are paid gamepasses. Legendary and above get a reveal animation.

## Playtime gifts (Lord, 7 December 2026)

Design note: `Roblox/Design/UI library/Playtime gifts (Mold Evolution).md`. Numbers: the `Rewards` tab.

- 12 free gifts for time played, from 5 minutes to 3.5 hours, each better than the last of its kind. They give timed boosts, coins (a number of cash-outs of the player's best cleared zone), free egg hatches or guaranteed spores. Never strength directly.
- **Timed boosts** (2x or 3x training speed, 2x coins, 2x XP for some minutes) run down only while the player is in the game, and multiply on top of paid boosts and VIP. The same boost again adds minutes; a weaker one waits for the stronger one (`Core/Boosts`).
- The server counts play time and saves it. A new set starts `rewardResetHours` (placeholder 20) after the current one started. Ready gifts that were not opened are added first, so none are lost.
- Gifts open in the hub only. Rules: `Core/Rewards`, `RewardService`. Menu: `RewardsController`.

## Monetization (Robux)

| Product | What it gives | Price |
| --- | --- | --- |
| Fill pet slots to max | Fills missing slots up to 6 | 199 for 1 missing, 299 for 2, 399 for 3 |
| VIP gamepass | x1.25 IS, coins and XP; +1 slot; mold discount; VIP Spore Altar. Sold only in the in-game store: the hub has no VIP stand | 599 |
| Training boost | Stackable, +1x per purchase, up to 6x | 3, 8, 15, 30, 90 |
| Coin boost | Stackable, +1x per purchase, up to 6x | 3, 8, 15, 30, 90 |
| 3x hatch, auto-hatch | One-time gamepasses | To be set |

All Robux prices are **placeholders**. Final prices will be decided late, so keep them in one config table, never inline.

- The slot cap of 6 is always enforced server-side. Never sell a slot the player cannot use. The slot product price depends on how many slots are missing.
- VIP's x1.25 multiplies on top of the training and coin boosts.
- Boosts stack **additively** (confirmed): each purchase adds +1x, so 3 purchases = 4x total.
- Stepped prices need one product per step, so build the boosts as separate products or passes.

## Zones

20 zones in order, each with a disinfectant and an attack pattern. All damage is collision damage.

| # | Zone | Disinfectant | Attack pattern |
| --- | --- | --- | --- |
| 1 | Bread Box | Dish Soap | Soap bars slide in straight lines |
| 2 | Fridge | Vinegar Spray | Spray cones sweep side to side |
| 3 | Bathroom | Bleach | Bottles lob splash arcs |
| 4 | Laundry Room | Hot-Wash Detergent | Steam jets pulse on a rhythm |
| 5 | Basement | Borax Powder | Powder clouds drift toward you |
| 6 | Attic | Hydrogen Peroxide | Bubbles rise and pop into rings |
| 7 | Garage | Pressure Washer | Water beams sweep in lines |
| 8 | Garden | Fungicide Spray | Rotating sprinklers |
| 9 | Backyard Pond | Copper Sulfate | Crystals fall and spread ripples |
| 10 | Street | Ammonia Cleaner | Street sweepers cross in lanes |
| 11 | School Cafeteria | Sanitizer Foam | Foam blobs split into smaller ones |
| 12 | Supermarket | UV Lamps | Rotating light beams |
| 13 | Cheese Factory | Steam Pasteurizer | Conveyor-carried steam bursts |
| 14 | Subway Tunnels | Ozone Machines | Ozone waves pulse down the tunnel |
| 15 | Greenhouse | Chlorine Mist | Mist banks expand and drift |
| 16 | Skyscraper | Cleaning Drones | Drones dive in straight lines |
| 17 | Arctic Lab | Cryo Blasters | Ice shards drop in volleys |
| 18 | Volcano | Flame Jets | Vents erupt on timers |
| 19 | Moon Base | Radiation Sterilizer | Rotating radiation rings |
| 20 | Cosmic Sterilizer HQ | Mega Sterilizer | All earlier patterns combined |

## World 2: Planet Sterilia (approved by Lord, 4 December 2026)

Full theme: `Roblox/Design/Mold Evolution World 2 theme.md`. Build recipe: the vault skill `mold-evolution-world-builder`.

- World 2 copies World 1's structure exactly: same hub layout and coordinates, 20 zones of 7 units, cash-out and exit pads, gates, Fuse, Rebirth and Teleport stations. Only the theme and the list rows change.
- **Molds 11-20** are World 2's molds. Each hub's mold shop sells its own world's 10 (2 rows of 5). Any owned mold can be worn anywhere. Recommended mold tier and the under-tier penalty use global tiers (zones 21-22 recommend mold 11, ..., zones 39-40 recommend mold 20). Aura size runs from mold 1 (smallest) to mold 20 (largest).
- Zones are numbered **21-40** in one list with a `world` column. `zonesCleared` stays the highest zone cleared.
- **Unlock:** clearing Zone 20 opens a World Portal in Zone 20's far wall. Walking in goes to the World 2 hub. The server validates it.
- The Teleport Station gets a world switch. Death and cash-out return the player to the hub of the world they are in. Rebirth keeps the World 2 unlock.
- The World 2 hub (Spore Pod Colony) reuses the same 3 eggs, 23 spores and 11 training tiers on reskinned stands. It sits in the same place at origin offset (4000, 0, 0), with its zones along -Z from there.
- Zone health uses the sheet curve as a placeholder. Lord retunes it (or the World 2 mold ladder) before shipping.

| # | Zone | Disinfectant | Attack pattern |
| --- | --- | --- | --- |
| 21 | Crash Crater | Dust Bunnies | Vacuum critters zip in straight lines |
| 22 | Suds Swamp | Soap Toads | Toads hop and lob suds arcs |
| 23 | Bleach Falls | Bleach Geysers | Geysers pulse on a rhythm |
| 24 | Bubble Reef | Bubble Jellies | Jellies drift toward you |
| 25 | Sponge Jungle | Scrub Sponges | Sponges sweep side to side |
| 26 | Mop Marsh | Mop Golems | Golems wade across in lanes |
| 27 | Citrus Grove | Lemon Polish Drops | Citrus drops fall in volleys |
| 28 | Wax Peaks | Wax Polishers | Polisher discs rotate |
| 29 | Rinse River | Rinse Jets | Jets ride the current |
| 30 | Sanitizer Dunes | Sand Scrubbers | Scrubbers drift with the dunes |
| 31 | Steam Springs | Steam Mops | Steam rings pop out from vents |
| 32 | Filter Forest | Air Purifiers | Purifier fans sweep side to side |
| 33 | Squeegee Glassworks | Squeegee Bots | Squeegees slide in lanes |
| 34 | Chrome Canyon | Chrome Scrubbers | Scrubbers race in straight lines |
| 35 | Ion Storm Plains | Ionizers | Ion pulses ripple outward |
| 36 | Antiseptic Abyss | Antiseptic Eels | Eels lob acid arcs from the dark |
| 37 | Plasma Fields | Plasma Cleaners | Plasma beams rotate |
| 38 | Laser Maze | Laser Scrubbers | Laser bolts fire in volleys |
| 39 | Sterile Citadel | Clean Knights | Knights march in rings |
| 40 | Queen Cleanser's Throne | Queen Cleanser | All earlier patterns combined |

## Data to save per player

Use safe persistence: retry with backoff, session locking, autosave, save on leave and shutdown, and a schema version with migrations.

- `coins`, `trainedIS`, `xp`, `level`, `rebirths`
- `ownedMolds` (set), `equippedMold`
- `spores` (counts by spore ID and variant: normal, gold, rainbow), `equippedSpores` (up to the slot cap)
- `zonesCleared` (highest cleared zone across all runs)
- `rewards` (playtime gifts: seconds played in this set, when it started, gifts opened)
- `boosts` (timed boosts: seconds left by kind and multiplier)
- purchases: VIP, boost steps owned, hatch passes, slot count
- `schemaVersion`

## Still open (ask Lord, do not guess)

- All Robux prices are placeholders, to be decided late.
- Economy pass (11 December 2026): coins have their own curve (`Coins per clear (zone 1)` x `Coin growth per zone`), World 2 health grows by its own Params row, and mold prices, egg prices (one price in both hubs), spore power and the teleport factor (0.5) are set. They are still placeholders: after any change run `lune run sim` (report) and `python scripts/check.py` (gates in `tests/Progression.spec.luau`). Coins are capped at 2^53 - 1 (`Economy.addCoins`).
