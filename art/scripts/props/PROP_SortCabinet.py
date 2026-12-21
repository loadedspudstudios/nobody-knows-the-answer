"""B23 An open-topped filing cabinet for the filing challenge. Three stand in a row, seen from 0.8 to 5 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_SortCabinet",
    "brief": "An open-topped filing cabinet for the filing challenge. Three stand in a row, seen from 0.8 to 5 m.",
    "category": "furniture",
    "dims_m": (0.72, 0.62, 1.12),
    "tris": (100, 700),
    "swatches": ['steel', 'charcoal', 'offwhite', 'cream', 'slate'],
    "silhouette": "cabinet with its top drawer hanging open and full of folders",
    "parts": {
        "primary": "body, open top drawer, two closed drawers",
        "secondary": "folder tabs, handles, label card",
    },
    "materials": "steel body, cream folders",
    "collision": "box",
}


def blockout():
    return [
        nk.box("sc_body", (0.68, 0.4, 1.06), loc=(0, 0.11, 0), swatch="steel"),
        nk.box("sc_draw_front", (0.66, 0.03, 0.3), loc=(0, -0.29, 0.74), swatch="steel"),
        nk.box("sc_draw_box", (0.58, 0.2, 0.22), loc=(0, -0.18, 0.76), swatch="slate"),
    ]


def detail(parts):
    parts.append(nk.box("sc_top", (0.72, 0.44, 0.04), loc=(0, 0.11, 1.06), swatch="charcoal"))
    for i, z in enumerate((0.05, 0.39)):
        parts += [nk.box(f"sc_d{i}", (0.62, 0.025, 0.31), loc=(0, -0.1, z), swatch="offwhite"),
                  nk.box(f"sc_h{i}", (0.2, 0.03, 0.03), loc=(0, -0.12, z + 0.2), swatch="charcoal")]
    parts += [nk.box("sc_label", (0.5, 0.012, 0.18), loc=(0, -0.31, 0.8), swatch="offwhite")]
    for i in range(5):
        parts.append(nk.box(f"sc_fold{i}", (0.46, 0.012, 0.1 + 0.02 * (i % 3)), loc=(0.03 * (i % 2), -0.25 + i * 0.035, 0.96), swatch="cream" if i % 2 else "offwhite"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
