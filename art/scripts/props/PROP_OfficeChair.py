"""A06 Office chair: star base on castors, gas lift, padded seat, rounded back. Back is on the -Y side
(Godot's +Z, matching the greybox chair). 0.6 x 0.6 x 1.05 m."""
import math, nkta_helpers as nk
def build():
    p = []
    for i in range(5):
        a = math.radians(90 + i * 72)
        x, y = math.cos(a) * 0.15, math.sin(a) * 0.15
        leg = nk.box(f"ch_leg{i}", (0.3, 0.05, 0.04), loc=(0, 0, -0.02), swatch="charcoal")
        leg.rotation_euler = (0, 0, a); nk.apply_transforms(leg)
        p.append(nk.place(leg, (x, y, 0.08)))
        p.append(nk.sphere(f"ch_castor{i}", 0.035, loc=(math.cos(a) * 0.29, math.sin(a) * 0.29, 0.035), swatch="black", segments=6, rings=4))
    p += [nk.cylinder("ch_lift", 0.03, 0.34, loc=(0, 0, 0.08), verts=8, swatch="steel"),
          nk.box("ch_seat", (0.52, 0.5, 0.09), loc=(0, 0, 0.42), swatch="charcoal", bevel=0.035),
          nk.box("ch_spine", (0.06, 0.05, 0.22), loc=(0, -0.24, 0.48), swatch="charcoal"),
          nk.box("ch_back", (0.48, 0.08, 0.46), loc=(0, -0.27, 0.58), swatch="charcoal", bevel=0.05)]
    for s in (-1, 1):
        p += [nk.box(f"ch_arm{s}", (0.05, 0.3, 0.04), loc=(0.27 * s, 0.0, 0.66), swatch="black", bevel=0.01),
              nk.box(f"ch_armpost{s}", (0.04, 0.04, 0.16), loc=(0.27 * s, -0.08, 0.5), swatch="black")]
    return nk.finish("PROP_OfficeChair", p)
