"""Headless build of the characters with pip bpy:
    python3 tools/build_character.py
Writes assets/models/characters/CHAR_Base.glb (P2-01 mesh, clothes and P6-05 clips) and CHAR_Female.glb (P31: the same
meshes cut for the female body, without clips or hats: CharacterLook hangs them on the first one's skeleton)."""
import os, subprocess, sys
root = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(root, "art", "scripts"))
sys.path.insert(0, os.path.join(root, "art", "scripts", "characters"))
import bpy
import nkta_helpers as nk
import CHAR_Base, CHAR_Anims


def report(base, cos):
    big = sorted(cos, key=nk.tri_count, reverse=True)
    print("body %d tris, %d pieces, %d tris in all, biggest: %s" % (nk.tri_count(base), len(cos), sum(map(nk.tri_count, cos)), ", ".join("%s %d" % (o.name, nk.tri_count(o)) for o in big[:14])))


out = os.path.join(root, "assets", "models", "characters")
if len(sys.argv) < 2:  # both at once
    jobs = [subprocess.Popen([sys.executable, __file__, which], stdout=subprocess.PIPE, text=True) for which in ("base", "female")]
    for j in jobs:
        print("\n".join(l for l in j.communicate()[0].splitlines() if "INFO" not in l and l))
    sys.exit(max(j.returncode for j in jobs))
rig, base, cos = CHAR_Base.build(female=sys.argv[1] == "female")
if sys.argv[1] == "female":
    for o in [o for o in cos if o.name.startswith("COS_Hat_")]:  # hats are the same for both
        cos.remove(o)
        bpy.data.objects.remove(o)
    report(base, cos)
    CHAR_Anims.export(rig, os.path.join(out, "CHAR_Female.glb"))
else:
    report(base, cos)
    acts = CHAR_Anims.build_actions(rig)
    CHAR_Anims.export(rig, os.path.join(out, "CHAR_Base.glb"))
    print("clips:", [a.name for a in acts], "->", out)
