"""A20 Rubber duck: the office's emotional support duck. Beak at -Y. ~0.2 m."""
import nkta_helpers as nk
def build():
    p = [nk.sphere("du_body", 0.09, loc=(0, 0, 0.08), swatch="mustard", segments=10, rings=6, scale=(1.0, 1.2, 0.85)),
         nk.sphere("du_tail", 0.04, loc=(0, 0.1, 0.12), swatch="mustard", segments=6, rings=4),
         nk.sphere("du_head", 0.055, loc=(0, -0.05, 0.18), swatch="mustard", segments=8, rings=6),
         nk.box("du_beak", (0.05, 0.05, 0.02), loc=(0, -0.11, 0.165), swatch="coral", bevel=0.008),
         nk.sphere("du_eyeL", 0.01, loc=(0.03, -0.095, 0.2), swatch="black", segments=4, rings=3),
         nk.sphere("du_eyeR", 0.01, loc=(-0.03, -0.095, 0.2), swatch="black", segments=4, rings=3)]
    return nk.finish("PROP_RubberDuck", p)
