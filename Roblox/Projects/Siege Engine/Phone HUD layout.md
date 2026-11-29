---
tags: [roblox, throw-seeds]
---
# Phone HUD layout (code)

How the HUD fits a landscape phone. "Short screen" means under `Config.PopupArt.ShortHeight` (500 px) tall. Built in [[Phone HUD fix 2026-11-18]].

## The one rule: `UiKit.navLayout(screenHeight)`
Returns `(short, scale, top)`.
- On a tall screen: `false, 1, Config.ProgressArt.NavTop` (PC layout, unchanged).
- On a short screen the first tile starts at `NavShortTop` (78 px, under Roblox's own buttons). The tile scale is `NavShortScale` (0.82), or smaller if the two tiles in a column would reach the money lines. The money lines sit `HotbarArt.ShortHudBottom` (100 px) above the bottom, and are `PhoneStatsHeight` (50 px) tall, with a `PhoneStatsGap` (12 px) gap above them. The scale never goes under `NavMinScale` (0.62, so a tile is at least 44 px).

Used by the four menu tiles (`UiKit.navigation`), SOUND/SHAKE (`SoundSettings.client.lua`) and TOUR (`ValleyTour.client.lua`).

## One size setting per button: `UiKit.fitScale(button, scale)`
Roblox only honours **one** UIScale per object. Buttons already have a `PressScale` UIScale for the press bounce, so a second "phone size" UIScale was ignored at random. That is why most tiles stayed full size on phones. `fitScale` stores the phone size in the `FitScale` attribute and puts it on the press UIScale. `pressMotion` multiplies every bounce value by it. Buttons without a press bounce (the Plants tile) get one UIScale named `FitScale`.

## Where things go on a short screen
- **Left edge:** Seeds, then Index. Below them, just above the thumbstick: Zone N/20 with "+$/s" on the same line, then money and Throw Power (`Hud.client.lua`, `layoutStats`).
- **Right edge:** Plants, then Store. Under Store, SOUND and SHAKE sit side by side at full 44 px height.
- **Centre bottom:** the "Equipped: …" line. It is never wider than the space between the money lines and the right side (`HotbarArt.ShortStatusGap`).
- **TOUR** (Studio-only test button): switched off on short screens, and its tap does nothing there (Selim's request). On a PC it stays at the top right.

## Test
`lune run tools/phone_hud_test.luau` checks five sizes: 844×390, 750×381, 667×375, 640×360 and 1440×900. It checks:
- one UIScale per button
- no two pieces overlap or come within 6 px
- the thumbstick, jump button and Roblox's top-left buttons stay clear
- the "3 LUCKY THROWS!" card covers no button
- every button is at least 44 px
- TOUR is off on phones and still there on PC

#roblox #throw-seeds
