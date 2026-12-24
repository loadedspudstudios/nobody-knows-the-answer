# Nobody Knows The Answer — Claude Code rules

- Engine: Godot 4.7.2, GDScript only, static typing everywhere.
- Read docs/01_Vertical_Slice_Design.md before touching gameplay. Task ids come from docs/03_Development_Phases.md.
- Rule of Three: menus and answers never have more than 3 options. Things you search through (prints, cards, faces, files)
  can be more.
- Role mini games follow docs/09_Role_Mini_Games.md: the Lead has the manual and no evidence, the other roles have the
  evidence and no rules. A new one is a `MiniGame` (src/case/minigames), and every deal must be solvable from the manual
  alone to exactly one answer (`left()`, checked by src/dev/p33_test.gd). The manual never holds the case solution.
- Host is authoritative. Never send a client data for a role it doesn't hold.
  The solution and contradiction pairs never leave the host. Ghosts receive no evidence data.
- Winning requires Who + How + Why all correct, one submission. Shuffle accusation option order at runtime.
- Case data lives in data/cases/*.json; run `python3 tools/validate_cases.py data/cases docs/case_sheets` after edits.
  A case with `endings` (docs/10_Case_Depth.md) has several culprits. Its `endings`, `proof`, `ways`, `shared` and `tasks`
  never leave the host, and what is open at the start must be the same in every ending.
- New 3D assets follow docs/06_Model_Pipeline.md: write the model PLAN before any geometry
  (tools/new_model.py), then blockout() and detail() in art/scripts/props with art/scripts/nkta_helpers.py,
  then `python3 tools/model_pipeline.py PROP_Name` (optimize, validate, export .glb, in-game render).
  It must pass validation; show Josh the plan with the review sheet.
- Evidence, paper, computer screens and the highlight follow docs/07_Evidence_Style.md
  (use CaseFile, PaperKit, RetroScreen, EvidenceView, Highlight, Look).
- Visual target: docs/img/style_target_v2.png, rules in docs/08_Art_Style.md (draw screens with `Look`, recolour with
  tools/make_textures.py). Any feature outside the vertical slice adds its models to
  docs/04_Art_Remodel_List.md (section B) in the same PR.
- Run GUT tests and the 4-instance smoke test before opening a PR, and `--part=endings` when a case or the dealer changed.
- One feature per PR, titled with its task id (e.g. "P2-04 Case loader").
