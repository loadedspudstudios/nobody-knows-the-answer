class_name Prop
extends RigidBody3D
## P1-08: a throwable office prop. The host simulates physics; clients see synced transforms.
## Interaction contract (shared by all interactables): get_prompt(player) and host_interact(player).

@export var holder_id: int = 0
var display_name: String = "Thing"
## Half-extents of the walkable office (set by the office). Anything outside, or below the floor, is put back.
static var bounds: Vector2 = Vector2(9.7, 6.7)
static var extra_areas: Array[AABB] = []  # P9-01: side rooms count as "inside" too
## How far the prop's center sits above a surface it rests on (used by place()).
var rest_height: float = 0.06
## P5-07: a thunk when a thrown thing hits something (tracked from motion, so it works on every peer).
var _last_pos: Vector3 = Vector3.ZERO
var _last_speed: float = 0.0
var _thunk_ready_ms: int = 0


static func make(prop_name: String, label: String, shape: Shape3D, visual: Node3D, mass_kg: float) -> Prop:
	var p := Prop.new()
	fill(p, prop_name, label, shape, visual, mass_kg)
	return p


## Collision, visual and the transform synchronizer for a Prop or one of its subclasses.
static func fill(p: Prop, prop_name: String, label: String, shape: Shape3D, visual: Node3D, mass_kg: float) -> void:
	p.name = prop_name
	p.display_name = label
	p.mass = mass_kg
	var col := CollisionShape3D.new()
	col.shape = shape
	p.add_child(col)
	p.add_child(visual)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop_path: String in [".:position", ".:rotation", ".:holder_id"]:
		cfg.add_property(NodePath(prop_path))
		cfg.property_set_replication_mode(NodePath(prop_path), SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	sync.replication_config = cfg
	p.add_child(sync)


func _ready() -> void:
	add_to_group("props")
	continuous_cd = true
	# Only the host simulates. Clients just display the synced transform.
	if not multiplayer.is_server():
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC


func _director() -> Director:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("Director") as Director if scene else null


func get_prompt(player: Player) -> String:
	if holder_id != 0 or player.is_holding():
		return ""
	var d := _director()
	if d and d.is_ghost(player.peer_id):
		return "[E] Possess %s" % display_name
	return "[E] Pick up %s" % display_name


func host_interact(player: Player) -> void:
	if holder_id != 0 or _held_by(player.peer_id) != null:
		return
	var d := _director()
	if d and d.is_ghost(player.peer_id):
		var dist := d.distractions()
		if dist:
			dist.host_ghost_action(player.peer_id, "possess", get_path())
		return
	holder_id = player.peer_id
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true


func host_release(throw_dir: Vector3, strength: float) -> void:
	holder_id = 0
	freeze = false
	linear_velocity = throw_dir.normalized() * strength
	angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)) * clampf(strength / 8.0, 0.0, 1.0)


## Host: put the prop down gently on a surface the player is aiming at.
func host_place(point: Vector3, normal: Vector3, yaw: float) -> void:
	holder_id = 0
	freeze = false
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point + normal.normalized() * rest_height)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _rescue_if_lost() -> void:
	## Safety net: if physics ever loses an item (through the floor, behind a wall), bring it back.
	var p := global_position
	if p.y > -0.3 and absf(p.x) <= bounds.x + 0.25 and absf(p.z) <= bounds.y + 0.25:
		return
	for a: AABB in extra_areas:
		if p.y > -0.3 and a.has_point(p):
			return
	global_position = Vector3(clampf(p.x, -bounds.x, bounds.x), 0.4, clampf(p.z, -bounds.y, bounds.y))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	_listen_for_impact(delta)
	# Held props don't collide (so the holder doesn't bump into them), on every peer.
	collision_layer = 0 if holder_id != 0 else 1
	if multiplayer.is_server() and holder_id == 0:
		_rescue_if_lost()
	if not multiplayer.is_server() or holder_id == 0:
		return
	var holder := Player.find(get_tree(), holder_id)
	if holder == null:  # holder left the game
		host_release(Vector3.DOWN, 0.5)
		return
	global_transform = holder.hold_point.global_transform


func _listen_for_impact(delta: float) -> void:
	var speed := (global_position - _last_pos).length() / maxf(delta, 0.001)
	_last_pos = global_position
	if holder_id == 0 and _last_speed > 3.0 and speed < _last_speed * 0.4 and Time.get_ticks_msec() >= _thunk_ready_ms \
			and not (self is Sheet) and DisplayServer.get_name() != "headless":
		_thunk_ready_ms = Time.get_ticks_msec() + 250
		Sfx.play_at(self, "thunk", linear_to_db(clampf(_last_speed / 8.0, 0.2, 1.0)))
	_last_speed = speed if speed < 50.0 else 0.0  # ignore teleports (rescues, spawns)


func _held_by(peer_id: int) -> Prop:
	for n: Node in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p.holder_id == peer_id:
			return p
	return null
