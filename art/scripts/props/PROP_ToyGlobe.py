"""P28-09 Desk item: the snow globe. Wish you were here, says nobody. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyGlobe",
    "brief": "A snow globe of a tiny office block in a blizzard, on a chunky coral base.",
    "category": "prop",
    "dims_m": (0.115, 0.115, 0.145),
    "tris": (120, 500),
    "swatches": ["sky", "white", "coral", "gold", "slate", "mustard"],
    "silhouette": "a glass ball on a wide base",
    "parts": {
        "primary": "ball, base",
        "secondary": "snow drift, office block with lit windows, snowflakes, gold plate",
    },
    "materials": "sky glass, white snow, coral base",
    "collision": "box (DeskToy)",
}

def blockout():
    return [
        nk.lathe("tg_base", [(0, 0), (0.056, 0), (0.0575, 0.006), (0.050, 0.030), (0.042, 0.036), (0, 0.036)], verts=18, swatch="coral"),
        nk.sphere("tg_ball", 0.055, loc=(0, 0, 0.090), swatch="sky", segments=16, rings=12),
    ]


def detail(parts):
    nk.paint(parts[1], "white", lambda c, n: c.z < 0.076)
    parts += [
        nk.box("tg_plate", (0.034, 0.004, 0.012), loc=(0, -0.055, 0.011), swatch="gold"),
        nk.box("tg_house", (0.034, 0.110, 0.042), loc=(-0.006, 0, 0.072), swatch="slate"),
        nk.box("tg_roof", (0.040, 0.112, 0.006), loc=(-0.006, 0, 0.113), swatch="white"),
    ]
    for y in (-0.0555, 0.0555):
        for i in range(4):
            parts.append(nk.box(f"tg_win{y}{i}", (0.009, 0.003, 0.010), loc=(-0.014 + 0.016 * (i % 2), y, 0.080 + 0.016 * (i // 2)), swatch="mustard"))
    for i in range(10):
        a, h = i * 2.4, 0.092 + (i * 7 % 10) * 0.0045
        r = math.sqrt(max(0.0, 0.055 ** 2 - (h - 0.09) ** 2))
        parts.append(nk.sphere(f"tg_flake{i}", 0.0042, loc=(r * math.cos(a), r * math.sin(a), h), swatch="white", segments=6, rings=4))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
