"""B02 Yellow biohazard bin with a lid (symbol and BIOHAZARD text are a Label3D in game). Faces -Y. 0.42 x 0.36 x 0.62 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("bh_body", (0.3, 0.3, 0.56), loc=(0, 0, 0), swatch="mustard", bevel=0.01),
         nk.box("bh_lid", (0.33, 0.33, 0.05), loc=(0, 0, 0.56), swatch="mustard", bevel=0.01),
         nk.box("bh_handle", (0.16, 0.03, 0.025), loc=(0, -0.15, 0.6), swatch="charcoal")]
    return nk.finish("PROP_BiohazardBin", p)
