# Team Workflow — +1 Mold Evolution

Two people, two lanes.

| | Lord | Friend (designer) |
| --- | --- | --- |
| Owns | Mechanics: code, systems, balance numbers | Designs: models, UI, icons, animations, effects, sounds |
| Works in | `src/`, `balance/` | `assets/`, `design/` (art notes) |
| Tools | Claude Code, Rojo, Obsidian | Roblox Studio / Blender / Figma, Obsidian |

Rule of thumb: **if it can be seen or heard, it's the friend's. If it runs or is a number, it's Lord's.**

## Repo layout

```
CLAUDE.md                  rulebook for both Claudes (read this first)
TEAM_WORKFLOW.md           this file
design/
  game_design_doc.md       source of truth for what the game is
  asset_manifest.csv       every asset: ID, status, owner
assets/                    friend's exported files (models, images, sounds)
balance/
  balance.xlsx             all tunable numbers
src/                       Lord's Luau code (Rojo)
```

The repo is also the Obsidian vault. Push after every change.

## The one idea: fixed IDs

Every asset has an ID in `design/asset_manifest.csv`, like `mold_02_blue` or `unit_03_boss`. The code only ever asks for that ID. Lord's Claude Code puts a placeholder (a labeled colored block) under that ID. The friend makes the real asset and swaps it in under **the same ID**. No code changes needed.

## Friend's loop (per asset)

1. Open `design/asset_manifest.csv`. Pick a row with status `placeholder`.
2. Set `status` to `in_progress` and your name in `owner`. Push.
3. Make the asset. Follow the notes column (size, style, what it needs to do).
4. Put the file in `assets/<category>/` named exactly the ID, and set `real_asset_ref` to its path or Roblox asset ID.
5. Set `status` to `review`. Push. Tell Lord.
6. After Lord checks it in-game, status becomes `final`.

## Lord's loop

1. Change a design list, a formula or a number? Update the design doc and `balance.xlsx` **first**, then code. If the manifest needs new rows, add them and tell the friend.
2. Build mechanics against placeholders only. Never wait for art.
3. When the friend sets `review`, drop the asset in, test it in Studio, then set `final` or leave a note in `notes`.
4. Never edit `assets/`. Never delete a placeholder until its row is `final`.

## Statuses

`placeholder` → `in_progress` → `review` → `final`

## Git habits

- Pull before you start, push when you stop. Small commits, clear messages ("add mold_05_black model").
- Each person stays in their own folders, so merge conflicts are rare. The only shared file is the manifest: edit only your own rows and pull right before editing.
- Binary files (rbxm, png) can't be merged. Tell the other person before touching the same one.
- Use a branch per big feature if you want, but `main` must always open in Studio.

## Changing the design

Anyone can propose. Change the design doc, tell the other person, and then update the manifest and code. Lists (zones, molds, spores, training objects, eggs) are contracts. Adding or removing an item means adding or removing manifest rows.

## Weekly rhythm

- 15-minute call or voice note: what's done, what's blocked, what's next.
- Lord shares a playable build. Friend shares an art update.
- Look at the manifest together: how many rows are `final`? Pick the next batch.

## Suggested art order

1. Hub: mold and egg stands, shop signs
2. Zones 1 to 3: arenas, units and bosses
3. Molds 1 to 5 and the first spores
4. Core UI: health bar, IS display, shop, inventory, hatch screen
5. Training objects
6. Reveal animations for Legendary and above
7. Remaining zones, molds and spores

## Give your Claude this on day one

> Read CLAUDE.md, TEAM_WORKFLOW.md and design/asset_manifest.csv. I am the [mechanics / designer]. Only work in my lane. Never rename asset IDs.
