"""B03 Yellow evidence tape roll. 0.1 x 0.1 x 0.04 m."""
import nkta_helpers as nk
def build():
    p = [nk.cylinder("tr_roll", 0.05, 0.04, verts=12, swatch="mustard"),
         nk.cylinder("tr_core", 0.025, 0.042, loc=(0, 0, -0.001), verts=10, swatch="offwhite")]
    return nk.finish("PROP_TapeRoll", p)
