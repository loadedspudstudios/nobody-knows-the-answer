"""A20 Stapler: chunky red stapler (obviously). 0.07 x 0.19 x 0.06 m; length along Y (Godot Z)."""
import nkta_helpers as nk
def build():
    p = [nk.box("sta_base", (0.06, 0.18, 0.015), swatch="charcoal", bevel=0.005),
         nk.box("sta_top", (0.055, 0.17, 0.03), loc=(0, 0.005, 0.02), swatch="red", bevel=0.01),
         nk.box("sta_hinge", (0.05, 0.03, 0.035), loc=(0, 0.075, 0.012), swatch="steel")]
    return nk.finish("PROP_Stapler", p)
