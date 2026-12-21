"""B23 A recycling box overflowing with crumpled misprints. Ammo for paper basketball. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_RecycleBox",
    "brief": "A recycling box overflowing with crumpled misprints. Ammo for paper basketball.",
    "category": "prop",
    "dims_m": (0.56, 0.46, 0.6),
    "tris": (200, 1100),
    "swatches": ['blue', 'navy', 'white', 'offwhite'],
    "silhouette": "blue crate with a heap of paper balls on top",
    "parts": {
        "primary": "crate walls, rim, paper heap",
        "secondary": "label, handles, loose balls",
    },
    "materials": "blue plastic, white paper",
    "collision": "box",
}


def blockout():
    return [
        nk.rbox("rb_box", (0.5, 0.4, 0.4), swatch="blue", radius=0.03, segments=1),
        nk.box("rb_rim", (0.56, 0.46, 0.05), loc=(0, 0, 0.38), swatch="navy"),
        nk.box("rb_fill", (0.46, 0.36, 0.02), loc=(0, 0, 0.425), swatch="offwhite"),
    ]


def detail(parts):
    for i, (x, y, z, r) in enumerate(((-0.14, -0.08, 0.47, 0.075), (0.03, -0.1, 0.46, 0.07), (0.16, -0.04, 0.47, 0.075), (-0.08, 0.08, 0.47, 0.075), (0.09, 0.09, 0.47, 0.075), (0.01, 0.0, 0.53, 0.07))):
        parts.append(nk.sphere(f"rb_ball{i}", r, loc=(x, y, z), swatch="white" if i % 2 else "offwhite", segments=6, rings=4))
    parts.append(nk.box("rb_label", (0.24, 0.012, 0.16), loc=(0, -0.203, 0.12), swatch="white"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
