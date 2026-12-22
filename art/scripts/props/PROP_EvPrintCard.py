"""P29-05 Shared evidence: a lifted fingerprint card. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvPrintCard",
    "brief": "Evidence card with one big dusted print under tape, for lifts without a model of their own. Print Compare, seen at 0.3 m.",
    "category": "prop",
    "dims_m": (0.3, 0.05, 0.24),
    "tris": (150, 900),
    "swatches": ['offwhite', 'charcoal', 'sky', 'red', 'steel'],
    "silhouette": "a standing card with a giant fingerprint",
    "parts": {
        "primary": "card, easel foot",
        "secondary": "ridge loops, tape strip, header, ruled lines",
    },
    "materials": "offwhite card, charcoal ridges, sky tape",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    return [nk.rbox("pc_card", (0.3, 0.012, 0.235), loc=(0, 0, 0.005), swatch="offwhite", radius=0.004, segments=1),
            nk.rbox("pc_foot", (0.14, 0.045, 0.02), loc=(0, 0.0, 0), swatch="steel", radius=0.005, segments=1)]


def detail(parts):
    f = -0.0065
    for i, r in enumerate((0.066, 0.05, 0.034, 0.018)):
        ring = nk.lathe(f"pc_ridge{i}", [(r, 0), (r, 0.003), (r - 0.008, 0.003), (r - 0.008, 0), (r, 0)], verts=16, swatch="charcoal", rot=(math.pi / 2, 0, 0), caps=False)
        ring.scale = (0.78, 1, 1.08)
        nk.apply_transforms(ring)
        parts.append(nk.place(ring, (-0.06, f, 0.108 - i * 0.004)))
    parts += [nk.box("pc_tape", (0.03, 0.004, 0.17), loc=(-0.135, -0.0075, 0.025), swatch="sky"),
              nk.box("pc_tape2", (0.03, 0.004, 0.17), loc=(0.015, -0.0075, 0.025), swatch="sky"),
              nk.box("pc_head", (0.26, 0.003, 0.018), loc=(0, -0.0072, 0.208), swatch="red")]
    for i, wd in enumerate((0.09, 0.07, 0.09, 0.05)):
        parts.append(nk.box(f"pc_line{i}", (wd, 0.003, 0.007), loc=(0.045 + wd / 2, -0.0072, 0.165 - i * 0.03), swatch="steel"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
