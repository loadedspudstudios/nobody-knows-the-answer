"""PROP_TrophyCup: A chunky two-handled cup, one for each gold badge case. Stands on the trophy shelf. Faces -Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_TrophyCup",
    "brief": "A chunky two-handled cup, one for each gold badge case. Stands on the trophy shelf, seen from 1 to 6 m.",
    "category": "prop",
    "dims_m": (0.27, 0.18, 0.32),
    "tris": (80, 500),
    "swatches": ["gold", "darkwood", "cream", "mustard"],
    "silhouette": "wide cup, thin stem, two big ears",
    "parts": {
        "primary": "wooden base, cup",
        "secondary": "handles, dark inside, name plate",
    },
    "materials": "gold cup, dark wood base, cream plate for the case number (added in Godot)",
    "collision": "none",
}


def blockout():
    return [
        nk.rbox("tc_base", (0.15, 0.15, 0.09), swatch="darkwood", radius=0.012, segments=1),
        nk.lathe("tc_cup", [(0, 0), (0.055, 0), (0.05, 0.02), (0.02, 0.035), (0.018, 0.07), (0.06, 0.10), (0.088, 0.16), (0.092, 0.23), (0.078, 0.23), (0.072, 0.18), (0, 0.17)], loc=(0, 0, 0.088), verts=16, swatch="gold"),
    ]


def detail(parts):
    for s in (-1, 1):
        ear = [(0.078, 0.29), (0.128, 0.285), (0.132, 0.235), (0.088, 0.19), (0.082, 0.212), (0.110, 0.243), (0.108, 0.264), (0.080, 0.268)]
        pts = [(x * s, z) for x, z in ear]
        parts.append(nk.extrude(f"tc_ear{s}", pts if s < 0 else pts[::-1], 0.022, swatch="mustard"))
    parts.append(nk.box("tc_plate", (0.11, 0.006, 0.05), loc=(0, -0.076, 0.02), swatch="cream"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
