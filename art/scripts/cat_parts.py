"""Shared pieces of the office cat, so its poses (PROP_CatStand, PROP_CatStretch, PROP_CatNap) stay the same animal.
Faces -Y. Every part is its own closed shape that overlaps its neighbour; no two faces share a plane."""
import math
import nkta_helpers as nk

FUR, STRIPE, BELLY = "hair_ginger", "hair_brown", "cream"


def head(at, eyes_open=True):
    """Big square head with ears, muzzle, nose and eyes. `at` is the middle of the head's underside."""
    x, y, z = at
    parts = [
        nk.rbox("cat_head", (0.215, 0.17, 0.165), loc=(x, y, z), swatch=FUR, radius=0.035, segments=2),
        nk.rbox("cat_muzzle", (0.112, 0.06, 0.068), loc=(x, y - 0.082, z + 0.017), swatch=BELLY, radius=0.02, segments=1),
        nk.box("cat_nose", (0.032, 0.014, 0.02), loc=(x, y - 0.112, z + 0.066), swatch="coral"),
        nk.box("cat_brow", (0.03, 0.09, 0.012), loc=(x, y - 0.012, z + 0.158), swatch=STRIPE),
    ]
    for s in (-1, 1):
        parts += [
            nk.cone(f"cat_ear{s}", 0.052, 0.004, 0.085, loc=(x + 0.068 * s, y + 0.012, z + 0.148), verts=4, swatch=FUR, rot=(0, 0, math.radians(45))),
            nk.cone(f"cat_earin{s}", 0.03, 0.003, 0.055, loc=(x + 0.068 * s, y - 0.014, z + 0.152), verts=4, swatch="coral", rot=(0, 0, math.radians(45))),
        ]
        if eyes_open:
            parts += [
                nk.box(f"cat_eye{s}", (0.046, 0.012, 0.05), loc=(x + 0.06 * s, y - 0.085, z + 0.074), swatch="gold"),
                nk.box(f"cat_pupil{s}", (0.016, 0.012, 0.042), loc=(x + 0.056 * s, y - 0.089, z + 0.078), swatch="black"),
            ]
        else:
            parts.append(nk.box(f"cat_lid{s}", (0.05, 0.012, 0.011), loc=(x + 0.06 * s, y - 0.084, z + 0.086), swatch="black"))
    return parts


def collar(at, size=(0.15, 0.035, 0.13)):
    x, y, z = at
    return [nk.rbox("cat_collar", size, loc=at, swatch="navy", radius=0.012, segments=1),
            nk.sphere("cat_bell", 0.02, loc=(x, y - 0.03, z + 0.012), swatch="gold", segments=6, rings=4)]


def leg(name, x, hip, foot, w=0.056):
    """A straight leg from hip (y, z) to foot (y, z) with a cream sock."""
    (hy, hz), (fy, fz) = hip, foot
    h = w / 2
    o = nk.extrude(name, [(fy - h, fz), (fy + h, fz), (hy + h * 1.25, hz), (hy - h * 1.25, hz)], w, loc=(x, 0, 0), swatch=FUR, bevel=0.008, axis="X")
    paw = nk.rbox(name + "_paw", (w + 0.012, w + 0.028, 0.034), loc=(x, fy - 0.01, fz - 0.002), swatch=BELLY, radius=0.012, segments=1)
    return [o, paw]


def stripes(ys, width, top, drop):
    """Bands over the back, a little proud of the fur."""
    return [nk.box(f"cat_stripe{i}", (width, 0.028, drop), loc=(0, y, top - drop), swatch=STRIPE) for i, y in enumerate(ys)]
