"""P28-09 Desk item: the stress ball. It is more stressed than you. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyStress",
    "brief": "A squashy blue ball with a worried face, a sweat drop, and dents where somebody squeezed it.",
    "category": "prop",
    "dims_m": (0.105, 0.105, 0.095),
    "tris": (80, 500),
    "swatches": ["navy", "offwhite", "charcoal", "sky"],
    "silhouette": "a slightly flat ball with worried eyebrows",
    "parts": {
        "primary": "ball",
        "secondary": "eyes, brows, wobbly mouth, sweat drop",
    },
    "materials": "blue ball, white eyes, dark lines",
    "collision": "box (DeskToy)",
}

def blockout():
    return [nk.sphere("ts_ball", 0.05, loc=(0, 0, 0.046), swatch="navy", segments=14, rings=10, scale=(1.04, 1.0, 0.92))]


def detail(parts):
    for s in (-1, 1):
        parts += [
            nk.sphere(f"ts_eye{s}", 0.012, loc=(s * 0.017, -0.043, 0.055), swatch="offwhite", segments=8, rings=6, scale=(1, 0.5, 1.15)),
            nk.sphere(f"ts_pupil{s}", 0.0052, loc=(s * 0.015, -0.050, 0.053), swatch="charcoal", segments=6, rings=4, scale=(1, 0.5, 1)),
            nk.sphere(f"ts_brow{s}a", 0.0055, loc=(s * 0.011, -0.040, 0.077), swatch="charcoal", segments=6, rings=4, scale=(1.4, 0.8, 0.7)),
            nk.sphere(f"ts_brow{s}b", 0.0055, loc=(s * 0.022, -0.039, 0.072), swatch="charcoal", segments=6, rings=4, scale=(1.4, 0.8, 0.7)),
        ]
    for i in range(5):
        parts.append(nk.sphere(f"ts_mouth{i}", 0.0042, loc=(-0.016 + i * 0.008, -0.0465 + 0.0015 * abs(i - 2), 0.029 + 0.004 * (i % 2)), swatch="charcoal", segments=6, rings=4, scale=(1.3, 0.7, 0.8)))
    parts.append(nk.sphere("ts_sweat", 0.007, loc=(0.038, -0.029, 0.072), swatch="sky", segments=8, rings=5, scale=(0.8, 0.8, 1.4)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
