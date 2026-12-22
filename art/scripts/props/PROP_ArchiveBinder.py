"""PROP_ArchiveBinder: A fat open ring binder of old cases on a slanted reading stand. Read from 0.8 m. Faces -Y."""
import math
import nkta_helpers as nk
from mathutils import Matrix

PLAN = {
    "name": "PROP_ArchiveBinder",
    "brief": "A fat open ring binder of old cases on a slanted reading stand, beside the Case Wall and in the Records Archive. Read from 0.8 m.",
    "category": "furniture",
    "dims_m": (0.66, 0.46, 1.14),
    "tris": (150, 900),
    "swatches": ["darkwood", "wood", "coral", "offwhite", "cream", "steel", "mustard", "mint", "blue"],
    "silhouette": "a lectern with a big open book on it",
    "parts": {
        "primary": "foot, post, slanted top, binder covers",
        "secondary": "two page stacks, 3 rings, page tabs, ledge",
    },
    "materials": "dark wood stand, wood top, coral binder, off-white pages, coloured tabs",
    "collision": "box",
}
LEAN = math.radians(24)


def _tilted(o):
    """Everything on the top is built flat around the origin, then leaned back and set on the post."""
    nk.apply_transforms(o)
    turn = Matrix.Translation((0, 0, 0.93)) @ Matrix.Rotation(LEAN, 4, "X")
    o.data.transform(o.matrix_world.inverted() @ turn @ o.matrix_world)
    return o


def blockout():
    return [
        nk.rbox("ab_foot", (0.46, 0.42, 0.06), swatch="darkwood", radius=0.02, segments=1),
        nk.box("ab_post", (0.12, 0.12, 0.90), loc=(0, 0.02, 0.05), swatch="darkwood"),
        _tilted(nk.rbox("ab_top", (0.66, 0.44, 0.04), swatch="wood", radius=0.012, segments=1)),
        _tilted(nk.box("ab_cover", (0.58, 0.36, 0.014), loc=(0, 0.012, 0.0402), swatch="coral")),
    ]


def detail(parts):
    parts.append(_tilted(nk.box("ab_ledge", (0.62, 0.022, 0.05), loc=(0, -0.196, 0.030), swatch="darkwood")))
    for s in (-1, 1):
        # Pages bulge up towards the rings.
        prof = [(0.018 * s, 0), (0.268 * s, 0), (0.268 * s, 0.016), (0.14 * s, 0.040), (0.018 * s, 0.032)]
        parts.append(_tilted(nk.extrude(f"ab_pages{s}", prof if s > 0 else prof[::-1], 0.32, loc=(0, 0.012, 0.0544), swatch="offwhite", axis="Y")))
    for i, y in enumerate((-0.09, 0.012, 0.114)):
        parts.append(_tilted(nk.box(f"ab_ring{i}", (0.06, 0.012, 0.012), loc=(0, y, 0.090), swatch="steel")))
    for i, sw in enumerate(("mustard", "mint", "blue")):
        parts.append(_tilted(nk.box(f"ab_tab{i}", (0.030, 0.06, 0.010), loc=(0.278, 0.12 - i * 0.09, 0.056), swatch=sw)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
