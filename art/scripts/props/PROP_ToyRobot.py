"""P28-09 Desk item: the wind-up robot. Your replacement, says the box. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyRobot",
    "brief": "A boxy tin robot with a big gold key in its back, a dial on its chest and very short legs.",
    "category": "prop",
    "dims_m": (0.11, 0.09, 0.16),
    "tris": (150, 500),
    "swatches": ["coral", "steel", "mustard", "gold", "charcoal", "offwhite"],
    "silhouette": "a boxy robot with a wind-up key sticking out of its back",
    "parts": {
        "primary": "body, head, feet, key",
        "secondary": "arms, eyes, grille, dial, antenna",
    },
    "materials": "coral body, steel head and arms, gold key",
    "collision": "box (DeskToy)",
}

def blockout():
    return [
        nk.rbox("to_body", (0.068, 0.046, 0.062), loc=(0, 0, 0.026), swatch="coral", radius=0.006),
        nk.rbox("to_head", (0.052, 0.042, 0.040), loc=(0, 0, 0.092), swatch="steel", radius=0.006),
        nk.rbox("to_footL", (0.028, 0.052, 0.024), loc=(-0.019, -0.005, 0), swatch="charcoal", radius=0.005),
        nk.rbox("to_footR", (0.028, 0.052, 0.024), loc=(0.019, -0.005, 0), swatch="charcoal", radius=0.005),
        nk.cylinder("to_shaft", 0.005, 0.03, loc=(0, 0.034, 0.042), verts=8, swatch="gold", rot=(math.pi / 2, 0, 0)),
    ]


def detail(parts):
    parts += [
        nk.cylinder("to_neck", 0.013, 0.008, loc=(0, 0, 0.086), verts=10, swatch="charcoal"),
        nk.cylinder("to_ant", 0.003, 0.018, loc=(0, 0, 0.131), verts=6, swatch="charcoal"),
        nk.sphere("to_bulb", 0.0075, loc=(0, 0, 0.152), swatch="mustard", segments=8, rings=6),
        nk.cylinder("to_dial", 0.015, 0.006, loc=(0, -0.025, 0.057), verts=12, swatch="offwhite", rot=(math.pi / 2, 0, 0)),
        nk.box("to_needle", (0.003, 0.003, 0.013), loc=(0.002, -0.028, 0.058), swatch="charcoal"),
        nk.box("to_mouth", (0.028, 0.004, 0.007), loc=(0, -0.021, 0.098), swatch="charcoal"),
    ]
    for s in (-1, 1):
        parts += [
            nk.torus(f"to_wing{s}", 0.013, 0.0045, loc=(s * 0.013, 0.050, 0.057), swatch="gold", rot=(math.pi / 2, 0, 0), verts=12, sides=6),
            nk.cylinder(f"to_eye{s}", 0.008, 0.006, loc=(s * 0.013, -0.022, 0.113), verts=10, swatch="mustard", rot=(math.pi / 2, 0, 0)),
            nk.rbox(f"to_arm{s}", (0.015, 0.018, 0.044), loc=(s * 0.043, -0.002, 0.036), swatch="steel", radius=0.005),
            nk.sphere(f"to_hand{s}", 0.011, loc=(s * 0.045, -0.002, 0.034), swatch="mustard", segments=6, rings=5),
        ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
