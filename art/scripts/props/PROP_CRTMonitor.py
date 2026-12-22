"""P29-04 Station computer: a chunky dark CRT (P30: charcoal, like the desks in the style target). Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CRTMonitor",
    "brief": "Desk computer for every role station. Replaces the flat PROP_Monitor there. Screen faces -Y; Godot adds the picture. Seen from 0.6 to 6 m.",
    "category": "prop",
    "dims_m": (0.54, 0.36, 0.46),
    "tris": (250, 1000),
    "swatches": ['cream', 'beige', 'black', 'charcoal', 'mint', 'coral', 'mustard'],
    "silhouette": "a deep rounded box with a thick frame round a dark screen",
    "parts": {
        "primary": "front frame, tapered back, stand",
        "secondary": "screen inset, chin with buttons, vents, power light, sticky note",
    },
    "materials": "charcoal case, black back and screen, brass badge, mint light",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


F = -0.17   # y of the front face


def blockout():
    frame = nk.rbox("cr_frame", (0.54, 0.12, 0.43), loc=(0, F + 0.06, 0.03), swatch="charcoal", radius=0.028)
    back = nk.extrude("cr_back", [(-0.055, 0.05), (0.12, 0.09), (0.18, 0.12), (0.18, 0.34), (0.12, 0.4), (-0.055, 0.44)], 0.42, axis="X", swatch="black", bevel=0.02)
    return [frame, back, nk.lathe("cr_foot", [(0, 0), (0.13, 0), (0.12, 0.018), (0.08, 0.05), (0, 0.05)], loc=(0, 0.0, 0), verts=14, swatch="black")]


def detail(parts):
    parts += [nk.rbox("cr_lip", (0.47, 0.012, 0.335), loc=(0, F - 0.002, 0.105), swatch="black", radius=0.005, segments=1),
              nk.box("cr_screen", (0.42, 0.006, 0.29), loc=(0, F - 0.0065, 0.127), swatch="black"),
              nk.rbox("cr_badge", (0.1, 0.006, 0.02), loc=(0, F - 0.0015, 0.066), swatch="gold", radius=0.002, segments=1),
              nk.lathe("cr_led", [(0.007, 0), (0.007, 0.004), (0, 0.005)], loc=(0.17, F, 0.075), verts=8, swatch="mint", rot=(math.pi / 2, 0, 0)),
              nk.lathe("cr_power", [(0.014, 0), (0.012, 0.008), (0, 0.008)], loc=(0.21, F, 0.075), verts=10, swatch="beige", rot=(math.pi / 2, 0, 0)),
              nk.box("cr_note", (0.06, 0.003, 0.06), loc=(-0.224, F - 0.0095, 0.385), swatch="mustard")]
    for i in range(3):
        parts.append(nk.rbox(f"cr_btn{i}", (0.022, 0.008, 0.012), loc=(-0.21 + i * 0.032, F - 0.002, 0.07), swatch="coral" if i == 0 else "beige", radius=0.003, segments=1))
        parts.append(nk.box(f"cr_vent{i}", (0.28, 0.006, 0.012), loc=(0, 0.18, 0.18 + i * 0.045), swatch="charcoal"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
