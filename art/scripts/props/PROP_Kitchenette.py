"""PROP_Kitchenette: A one-wall kitchenette: fridge covered in notes, sink, microwave, mug tree. Office growth. Faces -Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Kitchenette",
    "brief": "A one-wall kitchenette: small fridge covered in notes, sink, microwave and mug rack. Second office growth unlock, beside the coffee machine, seen from 0.7 to 8 m.",
    "category": "furniture",
    "dims_m": (1.50, 0.58, 1.72),
    "tris": (300, 1600),
    "swatches": ["mint", "offwhite", "steel", "wood", "darkwood", "charcoal", "black", "mustard", "coral", "cream", "blue", "red"],
    "silhouette": "a fat round-cornered fridge next to a counter with a shelf over it",
    "parts": {
        "primary": "fridge, counter, worktop, wall shelf with splashback",
        "secondary": "sink and tap, microwave, cupboard doors, mugs, paper towels, fridge handles, notes and magnets",
    },
    "materials": "mint retro fridge and off-white units, wood top, steel sink, coloured mugs",
    "collision": "box",
}


def blockout():
    return [
        nk.rbox("kt_fridge", (0.56, 0.54, 1.46), loc=(-0.47, 0.0, 0.03), swatch="mint", radius=0.07, segments=3),
        nk.box("kt_unit", (0.90, 0.48, 0.80), loc=(0.29, 0.03, 0.06), swatch="offwhite"),
        nk.box("kt_top", (0.94, 0.55, 0.05), loc=(0.28, 0.0, 0.86), swatch="wood"),
        nk.box("kt_splash", (0.94, 0.03, 0.81), loc=(0.28, 0.260, 0.91), swatch="cream"),
        nk.box("kt_shelf", (0.90, 0.20, 0.04), loc=(0.28, 0.146, 1.42), swatch="wood"),
    ]


def detail(parts):
    b = parts.append
    b(nk.box("kt_kick", (0.86, 0.42, 0.07), loc=(0.29, 0.03, 0), swatch="charcoal"))
    b(nk.box("kt_feet", (0.46, 0.44, 0.04), loc=(-0.47, 0.0, 0), swatch="charcoal"))
    # Fridge: the line between the two doors, handles, a badge, and what the office stuck to it.
    b(nk.box("kt_seam", (0.565, 0.40, 0.014), loc=(-0.47, -0.072, 1.05), swatch="charcoal"))
    for z, h in ((1.13, 0.2), (0.66, 0.32)):
        b(nk.rbox(f"kt_handle{z}", (0.035, 0.05, h), loc=(-0.70, -0.285, z), swatch="steel", radius=0.012, segments=1))
    for i, (x, z, w, h, sw) in enumerate(((-0.46, 0.80, 0.15, 0.17, "mustard"), (-0.33, 0.68, 0.11, 0.14, "offwhite"), (-0.42, 1.18, 0.17, 0.13, "offwhite"), (-0.49, 0.50, 0.14, 0.12, "coral"))):
        b(nk.box(f"kt_note{i}", (w, 0.008, h), loc=(x, -0.273 - 0.0015 * i, z), swatch=sw))
        b(nk.box(f"kt_magnet{i}", (0.026, 0.016, 0.026), loc=(x, -0.283 - 0.0015 * i, z + h - 0.02), swatch=("red", "blue", "red", "blue")[i]))
    # Cupboard doors.
    for i, x in enumerate((0.075, 0.505)):
        b(nk.box(f"kt_door{i}", (0.40, 0.02, 0.66), loc=(x, -0.219, 0.13), swatch="mint"))
        b(nk.box(f"kt_knob{i}", (0.03, 0.03, 0.12), loc=(x + (0.15 if i == 0 else -0.15), -0.243, 0.60), swatch="steel"))
    # Sink with a tap.
    b(nk.box("kt_rim", (0.36, 0.32, 0.016), loc=(0.02, -0.03, 0.904), swatch="steel"))
    b(nk.box("kt_bowl", (0.30, 0.26, 0.006), loc=(0.02, -0.03, 0.918), swatch="charcoal"))
    b(nk.extrude("kt_tap", [(0, 0), (0, 0.24), (-0.02, 0.27), (-0.13, 0.27), (-0.15, 0.25), (-0.15, 0.21), (-0.12, 0.21), (-0.12, 0.235), (-0.035, 0.235), (-0.035, 0)][::-1], 0.03, loc=(0.02, 0.17, 0.915), swatch="steel", axis="X"))
    # Microwave.
    b(nk.rbox("kt_mw", (0.42, 0.32, 0.25), loc=(0.51, 0.06, 0.91), swatch="offwhite", radius=0.02, segments=1))
    b(nk.box("kt_mwdoor", (0.27, 0.012, 0.18), loc=(0.45, -0.104, 0.945), swatch="black"))
    b(nk.box("kt_mwpad", (0.08, 0.012, 0.18), loc=(0.655, -0.104, 0.945), swatch="charcoal"))
    b(nk.box("kt_mwtime", (0.06, 0.006, 0.03), loc=(0.655, -0.112, 1.075), swatch="red"))
    # Mugs on the shelf and a roll of paper towels.
    for i, sw in enumerate(("coral", "mustard", "blue", "mint")):
        x = -0.09 + i * 0.13
        b(nk.lathe(f"kt_mug{i}", [(0, 0), (0.042, 0), (0.045, 0.1), (0.036, 0.1), (0.034, 0.03), (0, 0.03)], loc=(x, 0.13, 1.46), verts=10, swatch=sw))
        b(nk.box(f"kt_ear{i}", (0.03, 0.016, 0.055), loc=(x + 0.055, 0.13, 1.48), swatch=sw))
    b(nk.lathe("kt_roll", [(0, 0), (0.06, 0), (0.06, 0.22), (0, 0.22)], loc=(0.60, 0.14, 1.46), verts=12, swatch="offwhite"))
    b(nk.box("kt_rollpin", (0.02, 0.02, 0.26), loc=(0.60, 0.14, 1.46), swatch="darkwood"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
