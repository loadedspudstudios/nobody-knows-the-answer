"""A21 Coat rack with a trench coat and a fedora on it. 0.5 x 0.5 x 1.8 m."""
import math, bpy, nkta_helpers as nk
def build():
    p = [nk.cylinder("cr_foot", 0.22, 0.04, verts=8, swatch="darkwood"),
         nk.cylinder("cr_pole", 0.025, 1.72, loc=(0, 0, 0.04), verts=8, swatch="darkwood"),
         nk.sphere("cr_knob", 0.04, loc=(0, 0, 1.78), swatch="gold", segments=6, rings=4)]
    for i in range(4):
        a = math.radians(i * 90 + 45)
        hook = nk.cylinder(f"cr_hook{i}", 0.015, 0.16, verts=6, swatch="darkwood", rot=(0, math.radians(60), a))
        nk.place(hook, (math.cos(a) * 0.05, math.sin(a) * 0.05, 1.6))
        p.append(hook)
    p += [nk.box("cr_coat", (0.36, 0.16, 0.8), loc=(0, -0.12, 0.78), swatch="khaki", bevel=0.05),
          nk.box("cr_collar", (0.3, 0.14, 0.08), loc=(0, -0.11, 1.56), swatch="khaki", bevel=0.03),
          nk.cylinder("cr_brim", 0.2, 0.02, loc=(0.1, 0.1, 1.64), verts=10, swatch="charcoal"),
          nk.cylinder("cr_crown", 0.13, 0.1, loc=(0.1, 0.1, 1.66), verts=10, swatch="charcoal"),
          nk.cylinder("cr_band", 0.132, 0.03, loc=(0.1, 0.1, 1.66), verts=10, swatch="coral")]
    return nk.finish("PROP_CoatRack", p)
