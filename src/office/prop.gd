class_name Prop
extends RigidBody3D
## P1-08: a throwable office prop. The host simulates physics and sends where things are; everyone else shows that
## through NetSmooth. P16-09: something held is never sent at all, it simply follows the holder's hand on every screen, and
## your own grabs, throws and put-downs show at once (a "guess") until the host's answer takes over.
## Interaction contract (shared by all interactables): get_prompt(player) and host_interact(player).

@export var holder_id: int = 0:
	set(v):
		if v != holder_id:
			_turn += 1
		holder_id = v
## Host -> everyone: NetSmooth.pack plus [holder, turn]. Only changes when the thing moves or changes hands.
@export var net_state: PackedInt32Array = PackedInt32Array():
	set(v):
		net_state = v
		if is_inside_tree() and not multiplayer.is_server():
			_take(v)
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

enum Guess { NONE, GRABBED, FLYING, PUT }
const GUESS_MS: int = 1200  # the host never answered: believe the last thing it said
const EASE: float = 22.0  # how fast a change of hands is smoothed over (per second)
var _turn: int = 0  # host: counts every change of hands
var _sent_turn: int = -1
var _sent_at: Transform3D = Transform3D.IDENTITY
var _seen: NetSmooth = NetSmooth.new(true)
var _shown_at: Transform3D = Transform3D.IDENTITY  # where we drew it last (physics may have put the node back since)
var _source: int = 0  # what we follow now: 0 the host's word, a player's hand, or -1 our own guess
var _off: Vector3 = Vector3.ZERO  # still to be smoothed over, after the source changed
var _off_rot: Quaternion = Quaternion.IDENTITY
var _off_rate: float = EASE
var _guess: Guess = Guess.NONE
var _guess_turn: int = 0  # the turn at which the host will have caught up
var _guess_until_ms: int = 0
var _guess_at: Transform3D = Transform3D.IDENTITY
var _guess_v: Vector3 = Vector3.ZERO
var _fly_s: float = 0.0  # how far into its flight our guess is
var _fly_rate: float = 1.0
var _let_go_ms: float = 0.0  # the host's clock when the real throw began (0 = not heard yet)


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
	for prop_path: String in [".:holder_id", ".:net_state"]:
		cfg.add_property(NodePath(prop_path))
		cfg.property_set_replication_mode(NodePath(prop_path), SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	sync.replication_interval = NetSmooth.SEND_S
	sync.replication_config = cfg
	p.add_child(sync)


func _ready() -> void:
	add_to_group("props")
	continuous_cd = true
	process_priority = 20  # after players and chairs have moved
	# Only the host simulates. Clients just display the synced transform.
	if not multiplayer.is_server():
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		_take(net_state)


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
	collision_layer = 0 if holder_id != 0 or _guess == Guess.GRABBED else 1
	if multiplayer.is_server() and holder_id == 0:
		_rescue_if_lost()
	if not multiplayer.is_server() or holder_id == 0:
		return
	var holder := Player.find(get_tree(), holder_id)
	if holder == null:  # holder left the game
		host_release(Vector3.DOWN, 0.5)
		return
	global_transform = holder.hold_point.global_transform


# --- P16-09: what everyone sees ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.is_server():
		var holder := Player.find(get_tree(), holder_id) if holder_id != 0 else null
		if holder:
			global_transform = holder.hold_point.global_transform
		_publish()
	else:
		_show(delta)


func _publish() -> void:
	if _turn != _sent_turn or _has_moved():
		net_state = _state()


func _has_moved() -> bool:
	var at := global_transform
	return holder_id == 0 and (at.origin.distance_to(_sent_at.origin) > 0.0005 \
			or at.basis.get_rotation_quaternion().angle_to(_sent_at.basis.get_rotation_quaternion()) > 0.004)


func _state() -> PackedInt32Array:
	_sent_at = global_transform
	_sent_turn = _turn
	return NetSmooth.pack(_sent_at.origin, _sent_at.basis.get_euler(), [holder_id, _turn])


func _take(v: PackedInt32Array) -> void:
	if v.size() == 9:
		_seen.push(v, v[8], v[7])


func _show(delta: float) -> void:
	var s := _seen.sample()
	if s.is_empty():
		return
	if _guess == Guess.GRABBED and int(_seen.newest()[NetSmooth.TAG]) >= _guess_turn:
		_guess = Guess.NONE  # holder_id says who really got it
	elif _guess == Guess.FLYING and int(s[NetSmooth.TAG]) == _guess_turn:
		# The real throw has begun. Ours is ahead on the same path, so it slows down until the real one has caught up.
		if _let_go_ms == 0.0:
			_let_go_ms = s[NetSmooth.MS]
		_fly_rate = move_toward(_fly_rate, 0.5, 4.0 * delta)
		if _seen.play_ms() - _let_go_ms >= _fly_s * 1000.0:
			_guess = Guess.NONE
	elif _guess != Guess.NONE and (int(s[NetSmooth.TAG]) >= _guess_turn or Time.get_ticks_msec() > _guess_until_ms):
		_guess = Guess.NONE
	var target := Transform3D(Basis(s[NetSmooth.ROT] as Quaternion), s[NetSmooth.POS])
	var source := 0
	if _guess == Guess.FLYING or _guess == Guess.PUT:
		_fly(delta * _fly_rate)
		target = _guess_at
		source = -1
	else:
		var me := multiplayer.get_unique_id()
		var hand := me if _guess == Guess.GRABBED or int(_seen.newest()[NetSmooth.EXTRA]) == me else int(s[NetSmooth.EXTRA])
		var p := Player.find(get_tree(), hand) if hand != 0 else null
		if p:
			target = p.hold_point.global_transform.orthonormalized()
			source = hand
	if source != _source:
		_off = _shown_at.origin - target.origin
		_off_rot = _shown_at.basis.get_rotation_quaternion() * target.basis.get_rotation_quaternion().inverse()
		_off_rate = EASE if _source != -1 else EASE / 2.0
		if source == -1 or _off.length() > 4.0:
			_no_ease()
		_source = source
	_ease_off(delta)
	_shown_at = Transform3D(Basis(_off_rot * target.basis.get_rotation_quaternion()), target.origin + _off)
	global_transform = _shown_at


func _no_ease() -> void:
	_off = Vector3.ZERO
	_off_rot = Quaternion.IDENTITY


func _ease_off(delta: float) -> void:
	var left := exp(-_off_rate * delta)
	_off *= left
	_off_rot = Quaternion.IDENTITY.slerp(_off_rot, left)
	if _off.length() < 0.001 and _off_rot.get_angle() < 0.01:
		_no_ease()


func _clear_way(a: Vector3, b: Vector3) -> Dictionary:
	if a.is_equal_approx(b):
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## Whose hand it is in as far as our own screen goes (the host never guesses).
func in_hand_of(peer: int) -> bool:
	if _guess != Guess.NONE and peer == multiplayer.get_unique_id():
		return _guess == Guess.GRABBED
	return holder_id == peer


func _start_guess(g: Guess) -> void:
	var known := int(_seen.newest()[NetSmooth.TAG])
	_guess_turn = (maxi(known, _guess_turn) if _guess != Guess.NONE else known) + 1
	_guess = g
	_guess_until_ms = Time.get_ticks_msec() + GUESS_MS


func _can_guess() -> bool:
	return not multiplayer.is_server() and not _seen.is_empty()


func guess_grab() -> void:
	if _can_guess() and holder_id == 0 and _guess == Guess.NONE:
		_start_guess(Guess.GRABBED)


func guess_release(direction: Vector3, strength: float) -> void:
	if _can_guess():
		_start_guess(Guess.FLYING)
		_guess_at = _shown_at
		_guess_v = direction.normalized() * strength
		_fly_s = 0.0
		_fly_rate = 1.0
		_let_go_ms = 0.0


func guess_place(point: Vector3, normal: Vector3, yaw: float) -> void:
	if _can_guess():
		_start_guess(Guess.PUT)
		_guess_at = Transform3D(Basis(Vector3.UP, yaw), point + normal.normalized() * rest_height)


## What the host's physics is doing with it, until we hear about it. It stops at the first thing it hits and waits there.
func _fly(delta: float) -> void:
	if _guess != Guess.FLYING or _guess_v == Vector3.ZERO:
		return
	_fly_s += delta
	_guess_v = _guess_steer(_guess_v, delta)
	var to := _guess_at.origin + _guess_v * delta
	var hit := _clear_way(_guess_at.origin, to)
	if not hit.is_empty():
		to = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * rest_height
		_guess_v = Vector3.ZERO
	_guess_at.origin = to


func _guess_steer(v: Vector3, delta: float) -> Vector3:
	return (v + Vector3.DOWN * 9.8 * delta) * maxf(0.0, 1.0 - (linear_damp + 0.1) * delta)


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
