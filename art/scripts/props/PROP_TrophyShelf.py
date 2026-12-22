"""PROP_TrophyShelf: A two-tier wall shelf with a crest for the agency's cups. Office growth, seen from 1 to 8 m. Faces -Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_TrophyShelf",
    "brief": "A two-tier wall shelf with a crest for the agency's cups. First office growth unlock, seen from 1 to 8 m.",
    "category": "furniture",
    "dims_m": (1.72, 0.30, 1.14),
    "tris": (120, 900),
    "swatches": ["darkwood", "wood", "gold", "navy", "cream"],
    "silhouette": "a wide cabinet frame with a round crest on top",
    "parts": {
        "primary": "back board, two shelves, two sides, crown",
        "secondary": "round crest with a star, gold edge strips, brass plate",
    },
    "materials": "dark wood frame, navy lining so gold cups stand out, gold trims",
    "collision": "none",
}


def blockout():
    p = [nk.box("ts_back", (1.60, 0.03, 0.90), loc=(0, 0.125, 0.05), swatch="navy")]
    for i, z in enumerate((0.0, 0.46)):
        p.append(nk.box(f"ts_shelf{i}", (1.60, 0.27, 0.05), loc=(0, 0.0, z), swatch="wood"))
    for s in (-1, 1):
        p.append(nk.box(f"ts_side{s}", (0.06, 0.29, 0.94), loc=(0.83 * s, 0, 0), swatch="darkwood"))
    p.append(nk.rbox("ts_crown", (1.72, 0.30, 0.07), loc=(0, 0, 0.94), swatch="darkwood", radius=0.015, segments=1))
    return p


def detail(parts):
    crest = nk.lathe("ts_crest", [(0, 0), (0.13, 0), (0.13, 0.03), (0.10, 0.045), (0, 0.045)], verts=20, swatch="gold", rot=(1.5708, 0, 0))
    parts.append(nk.place(crest, (0, 0.02, 1.02)))
    star = []
    import math
    for i in range(10):
        r = 0.075 if i % 2 == 0 else 0.032
        a = math.pi / 2 + i * math.pi / 5
        star.append((r * math.cos(a), r * math.sin(a)))
    parts.append(nk.place(nk.extrude("ts_star", star, 0.02, swatch="navy"), (0, -0.030, 1.02)))
    for i, z in enumerate((0.012, 0.472)):
        parts.append(nk.box(f"ts_trim{i}", (1.58, 0.012, 0.026), loc=(0, -0.139, z), swatch="gold"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
