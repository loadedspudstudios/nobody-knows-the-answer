import math, nkta_helpers as nk
def build():
    body = nk.cylinder("mug_body", 0.045, 0.1, verts=10, swatch="coral")
    handle = nk.cylinder("mug_handle", 0.03, 0.012, loc=(0.05, 0, 0.05), verts=8, swatch="coral", rot=(math.radians(90), 0, 0))
    coffee = nk.cylinder("mug_coffee", 0.04, 0.002, loc=(0, 0, 0.096), verts=10, swatch="wood")
    o = nk.join("PROP_Mug", [body, handle, coffee]); nk.flat_shade(o); nk.base_center_origin(o); return o
