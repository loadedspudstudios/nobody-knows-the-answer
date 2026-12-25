"""P33-17 The Lead's manual: thick, tabbed, and coming apart. Lies closed, its spine towards -X, top towards +Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CaseManual",
    "brief": "A fat old red manual with coloured tabs down its side, pages sticking out at odd angles, a rubber band round it and a coffee ring on the cover. Lies on the Lead's side of the island, seen from 0.8 m.",
    "category": "prop",
    "dims_m": (0.33, 0.37, 0.12),
    "tris": (150, 700),
    "swatches": ["red", "gold", "offwhite", "cream", "coral", "blue", "mustard", "plant", "charcoal", "darkwood"],
    "silhouette": "a book as thick as a brick with tabs and loose pages poking out",
    "parts": {
        "primary": "two covers, round spine, block of pages",
        "secondary": "eight tabs, four loose sheets, gold corners and title plate, rubber band, coffee ring, bookmark",
    },
    "materials": "red covers, offwhite pages, gold plate, tabs in the colours the screen uses",
    "collision": "none (desk clutter)",
}


def blockout():
    return [nk.rbox("cm_low", (0.27, 0.35, 0.012), (0, 0, 0), "red", 0.005, 1),
            nk.box("cm_pages", (0.24, 0.325, 0.082), loc=(0.004, 0, 0.012), swatch="offwhite"),
            nk.rbox("cm_top", (0.27, 0.35, 0.012), (0, 0, 0.094), "red", 0.005, 1),
            nk.extrude("cm_spine", [(-0.118, 0.0), (-0.118, 0.106), (-0.138, 0.098), (-0.15, 0.076), (-0.154, 0.053), (-0.15, 0.03), (-0.138, 0.008)], 0.35, swatch="red", bevel=0.003)]


def detail(parts):
    for i, c in enumerate(["coral", "blue", "mustard", "plant", "coral", "blue", "mustard"]):
        parts.append(nk.rbox(f"cm_tab{i}", (0.05, 0.036, 0.006), (0.135, 0.13 - i * 0.043, 0.082 - i * 0.0095), c, 0.002, 1))
    for i, (x, y, z, yaw) in enumerate([(0.03, -0.03, 0.078, 0.10), (0.0, -0.034, 0.05, -0.07), (0.018, 0.03, 0.064, -0.09), (0.02, 0.028, 0.03, 0.06)]):
        s = nk.box(f"cm_loose{i}", (0.21, 0.3, 0.0025), swatch="cream")
        s.rotation_euler = (0, 0, yaw)
        parts.append(nk.place(s, (x, y, z)))
    parts += [nk.rbox("cm_plate", (0.15, 0.06, 0.004), (0.0, 0.085, 0.105), "gold", 0.0015, 1),
              nk.box("cm_word0", (0.115, 0.012, 0.002), loc=(0.0, 0.097, 0.1085), swatch="darkwood"),
              nk.box("cm_word1", (0.075, 0.009, 0.002), loc=(0.0, 0.074, 0.1085), swatch="darkwood"),
              nk.torus("cm_ring", 0.036, 0.0035, loc=(0.055, -0.095, 0.1055), swatch="darkwood", arc=(20, 330), verts=16, sides=4),
              nk.box("cm_band", (0.276, 0.009, 0.0035), loc=(0, -0.03, 0.1055), swatch="charcoal"),
              nk.box("cm_bandr", (0.004, 0.009, 0.108), loc=(0.136, -0.03, 0.0), swatch="charcoal"),
              nk.box("cm_mark", (0.018, 0.05, 0.002), loc=(-0.05, -0.19, 0.092), swatch="blue")]
    for x in (0.118,):
        for y in (-0.158, 0.158):
            parts.append(nk.rbox(f"cm_corner{y}", (0.036, 0.036, 0.016), (x, y, 0.0925), "gold", 0.003, 1))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
