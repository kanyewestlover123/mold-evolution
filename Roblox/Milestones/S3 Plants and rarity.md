---
tags: [roblox, throw-seeds, milestone]
---
# S3 Plants and rarity

Status: complete. Selim confirmed "s3 passed successfully" on 2026-11-15 after
the retest of the missing growth plants, throw animation and stuck movement fixes.
[[2026-11-15 S3 playtest fixes]] records the fixes. S4 remains unstarted.
[[Throw Seeds for Plants]] · [[S3 plant roster and interfaces]] · [[S3 implementation]]

Claude built server delivery/rolls and the catalog; Codex built models and reveal UI. Reviewed changes were combined through Git and the normal saved place was rebuilt.

49 distinct silhouette/crown combinations, three growth stages, existing mutation compatibility and shared reveal/carry/garden appearance are included. Existing menu portraits remain simple color icons. Geometry resides in Config.PlantArt. Seven plants are prepared for locked Sky Garden; 42 roll across six active zones. Eight rarities and all 25 legacy animals are supported.

The S2 hand correction is included: reward goes into the player's hands after the reveal or skip, with duplicate protection and respawn/rejoin handling. Earlier interrupted work was preserved before focused continuation; no rate-limit failure was retried.

Both focused partner reviews passed. Codex reran general compilation/pacing, S3 rolls, all model stages/mutations, hand delivery, S2 and throw-animation checks: all passed. Rojo build and map bake passed in the normal vault. Geometry peaks at 45 parts per plant. No Studio or phone performance test is claimed.

## What to test

1. Reopen the usual `Projects/Siege Engine/SiegeEngine.rbxl`, then press Play.
2. Throw: three growth stages, readable name/rarity and face, camera return.
3. Reward arrives in your hands. Carry and place it; check the same appearance and readable income label.
4. Tap to skip a reveal; reset during another. Check for stuck cameras or duplicate/missing rewards.
5. Try reachable zones/better seeds on a phone-sized screen. Old saved animals should remain and earn; Sky stays locked.

Earlier result: Selim confirmed “S3 is done” on 2026-11-15. Later voice playtest report: plants do not appear during sprouting, the throw animation looks wrong compared with the reference, and the character is held on the throw strip after receiving the reward while the game continues. S3 is reopened; see [[2026-11-15 S3 playtest fixes]] for the new retest. Stop here; no S4, sounds or publication authorized.

Latest result: S3 retest passed, confirmed by Selim on 2026-11-15. This supersedes the reopened status in the historical report above.

## Queued reveal polish with S4

On 2026-11-15, Selim requested that Codex improve the S3 pet/plant reveal alongside
its S4 visual work: animation, effects, particles, transitions and camera
presentation, informed by [[References/References]]. Begin only when Selim tells
Codex to start from Claude's completed S4 handoff. S3 remains accepted; preserve
its gameplay behavior. No implementation is authorized to start yet.
