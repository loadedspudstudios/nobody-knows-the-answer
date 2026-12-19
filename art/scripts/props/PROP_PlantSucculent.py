"""A16 Desk succulent in a little mug-shaped pot. 0.12 x 0.12 x 0.16 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.cylinder("ps_pot", 0.055, 0.08, verts=8, swatch="cream"),
         nk.cylinder("ps_band", 0.057, 0.015, loc=(0, 0, 0.05), verts=8, swatch="blue")]
    for i in range(6):
        a = math.radians(i * 60)
        leaf = nk.sphere(f"ps_leaf{i}", 0.03, loc=(math.cos(a) * 0.03, math.sin(a) * 0.03, 0.1), swatch="mint", segments=6, rings=4, scale=(1, 1, 1.5))
        p.append(leaf)
    p.append(nk.sphere("ps_core", 0.025, loc=(0, 0, 0.13), swatch="plant", segments=6, rings=4, scale=(1, 1, 1.4)))
    return nk.finish("PROP_PlantSucculent", p)
