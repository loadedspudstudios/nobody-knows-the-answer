"""P29-05 Case 003 evidence: the Golden Goose's wheel. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvShipWheel",
    "brief": "Wooden yacht wheel on a small pedestal with a greasy hand print on the rim. Print Compare hero, seen at 0.5 m.",
    "category": "prop",
    "dims_m": (0.52, 0.16, 0.56),
    "tris": (300, 1200),
    "swatches": ['wood', 'darkwood', 'gold', 'steel', 'sky'],
    "silhouette": "a spoked ship's wheel",
    "parts": {
        "primary": "rim, hub, 8 spokes, stand",
        "secondary": "handle knobs, brass hub cap, dusted print",
    },
    "materials": "wood rim, dark spokes, brass hub, sky print marks",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


C = 0.3


def blockout():
    parts = [nk.lathe("sw_rim", [(0.165, -0.018), (0.2, -0.018), (0.2, 0.018), (0.165, 0.018), (0.165, -0.018)], loc=(0, -0.02, C), verts=20, swatch="wood", rot=(math.pi / 2, 0, 0), caps=False),
             nk.lathe("sw_hub", [(0, -0.03), (0.05, -0.03), (0.05, 0.03), (0, 0.03)], loc=(0, -0.02, C), verts=12, swatch="darkwood", rot=(math.pi / 2, 0, 0)),
             nk.extrude("sw_stand", [(-0.12, 0), (0.12, 0), (0.05, 0.05), (0.035, 0.33), (-0.035, 0.33), (-0.05, 0.05)], 0.06, loc=(0, 0.05, 0), swatch="darkwood", bevel=0.008)]
    for i in range(8):
        parts.append(nk.lathe(f"sw_sp{i}", [(0.011, 0.04), (0.011, 0.21), (0.017, 0.225), (0.017, 0.245), (0.008, 0.26), (0, 0.26)],
                              loc=(0, -0.02, C), verts=6, swatch="wood", rot=(0, 2 * math.pi * i / 8, 0)))
    return parts


def detail(parts):
    parts += [nk.lathe("sw_cap", [(0.034, 0), (0.03, 0.012), (0, 0.018)], loc=(0, -0.049, C), verts=12, swatch="gold", rot=(math.pi / 2, 0, 0)),
              nk.lathe("sw_band", [(0.176, 0), (0.189, 0), (0.189, 0.003), (0.176, 0.003), (0.176, 0)], loc=(0, -0.0375, C), verts=20, swatch="gold", rot=(math.pi / 2, 0, 0), caps=False),
              nk.rbox("sw_foot", (0.26, 0.1, 0.022), loc=(0, 0.05, 0), swatch="darkwood", radius=0.006, segments=1)]
    for i in range(4):   # four finger marks where someone gripped the rim
        a = 0.95 + i * 0.1
        parts.append(nk.sphere(f"sw_print{i}", 0.011, loc=(0.183 * math.cos(a), -0.0415, C + 0.183 * math.sin(a)), swatch="sky", segments=6, rings=4, scale=(0.8, 0.25, 1.1)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
