"""Headless build of the character (P2-01 mesh + P6-05 clips) with pip bpy:
    python3 tools/build_character.py
Writes assets/models/characters/CHAR_Base.glb. Same result as running both scripts in Blender via MCP."""
import os, sys
root = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(root, "art", "scripts"))
sys.path.insert(0, os.path.join(root, "art", "scripts", "characters"))
import bpy
import CHAR_Base, CHAR_Anims
rig, base, cos = CHAR_Base.build()
acts = CHAR_Anims.build_actions(rig)
out = os.path.join(root, "assets", "models", "characters", "CHAR_Base.glb")
CHAR_Anims.export(rig, out)
print("clips:", [a.name for a in acts], "->", out)
