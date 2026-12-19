"""A22 Keyboard and mouse. 0.55 x 0.16 x 0.03 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("kb_body", (0.42, 0.15, 0.022), swatch="charcoal", bevel=0.006)]
    for r in range(4):
        for c in range(10):
            p.append(nk.box(f"kb_k{r}{c}", (0.03, 0.025, 0.008), loc=(-0.18 + c * 0.04, -0.05 + r * 0.033, 0.022), swatch="offwhite"))
    p.append(nk.box("kb_space", (0.16, 0.025, 0.008), loc=(0, -0.083 + 0.0, 0.022), swatch="offwhite"))
    p.append(nk.sphere("kb_mouse", 0.035, loc=(0.27, 0, 0.015), swatch="charcoal", segments=8, rings=4, scale=(0.8, 1.2, 0.45)))
    return nk.finish("PROP_Keyboard", p)
