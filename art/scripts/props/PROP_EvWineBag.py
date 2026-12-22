"""P29-05 Case 003 evidence: the butler's bag of borrowed wine. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvWineBag",
    "brief": "Open leather bag with three vintage bottles in a tea towel. Exam screen, seen at 0.5 m.",
    "category": "prop",
    "dims_m": (0.42, 0.24, 0.42),
    "tris": (300, 1200),
    "swatches": ['darkwood', 'wood', 'gold', 'plant', 'offwhite', 'red', 'cream'],
    "silhouette": "three bottle necks sticking out of a doctor's bag",
    "parts": {
        "primary": "bag body, three bottles, towel",
        "secondary": "handles, clasp, labels, foil caps, towel stripes",
    },
    "materials": "dark leather bag, green bottles, gold foil",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def _bottle(i, x, y, tilt):
    p = [(0, 0), (0.036, 0), (0.036, 0.17), (0.028, 0.2), (0.013, 0.225), (0.013, 0.28), (0, 0.28)]
    return nk.lathe(f"wb_bottle{i}", p, loc=(x, y, 0.12), verts=10, swatch="plant", rot=(0, tilt, 0))


def blockout():
    bag = nk.extrude("wb_bag", [(-0.2, 0), (0.2, 0), (0.21, 0.1), (0.175, 0.235), (-0.175, 0.235), (-0.21, 0.1)], 0.2, swatch="darkwood", bevel=0.022)
    return [bag, _bottle(0, -0.1, 0.0, -0.1), _bottle(1, 0.0, -0.01, 0.02), _bottle(2, 0.1, 0.0, 0.12)]


def detail(parts):
    for i, (x, t) in enumerate(((-0.1, -0.1), (0.0, 0.02), (0.1, 0.12))):
        y = -0.01 if i == 1 else 0.0
        parts.append(nk.lathe(f"wb_foil{i}", [(0.0145, 0.245), (0.0145, 0.284), (0, 0.284)], loc=(x, y, 0.12), verts=10, swatch="gold", rot=(0, t, 0)))
        parts.append(nk.lathe(f"wb_lab{i}", [(0.037, 0.12), (0.037, 0.165)], loc=(x, y, 0.12), verts=10, swatch="cream", rot=(0, t, 0), caps=False))
    parts += [nk.rbox("wb_towel", (0.33, 0.16, 0.03), loc=(0, -0.005, 0.226), swatch="offwhite", radius=0.014),
              nk.rbox("wb_flap", (0.12, 0.016, 0.1), loc=(0.07, -0.106, 0.145), swatch="offwhite", radius=0.006, segments=1),
              nk.box("wb_str", (0.12, 0.003, 0.012), loc=(0.07, -0.1155, 0.16), swatch="red"),
              nk.box("wb_str2", (0.12, 0.003, 0.012), loc=(0.07, -0.1155, 0.185), swatch="red"),
              nk.rbox("wb_band", (0.4, 0.206, 0.018), loc=(0, 0, 0.1), swatch="wood", radius=0.004, segments=1),
              nk.rbox("wb_clasp", (0.05, 0.016, 0.045), loc=(-0.08, -0.105, 0.086), swatch="gold", radius=0.005, segments=1)]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
