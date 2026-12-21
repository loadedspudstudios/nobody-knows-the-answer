"""B23 A chocolate bar of unknown age from the vending machine. Throwable. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_SnackBar",
    "brief": "A chocolate bar of unknown age from the vending machine. Throwable.",
    "category": "prop",
    "dims_m": (0.18, 0.06, 0.035),
    "tris": (20, 200),
    "swatches": ['navy', 'gold', 'offwhite'],
    "silhouette": "flat bar with foil ends",
    "parts": {
        "primary": "bar",
        "secondary": "foil ends, label",
    },
    "materials": "navy wrapper, gold foil",
    "collision": "box",
}


def blockout():
    return [nk.box("bar_body", (0.14, 0.06, 0.035), swatch="navy", bevel=0.006)]


def detail(parts):
    parts += [nk.box("bar_l", (0.02, 0.055, 0.008), loc=(-0.08, 0, 0.014), swatch="gold"), nk.box("bar_r", (0.02, 0.055, 0.008), loc=(0.08, 0, 0.014), swatch="gold"),
              nk.box("bar_lab", (0.08, 0.062, 0.02), loc=(0, 0, 0.016), swatch="offwhite")]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
