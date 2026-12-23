"""P28-09 Desk item: the novelty mug. It has a better moustache than you. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyMug",
    "brief": "A mint novelty mug with a big curly moustache and a tiny bowler hat for a lid. On a desk, picked up and thrown.",
    "category": "prop",
    "dims_m": (0.15, 0.115, 0.15),
    "tris": (150, 500),
    "swatches": ["mint", "hair_dark", "offwhite", "charcoal", "red"],
    "silhouette": "a round mug wearing a small round hat",
    "parts": {
        "primary": "mug, handle, hat lid",
        "secondary": "moustache, eyes, hat band",
    },
    "materials": "mint mug, dark hat and moustache, red band",
    "collision": "box (DeskToy)",
}

def blockout():
    return [
        nk.lathe("tm_body", [(0, 0), (0.046, 0), (0.052, 0.008), (0.052, 0.092), (0, 0.092)], loc=(-0.015, 0, 0), verts=18, swatch="mint"),
        nk.torus("tm_handle", 0.027, 0.0085, loc=(0.038, 0, 0.048), swatch="offwhite", rot=(math.pi / 2, 0, 0), arc=(-95, 95), verts=10, sides=8),
        nk.lathe("tm_hat", [(0, 0.092), (0.057, 0.092), (0.058, 0.098), (0.038, 0.101), (0.037, 0.125), (0.026, 0.145), (0, 0.15)], loc=(-0.015, 0, 0), verts=18, swatch="hair_dark"),
    ]


def detail(parts):
    x = -0.015
    parts.append(nk.lathe("tm_band", [(0.0395, 0.101), (0.0392, 0.112)], loc=(x, 0, 0), verts=18, swatch="red", caps=False))
    for s in (-1, 1):
        parts += [
            nk.sphere(f"tm_eye{s}", 0.008, loc=(x + s * 0.018, -0.048, 0.067), swatch="charcoal", segments=6, rings=5, scale=(1, 0.5, 1.4)),
            nk.sphere(f"tm_tash{s}", 0.013, loc=(x + s * 0.012, -0.051, 0.037), swatch="hair_dark", segments=6, rings=5, scale=(1.35, 0.6, 0.75)),
            nk.sphere(f"tm_curl{s}", 0.008, loc=(x + s * 0.032, -0.044, 0.043), swatch="hair_dark", segments=6, rings=5, scale=(1, 0.8, 1.2)),
        ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
