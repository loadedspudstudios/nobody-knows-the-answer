"""B23 A saggy three-seat break-room couch. Lounge centrepiece, seen from 1 to 8 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Couch",
    "brief": "A saggy three-seat break-room couch. Lounge centrepiece, seen from 1 to 8 m.",
    "category": "furniture",
    "dims_m": (2.1, 0.92, 0.86),
    "tris": (150, 900),
    "swatches": ['coral', 'darkwood', 'mustard', 'blue', 'cream'],
    "silhouette": "low wide couch, two fat arms, one crooked cushion",
    "parts": {
        "primary": "base, back, arms, 3 seat cushions",
        "secondary": "back cushions, feet, two throw cushions, a crumb patch",
    },
    "materials": "coral fabric, dark wood feet, mustard and blue throw cushions",
    "collision": "box",
}


def blockout():
    return [
        nk.rbox("co_base", (1.9, 0.78, 0.26), loc=(0, 0.03, 0.1), swatch="coral", radius=0.04, segments=1),
        nk.rbox("co_back", (1.94, 0.24, 0.66), loc=(0, 0.34, 0.18), swatch="coral", radius=0.08),
        nk.rbox("co_arm_l", (0.24, 0.88, 0.52), loc=(-0.93, 0, 0.1), swatch="coral", radius=0.09),
        nk.rbox("co_arm_r", (0.24, 0.88, 0.52), loc=(0.93, 0, 0.1), swatch="coral", radius=0.09),
    ]


def detail(parts):
    for i, x in enumerate((-0.54, 0.0, 0.54)):
        parts.append(nk.rbox(f"co_seat{i}", (0.53, 0.62, 0.15), loc=(x, -0.1, 0.33 - 0.02 * (i == 1)), swatch="coral", radius=0.05, segments=1))
        parts.append(nk.rbox(f"co_bcush{i}", (0.52, 0.16, 0.36), loc=(x, 0.18, 0.47), swatch="coral", radius=0.06, segments=1))
    for k, (x, y, sw, a) in enumerate(((-0.68, 0.0, "mustard", 0.35), (0.62, 0.02, "blue", -0.5))):
        c = nk.rbox(f"co_throw{k}", (0.36, 0.12, 0.34), swatch=sw, radius=0.05, segments=1)
        c.rotation_euler = (-0.35, a * 0.5, a)
        nk.apply_transforms(c)
        parts.append(nk.place(c, (x, y, 0.65)))
    for x in (-0.92, 0.92):
        for y in (-0.36, 0.38):
            parts.append(nk.cone(f"co_foot{x}{y}", 0.03, 0.045, 0.11, loc=(x, y, 0), verts=8, swatch="darkwood"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
