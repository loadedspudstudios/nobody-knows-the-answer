class_name Toon
## P6-01: the game's look. Every material is a 2-band toon (Godot's toon diffuse, no specular) with a
## soft rim light, and chunky props and characters get an inverted-hull outline (assets/shaders/outline.gdshader).
## Call Toon.apply(node) on anything built from a glb or from Palette materials.

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")
const RIM: float = 0.35
const RIM_TINT: float = 0.6

static var _outlines: Dictionary = {}  # width -> ShaderMaterial
static var _done: Dictionary = {}  # material instance id -> true


static func toonify(m: Material) -> void:
	var sm := m as BaseMaterial3D
	if sm == null or _done.has(sm.get_instance_id()):
		return
	_done[sm.get_instance_id()] = true
	if sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED  # flat colour bands, no glossy hotspots
	sm.roughness = maxf(sm.roughness, 0.7)
	sm.rim_enabled = true
	sm.rim = RIM
	sm.rim_tint = RIM_TINT


static func outline_material(width: float = 0.012) -> ShaderMaterial:
	if not _outlines.has(width):
		var m := ShaderMaterial.new()
		m.shader = OUTLINE_SHADER
		m.set_shader_parameter("width", width)
		_outlines[width] = m
	return _outlines[width]


## Toon every material under `node`; give meshes an outline when `outline_width` > 0.
static func apply(node: Node, outline_width: float = 0.0) -> void:
	var mi := node as MeshInstance3D
	if mi and mi.mesh:
		if mi.material_override:
			toonify(mi.material_override)
		for i: int in mi.mesh.get_surface_count():
			var o := mi.get_surface_override_material(i)
			toonify(o if o else mi.mesh.surface_get_material(i))
		if outline_width > 0.0 and not (mi.material_override is BaseMaterial3D and (mi.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			mi.material_overlay = outline_material(outline_width)
	for c: Node in node.get_children():
		apply(c, outline_width)


## Instance a glb scene from res://assets/models/props, toon it and (optionally) outline it.
static func model(prop_name: String, outline_width: float = 0.012) -> Node3D:
	var scene := load("res://assets/models/props/%s.glb" % prop_name) as PackedScene
	var n := scene.instantiate() as Node3D
	apply(n, outline_width)
	return n
