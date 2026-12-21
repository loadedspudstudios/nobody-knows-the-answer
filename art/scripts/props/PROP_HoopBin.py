"""B23 A waste bin with a tiny basketball hoop and backboard taped to it. Paper basketball, seen from 1 to 7 m. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_HoopBin",
    "brief": "A waste bin with a tiny basketball hoop and backboard taped to it. Paper basketball, seen from 1 to 7 m.",
    "category": "prop",
    "dims_m": (0.52, 0.56, 1.12),
    "tris": (200, 900),
    "swatches": ['steel', 'offwhite', 'red', 'darkwood', 'charcoal'],
    "silhouette": "open bin with a square backboard standing over it",
    "parts": {
        "primary": "hollow bin, backboard, post",
        "secondary": "orange-red square, rim ring, tape strips",
    },
    "materials": "steel bin, off-white board, red rim and square",
    "collision": "custom",
}


def blockout():
    return [
        nk.lathe("hb_bin", [(0, 0), (0.2, 0), (0.25, 0.5), (0.232, 0.5), (0.184, 0.03), (0, 0.03)], verts=14, swatch="steel"),
        nk.box("hb_board", (0.52, 0.025, 0.4), loc=(0, 0.29, 0.72), swatch="offwhite"),
        nk.box("hb_post", (0.06, 0.03, 0.68), loc=(0, 0.27, 0.06), swatch="darkwood"),
    ]


def detail(parts):
    import bpy
    bpy.ops.mesh.primitive_torus_add(major_segments=14, minor_segments=5, major_radius=0.235, minor_radius=0.013, location=(0, 0, 0.7))
    ring = bpy.context.active_object
    ring.name = "hb_ring"
    nk.apply_transforms(ring)
    nk.set_swatch(ring, "red")
    parts += [ring,
              nk.box("hb_rimarm", (0.05, 0.06, 0.02), loc=(0, 0.258, 0.69), swatch="red")]
    bpy.ops.mesh.primitive_torus_add(major_segments=14, minor_segments=5, major_radius=0.242, minor_radius=0.016, location=(0, 0, 0.5))
    lip = bpy.context.active_object
    lip.name = "hb_lip"
    nk.apply_transforms(lip)
    nk.set_swatch(lip, "charcoal")
    parts.append(lip)
    for x in (-0.11, 0.11):
        parts.append(nk.box(f"hb_sqv{x}", (0.018, 0.008, 0.18), loc=(x, 0.275, 0.78), swatch="red"))
    for z in (0.78, 0.942):
        parts.append(nk.box(f"hb_sqh{z}", (0.202, 0.008, 0.018), loc=(0, 0.274, z), swatch="red"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
