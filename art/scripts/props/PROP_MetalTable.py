"""B13 Brushed-metal table (Interrogation, CCTV evidence table, Archive reading desk). 1.4 x 0.8 x 0.76 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("mt_top", (1.4, 0.8, 0.05), loc=(0, 0, 0.71), swatch="slate", bevel=0.012),
         nk.box("mt_apron", (1.26, 0.66, 0.08), loc=(0, 0, 0.63), swatch="charcoal")]
    for x in (-0.64, 0.64):
        for y in (-0.34, 0.34):
            p.append(nk.box(f"mt_leg{x}{y}", (0.05, 0.05, 0.71), loc=(x, y, 0), swatch="charcoal"))
    return nk.finish("PROP_MetalTable", p)
