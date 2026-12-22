"""B24 The Intern's coffee tray: a carton with four cups, one already leaning. Held by an NPC, seen from 1 to 6 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CoffeeTray",
    "brief": "The Intern's coffee tray: a carton with four cups, one already leaning. Held by an NPC, seen from 1 to 6 m.",
    "category": "prop",
    "dims_m": (0.30, 0.26, 0.16),
    "tris": (150, 700),
    "swatches": ["wood", "offwhite", "coral", "mint", "charcoal"],
    "silhouette": "flat tray with four lidded cups, one tilted",
    "parts": {
        "primary": "tray, four cups",
        "secondary": "lids, coloured sleeves, tray rim",
    },
    "materials": "wood-brown carton, offwhite cups, coral and mint sleeves, charcoal lids",
    "collision": "none",
}


def _cup(i, x, y, lean):
    sw = ("coral", "mint", "mint", "coral")[i]
    parts = [
        nk.cone(f"ct_cup{i}", 0.032, 0.042, 0.115, verts=10, swatch="offwhite"),
        nk.cone(f"ct_sleeve{i}", 0.0375, 0.0425, 0.045, loc=(0, 0, 0.04), verts=10, swatch=sw),
        nk.cylinder(f"ct_lid{i}", 0.045, 0.016, loc=(0, 0, 0.112), verts=10, swatch="charcoal"),
    ]
    for o in parts:
        nk.place(o, tuple(o.location))  # bake the height first, so the cup leans as one piece
        o.rotation_euler = (0, math.radians(lean), 0)
        nk.apply_transforms(o)
        nk.place(o, (x, y, 0.028))
    return parts


def blockout():
    out = [nk.box("ct_tray", (0.30, 0.26, 0.03), loc=(0, 0, 0), swatch="wood", bevel=0.008)]
    for i, (x, y) in enumerate(((-0.075, -0.06), (0.075, -0.06), (-0.075, 0.06), (0.075, 0.06))):
        out += _cup(i, x, y, 14 if i == 1 else 0)
    return out


def detail(parts):
    parts += [
        nk.box("ct_rim_f", (0.29, 0.012, 0.045), loc=(0, -0.122, 0.0), swatch="wood"),
        nk.box("ct_rim_b", (0.29, 0.012, 0.045), loc=(0, 0.122, 0.0), swatch="wood"),
        nk.box("ct_mid", (0.012, 0.22, 0.05), loc=(0, 0, 0.0), swatch="wood"),
    ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
