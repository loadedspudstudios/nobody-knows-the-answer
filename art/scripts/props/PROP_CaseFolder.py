import nkta_helpers as nk
def build():
    back = nk.box("cf_back", (0.24, 0.31, 0.004), swatch="mustard")
    paper = nk.box("cf_paper", (0.22, 0.29, 0.01), loc=(0.004, -0.004, 0.004), swatch="offwhite")
    front = nk.box("cf_front", (0.24, 0.30, 0.004), loc=(0, -0.005, 0.014), swatch="mustard")
    tab = nk.box("cf_tab", (0.08, 0.025, 0.004), loc=(0.06, 0.162, 0.0), swatch="mustard")
    label = nk.box("cf_label", (0.12, 0.05, 0.001), loc=(0, 0.06, 0.018), swatch="offwhite")
    stamp = nk.box("cf_stamp", (0.07, 0.025, 0.001), loc=(0.05, -0.09, 0.018), swatch="coral")
    o = nk.join("PROP_CaseFolder", [back, paper, front, tab, label, stamp]); nk.flat_shade(o); nk.base_center_origin(o); return o
