"""A20 Crumpled paper ball: a lumpy low-poly sphere. 0.12 m."""
import random, nkta_helpers as nk
def build():
    o = nk.sphere("PROP_PaperBall", 0.06, loc=(0, 0, 0.06), swatch="cream", segments=7, rings=5)
    rnd = random.Random(7)
    for v in o.data.vertices:
        v.co *= 1.0 + rnd.uniform(-0.18, 0.12)
    nk.flat_shade(o); nk.base_center_origin(o)
    return o
