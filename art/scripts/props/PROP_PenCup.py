"""B14 Desk pen cup with chunky markers (red, black, blue) and a pencil. 0.1 x 0.1 x 0.2 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.cylinder("pc_cup", 0.045, 0.1, verts=10, swatch="charcoal")]
    for i, (sw, ang, h) in enumerate([("red", 8, 0.15), ("black", -10, 0.16), ("blue", 3, 0.14), ("mustard", -4, 0.17)]):
        m = nk.cylinder(f"pc_m{i}", 0.011, h, verts=6, swatch=sw)
        m.rotation_euler = (math.radians(ang), math.radians(ang * 0.7), 0)
        nk.place(m, ((i % 2 - 0.5) * 0.035, ((i // 2) - 0.5) * 0.035, 0.02 + h / 2))
        p.append(m)
    return nk.finish("PROP_PenCup", p)
