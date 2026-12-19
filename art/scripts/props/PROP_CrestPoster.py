"""B13 Framed "Nobody Knows" crest poster: frame, cream mat, navy shield with a gold rim and a little fedora.
Godot adds the slogan text. Faces -Y, hangs flat on a wall. 0.7 x 0.04 x 0.95 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.box("cp_frame", (0.7, 0.03, 0.95), swatch="charcoal", bevel=0.008),
         nk.box("cp_mat", (0.62, 0.012, 0.87), loc=(0, -0.02, 0.04), swatch="cream")]
    rim = nk.cylinder("cp_rim", 0.2, 0.012, verts=6, swatch="gold", rot=(math.radians(90), 0, 0))
    nk.place(rim, (0, -0.032, 0.6))
    shield = nk.cylinder("cp_shield", 0.17, 0.012, verts=6, swatch="navy", rot=(math.radians(90), 0, 0))
    nk.place(shield, (0, -0.04, 0.6))
    brim = nk.box("cp_brim", (0.2, 0.01, 0.025), loc=(0, -0.05, 0.62), swatch="khaki")
    crown = nk.box("cp_crown", (0.12, 0.01, 0.07), loc=(0, -0.05, 0.645), swatch="khaki")
    band = nk.box("cp_band", (0.121, 0.012, 0.015), loc=(0, -0.052, 0.645), swatch="charcoal")
    p += [rim, shield, brim, crown, band]
    return nk.finish("PROP_CrestPoster", p)
