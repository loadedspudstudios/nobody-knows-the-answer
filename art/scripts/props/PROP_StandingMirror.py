"""A21 Wardrobe mirror: standing mirror in a wood frame with feet. Faces -Y. 0.9 x 0.4 x 2.0 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("mi_frame", (0.86, 0.06, 1.8), loc=(0, 0, 0.18), swatch="wood", bevel=0.02),
         nk.box("mi_glass", (0.72, 0.01, 1.62), loc=(0, -0.032, 0.27), swatch="steel"),
         nk.box("mi_crest", (0.5, 0.06, 0.08), loc=(0, 0, 1.98), swatch="darkwood", bevel=0.02)]
    for x in (-0.36, 0.36):
        p += [nk.box(f"mi_post{x}", (0.06, 0.06, 0.2), loc=(x, 0, 0), swatch="darkwood"),
              nk.box(f"mi_foot{x}", (0.08, 0.4, 0.04), loc=(x, 0, 0), swatch="darkwood", bevel=0.01)]
    return nk.finish("PROP_StandingMirror", p)
