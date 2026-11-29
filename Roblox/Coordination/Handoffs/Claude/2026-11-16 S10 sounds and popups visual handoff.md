---
tags: [roblox, throw-seeds, handoff]
---
# S10 sounds and popups: visual handoff (Claude → Codex)

**Status:** gameplay done and checked. The visual/audio stage waits until Selim tells Codex to start. This file appearing does not authorize it.
Milestone: [[S10 Polish and sounds]]. Brief: "Sounds only now. Fix friction found in playtests."

## Selim's scope (2026-11-16)
- Sounds are explicitly requested for S10 (Selim said "start s10" and chose this split): **Claude set up the triggers and the Config entries. Codex picks the actual audio, fills in the Ids and tunes volume and pitch.**
- Selim's visual quality target for S10 still applies: [[S10 visual quality direction]].
- Friction Selim reported: **"The popups are too much and don't all fit properly together."** That's a client layout problem (see below), so it's Codex's.
- S9 retest hasn't happened yet. S10 was built on top of the integrated S9 (`d5164d6`).

## Where the code is
Claude workspace `Roblox-collaboration/Claude`, branch **`claude/s10`**, commits **`7c8ad66`** (sounds, popups) + **`7317590`** (training while holding) + **`b5a601b`** (last-second PERFECT) (based on integration/s3-review `d5164d6`). Combine it through Git as usual.

| File | What |
|---|---|
| `src/ReplicatedStorage/Config.lua` | new `Config.Sounds` at the end (cues, RarityCue, Ambient, MaxPlaying, MasterVolume) |
| `src/ReplicatedStorage/SoundCues.lua` | new: plays cues on the phone (cooldown, cap, mute, server-timed, cancel groups) and `plan()`, which maps each server message to its cues |
| `src/StarterPlayerScripts/SoundClient.client.lua` | new: listens to the Game and Launch remotes and plays what `plan()` returns; runs the ambient loop |
| `src/ServerScriptService/SoundServer.lua` | new: saved on/off setting |
| `src/ServerScriptService/Main.server.lua` | starts SoundServer |
| `src/ServerScriptService/PlayerData.lua` | `SoundOn: boolean?` in Profile |
| `src/ServerScriptService/CritterServer.lua` | new `"Sold"` message; popup wording fixes |
| `src/ServerScriptService/TrainingServer.lua` | popup wording fix; training while holding a plant (`Config.Training.AllowWhileHolding`) |
| `tools/s10_test.luau` | new, 60+ checks |

## What Codex needs to do
1. **Pick the sounds.** Every cue in `Config.Sounds.Cues` has `Id = 0` (silent). Set each `Id` to a Creator Store audio id that fits bright, cheerful, blocky TFFA style, and tune `Volume`, `Speed` and `Cooldown`. Optional: `Config.Sounds.Ambient.Id` for a quiet background loop. A silent cue never errors, so leaving any at 0 is safe.
2. **Sound on/off button.** Add a big, thumb-friendly toggle (settings or HUD; your call). It sends `Game:FireServer("SetSound", true|false)` and shows the Player attribute `SoundOn`. No local-only state: the server saves it.
3. **Menu sounds.** In screens, `require(ReplicatedStorage.SoundCues).Play("Click")`, or `"Open"` / `"Close"`. Use them where they help, not on every element.
4. **Popups (Selim's friction).** See below.
5. Optional feedback: a small "+$X" when the new `"Sold"` message arrives (sound already plays).
7. **Last-second PERFECT (your request [[2026-11-16 S10 last-second PERFECT request for Claude]], relayed by Selim).** Keep the TFFA bar look; align the marker/number/PERFECT feedback with the contract in "Last-second PERFECT" below.
6. **Training while holding a plant (new, Selim chose it).** The server now trains while you hold a plant (Player attribute `Carrying` ≠ "" and `Training` = true together). The carried plant model / Carry arm pose currently has no rule for training, so make it yield to the training throw motion, the same way it already yields to pad throws, and come back when training stops.

## Popups: why they clash (for the fix)
At least six popup systems run on their own, each with its own position and queue:
- `CritterUi` **Notice** (center, replaces itself after 2.5 s), **Announce** banner (top, own queue), reveal card, Welcome Back card (`queueCard`), "Put away: X"
- `ProgressUi` **ProgressToast** (quest complete / NEW ZONE, own queue)
- `ShopUi` shop toast (`ShopToastActive`), `StoreUi` store toast (`StoreToastActive`), lucky/boost banners
- `TrainingUi` LEVEL UP popup; `WeatherClient` event banner; boost bar under the quest bar

They only partly pause for each other through attributes (`AnnounceActive`, `ShopToastActive`, `StoreToastActive`, `CameraBusy`, `UiBusy`, `Training`), so they still stack and overlap, especially on phones. Gameplay suggestion (presentation is Codex's call): one shared popup queue with fixed screen spots (top banner, one center toast) and priorities, merging repeat messages, so at most one toast and one banner show at a time. **The server needs no change for this.** Every message, payload and timing stays the same.

## Integration contract
**Game remote, phone → server:** `"SetSound"` `boolean`. Anything else is ignored. A player whose save hasn't loaded yet is ignored.
**Player attribute** `SoundOn: boolean`: set when the save loads (old saves = `true`) and after every change.
**Game remote, server → owner (new):** `"Sold"` `{ id: number, species: string, amount: number }`, sent when a plant is sold from My Plants or from your hands.

**SoundCues API (client):**
```lua
local SoundCues = require(ReplicatedStorage.SoundCues)
SoundCues.Play("Click")                        -- now; returns the Sound or nil if skipped
SoundCues.Play("Open", { volume = 0.5, speed = 1.1 })
SoundCues.PlayAt("Sprout", serverTime, "Reveal") -- at a Workspace:GetServerTimeNow() time
SoundCues.Cancel("Reveal")                     -- drop waiting cues in a group
SoundCues.CanPlay("Throw")  --> ok, why ("off","muted","unknown","silent","cooldown","busy")
```
A cue is skipped when `Config.Sounds.Enabled = false`, `SoundOn == false`, `Id = 0`, it's still in its `Cooldown`, or `MaxPlaying` sounds are already playing.

**When each cue plays** (`SoundCues.plan`). Your own actions only, unless marked "everyone":
- Launch: `AimStarted`→AimStart · own `Shot`→Throw at `releaseAt` (+PerfectThrow if perfect), SeedWhoosh at `flyAt` · own `Landed`→SeedLand at `touchAt` (now if skipped), plus NewZone, or NewBest if not a new zone · `Ready`→Ready
- Reveal (`Caught`, source Throw), timed to `stopAt + GameMath.growthTimes`: Sprout, Bud, Wake, then the card cue from `Config.Sounds.RarityCue[rarity]`, then at most **one** sting 0.35 s later: Lucky (luck label) > NewPlant > Mutation. A new reveal cancels the old reveal's waiting cues.
- `Caught` source Extra → ExtraPlant (card time + 0.6 s); source Pack → PackOpen
- `Announce` (everyone) → Announce, **except your own** (it would spoil your reveal)
- `Boosted` with boost > 1 → BubblePop
- Delivered→Delivered, Placed→Planted, Sold→Sold, Offline→WelcomeBack, BallBought→SeedBought, SeedEquipped→SeedEquipped, SeedTooExpensive→NotEnoughMoney, StationUpgraded→TrainerUpgraded, Rep→TrainRep, LevelUp→LevelUp, Bubble→BubbleAppear, TrainingStopped→TrainingStop, QuestDone→QuestDone, WeatherStart/WeatherEnd/ServerBoost (everyone), Purchased→Purchased, Notice→Notice

If a cue fires at a bad moment once you can hear it, tune its Volume/Cooldown or set `Id = 0`. If the timing itself is wrong, record the exact issue for Selim to bring to Claude; `plan()` is gameplay-owned.

## What Codex may edit / must keep
- **May edit:** the cue values in `Config.Sounds` (Id, Volume, Speed, Cooldown, MasterVolume, MaxPlaying, Ambient), any client UI, popup layout and queues, and adding `SoundCues.Play` calls in screens.
- **Keep:** `SoundCues.plan` mapping and timing, SoundServer, the `SetSound` / `SoundOn` / `Sold` contract, and every server message and payload. Don't remove a cue name: `plan()` uses them.

## Popup wording changed (server text only)
- "Garden full! Buy more planter boxes, or pick one up…" → **"Garden full! Buy more garden space, or swap plants in My Plants."**
- "Not enough money! More planter boxes cost $X" → **"Not enough money! More garden space costs $X"**
- "Garden expanded! N planter boxes" → **"Garden expanded! Room for N plants"**
- "Place your critter in your pen first!" (trainer, while holding a plant) → **"Hands full! Put your plant away to train."**

## Checks run
- New `tools/s10_test.luau`: all pass (cue config, asset ids, cooldown, mute, cap, server timing, late skip, cancel, every message→cue mapping, saved setting, wording).
- All 23 earlier suites + `check.luau` (compiles every script, including the three new ones): pass.
- `rojo build`: passes.
- **Not checked:** Studio, real audio playback, phone. Every Id is 0, so nothing is audible until Codex picks sounds.

## Suggested Current state line (Codex keeps Current state)
"S10 gameplay (sound triggers, saved sound setting, Sold message, popup wording, training while holding, last-second PERFECT) done on `claude/s10` `b5a601b`; visual/audio stage (pick sounds, sound toggle, unify popups) awaiting Selim's start."

## Last-second PERFECT (done, gameplay side)
- **Window:** `Config.Launch.Perfect` is now `From = 0.93, To = 1.00` (was 0.85–0.93, the middle of the green). The marker is at the top at `MeterCycleSeconds / 2` = 0.9 s into each cycle. PERFECT = released in the last ~0.063 s before the top or the first ~0.063 s after it turns down (0.126 s per pass; the old window was 0.144 s, so difficulty is about the same). Both sides of the peak count because lag (`TapTimeTolerance` 0.15 s) blurs exactly where the turn is. Below 0.93 (including the old sweet spot) is Green = GREAT!.
- **+power mapping:** new `LaunchMath.meterValue(Config.Launch, pos) -> integer 0..Config.Launch.MeterValueMax` (20). It climbs 0→19 from the bottom to just under 0.93, and is **20 only inside the Perfect window** (same `zoneAt` check the server uses). So "+20" on screen ⇔ PERFECT accepted, at every position (checked over 2,001 samples).
- **Result field:** the Launch remote `"Shot"` payload now has `meterValue: number` (the accepted value at the server's marker; 20 when `perfect == true`, including a new player's free PERFECTs). Existing `marker`, `perfect`, `perfectBonus`, `zone` are unchanged. Show `meterValue` in the post-tap flash, and use `LaunchMath.meterValue(L, markerAt(...))` for the live number while aiming (instead of, or next to, the current studs `bonus` text in `LaunchClient` line ~993; your call).
- The hidden gold band (`LaunchClient` lines 153–154) reads `Perfect.From/To`, so it moved to the top automatically.
- Unchanged: zone powers, distances, Perfect power/luck, meter speed, tap tolerance, free PERFECTs, controls.
- Tests: `s10_test.luau` "Last-second PERFECT" (top, both edges, just outside, exact boundary, early green, window length, value/result agreement, free PERFECTs). `check.luau`'s two old zone checks were rewritten for the new rule.

## Training while holding a plant (decided)
Selim chose to allow it (2026-11-16). `Config.Training.AllowWhileHolding = true`. Holding a plant no longer blocks or stops training. `false` brings back the old rule and its "Hands full! Put your plant away to train." popup. Visual follow-up: item 6 above.
