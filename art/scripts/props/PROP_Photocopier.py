"""B23 An office photocopier sturdy enough to sit on. Break Room selfies, seen from 0.6 to 6 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Photocopier",
    "brief": "An office photocopier sturdy enough to sit on. Break Room selfies, seen from 0.6 to 6 m.",
    "category": "furniture",
    "dims_m": (1.02, 0.7, 1.0),
    "tris": (200, 1200),
    "swatches": ['offwhite', 'steel', 'charcoal', 'sky', 'coral', 'plant', 'white', 'cream', 'black'],
    "silhouette": "waist-high box, glass top with the lid folded up behind, paper tray sticking out on the left",
    "parts": {
        "primary": "body, top deck, glass, raised lid",
        "secondary": "2 paper drawers with handles, control panel, buttons, output tray, feet",
    },
    "materials": "off-white body, charcoal deck, sky glass",
    "collision": "box",
}


def blockout():
    return [
        nk.rbox("pc_body", (0.8, 0.62, 0.74), loc=(0.1, 0.0, 0.05), swatch="offwhite", radius=0.03, segments=1),
        nk.rbox("pc_deck", (0.84, 0.66, 0.13), loc=(0.1, 0.0, 0.79), swatch="charcoal", radius=0.02, segments=1),
        nk.box("pc_glass", (0.5, 0.42, 0.012), loc=(0.02, 0.03, 0.918), swatch="sky"),
        nk.rbox("pc_lid", (0.6, 0.05, 0.1), loc=(0.02, 0.32, 0.9), swatch="offwhite", radius=0.015, segments=1),
    ]


def detail(parts):
    for i, z in enumerate((0.12, 0.33)):
        parts += [nk.box(f"pc_draw{i}", (0.7, 0.02, 0.18), loc=(0.1, -0.315, z), swatch="cream"),
                  nk.box(f"pc_hand{i}", (0.24, 0.025, 0.03), loc=(0.1, -0.33, z + 0.12), swatch="steel")]
    parts += [nk.box("pc_slot", (0.02, 0.4, 0.05), loc=(-0.305, 0, 0.6), swatch="black"),
              nk.box("pc_tray", (0.2, 0.42, 0.02), loc=(-0.4, 0, 0.56), swatch="steel"),
              nk.box("pc_traylip", (0.02, 0.42, 0.06), loc=(-0.5, 0, 0.56), swatch="steel"),
              nk.box("pc_sheet", (0.16, 0.3, 0.012), loc=(-0.4, 0, 0.582), swatch="white"),
              nk.box("pc_panel", (0.16, 0.4, 0.02), loc=(0.42, -0.05, 0.92), swatch="steel"),
              nk.box("pc_lcd", (0.1, 0.1, 0.012), loc=(0.42, 0.06, 0.94), swatch="sky"),
              nk.cylinder("pc_go", 0.03, 0.018, loc=(0.42, -0.17, 0.94), verts=10, swatch="plant"),
              nk.cylinder("pc_stop", 0.018, 0.018, loc=(0.42, -0.09, 0.94), verts=8, swatch="coral")]
    for x in (-0.22, 0.42):
        for y in (-0.24, 0.24):
            parts.append(nk.cylinder(f"pc_foot{x}{y}", 0.03, 0.06, loc=(x, y, 0), verts=8, swatch="black"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
