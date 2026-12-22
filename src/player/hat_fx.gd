class_name HatFx
extends Node3D
## P31-06: hats that do something. The disco ball turns and throws coloured beams round the room, the siren goes round,
## the pumpkin and the cake flicker, the saucer spins over a green beam, the propeller turns and the cat's tail swings.
## Rides on the head bone. Decoration only: every machine runs its own and nothing is sent. The wearer sees the light on
## the walls but not the beams. Settings > Video > "Hat lights" turns the lights off on this machine.

const TURN: Dictionary = {"COS_Hat_Disco": 0.9, "COS_Hat_Propeller": 5.0, "COS_Hat_Siren": 5.5, "COS_Hat_Saucer": 1.6}  # radians a second
const DISCO: Array[Color] = [Color(1.0, 0.25, 0.30), Color(0.25, 0.85, 1.0), Color(1.0, 0.80, 0.15), Color(0.75, 0.30, 1.0), Color(0.30, 1.0, 0.40), Color(1.0, 0.40, 0.80)]
const HEAD: Vector3 = Vector3(0, 1.13, 0)  # the head bone's own height: positions below are measured from the floor

static var _glow_mat: StandardMaterial3D
static var _beam_mats: Dictionary = {}  # Color -> ShaderMaterial
static var _beam_mesh: CylinderMesh

var hat: String = ""
var _sk: Skeleton3D
var _spin: int = -1
var _tail: int = -1
var _rest: Array[Quaternion] = [Quaternion(), Quaternion()]
var _lights: Node3D  # turns with the hat
var _shafts: Array[MeshInstance3D] = []
var _flicker: Array[OmniLight3D] = []
var _t: float = 0.0


## Called whenever somebody's clothes change.
static func wear(visual: Node3D, hat_mesh: String) -> void:
	var sk := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	var seat := sk.get_node_or_null("HatSeat")
	if seat and seat.get_child_count() > 0 and (seat.get_child(0) as HatFx).hat == hat_mesh:
		return
	if seat:
		sk.remove_child(seat)
		seat.queue_free()
	if not (TURN.has(hat_mesh) or hat_mesh in ["COS_Hat_Cat", "COS_Hat_Pumpkin", "COS_Hat_Cake"]):
		return
	var at := BoneAttachment3D.new()
	at.name = "HatSeat"
	at.bone_name = "head"
	sk.add_child(at)
	var fx := HatFx.new()
	fx.hat = hat_mesh
	fx._sk = sk
	at.add_child(fx)
	fx._build((visual.find_child("CHAR_Base", true, false) as MeshInstance3D).layers)


static func glow() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.albedo_texture = Toon.ATLAS
		_glow_mat.emission_enabled = true
		_glow_mat.emission_texture = Toon.ATLAS
		_glow_mat.emission_energy_multiplier = 1.4
		_glow_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_glow_mat.emission = Color.WHITE
	return _glow_mat


func _build(layers: int) -> void:
	_spin = _sk.find_bone("spin")
	_tail = _sk.find_bone("tail")
	for i: int in 2:
		var b: int = [_spin, _tail][i]
		if b >= 0:
			_rest[i] = _sk.get_bone_rest(b).basis.get_rotation_quaternion()
			_sk.set_bone_pose_rotation(b, _rest[i])
	_t = randf() * 10.0
	_lights = Node3D.new()
	add_child(_lights)
	match hat:
		"COS_Hat_Disco":
			_lights.position = Vector3(0, 1.845, 0) - HEAD
			for i: int in DISCO.size():
				_beam(TAU * i / DISCO.size(), [-0.42, 0.10, -0.75][i % 3], 13.0, DISCO[i], 3.2, 6.0, layers)
		"COS_Hat_Siren":
			_lights.position = Vector3(0, 1.70, 0) - HEAD
			_beam(0.0, -0.12, 24.0, Color(1.0, 0.12, 0.10), 2.6, 5.0, layers)
			_beam(PI, -0.12, 24.0, Color(0.15, 0.35, 1.0), 3.4, 5.0, layers)
		"COS_Hat_Saucer":
			_lights.position = Vector3(0, 1.73, 0) - HEAD
			_beam(0.0, -PI / 2, 34.0, Color(0.45, 1.0, 0.55), 1.6, 2.4, layers, 1.75)
		"COS_Hat_Pumpkin":
			_candle(Vector3(0, 1.33, 0.42))
		"COS_Hat_Cake":
			_candle(Vector3(0, 2.05, 0.10))
	_show_lights()
	if not Settings.changed.is_connected(_on_setting):
		Settings.changed.connect(_on_setting)


func _on_setting(key: String) -> void:
	if key in ["hat_lights", "quality"]:
		_show_lights()


func _show_lights() -> void:
	_lights.visible = Settings.on("hat_lights")
	var n := 0
	for c: Node in _lights.get_children():
		if c is SpotLight3D:
			n += 1
			(c as SpotLight3D).visible = Settings.pick("quality") > 0 or n <= 2  # a slow machine gets two real lights a hat


## One coloured lamp: a real spotlight and the shaft you can see in the air.
func _beam(yaw: float, pitch: float, half_angle: float, color: Color, energy: float, reach: float, layers: int, shaft: float = 1.5) -> void:
	var l := SpotLight3D.new()
	l.rotation = Vector3(pitch, yaw, 0)
	l.light_color = color
	l.light_energy = energy
	l.spot_range = reach
	l.spot_angle = half_angle
	l.spot_angle_attenuation = 0.6
	l.spot_attenuation = 0.7
	l.light_specular = 0.2
	l.shadow_enabled = false
	_lights.add_child(l)
	if _beam_mesh == null:
		_beam_mesh = CylinderMesh.new()
		_beam_mesh.top_radius = 0.0
		_beam_mesh.bottom_radius = 1.0
		_beam_mesh.height = 1.0
		_beam_mesh.cap_top = false
		_beam_mesh.cap_bottom = false
		_beam_mesh.radial_segments = 20
		_beam_mesh.rings = 1
	var m := MeshInstance3D.new()
	m.name = "Beam"
	m.mesh = _beam_mesh
	m.material_override = _beam_mat(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = layers
	var wide := shaft * tan(deg_to_rad(half_angle * 0.55))
	var turn := Basis.from_euler(Vector3(pitch, yaw, 0))
	m.transform = Transform3D(turn * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(wide, shaft, wide)), turn * Vector3(0, 0, -shaft / 2))
	_lights.add_child(m)
	_shafts.append(m)


static func _beam_mat(color: Color) -> ShaderMaterial:
	if not _beam_mats.has(color):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/beam.gdshader")
		m.set_shader_parameter("tint", color)
		_beam_mats[color] = m
	return _beam_mats[color]


func _candle(at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.position = at - HEAD
	l.light_color = Color(1.0, 0.62, 0.22)
	l.light_energy = 0.7
	l.omni_range = 2.2
	l.shadow_enabled = false
	_lights.add_child(l)
	_flicker.append(l)


func _process(delta: float) -> void:
	_t += delta
	# Light in the air only adds to what is behind it: on a cut-out portrait, with nothing behind it, it would be a smear.
	var air := not get_viewport().transparent_bg
	for m: MeshInstance3D in _shafts:
		m.visible = air
	if TURN.has(hat):
		var a := fmod(_t * float(TURN[hat]), TAU)
		_lights.rotation.y = a
		if _spin >= 0:
			_sk.set_bone_pose_rotation(_spin, _rest[0] * Quaternion(Vector3.UP, a))
	elif hat == "COS_Hat_Cat" and _tail >= 0:
		_sk.set_bone_pose_rotation(_tail, _rest[1] * Quaternion(Vector3.BACK, 0.38 * sin(_t * 1.7) + 0.10 * sin(_t * 4.3)))
	for l: OmniLight3D in _flicker:
		l.light_energy = 0.65 + 0.12 * sin(_t * 9.0) + 0.08 * sin(_t * 23.0)
