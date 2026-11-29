---
tags: [roblox, throw-seeds, handoff]
---
# S6 training motion fix

Selim reported the dummy too close and the character not visibly throwing with the seed. Codex `3fe9359` integrated through Git into the normal game/place. See [[S6 training distance and throw fix]] for exact files, numeric knobs, checks and retest.

Dummy gap 11.2–13.3 studs; new overhead/forward hand trajectory, follow-through, solved-palm seed attachment and custom-name rig lookup. Server training behavior untouched. Seven paths verified against prior integration before Git patch; backup Codex game build/s6-motion-fix-backup.

Focused motion/rig/UI/training/carry checks and general compilation/math pass; Rojo build/map bake pass. 33 saved sources match; 16,892 unrelated map parts retained. Place SHA256 CF9C44DFD5170EBA5FA86A9EC8CEC06A2911648B45A39A7F70C3FAB04203A978. Native animation/camera still await Selim's Studio retest. No gameplay interface blocker identified. No assistant contact, publication, push, main merge, S7 or sounds.
