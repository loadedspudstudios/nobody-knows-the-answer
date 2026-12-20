"""B03 Bagged prop: a (toy) pistol in a clear zip bag with a red seal strip. Lies flat. 0.32 x 0.22 x 0.05 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("bg_bag", (0.32, 0.22, 0.012), swatch="sky", bevel=0.004),
         nk.box("bg_seal", (0.32, 0.02, 0.016), loc=(0, 0.1, 0), swatch="red"),
         nk.box("bg_barrel", (0.15, 0.035, 0.03), loc=(0.02, 0.0, 0.012), swatch="charcoal", bevel=0.004),
         nk.box("bg_grip", (0.04, 0.07, 0.028), loc=(-0.05, -0.045, 0.012), swatch="black", bevel=0.004),
         nk.box("bg_tip", (0.015, 0.03, 0.026), loc=(0.1, 0.0, 0.014), swatch="coral")]
    return nk.finish("PROP_BaggedGun", p)
