"""Coffee mug: rounded cup, proper loop handle, coffee near the rim. 0.13 x 0.09 x 0.1 m."""
import math, nkta_helpers as nk


def build():
    cup = nk.lathe("mug_body", [(0, 0), (0.036, 0), (0.043, 0.008), (0.045, 0.03), (0.045, 0.097), (0.043, 0.1), (0.039, 0.098), (0.038, 0.086), (0, 0.086)], verts=20, swatch="coral")
    nk.paint(cup, "darkwood", lambda c, n: abs(c.z - 0.086) < 0.001 and n.z > 0.9)
    handle = nk.torus("mug_handle", 0.027, 0.0065, loc=(0.045, 0, 0.052), swatch="coral", rot=(math.radians(90), 0, 0), arc=(-95, 95), verts=10)
    return nk.finish("PROP_Mug", [cup, handle])
