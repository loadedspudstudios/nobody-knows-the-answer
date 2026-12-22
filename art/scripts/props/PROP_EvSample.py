"""P29-05 Shared evidence: a bagged lab sample. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvSample",
    "brief": "Corked sample jar with an evidence label beside a swab tube. Lab Request, seen at 0.3 m.",
    "category": "prop",
    "dims_m": (0.26, 0.14, 0.2),
    "tris": (200, 900),
    "swatches": ['sky', 'khaki', 'wood', 'offwhite', 'red', 'mint', 'white'],
    "silhouette": "a corked jar and a swab tube",
    "parts": {
        "primary": "jar, contents, cork, tube",
        "secondary": "label with red stripe, tube cap, swab",
    },
    "materials": "sky glass, khaki sample, mint tube cap",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    return [nk.lathe("sa_jar", [(0, 0), (0.055, 0), (0.06, 0.01), (0.06, 0.115), (0.044, 0.14), (0.044, 0.155), (0, 0.155)], loc=(-0.06, 0, 0), verts=14, swatch="sky"),
            nk.lathe("sa_cork", [(0.036, 0.15), (0.042, 0.19), (0, 0.192)], loc=(-0.06, 0, 0), verts=12, swatch="wood"),
            nk.lathe("sa_tube", [(0, 0), (0.014, 0), (0.017, 0.01), (0.017, 0.12), (0, 0.12)], loc=(0.03, -0.03, 0.018), verts=10, swatch="white", rot=(0, math.pi / 2, 0.25))]


def detail(parts):
    parts += [nk.lathe("sa_fill", [(0.0612, 0.012), (0.0612, 0.05)], loc=(-0.06, 0, 0), verts=14, swatch="khaki", caps=False),
              nk.rbox("sa_label", (0.075, 0.01, 0.05), loc=(-0.06, -0.0585, 0.055), swatch="offwhite", radius=0.003, segments=1),
              nk.box("sa_stripe", (0.075, 0.003, 0.012), loc=(-0.06, -0.065, 0.09), swatch="red"),
              nk.box("sa_l1", (0.05, 0.003, 0.005), loc=(-0.06, -0.065, 0.075), swatch="wood"),
              nk.box("sa_l2", (0.04, 0.003, 0.005), loc=(-0.06, -0.065, 0.065), swatch="wood"),
              nk.lathe("sa_cap", [(0, 0), (0.021, 0), (0.021, 0.032), (0, 0.032)], loc=(0.022, -0.032, 0.0205), verts=10, swatch="mint", rot=(0, math.pi / 2, 0.25))]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
