"""B04 Records Archive: two-deck box cart with a push handle and casters, a few boxes on it. 0.9 x 0.5 x 1.0 m."""
import math, nkta_helpers as nk
def build():
    p = []
    for z in (0.12, 0.62):
        p.append(nk.box(f"bc_deck{z}", (0.9, 0.5, 0.03), loc=(0, 0, z), swatch="steel", bevel=0.004))
    for x in (-0.43, 0.43):
        for y in (-0.23, 0.23):
            p.append(nk.box(f"bc_post{x}{y}", (0.03, 0.03, 0.6), loc=(x, y, 0.08), swatch="slate"))
            p.append(nk.cylinder(f"bc_wheel{x}{y}", 0.04, 0.03, verts=8, swatch="black", rot=(0, math.radians(90), 0)))
            nk.place(p[-1], (x, y, 0.04))
        p.append(nk.box(f"bc_h{x}", (0.03, 0.03, 0.35), loc=(x, 0.23, 0.65), swatch="slate"))
    p.append(nk.box("bc_handle", (0.92, 0.035, 0.035), loc=(0, 0.23, 0.98), swatch="charcoal"))
    for i, (x, z, w) in enumerate(((-0.2, 0.65, 0.4), (0.22, 0.65, 0.36), (-0.05, 0.92, 0.38), (0.1, 0.15, 0.4))):
        p += [nk.box(f"bc_box{i}", (w, 0.3, 0.26), loc=(x, -0.02, z + 0.004), swatch="khaki", bevel=0.005),
              nk.box(f"bc_lbl{i}", (w * 0.45, 0.01, 0.08), loc=(x, -0.178, z + 0.09), swatch="offwhite")]
    return nk.finish("PROP_BoxCart", p)
