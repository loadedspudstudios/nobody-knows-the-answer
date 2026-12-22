"""B33 Deadline, the office cat: standing. Also the legs-together half of the two-frame run. Faces -Y."""
import nkta_helpers as nk
import cat_parts as cat

PLAN = {
    "name": "PROP_CatStand",
    "brief": "Deadline, the office cat, standing: chunky ginger tabby with a big square head and a tail like a question mark. Seen from 1 to 8 m.",
    "category": "prop",
    "dims_m": (0.215, 0.62, 0.47),
    "tris": (300, 1100),
    "swatches": ["hair_ginger", "hair_brown", "cream", "coral", "gold", "black", "navy"],
    "silhouette": "pointed ears, oversized head, tail straight up with a hook",
    "parts": {
        "primary": "body, head, four legs, tail",
        "secondary": "muzzle, ears, eyes, stripes, cream socks, collar with a bell",
    },
    "materials": "ginger fur, brown stripes, cream muzzle, belly and socks, navy collar",
    "collision": "none",
}


def blockout():
    parts = [
        nk.rbox("cat_body", (0.17, 0.35, 0.155), loc=(0, 0.03, 0.125), swatch=cat.FUR, radius=0.04, segments=2),
        nk.extrude("cat_tail", [(0.155, 0.215), (0.20, 0.215), (0.265, 0.30), (0.275, 0.42), (0.24, 0.465), (0.185, 0.455), (0.19, 0.42), (0.225, 0.42), (0.228, 0.32)],
                   0.042, swatch=cat.FUR, bevel=0.008, axis="X"),
    ]
    for s in (-1, 1):
        parts += cat.leg(f"cat_f{s}", 0.052 * s, (-0.085, 0.17), (-0.095, 0.002))
        parts += cat.leg(f"cat_b{s}", 0.052 * s, (0.145, 0.17), (0.155, 0.002))
    return parts


def detail(parts):
    nk.paint(parts[0], cat.BELLY, lambda c, n: n.z < -0.6)
    nk.paint(parts[1], cat.STRIPE, lambda c, n: c.z > 0.40)
    return parts + cat.head((0, -0.19, 0.205)) + cat.collar((0, -0.115, 0.175)) + cat.stripes([-0.03, 0.045, 0.12], 0.178, 0.287, 0.07)


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
