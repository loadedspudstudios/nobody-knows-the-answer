# Development Pipeline Prep

Version 0.2 · 2026-12-18 · Josh's answers applied

Goal: a pipeline where Josh (design, direction, playtesting) and Claude Code (code, scripted models, data) can move fast, with Blender MCP producing low-poly props in minutes instead of hours.

Items marked **[Josh]** need you to do them on your machine. Everything else Claude can do once the repo exists.

## 1. Toolchain

| Tool | Version | Purpose |
|---|---|---|
| Godot | 4.7.2 stable (Josh's pick). Standard build, GDScript | Engine |
| Blender | 4.5 LTS or newer (5.3 is current) | Modeling, rigging, animation, export |
| Blender MCP (official, Blender Lab) | Current add-on from lab.blender.org/mcp-server | Lets Claude run Python inside your open Blender, inspect scenes, render previews |
| MCP for Blender (community, optional) | `uvx mcp-for-blender` | Extra tools: asset search/import (Poly Haven, Poly Pizza), AI mesh generation. Optional, see section 4 |
| Godot MCP (`Coding-Solo/godot-mcp`) | Latest, needs Node 18+ | Lets Claude Code launch the editor, run the project and read debug output and errors |
| Git + Git LFS | Latest | Version control. LFS for `.blend`, `.glb`, `.png`, `.wav`, `.ogg` |
| GitHub (private repo) | | Hosting, PRs, issues as the task board |
| Claude Code | Latest | Primary dev agent, reads `CLAUDE.md` and `docs/` |
| GodotSteam + SteamMultiplayerPeer | Phase 23 only (was Phase 8) | Steam lobbies, invites, Steam voice transport |
| Opus voice GDExtension (pick in P2-14) | | In-game proximity voice. Discord only until it works |

**Why GDScript, not C#:** faster iteration, no build step, best Godot MCP and documentation coverage, and Claude Code writes it well. Revisit only if profiling demands it.

**Your machine:** Windows x64 (`desktop-p6s21a4`). The Blender connector is already registered in your Claude desktop app, but Blender wasn't running when I checked, so I couldn't test it yet.

## 2. One-time setup checklist

1. ~~**[Josh]** Install Godot~~ Done: 4.7.2 at `C:\Users\joshu\OneDrive\Desktop\Game Dev\Godot_v4.7.2-stable_win64.exe`.
2. **[Josh]** Install Blender 4.5 LTS or newer.
3. **[Josh]** Install the Blender Lab MCP add-on (Edit > Preferences > Add-ons > Install from Disk), enable it, then start its MCP server from inside Blender. Claude can only reach Blender while Blender is open with the server started (it listens on `localhost:9876`).
4. **[Josh]** Install Git for Windows and Git LFS (`git lfs install`). LFS is **not enabled in the repo yet** because cloud Claude sessions can't reach GitHub's LFS server. Enable it (see `.gitattributes`) once large `.blend` and audio files arrive, and from then on push art from your PC.
5. Claude creates the private GitHub repo `nobody-knows-the-answer` in your account (Q6 B).
6. **[Josh]** Install Node.js 20+ and add the Godot MCP to Claude Code:
   `claude mcp add godot -e GODOT_PATH="C:\Users\joshu\OneDrive\Desktop\Game Dev\Godot_v4.7.2-stable_win64.exe" -- npx @coding-solo/godot-mcp`
7. Claude: scaffold the repo (section 3), `.gitattributes` for LFS, `CLAUDE.md`, and copy these docs into `docs/`.

## 3. Repository layout

```
nobody-knows-the-answer/
├─ CLAUDE.md                 # rules for Claude Code (see section 9)
├─ docs/                     # these design docs, kept current
├─ project.godot
├─ addons/                   # third-party Godot add-ons only
├─ art/
│  ├─ blender/               # .blend sources (LFS)
│  ├─ scripts/               # bpy scripts Claude uses via Blender MCP (versioned!)
│  └─ palette/               # palette.png + palette.json
├─ assets/
│  ├─ models/                # exported .glb (LFS), one folder per category
│  ├─ materials/             # shared Godot materials (toon, outline)
│  ├─ audio/
│  └─ ui/
├─ data/cases/               # case_XX.json (source of truth)
├─ src/
│  ├─ net/                   # session, state machine, RPC, private evidence
│  ├─ player/                # controller, camera, carry, customization
│  ├─ board/                 # board items, pins, strings, notes, contradictions
│  ├─ stations/              # workstation UI + 3 tools per role
│  ├─ office/                # printer, phone, coffee, wardrobe, case wall, island
│  ├─ case/                  # case loader, accusation, scoring, distraction director
│  └─ ui/                    # reveal sequence, results, vote prompts, HUD
├─ scenes/                   # .tscn files mirroring src/
├─ tests/                    # GUT unit tests (case validation, scoring, contradictions)
└─ tools/validate_cases.py
```

## 4. Art spec: "stylized low-poly office comedy"

Reference mood: Dale & Dawson Stationery Supplies (bright, chunky, readable, funny). The goal is that same fidelity and tone, with our own characters, palette and designs. Don't copy their characters, logos or specific assets.

### Shapes and budgets

| Asset | Triangle budget | Notes |
|---|---|---|
| Character body (base) | 3,000 to 5,000 | One shared mesh, chunky proportions: head about 1/4.5 of height, big hands, short legs |
| Hat / outfit piece / accessory | 200 to 1,200 each | Separate meshes skinned to the same armature |
| Desk, chair, cabinet | 150 to 800 | Bevel only silhouette edges |
| Small props (mug, stapler, phone) | 50 to 300 | |
| Printer, coffee machine | 400 to 1,200 | Need an openable panel or moving part |
| Investigation Board wall | 50 + pins and strings at runtime | Cork is a texture, everything else is geometry |
| Whole office scene | under 150k on screen | Low-end GPU target: GTX 1060 / integrated at 1080p 60 fps |

### Materials and color

- **No realistic textures.** Flat colors from one shared 256×1 palette texture (each face's UVs collapsed onto a palette swatch). One material for almost everything. This makes Blender MCP generation trivial and draw calls low.
- Exceptions with real textures: cork board, paper documents (generated at runtime), case photos, faces.
- Palette: warm office beige, mint green, coral, mustard yellow, cornflower blue, wood brown, off-white, charcoal. Saturated accents for interactables so players can read "you can use this".
- Godot: custom toon shader (2-band lighting + rim light) and an inverted-hull outline pass at 0.01 m thickness for characters and interactables.
- Faces: textures swapped at runtime (eyes, brows, mouth on separate decal planes) so expressions are cheap: neutral, smug, shocked, panic, sleepy.

### Conventions

- 1 Blender unit = 1 meter. Apply all transforms before export. Origin at the base center for furniture, at the feet for characters.
- Forward axis: Godot's -Z. Export glTF 2.0 binary (`.glb`) with "+Y Up".
- Names: `PROP_Stapler`, `FURN_DeskLead`, `CHAR_Base`, `COS_Hat_Fedora`. Collision meshes as `<name>-colonly` so Godot auto-generates static bodies.
- One `.glb` per asset, exported to `assets/models/<category>/`.

## 5. Blender MCP workflow (fast low-poly props)

> **Superseded by [06 Model Pipeline v2](06_Model_Pipeline.md)** (2026-12-21): plan first, then blockout, detail,
> optimize + validate, and an in-game render, with one command (`tools/model_pipeline.py`). The original loop is
> kept below for history.

The original loop for every prop:

1. **[Josh]** Open Blender, start the MCP server, open `art/blender/props_workspace.blend`.
2. Ask Claude something like: "Make PROP_OfficePhone: low-poly retro desk phone, coiled cord, 200 tris, palette swatches charcoal body and coral handset."
3. Claude runs a `bpy` script through the MCP (`execute_blender_code`), using shared helpers in `art/scripts/nkta_helpers.py`:
   - `palette_material()` assigns the shared palette material.
   - `set_swatch(obj, faces, "coral")` collapses UVs onto a swatch.
   - `bevel_silhouette(obj, width)`, `apply_and_center(obj)`, `tri_count(obj)`.
   - `export_glb(obj, "assets/models/props/")`.
4. Claude renders a thumbnail (`render_viewport_to_path`) and checks the triangle count and silhouette.
5. You approve or ask for tweaks ("chunkier", "more cartoon"). Claude saves the generating script to `art/scripts/props/<name>.py` so the asset can be regenerated or restyled later.
6. Godot auto-imports the `.glb`. Claude Code places it in the scene.

**Already proven:** the helper library (`art/scripts/nkta_helpers.py`) and four sample props (mug, desk phone, case folder, thumbtack) were built and exported headless with Blender 5.3.1's Python module. They come in at 84 to 200 triangles each. See `art/thumbs/contact_sheet.png` and `art/models/*.glb`. Rebuild with `python build_props.py art/scripts art/models art/thumbs` from a bpy environment, or paste a prop script into Blender MCP.

**Batching:** for the slice prop list (section 6), Claude can generate a whole category in one session, for example "all six desk props", then you review the thumbnails as a contact sheet.

**Characters (Q5 C): Claude scripts the low-poly mockup, Josh polishes.** Claude builds `CHAR_Base` in Blender Python from simple primitives (box torso, capsule limbs, big rounded head, mitten hands), adds a simple armature with automatic weights, and builds all cosmetics as separate meshes parented to the same bones. Josh then fixes silhouettes, weights and the face in Blender. Simple blocky animations (idle bob, walk cycle, sit, carry, the 3 reveal poses) are also keyframed by script for the slice, and Josh can exaggerate them by hand.

**Community "MCP for Blender" (optional):** adds Poly Pizza and Poly Haven search and import, which is handy for CC0 filler props, and AI mesh generation services (Meshy, Tripo, Hunyuan3D). AI meshes are usually too dense and lumpy for this style. Use them only as reference blockouts. Its socket has no authentication, so keep it on localhost and turn on its safe mode.

## 6. Slice asset list

| Category | Assets |
|---|---|
| Characters | CHAR_Base (rigged), 3 hats (fedora, cap, none), 3 outfits (shirt+tie, Hawaiian, trench), 3 accessories (glasses, lanyard, headset), face decal set |
| Furniture | 4 desks (Lead, Forensic lab bench, Intel, Field), office chair, central island, wardrobe mirror, filing cabinet (prop only), water cooler |
| Interactables | Printer (jam panel), desk phone, coffee machine, case folder, document sheet, thumbtack, tack jar, sticky note, rubber stamp |
| Board | Cork wall with 3 zone headers, time ruler, pin, string (runtime), "?!" badge |
| Room | Floor, walls, windows, ceiling lights, Supervisor's glass office, door, assembly-point sign, sprinkler heads, fire alarm |
| Throwables | Stapler, mug, paper ball, rubber duck, potted plant |
| Case Wall | Picture frame, SOLVED and FAILED stamps |
| Reveal stage | Halftone backdrop (2D shader), spotlight rig |

About 45 models. At Blender MCP speed most props take 5 to 15 minutes each including review.

## 7. Animation list (slice)

Idle, walk, run, sit down/up, sit-typing, pick up, carry (upper body layer), throw, place-on-board, answer phone, mash/repair, drink coffee, vote thumbs up/down, plus 3 reveal animations (adjust hat, trip in, heroic pose) and 3 results reactions (cheer, facepalm, shrug).

Plan: Claude keyframes first-pass clips by script on the scripted rig, Josh polishes the important ones (walk, reveals, cheer). If a clip is too hard to script, fall back to a humanoid clip retargeted with `SkeletonProfileHumanoid`. Exaggerated, snappy timing matters more than smoothness.

## 8. Testing and playtest tooling

- **Local multiplayer testing:** Godot's Debug > Customize Run Instances, 4 instances (1 host, 3 clients) on one PC.
- **Dev console** (backtick): `unlock_all`, `skip_reveal`, `set_role <peer> <role>`, `trigger <distraction>`, `timer <seconds>`, `reveal_solution`.
- **Unit tests** with GUT: case validator, scoring, contradiction checks, role split for 2/3/4 players, vote logic.
- **Network sim:** Godot has no built-in latency simulator for ENet. On Windows use [clumsy](https://jagt.github.io/clumsy/) on UDP port 24680 (150 ms lag, 2% drop) before each playtest.
- **Headless autotest:** `godot --headless -- --host --autotest --expect=4` plus 3 × `godot --headless -- --join=127.0.0.1 --name=X --autotest`. Prints `AUTOTEST PASS` or `FAIL` (see `src/dev/autotest.gd`).
- **Playtest log:** every case writes a JSON log (who printed what, board links, time to solve, distractions fired) to `user://playtests/` for later analysis.
- **Paper playtests** of all 5 cases before Phase 4 (see `cases/README.md`).

## 9. CLAUDE.md starter (repo root)

```
# Nobody Knows The Answer — Claude Code rules
- Engine: Godot 4.7.2, GDScript only, static typing everywhere.
- Read docs/01_Vertical_Slice_Design.md before touching gameplay.
- Rule of Three: menus and answers never have more than 3 options. Things you search through can be more.
- Host is authoritative. Never send a client data for a role it doesn't hold.
  Solution and contradiction pairs never leave the host.
- Case data lives in data/cases/*.json; run tools/validate_cases.py after edits.
- New 3D assets: generate via Blender MCP with art/scripts helpers; save the script.
- Run GUT tests and the 4-instance smoke test before opening a PR.
- One feature per PR, linked to the phase task id (e.g. P2-04).
```
