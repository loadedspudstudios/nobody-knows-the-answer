"""A16 Sad droopy plant (comedy): one wilted stalk flopped over the side of its pot, one brown leaf on the floor... of the pot. 0.4 x 0.3 x 0.5 m."""
import math, bpy, nkta_helpers as nk
def build():
    p = [nk.cone("sp_pot", 0.1, 0.13, 0.22, verts=8, swatch="steel"),
         nk.cylinder("sp_soil", 0.12, 0.02, loc=(0, 0, 0.2), verts=8, swatch="darkwood")]
    pts = [(0, 0, 0.22), (0.02, 0, 0.36), (0.09, 0, 0.44), (0.18, 0, 0.42), (0.24, 0, 0.32)]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        dx, dz = b[0] - a[0], b[2] - a[2]
        L = math.hypot(dx, dz)
        seg = nk.cylinder(f"sp_stem{i}", 0.012, L, verts=6, swatch="khaki", rot=(0, math.atan2(dx, dz), 0))
        nk.place(seg, ((a[0] + b[0]) / 2, 0, (a[2] + b[2]) / 2))
        p.append(seg)
    p.append(nk.sphere("sp_leaf", 0.05, loc=(0.25, 0, 0.29), swatch="khaki", segments=6, rings=4, scale=(0.6, 1.0, 1.5)))
    p.append(nk.sphere("sp_dead", 0.04, loc=(-0.06, 0.03, 0.22), swatch="wood", segments=6, rings=4, scale=(1.3, 0.8, 0.25)))
    return nk.finish("PROP_PlantSad", p)
