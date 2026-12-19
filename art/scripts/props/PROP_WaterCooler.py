"""A18 Water cooler: classic jug cooler with two taps. 0.4 x 0.4 x 1.4 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.box("wc_base", (0.36, 0.36, 0.9), swatch="offwhite", bevel=0.03),
         nk.box("wc_recess", (0.24, 0.03, 0.22), loc=(0, -0.175, 0.5), swatch="charcoal"),
         nk.box("wc_grate", (0.22, 0.08, 0.015), loc=(0, -0.15, 0.5), swatch="steel"),
         nk.cylinder("wc_tap1", 0.02, 0.05, loc=(-0.06, -0.2, 0.66), verts=6, swatch="blue", rot=(math.radians(90), 0, 0)),
         nk.cylinder("wc_tap2", 0.02, 0.05, loc=(0.06, -0.2, 0.66), verts=6, swatch="coral", rot=(math.radians(90), 0, 0)),
         nk.cylinder("wc_collar", 0.1, 0.04, loc=(0, 0, 0.9), verts=10, swatch="steel"),
         nk.cylinder("wc_jug", 0.16, 0.4, loc=(0, 0, 0.94), verts=12, swatch="blue"),
         nk.cone("wc_neck", 0.16, 0.06, 0.08, loc=(0, 0, 1.34), verts=12, swatch="blue"),
         nk.cylinder("wc_cap", 0.065, 0.02, loc=(0, 0, 1.42) , verts=10, swatch="blue")]
    return nk.finish("PROP_WaterCooler", p)
