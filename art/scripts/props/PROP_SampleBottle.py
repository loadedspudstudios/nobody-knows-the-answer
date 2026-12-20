"""B02 Reagent bottle: white label band, blue cap. 0.06 x 0.06 x 0.13 m."""
import nkta_helpers as nk
def build():
    p = [nk.cylinder("sb_body", 0.03, 0.1, loc=(0, 0, 0), verts=10, swatch="sky"),
         nk.cylinder("sb_label", 0.031, 0.045, loc=(0, 0, 0.025), verts=10, swatch="white"),
         nk.cylinder("sb_neck", 0.015, 0.012, loc=(0, 0, 0.1), verts=8, swatch="sky"),
         nk.cylinder("sb_cap", 0.018, 0.02, loc=(0, 0, 0.11), verts=8, swatch="blue")]
    return nk.finish("PROP_SampleBottle", p)
