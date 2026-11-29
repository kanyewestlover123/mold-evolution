---
tags: [roblox, throw-seeds, handoff]
---
# S10 last-second PERFECT request for Claude

Status: requested future S10 behavior, awaiting Selim's manual relay. No assistant contacted and no game source changed.

Selim requests keeping the TFFA-style throw meter and making PERFECT mean the throw was released at the last second when the displayed power reaches +20. See [[S10 visual quality direction]].

Gameplay request: inspect the existing meter timing and server validation; make PERFECT correspond to the final/top +20 timing rather than an earlier green hit. Keep the server authoritative and expose required timing/threshold values in the existing Config module. Preserve other throw progression, rewards and controls. If the existing scale or timing cannot express this, document the exact conflict for Selim rather than quietly changing progression.

Visual handoff needed: changed file paths/commit, final timing window and +power mapping, exact result fields/events Codex should use to align marker/+20/PERFECT feedback, and checks run. Codex will preserve the TFFA bar appearance and align feedback/release presentation with the accepted result.

Acceptance: an early green hit is not PERFECT; the final +20 timing is PERFECT; displayed timing/value and accepted results agree on desktop and phone. Test boundaries and existing throw flow. This note does not dispatch Claude or authorize an automatic next stage.
