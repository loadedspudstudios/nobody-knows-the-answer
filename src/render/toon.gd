class_name Toon
## The game's 3D look (docs/08_Art_Style.md, target docs/img/style_target_v2.png). P30 replaced the hard toon bands
## and black outlines with soft, warm, painted materials: wrapped light, a little sheen, the painted atlas from
## tools/make_textures.py, and the warm shading baked into every model's vertex colours by nkta_helpers.soften().
## Call Toon.apply(node) on anything built from a glb or Palette materials. (The name stayed: 100 call sites use it.)
##
## The dark hull outline is off (OUTLINES). Its welded meshes are still what the item highlight draws with, so
## outline_mesh() stays: low-poly meshes have split normals, and pushing a hull out along them would tear it apart.

const OUTLINES: bool = false
const ATLAS: Texture2D = preload("res://assets/textures/atlas.png")
const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")
const RIM: float = 0.12
const RIM_TINT: float = 0.8
const ROUGHNESS: float = 0.62
const SHEEN: float = 0.28
const PALETTE_MAT: String = "MAT_NKTA_Palette"
## Swatch order of art/scripts/nkta_helpers.py PALETTE (tile index in the atlas, 8 to a row).
const SWATCHES: Array[String] = [
	"beige", "mint", "coral", "mustard", "blue", "wood", "offwhite", "charcoal",
	"skin_light", "skin_mid", "skin_dark", "hair_dark", "hair_brown", "hair_ginger", "khaki", "red",
	"darkwood", "gold", "plant", "navy", "steel", "cream", "carpet", "black",
	"sky", "slate", "white",
]

static var _outlines: Dictionary = {}  # width -> ShaderMaterial
static var _done: Dictionary = {}  # material instance id -> true
static var _outlined_meshes: Dictionary = {}  # source mesh instance id -> [source, ArrayMesh]


static func toonify(m: Material) -> void:
	var sm := m as BaseMaterial3D
	if sm == null or _done.has(sm.get_instance_id()):
		return
	_done[sm.get_instance_id()] = true
	if sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	if sm.resource_name.begins_with(PALETTE_MAT) and sm.albedo_texture:
		sm.albedo_texture = ATLAS
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sm.vertex_color_use_as_albedo = true  # the baked shading (meshes without any count as white)
	sm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	sm.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	sm.metallic = 0.0
	sm.metallic_specular = SHEEN
	sm.roughness = ROUGHNESS
	sm.rim_enabled = true
	sm.rim = RIM
	sm.rim_tint = RIM_TINT


## `width` is the old world-space weight (0.006 to 0.014); it maps to about 1.7 to 2.1 px at 1080p.
static func outline_material(width: float = 0.012) -> ShaderMaterial:
	if not _outlines.has(width):
		var m := ShaderMaterial.new()
		m.shader = OUTLINE_SHADER
		m.set_shader_parameter("pixels", 1.4 + width * 50.0)
		_outlines[width] = m
	return _outlines[width]


## Give one mesh instance a tight outline, when OUTLINES are on: swaps in the outline-ready copy of its mesh and sets the overlay.
static func outline(mi: MeshInstance3D, width: float = 0.012) -> void:
	if mi.mesh == null or not OUTLINES:
		return
	var om := outline_mesh(mi.mesh)
	if om != mi.mesh:
		mi.mesh = om
	mi.material_overlay = outline_material(width)


## A copy of `src` with CUSTOM0 = welded outline direction (length > 1 at corners) and CUSTOM1 = rest normal.
## Cached per source mesh, so 40 identical chairs share one copy.
static func outline_mesh(src: Mesh) -> Mesh:
	if src.has_meta(&"nkta_outline"):
		return src
	var key := src.get_instance_id()
	if _outlined_meshes.has(key):
		return (_outlined_meshes[key] as Array)[1]
	var out := ArrayMesh.new()
	out.set_meta(&"nkta_outline", true)
	out.resource_name = src.resource_name
	var am := src as ArrayMesh
	if am:
		out.blend_shape_mode = am.blend_shape_mode
		for b: int in am.get_blend_shape_count():
			out.add_blend_shape(am.get_blend_shape_name(b))
	var fmt_flags := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	fmt_flags |= Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	for s: int in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var prim := Mesh.PRIMITIVE_TRIANGLES
		var flags := fmt_flags
		var blends: Array = []
		if am:
			prim = am.surface_get_primitive_type(s)
			flags |= am.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			blends = am.surface_get_blend_shape_arrays(s)
		var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		if prim == Mesh.PRIMITIVE_TRIANGLES and normals.size() == verts.size() and verts.size() > 0:
			var dirs := _outline_dirs(verts, normals)
			arrays[Mesh.ARRAY_CUSTOM0] = dirs
			arrays[Mesh.ARRAY_CUSTOM1] = _pack3(normals)
		else:
			flags = 0
		out.add_surface_from_arrays(prim, arrays, blends, {}, flags)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, am.surface_get_name(s) if am else "")
	_outlined_meshes[key] = [src, out]
	return out


## Welds split vertices by position and gives every copy the same outward direction: the normalised sum of
## the distinct face normals there, lengthened so each face's hull plane moves out by the full width.
static func _outline_dirs(verts: PackedVector3Array, normals: PackedVector3Array) -> PackedFloat32Array:
	var groups: Dictionary = {}  # quantised position -> Array[Vector3] of distinct normals
	var keys: Array[Vector3i] = []
	keys.resize(verts.size())
	for i: int in verts.size():
		var k := Vector3i((verts[i] * 4096.0).round())
		keys[i] = k
		var n := normals[i].normalized()
		if not groups.has(k):
			groups[k] = [n]
			continue
		var list: Array = groups[k]
		var dup := false
		for e: Vector3 in list:
			if e.dot(n) > 0.999:
				dup = true
				break
		if not dup:
			list.append(n)
	var dir_of: Dictionary = {}
	for k: Vector3i in groups:
		var list: Array = groups[k]
		var sum := Vector3.ZERO
		for e: Vector3 in list:
			sum += e
		var d := sum.normalized() if sum.length() > 0.001 else (list[0] as Vector3)
		var lean := 1.0
		for e: Vector3 in list:
			lean = minf(lean, d.dot(e))
		dir_of[k] = d / clampf(lean, 0.5, 1.0)
	var out := PackedFloat32Array()
	out.resize(verts.size() * 3)
	for i: int in verts.size():
		var d: Vector3 = dir_of[keys[i]]
		out[i * 3] = d.x
		out[i * 3 + 1] = d.y
		out[i * 3 + 2] = d.z
	return out


static func _pack3(v: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(v.size() * 3)
	for i: int in v.size():
		out[i * 3] = v[i].x
		out[i * 3 + 1] = v[i].y
		out[i * 3 + 2] = v[i].z
	return out


## Restyle every material under `node`; give meshes an outline when `outline_width` > 0.
static func apply(node: Node, outline_width: float = 0.0) -> void:
	var mi := node as MeshInstance3D
	if mi and mi.mesh:
		if mi.material_override:
			toonify(mi.material_override)
		for i: int in mi.mesh.get_surface_count():
			var o := mi.get_surface_override_material(i)
			toonify(o if o else mi.mesh.surface_get_material(i))
		if outline_width > 0.0 and not (mi.material_override is BaseMaterial3D and (mi.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			outline(mi, outline_width)
	for c: Node in node.get_children():
		apply(c, outline_width)


## Instance a glb scene from res://assets/models/props in the game's look.
static func model(prop_name: String, outline_width: float = 0.012) -> Node3D:
	var scene := load("res://assets/models/props/%s.glb" % prop_name) as PackedScene
	var n := scene.instantiate() as Node3D
	apply(n, outline_width)
	return n
