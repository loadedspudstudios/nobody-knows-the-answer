"""A13 Office door: wood door with a window strip, handle and a plate for the room sign. Faces -Y. 1.0 x 0.06 x 2.1 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("do_frame", (1.12, 0.05, 2.16), swatch="darkwood"),
         nk.box("do_leaf", (0.96, 0.06, 2.06), loc=(0, -0.01, 0.0), swatch="wood", bevel=0.01),
         nk.box("do_window", (0.14, 0.012, 1.1), loc=(-0.28, -0.04, 0.7), swatch="steel"),
         nk.box("do_plate", (0.5, 0.012, 0.16), loc=(0.12, -0.04, 1.6), swatch="gold"),
         nk.box("do_handle", (0.16, 0.05, 0.035), loc=(0.34, -0.06, 0.98), swatch="gold", bevel=0.01),
         nk.box("do_kick", (0.9, 0.012, 0.18), loc=(0, -0.04, 0.03), swatch="steel")]
    return nk.finish("PROP_Door", p)
