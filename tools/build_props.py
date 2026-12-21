"""Build prop glbs (and optional stage renders) from art/scripts/props/*.py with Blender's Python module.

  python3 tools/build_props.py art/scripts assets/models/props art/thumbs [PROP_A,PROP_B] [--stages] [--strict]

Every model goes through the v2 pipeline (docs/06_Model_Pipeline.md): build -> optimize -> validate -> export.
--stages also renders <thumbs>/stages/<name>_1_blockout.png, _2_detail.png and _3_optimized.png (wire overlay)
for the review sheet (tools/model_pipeline.py adds the in-game shot). --strict exits 1 if any model fails
validation. The JSON report (tris, size, errors, warnings) is printed and written to <thumbs>/build_report.json.
"""
import argparse, importlib, json, os, sys

ap = argparse.ArgumentParser()
ap.add_argument("scripts"); ap.add_argument("out_models"); ap.add_argument("out_thumbs")
ap.add_argument("only", nargs="?", default="")
ap.add_argument("--stages", action="store_true")
ap.add_argument("--strict", action="store_true")
ap.add_argument("--no-thumbs", action="store_true")
a = ap.parse_args()
only = set(filter(None, a.only.split(",")))
sys.path.insert(0, a.scripts); sys.path.insert(0, os.path.join(a.scripts, "props"))
import bpy, nkta_helpers as nk

report, failed = {}, []
for f in sorted(os.listdir(os.path.join(a.scripts, "props"))):
    if not f.endswith(".py") or (only and f[:-3] not in only):
        continue
    mod = importlib.import_module(f[:-3])
    plan = getattr(mod, "PLAN", None)
    stage_dir = os.path.join(a.out_thumbs, "stages")
    if a.stages:
        os.makedirs(stage_dir, exist_ok=True)
        for i, st in enumerate(("blockout", "detail"), 1):
            o = nk.build_stage(mod, st)
            nk.render_thumbnail(o, os.path.join(stage_dir, f"{o.name}_{i}_{st}.png"), 384, engine="CYCLES")
    o = nk.build_stage(mod, "final")
    errs, warns = nk.validate(o, plan)
    report[o.name] = {"tris": nk.tri_count(o), "dims_m": [round(d, 3) for d in o.dimensions],
                      "budget": list(plan["tris"]) if plan else None, "errors": errs, "warnings": warns}
    if errs:
        failed.append(o.name)
    nk.export_glb(o, a.out_models)
    if a.stages:
        nk.render_wire(o, os.path.join(stage_dir, f"{o.name}_3_optimized.png"), 384)
    if not a.no_thumbs:
        nk.render_thumbnail(o, os.path.join(a.out_thumbs, o.name + ".png"), 384, engine="CYCLES")
print(json.dumps(report, indent=1))
os.makedirs(a.out_thumbs, exist_ok=True)
with open(os.path.join(a.out_thumbs, "build_report.json"), "w") as fh:
    json.dump(report, fh, indent=1)
if failed:
    print("VALIDATION FAILED: " + ", ".join(failed))
    if a.strict:
        sys.exit(1)
