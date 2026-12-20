"""B02 Lab bench island: slate top over grey drawer banks with dark handles. Long axis X. 2.0 x 0.9 x 0.92 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("lb_top", (2.0, 0.9, 0.05), loc=(0, 0, 0.87), swatch="charcoal", bevel=0.012),
         nk.box("lb_kick", (1.9, 0.8, 0.08), loc=(0, 0, 0), swatch="black")]
    for side, x in (("L", -0.62), ("R", 0.62)):
        p.append(nk.box(f"lb_bank{side}", (0.72, 0.84, 0.79), loc=(x, 0, 0.08), swatch="slate"))
        for i in range(3):
            z = 0.16 + i * 0.25
            for y in (-0.425, 0.425):
                p.append(nk.box(f"lb_h{side}{i}{y}", (0.26, 0.02, 0.025), loc=(x, y, z + 0.12), swatch="black"))
    p.append(nk.box("lb_mid", (0.52, 0.84, 0.06), loc=(0, 0, 0.8), swatch="slate"))
    return nk.finish("PROP_LabBench", p)
