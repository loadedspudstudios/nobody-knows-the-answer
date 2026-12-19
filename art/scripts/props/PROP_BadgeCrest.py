"""A02/U04 Agency badge crest: gold shield with a star and a magnifying glass, for the logo wall. Faces -Y. 0.9 x 0.08 x 1.0 m."""
import math, bpy, bmesh, nkta_helpers as nk
def shield(name, w, h, depth, y, swatch):
    me = bpy.data.meshes.new(name)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    pts = [(-w / 2, h), (w / 2, h), (w / 2, h * 0.45), (w * 0.3, h * 0.15), (0, 0), (-w * 0.3, h * 0.15), (-w / 2, h * 0.45)]
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z)) for x, z in pts]
    f = bm.faces.new(vs)
    bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in bm.verts:
        if abs(v.co.y - y) < 1e-6 and v not in vs:
            pass
    ext = [v for v in bm.verts if v not in vs]
    for v in ext:
        v.co.y += depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    nk.set_swatch(o, swatch)
    return o
def build():
    p = [shield("cr_back", 0.9, 1.0, 0.04, 0.0, "darkwood"),
         shield("cr_gold", 0.8, 0.9, 0.04, -0.04, "gold")]
    nk.place(p[1], (0, 0, 0.05))
    star = nk.cylinder("cr_star", 0.17, 0.03, verts=5, swatch="offwhite", rot=(math.radians(90), 0, 0))
    nk.place(star, (0, -0.09, 0.66))
    lens = nk.cylinder("cr_lens", 0.1, 0.03, verts=10, swatch="charcoal", rot=(math.radians(90), 0, 0))
    nk.place(lens, (-0.05, -0.09, 0.36))
    glass = nk.cylinder("cr_glass", 0.075, 0.035, verts=10, swatch="cream", rot=(math.radians(90), 0, 0))
    nk.place(glass, (-0.05, -0.095, 0.36))
    handle = nk.box("cr_handle", (0.045, 0.03, 0.18), swatch="charcoal")
    handle.rotation_euler = (0, math.radians(-45), 0); nk.apply_transforms(handle)
    nk.place(handle, (0.08, -0.08, 0.18))
    p += [star, lens, glass, handle]
    return nk.finish("PROP_BadgeCrest", p)
