"""B13 Yellow numbered evidence marker tent (Godot adds the number on both faces). 0.1 x 0.09 x 0.1 m."""
import math, nkta_helpers as nk
def build():
    a = nk.box("et_front", (0.1, 0.006, 0.11), swatch="mustard")
    a.rotation_euler = (math.radians(-22), 0, 0); nk.place(a, (0, -0.02, 0))
    b = nk.box("et_back", (0.1, 0.006, 0.11), swatch="mustard")
    b.rotation_euler = (math.radians(22), 0, 0); nk.place(b, (0, 0.02, 0))
    return nk.finish("PROP_EvidenceTent", [a, b])
