"""P29-05 Case 006 evidence: Kevin's red wagon. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvWagon",
    "brief": "Red pull-along wagon with a furry blanket, a note peeking out and a homemade sticker. Exam screen hero, seen at 0.6 m.",
    "category": "prop",
    "dims_m": (0.78, 0.36, 0.46),
    "tris": (400, 1700),
    "swatches": ['red', 'black', 'white', 'steel', 'blue', 'hair_ginger', 'offwhite', 'mustard'],
    "silhouette": "a red tray on four wheels with a raised pull handle",
    "parts": {
        "primary": "tray, 4 wheels, handle, blanket",
        "secondary": "fur tufts, note, sticker, rims, hubs, grip",
    },
    "materials": "red tray, black tyres, blue blanket, orange fur",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def _wheel(x, y):
    s = -1 if y < 0 else 1
    w = nk.lathe(f"wg_w{x}{y}", [(0, -0.018), (0.04, -0.02), (0.07, -0.02), (0.07, 0.02), (0.04, 0.02), (0, 0.018)], loc=(x, y, 0.07), verts=14, swatch="black", rot=(math.pi / 2, 0, 0))
    hub = nk.lathe(f"wg_h{x}{y}", [(0.045, 0), (0.04, 0.006), (0.015, 0.006), (0.012, 0.012), (0, 0.012)], loc=(x, y + s * 0.0185, 0.07), verts=12, swatch="white", rot=(-s * math.pi / 2, 0, 0))
    return [w, hub]


def blockout():
    parts = [nk.rbox("wg_floor", (0.5, 0.28, 0.02), loc=(0.06, 0, 0.11), swatch="red", radius=0.006, segments=1)]
    for n, sz, loc in (("f", (0.52, 0.018, 0.1), (0.06, -0.14, 0.11)), ("b", (0.52, 0.018, 0.1), (0.06, 0.14, 0.11)),
                       ("l", (0.018, 0.28, 0.1), (-0.192, 0, 0.11)), ("r", (0.018, 0.28, 0.1), (0.312, 0, 0.11))):
        parts.append(nk.rbox("wg_side" + n, sz, loc=loc, swatch="red", radius=0.007, segments=1))
    for x in (-0.12, 0.24):
        for y in (-0.15, 0.15):
            parts += _wheel(x, y)
    parts.append(nk.lathe("wg_pole", [(0.01, 0), (0.01, 0.38), (0, 0.38)], loc=(-0.21, 0, 0.1), verts=8, swatch="steel", rot=(0, -0.45, 0)))
    return parts


def detail(parts):
    parts += [nk.rbox("wg_grip", (0.03, 0.12, 0.03), loc=(-0.376, 0, 0.43), swatch="black", radius=0.012),
              nk.rbox("wg_lip", (0.53, 0.026, 0.014), loc=(0.06, -0.142, 0.206), swatch="white", radius=0.005, segments=1),
              nk.rbox("wg_lip2", (0.53, 0.026, 0.014), loc=(0.06, 0.142, 0.206), swatch="white", radius=0.005, segments=1),
              nk.rbox("wg_blanket", (0.34, 0.24, 0.085), loc=(0.12, 0, 0.128), swatch="blue", radius=0.035),
              nk.rbox("wg_fold", (0.13, 0.05, 0.075), loc=(0.17, -0.143, 0.15), swatch="blue", radius=0.016),
              nk.rbox("wg_sticker", (0.12, 0.006, 0.055), loc=(-0.1, -0.1505, 0.133), swatch="mustard", radius=0.002, segments=1),
              nk.box("wg_st1", (0.08, 0.003, 0.009), loc=(-0.1, -0.154, 0.166), swatch="black"),
              nk.box("wg_st2", (0.055, 0.003, 0.009), loc=(-0.1, -0.154, 0.147), swatch="black")]
    note = nk.box("wg_note", (0.075, 0.09, 0.004), swatch="offwhite")
    note.rotation_euler = (0, 0.25, 0.4)
    parts.append(nk.place(note, (-0.07, -0.05, 0.155)))
    for i, (x, y, z) in enumerate(((0.06, -0.06, 0.212), (0.15, 0.03, 0.214), (0.22, -0.05, 0.211), (0.1, 0.07, 0.212), (0.2, -0.17, 0.2))):
        parts.append(nk.cone(f"wg_fur{i}", 0.013, 0.0, 0.026, loc=(x, y, z - 0.004), verts=5, swatch="hair_ginger", rot=(0.5 - i * 0.2, 0.4, 0)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
