"""B23 An office chair tuned for racing: bucket back, stripe, whip flag. Break Room chair racing. The back is on the -Y side, like PROP_OfficeChair."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_RaceChair",
    "brief": "An office chair tuned for racing: bucket back, stripe, whip flag. Break Room chair racing.",
    "category": "furniture",
    "dims_m": (0.66, 0.7, 1.45),
    "tris": (250, 900),
    "swatches": ['charcoal', 'steel', 'black', 'red', 'offwhite', 'mustard'],
    "silhouette": "office chair with a tall whip flag",
    "parts": {
        "primary": "star base, seat, bucket back, flag pole",
        "secondary": "castors, white stripe, side bolsters, handles, mustard flag",
    },
    "materials": "red shell, white stripe, mustard flag",
    "collision": "box",
}


def blockout():
    return [
        nk.cylinder("rc_lift", 0.035, 0.32, loc=(0, 0, 0.08), verts=8, swatch="steel"),
        nk.rbox("rc_seat", (0.52, 0.52, 0.1), loc=(0, 0, 0.4), swatch="red", radius=0.035, segments=1),
        nk.rbox("rc_back", (0.5, 0.09, 0.56), loc=(0, -0.26, 0.48), swatch="red", radius=0.04, segments=1),
        nk.cylinder("rc_pole", 0.008, 0.95, loc=(0.2, -0.32, 0.5), verts=5, swatch="steel"),
    ]


def detail(parts):
    for i in range(5):
        a = math.radians(90 + i * 72)
        leg = nk.box(f"rc_leg{i}", (0.3, 0.05, 0.04), loc=(0, 0, -0.02), swatch="charcoal")
        leg.rotation_euler = (0, 0, a)
        nk.apply_transforms(leg)
        parts.append(nk.place(leg, (math.cos(a) * 0.15, math.sin(a) * 0.15, 0.08)))
        parts.append(nk.sphere(f"rc_castor{i}", 0.04, loc=(math.cos(a) * 0.29, math.sin(a) * 0.29, 0.04), swatch="black", segments=6, rings=4))
    parts += [nk.box("rc_stripe_b", (0.12, 0.1, 0.5), loc=(0, -0.262, 0.52), swatch="offwhite"),
              nk.box("rc_stripe_s", (0.12, 0.42, 0.012), loc=(0, 0.03, 0.495), swatch="offwhite")]
    parts.append(nk.extrude("rc_flag", [(-0.32, 1.28), (-0.32, 1.44), (-0.08, 1.36)], 0.012, loc=(0.2, 0, 0), axis="X", swatch="mustard"))
    for s in (-1, 1):
        parts += [nk.rbox(f"rc_bol{s}", (0.07, 0.4, 0.1), loc=(0.27 * s, -0.02, 0.46), swatch="charcoal", radius=0.02, segments=1)]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
