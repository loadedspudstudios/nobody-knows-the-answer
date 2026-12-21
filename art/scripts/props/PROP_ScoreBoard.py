"""B23 A big rolling-office whiteboard for the Break Room high scores. Read from 1 to 6 m; the text is added in the game. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ScoreBoard",
    "brief": "A big rolling-office whiteboard for the Break Room high scores. Read from 1 to 6 m; the text is added in the game.",
    "category": "furniture",
    "dims_m": (2.9, 0.1, 1.7),
    "tris": (40, 400),
    "swatches": ['white', 'steel', 'charcoal', 'red', 'blue', 'plant'],
    "silhouette": "wide white rectangle with a pen tray",
    "parts": {
        "primary": "board, frame, tray",
        "secondary": "3 markers, eraser",
    },
    "materials": "white board, steel frame",
    "collision": "box",
}


def blockout():
    return [
        nk.box("sb_board", (2.8, 0.03, 1.56), loc=(0, 0.03, 0.09), swatch="white"),
        nk.box("sb_tray", (2.0, 0.08, 0.025), loc=(0, -0.01, 0.03), swatch="steel"),
    ]


def detail(parts):
    for z in (0.05, 1.65):
        parts.append(nk.box(f"sb_h{z}", (2.9, 0.05, 0.05), loc=(0, 0.025, z), swatch="steel"))
    for x in (-1.425, 1.425):
        parts.append(nk.box(f"sb_v{x}", (0.05, 0.05, 1.55), loc=(x, 0.025, 0.1), swatch="steel"))
    for i, sw in enumerate(("red", "blue", "plant")):
        parts.append(nk.cylinder(f"sb_pen{i}", 0.01, 0.13, loc=(-0.3 + i * 0.18, -0.02, 0.005), verts=6, swatch=sw, rot=(0, math.pi / 2, 0)))
    parts.append(nk.box("sb_eraser", (0.14, 0.05, 0.035), loc=(0.5, -0.015, 0.055), swatch="charcoal"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
