"""A15 Small round side table with a magazine pile. 0.5 x 0.5 x 0.55 m."""
import nkta_helpers as nk
def build():
    p = [nk.cylinder("st_top", 0.25, 0.04, loc=(0, 0, 0.5), verts=12, swatch="darkwood"),
         nk.cylinder("st_post", 0.03, 0.48, loc=(0, 0, 0.02), verts=6, swatch="darkwood"),
         nk.cylinder("st_foot", 0.16, 0.03, verts=10, swatch="darkwood"),
         nk.box("st_mag1", (0.2, 0.26, 0.012), loc=(0.03, 0.0, 0.54), swatch="coral"),
         nk.box("st_mag2", (0.2, 0.26, 0.012), loc=(-0.02, 0.02, 0.552), swatch="blue"),
         nk.box("st_mag3", (0.2, 0.26, 0.012), loc=(0.0, -0.02, 0.564), swatch="mustard")]
    return nk.finish("PROP_SideTable", p)
