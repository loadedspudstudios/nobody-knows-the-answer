"""B02 Open laptop, screen tilted back. Faces -Y. 0.34 x 0.26 x 0.22 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("lt_base", (0.34, 0.24, 0.02), loc=(0, 0, 0), swatch="charcoal", bevel=0.005),
         nk.box("lt_keys", (0.29, 0.11, 0.004), loc=(0, 0.02, 0.02), swatch="black"),
         nk.box("lt_pad", (0.09, 0.06, 0.003), loc=(0, -0.08, 0.02), swatch="slate")]
    lid = nk.box("lt_lid", (0.34, 0.015, 0.22), loc=(0, 0, 0), swatch="charcoal", bevel=0.005)
    scr = nk.box("lt_scr", (0.31, 0.004, 0.19), loc=(0, -0.009, 0.015), swatch="navy")
    for o in (lid, scr):
        o.rotation_euler = (-0.25, 0, 0)
        nk.place(o, (0, 0.13 + (0.0 if o is lid else -0.01), 0.125))
    p += [lid, scr]
    return nk.finish("PROP_Laptop", p)
