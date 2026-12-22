"""P29-05 Case 004 evidence: the bar sink, washed glasses and the microphone. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvBarSink",
    "brief": "Steel bar sink with two spotless glasses, a gold microphone and a red thread in the drain. Exam screen hero, seen at 0.5 m.",
    "category": "prop",
    "dims_m": (0.62, 0.4, 0.34),
    "tris": (400, 1500),
    "swatches": ['steel', 'white', 'charcoal', 'sky', 'gold', 'red', 'black', 'darkwood'],
    "silhouette": "a square basin with a bent tap, glasses on the left, microphone on the right",
    "parts": {
        "primary": "counter, basin walls, tap, 2 glasses, mic",
        "secondary": "drain, thread, tap handles, bubbles",
    },
    "materials": "white rim, steel basin, sky glasses, gold mic, red thread",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def _glass(i, x, y):
    return nk.lathe(f"bs_glass{i}", [(0.034, 0), (0.034, 0.006), (0.006, 0.012), (0.006, 0.07), (0.045, 0.13), (0.04, 0.13), (0, 0.082)], loc=(x, y, 0.13), verts=10, swatch="sky")


def blockout():
    mic = nk.lathe("bs_mic", [(0, 0), (0.014, 0), (0.019, 0.12), (0.024, 0.126), (0.034, 0.15), (0.034, 0.172), (0.022, 0.194), (0, 0.2)],
                   loc=(0.215, -0.13, 0.152), verts=10, swatch="charcoal", rot=(-math.pi / 2 + 0.06, 0, 0.28))
    nk.paint(mic, "gold", lambda c, n: (c.y - (-0.13)) > 0.118)
    return [nk.box("bs_front", (0.6, 0.09, 0.13), loc=(0, -0.155, 0), swatch="white"), nk.box("bs_back", (0.6, 0.09, 0.13), loc=(0, 0.155, 0), swatch="white"),
            nk.box("bs_l", (0.17, 0.22, 0.13), loc=(-0.215, 0, 0), swatch="white"), nk.box("bs_r", (0.17, 0.22, 0.13), loc=(0.215, 0, 0), swatch="white"),
            nk.box("bs_floor", (0.26, 0.22, 0.03), loc=(0, 0, 0.0), swatch="steel"),
            _glass(0, -0.235, 0.0), _glass(1, -0.17, -0.12), mic]


def detail(parts):
    parts += [nk.lathe("bs_tap", [(0.016, 0), (0.016, 0.17), (0, 0.17)], loc=(0, 0.15, 0.13), verts=8, swatch="steel"),
              nk.lathe("bs_spout", [(0, 0), (0.014, 0), (0.014, 0.15), (0, 0.15)], loc=(0, 0.16, 0.3), verts=8, swatch="steel", rot=(math.pi / 2 + 0.1, 0, 0)),
              nk.lathe("bs_tip", [(0, 0), (0.014, 0), (0.014, 0.03), (0, 0.03)], loc=(0, 0.022, 0.26), verts=8, swatch="steel"),
              nk.lathe("bs_drain", [(0.036, 0), (0.036, 0.005), (0.026, 0.005), (0.02, 0.002), (0, 0.002)], loc=(0, -0.02, 0.03), verts=12, swatch="charcoal"),
              nk.box("bs_kick", (0.62, 0.4, 0.012), loc=(0, 0, -0.012), swatch="darkwood")]
    for i, (y, z, r) in enumerate(((-0.02, 0.036, 0.0), (-0.045, 0.036, 0.8), (-0.066, 0.036, 0.3))):
        t = nk.rbox(f"bs_thread{i}", (0.008, 0.032, 0.007), swatch="red", radius=0.003, segments=1)
        t.rotation_euler = (0, 0, r)
        parts.append(nk.place(t, (0.005 + i * 0.006, y, z)))
    for i, (x, sw) in enumerate(((-0.055, "red"), (0.055, "sky"))):
        parts.append(nk.lathe(f"bs_knob{i}", [(0.012, 0), (0.012, 0.03), (0.026, 0.034), (0.026, 0.052), (0, 0.056)], loc=(x, 0.155, 0.13), verts=8, swatch="steel"))
        parts.append(nk.cylinder(f"bs_dot{i}", 0.012, 0.004, loc=(x, 0.155, 0.185), verts=8, swatch=sw))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
