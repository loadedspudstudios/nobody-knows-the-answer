"""B13 / P30 Hanging dome lamp, also the office's ceiling light in the style target. Hangs from z = 0.9 to the shade. 0.56 x 0.56 x 0.9 m."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_PendantLamp",
    "brief": "Warm dome lamp on a cord: hero lamp of the Interrogation Room and every ceiling light of the office. Seen from below, 1 to 12 m.",
    "category": "furniture", "dims_m": (0.56, 0.56, 0.9), "tris": (150, 700),
    "swatches": ["black", "charcoal", "gold", "offwhite"],
    "silhouette": "a wide bell on a thin cord", "parts": {"primary": "cord, bell shade", "secondary": "cap, brass collar, pale lining, bulb"},
    "materials": "dark metal shade, pale inside, brass collar", "collision": "none",
}


def blockout():
    shade = nk.lathe("pl_shade", [(0.265, 0.02), (0.28, 0.0), (0.275, 0.05), (0.235, 0.13), (0.15, 0.19), (0.07, 0.215), (0.0, 0.22)], verts=24, swatch="charcoal", caps=False)
    lining = nk.lathe("pl_lining", [(0.265, 0.02), (0.225, 0.12), (0.14, 0.178), (0.0, 0.2)], verts=24, swatch="offwhite", caps=False)
    return [shade, lining, nk.cylinder("pl_cord", 0.009, 0.62, loc=(0, 0, 0.28), verts=6, swatch="black")]


def detail(parts):
    return parts + [nk.lathe("pl_cap", [(0.06, 0.2), (0.055, 0.25), (0.03, 0.29), (0, 0.29)], verts=14, swatch="gold"),
                    nk.sphere("pl_bulb", 0.075, loc=(0, 0, 0.09), swatch="offwhite", segments=10, rings=8)]


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
