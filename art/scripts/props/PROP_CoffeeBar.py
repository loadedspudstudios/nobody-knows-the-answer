"""B23 A coffee counter with a proper espresso machine, cups and syrups. Supervisor coffee orders, seen from 0.6 to 6 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CoffeeBar",
    "brief": "A coffee counter with a proper espresso machine, cups and syrups. Supervisor coffee orders, seen from 0.6 to 6 m.",
    "category": "furniture",
    "dims_m": (1.9, 0.66, 1.55),
    "tris": (300, 1600),
    "swatches": ['darkwood', 'wood', 'offwhite', 'steel', 'charcoal', 'coral', 'mustard', 'mint', 'red', 'cream', 'black', 'plant'],
    "silhouette": "wooden counter with a shiny machine in the middle and a row of bottles",
    "parts": {
        "primary": "counter, top, machine body, hood",
        "secondary": "2 spouts, 3 cup stacks, 3 syrup bottles, drip tray, panels",
    },
    "materials": "dark wood counter, steel machine, coloured syrups",
    "collision": "box",
}


def blockout():
    return [
        nk.box("cb_counter", (1.8, 0.58, 0.88), loc=(0, 0.02, 0), swatch="darkwood"),
        nk.rbox("cb_top", (1.9, 0.66, 0.06), loc=(0, 0, 0.88), swatch="wood", radius=0.02, segments=1),
        nk.rbox("cb_body", (0.62, 0.3, 0.5), loc=(0, 0.12, 0.94), swatch="steel", radius=0.03, segments=1),
        nk.rbox("cb_hood", (0.66, 0.46, 0.16), loc=(0, 0.04, 1.39), swatch="red", radius=0.04, segments=1),
    ]


def detail(parts):
    parts.append(nk.box("cb_drip", (0.5, 0.2, 0.04), loc=(0, -0.12, 0.94), swatch="charcoal"))
    for x in (-0.14, 0.14):
        parts += [nk.lathe(f"cb_spout{x}", [(0, 0), (0.02, 0), (0.045, 0.05), (0.045, 0.09), (0, 0.09)], loc=(x, -0.11, 1.3), verts=8, swatch="black"),
                  nk.box(f"cb_pf{x}", (0.03, 0.16, 0.03), loc=(x, -0.2, 1.33), swatch="black")]
    for i, (x, r, h, sw) in enumerate(((-0.78, 0.045, 0.07, "offwhite"), (-0.62, 0.055, 0.1, "mint"), (-0.45, 0.065, 0.13, "coral"))):
        for k in range(3 - i % 2):
            parts.append(nk.lathe(f"cb_cup{i}{k}", [(0, 0), (r * 0.75, 0), (r, h), (0, h)], loc=(x, 0.0, 0.94 + k * h * 0.6), verts=10, swatch=sw))
    for i, sw in enumerate(("mustard", "plant", "coral")):
        parts.append(nk.lathe(f"cb_syr{i}", [(0, 0), (0.04, 0), (0.04, 0.17), (0.015, 0.21), (0.015, 0.26), (0, 0.26)], loc=(0.48 + i * 0.13, 0.08, 0.94), verts=8, swatch=sw))
    for x in (-0.6, 0.0, 0.6):
        parts.append(nk.box(f"cb_panel{x}", (0.5, 0.02, 0.62), loc=(x, -0.275, 0.14), swatch="cream"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
