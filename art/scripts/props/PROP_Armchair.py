"""A15 Navy club armchair for the waiting area. Front faces -Y. 0.85 x 0.8 x 0.8 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("ac_base", (0.85, 0.8, 0.38), loc=(0, 0, 0.06), swatch="navy", bevel=0.06),
         nk.box("ac_cushion", (0.58, 0.6, 0.12), loc=(0, -0.06, 0.42), swatch="navy", bevel=0.05),
         nk.box("ac_back", (0.85, 0.2, 0.42), loc=(0, 0.3, 0.38), swatch="navy", bevel=0.07),
         nk.box("ac_armL", (0.16, 0.78, 0.3), loc=(-0.345, 0.0, 0.38), swatch="navy", bevel=0.06),
         nk.box("ac_armR", (0.16, 0.78, 0.3), loc=(0.345, 0.0, 0.38), swatch="navy", bevel=0.06)]
    for x in (-0.35, 0.35):
        for y in (-0.32, 0.32):
            p.append(nk.cylinder(f"ac_foot{x}{y}", 0.03, 0.06, loc=(x, y, 0), verts=6, swatch="darkwood"))
    return nk.finish("PROP_Armchair", p)
