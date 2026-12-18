import nkta_helpers as nk
def build():
    pin = nk.cylinder("tt_pin", 0.0012, 0.012, verts=6, swatch="charcoal")
    neck = nk.cylinder("tt_neck", 0.004, 0.006, loc=(0, 0, 0.012), verts=8, swatch="coral")
    head = nk.cylinder("tt_head", 0.007, 0.004, loc=(0, 0, 0.018), verts=10, swatch="coral")
    o = nk.join("PROP_Thumbtack", [pin, neck, head]); nk.flat_shade(o); nk.base_center_origin(o); return o
