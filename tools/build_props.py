import sys, os, importlib, json
scripts = sys.argv[1]; out_models = sys.argv[2]; out_thumbs = sys.argv[3]
# optional 4th arg: comma-separated prop names to build (default: all)
only = set(sys.argv[4].split(",")) if len(sys.argv) > 4 else None
sys.path.insert(0, scripts); sys.path.insert(0, os.path.join(scripts, "props"))
import bpy, nkta_helpers as nk
report = {}
for f in sorted(os.listdir(os.path.join(scripts, "props"))):
    if not f.endswith(".py"): continue
    if only and f[:-3] not in only: continue
    mod = importlib.import_module(f[:-3])
    nk.clear_scene()
    o = mod.build()
    report[o.name] = {"tris": nk.tri_count(o), "dims_m": [round(d, 3) for d in o.dimensions]}
    nk.export_glb(o, out_models)
    nk.render_thumbnail(o, os.path.join(out_thumbs, o.name + ".png"), 384, engine="CYCLES")
print(json.dumps(report, indent=1))
