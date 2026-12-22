"""B24 The Receptionist's front desk by the exit: a waist-high counter with a raised visitor ledge. Seen from 1 to 10 m. Faces -Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_FrontDesk",
    "brief": "The Receptionist's front desk by the exit: a counter with a raised visitor ledge and a brass bell. Seen from 1 to 10 m.",
    "category": "furniture",
    "dims_m": (1.7, 0.74, 1.16),
    "tris": (150, 900),
    "swatches": ["darkwood", "wood", "coral", "gold", "cream", "black"],
    "silhouette": "stepped counter: tall ledge in front, work top behind, wings on both sides",
    "parts": {
        "primary": "front panel, visitor ledge, work top, two side wings",
        "secondary": "coral band, slats, plinth, brass bell",
    },
    "materials": "wood panel with darkwood ledge and wings, coral band, gold bell",
    "collision": "box",
}


def blockout():
    return [
        nk.box("fd_front", (1.56, 0.08, 1.0), loc=(0, -0.25, 0.05), swatch="wood"),
        nk.box("fd_ledge", (1.70, 0.30, 0.05), loc=(0, -0.22, 1.05), swatch="darkwood", bevel=0.012),
        nk.box("fd_top", (1.56, 0.52, 0.045), loc=(0, 0.05, 0.735), swatch="cream", bevel=0.006),
        nk.box("fd_wing_l", (0.07, 0.66, 1.05), loc=(-0.80, 0.02, 0), swatch="darkwood", bevel=0.01),
        nk.box("fd_wing_r", (0.07, 0.66, 1.05), loc=(0.80, 0.02, 0), swatch="darkwood", bevel=0.01),
    ]


def detail(parts):
    parts += [
        nk.box("fd_plinth", (1.53, 0.05, 0.09), loc=(0, -0.285, 0), swatch="black"),
        nk.box("fd_band", (1.53, 0.025, 0.12), loc=(0, -0.295, 0.86), swatch="coral"),
        nk.box("fd_drawer", (0.40, 0.44, 0.20), loc=(0.5, 0.06, 0.52), swatch="wood", bevel=0.008),
        nk.box("fd_pull", (0.12, 0.02, 0.02), loc=(0.5, 0.288, 0.61), swatch="gold"),
    ]
    for i in range(7):
        parts.append(nk.box(f"fd_slat{i}", (0.05, 0.022, 0.70), loc=(-0.66 + i * 0.22, -0.296, 0.12), swatch="darkwood"))
    parts += [
        nk.cylinder("fd_bellbase", 0.052, 0.014, loc=(-0.52, -0.22, 1.098), verts=12, swatch="black"),
        nk.lathe("fd_bell", [(0.044, 0), (0.040, 0.016), (0.026, 0.030), (0.008, 0.036)], loc=(-0.52, -0.22, 1.110), verts=12, swatch="gold"),
        nk.cylinder("fd_bellknob", 0.007, 0.018, loc=(-0.52, -0.22, 1.142), verts=6, swatch="gold"),
    ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
