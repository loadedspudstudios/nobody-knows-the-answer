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
    import mathutils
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
        centres = [(i + 0.5) / len(SWATCHES) for i in range(len(SWATCHES))]
        off = sum(1 for p in me.polygons for li in p.loop_indices
                  if abs(uv[li].uv.y - 0.5) > 1e-3 or min(abs(uv[li].uv.x - c) for c in centres) > 1e-3)
        if off:
            errors.append(f"{off} UV loops off a palette swatch centre (colour will bleed)")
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
        if tris > hi:
            errors.append(f"{tris} tris over budget {hi}")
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
      final:    palette colours, optimize()d         (steps 4-5, the exported model)"""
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
