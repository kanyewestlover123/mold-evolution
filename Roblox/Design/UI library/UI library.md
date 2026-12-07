# UI library

Finished, approved UI pieces. Each one has its own note with a screenshot, a side-by-side with its reference and a recipe. The full step-by-step and every value are in the linked tutorial notes. #ui #roblox

Every price, odd and number shown is a placeholder. Numbers belong in config, never in the UI.

Add a new piece like this: put its note and its screenshots (named `UI library - <piece>.png`) in this folder, and add a row below.

| Piece | Note | From | Approved |
| --- | --- | --- | --- |
| ![[UI library - Stud Shop Button.png\|200]] | [[Stud Shop Button]] | [[Stud Shop Button tutorial]] | 2026-12-02 |
| ![[UI library - Exclusive Shop (Mold Evolution).png\|200]] | [[Exclusive Shop (Mold Evolution)]] | [[Animated Shop UI tutorial]] | 2026-12-02 |
| ![[UI library - Stud UI kit.png\|200]] | [[Stud UI kit (Mold Evolution)]] | [[Stud Shop Button tutorial]] | 2026-12-02 |
| ![[UI library - HUD counters.png\|200]] | [[HUD counters (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Fight HUD.png\|200]] | [[Fight HUD (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Numbers and toasts.png\|200]] | [[Numbers and toasts (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Egg hatch.png\|200]] | [[Egg hatch (Mold Evolution)]] | [[Exclusive Shop (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Hatch reveals Legendary.png\|200]] | [[Hatch reveals (Mold Evolution)]] | [[Exclusive Shop (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Spores and molds menu Spores tab.png\|200]] | [[Spores and molds menu (Mold Evolution)]] | [[Exclusive Shop (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Fuse.png\|200]] | [[Fuse (Mold Evolution)]] | [[Exclusive Shop (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Rebirth.png\|200]] | [[Rebirth (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Robux store.png\|200]] | [[Robux store (Mold Evolution)]] | [[Exclusive Shop (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Zone screens Disinfected.png\|200]] | [[Zone screens (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - World signs.png\|200]] | [[World signs (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | 2026-12-02 |
| ![[UI library - Icons.png\|200]] | [[Icons (Mold Evolution)]] | Shop UI tutorial references | waiting for review |
| ![[UI library - Playtime gift boxes.png\|200]] | [[Playtime gifts (Mold Evolution)]] | [[Stud UI kit (Mold Evolution)]] | waiting for review |

Colours for every piece: [[Mold Evolution color theory]].

Related: [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]], [[Mold Evolution color theory]]

## Full UI remake: inventory (2026-12-02)

Every piece of UI in +1 Mold Evolution, found in `src/client/`, `src/server/Services/WorldService.luau`, `design/Mold Evolution UI.html`, `assets/ui/` and the `ui_*` rows of `design/asset_manifest.csv`. Each group has its own remake note in this folder (all approved 2026-12-02, linked in the table above). Live preview: [[Mold Evolution UI remake preview.html]]. "Mockup" means the screen is in `design/Mold Evolution UI.html` but not built in code yet.

| # | Group (remake note) | Pieces | Where it lives now | Manifest ID |
| --- | --- | --- | --- | --- |
| 1 | **Stud UI kit** | stud plate button (lime, magenta, red, blue, gold, rainbow), disabled state, X close button, tab buttons, screen shell (dark frame, rainbow header, title), info chips, wells, progress bar, screen shade | `Theme.luau` (`block`, `well`, `stripes`, `studs`, `type`), `Ui.luau` (`screen`, `heading`, `button`, `bar`, `panel`, `pop`, `icon`), `HudView.luau` | all `ui_*` shells |
| 2 | **HUD counters** | Strength (IS) with training multiplier, coins, level + XP bar, VIP badge, Training and Coin boost buttons with Robux price, side action dock (Store, Spores, Rebirth with red "!" ready badge, Teleport), training status line ("Requires 2 rebirths"), "Studio data is not saved" warning | `HudController.luau`, `HudView.luau` | `ui_is_display`, `ui_coins`, `ui_xp_level`, `ui_vip_badge`, `ui_boosts` |
| 3 | **Fight HUD** | player health bar (green to red, HP text, red hit flash, "-N" damage pop), Leave button, objective box (zone name, enemies left, coins at risk, cash-out prompt), unit health bars over each disinfectant | `FightController.luau` | `ui_health_bar`, `ui_enemy_bar` |
| 4 | **Numbers and toasts** | floating "+N" over the mold every training second, number pulse on strength, count-up numbers, toast notification (server `Notify`), level-up and reward popups | `HudController.luau` (`gain`, toast), `Ui.pop` | — |
| 5 | **Egg hatch** | egg picture, coin price, WHAT'S INSIDE odds cards by rarity, HATCH 1 / HATCH 3 / AUTO (gamepass tags), NEED COINS state, last result line | `HatchController.luau`, `HatchStage.luau` | `ui_egg_hatch` |
| 6 | **Hatch reveals** | hatch stage, stud flood, crack rays, shards, HATCHED! / rarity letters, spore name plaque, odds line, TAP TO SKIP / TAP TO CONTINUE, STOP AUTO; Legendary and Mythic reveal; Secret reveal (rainbow letters) | `HatchAnimation.luau` | `ui_reveal_legendary`, `ui_reveal_secret` |
| 7 | **Spores and molds menu** | spore power badge, equipped slots (+, LOCKED), owned row with count chips, EQUIP BEST, FILL SLOTS, MOLDS / SPORES tabs, mold list rows (WEAR / WEARING, price, multiplier) | `InventoryController.luau` | `ui_inventory` |
| 8 | **Fuse** | FREE badge, Gold lane (5 to 1), Rainbow lane (5 Golds to 1), dashed empty slots, FUSE button | `InventoryController.luau` (fusion screen) | `ui_fuse` |
| 9 | **Rebirth** | REBIRTH #N title, +2% multiplier badge, level progress bar, RESETS / KEEPS cards, REBIRTH! / REQUIRES LEVEL button | `HudController.luau` (`rebirthScreen`) | `ui_rebirth` |
| 10 | **Robux store** | header with store icon, VIP featured card with benefits, product rows (training boost, coin boost, slot fill, 3x hatch, auto-hatch), Robux buy buttons, MAXED / OWNED states, loading line | `StoreController.luau` | `ui_store` |
| 11 | **Zone screens** | Disinfected banner with hazard rails and detail line; Zone Cleared banner (mockup); cash-out pad sign ("CASH OUT / N COINS"); portal Recommended IS popup (mockup); Teleport menu (mockup, no code yet) | `FightUi.luau`, `FightController.luau`, `WorldService.luau` | `ui_disinfected`, `ui_zone_cleared`, `ui_portal_recommended`, `ui_teleport` |
| 12 | **World signs** | training pad signs (tier, name, ×per rep, rebirths needed), VIP altar sign, mold shop tags over each mold (name, ×multiplier, price / OWNED / EQUIPPED), egg stand signs, station signs (Fuse, Rebirth, VIP), area markers (MOLD SHOP, TRAIN HERE, HATCH SPORES), portal gate sign (zone name, suggested strength, tier), cash-out sign | `WorldService.luau` (`sign`, `marker`, `gate`), `InventoryController.luau` (`updateShopTags`), `ExpeditionController.luau` | `ui_shop_mold` |

Not UI, left out: mold aura and growth effects (`MoldEffects.luau`, `MoldEffectsController.luau`) and the 3D hatch shell (`HatchStage.luau` model part). `ui_icons` (app icon and thumbnails) is marketing art, not in-game UI.
