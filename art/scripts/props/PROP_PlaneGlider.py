"""B23 A wide paper glider. Thrown in the Break Room, seen from 0.4 to 14 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_PlaneGlider",
    "brief": "A wide paper glider. Thrown in the Break Room, seen from 0.4 to 14 m.",
    "category": "prop",
    "dims_m": (0.36, 0.24, 0.052),
    "tris": (10, 200),
    "swatches": ['white', 'offwhite', 'blue'],
    "silhouette": "wide straight wings, blunt nose",
    "parts": {
        "primary": "broad wings, keel",
        "secondary": "blue wing tips",
    },
    "materials": "white paper, blue tips",
    "collision": "none",
}

def _plane(name, outline, fold, stripe):
    """Flat wings plus a keel under them, nose toward -Y."""
    parts = [nk.flat(name + "_wing", outline, 0.006, loc=(0, 0, 0.045), swatch="white"),
             nk.extrude(name + "_keel", fold, 0.012, axis="X", swatch="offwhite")]
    return parts


def blockout():
    return _plane("pg", [(-0.03, -0.12), (0.03, -0.12), (0.18, 0.02), (0.18, 0.12), (-0.18, 0.12), (-0.18, 0.02)], [(-0.12, 0.044), (-0.05, 0.012), (0.12, 0.0), (0.12, 0.044)], "blue")


def detail(parts):
    for s in (-1, 1):
        tip = [(0.175 * s, 0.025), (0.175 * s, 0.115), (0.125 * s, 0.115), (0.125 * s, -0.02)]
        parts.append(nk.flat(f"pg_tip{s}", tip if s > 0 else list(reversed(tip)), 0.002, loc=(0, 0, 0.0505), swatch="blue"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
