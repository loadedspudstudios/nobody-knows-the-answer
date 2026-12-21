"""P18-15 A folded desk placard for the empty fifth desk. The words OUT FOR LUNCH are added in Godot. Read from 0.8 to 5 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_LunchPlacard",
    "brief": "A folded desk placard for the empty fifth desk. The words OUT FOR LUNCH are added in Godot. Read from 0.8 to 5 m.",
    "category": "prop",
    "dims_m": (0.46, 0.24, 0.27),
    "tris": (60, 400),
    "swatches": ["mustard", "offwhite", "charcoal", "beige", "coral", "plant"],
    "silhouette": "fat tent card with half a sandwich leaning on it",
    "parts": {
        "primary": "two leaning cards, sandwich",
        "secondary": "dark border, bread, lettuce, ham",
    },
    "materials": "offwhite face in a mustard border, beige bread",
    "collision": "box",
}


def blockout():
    return [
        nk.extrude("lp_tent", [(-0.09, 0), (-0.075, 0), (0.0, 0.245), (0.075, 0), (0.09, 0), (0.008, 0.27), (-0.008, 0.27)], 0.42, loc=(-0.02, 0.03, 0), swatch="mustard", axis="X"),
        nk.extrude("lp_bread0", [(0, 0), (0.12, 0), (0, 0.12)], 0.022, loc=(0.085, -0.108, 0), swatch="beige", bevel=0.004),
    ]


def detail(parts):
    # The face plate lies on the sloped front (18 degrees off vertical), 4 mm proud.
    lean = math.atan2(0.082, 0.27)
    face = nk.box("lp_face", (0.38, 0.006, 0.225), loc=(0, 0, -0.1125), swatch="offwhite")
    face.rotation_euler = (-lean, 0, 0)
    nk.apply_transforms(face)
    parts.append(nk.place(face, (-0.02, 0.03 - 0.0525, 0.138)))
    for i, (sw, t) in enumerate((("plant", 0.008), ("coral", 0.012), ("beige", 0.022))):
        y = (-0.093, -0.083, -0.066)[i]
        k = 0.128 if sw == "plant" else 0.12
        parts.append(nk.extrude(f"lp_fill{i}", [(0, 0), (k, 0), (0, k)], t, loc=(0.085, y, 0), swatch=sw))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
