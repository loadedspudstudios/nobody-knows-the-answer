"""A05 Case folder, rebuilt for P29-04: a stuffed manila folder. Faces up; the top of the page is +Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CaseFolder",
    "brief": "Manila case folder with loose sheets, a paperclip and a taped photo. Lies in the island drawers, seen from 0.5 to 2 m.",
    "category": "prop",
    "dims_m": (0.26, 0.335, 0.026),
    "tris": (150, 600),
    "swatches": ["khaki", "cream", "beige", "offwhite", "steel", "coral", "sky", "charcoal"],
    "silhouette": "a tabbed folder with paper corners sticking out at odd angles",
    "parts": {
        "primary": "back cover with tab, front cover, paper stack",
        "secondary": "crooked sheets, paperclip, taped photo, title label, red stamp",
    },
    "materials": "beige manila, offwhite paper, steel clip, sky tape",
    "collision": "box (CaseFolder adds it; the title label3D sits at y 0.022 to 0.026)",
}


def _sheet(name, size, loc, turn, swatch="offwhite"):
    o = nk.box(name, size, swatch=swatch)
    o.rotation_euler = (0, 0, turn)
    return nk.place(o, loc)


def blockout():
    return [
        nk.flat("cf_back", [(-0.12, -0.155), (0.12, -0.155), (0.12, 0.155), (0.105, 0.155), (0.095, 0.178), (0.025, 0.178), (0.015, 0.155), (-0.12, 0.155)], 0.004, swatch="khaki"),
        nk.box("cf_paper", (0.222, 0.292, 0.007), loc=(0.004, 0, 0.004), swatch="cream"),
        nk.flat("cf_front", [(-0.12, -0.155), (0.12, -0.155), (0.12, 0.125), (0.112, 0.135), (-0.12, 0.135)], 0.004, loc=(0, 0, 0.015), swatch="beige"),
    ]


def detail(parts):
    parts += [
        _sheet("cf_loose1", (0.21, 0.29, 0.0016), (0.014, 0.004, 0.0112), -0.045),
        _sheet("cf_loose2", (0.21, 0.29, 0.0016), (-0.01, 0.006, 0.0131), 0.03),
        nk.box("cf_label", (0.15, 0.085, 0.001), loc=(0, 0.005, 0.0192), swatch="offwhite"),
        _sheet("cf_stamp", (0.08, 0.026, 0.001), (0.055, -0.105, 0.0192), 0.18, "coral"),
        _sheet("cf_photo", (0.06, 0.068, 0.0015), (-0.072, 0.096, 0.0192), 0.12),
        _sheet("cf_pic", (0.046, 0.044, 0.001), (-0.0735, 0.101, 0.0207), 0.12, "charcoal"),
        _sheet("cf_tape", (0.04, 0.014, 0.001), (-0.076, 0.1295, 0.0218), -0.15, "sky"),
    ]
    # the paperclip: two nested wire loops over the top edge
    for i, (w, h, z) in enumerate(((0.02, 0.055, 0.0194), (0.012, 0.038, 0.0208))):
        for sx in (-1, 1):
            parts.append(nk.box(f"cf_clip{i}{sx}", (0.0028, h, 0.0022), loc=(0.055 + sx * w / 2, 0.118, z), swatch="steel"))
        for sy in (-1, 1):
            parts.append(nk.box(f"cf_clipe{i}{sy}", (w + 0.0028, 0.0028, 0.0022), loc=(0.055, 0.118 + sy * h / 2, z), swatch="steel"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
