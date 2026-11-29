---
tags:
  - roblox
  - throw-seeds
  - reference
  - skills
---
# Roblox AI skills (SyphoDev pack)

A free pack of Claude Code skills for making Roblox games, from
[SyphoDev-yt/roblox-ai-skills](https://github.com/SyphoDev-yt/roblox-ai-skills)
(commit `5aad881`, 2026-11-04). Saved here on 2026-11-17.

- Full copy of the pack: `References/Skills/roblox-ai-skills/`
- Installed for Claude Code in `C:\Users\Selim\.claude\skills\` (skills) and
  `C:\Users\Selim\.claude\agents\` (helper agents), so they work in every Roblox project.

**Rule:** Claude uses these skills every time we change one of our Roblox games.
The project rules in [[CLAUDE]] and `Coordination/Shared rules.md` still win: one milestone at a
time, manual handoffs to Codex for visuals, nothing pushed to the other assistant.

## What's in it

| Skill | Use it for |
| --- | --- |
| `roblox-code` | Any Luau / gameplay / server change. Server decides results, every number in Config, checks code without Studio (Rojo, Lune tests, Selene, StyLua) |
| `roblox-ui` | HUD, shops, menus, icons from a spec |
| `roblox-map` | Map layout, and checking a player can actually reach things |
| `roblox-3d-model` | Generating MeshParts through Blender |
| `roblox-texture-gen` | Textures and skins for parts and meshes |
| `roblox-animation` | R15 / R6 animations made in Blender |
| `roblox-vfx` | Particle effects, impacts, auras |
| `roblox-sfx` | Finding and wiring sounds (only after all milestones, per [[CLAUDE]]) |
| `create-roblox-game` | Whole new game, one stage per session |
| `roblox-build-orchestrator` | Runs a full build with helper agents |
| `roblox-skills-setup` | One-time setup: checks tools and writes each skill's `LOCAL.md` |

Helper agents: `roblox-asset-anim`, `roblox-asset-map`, `roblox-asset-mesh`,
`roblox-asset-sfx`, `roblox-asset-ui`, `roblox-asset-vfx`, `roblox-market-scout`.

## Setup (done 2026-11-17)

- All tools were already installed: Python 3.12, Rojo 7.7.1, Wally, Lune 0.10.5, Selene, StyLua,
  Blender 5.3, Node, FFmpeg. numpy, scipy and Pillow are installed for the map skill.
- Roblox Studio's built-in AI connection is added to Claude Code as `Roblox_Studio`
  (runs `C:\Users\Selim\AppData\Local\Roblox\mcp.bat`). It needs a Claude Code restart to show up.
  Remove it with `claude mcp remove Roblox_Studio -s user`.
- New games go in the vault's `Projects/` folder (`ROBLOX_GAMES_HOME`). Heavy work files go in
  `C:\Users\Selim\Roblox-Work\` (meshes, textures, icons, map, vfx-research, build-runs).
  VFX library: `C:\Users\Selim\Roblox-VFX-Library\` (empty until packs are harvested).
- Each skill's settings are in its `LOCAL.md` in `C:\Users\Selim\.claude\skills\<skill>\`, with
  Selim's style rules under "My preferences".
- **Animation rig:** MrXen0's free "Roblox Blocky R15 RIG" v1.2 from Gumroad, at
  `C:\Users\Selim\Roblox-Work\rigs\MrXen0_R15RIG_v1.2.blend` (free for our games; don't sell or share it).
  Its built-in control-panel script was checked: buttons only, no file or internet access.
  (Mqxsyy's DevForum rig was tried first and didn't fit: wrong bone names.)
  Test: the skill's example punch rendered cleanly ("RIG INTACT"):
  ![[Animation skill test punch.png]]
- **Patches for Blender 5.3** (the skill was written for Blender 4): `calibrate_rig.py` and
  `anim_render.py` now count animation curves the Blender 5 way, and `anim_render.py`, `r6_clip.py`
  and `roblox-3d-model/scripts/render_check.py` fall back to Blender 5's renderer name.
- **Patch to the installed copy:** `roblox-code/scripts/new_project.py` pinned old tool versions
  (Rojo 7.4.1, Lune 0.8.9) and its test runner broke on Lune 0.10. The installed copy now pins
  the versions on this PC and uses `../tests/` in the runner. The copy in this vault is the
  original download. Reinstalling from it undoes the patch.
- Smoke test: code (all 4 checks pass on a fresh project), map (WARN, as expected), UI (0 failures),
  Blender 5.3 runs. Studio connection reports "Connected"; not yet called from a session.
- No keys set (Roblox Open Cloud, Hugging Face, Cloudflare). Only needed for permanent uploads
  and AI-generated meshes or icons.

## Notes

- **Don't use Kaggle.** The pack's author got banned for running it there; the scripts now refuse.
- Keys (Roblox Open Cloud, Hugging Face, Cloudflare) are read from environment variables only.
  Never paste one into a file or chat.
- Licence: free to use and change for our own games, including paid ones. Not to be sold or bundled.
- Reviewed before install: scripts only reach expected services (Roblox, Hugging Face,
  Cloudflare, tool download sites, localhost). No hidden instructions found.
