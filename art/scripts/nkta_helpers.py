"""Nobody Knows The Answer: Blender helpers for low-poly, palette-textured props.

Use from Blender MCP (execute_blender_code) or headless:
    import sys; sys.path.append(r"<repo>/art/scripts"); import nkta_helpers as nk

Style rules (docs/08_Art_Style.md): soft edges, painted tiles from one shared atlas, baked warm shading, chunky silhouettes,
1 unit = 1 m, origin at base center, glTF export with +Y up.
"""
import bpy, bmesh, math, os

# 24-swatch shared palette (append only: existing swatches keep their column) (index order = column in palette.png)
PALETTE = {
    "beige":    (0.93, 0.82, 0.64),
    "mint":     (0.56, 0.77, 0.62),
    "coral":    (0.87, 0.43, 0.31),
    "mustard":  (0.95, 0.71, 0.25),
    "blue":     (0.30, 0.50, 0.82),
    "wood":     (0.74, 0.46, 0.25),
    "offwhite": (0.98, 0.94, 0.86),
    "charcoal": (0.26, 0.24, 0.25),
    # characters
    "skin_light": (0.96, 0.76, 0.60),
    "skin_mid":   (0.85, 0.58, 0.39),
    "skin_dark":  (0.47, 0.30, 0.20),
    "hair_dark":  (0.14, 0.11, 0.10),
    "hair_brown": (0.45, 0.29, 0.17),
    "hair_ginger": (0.85, 0.45, 0.20),
    "khaki":      (0.77, 0.61, 0.41),
    "red":        (0.78, 0.17, 0.16),  # investigation string
    # Phase 6 set dressing (concept art: dark wood, gold crest, plants, navy chairs, blue-grey metal)
    "darkwood":   (0.45, 0.27, 0.16),
    "gold":       (0.93, 0.69, 0.27),
    "plant":      (0.37, 0.61, 0.25),
    "navy":       (0.22, 0.33, 0.54),
    "steel":      (0.53, 0.58, 0.64),
    "cream":      (0.95, 0.86, 0.73),
    "carpet":     (0.74, 0.55, 0.42),
    "black":      (0.15, 0.14, 0.16),
    # P6-13 / Phase 9 (append only: glbs built before this keep a 24-wide strip, Godot matches the width)
    "sky":        (0.66, 0.83, 0.91),  # lens glass, screens
    "slate":      (0.53, 0.49, 0.49),  # side-room wainscot and metal furniture
    "white":      (0.95, 0.93, 0.90),  # lab equipment, lab coat
}
SWATCHES = list(PALETTE.keys())
MAT_NAME = "MAT_NKTA_Palette"


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


GRID = (8, 4)  # tiles in assets/textures/atlas.png (tools/make_textures.py): swatch i sits in column i % 8, row i // 8


def palette_image():
    """An 8 x 4 pixel stand-in for the painted atlas, so glbs stay tiny. Godot swaps in the real one (Toon)."""
    img = bpy.data.images.get("palette")
    if img:
        return img
    cols, rows = GRID
    img = bpy.data.images.new("palette", cols, rows)
    px = [0.0] * (cols * rows * 4)
    for i in range(cols * rows):
        name = SWATCHES[i] if i < len(SWATCHES) else SWATCHES[0]
        c, r = i % cols, rows - 1 - i // cols  # Blender images start at the bottom row
        px[(r * cols + c) * 4:(r * cols + c) * 4 + 4] = [*PALETTE[name], 1.0]
    img.pixels = px
    img.pack()
    return img


def tile_centre(swatch):
    i = SWATCHES.index(swatch)
    return (i % GRID[0] + 0.5) / GRID[0], 1.0 - (i // GRID[0] + 0.5) / GRID[1]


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
    u, v = tile_centre(swatch)
    uv = me.uv_layers.active.data
    target = set(range(len(me.polygons))) if faces is None else set(faces)
    for poly in me.polygons:
        if poly.index in target:
            for li in poly.loop_indices:
                uv[li].uv = (u, v)


def smooth_verts(verts, radius):
    """P30: round things are properly round. Counts under 8 are a shape choice (hex pencils, square posts) and stay."""
    return verts if verts < 8 else max(verts, 24 if radius > 0.12 else 18 if radius > 0.03 else 12)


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
    bpy.ops.mesh.primitive_cylinder_add(vertices=smooth_verts(verts, radius), radius=radius, depth=depth,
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
    r = obj.dimensions.length * 1.35 + 0.02  # frame the bounding box diagonal so small props fill the shot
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
    if segments >= 7:
        segments, rings = max(segments, 18 if radius > 0.05 else 12), max(rings, 12 if radius > 0.05 else 8)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    apply_transforms(o)
    set_swatch(o, swatch)
    return o


def cone(name, r1, r2, depth, loc=(0, 0, 0), verts=8, swatch="beige", rot=(0, 0, 0)):
    """Truncated cone with its bottom at loc z (r1 bottom radius, r2 top radius)."""
    bpy.ops.mesh.primitive_cone_add(vertices=smooth_verts(verts, max(r1, r2)), radius1=r1, radius2=r2, depth=depth,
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


# ---------------------------------------------------------------------------------------------------------------
# Model pipeline v2 (P0-11, docs/06_Model_Pipeline.md): richer shapes for the Detail stage, and the
# Optimize + Validate stage every prop passes before export.
# ---------------------------------------------------------------------------------------------------------------

def _mesh_object(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    return o


def rbox(name, size, loc=(0, 0, 0), swatch="beige", radius=0.01, segments=2):
    """Rounded box (soft toy-like corners), bottom at loc z. Keep segments at 1-2: each one costs triangles."""
    o = box(name, size, loc=loc, swatch=swatch)
    m = o.modifiers.new("Round", "BEVEL")
    m.width = min(radius, min(size) * 0.45)
    m.segments = segments
    m.limit_method = "NONE"
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)
    set_swatch(o, swatch)
    return o


def lathe(name, profile, loc=(0, 0, 0), verts=10, swatch="beige", rot=(0, 0, 0), caps=True):
    """Spin a side profile around the local Z axis: profile = [(radius, z), ...] from bottom to top.
    Ends with radius > 0 get a flat cap (caps=False leaves them open: label bands, and hollow rings whose
    profile ends where it starts). Good for knobs, eyepieces, bottles, lamp shades, chair bases.
    The local origin (0, 0, 0) of the profile ends up at loc after rotating by rot."""
    verts = smooth_verts(verts, max(r for r, _z in profile))
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r <= 1e-6:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / verts), r * math.sin(2 * math.pi * i / verts), z))
                          for i in range(verts)])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        for i in range(verts):
            j = (i + 1) % verts
            if len(a) == 1:
                bm.faces.new((a[0], b[i], b[j]))
            elif len(b) == 1:
                bm.faces.new((a[i], b[0], a[j]))
            else:
                bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps and len(rings[0]) > 1:
        bm.faces.new(list(reversed(rings[0])))
    if caps and len(rings[-1]) > 1:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _mesh_object(name, bm)
    o.rotation_euler = rot
    o.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    set_swatch(o, swatch)
    return o


def extrude(name, outline, depth, loc=(0, 0, 0), swatch="beige", bevel=0.0, axis="Y"):
    """Extrude a 2D side outline: outline = [(x, z), ...] (counter-clockwise, may be concave) drawn in the XZ
    plane and pushed `depth` along Y (centred on loc y). axis="X" draws it in the YZ plane as [(y, z), ...] and
    pushes along X. For C-shaped arms, chair sides, brackets, signs: one shape instead of a pile of boxes."""
    bm = bmesh.new()
    h = depth / 2
    if axis == "Y":
        front = [bm.verts.new((x, -h, z)) for x, z in outline]
        back = [bm.verts.new((x, h, z)) for x, z in outline]
    else:
        front = [bm.verts.new((-h, y, z)) for y, z in outline]
        back = [bm.verts.new((h, y, z)) for y, z in outline]
    n = len(outline)
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _mesh_object(name, bm)
    o.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if bevel > 0:
        bevel_silhouette(o, bevel)
    set_swatch(o, swatch)
    return o


def flat(name, outline, thickness, loc=(0, 0, 0), swatch="beige"):
    """A flat plate: outline = [(x, y), ...] seen from above, `thickness` thick, bottom at loc z. Paper planes, wings, fins."""
    bm = bmesh.new()
    lo = [bm.verts.new((x, y, 0)) for x, y in outline]
    hi = [bm.verts.new((x, y, thickness)) for x, y in outline]
    bm.faces.new(lo)
    bm.faces.new(list(reversed(hi)))
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _mesh_object(name, bm)
    return set_swatch(o, swatch) or place(o, loc)


def paint(obj, swatch, where):
    """Recolour the faces of obj for which where(center, normal) is True (both mathutils.Vector, object space).
    Use for colour breakup: trims, a darker top, a label band. Example: paint(o, "black", lambda c, n: n.z > 0.9)."""
    faces = [p.index for p in obj.data.polygons if where(p.center, p.normal)]
    set_swatch(obj, swatch, faces)
    return obj


def mirror_x(obj, name=None):
    """A copy of obj mirrored across X = 0 (for left/right knobs, legs, handles)."""
    c = obj.copy()
    c.data = obj.data.copy()
    c.name = name or obj.name + "_mx"
    bpy.context.scene.collection.objects.link(c)
    c.scale = (-1, 1, 1)
    apply_transforms(c)
    bm = bmesh.new()
    bm.from_mesh(c.data)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(c.data)
    bm.free()
    return c


def optimize(obj, merge=0.0005, dissolve_deg=0.5):
    """Optimize stage: weld duplicate verts, drop zero-area faces, merge coplanar faces that share a swatch
    (delimit UV, so colour boundaries survive), and point every normal outward."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=merge)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=merge * 0.5)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(dissolve_deg), use_dissolve_boundaries=False,
                             verts=bm.verts, edges=bm.edges, delimit={"UV", "MATERIAL"})
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    loose = [v for v in bm.verts if not v.link_edges]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    flat_shade(obj)
    return obj


SOFT_COST = 5  # rounding every edge may cost up to this many times the sculpt's own triangle budget
UV_PAD = 0.07  # share of a tile kept clear at each side, so neighbouring colours never bleed in


def _shells(bm):
    """The separate pieces of a joined model, as lists of faces."""
    seen, out = set(), []
    for f0 in bm.faces:
        if f0 in seen:
            continue
        seen.add(f0)
        todo, shell = [f0], []
        while todo:
            f = todo.pop()
            shell.append(f)
            for v in f.verts:
                for g in v.link_faces:
                    if g not in seen:
                        seen.add(g)
                        todo.append(g)
        out.append(shell)
    return out


def _bounds(faces):
    import mathutils
    vs = [v.co for f in faces for v in f.verts]
    lo = mathutils.Vector([min(v[i] for v in vs) for i in range(3)])
    return lo, mathutils.Vector([max(v[i] for v in vs) for i in range(3)]) - lo


def soften(obj, shade=True, width=0.2, ground=True):
    """P30, the last step of every model: the soft hand-painted look of docs/img/style_target_v2.png.
      1 round: every hard edge of every piece gets a bevel sized to that piece, then smooth shading
      2 unwrap: each piece is laid onto its swatch's painted atlas tile at real size, grain along its long side
      3 shade: warm contact shadows and lighter worn edges are baked into vertex colours"""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    worn = bm.faces.layers.int.new("worn")
    for shell in _shells(bm):
        _lo, d = _bounds(shell)
        thin, big = min(d), max(d)
        if big < 0.02 or thin < 0.003:
            continue
        w = max(0.0012, min(width * thin, 0.022))
        hard = [e for e in {e for f in shell for e in f.edges}
                if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(50)]
        if hard:
            res = bmesh.ops.bevel(bm, geom=hard, offset=w, offset_type="OFFSET", segments=2 if w > 0.005 else 1, profile=0.5,
                                  affect="EDGES", clamp_overlap=True, material=-1)
            for f in res["faces"]:
                f[worn] = 1
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0001)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-8], context="FACES_ONLY")
    _unwrap(bm)
    bm.normal_update()
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0) < math.radians(52)
    if shade:
        _bake_shade(bm, worn, ground)
    bm.faces.layers.int.remove(bm.faces.layers.int["worn"])
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    m = obj.modifiers.new("Weighted", "WEIGHTED_NORMAL")  # big faces stay flat, only the rounded edge turns
    m.keep_sharp = True
    m.weight = 80
    bpy.ops.object.modifier_move_to_index(modifier=m.name, index=0)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return obj


def _unwrap(bm):
    import random
    uv = bm.loops.layers.uv.verify()
    cols, rows = GRID
    for n, shell in enumerate(_shells(bm)):
        lo, d = _bounds(shell)
        order = sorted(range(3), key=lambda i: -d[i])  # the grain follows the longest side
        size = max(0.6, max(d) * 1.02)  # a tile covers 0.6 m, or the whole piece when that is longer
        rng = random.Random(n * 31 + len(shell))
        off = [rng.random() * (1.0 - d[i] / size) for i in range(3)]
        for f in shell:
            c = f.loops[0][uv].uv
            col, row = min(cols - 1, int(c.x * cols)), min(rows - 1, int(c.y * rows))
            axis = max(range(3), key=lambda i: abs(f.normal[i]))
            a, b = [i for i in order if i != axis]
            for l in f.loops:
                p = [(l.vert.co[i] - lo[i]) / size + off[i] for i in (a, b)]
                l[uv].uv = [(k + UV_PAD + min(1.0, max(0.0, t)) * (1 - 2 * UV_PAD)) / m for k, t, m in zip((col, row), p, (cols, rows))]


_RAYS = None


def _bake_shade(bm, worn, ground):
    import mathutils
    from mathutils.bvhtree import BVHTree
    global _RAYS
    if _RAYS is None:  # 26 directions over a sphere
        _RAYS = []
        for i in range(52):
            z = 1 - 2 * (i + 0.5) / 52
            r, a = math.sqrt(1 - z * z), i * 2.399963
            _RAYS.append(mathutils.Vector((r * math.cos(a), r * math.sin(a), z)))
    bm.verts.ensure_lookup_table()
    lo, d = _bounds(bm.faces)
    reach = min(0.45, max(0.03, max(d) * 0.35))
    tree = BVHTree.FromBMesh(bm)
    layer = bm.loops.layers.float_color.new("Col")
    dark = mathutils.Vector((0.40, 0.24, 0.20))  # shadows are warm brown, never grey
    seen = {}
    for f in bm.faces:
        for l in f.loops:
            v = l.vert
            key = (v.index, round(f.normal.x, 1), round(f.normal.y, 1), round(f.normal.z, 1))
            if key not in seen:
                n = (v.normal + f.normal * 2).normalized()
                at, hit, total = v.co + f.normal * 0.0015 + (f.calc_center_median() - v.co).normalized() * 0.0008, 0.0, 0.0
                for r in _RAYS:
                    w = r.dot(n)
                    if w <= 0.12:
                        continue
                    total += w
                    _p, _n, _i, dist = tree.ray_cast(at, r, reach)
                    if dist is not None:
                        hit += w * (1 - 0.6 * dist / reach)
                    elif ground and r.z < 0 and (at.z - lo.z) / -r.z < reach:
                        hit += w * 0.55 * (1 - (at.z - lo.z) / -r.z / reach)
                seen[key] = hit / max(total, 1e-6)
            k = min(1.0, seen[key] * 1.15)
            k = k * k * (3 - 2 * k) * 0.45 + k * 0.55
            light = 1.0 if f[worn] else 0.86
            c = mathutils.Vector((light, light, light)).lerp(dark * light, k * 0.85)
            l[layer] = (c.x, c.y, c.z, 1.0)


def loft(name, rings, loc=(0, 0, 0), swatch="beige", verts=16, power=2.6):
    """P30: a soft body shape. rings = [(z, half_x, half_y, centre_x, centre_y), ...] from bottom to top (centres optional).
    power 2 is an ellipse, 4 is nearly a box. For torsos, heads, limbs, cushions, shoes."""
    bm = bmesh.new()
    loops = []
    for r in rings:
        z, hx, hy = r[:3]
        cx, cy = r[3:5] if len(r) >= 5 else (0.0, 0.0)
        ring = []
        for i in range(verts):
            a = 2 * math.pi * (i + 0.5) / verts
            c, s = math.cos(a), math.sin(a)
            ring.append(bm.verts.new((cx + hx * math.copysign(abs(c) ** (2 / power), c), cy + hy * math.copysign(abs(s) ** (2 / power), s), z)))
        loops.append(ring)
    for a, b in zip(loops, loops[1:]):
        for i in range(verts):
            j = (i + 1) % verts
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _mesh_object(name, bm)
    return set_swatch(o, swatch) or place(o, loc)


def torus(name, ring, tube, loc=(0, 0, 0), swatch="beige", rot=(0, 0, 0), arc=(0, 360), verts=16, sides=8):
    """P30: a bent tube (mug handles, rings, wheel rims). arc = (start, end) in degrees; open ends get caps."""
    bm = bmesh.new()
    full = arc[1] - arc[0] >= 360
    loops = []
    for i in range(verts + (0 if full else 1)):
        a = math.radians(arc[0] + (arc[1] - arc[0]) * i / verts)
        loops.append([bm.verts.new(((ring + tube * math.cos(t)) * math.cos(a), (ring + tube * math.cos(t)) * math.sin(a), tube * math.sin(t)))
                      for t in (2 * math.pi * k / sides for k in range(sides))])
    for a, b in zip(loops, loops[1:] + (loops[:1] if full else [])):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], b[k], b[j], a[j]))
    if not full:
        bm.faces.new(loops[0])
        bm.faces.new(list(reversed(loops[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _mesh_object(name, bm)
    o.rotation_euler = rot
    o.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    set_swatch(o, swatch)
    return o


def leaf(name, length, width, loc, yaw, pitch, swatch="plant", droop=0.5, segs=5):
    """P30: one pointed, folded, drooping leaf growing from loc. yaw turns it round Z, pitch lifts it (radians)."""
    bm = bmesh.new()
    rows, x, z, a = [], 0.0, 0.0, pitch
    for i in range(segs + 1):
        t = i / segs
        w = width * 0.5 * (math.sin(math.pi * min(1.0, 0.12 + t * 0.88)) ** 0.8) if i < segs else 0.0
        rows.append((x, z, w))
        x += math.cos(a) * length / segs
        z += math.sin(a) * length / segs
        a -= droop / segs * (1 + t)
    th = 0.004
    top, bot = [], []
    for x, z, w in rows:
        if w <= 1e-5:
            v = bm.verts.new((x, 0, z))
            top.append((v, v, v))
            bot.append((v, v, v))
        else:
            top.append((bm.verts.new((x, -w, z + w * 0.35)), bm.verts.new((x, 0, z)), bm.verts.new((x, w, z + w * 0.35))))
            bot.append((top[-1][0], bm.verts.new((x, 0, z - th)), top[-1][2]))
    for a0, a1, b0, b1 in zip(top, top[1:], bot, bot[1:]):
        for k in (0, 1):
            for q in ((a0[k], a0[k + 1], a1[k + 1], a1[k]), (b0[k + 1], b0[k], b1[k], b1[k + 1])):
                q = list(dict.fromkeys(q))
                if len(q) > 2:
                    bm.faces.new(q)
    bm.faces.new((top[0][0], top[0][1], top[0][2], bot[0][1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _mesh_object(name, bm)
    o.rotation_euler = (0, 0, yaw)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return set_swatch(o, swatch) or place(o, loc)


def validate(obj, plan=None):
    """Game-ready check. Returns (errors, warnings) as lists of strings. Errors fail the build under --strict.
    plan (the PLAN dict of a prop script) adds the budget and size checks."""
    import mathutils
    errors, warns = [], []
    me = obj.data
    tris = tri_count(obj)
    mats = [m.name for m in me.materials if m]
    if mats != [MAT_NAME]:
        errors.append(f"materials {mats}: want exactly [{MAT_NAME}] (palette only)")
    if not me.uv_layers:
        errors.append("no UVs")
    else:
        uv = me.uv_layers.active.data
        off = 0
        for p in me.polygons:
            cells = set()
            for li in p.loop_indices:
                x, y = uv[li].uv.x * GRID[0], uv[li].uv.y * GRID[1]
                cells.add((int(x), int(y)))
                off += min(x % 1, 1 - x % 1, y % 1, 1 - y % 1) < UV_PAD * 0.9
            off += len(cells) > 1
        if off:
            errors.append(f"{off} UV corners outside their atlas tile (colour will bleed)")
    bb = [mathutils.Vector(c) for c in obj.bound_box]
    minz = min(v.z for v in bb)
    cx = (min(v.x for v in bb) + max(v.x for v in bb)) / 2
    cy = (min(v.y for v in bb) + max(v.y for v in bb)) / 2
    if abs(minz) > 0.002 or abs(cx) > 0.01 or abs(cy) > 0.01:
        msg = f"origin not at base centre (bbox centre {cx:.3f},{cy:.3f}, floor {minz:.3f})"
        # a plan can opt out (hinged doors pivot on the hinge); older scripts without a plan only get a warning
        if plan and plan.get("origin", "base") == "base":
            errors.append(msg)
        elif not plan:
            warns.append(msg)
    if tuple(round(s, 4) for s in obj.scale) != (1, 1, 1) or any(abs(r) > 1e-5 for r in obj.rotation_euler):
        errors.append("unapplied rotation/scale")
    zero = sum(1 for p in me.polygons if p.area < 1e-8)
    if zero:
        errors.append(f"{zero} zero-area faces")
    bm = bmesh.new()
    bm.from_mesh(me)
    open_edges = sum(1 for e in bm.edges if len(e.link_faces) < 2)
    bm.free()
    if open_edges:
        warns.append(f"{open_edges} open edges (holes show through the outline shader)")
    if plan:
        lo, hi = plan.get("tris", (0, 10 ** 9))
        if tris > hi * SOFT_COST:
            errors.append(f"{tris} tris over budget {hi} x {SOFT_COST} for the soft pass")
        elif tris < lo:
            warns.append(f"{tris} tris under {lo}: silhouette may read too plain")
        want = plan.get("dims_m")
        if want:
            got = [round(d, 3) for d in obj.dimensions]
            for axis, w, g in zip("XYZ", want, got):
                if w and abs(g - w) / w > plan.get("dims_tol", 0.15):
                    errors.append(f"size {axis} {g} m vs plan {w} m")
        for s in plan.get("swatches", []):
            if s not in PALETTE:
                errors.append(f"plan swatch {s} not in palette")
    return errors, warns


def clay(obj):
    """Shape-review look for the Blockout and Detail stages: one neutral grey material, so the silhouette is
    judged before colour. Never exported (validate() rejects any material but the palette)."""
    mat = bpy.data.materials.get("MAT_Clay")
    if mat is None:
        mat = bpy.data.materials.new("MAT_Clay")
        mat.use_nodes = True
        b = mat.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (0.16, 0.16, 0.18, 1)
        b.inputs["Roughness"].default_value = 0.9
        mat.diffuse_color = (0.5, 0.5, 0.52, 1)
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return obj


STAGES = ("blockout", "detail", "final")


def build_stage(mod, stage="final"):
    """Run one stage of a prop script module (same call from tools/build_props.py and from Blender MCP).
    v2 scripts define PLAN, blockout() and detail(parts); older scripts only build(), which counts as final.
      blockout: primary shapes only, clay material   (pipeline step 3, shape review)
      detail:   + secondary shapes and bevels, clay  (step 4, silhouette review)
      final:    palette colours, optimize()d         (steps 4-5, the exported model): soften() rounds, unwraps and shades it"""
    if stage not in STAGES:
        raise ValueError(f"stage {stage}: use one of {STAGES}")
    clear_scene()
    if hasattr(mod, "blockout"):
        parts = mod.blockout()
        if stage != "blockout":
            parts = mod.detail(parts)
        o = finish(mod.PLAN["name"], parts)
    else:
        o = mod.build()
    if stage == "final":
        optimize(o)
        low = min(v.co.z for v in o.data.vertices)
        soften(o)
        drift = low - min(v.co.z for v in o.data.vertices)  # rounding a sharp rim can lift the model a few mm
        if abs(drift) > 1e-4:
            for v in o.data.vertices:
                v.co.z += drift
    else:
        clay(o)
    return o


def render_wire(obj, path, size=384):
    """Optimize-stage render: the coloured model with its edges drawn on, to review topology and density."""
    w = obj.copy()
    w.data = obj.data.copy()
    w.name = "WireOverlay"
    bpy.context.scene.collection.objects.link(w)
    m = w.modifiers.new("Wire", "WIREFRAME")
    m.thickness = max(obj.dimensions) * 0.0035
    m.use_replace = True
    m.offset = 1.0
    mat = bpy.data.materials.get("MAT_Wire") or bpy.data.materials.new("MAT_Wire")
    mat.use_nodes = True
    b = mat.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (0.03, 0.03, 0.05, 1)
    b.inputs["Roughness"].default_value = 1.0
    w.data.materials.clear()
    w.data.materials.append(mat)
    render_thumbnail(obj, path, size, engine="CYCLES")
    bpy.data.objects.remove(w)
