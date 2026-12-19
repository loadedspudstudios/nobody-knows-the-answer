"""P9-01 Door frame for the side-room doorways: two jambs and a header around a 1.0 x 2.1 m opening. Faces -Y. 1.16 x 0.24 x 2.18 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("df_jambL", (0.08, 0.24, 2.18), loc=(-0.54, 0, 0), swatch="darkwood", bevel=0.008),
         nk.box("df_jambR", (0.08, 0.24, 2.18), loc=(0.54, 0, 0), swatch="darkwood", bevel=0.008),
         nk.box("df_head", (1.16, 0.24, 0.08), loc=(0, 0, 2.1), swatch="darkwood", bevel=0.008)]
    return nk.finish("PROP_DoorFrame", p)
