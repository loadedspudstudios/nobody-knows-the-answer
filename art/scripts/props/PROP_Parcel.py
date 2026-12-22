"""B24 The surprise delivery: a dented cardboard box, far too much tape, THIS WAY UP (it isn't). Carried by hand, 0.5 to 8 m. Faces -Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Parcel",
    "brief": "The surprise delivery: a cardboard box with too much tape and a FRAGILE label. Carried by hand, seen from 0.5 to 8 m.",
    "category": "prop",
    "dims_m": (0.46, 0.36, 0.32),
    "tris": (60, 400),
    "swatches": ["khaki", "wood", "offwhite", "red", "charcoal"],
    "silhouette": "chunky box with a tape cross and a label",
    "parts": {
        "primary": "box, lid flaps",
        "secondary": "tape cross, address label, red fragile strip, barcode",
    },
    "materials": "khaki card, wood tape, offwhite label, red strip",
    "collision": "box",
}


def blockout():
    return [
        nk.box("pa_box", (0.44, 0.34, 0.30), loc=(0, 0, 0), swatch="khaki", bevel=0.008),
        nk.box("pa_flapl", (0.225, 0.35, 0.012), loc=(-0.1165, 0, 0.297), swatch="khaki"),
        nk.box("pa_flapr", (0.225, 0.35, 0.012), loc=(0.1165, 0, 0.297), swatch="khaki"),
    ]


def detail(parts):
    parts += [
        nk.box("pa_tape_top", (0.07, 0.358, 0.012), loc=(0, 0, 0.303), swatch="wood"),
        nk.box("pa_tape_front", (0.07, 0.008, 0.14), loc=(0, -0.173, 0.17), swatch="wood"),
        nk.box("pa_tape_back", (0.07, 0.008, 0.14), loc=(0, 0.173, 0.17), swatch="wood"),
        nk.box("pa_tape_side", (0.456, 0.06, 0.012), loc=(0, 0.06, 0.301), swatch="wood"),
        nk.box("pa_label", (0.15, 0.008, 0.10), loc=(-0.12, -0.173, 0.04), swatch="offwhite"),
        nk.box("pa_code", (0.07, 0.006, 0.022), loc=(-0.10, -0.178, 0.055), swatch="charcoal"),
        nk.box("pa_name", (0.10, 0.006, 0.012), loc=(-0.12, -0.178, 0.105), swatch="charcoal"),
        nk.box("pa_fragile", (0.14, 0.008, 0.05), loc=(0.12, -0.173, 0.07), swatch="red"),
        nk.box("pa_frag2", (0.10, 0.006, 0.014), loc=(0.12, -0.178, 0.088), swatch="offwhite"),
    ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
