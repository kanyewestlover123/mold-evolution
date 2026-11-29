---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S4 garden: visual handoff (Claude → Codex)

**Status:** S4 gameplay is done and checked. The visual part is waiting for Selim to tell Codex to start; this file showing up is not a go-ahead.
Brief: `Design/THROW_SEEDS_BUILD_BRIEF.md`, the Garden section and the S4 milestone.

## Where the work is
- Workspace `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s4`, commit `107f886`. It branches from `integration/s3-review` at `2392980`, so S3 and every S3 fix are included.
- It has **not** been merged into the vault or `SiegeEngine.rbxl` yet. The normal place doesn't change until the visual stage is combined.
- Changed files (all under `Projects/Siege Engine/`):
  - `src/ReplicatedStorage/Config.lua`: `Pen.StartSlots` 10 → 6, plus a new `Config.Garden` block
  - `src/ReplicatedStorage/GameMath.lua`: garden box helpers
  - `src/ServerScriptService/CritterServer.lua`: planter boxes, plus "garden" wording in notices and prompts
  - `src/ServerScriptService/PlayerData.lua`: a type comment only
  - `tools/check.luau`: the old 10-slot expectation is now 6
  - `tools/s4_garden_test.luau`: new

## What changed in gameplay
- Each plant in the garden stands in its own **planter box**, numbered 1 to the player's slot count. Box 1–6 is the front row on the gate side; boxes 7–12 are the next row back, and so on, up to 6 × 5 = 30 boxes.
- **Planting** (`PlaceHeld`) still requires standing in your own garden. The plant goes into the free box nearest the tap; with no tap in the garden, the box nearest the player.
- **My Plants:** Pick Up and Sell free the box. Place takes the lowest free box. Equip Best keeps a plant in its current box when it stays in the garden; new plants go into the lowest free boxes, best plant first.
- **New gardens** start with 6 boxes. Older saves keep the slots they had (for example 10). Plants saved before S4 get boxes when they load; if there are more plants than boxes, the extras are picked up. Nothing is lost.
- **Income, offline earnings** (4-hour cap, `Offline` message), **selling** and **Expand** (+2 boxes, same prices) all work as before.

## Integration contract (for Codex)
- Per plant, `Player.Critters/<id>` (a Configuration) now has:
  - `Slot` (number, or nil): the box number while `State == "Pen"`, otherwise nil.
  - `PlaceAt` (Vector3, or nil): the world position of the middle of that box's floor (the PenArea floor), set only while it's in the garden. It is filled in once the owner's plot is claimed.
  - `Species`, `Mutation`, `Income`, `State`: unchanged.
- **Box layout, shared with the server.** Draw the boxes from this so they line up with the plants:
  ```lua
  local x, z = GameMath.gardenSlotOffset(Config, slot) -- studs from PenArea's centre; -z = gate side
  local floor = penArea.CFrame:PointToWorldSpace(Vector3.new(x, -penArea.Size.Y/2, z))
  ```
  - `GameMath.gardenSlots(Config, player:GetAttribute("PenSlots"))` = how many boxes the player owns.
  - `GameMath.gardenCapacity(Config)` = 30 (boxes in the full layout).
  - Spacing and aisle are in `Config.Garden`: `ColumnSpacing` 4.5, `RowSpacing` 5.5, `AisleWidth` 3, `FrontGap` 5. Keep a box footprint of about ≤ 4 × 4 studs so neighbouring boxes don't touch. If boxes need more room, change these numbers rather than the formula.
- **Player attributes** (unchanged): `PenSlots`, `PenCount`, `PenExpands`, `Income`, `Carrying`, `Money`.
- **Remote** `Remotes.Game`:
  - The `Placed` payload now also carries `slot` (number), and `at` is that box's floor position.
  - `Offline` {amount, seconds, capped} is unchanged.
  - Notices now say "garden" and "planter boxes".
- **Names the server looks up. Keep these names or tell me:** `Plot<n>/Pen/PenArea` (a BasePart, the garden floor area), `Pen/ExpandSign/Board` (gets the Expand prompt), `Pen/ExpandSign` → TextLabels named `Price`, `PenFullSign` (BillboardGui), `Pen/OwnerSign`.
- **Prompt text from the server:** ActionText "Expand Garden", ObjectText "+2 planter boxes" / "Garden maxed", sell stall "Sell Plants".

## Visual work still missing (Codex)
1. **Planter boxes on each plot** at the box positions above. Show all 30, or only owned boxes plus locked ones (dimmed, with a price ring) — your call. Players can't see each other's slot counts except through the `PenSlots` attribute on each Player.
2. **Plants stand still in their box** (at `PlaceAt` / `Slot`) and **bob gently**. Right now `PenClient.client.lua` still makes them wander from `PlaceAt` using `Config.Pen.WalkSpeed`. A plant should stay planted.
3. **$/s label over each plant.** `IncomeTag` already exists in PenClient. Check that it reads well over a box.
4. **Rare plants should look obviously rare** to visitors (glow, particles, bigger). Rarity comes from `GameMath.critter(Config, Species).Rarity`.
5. **Rename pen to garden in UI and on the map:** "My Critters" → "My Plants", the "Animals" button, the "EXPAND PEN" sign title, the "Pen full!" sign, "Saved safely in My Critters", and the welcome-back card wording "You earned $X while away!" (the brief's text).
6. Optional: a short "plant goes into the box" landing effect on `Placed` (it has `slot` and `at`).

## Gameplay that must stay as it is
- The server decides boxes, money, income and offline pay. The client only draws them. Don't move plants between boxes on the client.
- Taps still go to the server as `PlaceHeld` with the tapped world point. A tap anywhere in the garden is fine; the server picks the box.

## Checks run (all pass)
- `lune run tools/s4_garden_test.luau`, 44 checks: box layout (unique, inside the fence, front row first, middle aisle), planting by tap or by where you stand, a full garden refusing the 7th plant, Pick Up / Place / Sell / Equip Best with no box used twice and kept boxes not moving, buying boxes, loading old saves (10 slots, missing, doubled and invalid boxes), the offline cap and the under-a-minute case.
- `check.luau` (144 ok), `hand_delivery_test`, `s2_test`, `s3_rolls_test`, `s3_models_test`, `throwanim_test`, `launch_cleanup_test`: all pass.
- Rojo build of the branch: passes.
- **Not checked:** Studio or phone playtest. Rewriting `PlaceAt` when a plot is claimed after the data loads runs on Roblox's attribute signal, which Lune doesn't have, so that path was only checked by reading the code.

## Suggested Current state update (Codex keeps that file)
"S4 gameplay done on claude/s4 107f886 (planter boxes, 6-box start). Waiting for Selim to start the Codex visual stage; then combine and playtest."
