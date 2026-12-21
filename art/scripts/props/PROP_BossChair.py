"""B05 The Supervisor's high-backed chair, always turned away so nobody ever sees who is in it. Its back faces -Y. Seen from 2 to 8 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_BossChair",
    "brief": "The Supervisor's high-backed chair, always turned away so nobody ever sees who is in it. Its back faces -Y. Seen from 2 to 8 m.",
    "category": "furniture",
    "dims_m": (0.76, 0.72, 1.45),
    "tris": (200, 900),
    "swatches": ["black", "charcoal", "steel", "gold", "darkwood"],
    "silhouette": "tall winged back that hides whoever sits in it",
    "parts": {
        "primary": "tall back, seat, star base",
        "secondary": "wings, button studs, arms, castors, gas lift",
    },
    "materials": "black leather, gold studs, steel lift",
    "collision": "none",
}


def blockout():
    back = [(-0.30, 0.50), (0.30, 0.50), (0.34, 0.80), (0.34, 1.25), (0.24, 1.41), (0.0, 1.45), (-0.24, 1.41), (-0.34, 1.25), (-0.34, 0.80)]
    return [
        nk.extrude("bc_back", back, 0.12, loc=(0, -0.26, 0), swatch="charcoal", bevel=0.03),
        nk.rbox("bc_seat", (0.62, 0.56, 0.14), loc=(0, 0.02, 0.42), swatch="charcoal", radius=0.04, segments=1),
        nk.cylinder("bc_lift", 0.035, 0.36, loc=(0, 0, 0.08), verts=8, swatch="steel"),
    ]


def detail(parts):
    for i in range(5):
        a = math.radians(90 + i * 72)
        leg = nk.box(f"bc_leg{i}", (0.32, 0.055, 0.045), loc=(0, 0, -0.02), swatch="darkwood")
        leg.rotation_euler = (0, 0, a)
        nk.apply_transforms(leg)
        parts.append(nk.place(leg, (math.cos(a) * 0.16, math.sin(a) * 0.16, 0.08)))
        parts.append(nk.sphere(f"bc_castor{i}", 0.036, loc=(math.cos(a) * 0.31, math.sin(a) * 0.31, 0.036), swatch="black", segments=6, rings=4))
    for s in (-1, 1):
        parts += [nk.rbox(f"bc_wing{s}", (0.07, 0.22, 0.52), loc=(0.335 * s, -0.16, 0.82), swatch="black", radius=0.025, segments=1),
                  nk.rbox(f"bc_arm{s}", (0.08, 0.42, 0.06), loc=(0.34 * s, 0.05, 0.68), swatch="darkwood", radius=0.02, segments=1),
                  nk.box(f"bc_post{s}", (0.05, 0.06, 0.24), loc=(0.33 * s, 0.14, 0.46), swatch="black")]
    for x, z in ((-0.14, 1.18), (0.14, 1.18), (0, 1.03), (-0.14, 0.88), (0.14, 0.88), (0, 0.73)):
        parts.append(nk.box(f"bc_stud{x}{z}", (0.034, 0.014, 0.034), loc=(x, -0.322, z), swatch="gold"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
