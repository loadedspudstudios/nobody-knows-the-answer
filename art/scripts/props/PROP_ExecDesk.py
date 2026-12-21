"""B05 The Supervisor's oversized executive desk. Seen through the glass from 1.5 to 8 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ExecDesk",
    "brief": "The Supervisor's oversized executive desk. Seen through the glass from 1.5 to 8 m.",
    "category": "furniture",
    "dims_m": (1.7, 0.85, 0.78),
    "tris": (150, 900),
    "swatches": ["darkwood", "wood", "gold", "plant", "black"],
    "silhouette": "heavy desk on two pedestals with an overhanging top",
    "parts": {
        "primary": "top, two pedestals, front panel",
        "secondary": "leather blotter, brass corners, raised panels, plinths",
    },
    "materials": "darkwood carcass, wood panels, green leather top, gold trim",
    "collision": "box",
}


def blockout():
    return [
        nk.box("ed_top", (1.7, 0.85, 0.06), loc=(0, 0, 0.72), swatch="darkwood", bevel=0.018),
        nk.box("ed_pedl", (0.46, 0.72, 0.68), loc=(-0.56, 0, 0.04), swatch="darkwood", bevel=0.01),
        nk.box("ed_pedr", (0.46, 0.72, 0.68), loc=(0.56, 0, 0.04), swatch="darkwood", bevel=0.01),
        nk.box("ed_front", (0.70, 0.04, 0.60), loc=(0, -0.30, 0.12), swatch="wood"),
    ]


def detail(parts):
    parts += [
        nk.box("ed_plinth", (1.62, 0.76, 0.05), loc=(0, 0, 0), swatch="black"),
        nk.box("ed_blotter", (0.95, 0.52, 0.006), loc=(0, 0.08, 0.778), swatch="plant"),
        nk.box("ed_trim", (1.64, 0.012, 0.018), loc=(0, -0.424, 0.742), swatch="gold"),
        nk.box("ed_mid", (0.50, 0.02, 0.40), loc=(0, -0.325, 0.22), swatch="darkwood", bevel=0.008),
    ]
    for s in (-1, 1):
        parts += [nk.box(f"ed_panel{s}", (0.34, 0.02, 0.50), loc=(0.56 * s, -0.365, 0.13), swatch="wood", bevel=0.008),
                  nk.box(f"ed_side{s}", (0.02, 0.54, 0.50), loc=(0.795 * s, 0, 0.13), swatch="wood", bevel=0.008)]
        for i, z in enumerate((0.10, 0.31, 0.52)):
            parts += [nk.box(f"ed_dr{s}{i}", (0.38, 0.02, 0.18), loc=(0.56 * s, 0.365, z), swatch="wood", bevel=0.005),
                      nk.box(f"ed_kn{s}{i}", (0.12, 0.025, 0.02), loc=(0.56 * s, 0.38, z + 0.08), swatch="gold")]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
