"""B33 Deadline, the office cat: the flying half of the two-frame run, all four legs thrown out. Faces -Y."""
import nkta_helpers as nk
import cat_parts as cat

PLAN = {
    "name": "PROP_CatStretch",
    "brief": "Deadline, the office cat, at full stretch in mid-gallop. Swapped with PROP_CatStand while it runs. Seen from 1 to 8 m, always moving.",
    "category": "prop",
    "dims_m": (0.215, 0.85, 0.35),
    "tris": (300, 1100),
    "swatches": ["hair_ginger", "hair_brown", "cream", "coral", "gold", "black", "navy"],
    "silhouette": "long flat cat, legs front and back, tail streaming behind",
    "parts": {
        "primary": "stretched body, head, four thrown-out legs, tail",
        "secondary": "muzzle, ears, eyes, stripes, cream socks, collar with a bell",
    },
    "materials": "same as PROP_CatStand",
    "collision": "none",
}


def blockout():
    parts = [
        nk.rbox("cat_body", (0.165, 0.42, 0.135), loc=(0, 0.03, 0.105), swatch=cat.FUR, radius=0.04, segments=2),
        nk.extrude("cat_tail", [(0.20, 0.175), (0.225, 0.17), (0.33, 0.215), (0.44, 0.225), (0.45, 0.262), (0.32, 0.255), (0.20, 0.215)],
                   0.042, swatch=cat.FUR, bevel=0.008, axis="X"),
    ]
    for s in (-1, 1):
        parts += cat.leg(f"cat_f{s}", 0.052 * s, (-0.12, 0.155), (-0.27, 0.035))
        parts += cat.leg(f"cat_b{s}", 0.052 * s, (0.17, 0.155), (0.33, 0.025))
    return parts


def detail(parts):
    nk.paint(parts[0], cat.BELLY, lambda c, n: n.z < -0.6)
    nk.paint(parts[1], cat.STRIPE, lambda c, n: c.y > 0.36)
    return parts + cat.head((0, -0.235, 0.135)) + cat.collar((0, -0.155, 0.12), (0.15, 0.035, 0.12)) + cat.stripes([-0.06, 0.03, 0.12], 0.173, 0.247, 0.06)


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
