---
tags: [roblox, throw-seeds, milestone]
---
# Phone HUD fix (2026-11-18)

Selim: "game works fine on phones, but ui is fucked". His phone screenshot showed the menu tiles sitting on the money and zone lines, the right-hand buttons running into the jump button, and TOUR hidden behind Plants.

![[Selim phone before.png]]

## What was wrong (seen live in Studio's phone view, 750 x 381)
![[Studio phone before.jpg]]
- **Most tiles never shrank on phones.** Each tile had two "UIScale" size settings: one for the press bounce, one for the phone size. Roblox only uses one, and it picked the bounce one, so Seeds, Index and Store stayed full size while the spacing between them assumed they had shrunk. They touched and stacked down the screen.
- **The money / zone lines sat halfway up the screen** (136 px above the bottom), right under the Index tile.
- **SOUND and SHAKE were stacked under Store**, so the right column ran into the jump button.
- **"+$/s" was drawn on top of "Zone 1/20"** in the phone layout (this one was older).
- **TOUR** (Studio only) sat behind Plants.

## What changed (phones only; PC and tablet look the same as before)
![[Studio phone after no TOUR.jpg]]
- Tiles really shrink now. Phone size and press bounce share one size setting (`UiKit.fitScale`), so presses still bounce.
- One shared rule decides tile size and position (`UiKit.navLayout`). The two tiles on each side end above the money lines. On short phones they shrink further, never under 44 px (the smallest easy thumb tap).
- Money, Throw Power and zone lines sit just above the thumbstick (`Config.HotbarArt.ShortHudBottom` 136 → 100).
- "+$/s" now sits on the zone line, right of "Zone N/20".
- SOUND and SHAKE sit side by side under Store, at full 44 px height. The right column now ends 25 px above the jump button.
- The "Equipped: …" line is never wider than the gap between the money lines and the right side.
- **TOUR is gone on phones** (Selim, after the first pass: "remove tour button and tour function from phones, makes it cleaner"). On a phone-sized screen there is no TOUR button, a tap can't start a tour, and a tour already running stops. On a PC in Studio it is still in its old spot. (TOUR never shows in the real game anyway, only in Studio.)

Every number is in Config: `ProgressArt.NavMinScale`, `PhoneStatsHeight`, `PhoneStatsGap`, `HotbarArt.ShortHudBottom`, `ShortStatusGap`.

## Checks
- **New test** `tools/phone_hud_test.luau`: builds the real HUD scripts at 844×390, 750×381, 667×375 and 640×360 phones, plus 1440×900. It checks there is one size setting per tile, TOUR is hidden and does nothing on phones (still there on PC), nothing overlaps or touches, the thumbstick, jump button and Roblox's top-left buttons stay clear, the leave luck card covers no button, and every button is at least 44 px. It fails on the old code (two size settings on the Seeds tile, then "+$/s" on the zone line).
- All 38 test files, check.luau and rojo build pass. Selene, with Roblox settings, shows no new warnings. Stylua shows nothing on the new lines.
- **Live in Studio's phone view:** TOUR's screen is off. Measured every piece. Left tiles end at 213, money/zone lines are at 231–281, thumbstick from 288. Right column ends at 266, jump button from 291. No errors. The 3D world was white in Studio's captures again, so only the UI was checked by eye.
- Not checked: a real phone, a portrait phone, and very small phones (568 × 320, e.g. the first iPhone SE). There, the tiles stop shrinking at 44 px and may touch the money lines.

## What Selim should test
1. In Studio, press Play with the same phone in the Device view (Test tab → Device) that gave the bad screenshot. Check that nothing overlaps: Seeds, Index, money, Plants, Store, SOUND, SHAKE, the stick and the jump button. TOUR should not be there.
2. Tap each tile once. It should open and bounce, and stay small afterwards.
3. Walk off the throw strip without throwing. The blue "3 LUCKY THROWS!" card should not cover any button.
4. If you can, open the game on your real phone.
5. On PC (Device view off), everything should look exactly as before, TOUR included.

## Playtest
- **Passed (Selim, 2026-11-18):** "Looks good".

## Where
- Source: canonical vault `Projects/Siege Engine/src` (the copy with all purchase IDs). Changed: `Config.lua`, `UiKit.lua`, `Hud.client.lua`, `SoundSettings.client.lua`, `ValleyTour.client.lua` (TOUR off on phones); new `tools/phone_hud_test.luau`. **Uncommitted.**
- Before copies: `Projects/Siege Engine/build/phone-hud-before/`.
- Studio: all five changed scripts are copied into the open place (Launch A Seed) and match the files byte for byte. **The place is not saved yet:** press Ctrl+S (or File → Save to Roblox).
- Skills: roblox-ui was loaded and followed (thumbstick, jump and top-bar zones kept clear, 44 px taps, nothing touching). roblox-code's four checks were run (rojo build, Lune tests, selene, stylua), but that skill wasn't loaded this time.

See [[Throw Seeds for Plants]], [[S23 Every menu and the HUD]], [[Phone HUD layout]].
