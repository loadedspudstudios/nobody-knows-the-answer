"""P29-05 Case 006 evidence: the tuna can under the hedge. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvTunaCan",
    "brief": "Empty open tuna can with its lid curled up, a fish label and small sticky prints. Print Compare hero, seen at 0.3 m.",
    "category": "prop",
    "dims_m": (0.2, 0.24, 0.21),
    "tris": (200, 900),
    "swatches": ['steel', 'blue', 'mustard', 'offwhite', 'white', 'khaki', 'charcoal'],
    "silhouette": "a squat can with a peeled lid standing up",
    "parts": {
        "primary": "can, label band, lid",
        "secondary": "ring pull, fish, sticky finger dots, last flakes",
    },
    "materials": "steel can, blue label, mustard fish",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    can = nk.lathe("tc_can", [(0, 0), (0.095, 0), (0.1, 0.006), (0.1, 0.07), (0.095, 0.076), (0.088, 0.076), (0.088, 0.012), (0, 0.012)], verts=18, swatch="steel")
    lid = nk.lathe("tc_lid", [(0, 0), (0.086, 0), (0.086, 0.006), (0, 0.006)], loc=(0, 0.1, 0.128), verts=18, swatch="white", rot=(math.pi / 2 - 0.32, 0, 0))
    return [can, nk.lathe("tc_label", [(0.1015, 0.014), (0.1015, 0.06)], verts=18, swatch="blue", caps=False), lid]


def detail(parts):
    parts += [nk.sphere("tc_fish", 0.022, loc=(0, -0.1, 0.038), swatch="mustard", segments=10, rings=6, scale=(1.5, 0.3, 0.75)),
              nk.extrude("tc_tail", [(0.026, 0.038), (0.05, 0.052), (0.044, 0.038), (0.05, 0.024)], 0.006, loc=(0, -0.0985, 0), swatch="mustard"),
              nk.sphere("tc_eye", 0.004, loc=(-0.018, -0.107, 0.042), swatch="charcoal", segments=6, rings=4),
              nk.lathe("tc_pull", [(0.018, 0), (0.018, 0.004), (0.011, 0.004), (0.011, 0), (0.018, 0)], loc=(0.0, 0.106, 0.18), verts=10, swatch="steel", rot=(math.pi / 2 - 0.32, 0, 0), caps=False),
              nk.sphere("tc_flake1", 0.02, loc=(0.03, 0.02, 0.014), swatch="khaki", segments=6, rings=4, scale=(1.3, 0.8, 0.5)),
              nk.sphere("tc_flake2", 0.014, loc=(-0.035, -0.015, 0.014), swatch="khaki", segments=6, rings=4, scale=(1.2, 1, 0.5))]
    for i in range(3):
        a = -math.pi / 2 + 0.75 + i * 0.16
        parts.append(nk.sphere(f"tc_dab{i}", 0.009, loc=(0.1 * math.cos(a), 0.1 * math.sin(a), 0.036 + 0.006 * (i % 2)), swatch="offwhite", segments=6, rings=4, scale=(0.7, 0.7, 1.1)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
