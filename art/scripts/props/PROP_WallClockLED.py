"""A11 Red digital countdown clock for the wall. Faces -Y; Godot puts the live digits on the black face. 0.7 x 0.08 x 0.26 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("ck_case", (0.7, 0.08, 0.26), swatch="charcoal", bevel=0.02),
         nk.box("ck_face", (0.62, 0.01, 0.18), loc=(0, -0.04, 0.04), swatch="black")]
    return nk.finish("PROP_WallClockLED", p)
