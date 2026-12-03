# Zone screens (Mold Evolution)

Approved 2026-12-02. #ui #roblox

**Disinfected**

![[UI library - Zone screens Disinfected.png]]

Current game | remake | reference: ![[UI library - Zone screens Disinfected side by side.png]]

**Zone Cleared**

![[UI library - Zone screens Zone Cleared.png]]

Current game | remake | reference: ![[UI library - Zone screens Zone Cleared side by side.png]]

**Portal popup**

![[UI library - Zone screens Portal popup.png]]

Current game | remake | reference: ![[UI library - Zone screens Portal popup side by side.png]]

**Teleport (design only)**

![[UI library - Zone screens Teleport.png]]

Current game | remake | reference: ![[UI library - Zone screens Teleport side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_disinfected`, `ui_zone_cleared`, `ui_portal_recommended`, `ui_teleport`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Disinfected (1.9 s):** red radial wash, yellow-black hazard rails, a Red DISINFECTED! banner that drops in at -12°, settles at -3° and shakes, plus a Dark detail chip (coins lost, or how many units stay infected).
2. **Zone Cleared: removed from the game on 2026-12-03 (Selim asked).** A clear now only relabels the cash-out sign and the objective panel. Design kept for reference: green wash, spinning rays, a Rainbow ZONE CLEARED! banner with gleam, a red "100% MOLDY" stamp, the zone line, and a Gold payout plate that counts up and bursts. Below it, a zone strip (cleared lime, current gold, next purple wiggling) and the hint line.
3. **Portal popup:** a 340×200 panel at the top right near an open gate. Purple header (ZONE n - NAME), RECOMMENDED strength, a you-vs-recommended bar (Lime / Gold / Red), the mold tier line, and "TRAINING IS A TIP, NOT A LOCK".
4. **Teleport:** design only. It needs a server mechanic and a price, so Lord decides.

**Effects:** drop and shake, rays, gleam, count-up, burst, wiggle, pop.

**Roblox build:** `FightUi.disinfected` (the Zone Cleared screen is no longer built); the popup is in `ExpeditionController`. It reads `Aura.recommendedStrength` and `Aura.recommendedTier` and never blocks a gate.

**Files:** `src/client/FightUi.luau`, `src/client/Controllers/ExpeditionController.luau`, `src/client/Controllers/FightController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
