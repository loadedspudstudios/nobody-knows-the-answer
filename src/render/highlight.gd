class_name Highlight
extends Node
## P29-06: the small but noticeable item highlight. One lives on the local player.
##  - The thing you would use with [E] gets a thin pale-blue line with a faint glow.
##  - Printed evidence lying around nearby gets a fainter line, so a dropped sheet is never lost on the carpet. So does
##    a thing on a desk with something for you to do (P33-23).
## Purely local and visual: it only follows prompts and positions this client already has.

const SHADER: Shader = preload("res://assets/shaders/highlight.gdshader")
const LINE: Color = Color(0.74, 0.95, 1.0)
const GLINT_RANGE: float = 4.5  # metres
const GLINT_EVERY: float = 0.25  # seconds between looks around for sheets
const MAX_SIZE: float = 2.8  # metres: outlining a whole wall or the board would be noise, not a hint

enum Kind { FOCUS, GLINT }

static var _mats: Dictionary = {}  # "kind:base id" -> Material

var _focus: Node = null
var _glints: Array[Node] = []
var _lit: Dictionary = {}  # MeshInstance3D -> [original overlay, Kind]
var _wait: float = 0.0


## The local player's current target; null clears it.
func set_focus(n: Node) -> void:
	if n == _focus and (n == null or is_instance_valid(n)):
		return
	if _focus != null and is_instance_valid(_focus):
		_clear(_focus)
	_focus = n
	if n != null:
		_light(n, Kind.FOCUS)


func focused() -> Node:
	return _focus if _focus != null and is_instance_valid(_focus) else null


func glinting() -> Array[Node]:
	return _glints


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = GLINT_EVERY
	for m: Variant in _lit.keys():
		if not is_instance_valid(m):
			_lit.erase(m)
	var me := get_parent() as Player
	if me == null:
		return
	var near: Array[Node] = []
	if Session.state == Session.State.INVESTIGATION and not me.ghost:
		for n: Node in get_tree().get_nodes_in_group("sheets"):
			var s := n as Sheet
			if s and s.holder_id == 0 and s.visible and s.global_position.distance_to(me.global_position) < GLINT_RANGE:
				near.append(s)
		for n: Node in get_tree().get_nodes_in_group("gadgets"):  # P33-23: something on a desk that waits for you
			if (n as Node3D).global_position.distance_to(me.global_position) < GLINT_RANGE and (n as Gadget).waiting():
				near.append(n)
	for n: Variant in _glints:
		if is_instance_valid(n) and not (n in near) and n != _focus:
			_clear(n as Node)
	for n: Node in near:
		if n != _focus and not (n in _glints):
			_light(n, Kind.GLINT)
	_glints = near


func _light(n: Node, kind: Kind) -> void:
	for mi: MeshInstance3D in meshes(n):
		if not _lit.has(mi):
			_lit[mi] = [mi.material_overlay, kind]
			var welded := Toon.outline_mesh(mi.mesh)
			if welded != mi.mesh:
				mi.mesh = welded
		mi.material_overlay = overlay((_lit[mi] as Array)[0] as Material, kind)


func _clear(n: Node) -> void:
	var still: bool = n in _glints and is_instance_valid(n) and (not (n is Sheet) or (n as Sheet).holder_id == 0)
	for mi: MeshInstance3D in meshes(n):
		if not _lit.has(mi):
			continue
		if still:
			mi.material_overlay = overlay((_lit[mi] as Array)[0] as Material, Kind.GLINT)
			continue
		mi.material_overlay = (_lit[mi] as Array)[0] as Material
		_lit.erase(mi)


## The meshes of an interactable that take the line: solid models only (no labels, glass or screen quads).
static func meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n.has_method("highlight_nodes"):  # a fixture can point at its own model
		for h: Node in n.call("highlight_nodes"):
			_collect(h, out)
	else:
		_collect(n, out)
	return out


static func _collect(n: Node, out: Array[MeshInstance3D]) -> void:
	var mi := n as MeshInstance3D
	if mi and mi.mesh and mi.visible and not (mi.mesh is QuadMesh) and mi.mesh.get_aabb().size.length() < MAX_SIZE:
		var m := (mi.material_override if mi.material_override else mi.get_active_material(0)) as BaseMaterial3D
		if m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			out.append(mi)
	for c: Node in n.get_children():
		_collect(c, out)


## The mesh's own dark outline (if it has one) with the bright line, and the soft glow, behind it.
static func overlay(base: Material, kind: Kind) -> Material:
	var key := "%d:%d" % [kind, base.get_instance_id() if base else 0]
	if not _mats.has(key):
		var line := _pass(4.2 if kind == Kind.FOCUS else 2.6, 1.0 if kind == Kind.FOCUS else 0.75, 0.1 if kind == Kind.FOCUS else 0.3)
		if kind == Kind.FOCUS:
			line.next_pass = _pass(8.5, 0.28, 0.1)
		if base:
			var own := base.duplicate() as Material
			own.next_pass = line
			_mats[key] = own
		else:
			_mats[key] = line
	return _mats[key]


static func _pass(pixels: float, alpha: float, pulse: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("pixels", pixels)
	m.set_shader_parameter("color", Color(LINE, alpha))
	m.set_shader_parameter("pulse", pulse)
	return m
