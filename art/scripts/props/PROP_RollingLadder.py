"""B04 Records Archive: rolling library ladder. 5 treads up to a 1.05 m platform, handrails, 4 casters.
0.55 m wide (X), 0.8 m deep (Y), 1.95 m tall. Climbed from the -Y side; the platform is at the +Y end."""
import math, nkta_helpers as nk
W, TOP = 0.55, 1.05
def build():
    p = []
    run = 0.5
    ang = math.atan2(TOP, run)
    lng = math.hypot(TOP, run)
    for x in (-W / 2, W / 2):
        s = nk.box(f"rl_str{x}", (0.035, 0.05, lng + 0.05), loc=(0, 0, -lng / 2 - 0.025), swatch="slate")  # origin mid-length
        s.rotation_euler = (-(math.pi / 2 - ang), 0, 0)
        nk.place(s, (x, -0.4 + run / 2, 0.06 + TOP / 2))
        p.append(s)
        p += [nk.box(f"rl_back{x}", (0.035, 0.035, TOP + 0.85), loc=(x, 0.32, 0.06), swatch="slate"),
              nk.box(f"rl_rail{x}", (0.03, 0.42, 0.03), loc=(x, 0.12, TOP + 0.85), swatch="charcoal"),
              nk.box(f"rl_foot{x}", (0.04, 0.8, 0.04), loc=(x, -0.04, 0.05), swatch="charcoal")]
        p.append(nk.box(f"rl_rpost{x}", (0.025, 0.025, 1.08), loc=(x, -0.08, TOP * 0.66 + 0.1), swatch="charcoal"))
        for y in (-0.42, 0.32):
            p.append(nk.cylinder(f"rl_wheel{x}{y}", 0.04, 0.03, verts=8, swatch="black", rot=(0, math.radians(90), 0)))
            nk.place(p[-1], (x, y, 0.04))
    for i in range(4):
        t = (i + 1) / 5
        p.append(nk.box(f"rl_tread{i}", (W - 0.02, 0.12, 0.025), loc=(0, -0.4 + run * t, 0.06 + TOP * t), swatch="steel", bevel=0.003))
    p.append(nk.box("rl_platform", (W + 0.02, 0.34, 0.035), loc=(0, 0.17, TOP + 0.03), swatch="steel", bevel=0.004))
    p.append(nk.box("rl_kick", (W, 0.02, 0.1), loc=(0, 0.33, TOP + 0.06), swatch="slate"))
    return nk.finish("PROP_RollingLadder", p)
