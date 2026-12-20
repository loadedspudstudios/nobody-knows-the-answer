"""B04 Records Archive: wire file basket with a few folders standing in it. 0.34 x 0.24 x 0.18 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("wb_floor", (0.34, 0.24, 0.01), swatch="charcoal")]
    for x in (-0.165, 0.165):
        p.append(nk.box(f"wb_end{x}", (0.01, 0.24, 0.16), loc=(x, 0, 0), swatch="charcoal"))
    for y in (-0.115, 0.115):
        p.append(nk.box(f"wb_top{y}", (0.34, 0.01, 0.01), loc=(0, y, 0.15), swatch="charcoal"))
        p.append(nk.box(f"wb_mid{y}", (0.34, 0.01, 0.01), loc=(0, y, 0.07), swatch="charcoal"))
        for i in range(5):
            p.append(nk.box(f"wb_bar{y}{i}", (0.006, 0.006, 0.16), loc=(-0.12 + i * 0.06, y, 0), swatch="charcoal"))
    for i, sw in enumerate(("mustard", "khaki", "mustard", "cream", "khaki")):
        p.append(nk.box(f"wb_f{i}", (0.3, 0.012, 0.2 - (i % 2) * 0.02), loc=(0, -0.08 + i * 0.04, 0.01), swatch=sw))
    return nk.finish("PROP_WireBasket", p)
