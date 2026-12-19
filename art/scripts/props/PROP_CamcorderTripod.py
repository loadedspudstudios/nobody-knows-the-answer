"""B01 Camcorder on a tripod with a red tally light. Lens points -Y. 0.6 x 0.6 x 1.55 m."""
import math
import nkta_helpers as nk
def build():
    p = []
    for i in range(3):
        a = math.radians(90 + i * 120)
        x, y = math.cos(a) * 0.22, math.sin(a) * 0.22
        top = 1.3
        length = math.sqrt(x * x + y * y + top * top)
        dx, dy = -x / length, -y / length
        rx = -math.asin(dy)
        ry = math.asin(dx / math.cos(rx))
        # cylinder() puts loc at the bottom of an upright cylinder, then rotates about its centre.
        p.append(nk.cylinder(f"ct_leg{i}", 0.012, length, loc=(x / 2, y / 2, top / 2 - length / 2), verts=6, swatch="black", rot=(rx, ry, 0)))
    p += [nk.cylinder("ct_head", 0.04, 0.06, loc=(0, 0, 1.28), verts=8, swatch="black"),
          nk.box("ct_body", (0.12, 0.26, 0.13), loc=(0, 0.02, 1.34), swatch="charcoal", bevel=0.012),
          nk.box("ct_grip", (0.04, 0.16, 0.05), loc=(0.08, 0.04, 1.37), swatch="black"),
          nk.cylinder("ct_lens", 0.045, 0.09, loc=(0, -0.12, 1.405), verts=10, swatch="black", rot=(math.pi / 2, 0, 0)),
          nk.cylinder("ct_glass", 0.034, 0.01, loc=(0, -0.205, 1.405), verts=10, swatch="sky", rot=(math.pi / 2, 0, 0)),
          nk.box("ct_screen", (0.015, 0.09, 0.07), loc=(-0.075, 0.0, 1.37), swatch="sky"),
          nk.sphere("ct_tally", 0.014, loc=(0.03, -0.09, 1.48), swatch="red", segments=6, rings=4)]
    return nk.finish("PROP_CamcorderTripod", p)
