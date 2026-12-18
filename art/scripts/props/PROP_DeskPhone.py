import math, nkta_helpers as nk
def build():
    base = nk.box("ph_base", (0.22, 0.18, 0.06), swatch="charcoal", bevel=0.012)
    top = nk.box("ph_top", (0.16, 0.12, 0.03), loc=(0, 0.01, 0.06), swatch="charcoal", bevel=0.008)
    hand = nk.box("ph_handset", (0.24, 0.05, 0.035), loc=(0, -0.02, 0.09), swatch="coral", bevel=0.012)
    ear1 = nk.cylinder("ph_ear1", 0.03, 0.03, loc=(-0.1, -0.02, 0.1), verts=8, swatch="coral")
    ear2 = nk.cylinder("ph_ear2", 0.03, 0.03, loc=(0.1, -0.02, 0.1), verts=8, swatch="coral")
    keys = nk.box("ph_keys", (0.09, 0.05, 0.008), loc=(0, 0.05, 0.09), swatch="offwhite")
    o = nk.join("PROP_DeskPhone", [base, top, hand, ear1, ear2, keys]); nk.flat_shade(o); nk.base_center_origin(o); return o
