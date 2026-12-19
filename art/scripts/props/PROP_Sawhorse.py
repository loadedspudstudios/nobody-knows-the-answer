"""B13 Striped sawhorse barrier for rooms still being fitted out ("PARDON OUR DUST"). Faces -Y. 1.2 x 0.5 x 0.9 m."""
import math, nkta_helpers as nk
def build():
    p = []
    for i in range(4):
        sw = "mustard" if i % 2 == 0 else "black"
        p.append(nk.box(f"sh_bar{i}", (0.3, 0.04, 0.16), loc=(-0.45 + i * 0.3, -0.02, 0.72), swatch=sw))
    for x in (-0.5, 0.5):
        for s in (-1, 1):
            leg = nk.box(f"sh_leg{x}{s}", (0.05, 0.05, 0.92), swatch="white")
            leg.rotation_euler = (math.radians(14 * s), 0, 0)
            nk.place(leg, (x, 0.11 * s, -0.02))
            p.append(leg)
    return nk.finish("PROP_Sawhorse", p)
