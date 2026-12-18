# Nobody Knows The Answer: Vertical Slice Package

Start here. Read in this order:

| File | What it is |
|---|---|
| `00_Open_Questions.md` | Design questions and Josh's answers (all 17 answered) |
| `01_Vertical_Slice_Design.md` | The refined game design for the slice, with the Rule of Three applied everywhere |
| `02_Dev_Pipeline_Prep.md` | Toolchain, setup checklist, repo layout, art spec, Blender MCP workflow, asset and animation lists, CLAUDE.md starter |
| `03_Development_Phases.md` | Phases 0 to 7 with task ids, owners, sizes and exit tests, plus post-slice content phases |
| `cases/` | 5 playtest cases + bonus case 006 (Mittens) (`.json` for the game, `.md` for reading and paper playtests) and how to run a paper playtest |
| `art/scripts/` | Blender helper library + one script per prop (run via Blender MCP or headless) |
| `art/models/`, `art/thumbs/` | 4 sample low-poly props (.glb) and thumbnails, proof the pipeline works |
| `tools/` | `validate_cases.py` (validates cases, regenerates sheets), `build_props.py` (headless prop builder) |

When the GitHub repo exists, this whole folder becomes `docs/`, `data/cases/`, `art/` and `tools/` in it.
