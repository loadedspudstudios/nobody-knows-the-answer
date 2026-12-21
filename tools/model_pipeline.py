"""One command for the whole model pipeline (docs/06_Model_Pipeline.md), steps 3 to 6 for one or more props:

  python3 tools/model_pipeline.py PROP_Microscope [PROP_Other ...] [--no-game]

1. Builds blockout, detail and final stages with Blender's Python module (pip install bpy), optimizes and
   validates each model, exports assets/models/props/<name>.glb (tools/build_props.py --stages --strict).
2. Imports the glb into Godot and renders it in-engine with the game's toon look (tools/preview_model.gd).
3. Stitches art/thumbs/sheets/<name>.png: Blockout | Detail | Optimized (wireframe) | In game, with the plan's
   brief, the triangle count against its budget, and the validation result.

Set GODOT to the Godot 4.7.2 executable if it is not on PATH (on Windows, the path to Godot_v4.7.2-stable_win64.exe).
"""
import json, os, platform, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THUMBS = os.path.join(ROOT, "art", "thumbs")
STAGES = os.path.join(THUMBS, "stages")
SHEETS = os.path.join(THUMBS, "sheets")
LVP = "/usr/share/vulkan/icd.d/lvp_icd.json"


def run(cmd, env=None):
    print("$", " ".join(cmd))
    return subprocess.run(cmd, cwd=ROOT, env=env)


def game_shot(name):
    godot = os.environ.get("GODOT", "godot")
    out = os.path.join(STAGES, f"{name}_4_game.png")
    cmd = [godot, "--rendering-method", "forward_plus", "--resolution", "384x384",
           "-s", "tools/preview_model.gd", "--", f"--model={name}", f"--out={out}"]
    env = dict(os.environ)
    if platform.system() == "Linux" and not os.environ.get("DISPLAY"):  # headless container: software Vulkan
        if os.path.exists(LVP):
            env["VK_ICD_FILENAMES"] = LVP
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24"] + cmd
    run(cmd, env)
    return out if os.path.exists(out) else None


def plan_of(name):
    sys.path.insert(0, os.path.join(ROOT, "art", "scripts", "props"))
    src = open(os.path.join(ROOT, "art", "scripts", "props", name + ".py"), encoding="utf-8").read()
    # read PLAN without importing bpy: exec only the PLAN assignment
    start = src.find("PLAN = {")
    if start < 0:
        return None
    depth, i = 0, src.index("{", start)
    for j in range(i, len(src)):
        depth += {"{": 1, "}": -1}.get(src[j], 0)
        if depth == 0:
            return eval(src[i:j + 1], {})
    return None


def sheet(name, report, game_png):
    from PIL import Image, ImageDraw, ImageFont
    tile, pad, head = 384, 12, 92
    panels = [("3  Blockout", f"{name}_1_blockout.png"), ("4  Detail", f"{name}_2_detail.png"),
              ("5  Optimized", f"{name}_3_optimized.png"), ("6  In game", f"{name}_4_game.png")]
    w = pad + len(panels) * (tile + pad)
    img = Image.new("RGB", (w, head + tile + 40 + pad), (24, 27, 38))
    d = ImageDraw.Draw(img)
    big, small = ImageFont.load_default(size=26), ImageFont.load_default(size=16)
    plan = plan_of(name) or {}
    r = report.get(name, {})
    d.text((pad, 10), name, font=big, fill=(245, 196, 64))
    d.text((pad, 44), plan.get("brief", "(no PLAN: legacy script)"), font=small, fill=(220, 222, 230))
    lo_hi = r.get("budget") or ["?", "?"]
    status = "PASS" if not r.get("errors") else "FAIL: " + "; ".join(r["errors"])
    d.text((pad, 66), f"{r.get('tris', '?')} tris (budget {lo_hi[0]}-{lo_hi[1]})   size {r.get('dims_m')} m   "
           f"validate: {status}", font=small, fill=(140, 220, 140) if not r.get("errors") else (240, 110, 100))
    for k, (label, fname) in enumerate(panels):
        x = pad + k * (tile + pad)
        p = os.path.join(STAGES, fname)
        if os.path.exists(p):
            img.paste(Image.open(p).convert("RGB").resize((tile, tile)), (x, head))
        else:
            d.rectangle((x, head, x + tile, head + tile), outline=(80, 80, 90))
        d.text((x + 4, head + tile + 8), label, font=big, fill=(245, 196, 64))
    os.makedirs(SHEETS, exist_ok=True)
    out = os.path.join(SHEETS, name + ".png")
    img.save(out)
    return out


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not names:
        sys.exit(__doc__)
    rc = run([sys.executable, "tools/build_props.py", "art/scripts", "assets/models/props", "art/thumbs",
              ",".join(names), "--stages"]).returncode
    report = json.load(open(os.path.join(THUMBS, "build_report.json")))
    if "--no-game" not in sys.argv:
        run([os.environ.get("GODOT", "godot"), "--headless", "--import"])
    for n in names:
        shot = None if "--no-game" in sys.argv else game_shot(n)
        print("sheet:", sheet(n, report, shot))
    bad = [n for n in names if report.get(n, {}).get("errors")]
    if bad or rc:
        sys.exit("VALIDATION FAILED: " + ", ".join(bad))


if __name__ == "__main__":
    main()
