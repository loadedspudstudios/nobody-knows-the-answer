"""A03 Central case island: dark wood counter, lighter top, three drawer bays on the front. Seen from 0.5 to 8 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Island",
    "brief": "Central case island: dark wood counter, lighter top, three drawer bays on the front. Seen from 0.5 to 8 m.",
    "category": "furniture",
    "dims_m": (3.0, 1.4, 0.95),
    "tris": (100, 900),
    "swatches": ["black", "darkwood", "wood"],
    "silhouette": "long counter with an overhanging top",
    "parts": {
        "primary": "kick plate, body, top",
        "secondary": "dark drawer bays in front, wood panels behind, end panels, corner posts",
    },
    "materials": "darkwood body, wood top and panels, black bays",
    "collision": "box",
}


def blockout():
    return [
        nk.box("is_kick", (2.84, 1.24, 0.08), swatch="black"),
        nk.box("is_body", (2.9, 1.3, 0.85), loc=(0, 0, 0.05), swatch="darkwood", bevel=0.02),
        nk.box("is_top", (3.0, 1.4, 0.06), loc=(0, 0, 0.89), swatch="wood", bevel=0.015),
    ]


def detail(parts):
    for x in (-0.95, 0.0, 0.95):
        parts.append(nk.box(f"is_bay{x}", (0.88, 0.012, 0.68), loc=(x, -0.65, 0.12), swatch="black"))  # PROP_CaseDrawer closes over it
        parts.append(nk.box(f"is_panel{x}", (0.86, 0.02, 0.62), loc=(x, 0.66, 0.15), swatch="wood", bevel=0.005))
    for s in (-1, 1):
        parts.append(nk.box(f"is_end{s}", (0.02, 1.0, 0.62), loc=(1.46 * s, 0, 0.15), swatch="wood", bevel=0.005))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
