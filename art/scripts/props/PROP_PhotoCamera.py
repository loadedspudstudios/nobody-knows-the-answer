"""B03 DSLR camera with a strap loop. Lens faces -Y. 0.14 x 0.12 x 0.1 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.box("pc_body", (0.14, 0.07, 0.08), swatch="black", bevel=0.01),
         nk.box("pc_hump", (0.05, 0.05, 0.025), loc=(0, 0.005, 0.08), swatch="black", bevel=0.006),
         nk.cylinder("pc_lens", 0.032, 0.06, loc=(0, -0.035, 0.04), verts=10, swatch="charcoal", rot=(math.radians(90), 0, 0)),
         nk.cylinder("pc_glass", 0.022, 0.005, loc=(0, -0.096, 0.04), verts=10, swatch="sky", rot=(math.radians(90), 0, 0)),
         nk.box("pc_btn", (0.015, 0.015, 0.008), loc=(0.045, 0, 0.08), swatch="red")]
    return nk.finish("PROP_PhotoCamera", p)
