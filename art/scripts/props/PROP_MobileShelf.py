"""B04 Records Archive: one carriage of mobile (rolling) shelving, double-sided, loaded with archive boxes.
Long axis X (2.6 m), 0.5 m deep, 2.45 m tall. Crank wheel on the +X end panel. Faces -Y (both long sides are fronts)."""
import math, random, nkta_helpers as nk
L, D, H = 2.6, 0.5, 2.45
LEVELS = (0.1, 0.58, 1.06, 1.54, 2.02)
def build():
    rng = random.Random(13)
    p = [nk.box("ms_base", (L, D - 0.04, 0.08), swatch="charcoal", bevel=0.01),
         nk.box("ms_cap", (L + 0.02, D + 0.02, 0.04), loc=(0, 0, H - 0.04), swatch="slate", bevel=0.005),
         nk.box("ms_spine", (L - 0.14, 0.02, H - 0.2), loc=(0, 0, 0.1), swatch="steel")]
    for x in (-L / 2 + 0.02, L / 2 - 0.02):
        p.append(nk.box(f"ms_end{x}", (0.04, D - 0.01, H - 0.05), loc=(x, 0, 0.005), swatch="steel", bevel=0.008))
    for i, z in enumerate(LEVELS):
        p.append(nk.box(f"ms_shelf{i}", (L - 0.1, D - 0.03, 0.025), loc=(0, 0, z), swatch="steel", bevel=0.003))
        for side in (-1, 1):
            p.append(nk.box(f"ms_lip{i}{side}", (L - 0.11, 0.012, 0.045), loc=(0, side * (D / 2 - 0.012), z - 0.01), swatch="slate"))
            x = -L / 2 + 0.12  # boxes stay well clear of the end panels (no coplanar or poking faces)
            k = 0
            while True:
                w = 0.36 if rng.random() < 0.7 else 0.3
                if x + w > L / 2 - 0.12:
                    break
                if rng.random() < 0.12:
                    x += w + 0.04  # a gap, so the shelves look used
                    continue
                h = 0.27 if w > 0.33 else 0.3
                yy = side * (D / 4 + rng.uniform(-0.01, 0.01))
                p += [nk.box(f"ms_b{i}{side}{k}", (w, D / 2 - 0.05, h), loc=(x + w / 2, yy, z + 0.03), swatch="khaki", bevel=0.004),
                      nk.box(f"ms_l{i}{side}{k}", (w * 0.45, 0.01, h * 0.3), loc=(x + w / 2, yy + side * ((D / 2 - 0.05) / 2 + 0.006), z + 0.03 + h * 0.3), swatch="offwhite")]
                x += w + 0.04
                k += 1
    # Crank wheel with 3 spokes and a handle on the +X end panel.
    ex = L / 2 + 0.03
    wheel = nk.cylinder("ms_hub", 0.035, 0.06, verts=8, swatch="charcoal", rot=(0, math.radians(90), 0))
    nk.place(wheel, (ex + 0.03, 0, 1.1))
    ring = nk.cylinder("ms_ring", 0.2, 0.025, verts=14, swatch="red", rot=(0, math.radians(90), 0))
    nk.place(ring, (ex + 0.06, 0, 1.1))
    hole = nk.cylinder("ms_ring_in", 0.17, 0.03, verts=14, swatch="steel", rot=(0, math.radians(90), 0))
    nk.place(hole, (ex + 0.062, 0, 1.1))
    p += [wheel, ring, hole]
    for a in range(3):
        ang = a * 2 * math.pi / 3
        s = nk.box(f"ms_spoke{a}", (0.02, 0.025, 0.18), loc=(0, 0, -0.09), swatch="red")
        s.rotation_euler = (ang, 0, 0)
        nk.place(s, (ex + 0.06, 0, 1.1))
        p.append(s)
    knob = nk.cylinder("ms_knob", 0.02, 0.1, verts=6, swatch="charcoal", rot=(0, math.radians(90), 0))
    nk.place(knob, (ex + 0.12, 0, 1.28))
    p.append(knob)
    # Label holder on the end panel.
    p.append(nk.box("ms_tag", (0.012, 0.34, 0.16), loc=(ex - 0.005, 0, 1.75), swatch="cream"))
    return nk.finish("PROP_MobileShelf", p)
