"""B14 Pinned city map: paper card with a park, a river, a street grid and a red X. Lies in the XZ plane facing -Y,
0.012 thick, so it can be pinned flat on the cork. 0.56 x 0.012 x 0.4 m."""
import nkta_helpers as nk
def build():
    W, H = 0.56, 0.4
    p = [nk.box("cm_paper", (W, 0.006, H), swatch="cream"),
         nk.box("cm_park", (0.14, 0.004, 0.1), loc=(-0.15, -0.004, 0.22), swatch="mint"),
         nk.box("cm_river", (W - 0.02, 0.004, 0.035), loc=(0, -0.004, 0.08), swatch="blue")]
    for i in range(5):
        p.append(nk.box(f"cm_v{i}", (0.012, 0.005, H - 0.02), loc=(-0.22 + i * 0.11, -0.005, 0.01), swatch="offwhite"))
    for i in range(3):
        p.append(nk.box(f"cm_h{i}", (W - 0.02, 0.005, 0.012), loc=(0, -0.005, 0.15 + i * 0.1), swatch="offwhite"))
    import math
    for a in (45, -45):
        x = nk.box(f"cm_x{a}", (0.1, 0.004, 0.016), loc=(0, 0, 0), swatch="red")
        x.rotation_euler = (0, math.radians(a), 0)
        nk.place(x, (0.15, -0.008, 0.27))
        p.append(x)
    return nk.finish("PROP_CityMap", p)
