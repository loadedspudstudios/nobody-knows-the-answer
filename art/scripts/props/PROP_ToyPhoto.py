"""P28-09 Desk item: the framed pet photo. Best employee in the building. Faces -Y."""
import nkta_helpers as nk
from mathutils import Matrix

PLAN = {
    "name": "PROP_ToyPhoto",
    "brief": "A chunky blue picture frame leaning back on its foot, with a ginger cat posing against a pale sky.",
    "category": "prop",
    "dims_m": (0.15, 0.08, 0.165),
    "tris": (100, 500),
    "swatches": ["blue", "sky", "hair_ginger", "offwhite", "charcoal", "coral"],
    "silhouette": "a tilted picture frame with a cat head in it",
    "parts": {
        "primary": "frame, picture, foot",
        "secondary": "cat head, ears, chest, eyes, nose, a paw print",
    },
    "materials": "blue frame, sky picture, ginger cat",
    "collision": "box (DeskToy)",
}

T = -0.18  # how far it leans back


def _lean(o):
    nk.apply_transforms(o)
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
    o.data.transform(Matrix.Rotation(T, 4, "X"))
    return o


def blockout():
    return [
        _lean(nk.rbox("tp_frame", (0.15, 0.02, 0.165), swatch="blue", radius=0.008)),
        _lean(nk.box("tp_pic", (0.112, 0.004, 0.122), loc=(0, -0.0105, 0.021), swatch="sky")),
        nk.extrude("tp_foot", [(0.0, 0.0), (0.066, 0.0), (0.066, 0.008), (0.028, 0.115), (0.018, 0.115)], 0.04, axis="X", swatch="blue"),
    ]


def detail(parts):
    y = -0.0125
    cat = [
        nk.sphere("tp_chest", 0.03, loc=(0, y, 0.036), swatch="hair_ginger", segments=10, rings=6, scale=(1.1, 0.18, 0.75)),
        nk.sphere("tp_head", 0.031, loc=(0, y, 0.078), swatch="hair_ginger", segments=10, rings=6, scale=(1.1, 0.22, 0.95)),
        nk.sphere("tp_muzzle", 0.013, loc=(0, y - 0.005, 0.068), swatch="offwhite", segments=8, rings=5, scale=(1.3, 0.35, 0.8)),
        nk.sphere("tp_nose", 0.004, loc=(0, y - 0.009, 0.074), swatch="coral", segments=6, rings=4, scale=(1.2, 0.6, 0.8)),
    ]
    for s in (-1, 1):
        cat.append(nk.extrude(f"tp_ear{s}", [(s * 0.008, 0.10), (s * 0.031, 0.092), (s * 0.029, 0.127)][::s], 0.006, loc=(0, y, 0), swatch="hair_ginger"))
        cat.append(nk.sphere(f"tp_eye{s}", 0.0045, loc=(s * 0.013, y - 0.0065, 0.084), swatch="charcoal", segments=6, rings=4, scale=(1, 0.5, 1.4)))
    return parts + [_lean(o) for o in cat]


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
