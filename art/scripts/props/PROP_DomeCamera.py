"""B13 Ceiling dome security camera (hangs from its base at z = 0 going down). 0.18 x 0.18 x 0.14 m."""
import nkta_helpers as nk
def build():
    p = [nk.cylinder("dc_mount", 0.09, 0.03, loc=(0, 0, 0.11), verts=12, swatch="white"),
         nk.sphere("dc_dome", 0.07, loc=(0, 0, 0.1), swatch="charcoal", segments=10, rings=6),
         nk.sphere("dc_lens", 0.02, loc=(0, -0.055, 0.075), swatch="black", segments=6, rings=4),
         nk.sphere("dc_led", 0.008, loc=(0.03, -0.06, 0.09), swatch="red", segments=4, rings=3)]
    return nk.finish("PROP_DomeCamera", p)
