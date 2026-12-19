"""B01 Red 'ON AIR' light box (the text is a Label3D in game so it can light up). Faces -Y. 0.56 x 0.1 x 0.2 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("oa_case", (0.56, 0.08, 0.2), loc=(0, 0.01, 0), swatch="black", bevel=0.01),
         nk.box("oa_face", (0.5, 0.02, 0.15), loc=(0, -0.035, 0.025), swatch="red"),
         nk.box("oa_mount", (0.08, 0.04, 0.06), loc=(0, 0.06, 0.07), swatch="charcoal")]
    return nk.finish("PROP_OnAirBox", p)
