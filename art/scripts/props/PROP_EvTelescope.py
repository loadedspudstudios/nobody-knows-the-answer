"""P29-05 Case 005 evidence: the brass lighthouse telescope. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvTelescope",
    "brief": "Antique brass telescope on a display cradle with a dented end cap. Print Compare and lab hero, seen at 0.4 m.",
    "category": "prop",
    "dims_m": (0.56, 0.15, 0.19),
    "tris": (250, 1000),
    "swatches": ['gold', 'wood', 'darkwood', 'black', 'mustard', 'sky'],
    "silhouette": "three stepped brass tubes on two wooden cradles",
    "parts": {
        "primary": "three tubes, base, two cradles",
        "secondary": "end cap, dent, leather wrap, lens, plaque",
    },
    "materials": "brass tubes, dark leather grip, wood stand",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


AX = (0, math.pi / 2, 0)


def blockout():
    z = 0.13
    return [nk.lathe("ts_big", [(0, 0), (0.05, 0), (0.05, 0.22), (0, 0.22)], loc=(-0.26, 0, z), verts=14, swatch="gold", rot=AX),
            nk.lathe("ts_mid", [(0.04, 0), (0.04, 0.16), (0, 0.16)], loc=(-0.045, 0, z), verts=14, swatch="gold", rot=AX),
            nk.lathe("ts_small", [(0.031, 0), (0.031, 0.14), (0, 0.14)], loc=(0.11, 0, z), verts=14, swatch="gold", rot=AX),
            nk.rbox("ts_base", (0.5, 0.15, 0.03), swatch="darkwood", radius=0.01, segments=1),
            nk.extrude("ts_c1", [(-0.05, 0.028), (0.05, 0.028), (0.05, 0.115), (0.025, 0.09), (-0.025, 0.09), (-0.05, 0.115)], 0.03, axis="X", loc=(-0.16, 0, 0), swatch="wood"),
            nk.extrude("ts_c2", [(-0.045, 0.028), (0.045, 0.028), (0.045, 0.12), (0.02, 0.098), (-0.02, 0.098), (-0.045, 0.12)], 0.03, axis="X", loc=(0.06, 0, 0), swatch="wood")]


def detail(parts):
    z = 0.13
    ring = lambda n, x, r, w, sw: nk.lathe(n, [(r - 0.006, 0), (r, 0.003), (r, w - 0.003), (r - 0.006, w)], loc=(x, 0, z), verts=14, swatch=sw, rot=AX)
    parts += [ring("ts_cap", -0.275, 0.057, 0.04, "mustard"), ring("ts_r1", -0.06, 0.055, 0.02, "mustard"), ring("ts_r2", 0.1, 0.045, 0.018, "mustard"),
              ring("ts_eye", 0.235, 0.036, 0.022, "black"), ring("ts_wrap", -0.215, 0.053, 0.1, "darkwood"),
              nk.lathe("ts_lens", [(0.05, 0), (0, -0.008)], loc=(-0.2685, 0, z), verts=14, swatch="sky", rot=AX),
              nk.sphere("ts_dent", 0.016, loc=(-0.257, -0.044, z + 0.036), swatch="black", segments=8, rings=5, scale=(0.9, 0.6, 0.6)),
              nk.box("ts_plaque", (0.12, 0.004, 0.016), loc=(0, -0.0765, 0.007), swatch="gold")]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
