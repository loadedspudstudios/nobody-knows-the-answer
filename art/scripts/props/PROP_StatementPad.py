"""P26-02 A pad of statement forms, with a cross to sign by. Lies flat, its top end towards +Y."""
import nkta_helpers as nk

PLAN = {
    "name": "PROP_StatementPad",
    "brief": "A thick gummed pad of witness statement forms with a red cross where you sign and a fat pen on top; lies on the Field desk, seen at 0.8 m.",
    "category": "prop",
    "dims_m": (0.2, 0.27, 0.05),
    "tris": (100, 450),
    "swatches": ["offwhite", "coral", "blue", "charcoal", "steel", "wood"],
    "silhouette": "a thick block of paper with a pen lying across it",
    "parts": {
        "primary": "pad, gummed top edge, pen",
        "secondary": "card backing, curled top sheet, writing lines, signature cross and line, pen cap and clip",
    },
    "materials": "offwhite pad, coral gum and cross, wood backing, blue pen with a steel clip",
    "collision": "none (desk clutter)",
}


def blockout():
    pen = nk.cylinder("sp_pen", 0.0085, 0.15, verts=8, swatch="blue", rot=(1.5708, 0, 0.9))
    nk.place(pen, (0.052, 0.082, 0.0405))
    return [
        nk.box("sp_pad", (0.2, 0.25, 0.026), loc=(0, -0.01, 0.004), swatch="offwhite"),
        nk.rbox("sp_gum", (0.2, 0.024, 0.031), (0, 0.123, 0.002), "coral", 0.004, 1),
        pen,
    ]


def detail(parts):
    nk.paint(parts[2], "charcoal", lambda c, n: abs(n.z) < 0.4 and c.x < -0.05)
    parts.append(nk.box("sp_back", (0.2, 0.26, 0.004), loc=(0, -0.005, 0), swatch="wood"))
    parts.append(nk.box("sp_title", (0.1, 0.014, 0.002), loc=(-0.03, 0.09, 0.03), swatch="charcoal"))
    for i in range(3):
        parts.append(nk.box(f"sp_line{i}", (0.15, 0.006, 0.002), loc=(0, 0.045 - i * 0.032, 0.03), swatch="charcoal"))
    parts.append(nk.box("sp_sign", (0.11, 0.005, 0.002), loc=(0.02, -0.105, 0.03), swatch="charcoal"))
    for s in (-1, 1):
        x = nk.box(f"sp_x{s}", (0.04, 0.009, 0.003), swatch="coral")
        x.rotation_euler = (0, 0, s * 0.785)
        nk.place(x, (-0.065, -0.092, 0.03))
        parts.append(x)
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
