# Nobody Knows The Answer — Claude Code rules

- Engine: Godot 4.7.2, GDScript only, static typing everywhere.
- Read docs/01_Vertical_Slice_Design.md before touching gameplay. Task ids come from docs/03_Development_Phases.md.
- Rule of Three: no player-facing choice has more than 3 options in the slice.
- Host is authoritative. Never send a client data for a role it doesn't hold.
  The solution and contradiction pairs never leave the host. Ghosts receive no evidence data.
- Winning requires Who + How + Why all correct, one submission. Shuffle accusation option order at runtime.
- Case data lives in data/cases/*.json; run `python3 tools/validate_cases.py data/cases docs/case_sheets` after edits.
- New 3D assets: write a Blender Python script in art/scripts/props using art/scripts/nkta_helpers.py,
  run it via Blender MCP (or headless with tools/build_props.py), export .glb to assets/models/.
- Visual target: docs/img/concept_art_v1.png. Any feature outside the vertical slice adds its models to
  docs/04_Art_Remodel_List.md (section B) in the same PR.
- Run GUT tests and the 4-instance smoke test before opening a PR.
- One feature per PR, titled with its task id (e.g. "P2-04 Case loader").
