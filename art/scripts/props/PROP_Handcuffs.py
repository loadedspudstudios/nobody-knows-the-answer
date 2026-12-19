"""B01 Handcuffs lying flat: two rings and a short chain. 0.24 x 0.1 x 0.02 m."""
import bpy
import nkta_helpers as nk
def build():
    p = []
    for i, x in enumerate((-0.07, 0.07)):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.042, minor_radius=0.008, major_segments=12, minor_segments=4, location=(x, 0, 0.008))
        o = bpy.context.active_object
        o.name = f"hc_ring{i}"
        nk.apply_transforms(o)
        nk.set_swatch(o, "steel")
        p.append(o)
        p.append(nk.box(f"hc_lock{i}", (0.03, 0.02, 0.014), loc=(x * 0.5, 0, 0.001), swatch="steel"))
    p.append(nk.box("hc_chain", (0.03, 0.008, 0.006), loc=(0, 0, 0.004), swatch="charcoal"))
    return nk.finish("PROP_Handcuffs", p)
