"""B23 A start button on a post with a chequered flag. Chair racing. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_StartPost",
    "brief": "A start button on a post with a chequered flag. Chair racing.",
    "category": "prop",
    "dims_m": (0.42, 0.3, 1.55),
    "tris": (80, 500),
    "swatches": ['charcoal', 'red', 'offwhite', 'black', 'mustard', 'steel'],
    "silhouette": "post with a big red button and a chequered flag above",
    "parts": {
        "primary": "foot, post, button box, flag",
        "secondary": "button, flag checks",
    },
    "materials": "charcoal post, red button, black and white flag",
    "collision": "box",
}


def blockout():
    return [
        nk.cylinder("sp_foot", 0.15, 0.04, verts=12, swatch="charcoal"),
        nk.box("sp_post", (0.05, 0.05, 1.5), loc=(0, 0.03, 0.04), swatch="steel"),
        nk.rbox("sp_box", (0.2, 0.14, 0.16), loc=(0, -0.02, 0.85), swatch="mustard", radius=0.02, segments=1),
    ]


def detail(parts):
    parts.append(nk.lathe("sp_btn", [(0, 0), (0.055, 0), (0.055, 0.025), (0.035, 0.04), (0, 0.04)], loc=(0, -0.088, 0.93), verts=12, swatch="red", rot=(math.pi / 2, 0, 0)))
    for r in range(3):
        for c in range(4):
            parts.append(nk.box(f"sp_f{r}{c}", (0.06, 0.012, 0.08), loc=(0.055 + c * 0.06, 0.03, 1.3 + r * 0.08), swatch="black" if (r + c) % 2 else "offwhite"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
