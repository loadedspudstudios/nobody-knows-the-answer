"""P28-09 Desk item: the perfect attendance rosette. Awarded for being here. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyRosette",
    "brief": "A blue and white show rosette with a big tick in the middle and two ribbon tails, pinned to a small card stand.",
    "category": "prop",
    "dims_m": (0.12, 0.075, 0.165),
    "tris": (120, 500),
    "swatches": ["blue", "offwhite", "navy", "plant"],
    "silhouette": "a round frilly rosette with two hanging ribbons",
    "parts": {
        "primary": "frill, middle, stand",
        "secondary": "inner ring, tick, ribbon tails",
    },
    "materials": "blue frill, white middle, green tick",
    "collision": "box (DeskToy)",
}

Z = 0.105


def blockout():
    frill = []
    for i in range(24):
        a = i * math.tau / 24
        r = 0.060 if i % 2 == 0 else 0.052
        frill.append((r * math.cos(a), r * math.sin(a) + Z))
    return [
        nk.extrude("tr_frill", frill, 0.012, swatch="blue"),
        nk.cylinder("tr_mid", 0.036, 0.010, loc=(0, -0.0135, Z - 0.005), verts=16, swatch="offwhite", rot=(math.pi / 2, 0, 0)),
        nk.extrude("tr_stand", [(-0.012, 0), (0.060, 0), (0.060, 0.006), (0.008, Z), (0.004, Z)], 0.05, axis="X", swatch="navy"),
    ]


def detail(parts):
    parts += [
        nk.torus("tr_ring", 0.041, 0.005, loc=(0, -0.008, Z), swatch="navy", rot=(math.pi / 2, 0, 0), verts=20, sides=6),
        nk.extrude("tr_tick", [(-0.022, Z + 0.001), (-0.006, Z - 0.019), (0.023, Z + 0.015), (0.015, Z + 0.021), (-0.006, Z - 0.004), (-0.015, Z + 0.007)], 0.005, loc=(0, -0.020, 0), swatch="plant"),
    ]
    for s in (-1, 1):
        tail = [(s * 0.002, 0.066), (s * 0.014, 0.014), (s * 0.024, 0.022), (s * 0.036, 0.010), (s * 0.026, 0.066)]
        parts.append(nk.extrude(f"tr_tail{s}", tail[::-s], 0.005, loc=(0, -0.009 - 0.002 * s, 0), swatch="blue" if s < 0 else "offwhite"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
