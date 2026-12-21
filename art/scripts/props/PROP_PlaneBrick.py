"""B23 The Brick: a paper plane folded by someone with no patience. Flies like one. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_PlaneBrick",
    "brief": "The Brick: a paper plane folded by someone with no patience. Flies like one.",
    "category": "prop",
    "dims_m": (0.16, 0.2, 0.07),
    "tris": (10, 300),
    "swatches": ['white', 'offwhite', 'mustard'],
    "silhouette": "a chunky folded wad with stub wings",
    "parts": {
        "primary": "fat body, stub wings",
        "secondary": "mustard tape holding it together",
    },
    "materials": "white paper, mustard tape",
    "collision": "none",
}


def blockout():
    return [nk.box("pb_body", (0.08, 0.2, 0.055), swatch="offwhite", bevel=0.012),
            nk.flat("pb_wing", [(-0.08, -0.03), (0.08, -0.03), (0.08, 0.09), (-0.08, 0.09)], 0.008, loc=(0, 0, 0.055), swatch="white")]


def detail(parts):
    parts.append(nk.box("pb_tape", (0.086, 0.035, 0.072), loc=(0, -0.045, 0), swatch="mustard"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
