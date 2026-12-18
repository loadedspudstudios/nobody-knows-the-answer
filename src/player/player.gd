class_name Player
extends CharacterBody3D
## P1-05/06/07/08/09/10: first-person office worker (Josh switched Q3 to first person on 2026-12-17).
## Your own body is hidden from your own camera (render layer 20) but still casts a shadow;
## everyone else sees your full character, with head pitch replicated.
## Movement is owned by the player's own peer (smooth on every connection);
## every interaction is a request to the host, which validates and applies it.

signal prompt_changed(text: String)

const WALK_SPEED: float = 3.2
const RUN_SPEED: float = 5.6
const ACCEL: float = 14.0
const GRAVITY: float = 18.0
const INTERACT_RANGE: float = 2.6
const THROW_STRENGTH: float = 9.0
const DROP_STRENGTH: float = 1.0
const MOUSE_SENS: float = 0.0025
const EYE_HEIGHT: float = 1.45
const SIT_EYE_HEIGHT: float = 1.05
const SELF_LAYER: int = 1 << 19  # render layer 20: own body, hidden from own camera
const CHARACTER_SCENE: String = "res://assets/models/characters/CHAR_Base.glb"
const HATS: Array[String] = ["COS_Hat_Fedora", "COS_Hat_Cap", ""]
const OUTFITS: Array[String] = ["COS_Outfit_ShirtTie", "COS_Outfit_Hawaiian", "COS_Outfit_Trench"]
const ACCESSORIES: Array[String] = ["COS_Acc_Glasses", "COS_Acc_Lanyard", "COS_Acc_Headset"]

## Replicated from the owning peer (see scenes/player/player.tscn).
@export var anim_speed: float = 0.0
@export var sitting: bool = false
@export var look_pitch: float = 0.0

var peer_id: int = 1
var hold_point: Marker3D
var seat: Seat = null
var input_enabled: bool = true
## Dev/test hook: when non-zero, replaces keyboard movement (used by the headless autotest).
var forced_input: Vector2 = Vector2.ZERO

var _visual: Node3D
var _skeleton: Skeleton3D
var _bones: Dictionary = {}
var _rest: Dictionary = {}
var _walk_phase: float = 0.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _head: Node3D
var _camera: Camera3D
var _name_tag: Label3D
var _prompt: String = ""
var _focus: Node = null


static func find(tree: SceneTree, id: int) -> Player:
	for n: Node in tree.get_nodes_in_group("players"):
		if (n as Player).peer_id == id:
			return n as Player
	return null


func _enter_tree() -> void:
	peer_id = str(name).to_int()
	set_multiplayer_authority(peer_id)


func _ready() -> void:
	add_to_group("players")
	_build_visual()
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, EYE_HEIGHT, 0)
	add_child(_head)
	hold_point = Marker3D.new()
	hold_point.name = "HoldPoint"
	hold_point.position = Vector3(0.28, -0.3, -0.6)  # lower right of the view
	_head.add_child(hold_point)
	_name_tag = Label3D.new()
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.position = Vector3(0, 2.0, 0)
	_name_tag.font_size = 40
	_name_tag.pixel_size = 0.004
	_name_tag.outline_size = 10
	add_child(_name_tag)
	refresh_profile()
	Net.roster_changed.connect(refresh_profile)
	if is_local():
		_build_camera()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_local() -> bool:
	return is_multiplayer_authority()


func is_holding() -> bool:
	for n: Node in get_tree().get_nodes_in_group("props"):
		if (n as Prop).holder_id == peer_id:
			return true
	return false


func refresh_profile() -> void:
	if not Net.players.has(peer_id):
		return
	var info: Dictionary = Net.players[peer_id]
	_name_tag.text = info["name"]
	_name_tag.modulate = Palette.player_color(info["color"])
	_name_tag.visible = not is_local()
	apply_cosmetics(info["cosmetics"])


func apply_cosmetics(c: Dictionary) -> void:
	if _visual == null:
		return
	var show: Array[String] = [HATS[c["hat"]], OUTFITS[c["outfit"]], ACCESSORIES[c["accessory"]]]
	for list: Array[String] in [HATS, OUTFITS, ACCESSORIES]:
		for mesh_name: String in list:
			if mesh_name.is_empty():
				continue
			var m := _visual.find_child(mesh_name, true, false) as MeshInstance3D
			if m:
				m.visible = mesh_name in show
	var body := _visual.find_child("CHAR_Base", true, false) as MeshInstance3D
	if body:
		# Surface order from Blender: 0 palette, 1 skin slot, 2 hair slot.
		for i: int in body.mesh.get_surface_count():
			var mname := body.mesh.surface_get_material(i).resource_name if body.mesh.surface_get_material(i) else ""
			if mname.begins_with("MAT_NKTA_Skin") or mname.begins_with("MAT_NKTA_Hair"):
				var tint := StandardMaterial3D.new()
				tint.albedo_color = Palette.SKIN[c["skin"]] if mname.begins_with("MAT_NKTA_Skin") else Palette.HAIR[c["hair"]]
				tint.roughness = 0.85
				body.set_surface_override_material(i, tint)


# --- input (local player only) ---------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * MOUSE_SENS
		_pitch = clampf(_pitch - mm.relative.y * MOUSE_SENS, -1.45, 1.45)
	if not input_enabled:
		return
	if event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("throw") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		request_release.rpc_id(1, aim_direction(), true)
	elif event.is_action_pressed("drop"):
		request_release.rpc_id(1, aim_direction(), false)
	elif event.is_action_pressed("ping"):
		var hit := _raycast(30.0)
		if not hit.is_empty():
			request_ping.rpc_id(1, hit["position"])


func aim_direction() -> Vector3:
	if _camera:
		return -_camera.global_transform.basis.z
	return -global_transform.basis.z


func _try_interact() -> void:
	if seat != null:
		request_interact.rpc_id(1, seat.get_path())
	elif _focus != null:
		request_interact.rpc_id(1, _focus.get_path())


func _raycast(length: float) -> Dictionary:
	if _camera == null:
		return {}
	var from := _camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + aim_direction() * length)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _update_focus() -> void:
	var found: Node = null
	var text := ""
	var hit := _raycast(6.0)
	if not hit.is_empty():
		var n: Node = hit["collider"]
		while n != null and not n.has_method("host_interact"):
			n = n.get_parent()
		if n != null and (n as Node3D).global_position.distance_to(global_position) <= INTERACT_RANGE + 0.6:
			found = n
			text = n.call("get_prompt", self)
	if seat != null:
		text = "[E] Stand up"
	_focus = found
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


# --- host-validated requests -------------------------------------------------

func _sender_ok() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() in [peer_id, 0]


@rpc("any_peer", "call_local", "reliable")
func request_interact(target_path: NodePath) -> void:
	if not _sender_ok():
		return
	var target := get_node_or_null(target_path)
	if target == null or not target.has_method("host_interact"):
		return
	if (target as Node3D).global_position.distance_to(global_position) > INTERACT_RANGE + 1.0:
		return  # too far, ignore (client lag tolerance included)
	target.call("host_interact", self)


@rpc("any_peer", "call_local", "reliable")
func request_release(direction: Vector3, throw: bool) -> void:
	if not _sender_ok():
		return
	for n: Node in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p.holder_id == peer_id:
			p.host_release(direction + Vector3.UP * (0.15 if throw else 0.0), THROW_STRENGTH if throw else DROP_STRENGTH)
			return


@rpc("any_peer", "call_local", "reliable")
func request_ping(point: Vector3) -> void:
	if not _sender_ok():
		return
	var office := get_tree().current_scene
	if office and office.has_method("show_ping"):
		office.show_ping.rpc(point, Net.color_index(peer_id), Net.display_name(peer_id))


## Host tells the owning client which seat it now occupies (empty path = stand up).
@rpc("any_peer", "call_local", "reliable")
func client_set_seat(seat_path: NodePath) -> void:
	if multiplayer.get_remote_sender_id() not in [1, 0]:
		return
	if seat_path.is_empty():
		seat = null
		sitting = false
		global_position += global_transform.basis.z * -0.7
	else:
		seat = get_node_or_null(seat_path) as Seat
		sitting = seat != null


# --- movement and animation --------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_local():
		_local_move(delta)
		_update_focus()
	_animate(delta)


func _local_move(delta: float) -> void:
	look_pitch = _pitch
	if seat != null:
		velocity = Vector3.ZERO
		global_position = seat.seat_point.global_position
		rotation.y = _yaw
		anim_speed = 0.0
		return
	rotation.y = _yaw
	var input := Vector2.ZERO
	if input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if forced_input != Vector2.ZERO:
		input = forced_input
	var dir := (Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y)).normalized()
	var speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	var target := dir * speed
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	anim_speed = Vector2(velocity.x, velocity.z).length()


func _animate(delta: float) -> void:
	## Procedural placeholder animation until P6-05: walk swing, sit, carry pose.
	if _skeleton == null:
		return
	var moving := clampf(anim_speed / RUN_SPEED, 0.0, 1.0)
	_walk_phase += delta * (4.0 + anim_speed * 2.2)
	var swing := sin(_walk_phase) * 0.75 * moving
	var holding := is_holding()
	_pose("thigh.L", -swing if not sitting else -1.5)
	_pose("thigh.R", swing if not sitting else -1.5)
	_pose("shin.L", maxf(0.0, swing) * 0.8 if not sitting else 1.5)
	_pose("shin.R", maxf(0.0, -swing) * 0.8 if not sitting else 1.5)
	_pose("upper_arm.L", (-1.1 if holding else swing * 0.8))
	_pose("upper_arm.R", (-1.1 if holding else -swing * 0.8))
	_pose("forearm.L", -0.3 if holding else 0.0)
	_pose("forearm.R", -0.3 if holding else 0.0)
	_visual.position.y = (absf(sin(_walk_phase)) * 0.04 * moving) - (0.45 if sitting else 0.0)
	# Head follows the (replicated) look direction.
	_head.rotation.x = look_pitch
	_head.position.y = lerpf(_head.position.y, SIT_EYE_HEIGHT if sitting else EYE_HEIGHT, 0.2)
	if _bones.has("head"):
		var hi: int = _bones["head"]
		_skeleton.set_bone_pose_rotation(hi, _rest["head"] * Quaternion(Vector3.RIGHT, clampf(-look_pitch, -0.6, 0.6)))


func _pose(bone: String, angle: float) -> void:
	if not _bones.has(bone):
		return
	var idx: int = _bones[bone]
	var current := _skeleton.get_bone_pose_rotation(idx)
	var target: Quaternion = _rest[bone] * Quaternion(Vector3.RIGHT, angle)
	_skeleton.set_bone_pose_rotation(idx, current.slerp(target, 0.25))


# --- construction ------------------------------------------------------------

func _build_visual() -> void:
	var scene := load(CHARACTER_SCENE) as PackedScene
	_visual = scene.instantiate() as Node3D
	_visual.name = "Visual"
	_visual.rotation.y = PI  # model faces +Z, gameplay forward is -Z
	add_child(_visual)
	_skeleton = _visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton:
		for i: int in _skeleton.get_bone_count():
			var bname := _skeleton.get_bone_name(i)
			_bones[bname] = i
			_rest[bname] = _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 75
	_camera.near = 0.05
	_camera.position = Vector3(0, 0, -0.12)  # just in front of the face
	_camera.cull_mask &= ~SELF_LAYER
	_camera.current = true
	_head.add_child(_camera)
	_yaw = rotation.y
	_hide_self(_visual)


func _hide_self(n: Node) -> void:
	## Own body: invisible to own camera, still casts shadows and shows in mirrors later.
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = SELF_LAYER
	for c: Node in n.get_children():
		_hide_self(c)
