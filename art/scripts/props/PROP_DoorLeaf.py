"""P9-01 Swinging door leaf (the A13 door without its frame): window strip, sign plate, handles both sides, kick plate.
Origin at the bottom of the HINGE edge (x = 0), leaf extends to +X. Faces -Y. 0.98 x 0.12 x 2.06 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("dl_leaf", (0.96, 0.05, 2.06), loc=(0.48, 0, 0), swatch="wood", bevel=0.01),
         nk.box("dl_window", (0.14, 0.06, 1.1), loc=(0.2, 0, 0.7), swatch="sky"),
         nk.box("dl_plate", (0.5, 0.012, 0.16), loc=(0.6, -0.03, 1.6), swatch="gold"),
         nk.box("dl_handleF", (0.16, 0.05, 0.035), loc=(0.82, -0.05, 0.98), swatch="gold", bevel=0.01),
         nk.box("dl_handleB", (0.16, 0.05, 0.035), loc=(0.82, 0.05, 0.98), swatch="gold", bevel=0.01),
         nk.box("dl_kick", (0.9, 0.06, 0.18), loc=(0.48, 0, 0.03), swatch="steel")]
    o = nk.join("PROP_DoorLeaf", p)
    nk.flat_shade(o)
    return o  # keep the origin on the hinge: no base_center_origin
