"""B14 Red LED desk clock from the corkboard concept. Faces -Y; Godot puts the live digits on the face. 0.3 x 0.12 x 0.14 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("dc_case", (0.3, 0.1, 0.13), loc=(0, 0.01, 0.012), swatch="charcoal", bevel=0.02),
         nk.box("dc_face", (0.25, 0.01, 0.08), loc=(0, -0.045, 0.04), swatch="black"),
         nk.box("dc_footL", (0.05, 0.1, 0.012), loc=(-0.1, 0.01, 0), swatch="black"),
         nk.box("dc_footR", (0.05, 0.1, 0.012), loc=(0.1, 0.01, 0), swatch="black"),
         nk.box("dc_btn", (0.06, 0.025, 0.012), loc=(0.08, 0.02, 0.14), swatch="red")]
    return nk.finish("PROP_DeskClockLED", p)
