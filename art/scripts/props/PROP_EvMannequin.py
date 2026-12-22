"""P29-05 Case 005 evidence: the autopsy stand-in. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvMannequin",
    "brief": "Tailor's dummy the lab uses instead of showing a body: X on the head, tag on the wrist, breast pocket. Comedy, never gory. Exam screen hero, seen at 0.6 m.",
    "category": "prop",
    "dims_m": (0.37, 0.27, 0.74),
    "tris": (350, 1400),
    "swatches": ['cream', 'navy', 'offwhite', 'red', 'gold', 'darkwood', 'steel'],
    "silhouette": "a bust with one arm out and a big sticker on its head",
    "parts": {
        "primary": "head, torso, arm, stand",
        "secondary": "tape X, brass flakes, wrist tag, breast pocket, lapels",
    },
    "materials": "cream dummy, navy blazer, red X, gold flakes",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    torso = nk.lathe("mq_torso", [(0, 0), (0.1, 0), (0.115, 0.04), (0.125, 0.18), (0.11, 0.25), (0.04, 0.29), (0, 0.29)], loc=(0, 0, 0.18), verts=12, swatch="navy")
    torso.scale = (1.15, 0.8, 1)
    nk.apply_transforms(torso)
    return [torso, nk.lathe("mq_neck", [(0.036, 0), (0.036, 0.08), (0, 0.08)], loc=(0, 0, 0.45), verts=10, swatch="cream"),
            nk.sphere("mq_head", 0.105, loc=(0, 0, 0.61), swatch="cream", segments=14, rings=9, scale=(0.86, 0.95, 1.18)),
            nk.lathe("mq_arm", [(0, 0), (0.042, 0.01), (0.036, 0.15), (0, 0.15)], loc=(-0.12, -0.0, 0.42), verts=10, swatch="navy", rot=(math.pi, 0.5, 0)),
            nk.lathe("mq_stand", [(0, 0), (0.12, 0), (0.12, 0.018), (0.02, 0.03), (0.02, 0.2), (0, 0.2)], verts=14, swatch="darkwood")]


def detail(parts):
    parts += [nk.lathe("mq_fore", [(0, 0), (0.03, 0.005), (0.024, 0.1), (0, 0.1)], loc=(-0.188, 0, 0.292), verts=10, swatch="cream", rot=(math.pi / 2 + 0.35, 0, 0)),
              nk.sphere("mq_hand", 0.032, loc=(-0.188, -0.12, 0.255), swatch="cream", segments=8, rings=6, scale=(1, 1.1, 0.7)),
              nk.lathe("mq_cuff", [(0.03, 0), (0.033, 0.004), (0.033, 0.012), (0.03, 0.016)], loc=(-0.188, -0.075, 0.264), verts=10, swatch="offwhite", rot=(math.pi / 2 + 0.35, 0, 0)),
              nk.box("mq_tag", (0.035, 0.003, 0.05), loc=(-0.188, -0.09, 0.19), swatch="offwhite"),
              nk.box("mq_pocket", (0.05, 0.012, 0.008), loc=(0.06, -0.094, 0.385), swatch="offwhite"),
              nk.box("mq_pocket2", (0.05, 0.008, 0.045), loc=(0.06, -0.094, 0.338), swatch="steel"),
              nk.extrude("mq_shirt", [(-0.035, 0.44), (0.0, 0.3), (0.035, 0.44)], 0.02, loc=(0, -0.086, 0), swatch="offwhite"),
              nk.extrude("mq_tie", [(-0.01, 0.435), (-0.014, 0.35), (0, 0.325), (0.014, 0.35), (0.01, 0.435)], 0.01, loc=(0, -0.1, 0), swatch="red")]
    # the tape X on the back-side of the head, turned a little to the front so the exam view shows it
    for i, a in enumerate((0.785, -0.785)):
        t = nk.box(f"mq_x{i}", (0.085, 0.006, 0.02), swatch="red")
        t.rotation_euler = (0, a, 0)
        nk.place(t, (0, 0, 0))
        t.rotation_euler = (-0.35, 0, 0.45)
        parts.append(nk.place(t, (0.044, -0.083 - 0.004 * i, 0.655)))
    for i, (x, z) in enumerate(((0.082, 0.69), (0.012, 0.705), (0.078, 0.628))):
        parts.append(nk.sphere(f"mq_flake{i}", 0.008, loc=(x, -0.078 if x < 0.05 else -0.062, z), swatch="gold", segments=5, rings=3))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
