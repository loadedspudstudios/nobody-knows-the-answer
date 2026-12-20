"""B02 Wall-mounted analysis monitor (the readout is a Label3D in game). Faces -Y. 1.1 x 0.08 x 0.68 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("wm_frame", (1.1, 0.05, 0.68), loc=(0, 0, 0), swatch="black", bevel=0.01),
         nk.box("wm_screen", (1.02, 0.01, 0.6), loc=(0, -0.026, 0.04), swatch="navy"),
         nk.box("wm_mount", (0.2, 0.05, 0.2), loc=(0, 0.045, 0.24), swatch="charcoal"),
         nk.box("wm_led", (0.02, 0.012, 0.012), loc=(0.5, -0.028, 0.012), swatch="mint")]
    return nk.finish("PROP_WallMonitor", p)
