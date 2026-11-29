---
tags: [roblox, throw-seeds, handoff]
---
# S6 grounded training fix

Selim reported floating after the throw change. Integrated 982573f through Git into normal source/place. See [[S6 grounded training correction]] for exact cause, files, checks and limitations. Horizontal-only force hold, no entry lift, no training torso tilt; larger dummy gap and arm throw preserved. No gameplay change.

Focused checks and Rojo build/map bake pass. 33 matching script sources; all 17,041 world parts preserved. SHA256 8F8E0F4F0148D1DEEF486393352752489FE713D33C95FD42122E1F86AB2A5133. Backup Codex game build/s6-grounded-backup. Studio screenshot capture timed out after activation, so live feet-on-ground/throwing physics remain unverified. Reopen usual place fresh and retest training, STOP/jump, repeated entry and upgrade. Await Selim; no S7 or sounds.
