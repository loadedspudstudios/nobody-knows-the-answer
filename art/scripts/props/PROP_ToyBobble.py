"""P28-09 Desk item: the Supervisor bobblehead. It nods at everything you say. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyBobble",
    "brief": "A desk bobblehead of the Supervisor: an enormous bald head with a moustache on a tiny suited body.",
    "category": "prop",
    "dims_m": (0.1, 0.1, 0.18),
    "tris": (150, 500),
    "swatches": ["skin_light", "hair_brown", "navy", "offwhite", "red", "wood", "charcoal"],
    "silhouette": "a huge round head on a tiny body on a round base",
    "parts": {
        "primary": "base, body, head",
        "secondary": "moustache, brows, eyes, ears, tie, side hair",
    },
    "materials": "wood base, navy suit, red tie, pink head",
    "collision": "box (DeskToy)",
}

def blockout():
    return [
        nk.lathe("tb_base", [(0, 0), (0.042, 0), (0.044, 0.004), (0.042, 0.016), (0, 0.016)], verts=16, swatch="wood"),
        nk.loft("tb_body", [(0.014, 0.022, 0.018), (0.035, 0.029, 0.022), (0.06, 0.030, 0.021), (0.074, 0.012, 0.012)], swatch="navy", verts=12),
        nk.sphere("tb_head", 0.05, loc=(0, 0, 0.125), swatch="skin_light", segments=14, rings=10, scale=(0.94, 0.9, 1.08)),
    ]


def detail(parts):
    parts += [
        nk.extrude("tb_shirt", [(-0.010, 0.072), (0, 0.040), (0.010, 0.072)], 0.008, loc=(0, -0.019, 0), swatch="offwhite"),
        nk.extrude("tb_tie", [(-0.004, 0.070), (-0.005, 0.044), (0, 0.036), (0.005, 0.044), (0.004, 0.070)], 0.006, loc=(0, -0.0225, 0), swatch="red"),
        nk.sphere("tb_nose", 0.0095, loc=(0, -0.047, 0.120), swatch="skin_light", segments=6, rings=5, scale=(0.9, 1, 1)),
    ]
    for s in (-1, 1):
        parts += [
            nk.sphere(f"tb_tash{s}", 0.012, loc=(s * 0.011, -0.043, 0.105), swatch="hair_brown", segments=6, rings=5, scale=(1.4, 0.6, 0.7)),
            nk.sphere(f"tb_eye{s}", 0.0055, loc=(s * 0.017, -0.041, 0.134), swatch="charcoal", segments=6, rings=5, scale=(1, 0.5, 1.3)),
            nk.sphere(f"tb_brow{s}", 0.008, loc=(s * 0.018, -0.040, 0.149), swatch="hair_brown", segments=6, rings=5, scale=(1.4, 0.6, 0.45)),
            nk.sphere(f"tb_ear{s}", 0.011, loc=(s * 0.047, 0.002, 0.122), swatch="skin_light", segments=6, rings=5, scale=(0.5, 0.8, 1.1)),
            nk.sphere(f"tb_hair{s}", 0.022, loc=(s * 0.034, 0.018, 0.130), swatch="hair_brown", segments=8, rings=6, scale=(0.7, 1.1, 0.8)),
        ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
