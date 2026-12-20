"""B03 CCTV jog panel: slanted control box with a jog wheel, coloured buttons and a red record button. Front -Y. 0.5 x 0.26 x 0.14 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.box("jp_base", (0.5, 0.26, 0.06), swatch="charcoal", bevel=0.008),
         nk.box("jp_slant", (0.5, 0.2, 0.05), loc=(0, 0.02, 0.05), swatch="charcoal", bevel=0.008),
         nk.cylinder("jp_wheel", 0.05, 0.025, loc=(0.14, -0.02, 0.1), verts=12, swatch="black"),
         nk.cylinder("jp_knob", 0.012, 0.02, loc=(0.16, -0.03, 0.125), verts=6, swatch="steel"),
         nk.cylinder("jp_rec", 0.018, 0.03, loc=(-0.18, 0.05, 0.1), verts=8, swatch="red")]
    for i, sw in enumerate(("mint", "coral", "mustard", "blue", "offwhite", "coral")):
        p.append(nk.box(f"jp_b{i}", (0.035, 0.03, 0.02), loc=(-0.12 + (i % 3) * 0.05, -0.04 + (i // 3) * 0.05, 0.1), swatch=sw))
    return nk.finish("PROP_JogPanel", p)
