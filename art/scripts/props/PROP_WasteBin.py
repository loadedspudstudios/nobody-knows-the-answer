"""B03 Office waste bin with crumpled paper on top. 0.3 x 0.3 x 0.36 m."""
import nkta_helpers as nk
def build():
    p = [nk.cone("wb_bin", 0.13, 0.15, 0.34, verts=10, swatch="charcoal"),
         nk.sphere("wb_p0", 0.05, loc=(0.03, 0.02, 0.33), swatch="offwhite", segments=6, rings=4),
         nk.sphere("wb_p1", 0.04, loc=(-0.04, -0.02, 0.32), swatch="offwhite", segments=6, rings=4)]
    return nk.finish("PROP_WasteBin", p)
