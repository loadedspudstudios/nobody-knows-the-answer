"""P29-05 Case 001 evidence: the pumpkin thief's hand dolly. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvDolly",
    "brief": "Hand dolly with pumpkin pulp on the plate and a blue thread in the axle. Exam screen hero, seen at 0.5 m.",
    "category": "prop",
    "dims_m": (0.46, 0.38, 1.02),
    "tris": (250, 1200),
    "swatches": ['coral', 'charcoal', 'steel', 'blue', 'hair_ginger', 'mustard', 'offwhite', 'black'],
    "silhouette": "tall loop-handled frame on two fat wheels with a flat toe plate",
    "parts": {
        "primary": "two uprights, handle loop, toe plate, 2 wheels, axle",
        "secondary": "cross bars, hubs, pulp splats, seeds, tarp thread, stencil plate, property tag",
    },
    "materials": "coral frame, charcoal tyres, steel plate and axle, orange pulp",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    return [
        nk.cylinder("dl_l", 0.018, 0.86, loc=(-0.15, 0.03, 0.08), verts=8, swatch="coral"),
        nk.cylinder("dl_r", 0.018, 0.86, loc=(0.15, 0.03, 0.08), verts=8, swatch="coral"),
        nk.rbox("dl_handle", (0.336, 0.045, 0.045), loc=(0, 0.03, 0.93), swatch="charcoal", radius=0.02),
        nk.rbox("dl_plate", (0.38, 0.24, 0.018), loc=(0, -0.11, 0.02), swatch="steel", radius=0.007, segments=1),
        _wheel(-0.2), _wheel(0.2),
    ]


def _wheel(x):
    s = -1 if x < 0 else 1
    return nk.lathe(f"dl_wheel{x}", [(0, -0.024), (0.03, -0.024), (0.075, -0.024), (0.09, -0.014), (0.09, 0.014), (0.075, 0.024), (0.03, 0.024), (0, 0.024)],
                    loc=(x + s * 0.004, 0.08, 0.092), verts=14, swatch="charcoal", rot=(0, math.pi / 2, 0))


def detail(parts):
    parts += [nk.cylinder("dl_axle", 0.012, 0.44, loc=(0, 0.08, 0.092 - 0.22), verts=8, swatch="steel", rot=(0, math.pi / 2, 0))]
    for i, z in enumerate((0.26, 0.5, 0.74)):
        parts.append(nk.rbox(f"dl_bar{i}", (0.3, 0.022, 0.05), loc=(0, 0.022, z), swatch="coral", radius=0.008, segments=1))
    parts.append(nk.box("dl_stencil", (0.2, 0.004, 0.075), loc=(0, 0.008, 0.6), swatch="mustard"))
    for i in range(4):
        parts.append(nk.box(f"dl_st{i}", (0.03, 0.003, 0.03), loc=(-0.066 + i * 0.044, 0.0045, 0.622), swatch="black"))
    for i, (x, y, r) in enumerate(((-0.09, -0.12, 0.05), (0.05, -0.15, 0.035), (0.1, -0.07, 0.028))):
        parts.append(nk.lathe(f"dl_pulp{i}", [(r, 0), (r * 0.8, 0.016), (0, 0.022)], loc=(x, y, 0.037), verts=8, swatch="hair_ginger"))
    for i, (x, y) in enumerate(((-0.02, -0.17), (0.0, -0.09), (-0.14, -0.18), (0.14, -0.16))):
        parts.append(nk.sphere(f"dl_seed{i}", 0.01, loc=(x, y, 0.041), swatch="offwhite", segments=6, rings=4, scale=(1.4, 0.8, 0.5)))
    # the blue tarp thread wound round the axle
    for i, x in enumerate((0.09, 0.105, 0.122)):
        parts.append(nk.lathe(f"dl_thread{i}", [(0.013, -0.005), (0.021, 0), (0.013, 0.005)], loc=(x, 0.08, 0.092), verts=8, swatch="blue", rot=(0, math.pi / 2, 0.25 * (i - 1))))
    parts.append(nk.box("dl_thread_tail", (0.007, 0.007, 0.06), loc=(0.11, 0.063, 0.028), swatch="blue"))
    parts.append(nk.box("dl_tag", (0.055, 0.004, 0.08), loc=(0.11, -0.003, 0.84), swatch="offwhite"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
