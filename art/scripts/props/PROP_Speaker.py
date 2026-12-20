"""B03 Desk speaker: black box with a woofer and a tweeter. Front -Y. 0.14 x 0.16 x 0.24 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.box("sp_body", (0.14, 0.16, 0.24), swatch="black", bevel=0.01),
         nk.cylinder("sp_woof", 0.05, 0.01, loc=(0, -0.081, 0.08), verts=10, swatch="charcoal", rot=(math.radians(90), 0, 0)),
         nk.cylinder("sp_tweet", 0.02, 0.01, loc=(0, -0.081, 0.18), verts=8, swatch="charcoal", rot=(math.radians(90), 0, 0))]
    return nk.finish("PROP_Speaker", p)
