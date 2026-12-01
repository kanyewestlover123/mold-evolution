# +1 Mold Evolution

Read [CLAUDE.md](CLAUDE.md) and [TEAM_WORKFLOW.md](TEAM_WORKFLOW.md) first.

## Lord: change a number

1. Edit `balance/balance.xlsx` in Excel and **save** (Excel recalculates).
2. `python scripts/export_balance.py` writes `src/shared/Config/Balance.luau` and `Manifest.luau`.
3. `python scripts/check.py` runs the gates (export fresh, rojo build, tests, selene, stylua).

Tunables not in the sheet yet: `src/shared/Config/GameConfig.luau` (aura, health, layout,
patterns). Robux prices and product IDs: `src/shared/Config/Monetization.luau`.

## Playtest the combined place

Open the [combined handoff place](playtest/MoldEvolution-Combined-Handoff.rbxl) in Roblox Studio and press **Play**. See the [playtest checklist](PLAYTEST.md) for checks and Studio test commands.

## Run it

```
rokit install
rojo build -o MoldEvolution.rbxl     # first time: open this file in Studio
rojo serve                           # then connect the Rojo plugin
```

Output should show `[Mold Evolution] Server started - BUILD combined-handoff`. If it does not, Rojo is not syncing.

## Friend: drop in art

Every asset is loaded by its ID from `design/asset_manifest.csv` through `Assets.get(id)`.
In Studio, put the real asset at `ReplicatedStorage/Assets/<type>/<id>` (named exactly the ID,
replacing the placeholder). UI goes in `Assets/ui`, effects in `Assets/effect`, sounds in
`Assets/audio`. No code changes needed. Then set the manifest row to `review`.

## Layout

```
src/shared/Config   numbers (Balance/Manifest are generated)
src/shared/Core     pure game rules, tested headless in tests/
src/shared/Assets   the only way to get art or sound
src/server/Services server-authoritative systems
src/client          HUD, unit rendering, screens (placeholders)
```
