"""A22 Monitor: rounded low-poly screen on a stand. Screen faces -Y (Godot +Z); Godot adds the glow quad. 0.6 x 0.2 x 0.46 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("mo_base", (0.24, 0.18, 0.02), swatch="charcoal", bevel=0.008),
         nk.box("mo_neck", (0.05, 0.04, 0.12), loc=(0, 0.03, 0.02), swatch="charcoal"),
         nk.box("mo_frame", (0.6, 0.06, 0.38), loc=(0, 0, 0.08), swatch="charcoal", bevel=0.02),
         nk.box("mo_screen", (0.54, 0.01, 0.32), loc=(0, -0.031, 0.11), swatch="black")]
    return nk.finish("PROP_Monitor", p)
