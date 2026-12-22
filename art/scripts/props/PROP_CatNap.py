"""B33 Deadline, the office cat: loafing on top of the filing cabinets, eyes shut. Faces -Y."""
import nkta_helpers as nk
import cat_parts as cat

PLAN = {
    "name": "PROP_CatNap",
    "brief": "Deadline, the office cat, asleep in a loaf on top of the filing cabinets. Seen from 1 to 6 m, from slightly below.",
    "category": "prop",
    "dims_m": (0.30, 0.50, 0.30),
    "tris": (250, 900),
    "swatches": ["hair_ginger", "hair_brown", "cream", "coral", "gold", "black", "navy"],
    "silhouette": "round loaf with two pointed ears",
    "parts": {
        "primary": "loaf body, head, wrapped tail",
        "secondary": "muzzle, ears, shut eyes, stripes, two paws, collar with a bell",
    },
    "materials": "same as PROP_CatStand",
    "collision": "none",
}


def blockout():
    return [
        nk.rbox("cat_body", (0.25, 0.36, 0.185), loc=(0, 0.07, 0), swatch=cat.FUR, radius=0.06, segments=2),
        nk.flat("cat_tail", [(0.05, 0.215), (0.105, 0.225), (0.15, 0.17), (0.165, 0.06), (0.15, -0.06), (0.115, -0.115), (0.09, -0.09), (0.11, -0.04), (0.11, 0.17)], 0.05, loc=(0, 0, 0.004), swatch=cat.FUR),
    ]


def detail(parts):
    nk.paint(parts[1], cat.STRIPE, lambda c, n: c.y < -0.05)
    for s in (-1, 1):
        parts.append(nk.rbox(f"cat_paw{s}", (0.062, 0.09, 0.042), loc=(0.04 * s, -0.135, 0.002), swatch=cat.BELLY, radius=0.014, segments=1))
    return parts + cat.head((0, -0.13, 0.075), eyes_open=False) + cat.collar((0, -0.06, 0.07), (0.17, 0.035, 0.125)) + cat.stripes([0.03, 0.105, 0.18], 0.155, 0.191, 0.03)


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
