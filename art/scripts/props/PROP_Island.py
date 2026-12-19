"""A03 Central island: dark wood counter with a lighter top and a kick plate. 3.0 x 1.4 x 0.95 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("is_kick", (2.84, 1.24, 0.08), swatch="black"),
         nk.box("is_body", (2.9, 1.3, 0.85), loc=(0, 0, 0.05), swatch="darkwood", bevel=0.02),
         nk.box("is_top", (3.0, 1.4, 0.06), loc=(0, 0, 0.89), swatch="wood", bevel=0.015)]
    for x in (-0.97, 0.0, 0.97):
        for y in (-0.66, 0.66):
            p.append(nk.box(f"is_panel{x}{y}", (0.86, 0.02, 0.62), loc=(x, y, 0.15), swatch="wood", bevel=0.005))
    return nk.finish("PROP_Island", p)
