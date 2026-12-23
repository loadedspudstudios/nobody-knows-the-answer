"""P26-02 The Field desk's clipboard. Lies flat, its top end towards +Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_FieldClipboard",
    "brief": "A brown clipboard with a fat steel clip, a form half ticked off and a pencil; lies on the Field desk, seen at 0.8 m.",
    "category": "prop",
    "dims_m": (0.25, 0.345, 0.045),
    "tris": (150, 500),
    "swatches": ["wood", "offwhite", "steel", "charcoal", "mustard", "coral", "mint"],
    "silhouette": "a board with a big clip standing up at one end",
    "parts": {
        "primary": "board, sheet of paper, clip",
        "secondary": "clip lever, three tick boxes and lines, pencil with a rubber",
    },
    "materials": "wood board, offwhite paper, steel clip, mint ticks, mustard pencil with a coral rubber",
    "collision": "none (desk clutter)",
}


def blockout():
    return [
        nk.rbox("fc_board", (0.24, 0.335, 0.012), (-0.005, -0.004, 0), "wood", 0.005, 1),
        nk.box("fc_paper", (0.2, 0.275, 0.004), loc=(-0.005, -0.022, 0.012), swatch="offwhite"),
        nk.rbox("fc_clip", (0.12, 0.045, 0.02), (-0.005, 0.135, 0.012), "steel", 0.006, 1),
    ]


def detail(parts):
    parts += [
        nk.extrude("fc_lever", [(-0.05, 0), (0.05, 0), (0.03, 0.014), (-0.03, 0.014)], 0.016, loc=(-0.005, 0.158, 0.03), swatch="steel"),
        nk.box("fc_title", (0.11, 0.014, 0.002), loc=(-0.03, 0.09, 0.0155), swatch="charcoal"),
    ]
    for i in range(3):
        y = 0.045 - i * 0.05
        parts.append(nk.box(f"fc_tick{i}", (0.026, 0.026, 0.002), loc=(-0.075, y, 0.0155), swatch="mint" if i < 2 else "charcoal"))
        parts.append(nk.box(f"fc_line{i}", (0.1, 0.009, 0.002), loc=(0.005, y, 0.0155), swatch="charcoal"))
    pencil = nk.cylinder("fc_pencil", 0.006, 0.15, verts=6, swatch="mustard", rot=(1.5708, 0, 0))
    nk.place(pencil, (0.105, 0.03, 0.02))
    rubber = nk.cylinder("fc_rubber", 0.007, 0.016, verts=6, swatch="coral", rot=(1.5708, 0, 0))
    nk.place(rubber, (0.105, 0.112, 0.02))
    return parts + [pencil, rubber]


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
