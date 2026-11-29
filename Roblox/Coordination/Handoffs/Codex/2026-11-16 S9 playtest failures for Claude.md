---
tags: [roblox, throw-seeds, handoff, bug, milestone]
---
# S9 playtest failures: extra plant and equip hotbar

## Selim's report (2026-11-16)
“2x seeds dont give 2x plants, equips dont show up in hotbar, nothing gets equipped. besides that all works.”

Codex asked whether My Plants gains two entries despite one reveal, and whether Equip changes to Unequip or stays Equip. Selim replied “none”. This does not supply a full live state trace; preserve the reported failures rather than treating offline checks as proof of working gameplay. S9 remains open for these two failures; the rest works per Selim. S10 was discussed only, not started.

## Current code and place
- Canonical vault: C:/Users/Selim/Desktop/Roblox; normal game Projects/Siege Engine/SiegeEngine.rbxl.
- Codex branch codex/visuals at 3820dbe; integration/s3-review at b1e012a. Claude gameplay originally 2e6b21c, integrated as 96310ea in Codex and 1163154 in Integration.
- Saved place SHA256 remains 4592A5D0627AD8AACC3474A031E1503C8C306105FD268C04D210BCE274DE3B76, matching the integrated S9 build. No corrective source changes made during this diagnostic pass.

## Exact gameplay issues for Selim to relay to Claude
1. **+1 Seed shows two flying seeds but Selim reports no second plant.** Trace the real Studio throw end-to-end, not a direct test call: MonetizationServer.ExtraSeeds -> LaunchServer.onFire shot.extra -> land -> CritterServer.Release castle.extra -> grow(source="Extra") -> profile.Critters and replicated Critters entry -> Caught. Verify +2 unique plant IDs per throw with the pass, one Held and one Stored, persistence and +2 Grown. Respect intentional auto-sale only at Config.Pen.MaxOwned; show the sale correctly. Do not add a second full growth reveal merely to mask a missing award.
2. **Equip has no visible result, and native hotbar support is absent.** Trace Game Equip with numeric entry ID from the real My Plants button through onAction, pending/cooldown checks, State/Carrying replication, syncCarry and the carried model. Selim now explicitly expects equipped plants in the Roblox hotbar. No source currently creates a Tool or uses Backpack, so the native hotbar cannot show plants under the existing contract. Implement server-owned plant hotbar/Tool behavior consistent with the single Held record, with stable plant ID linkage and validated equip/unequip. Preserve saves, garden slot freeing, hand delivery, swaps, respawn cleanup and throw-while-holding. Provide exact Tool/object/attribute/events contract in a visual handoff so Codex can adapt carry animation and UI without locally inventing ownership.

## What Codex checked and limitations
- Re-ran tools/s9_test.luau: passes. It checks save/state transitions and direct extra-plant Release calls, but does not drive the real LaunchServer throw lifecycle and live character model path end-to-end. The test stubs CritterModels and has no normal character/root for key inventory cases, so it cannot prove visible equipping or Roblox hotbar operation.
- My Plants client sends existing Game Equip/Unequip requests with numeric IDs; the current server handler accepts those names. Visuals read server state, never grant plants locally.
- The source contains no Tool/Backpack/hotbar implementation. The previous handoff specified holding a model, rather than native hotbar semantics; this is a confirmed missing feature, separate from the unconfirmed cause of failed Equip.
- Existing plan stores the extra plant directly in My Plants and shows one main reveal plus a +1 notice. Whether Selim's report is an absent inventory award or also a desired second visible plant must be verified in the real playtest.
- Targeted current Studio log search supplied no matching CritterServer/CritterUi/CarryPresentation error or stack; no runtime cause established. Earlier Studio screenshots timed out, so no live result is claimed.

## Manual next step
Selim can tell Claude: “Fix the S9 playtest failures in Coordination/Handoffs/Codex/2026-11-16 S9 playtest failures for Claude.md. +1 Seed must award two plants, Equip must work and show equipped plants in the hotbar. Keep everything else that passed, then save the visual handoff.”

No other assistant was contacted or launched. Codex did not take over gameplay/server ownership. After Claude's bounded fix and handoff, Selim starts Codex separately for any required hotbar/carry presentation work and integration/playtest. See [[Shared rules]].

## S10 responsibility
S10 can involve both assistants, started manually: Claude for gameplay/server friction and Codex for visual/UI/model/animation/effect/camera polish. Sounds belong at S10 and remain subject to Selim asking for them. No automatic next stage and no S10 work authorized by the responsibility question.
