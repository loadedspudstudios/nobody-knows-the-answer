"""B02 Round lab stool: black padded seat on a steel post and five-foot base. 0.45 x 0.45 x 0.62 m."""
import math
import nkta_helpers as nk
def build():
    p = [nk.cylinder("ls_seat", 0.19, 0.07, loc=(0, 0, 0.55), verts=14, swatch="black"),
         nk.cylinder("ls_post", 0.025, 0.5, loc=(0, 0, 0.05), verts=8, swatch="steel"),
         nk.cylinder("ls_ring", 0.16, 0.015, loc=(0, 0, 0.25), verts=12, swatch="steel")]
    for i in range(5):
        a = i * 2 * math.pi / 5
        leg = nk.box(f"ls_leg{i}", (0.2, 0.03, 0.03), loc=(0, 0, 0.03), swatch="charcoal")
        leg.rotation_euler = (0, 0, a)
        nk.place(leg, (math.cos(a) * 0.1, math.sin(a) * 0.1, 0))
        p.append(leg)
    return nk.finish("PROP_LabStool", p)
