# 06 Model Pipeline v2: from a simple idea to a game-ready model

Task P0-11 (2026-12-21). This replaces the old "one script, straight to glb" loop in
[02 section 5](02_Dev_Pipeline_Prep.md#5-blender-mcp-workflow-fast-low-poly-props). Every new or remodelled
3D asset goes through the same six steps, taken from Josh's "Text to 3D" reference
(idea, plan in Claude, refine in Blender, add detail, optimize, in your game).

![Microscope through the pipeline](img/model_pipeline_microscope.png)

![Microscope before and after](img/microscope_before_after.png)

## The six steps

| Step | Who | What happens | Output |
|---|---|---|---|
| 1 Idea | Josh | One line of text: "A modern microscope, low poly style." A reference image helps. | the prompt |
| 2 Plan | Claude | Claude writes the model plan (below) before any geometry. Josh sees it with the review sheet, and can ask to see plans first for big or hero models. `python3 tools/new_model.py PROP_Name "brief"` makes the script with an empty `PLAN`. | `PLAN` dict at the top of `art/scripts/props/PROP_Name.py` |
| 3 Blockout | Claude | `blockout()` returns only the 3 to 6 primary shapes. Rendered in grey clay so proportions and silhouette are judged without colour. | `art/thumbs/stages/<name>_1_blockout.png` |
| 4 Detail | Claude | `detail(parts)` adds secondary shapes (knobs, clips, trims), rounded edges, and colour breakup with palette swatches. Rendered in clay, then in colour. | `_2_detail.png` |
| 5 Optimize | automatic | `nk.optimize()` welds duplicate verts, drops zero-area faces, merges flat faces of one colour and fixes normals. `nk.validate()` checks the plan (below). A wireframe render shows the topology. | `_3_optimized.png`, `assets/models/props/<name>.glb` |
| 6 In game | automatic, Josh reviews | `tools/preview_model.gd` renders the glb in Godot with the game's toon material, outline and office lighting. All four renders are stitched into one review sheet. | `_4_game.png`, `art/thumbs/sheets/<name>.png` |

Steps 3 to 6 are one command:

```
python3 tools/model_pipeline.py PROP_Name            # needs: pip install bpy (5.3), Pillow, Godot 4.7.2
```

Set `GODOT` to the Godot executable if it isn't on PATH (on Josh's PC:
`set GODOT=C:\Users\joshu\OneDrive\Desktop\Game Dev\Godot_v4.7.2-stable_win64.exe`). It exits non-zero
when validation fails, and the sheet shows the reason in red. `--no-game` skips step 6.

### In Josh's Blender (Blender MCP)

The same stages run live in an open Blender, so Josh can see each one and tweak it by hand:

```python
import sys, importlib; sys.path += [r"<repo>/art/scripts", r"<repo>/art/scripts/props"]
import nkta_helpers as nk, PROP_Microscope as m; importlib.reload(m)
o = nk.build_stage(m, "blockout")   # or "detail", "final"
print(nk.validate(o, m.PLAN))
```

Hand edits made in Blender are not saved back into the script. If a tweak should stick, tell Claude what changed
and it goes into the script, so the model can always be rebuilt and restyled.

## The model plan (step 2)

The plan is a `PLAN` dict at the top of the prop script, so the build checks the model against it.

| Field | Meaning | Checked by `validate()` |
|---|---|---|
| `name` | `PROP_*` or `FURN_*`, same as the file | yes (glb name) |
| `brief` | the idea in one line, with where it sits and how close players get | shown on the sheet |
| `category` | prop, furniture or room | |
| `dims_m` | (x, y, z) size in metres; faces -Y in Blender | yes, within 15% (`dims_tol` to change) |
| `tris` | (min, max) triangle budget from the table below | over max fails, under min warns |
| `swatches` | the palette swatches it uses | must exist in the palette |
| `silhouette` | what must read from 3 m away | review |
| `parts` | primary shapes (blockout) and secondary detail | review |
| `materials` | which swatch goes where | review |
| `collision` | box, none or custom (`<name>-colonly` mesh) | review |
| `origin` | `"custom"` only when the pivot is not the base centre (a door hinge) | base centre, else fails |

`validate()` also fails a model that has any material but the palette, UVs outside their swatch's tile (colour bleed),
unapplied rotation or scale, or zero-area faces, and it warns about open edges (they show as holes).
Scripts written before v2 have no `PLAN`; they still build, get optimized, and only get warnings.

## Budgets (step 5)

| Asset | Triangles |
|---|---|
| Tiny prop (thumbtack, pen, mug) | 50 to 300 |
| Desk prop (phone, lamp, stapler) | 150 to 500 |
| Hero prop players use up close (microscope, printer, tape recorder) | 300 to 1,200 |
| Furniture (desk, chair, cabinet, shelf) | 150 to 900 |
| Large set piece (monitor wall, island, locker) | 500 to 2,000 |
| Character body | 6,000 to 8,000 (see art/scripts/characters) |

These are for the shapes you build. The final stage then rounds every edge, which may cost up to 5 times as much
(`SOFT_COST`); the whole set of 127 props is about 135,000 triangles.

## Style rules for the Detail step

- Chunky silhouette first. If a part can't be seen from 3 m, it should be a colour change, not geometry.
- Round what a hand touches (`nk.rbox`), keep hard edges on machines and furniture tops. One or two bevel segments, never more.
- Prefer one shaped piece to a pile of boxes: `nk.extrude` for side profiles (arms, brackets, chair sides),
  `nk.lathe` for anything round (knobs, lenses, bottles, lamp shades).
- Colour breakup with `nk.paint` (a dark trim under a head, a coloured top) costs no triangles.
- Mirror symmetric parts with `nk.mirror_x` so both sides match.
- Colour comes from palette swatches only. Grain, wear, soft edges and corner shading are added for you by the soft pass
  (`soften()`: bevel, UVs into the swatch's painted tile, shade baked into vertex colours). Don't model them.
- Check the in-game render, not the Blender one: the warm light changes how small parts read.

## Helper reference (art/scripts/nkta_helpers.py)

| Helper | Use |
|---|---|
| `box`, `cylinder`, `cone`, `sphere` | primitives, bottom at loc z (sphere centred) |
| `rbox(name, size, loc, swatch, radius, segments)` | rounded box |
| `lathe(name, [(r, z), ...], loc, verts, swatch, rot)` | spin a side profile around Z |
| `extrude(name, [(x, z), ...], depth, loc, swatch, bevel, axis)` | push a 2D outline into a solid |
| `flat(name, [(x, y), ...], thickness, loc, swatch)` | a thin plate seen from above (paper planes, wings) |
| `paint(obj, swatch, where)` | recolour faces where `where(center, normal)` is true |
| `mirror_x(obj)` | mirrored copy across X = 0 |
| `place(obj, loc)` | move and bake |
| `finish(name, parts)` | join, flat shade, origin at base centre |
| `build_stage(module, stage)` | run blockout, detail or final (final = optimized) |
| `optimize(obj)` / `validate(obj, plan)` | step 5 |
| `clay(obj)`, `render_thumbnail`, `render_wire` | stage renders |

## Files

- `art/scripts/props/*.py`: one script per model, with `PLAN`, `blockout()`, `detail()` and `build()`.
- `tools/new_model.py`: step 2 template. `tools/build_props.py`: build, optimize, validate, export
  (`--stages` for the renders, `--strict` to fail on errors). `tools/preview_model.gd`: step 6 render.
  `tools/model_pipeline.py`: steps 3 to 6 in one go.
- `art/thumbs/` is git-ignored scratch. Copy a sheet into `docs/img/` when it should be kept in a PR.
- First model rebuilt with v2: `PROP_Microscope` (1,110 tris, budget 300 to 1,200).
