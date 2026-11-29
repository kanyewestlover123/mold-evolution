---
tags: [roblox, throw-seeds, design]
---
# Visual polish and asset tools

Selim asked on 2026-11-16 what the polish pass entails, when Figma will be used, whether Blender will be used, and when effects will look impressive.

## Current plan and proposed scope

[[THROW_SEEDS_BUILD_BRIEF]] puts final polish at S10, after S9 rebirth and monetization. S8 is integrated and awaiting Selim's playtest. This explanation does not authorize implementation or change milestone status.

The brief specifies fixing playtest friction and adding sounds at S10. Proposed visual scope for that pass: cohesive menus and phone layouts; stronger plant silhouettes and map composition where needed; smoother throw, carry, growth and training animation; more deliberate camera framing; and staged throw, impact, growth, rarity, mutation and weather effects. Preserve accepted gameplay. Sounds still require Selim's explicit request.

Figma is optional for comparing and approving screen designs before implementing a focused UI redesign, most naturally before the S10 UI work. It is not currently a required milestone or a completed design step.

Blender is optional for selected custom models or authored animation where it improves the result. Existing blocky models can stay Roblox-native. No blanket asset rebuild or Blender dependency is proposed.

Effects already exist in earlier milestones, including reveal suspense, trainer impacts and weather/mutation presentation. Their existence and automated checks do not establish their visual quality in live play. The proposed S10 effects pass would focus on anticipation, impact, growth and rarity payoff, with restrained common rewards and more distinctive high-rarity sequences. Validate representative results in Studio and on a phone before calling the presentation finished. Earlier focused visual improvements require Selim to request them.

Related: [[Throw Seeds for Plants]], [[Current state]], [[S6 trainer presentation]], [[S7 weather presentation]], [[S4 motion and suspense polish]].

## Who operates the tools

### Setup verified 2026-11-16

Figma installation/connection was confirmed by the app after the earlier suggestion; actual file operations have not yet been tested.

Selim installed Blender and explicitly requested a usability check. Blender 5.3.0 was found at `C:/Program Files/Blender Foundation/Blender 5.3/blender.exe`. [[Coordination/Tools/check_blender.py|Reusable background check]] passed with exit code 0: Python execution, cube mesh creation, green material creation, saving and reopening a `.blend` file, and exporting a nonempty FBX (15,260 bytes). Test assets were written only to `C:/Users/Selim/AppData/Local/Temp/codex-blender-check-54qztosf/`. This confirms scripted asset authoring and FBX export, not Roblox import, animation quality, rendering or interactive UI operation. No extra integration plugin is needed for this tested workflow. No game files or milestone status changed.

Selim asked whether he needs to operate Figma or Blender himself. Codex can handle design/model authoring; Selim reviews the look and playtests in Roblox. Figma's available plugin was verified as not installed on 2026-11-16 and suggested for connection. Selim may need to connect/sign in and choose or share the target file; supported editing operations must be verified once connected. Blender was not found on PATH or in the standard Blender Foundation installation folder; this is not an exhaustive disk search. Once Blender is available, Codex can generate and run Blender Python scripts for models, materials, animation and exports. Roblox asset upload/import may require Selim's account interaction if it cannot be automated in the session. No tool installation or asset work was started by this question.
