"""B05 The World's Okayest Boss mug, twice the size of anyone else's. The words are added in Godot. Seen from 1.5 to 4 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_BossMug",
    "brief": "The World's Okayest Boss mug, twice the size of anyone else's. The words are added in Godot. Seen from 1.5 to 4 m.",
    "category": "prop",
    "dims_m": (0.17, 0.13, 0.15),
    "tris": (80, 300),
    "swatches": ["offwhite", "navy", "wood"],
    "silhouette": "oversized mug with a chunky handle",
    "parts": {
        "primary": "body, handle",
        "secondary": "coffee, navy band",
    },
    "materials": "offwhite body, navy band, wood coffee",
    "collision": "none",
}


def blockout():
    return [
        nk.lathe("bm_body", [(0.058, 0), (0.065, 0.012), (0.065, 0.15), (0.055, 0.15), (0.055, 0.128), (0, 0.128)], verts=12, swatch="offwhite"),
        nk.extrude("bm_handle", [(0.055, 0.03), (0.095, 0.03), (0.11, 0.05), (0.11, 0.10), (0.095, 0.12), (0.055, 0.12), (0.055, 0.10), (0.086, 0.10), (0.086, 0.05), (0.055, 0.05)], 0.026, swatch="navy"),
    ]


def detail(parts):
    nk.paint(parts[0], "wood", lambda c, n: n.z > 0.9 and c.z < 0.14)
    parts.append(nk.lathe("bm_band", [(0.0665, 0.012), (0.0665, 0.028)], verts=12, swatch="navy"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
