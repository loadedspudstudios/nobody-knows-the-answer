"""B33 Crumbs, the office mouse, running with a piece of cheese. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Mouse",
    "brief": "Crumbs, the office mouse, running with a wedge of cheese in its mouth. Bigger than life so it reads across the room. Seen from 1 to 8 m.",
    "category": "prop",
    "dims_m": (0.13, 0.36, 0.15),
    "tris": (150, 600),
    "swatches": ["steel", "white", "coral", "black", "mustard"],
    "silhouette": "teardrop body, two dinner-plate ears, long tail",
    "parts": {
        "primary": "body, two round ears, tail",
        "secondary": "ear insides, nose, eyes, feet, cheese",
    },
    "materials": "blue-grey fur, pink ears, feet and tail, mustard cheese",
    "collision": "none",
}


def blockout():
    parts = [nk.lathe("m_body", [(0.0, -0.105), (0.026, -0.085), (0.048, -0.03), (0.052, 0.025), (0.036, 0.07), (0.0, 0.085)],
                      loc=(0, 0.0, 0.058), verts=10, swatch="steel", rot=(math.radians(-90), 0, 0)),
             nk.extrude("m_tail", [(0.07, 0.05), (0.12, 0.035), (0.19, 0.055), (0.225, 0.095), (0.215, 0.10), (0.18, 0.068), (0.12, 0.05), (0.07, 0.066)], 0.013, swatch="coral", axis="X")]
    for s in (-1, 1):
        parts.append(nk.cylinder(f"m_ear{s}", 0.034, 0.012, loc=(0.036 * s, -0.035, 0.105), verts=10, swatch="steel", rot=(math.radians(80), 0, 0)))
    return parts


def detail(parts):
    nk.paint(parts[0], "white", lambda c, n: n.z < -0.75)
    for s in (-1, 1):
        parts += [
            nk.cylinder(f"m_earin{s}", 0.023, 0.008, loc=(0.036 * s, -0.0425, 0.107), verts=10, swatch="coral", rot=(math.radians(80), 0, 0)),
            nk.sphere(f"m_eye{s}", 0.0095, loc=(0.022 * s, -0.078, 0.078), swatch="black", segments=6, rings=4),
            nk.rbox(f"m_ff{s}", (0.022, 0.04, 0.032), loc=(0.027 * s, -0.045, 0), swatch="coral", radius=0.005, segments=1),
            nk.rbox(f"m_bf{s}", (0.024, 0.048, 0.032), loc=(0.030 * s, 0.045, 0), swatch="coral", radius=0.005, segments=1),
        ]
    return parts + [
        nk.sphere("m_nose", 0.011, loc=(0, -0.107, 0.06), swatch="coral", segments=6, rings=4),
        nk.extrude("m_cheese", [(-0.034, 0), (0.034, 0), (0, 0.04)], 0.028, loc=(0, -0.112, 0.012), swatch="mustard", bevel=0.003),
    ]


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
