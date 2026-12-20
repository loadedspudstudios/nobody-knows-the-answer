"""B02 Test-tube rack with four tubes (red and blue caps, coloured liquid). 0.22 x 0.08 x 0.16 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("tt_base", (0.22, 0.08, 0.015), loc=(0, 0, 0), swatch="white"),
         nk.box("tt_shelf", (0.22, 0.08, 0.012), loc=(0, 0, 0.07), swatch="white")]
    for x in (-0.105, 0.105):
        p.append(nk.box(f"tt_side{x}", (0.012, 0.08, 0.09), loc=(x, 0, 0), swatch="white"))
    for i, (liq, cap) in enumerate((("coral", "red"), ("mint", "blue"), ("mustard", "red"), ("sky", "blue"))):
        x = -0.07 + i * 0.047
        p += [nk.cylinder(f"tt_glass{i}", 0.011, 0.13, loc=(x, 0, 0.012), verts=8, swatch="sky"),
              nk.cylinder(f"tt_liq{i}", 0.0115, 0.06, loc=(x, 0, 0.014), verts=8, swatch=liq),
              nk.cylinder(f"tt_cap{i}", 0.013, 0.02, loc=(x, 0, 0.142), verts=8, swatch=cap)]
    return nk.finish("PROP_TestTubeRack", p)
