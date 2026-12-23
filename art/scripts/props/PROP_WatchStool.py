"""P26-03 The Lead's tall stool by the one-way window. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_WatchStool",
    "brief": "A tall wooden stool with a squashed coral cushion, where the Lead sits to watch an interview through the glass; seen at 1 m.",
    "category": "furniture",
    "dims_m": (0.44, 0.44, 0.75),
    "tris": (150, 900),
    "swatches": ["wood", "darkwood", "coral", "mustard", "steel"],
    "silhouette": "four splayed legs, a foot ring and a fat round cushion",
    "parts": {
        "primary": "seat board, cushion, four splayed legs",
        "secondary": "foot ring, cushion button, a patch where it wore through, rubber feet",
    },
    "materials": "wood board and legs, darkwood feet, steel ring, coral cushion with a mustard patch",
    "collision": "box",
}


def blockout():
    p = [nk.cylinder("ws_board", 0.17, 0.035, loc=(0, 0, 0.62), verts=16, swatch="wood"),
         nk.lathe("ws_cushion", [(0, 0), (0.15, 0), (0.178, 0.03), (0.172, 0.065), (0.12, 0.09), (0.02, 0.082), (0, 0.075)], loc=(0, 0, 0.655), verts=12, swatch="coral")]
    for i, (sx, sy) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]):
        leg = nk.cylinder(f"ws_leg{i}", 0.02, 0.64, verts=8, swatch="wood")
        leg.rotation_euler = (0.115 * sy * 1.0, -0.115 * sx, 0)
        nk.place(leg, (sx * 0.15, sy * 0.15, 0.323))
        p.append(leg)
    return p


def detail(parts):
    for leg in parts[2:]:
        nk.paint(leg, "darkwood", lambda c, n: n.z < -0.5)
    parts += [
        nk.torus("ws_ring", 0.232, 0.011, loc=(0, 0, 0.24), swatch="steel", verts=20, sides=6),
        nk.sphere("ws_button", 0.016, loc=(0, 0, 0.734), swatch="mustard", segments=8, rings=5, scale=(1, 1, 0.6)),
        nk.rbox("ws_patch", (0.075, 0.012, 0.045), (0.02, -0.172, 0.683), "mustard", 0.004, 1),
    ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
