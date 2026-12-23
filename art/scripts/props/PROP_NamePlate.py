"""P28-09 The nameplate that turns a desk into your desk. The name is a Label3D on the front. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_NamePlate",
    "brief": "A wedge-shaped wooden desk nameplate with a gold front, wide enough for a 16-letter name, standing where the plain role plate was, with a small brass bell push on top to call your things back.",
    "category": "prop",
    "dims_m": (0.42, 0.062, 0.075),
    "tris": (60, 400),
    "swatches": ["darkwood", "gold", "coral", "charcoal"],
    "silhouette": "a long low wedge with a button on top",
    "parts": {
        "primary": "wedge, gold plate",
        "secondary": "rim, bell push",
    },
    "materials": "dark wood wedge, gold face, coral button",
    "collision": "box (NamePlate)",
}

def blockout():
    return [
        nk.extrude("np_wedge", [(-0.031, 0), (0.031, 0), (0.017, 0.058), (0.003, 0.058)], 0.42, axis="X", swatch="darkwood", bevel=0.003),
        nk.extrude("np_plate", [(-0.0315, 0.006), (-0.0275, 0.004), (-0.0005, 0.050), (-0.0045, 0.052)], 0.355, axis="X", swatch="gold"),
    ]


def detail(parts):
    parts += [
        nk.cylinder("np_ring", 0.011, 0.006, loc=(0.192, 0.010, 0.057), verts=12, swatch="charcoal"),
        nk.sphere("np_button", 0.009, loc=(0.192, 0.010, 0.066), swatch="coral", segments=10, rings=6),
    ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
