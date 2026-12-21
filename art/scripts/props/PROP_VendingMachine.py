"""B23 A dented snack vending machine that sometimes eats the order. Break Room, seen from 0.8 to 8 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_VendingMachine",
    "brief": "A dented snack vending machine that sometimes eats the order. Break Room, seen from 0.8 to 8 m.",
    "category": "furniture",
    "dims_m": (1.0, 0.82, 1.95),
    "tris": (300, 1600),
    "swatches": ['blue', 'navy', 'charcoal', 'sky', 'coral', 'mustard', 'mint', 'offwhite', 'red', 'steel', 'black'],
    "silhouette": "tall blue box, dark window full of coloured snacks, bright header",
    "parts": {
        "primary": "cabinet, recessed window, control column, delivery flap",
        "secondary": "4 shelves of snacks, header sign, keypad, coin slot, feet",
    },
    "materials": "blue shell, charcoal window recess, snack-coloured rows",
    "collision": "box",
}


def blockout():
    return [
        nk.rbox("vm_body", (1.0, 0.76, 1.89), loc=(0, 0.03, 0.06), swatch="blue", radius=0.03, segments=1),
        nk.box("vm_window", (0.64, 0.03, 1.12), loc=(-0.13, -0.355, 0.56), swatch="charcoal"),
        nk.box("vm_column", (0.2, 0.03, 1.12), loc=(0.34, -0.36, 0.56), swatch="navy"),
        nk.box("vm_flap", (0.6, 0.05, 0.22), loc=(-0.13, -0.36, 0.2), swatch="black"),
    ]


def detail(parts):
    parts.append(nk.box("vm_header", (0.88, 0.03, 0.16), loc=(0, -0.36, 1.73), swatch="offwhite"))
    cols = ["coral", "mustard", "mint", "red", "offwhite", "sky"]
    for r in range(4):
        z = 0.62 + r * 0.265
        parts.append(nk.box(f"vm_shelf{r}", (0.6, 0.04, 0.02), loc=(-0.13, -0.375, z), swatch="steel"))
        for c in range(5):
            parts.append(nk.box(f"vm_s{r}{c}", (0.085, 0.03, 0.15 if r % 2 else 0.12), loc=(-0.37 + c * 0.12, -0.38, z + 0.022), swatch=cols[(r * 2 + c) % 6]))
    parts.append(nk.box("vm_screen", (0.13, 0.02, 0.09), loc=(0.34, -0.38, 1.5), swatch="sky"))
    for r in range(3):
        for c in range(3):
            parts.append(nk.box(f"vm_k{r}{c}", (0.032, 0.02, 0.032), loc=(0.295 + c * 0.045, -0.38, 1.22 + r * 0.05), swatch="offwhite"))
    parts.append(nk.box("vm_coin", (0.05, 0.02, 0.1), loc=(0.34, -0.38, 1.02), swatch="steel"))
    for x in (-0.42, 0.42):
        for y in (-0.26, 0.32):
            parts.append(nk.cylinder(f"vm_foot{x}{y}", 0.035, 0.07, loc=(x, y, 0), verts=8, swatch="black"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
