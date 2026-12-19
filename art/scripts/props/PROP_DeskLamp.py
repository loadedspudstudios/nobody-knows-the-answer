"""A05 Desk lamp: weighted base, bent arm, cone shade. 0.2 x 0.3 x 0.45 m."""
import math, nkta_helpers as nk
def build():
    arm2 = nk.cylinder("dl_arm2", 0.012, 0.2, loc=(0, 0, 0), verts=6, swatch="mustard", rot=(math.radians(60), 0, 0))
    nk.place(arm2, (0, -0.05, 0.36))
    shade = nk.cone("dl_shade", 0.09, 0.03, 0.12, verts=10, swatch="mustard", rot=(math.radians(-30), 0, 0))
    nk.place(shade, (0, -0.17, 0.39))
    p = [nk.cylinder("dl_base", 0.09, 0.03, verts=10, swatch="charcoal"),
         nk.cylinder("dl_arm1", 0.012, 0.25, loc=(0, 0, 0.03), verts=6, swatch="mustard"),
         nk.sphere("dl_joint", 0.022, loc=(0, 0, 0.28), swatch="charcoal", segments=6, rings=4),
         arm2, shade,
         nk.sphere("dl_bulb", 0.03, loc=(0, -0.19, 0.34), swatch="cream", segments=6, rings=4)]
    return nk.finish("PROP_DeskLamp", p)
