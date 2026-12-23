"""P25-01 The coffee mug. There is one at every crime scene. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvMug",
    "brief": "A well-used office coffee mug with a drip down one side: the exam table's first customer, turned under the UV lamp at 0.3 m.",
    "category": "prop",
    "dims_m": (0.185, 0.125, 0.135),
    "tris": (150, 700),
    "swatches": ["offwhite", "coral", "wood", "charcoal", "mustard"],
    "silhouette": "a round mug with a big open handle on one side",
    "parts": {
        "primary": "body, handle",
        "secondary": "coral band, smiling face, coffee left in the bottom, a drip, a chipped rim",
    },
    "materials": "offwhite body, coral handle and band, wood coffee",
    "collision": "none (shown on screens and prints)",
}

R = 0.058


def blockout():
    return [
        nk.lathe("mg_body", [(0, 0), (0.048, 0), (R, 0.012), (R, 0.128), (R - 0.004, 0.134), (R - 0.009, 0.128), (R - 0.009, 0.045), (0, 0.045)], loc=(-0.02, 0, 0), verts=20, swatch="offwhite"),
        nk.torus("mg_handle", 0.036, 0.0095, loc=(0.047, 0, 0.07), swatch="coral", rot=(math.pi / 2, 0, 0), arc=(-95, 95), verts=12, sides=8),
    ]


def detail(parts):
    nk.paint(parts[0], "wood", lambda c, n: n.z > 0.9 and c.z < 0.06)
    x = -0.02
    face = -R - 0.0005
    parts += [
        nk.lathe("mg_band", [(R + 0.0012, 0.014), (R + 0.0012, 0.03)], loc=(x, 0, 0), verts=20, swatch="coral", caps=False),
        nk.sphere("mg_eye1", 0.006, loc=(x - 0.018, face + 0.004, 0.088), swatch="charcoal", segments=8, rings=5, scale=(1, 0.5, 1.4)),
        nk.sphere("mg_eye2", 0.006, loc=(x + 0.018, face + 0.004, 0.088), swatch="charcoal", segments=8, rings=5, scale=(1, 0.5, 1.4)),
        nk.sphere("mg_drip", 0.007, loc=(x - 0.045, -0.038, 0.095), swatch="wood", segments=8, rings=6, scale=(0.8, 0.8, 3.4)),
        nk.sphere("mg_chip", 0.007, loc=(x + 0.03, -0.046, 0.132), swatch="mustard", segments=6, rings=4, scale=(1.2, 0.8, 0.6)),
    ]
    for i in range(5):  # the smile
        a = math.radians(-60 + i * 30)
        sx = 0.017 * math.sin(a)
        parts.append(nk.sphere(f"mg_smile{i}", 0.0038, loc=(x + sx, face + 0.003 + 0.0015 * (i in (0, 4)), 0.066 - 0.009 * math.cos(a)), swatch="charcoal", segments=6, rings=4, scale=(1.4, 0.6, 1)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
