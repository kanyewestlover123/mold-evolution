---
tags: [roblox, throw-seeds, milestone, monetization]
---
# Purchase hookup 2026-11-18

Selim explicitly authorized Codex to take over purchase wiring because Claude ran out of usage. This resolves the role boundary recorded in [[2026-11-18 Purchase IDs integration handoff]]. No other assistant was contacted or launched.

## Built

All six developer products and four gamepasses now have their supplied IDs in `Config.Monetization`. +1 Seed per Throw uses corrected ID **2092419085**; Extra Garden Slots uses **2094417152**. Existing server purchase handlers and Store/luck-popup keys are preserved. `Config.Testing.StudioFakePurchases = false` makes normal Studio purchase actions open Roblox prompts instead of giving free simulated purchases.

Roblox's live MarketplaceService lookup returned the expected names/prices for all ten, all for sale. No Robux purchase was made. Actual native purchase prompts, completed real purchases and ownership after rejoin remain Selim's playtest.

## Source and integration

- Isolated Codex worktree: `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Codex/PurchaseHookup-20261118`, branch `codex/purchase-ids-20261118`.
- Read-only snapshot of the latest gameplay source: `30f2c1214d92eab805ec1088eea510c0402dc4f7`. All **75** original live Studio script checksums matched that snapshot before editing.
- Purchase/config/test change: `e11d840`; normal-place helper: `ce16481`.
- Only runtime changes against the latest source are ten IDs and the Studio simulation switch. Existing tests now explicitly set up their unconfigured-ID/free-purchase fixtures; an added integration section checks all ten real IDs, prompt routing, canceled passes, receipt dispatch and duplicate receipt behavior.
- Canonical source integrated through a checked Git patch. Previous canonical game source preserved in Git commit `18781752f900110c1bf8f78e556b178a57a7be1e`. Patch and reports: task game's `build/purchase-hookup/`.
- Normal vault `Projects/Siege Engine/src` matches all 75 task-worktree runtime scripts. Normal `SiegeEngine.rbxl` contains all 75 matching scripts and preserves all 746 pre-existing saved BaseParts without changing their checked geometry, colors, materials, anchoring or collision.
- Normal-place SHA256: `a990732690a7439a50768c1530db44c3c8719a26a68e47dc22acf5993796cbe8`. Backup: task game's `build/purchase-hookup/normal-before.rbxl`.
- Open Studio target: Launch A Seed, place **96757573053944**, universe **10777507107**. Updated through ScriptEditorService with a guard against concurrent Config changes. Live Config checksum agrees with task/canonical source. Saved through Studio MCP `save_place`: Roblox draft version **14**. **Not published.**
- Windows screenshot capture timed out and a UI click reported unavailable geometry. Used the built-in Studio save tool instead; no save/publication shortcut was invoked successfully through the UI.
- Claude's worktree and the older top-level Codex worktree were not edited for this purchase hookup. Their old runtime files still have zero purchase IDs: do not connect those older sources to Studio. Continue from the canonical vault or this isolated Codex worktree; manually reconcile the ID-only commit before resuming Claude's source.

## Checks passed

- `lune run tools/s9_test.luau`: existing inventory/monetization checks plus all ten configured prompt routes, cancellation, grants and repeated receipts.
- `lune run tools/luck_offers_test.luau`: 48 popup checks and its UI harness.
- `lune run tools/s9_visual_test.luau`: Store request keys, ownership, odds, countdowns, cleanup and viewports.
- `lune run tools/s9_hotbar_ui_test.luau`.
- `lune run tools/s10_test.luau`.
- Rojo build; saved-place source/geometry verification; canonical runtime source comparison.

## Selim's test

1. In the current Launch A Seed Studio place, press **Play**.
2. Open **Store**, tap each purchase and check the Roblox prompt's name and price. Cancel prompts when only checking them.
3. Check the 500x offer on the throwing strip and the three-throw offer when leaving without throwing.
4. Check completed purchases give the expected effects and saved ownership/unused throws survive rejoining, when ready to test purchase completion.
5. Publish through **File > Publish to Roblox** when satisfied; the saved draft has not changed the public game.

Related: [[Throw Seeds for Plants|Launch a Seed]], [[Store and luck popups 2026-11-18]], [[Current state]].
