"""B24 The Janitor's mop cart: yellow wringer bucket on castors with an upright mop. Seen from 1 to 10 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_MopCart",
    "brief": "The Janitor's mop cart: a yellow wringer bucket on castors with an upright mop. Seen from 1 to 10 m.",
    "category": "prop",
    "dims_m": (0.46, 0.72, 1.36),
    "tris": (250, 1200),
    "swatches": ["mustard", "charcoal", "black", "wood", "offwhite", "blue", "steel", "red"],
    "silhouette": "tub on wheels with a tall mop handle leaning out of it",
    "parts": {
        "primary": "tapered tub, wringer, mop handle, mop head",
        "secondary": "castors, push bar, water, spray bottle, warning panel",
    },
    "materials": "mustard tub, charcoal wringer, wood handle, offwhite mop strings, blue water",
    "collision": "box",
}


def blockout():
    tub = nk.extrude("mc_tub", [(-0.28, 0.0), (0.28, 0.0), (0.34, 0.36), (-0.34, 0.36)], 0.40, loc=(0, 0, 0.09), swatch="mustard", bevel=0.015, axis="X")
    return [
        tub,
        nk.box("mc_wringer", (0.34, 0.20, 0.17), loc=(0, 0.20, 0.42), swatch="charcoal", bevel=0.012),
        nk.cylinder("mc_handle", 0.014, 1.06, loc=(0.05, -0.10, 0.28), verts=8, swatch="wood"),
        nk.cone("mc_head", 0.10, 0.045, 0.16, loc=(0.05, -0.10, 0.40), verts=10, swatch="offwhite"),
    ]


def detail(parts):
    parts += [
        nk.box("mc_rim", (0.44, 0.70, 0.03), loc=(0, 0, 0.44), swatch="mustard", bevel=0.008),
        nk.box("mc_water", (0.34, 0.40, 0.012), loc=(0, -0.11, 0.464), swatch="blue"),
        nk.box("mc_panel", (0.018, 0.24, 0.16), loc=(0.212, -0.02, 0.20), swatch="offwhite"),
        nk.box("mc_mark", (0.012, 0.035, 0.09), loc=(0.222, -0.02, 0.255), swatch="red"),
        nk.box("mc_dot", (0.012, 0.035, 0.03), loc=(0.222, -0.02, 0.215), swatch="red"),
        nk.cylinder("mc_cap", 0.018, 0.05, loc=(0.05, -0.10, 1.31), verts=8, swatch="red"),
        nk.cylinder("mc_clamp", 0.05, 0.05, loc=(0.05, -0.10, 0.54), verts=10, swatch="charcoal"),
        nk.cylinder("mc_bottle", 0.035, 0.13, loc=(-0.13, 0.20, 0.585), verts=8, swatch="blue"),
        nk.box("mc_trigger", (0.03, 0.08, 0.04), loc=(-0.13, 0.185, 0.715), swatch="offwhite"),
    ]
    for s in (-1, 1):
        parts.append(nk.cylinder(f"mc_post{s}", 0.012, 0.50, loc=(0.17 * s, 0.325, 0.40), verts=6, swatch="steel"))
        for t in (-1, 1):
            parts += [nk.cylinder(f"mc_wheel{s}{t}", 0.045, 0.035, loc=(0.15 * s, 0.24 * t, 0.0275), verts=10, swatch="black", rot=(0, math.radians(90), 0)),
                      nk.box(f"mc_fork{s}{t}", (0.055, 0.03, 0.055), loc=(0.15 * s, 0.24 * t, 0.055), swatch="steel")]
    parts.append(nk.cylinder("mc_bar", 0.016, 0.38, loc=(0, 0.325, 0.71), verts=8, swatch="charcoal", rot=(0, math.radians(90), 0)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
