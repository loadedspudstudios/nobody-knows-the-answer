"""B23 A can of fizzy coffee from the vending machine. Throwable. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_SnackCan",
    "brief": "A can of fizzy coffee from the vending machine. Throwable.",
    "category": "prop",
    "dims_m": (0.07, 0.07, 0.13),
    "tris": (30, 250),
    "swatches": ['mint', 'steel', 'darkwood'],
    "silhouette": "small can",
    "parts": {
        "primary": "can",
        "secondary": "rims, band",
    },
    "materials": "mint can, dark band",
    "collision": "box",
}


def blockout():
    return [nk.lathe("can_body", [(0, 0), (0.027, 0), (0.034, 0.012), (0.034, 0.115), (0.027, 0.13), (0, 0.13)], verts=10, swatch="mint")]


def detail(parts):
    nk.paint(parts[0], "steel", lambda c, n: abs(n.z) > 0.4)
    parts.append(nk.lathe("can_band", [(0.0345, 0.045), (0.0355, 0.045), (0.0355, 0.08), (0.0345, 0.08)], verts=10, swatch="darkwood"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
