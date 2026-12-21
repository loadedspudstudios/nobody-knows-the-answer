"""B23 A bag of evidence-flavoured crisps from the vending machine. Throwable. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_SnackChips",
    "brief": "A bag of evidence-flavoured crisps from the vending machine. Throwable.",
    "category": "prop",
    "dims_m": (0.18, 0.07, 0.24),
    "tris": (20, 200),
    "swatches": ['coral', 'mustard', 'offwhite'],
    "silhouette": "puffy bag with crimped ends",
    "parts": {
        "primary": "bag",
        "secondary": "crimps, label",
    },
    "materials": "coral bag, mustard label",
    "collision": "box",
}


def blockout():
    return [nk.rbox("ch_bag", (0.17, 0.07, 0.2), loc=(0, 0, 0.02), swatch="coral", radius=0.03, segments=1)]


def detail(parts):
    parts += [nk.box("ch_top", (0.18, 0.012, 0.025), loc=(0, 0, 0.215), swatch="mustard"), nk.box("ch_bot", (0.18, 0.012, 0.025), swatch="mustard"),
              nk.box("ch_lab", (0.11, 0.074, 0.08), loc=(0, 0, 0.08), swatch="offwhite")]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
