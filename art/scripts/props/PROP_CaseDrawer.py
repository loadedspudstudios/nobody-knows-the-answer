"""A03 A deep case-file drawer that slides out of the central island. Two rows of three, looked down into from 1 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CaseDrawer",
    "brief": "A deep case-file drawer that slides out of the central island. Two rows of three, looked down into from 1 m.",
    "category": "furniture",
    "dims_m": (0.86, 0.67, 0.325),
    "tris": (80, 500),
    "swatches": ["wood", "darkwood", "gold", "offwhite", "black", "cream"],
    "silhouette": "open-topped drawer with a big label card and a brass pull",
    "parts": {
        "primary": "front panel, box, folder shelf",
        "secondary": "label card with brass frame, brass pull, inner trim",
    },
    "materials": "wood front, darkwood box, black shelf, gold hardware",
    "collision": "custom boxes in Godot",
}


def blockout():
    return [
        nk.box("cd_front", (0.86, 0.04, 0.325), loc=(0, -0.30, 0), swatch="wood", bevel=0.008),
        nk.box("cd_box", (0.80, 0.60, 0.215), loc=(0, 0.02, 0.01), swatch="darkwood"),
    ]


def detail(parts):
    for s in (-1, 1):
        parts.append(nk.box(f"cd_side{s}", (0.02, 0.60, 0.08), loc=(0.39 * s, 0.02, 0.225), swatch="darkwood"))
    parts += [
        nk.box("cd_back", (0.76, 0.02, 0.08), loc=(0, 0.31, 0.225), swatch="darkwood"),
        nk.box("cd_shelf", (0.755, 0.575, 0.006), loc=(0, 0.01, 0.223), swatch="black"),
        nk.box("cd_frame", (0.40, 0.012, 0.15), loc=(-0.12, -0.325, 0.145), swatch="gold", bevel=0.004),
        nk.box("cd_card", (0.36, 0.008, 0.11), loc=(-0.12, -0.333, 0.165), swatch="offwhite"),
        nk.rbox("cd_pull", (0.26, 0.022, 0.028), loc=(0, -0.342, 0.07), swatch="gold", radius=0.008, segments=1),
    ]
    for s in (-1, 1):
        parts.append(nk.box(f"cd_post{s}", (0.022, 0.03, 0.022), loc=(0.10 * s, -0.328, 0.073), swatch="gold"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
