"""B14 Magnifying glass lying flat: brass ring, glass lens, dark handle. 0.3 x 0.13 x 0.03 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.cylinder("mg_ring", 0.065, 0.02, verts=14, swatch="gold"),
         nk.cylinder("mg_lens", 0.055, 0.022, verts=14, swatch="sky"),
         nk.cylinder("mg_neck", 0.014, 0.05, loc=(0, 0, 0), verts=6, swatch="gold", rot=(0, math.radians(90), 0)),
         nk.cylinder("mg_handle", 0.018, 0.14, loc=(0, 0, 0), verts=8, swatch="black", rot=(0, math.radians(90), 0))]
    nk.place(p[2], (0.085, 0, 0.012))
    nk.place(p[3], (0.18, 0, 0.012))
    return nk.finish("PROP_Magnifier", p)
