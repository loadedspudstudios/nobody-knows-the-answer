"""A16 Potted floor plant: terracotta pot, chunky leaf clusters. 0.6 x 0.6 x 1.3 m."""
import math, nkta_helpers as nk
def build():
    p = [nk.cone("pf_pot", 0.17, 0.22, 0.38, verts=10, swatch="coral"),
         nk.cylinder("pf_rim", 0.235, 0.05, loc=(0, 0, 0.36), verts=10, swatch="coral"),
         nk.cylinder("pf_soil", 0.2, 0.02, loc=(0, 0, 0.39), verts=10, swatch="darkwood"),
         nk.cylinder("pf_stem", 0.025, 0.6, loc=(0, 0, 0.38), verts=6, swatch="wood")]
    for i, (a, r, z, s) in enumerate([(0, 0.12, 0.75, 0.2), (120, 0.13, 0.85, 0.18), (240, 0.12, 0.95, 0.19),
                                      (60, 0.08, 1.08, 0.17), (200, 0.06, 1.15, 0.15), (300, 0.0, 1.2, 0.14)]):
        x, y = math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r
        p.append(nk.sphere(f"pf_leaf{i}", s, loc=(x, y, z), swatch="plant", segments=7, rings=5, scale=(1.0, 1.0, 0.75)))
    return nk.finish("PROP_PlantFloor", p)
