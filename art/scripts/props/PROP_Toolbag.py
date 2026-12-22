"""B24 The IT Technician's open toolbag with a screwdriver, pliers and a coil of cable. Seen from 1 to 5 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Toolbag",
    "brief": "The IT Technician's open toolbag with a screwdriver, pliers and a coil of cable. Seen from 1 to 5 m.",
    "category": "prop",
    "dims_m": (0.42, 0.28, 0.37),
    "tris": (150, 700),
    "swatches": ["navy", "black", "mustard", "red", "steel", "blue", "wood"],
    "silhouette": "soft bag with an arched handle and tools poking out",
    "parts": {
        "primary": "bag body, handle arch",
        "secondary": "pockets, mouth, screwdriver, pliers, cable coil, straps",
    },
    "materials": "navy canvas, black base and mouth, mustard straps, red and blue tool grips",
    "collision": "box",
}


def blockout():
    return [
        nk.extrude("tb_body", [(-0.12, 0.02), (0.12, 0.02), (0.10, 0.22), (-0.10, 0.22)], 0.40, swatch="navy", bevel=0.018, axis="X"),
        nk.box("tb_base", (0.42, 0.26, 0.035), loc=(0, 0, 0), swatch="black", bevel=0.008),
        nk.box("tb_mouth", (0.35, 0.15, 0.02), loc=(0, 0, 0.21), swatch="black"),
    ]


def detail(parts):
    for s in (-1, 1):
        parts += [nk.box(f"tb_strap{s}", (0.03, 0.25, 0.17), loc=(0.12 * s, 0, 0.03), swatch="mustard"),
                  nk.box(f"tb_post{s}", (0.02, 0.02, 0.16), loc=(0.17 * s, 0, 0.20), swatch="black")]
    parts += [
        nk.box("tb_pocket", (0.17, 0.03, 0.10), loc=(0, -0.118, 0.05), swatch="black", bevel=0.006),
        nk.cylinder("tb_grip", 0.017, 0.36, loc=(0, 0, 0.17), verts=8, swatch="black", rot=(0, math.radians(90), 0)),
        nk.cylinder("tb_screw", 0.019, 0.10, loc=(-0.07, 0.035, 0.22), verts=8, swatch="red"),
        nk.cylinder("tb_screw2", 0.016, 0.08, loc=(-0.02, 0.04, 0.22), verts=8, swatch="mustard"),
        nk.box("tb_pl1", (0.02, 0.022, 0.11), loc=(0.055, 0.03, 0.22), swatch="blue"),
        nk.box("tb_pl2", (0.02, 0.022, 0.095), loc=(0.085, 0.03, 0.22), swatch="blue"),
        nk.lathe("tb_coil", [(0.045, 0), (0.060, 0.008), (0.060, 0.022), (0.045, 0.030)], loc=(0.08, -0.13, 0.10), verts=12, swatch="steel", rot=(math.radians(90), 0, 0)),
    ]
    # the grip's centre sits at z = 0.35: move the arch up onto the posts
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
