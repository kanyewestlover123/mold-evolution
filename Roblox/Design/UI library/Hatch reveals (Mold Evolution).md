# Hatch reveals (Mold Evolution)

Approved 2026-12-02. #ui #roblox

**Legendary**

![[UI library - Hatch reveals Legendary.png]]

Current game | remake | reference: ![[UI library - Hatch reveals Legendary side by side.png]]

**Mythic**

![[UI library - Hatch reveals Mythic.png]]

Current game | remake | reference: ![[UI library - Hatch reveals Mythic side by side.png]]

**Secret**

![[UI library - Hatch reveals Secret.png]]

Current game | remake | reference: ![[UI library - Hatch reveals Secret side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_reveal_legendary`, `ui_reveal_secret`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Banner:** a rarity-variant plate tilted -3° (Rainbow for Secret), sized to the word, popping in.
2. **Rays:** a 520 px fan of 9 rays tinted by rarity, spinning behind the banner.
3. **Letters:** the rarity word letter by letter (59 px). Secret letters run through the 7 rainbow colours. Each letter pops, then hops 14 px in a wave every 1.4 s.
4. **Plaque:** the spore name on its rarity plate, with rarity and power.
5. **Hint:** TAP TO SKIP, then TAP TO CONTINUE blinking.

**Effects:** stud flood, crack rays and shards (existing), spin rays, pop, letter hop, blink.

**Roblox build:** `HatchAnimation.play` uses the shared `StudMotion.rays`, `Ui.plate` and `StudMotion.blink`. A reveal only shows a result the server already rolled.

**Files:** `src/client/HatchAnimation.luau`, `src/client/StudMotion.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
