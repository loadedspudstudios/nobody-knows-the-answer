"""B03 CCTV 2x2 monitor wall: one black bezel with four screens (feeds are drawn in game). Faces -Y. 1.9 x 0.1 x 1.15 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("mw_frame", (1.9, 0.06, 1.15), swatch="black", bevel=0.012),
         nk.box("mw_mount", (0.5, 0.05, 0.4), loc=(0, 0.05, 0.38), swatch="charcoal")]
    for i, (x, z) in enumerate(((-0.465, 0.6), (0.465, 0.6), (-0.465, 0.05), (0.465, 0.05))):
        p.append(nk.box(f"mw_scr{i}", (0.89, 0.01, 0.5), loc=(x, -0.031, z), swatch="navy"))
    p.append(nk.box("mw_led", (0.03, 0.012, 0.012), loc=(0.88, -0.032, 0.015), swatch="mint"))
    return nk.finish("PROP_MonitorWall", p)
