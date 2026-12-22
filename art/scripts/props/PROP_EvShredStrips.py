"""P29-05 Case 002 evidence: a payroll page put back together from shredder strips. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvShredStrips",
    "brief": "Taped-together shredded page on a backing board with a green signature. Exam screen hero, seen at 0.4 m.",
    "category": "prop",
    "dims_m": (0.44, 0.031, 0.52),
    "tris": (200, 1100),
    "swatches": ['khaki', 'offwhite', 'charcoal', 'plant', 'sky', 'wood', 'steel'],
    "silhouette": "a page made of uneven vertical strips on a brown board",
    "parts": {
        "primary": "backing board, eleven paper strips",
        "secondary": "typed lines, green signature, doodle, coffee ring, tape",
    },
    "materials": "khaki board, offwhite strips, green ink, sky tape",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


OFFS = [0.004, -0.008, 0.006, 0.0, -0.005, 0.009, -0.003, 0.005, -0.009, 0.002, -0.004]


def blockout():
    parts = [nk.rbox("ss_board", (0.44, 0.02, 0.52), loc=(0, 0.02, 0), swatch="khaki", radius=0.008, segments=1)]
    for i, o in enumerate(OFFS):
        parts.append(nk.box(f"ss_strip{i}", (0.029, 0.004, 0.42), loc=(-0.165 + i * 0.033, 0.007 - 0.001 * (i % 2), 0.05 + o), swatch="offwhite"))
    return parts


def _bits(z, x0, x1, h, swatch):
    out = []
    for i, o in enumerate(OFFS):
        x = -0.165 + i * 0.033
        if x0 <= x <= x1:
            out.append(nk.box(f"ss_b{z}{i}", (0.0285, 0.002, h), loc=(x, 0.0035, z + o), swatch=swatch))
    return out


def detail(parts):
    parts += _bits(0.41, -0.17, 0.05, 0.022, "charcoal")
    for z, x1 in ((0.365, 0.17), (0.335, 0.1), (0.305, 0.17), (0.2, 0.0), (0.17, 0.05)):
        parts += _bits(z, -0.17, x1, 0.009, "steel")
    parts += _bits(0.24, -0.14, 0.02, 0.016, "plant")   # the approval line, green ink
    # margin doodle: a hot dog truck (wheel, van, window)
    parts += [nk.box("ss_van", (0.075, 0.002, 0.034), loc=(0.125, 0.0022, 0.385), swatch="plant"),
              nk.box("ss_win", (0.02, 0.002, 0.014), loc=(0.145, 0.0008, 0.398), swatch="offwhite")]
    for x in (0.105, 0.145):
        parts.append(nk.lathe(f"ss_wh{x}", [(0.01, 0), (0.01, 0.003), (0, 0.003)], loc=(x, 0.0036, 0.382), verts=8, swatch="plant", rot=(math.pi / 2, 0, 0)))
    # a coffee ring
    parts.append(nk.lathe("ss_ring", [(0.03, 0), (0.03, 0.003), (0.023, 0.003), (0.023, 0), (0.03, 0)], loc=(0.03, 0.004, 0.115), verts=14, swatch="wood", rot=(math.pi / 2, 0, 0), caps=False))
    for i, (x, z, rw) in enumerate(((-0.16, 0.455, 0.09), (0.15, 0.455, 0.09), (-0.16, 0.04, 0.09), (0.15, 0.04, 0.09), (0.0, 0.275, 0.35))):
        parts.append(nk.box(f"ss_tape{i}", (rw, 0.002, 0.018), loc=(x, 0.0005, z), swatch="sky"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
