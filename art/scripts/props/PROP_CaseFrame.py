"""A10 Case Wall frame: dark frame, photo area, plate; Godot places the photo, text and the ribbon. Faces -Y. 0.9 x 0.05 x 0.62 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("cf_frame", (0.9, 0.04, 0.62), swatch="darkwood", bevel=0.012),
         nk.box("cf_mat", (0.8, 0.012, 0.52), loc=(0, -0.022, 0.05), swatch="cream"),
         nk.box("cf_plate", (0.36, 0.012, 0.06), loc=(0, -0.026, 0.012), swatch="gold")]
    return nk.finish("PROP_CaseFrame", p)
