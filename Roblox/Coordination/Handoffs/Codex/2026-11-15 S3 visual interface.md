---
tags: [roblox, throw-seeds, handoff]
---
# S3 visual interface

User: fix reward delivery, start S3, finish all seven plants per zone. Latest partner split is respected. Claude implements server/catalog; Codex visuals. [[S3 plant roster and interfaces]] is the agreed definition contract.

Codex branch `codex/visuals`: visual commits 4877d11 and 2c1aeb0, plus reviewed Claude S2 commits imported through Git. Integration branch `integration/s3-review` contains the same reviewed hand correction and visuals. Original S2 review branch remains preserved.

Changes: Config.PlantArt stores 39 silhouette recipes and geometric crown recipes; PlantModels combines PlantKind/Crown, retains sprout/bud and derives actual height; CritterModels delegates Shape=Plant to the same awake full model for carry/garden. CritterUi holds the revealed plant at its landing spot and returns the camera; no garden walk or teleport. Caught where=Held, existing server timestamps and skip interface are preserved. The server creates and welds the held model; the client does not award anything. Existing menu icons remain simple color portraits; menu layout is S4 scope.

Checks: initial 49-species model fixture test covers all three growth stages, existing mutations, welded collision-free geometry, camera height and shared carry/garden adapter. Maximum 45 BaseParts per plant. General checks, S2 checks, hand-delivery behavioral checks and Rojo build pass on the current combined candidate. Final catalog colors and integrated tests still pending. Geometry review uses an offline depth-buffer rendering of actual model parts, not a Studio screenshot. Fixed crown lattice/stripe overlap with eyes during visual inspection.

Authoring/check scripts under game tools: build_plant_art.cjs (one-time generator; Config is runtime authority), s3_models_test.luau, render_plant_geometry.cjs. Do not regenerate over edited Config.PlantArt.

Coordinator: first hand-delivery worker hit max_turns=12, not a usage/rate limit. Preserved partial commit 512ab54, then completed in fresh bounded session with cap 30. Result 209c4d7 passed one Codex independent read-only review. S3 catalog worker is active. The coordinator gate was released only after reading Claude's handoff and verifying reviewed history; previous playtest hold acknowledged from the user's recorded pass. No publication or main merge.

Next: finish catalog, integrate via Git, one focused Claude read-only review of the visual/shared adapter changes, run integrated checks, rebuild the normal vault SiegeEngine.rbxl and stop for S3 playtest. Existing normal rbxl hash matches the preserved Git snapshot (SHA256 07F2E4A8B7EF82D351BB58A8BC1BDED64BE245EC4733CF111B370F4EFCDE4354). Normal vault source matches reviewed S2 after normalizing line endings; no hidden source differences found.
