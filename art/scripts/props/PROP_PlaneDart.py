"""B23 A sharp paper dart plane. Thrown in the Break Room, seen from 0.4 to 14 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_PlaneDart",
    "brief": "A sharp paper dart plane. Thrown in the Break Room, seen from 0.4 to 14 m.",
    "category": "prop",
    "dims_m": (0.17, 0.32, 0.052),
    "tris": (10, 200),
    "swatches": ['white', 'offwhite', 'coral'],
    "silhouette": "long thin arrowhead",
    "parts": {
        "primary": "delta wings, keel",
        "secondary": "coral stripe so it can be tracked in flight",
    },
    "materials": "white paper, coral stripe",
    "collision": "none",
}

def _plane(name, outline, fold, stripe):
    """Flat wings plus a keel under them, nose toward -Y."""
    parts = [nk.flat(name + "_wing", outline, 0.006, loc=(0, 0, 0.045), swatch="white"),
             nk.extrude(name + "_keel", fold, 0.012, axis="X", swatch="offwhite")]
    return parts


def blockout():
    return _plane("pd", [(0, -0.16), (0.085, 0.16), (-0.085, 0.16)], [(-0.16, 0.044), (0.16, 0.0), (0.16, 0.044)], "coral")


def detail(parts):
    parts.append(nk.flat("pd_stripe", [(0, -0.15), (0.02, 0.155), (-0.02, 0.155)], 0.002, loc=(0, 0, 0.0505), swatch="coral"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
