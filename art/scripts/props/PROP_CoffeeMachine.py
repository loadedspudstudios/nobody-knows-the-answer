"""A17 Coffee machine: chunky espresso machine on a small counter cabinet, mug slot and steam wand. 0.6 x 0.5 x 1.25 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.box("cm_cabinet", (0.6, 0.5, 0.82), swatch="darkwood", bevel=0.02),
         nk.box("cm_door", (0.5, 0.02, 0.6), loc=(0, -0.255, 0.12), swatch="wood", bevel=0.005),
         nk.box("cm_counter", (0.64, 0.54, 0.04), loc=(0, 0, 0.82), swatch="cream", bevel=0.01),
         nk.box("cm_body", (0.42, 0.36, 0.36), loc=(0, 0.03, 0.86), swatch="charcoal", bevel=0.04),
         nk.box("cm_head", (0.42, 0.24, 0.08), loc=(0, -0.03, 1.22), swatch="steel", bevel=0.02),
         nk.box("cm_slot", (0.2, 0.06, 0.16), loc=(0, -0.16, 0.9), swatch="black"),
         nk.box("cm_drip", (0.22, 0.12, 0.02), loc=(0, -0.2, 0.86), swatch="steel"),
         nk.cylinder("cm_group", 0.04, 0.05, loc=(0, -0.17, 1.06), verts=8, swatch="steel"),
         nk.cylinder("cm_wand", 0.012, 0.16, loc=(0.17, -0.18, 0.96), verts=6, swatch="steel"),
         nk.cylinder("cm_dial", 0.03, 0.02, loc=(-0.12, -0.17, 1.1), verts=8, swatch="coral", rot=(math.radians(90), 0, 0)),
         nk.box("cm_label", (0.18, 0.01, 0.04), loc=(0.08, -0.155, 1.13), swatch="gold")]
    return nk.finish("PROP_CoffeeMachine", p)
