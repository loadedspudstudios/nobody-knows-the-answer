"""B23 A stubby toy-like dart, held in first person and stuck in the board. Point toward -Y. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Dart",
    "brief": "A stubby toy-like dart, held in first person and stuck in the board. Point toward -Y.",
    "category": "prop",
    "dims_m": (0.07, 0.24, 0.07),
    "tris": (60, 400),
    "swatches": ['steel', 'coral', 'offwhite'],
    "silhouette": "needle, fat barrel, four bright flights",
    "parts": {
        "primary": "barrel, needle, shaft",
        "secondary": "4 flights, grip ring",
    },
    "materials": "steel needle, coral barrel and flights",
    "collision": "none",
}


def blockout():
    return [
        nk.lathe("dt_barrel", [(0.0, 0.0), (0.004, 0.0), (0.012, 0.02), (0.012, 0.08), (0.006, 0.1), (0, 0.1)], loc=(0, -0.05, 0.035), verts=8, swatch="coral", rot=(-math.pi / 2, 0, 0)),
        nk.lathe("dt_needle", [(0, 0), (0.003, 0.02), (0.003, 0.08), (0, 0.08)], loc=(0, -0.12, 0.035), verts=6, swatch="steel", rot=(-math.pi / 2, 0, 0)),
        nk.lathe("dt_shaft", [(0, 0), (0.004, 0), (0.004, 0.07), (0, 0.07)], loc=(0, 0.045, 0.035), verts=6, swatch="offwhite", rot=(-math.pi / 2, 0, 0)),
    ]


def detail(parts):
    outline = [(0.06, 0.0), (0.085, 0.034), (0.12, 0.034), (0.12, -0.034), (0.085, -0.034)]
    parts.append(nk.extrude("dt_fl1", outline, 0.004, loc=(0, 0, 0.035), axis="X", swatch="coral"))
    parts.append(nk.flat("dt_fl2", [(z, y) for y, z in outline], 0.004, loc=(0, 0, 0.033), swatch="coral"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
