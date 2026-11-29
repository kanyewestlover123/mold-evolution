---
tags: [roblox, throw-seeds, design, audio]
---
# S10 sound palette

Part of [[S10 Polish and sounds]] and [[S10 presentation and audio]]. Sounds were explicitly authorized in Claude's supplied S10 handoff. Settings live in `Config.Sounds`; sound triggers and their server clock mapping remain Claude's unchanged `SoundCues.plan`.

Six shared short sound assets, with pitch/volume variants for different events:

| Asset | Use | Creator Store |
| --- | --- | --- |
| Button Push 14, 9113651645 | Quiet menu/aim/ready/pop ticks | [Asset](https://create.roblox.com/store/asset/9113651645) |
| Synth Chime Single Synth Tone 3, 9119802009 | PERFECT, growth wake, common reveal, level | [Asset](https://create.roblox.com/store/asset/9119802009) |
| Magic Twirling Small High Pitch Spinning Chime, 9125644410 | Higher rarity, mutation, weather/boost accents | [Asset](https://create.roblox.com/store/asset/9125644410) |
| Dirt Digging With Pick 15, 9114084427 | Landing, sprout, planting and quiet training contact | [Asset](https://create.roblox.com/store/asset/9114084427) |
| Cloth Whooshes Sharp Whooshes 21, 9113841825 | Arm release and quieter flight air | [Asset](https://create.roblox.com/store/asset/9113841825) |
| Synth Sparkle Tone High Pitch Tone Burst 11, 9119834851 | Quest/purchase/new-zone and cash accent | [Asset](https://create.roblox.com/store/asset/9119834851) |

Roblox's official economy metadata identifies these as Audio, by ProSoundEffects, with IsPublicDomain=true. All six returned accessible delivery locations in the read-only check on 2026-11-16. Raw metadata: [[Coordination/Tools/s10-selected-audio-metadata.json]]. Two initial community candidates required authentication at delivery; they were excluded from the shipped palette. No account acquisition, asset upload or publication occurred.

MasterVolume=0.65; MaxPlaying=6. Training ticks are quiet and limited to once per second. Common-to-Divine reveal levels rise deliberately. Notification cues are subdued; frequent Ready/Notice cues have very low volume. Ambient remains 0 (no background loop). The client preloads the six unique IDs asynchronously; mute and all gameplay cue timing remain unchanged. [Roblox audio guidance](https://create.roblox.com/docs/audio/assets).

These are selected and technically reachable assets, not a verified in-experience mix. Studio audio playback, account/experience permissions, subjective loudness, first-load sync and phone speaker/headphone balance still need Selim's playtest. All volume, pitch, cooldown and IDs are editable together in Config.Sounds.
