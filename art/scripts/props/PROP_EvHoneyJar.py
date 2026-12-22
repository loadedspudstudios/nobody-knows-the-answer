"""P29-05 Case 004 evidence: the honey jar and its spoon. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvHoneyJar",
    "brief": "Half-full honey jar with a cloth lid beside a sticky spoon and one oleander leaf. Print Compare hero, seen at 0.4 m.",
    "category": "prop",
    "dims_m": (0.34, 0.2, 0.21),
    "tris": (250, 1000),
    "swatches": ['gold', 'mustard', 'offwhite', 'coral', 'steel', 'plant', 'wood'],
    "silhouette": "a round jar with a gingham lid and a spoon",
    "parts": {
        "primary": "jar, lid cloth, spoon",
        "secondary": "label with a bee, honey drip, leaf, lid band",
    },
    "materials": "gold honey, coral cloth lid, steel spoon, green leaf",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    return [nk.lathe("hj_jar", [(0, 0), (0.07, 0), (0.08, 0.015), (0.08, 0.12), (0.062, 0.15), (0, 0.15)], loc=(-0.07, 0, 0), verts=14, swatch="gold"),
            nk.lathe("hj_cloth", [(0.092, 0.135), (0.07, 0.17), (0.07, 0.195), (0.055, 0.205), (0, 0.208)], loc=(-0.07, 0, 0), verts=14, swatch="coral"),
            nk.sphere("hj_bowl", 0.03, loc=(0.09, -0.06, 0.014), swatch="steel", segments=10, rings=6, scale=(1.3, 0.9, 0.42)),
            nk.rbox("hj_stem", (0.1, 0.012, 0.008), loc=(0.145, -0.05, 0.012), swatch="steel", radius=0.003, segments=1)]


def detail(parts):
    parts += [nk.lathe("hj_band", [(0.074, 0.158), (0.074, 0.17), (0.069, 0.17)], loc=(-0.07, 0, 0), verts=14, swatch="offwhite"),
              nk.rbox("hj_label", (0.085, 0.012, 0.07), loc=(-0.07, -0.077, 0.035), swatch="offwhite", radius=0.004, segments=1),
              nk.sphere("hj_bee", 0.013, loc=(-0.07, -0.085, 0.075), swatch="mustard", segments=8, rings=5, scale=(1.5, 0.35, 1)),
              nk.box("hj_line", (0.05, 0.003, 0.008), loc=(-0.07, -0.0845, 0.046), swatch="wood"),
              nk.sphere("hj_honey", 0.022, loc=(0.09, -0.06, 0.02), swatch="gold", segments=8, rings=5, scale=(1.4, 0.95, 0.5)),
              nk.rbox("hj_drip", (0.016, 0.01, 0.06), loc=(-0.13, -0.052, 0.085), swatch="mustard", radius=0.004, segments=1)]
    leaf = nk.flat("hj_leaf", [(-0.06, 0), (-0.03, 0.014), (0.02, 0.014), (0.06, 0), (0.02, -0.014), (-0.03, -0.014)], 0.005, swatch="plant")
    leaf.rotation_euler = (0, 0, 0.6)
    parts.append(nk.place(leaf, (0.11, 0.045, 0.0)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
