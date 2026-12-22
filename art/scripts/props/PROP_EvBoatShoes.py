"""P29-05 Case 003 evidence: Percy's boat shoes. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvBoatShoes",
    "brief": "A pair of tan boat shoes, one tipped over to show a wet, sandy sole with a ticket stuck to it. Exam screen hero, seen at 0.4 m.",
    "category": "prop",
    "dims_m": (0.27, 0.31, 0.32),
    "tris": (300, 1300),
    "swatches": ['wood', 'offwhite', 'darkwood', 'black', 'mustard', 'navy', 'khaki'],
    "silhouette": "one shoe standing, one propped up on its heel showing the sole",
    "parts": {
        "primary": "two shoe bodies, two soles",
        "secondary": "laces, heel stitching, black sand, docking ticket",
    },
    "materials": "wood leather, offwhite soles, black sand, mustard ticket",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


OUT = [(-0.042, 0.13), (-0.05, 0.08), (-0.036, 0.0), (-0.052, -0.08), (-0.045, -0.125), (-0.018, -0.15),
       (0.018, -0.15), (0.045, -0.125), (0.05, -0.08), (0.038, 0.0), (0.046, 0.08), (0.04, 0.13), (0.0, 0.145)]


def _shoe(tag):
    k = lambda s: [(x * s, y * s) for x, y in OUT]
    sole = nk.flat(f"sh_sole{tag}", k(1.05), 0.024, swatch="offwhite")
    side = [(-0.147, 0.022), (0.138, 0.022), (0.145, 0.095), (0.12, 0.1), (0.03, 0.078), (-0.04, 0.074), (-0.11, 0.058), (-0.143, 0.044)]
    upper = nk.extrude(f"sh_up{tag}", side, 0.082, axis="X", swatch="wood", bevel=0.014)
    hole = nk.flat(f"sh_hole{tag}", [(-0.026, 0.115), (-0.028, 0.03), (0.0, 0.012), (0.028, 0.03), (0.026, 0.115), (0, 0.125)], 0.01, swatch="darkwood")
    hole.rotation_euler = (0.22, 0, 0)
    nk.place(hole, (0, 0, 0.0755))
    return [sole, upper, hole]


def _laces(tag):
    out = []
    for i, (y, z) in enumerate(((0.0, 0.073), (-0.026, 0.071), (-0.052, 0.067))):
        out.append(nk.rbox(f"sh_lace{tag}{i}", (0.062, 0.009, 0.009), loc=(0, y, z), swatch="offwhite", radius=0.004, segments=1))
    out.append(nk.rbox(f"sh_heel{tag}", (0.035, 0.006, 0.04), loc=(0, 0.141, 0.045), swatch="navy", radius=0.002, segments=1))
    return out


def _group(objs, loc, rot):
    o = nk.join(objs[0].name, objs)
    nk.place(o, o.location.copy())  # bake the pivot to the origin before turning the whole shoe
    o.rotation_euler = rot
    return nk.place(o, loc)


def blockout():
    return [_group(_shoe("a"), (-0.09, 0.0, 0), (0, 0, 0.18)), _group(_shoe("b"), (0.055, 0.0, 0.145), (-math.pi / 2 + 0.16, 0, -0.1))]


def detail(parts):
    parts.append(_group(_laces("a"), (-0.09, 0.0, 0), (0, 0, 0.18)))
    tip = _laces("b")
    for i, (x, y, r) in enumerate(((0.015, -0.09, 0.02), (-0.02, 0.06, 0.016), (0.022, 0.1, 0.014))):
        tip.append(nk.lathe(f"sh_sand{i}", [(r, 0), (r * 0.7, -0.006), (0, -0.007)], loc=(x, y, 0.0), verts=7, swatch="black"))
    tip.append(nk.box("sh_ticket", (0.05, 0.075, 0.003), loc=(0.0, -0.012, -0.004), swatch="mustard"))
    tip.append(nk.box("sh_tline", (0.034, 0.008, 0.002), loc=(0.0, -0.028, -0.0055), swatch="navy"))
    tip.append(nk.box("sh_tline2", (0.034, 0.014, 0.002), loc=(0.0, 0.0, -0.0055), swatch="navy"))
    parts.append(_group(tip, (0.055, 0.0, 0.145), (-math.pi / 2 + 0.16, 0, -0.1)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
