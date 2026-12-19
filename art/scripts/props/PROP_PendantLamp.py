"""B13 Hanging dome pendant lamp (Interrogation hero lamp; hangs from z = 0.9 down to the shade). 0.5 x 0.5 x 0.9 m."""
import nkta_helpers as nk
def build():
    p = [nk.cylinder("pl_cord", 0.008, 0.62, loc=(0, 0, 0.28), verts=6, swatch="black"),
         nk.cone("pl_shade", 0.25, 0.07, 0.2, loc=(0, 0, 0.08), verts=14, swatch="charcoal"),
         nk.cylinder("pl_cap", 0.05, 0.04, loc=(0, 0, 0.26), verts=8, swatch="charcoal"),
         nk.sphere("pl_bulb", 0.06, loc=(0, 0, 0.1), swatch="cream", segments=8, rings=5)]
    return nk.finish("PROP_PendantLamp", p)
