---

tags: [roblox, throw-seeds, milestone]

---

# Pre-S6 corrections



Implemented and integrated 2026-11-15; awaiting Selim’s playtest. [[Pre-S6 training view and shop cleanup]] has changes, checks and the test list. Training has a held camera view with jump/STOP exit; garden boxes removed; Seed Shop reduced to models, names and buy/equip buttons; hub seed displays removed. S6 has not started.


## Horizontal shop follow-up

Selim requested side scrolling. Seed cards now form one horizontal swipe row in a compact panel; no vertical seed list. Config.SeedShopArt.CardWidth and PanelMaxHeight control sizing. Codex `ef3bd75`; integrated through Git. UI tests verify horizontal layout/canvas/scroll direction and phone dimensions; offline layout inspected. Saved place still has 32 matching sources and 16,969 preserved parts. Final SHA256: `2F51176DB926BD209B0699DF15C7722AD8167A4D1DCD0DDF7A5B3A7BE5AD8810`. Earlier hash above is superseded. Backups: Codex game build/pre-s6-before-horizontal. Test swiping left/right and buying/equipping from the plot shop.

Selim confirmed these corrections passed on 2026-11-15. Requested visual follow-up [[Seed shop TFFA height and palette]] is integrated and awaits its own appearance check.
