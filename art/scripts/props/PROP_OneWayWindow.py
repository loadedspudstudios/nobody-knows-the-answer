"""B01 One-way observation window frame (the glass is set in game: mirror on the room side, tinted on the office side).
Frame spans the wall's 0.2 m depth. Opening 1.3 x 1.1 m. Faces -Y. 1.46 x 0.26 x 1.24 m."""
import nkta_helpers as nk
def build():
    w, h, d, t = 1.3, 1.1, 0.26, 0.08
    p = [nk.box("ow_sill", (w + 2 * t, d + 0.06, 0.05), loc=(0, 0, 0), swatch="darkwood", bevel=0.008),
         nk.box("ow_head", (w + 2 * t, d, t), loc=(0, 0, h + 0.05), swatch="charcoal"),
         nk.box("ow_jambL", (t, d, h), loc=(-(w + t) / 2, 0, 0.05), swatch="charcoal"),
         nk.box("ow_jambR", (t, d, h), loc=((w + t) / 2, 0, 0.05), swatch="charcoal")]
    return nk.finish("PROP_OneWayWindow", p)
