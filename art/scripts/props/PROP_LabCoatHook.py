"""B02 White lab coat hanging on a wall hook. Faces -Y. 0.5 x 0.15 x 1.1 m (origin at the hem)."""
import nkta_helpers as nk
def build():
    p = [nk.box("lc_body", (0.46, 0.1, 0.85), loc=(0, 0, 0.1), swatch="white", bevel=0.03),
         nk.box("lc_shoulders", (0.36, 0.09, 0.12), loc=(0, 0, 0.92), swatch="white", bevel=0.03),
         nk.box("lc_split", (0.012, 0.11, 0.55), loc=(0, -0.002, 0.1), swatch="slate"),
         nk.box("lc_pocket", (0.11, 0.108, 0.1), loc=(-0.12, -0.003, 0.65), swatch="offwhite"),
         nk.box("lc_hook", (0.04, 0.12, 0.04), loc=(0, 0.04, 1.02), swatch="steel"),
         nk.box("lc_plate", (0.08, 0.02, 0.08), loc=(0, 0.075, 1.0), swatch="steel")]
    for x in (-0.25, 0.25):
        p.append(nk.box(f"lc_sleeve{x}", (0.09, 0.09, 0.72), loc=(x, 0.005, 0.22), swatch="white", bevel=0.02))
    return nk.finish("PROP_LabCoatHook", p)
