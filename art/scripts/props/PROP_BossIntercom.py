"""B05 The Supervisor's desk intercom: gooseneck microphone and one very worn red button. Seen from 1.5 to 5 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_BossIntercom",
    "brief": "The Supervisor's desk intercom: gooseneck microphone and one very worn red button. Seen from 1.5 to 5 m.",
    "category": "prop",
    "dims_m": (0.3, 0.22, 0.36),
    "tris": (120, 500),
    "swatches": ["charcoal", "black", "offwhite", "red", "steel", "mustard"],
    "silhouette": "wedge box with a bent microphone stalk",
    "parts": {
        "primary": "wedge body, stalk, microphone head",
        "secondary": "speaker slots, red button, two small buttons, foam band",
    },
    "materials": "charcoal body, offwhite speaker, red button",
    "collision": "none",
}


def blockout():
    wedge = [(-0.11, 0), (0.11, 0), (0.11, 0.10), (0.09, 0.105), (-0.11, 0.035)]
    return [
        nk.extrude("bi_body", wedge, 0.30, swatch="charcoal", bevel=0.006, axis="X"),
        nk.cylinder("bi_stalk", 0.011, 0.20, loc=(-0.10, 0.075, 0.095), verts=6, swatch="steel"),
        nk.sphere("bi_mic", 0.034, loc=(-0.10, 0.02, 0.325), swatch="black", segments=8, rings=6),
    ]


def detail(parts):
    neck = nk.cylinder("bi_neck", 0.010, 0.07, loc=(0, 0, -0.035), verts=6, swatch="steel")
    neck.rotation_euler = (math.radians(55), 0, 0)
    nk.apply_transforms(neck)
    parts.append(nk.place(neck, (-0.10, 0.05, 0.31)))
    tilt = math.atan2(0.07, 0.20)
    def on_face(o, x, y):
        o.rotation_euler = (tilt, 0, 0)
        nk.apply_transforms(o)
        return nk.place(o, (x, y, 0.035 + (y + 0.11) * math.tan(tilt)))
    parts.append(on_face(nk.box("bi_grille", (0.10, 0.11, 0.012), loc=(0, 0, -0.004), swatch="offwhite"), 0.075, 0.0))
    for i in range(3):
        parts.append(on_face(nk.box(f"bi_slot{i}", (0.08, 0.012, 0.016), loc=(0, 0, -0.004), swatch="black"), 0.075, -0.03 + i * 0.03))
    parts.append(on_face(nk.cylinder("bi_red", 0.026, 0.024, loc=(0, 0, -0.004), verts=10, swatch="red"), -0.03, -0.045))
    parts.append(on_face(nk.box("bi_b0", (0.024, 0.02, 0.014), loc=(0, 0, -0.004), swatch="mustard"), -0.045, 0.02))
    parts.append(on_face(nk.box("bi_b1", (0.024, 0.02, 0.014), loc=(0, 0, -0.004), swatch="offwhite"), -0.01, 0.02))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
