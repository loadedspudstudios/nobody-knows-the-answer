"""Nobody Knows The Answer: Blender helpers for low-poly, palette-textured props.

Use from Blender MCP (execute_blender_code) or headless:
    import sys; sys.path.append(r"<repo>/art/scripts"); import nkta_helpers as nk

Style rules: flat colors from one shared palette texture, chunky silhouettes,
1 unit = 1 m, origin at base center, glTF export with +Y up.
"""
import bpy, bmesh, math, os

# 24-swatch shared palette (append only: existing swatches keep their column) (index order = column in palette.png)
PALETTE = {
    "beige":    (0.93, 0.86, 0.72),
    "mint":     (0.60, 0.86, 0.74),
    "coral":    (0.96, 0.49, 0.42),
    "mustard":  (0.95, 0.76, 0.25),
    "blue":     (0.42, 0.58, 0.93),
    "wood":     (0.58, 0.40, 0.26),
    "offwhite": (0.97, 0.96, 0.92),
    "charcoal": (0.22, 0.23, 0.28),
    # characters
    "skin_light": (0.98, 0.84, 0.72),
    "skin_mid":   (0.84, 0.62, 0.45),
    "skin_dark":  (0.47, 0.31, 0.21),
    "hair_dark":  (0.14, 0.11, 0.10),
    "hair_brown": (0.45, 0.29, 0.17),
    "hair_ginger": (0.85, 0.45, 0.20),
    "khaki":      (0.78, 0.68, 0.48),
    "red":        (0.85, 0.15, 0.15),  # investigation string
    # Phase 6 set dressing (concept art: dark wood, gold crest, plants, navy chairs, blue-grey metal)
    "darkwood":   (0.42, 0.27, 0.18),
    "gold":       (0.93, 0.72, 0.22),
    "plant":      (0.30, 0.62, 0.36),
    "navy":       (0.27, 0.34, 0.56),
    "steel":      (0.52, 0.60, 0.68),
    "cream":      (0.90, 0.85, 0.75),
    "carpet":     (0.42, 0.45, 0.54),
    "black":      (0.13, 0.14, 0.18),
    # P6-13 / Phase 9 (append only: glbs built before this keep a 24-wide strip, Godot matches the width)
    "sky":        (0.70, 0.88, 0.95),  # lens glass, screens
    "slate":      (0.55, 0.53, 0.60),  # side-room wainscot and metal furniture
    "white":      (0.92, 0.93, 0.95),  # lab equipment, lab coat
}
SWATCHES = list(PALETTE.keys())
MAT_NAME = "MAT_NKTA_Palette"


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def palette_image():
    img = bpy.data.images.get("nkta_palette")
    if img:
        return img
    w = len(SWATCHES)
    img = bpy.data.images.new("nkta_palette", width=w, height=1, alpha=False)
    px = []
    for name in SWATCHES:
        r, g, b = (srgb_to_linear(v) for v in PALETTE[name])
        px += [r, g, b, 1.0]
    img.pixels = px
    img.pack()
    return img


def palette_material():
    mat = bpy.data.materials.get(MAT_NAME)
    if mat:
        return mat
    mat = bpy.data.materials.new(MAT_NAME)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.85
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = palette_image()
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def set_swatch(obj, swatch, faces=None):
    """Collapse UVs of `faces` (indices; None = all) onto the centre of a swatch."""
    if swatch not in PALETTE:
        raise ValueError(f"unknown swatch {swatch}; use one of {SWATCHES}")
    me = obj.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    if MAT_NAME not in [m.name for m in me.materials if m]:
        me.materials.append(palette_material())
    u = (SWATCHES.index(swatch) + 0.5) / len(SWATCHES)
    uv = me.uv_layers.active.data
    target = set(range(len(me.polygons))) if faces is None else set(faces)
    for poly in me.polygons:
        if poly.index in target:
            for li in poly.loop_indices:
                uv[li].uv = (u, 0.5)


def box(name, size, loc=(0, 0, 0), swatch="beige", bevel=0.0):
    """Box with its bottom at loc z. size = (x, y, z) in metres."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(loc[0], loc[1], loc[2] + size[2] / 2))
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    apply_transforms(o)
    if bevel > 0:
        bevel_silhouette(o, bevel)
    set_swatch(o, swatch)
    return o


def cylinder(name, radius, depth, loc=(0, 0, 0), verts=10, swatch="beige", rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth,
                                        location=(loc[0], loc[1], loc[2] + depth / 2), rotation=rot)
    o = bpy.context.active_object
    o.name = name
    apply_transforms(o)
    set_swatch(o, swatch)
    return o


def bevel_silhouette(obj, width=0.01, segments=1):
    m = obj.modifiers.new("Bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(40)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=m.name)


def apply_transforms(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def join(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    o.data.name = name
    return o


def base_center_origin(obj):
    """Put the origin at the bottom centre of the bounding box."""
    import mathutils
    bb = [obj.matrix_world @ mathutils.Vector(c) for c in obj.bound_box]
    cx = sum(v.x for v in bb) / 8
    cy = sum(v.y for v in bb) / 8
    cz = min(v.z for v in bb)
    bpy.context.scene.cursor.location = (cx, cy, cz)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    obj.location = (0, 0, 0)
    bpy.context.scene.cursor.location = (0, 0, 0)


def tri_count(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    me = obj.evaluated_get(dg).to_mesh()
    n = sum(len(p.vertices) - 2 for p in me.polygons)
    obj.evaluated_get(dg).to_mesh_clear()
    return n


def flat_shade(obj):
    for p in obj.data.polygons:
        p.use_smooth = False


def export_glb(obj, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, obj.name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
                              export_yup=True, export_apply=True)
    return path


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()


def render_thumbnail(obj, path, size=512, engine="BLENDER_WORKBENCH"):
    """3/4 view thumbnail. Use Workbench/EEVEE inside Blender (via MCP).
    Headless machines without a GPU: pass engine="CYCLES" (CPU)."""
    import mathutils
    scn = bpy.context.scene
    scn.render.resolution_x = scn.render.resolution_y = size
    temp = []
    if engine == "CYCLES":
        scn.render.engine = "CYCLES"
        scn.cycles.device = "CPU"
        scn.cycles.samples = 24
        world = scn.world or bpy.data.worlds.new("W")
        scn.world = world
        world.use_nodes = True
        bg = world.node_tree.nodes.get("Background")
        bg.inputs["Color"].default_value = (0.85, 0.88, 0.92, 1)
        bg.inputs["Strength"].default_value = 0.9
        sun = bpy.data.objects.new("ThumbSun", bpy.data.lights.new("ThumbSun", "SUN"))
        sun.data.energy = 3.0
        sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
        scn.collection.objects.link(sun)
        temp.append(sun)
    else:
        scn.render.engine = engine
        scn.display.shading.light = "STUDIO"
        scn.display.shading.color_type = "TEXTURE"
        scn.display.shading.show_object_outline = True
    r = max(obj.dimensions) * 1.9 + 0.05
    cam = bpy.data.objects.new("ThumbCam", bpy.data.cameras.new("ThumbCam"))
    scn.collection.objects.link(cam)
    temp.append(cam)
    centre = mathutils.Vector((0, 0, obj.dimensions.z / 2))
    cam.location = centre + mathutils.Vector((r * 0.75, -r, r * 0.6))
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    scn.camera = cam
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for t in temp:
        bpy.data.objects.remove(t)


def sphere(name, radius, loc=(0, 0, 0), swatch="beige", segments=8, rings=6, scale=(1, 1, 1)):
    """Low-poly UV sphere centred at loc."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    apply_transforms(o)
    set_swatch(o, swatch)
    return o


def cone(name, r1, r2, depth, loc=(0, 0, 0), verts=8, swatch="beige", rot=(0, 0, 0)):
    """Truncated cone with its bottom at loc z (r1 bottom radius, r2 top radius)."""
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth,
                                    location=(loc[0], loc[1], loc[2] + depth / 2), rotation=rot)
    o = bpy.context.active_object
    o.name = name
    apply_transforms(o)
    set_swatch(o, swatch)
    return o


def finish(name, parts):
    """Join, flat shade, origin at base centre: the last step of every prop script."""
    o = join(name, parts)
    flat_shade(o)
    base_center_origin(o)
    return o


def place(obj, loc):
    """Move an object (whose transforms are already applied) so its origin sits at loc, and bake it."""
    obj.location = loc
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj
