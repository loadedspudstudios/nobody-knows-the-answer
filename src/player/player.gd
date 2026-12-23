class_name Player
extends CharacterBody3D
## P1-05/06/07/08/09/10: first-person office worker (Josh switched Q3 to first person on 2026-12-17).
## Your own body is hidden from your own camera (render layer 20) but still casts a shadow;
## everyone else sees your full character, with head pitch replicated.
## Movement is owned by the player's own peer (smooth on every connection); everyone else sees it through NetSmooth;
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

## Replicated from the owning peer (see scenes/player/player.tscn).
@export var anim_speed: float = 0.0
@export var sitting: bool = false
## P16-09: where we are, which way we face and how far we look up or down, with our clock (NetSmooth.pack).
@export var net_state: PackedInt32Array = PackedInt32Array():
	set(v):
		net_state = v
		if v.size() == 8 and is_inside_tree() and not is_multiplayer_authority():
			_seen.push(v, 0, v[7] / 10000.0)
var look_pitch: float = 0.0
var _seen: NetSmooth = NetSmooth.new()

var peer_id: int = 1
var hold_point: Marker3D
var seat: Seat = null
var input_enabled: bool = true
## P5-05: coffee makes you 10% faster for a while (set on every peer by Distractions).
var speed_mult: float = 1.0
var ghost: bool = false
var look_locked: bool = false  # P17-05: the mouse is steering the quick-call wheel
var aim_sway: float = 0.0  # P18-06: unsteady hands while holding a dart (radians; set by BreakProp)
var _icon: Sprite3D
var _bubble: Label3D
## P13-04: riding the Archive's rolling ladder (the feet follow this node) and being squeezed by its cabinets.
var perch: Node3D = null
var grid_spot: Vector3 = Vector3.INF  # P16-09: our place on the starting grid, set by RaceGame until we stand up
var _stuck_until_ms: int = 0
var _stuck_exit: Vector3 = Vector3.ZERO
const SLIP_MS: int = 900
const SLIP_SPEED: float = 5.2
var _slip_until_ms: int = 0
var _slip_dir: Vector3 = Vector3.ZERO
var _torch: SpotLight3D = null
## Dev/test hook: when non-zero, replaces keyboard movement (used by the headless autotest).
var forced_input: Vector2 = Vector2.ZERO

var _visual: Node3D
var _skeleton: Skeleton3D
var _bones: Dictionary = {}
var _rest: Dictionary = {}
var _walk_phase: float = 0.0
var _anim: AnimationPlayer
## Arms-only carry pose layered over any clip (same angles as the Carry clip in CHAR_Anims.py).
const CARRY_POSE: Dictionary = {"upper_arm.L": -1.1, "upper_arm.R": -1.1, "forearm.L": -0.3, "forearm.R": -0.3}
var _yaw: float = 0.0
var _pitch: float = 0.0
var _head: Node3D
var _camera: Camera3D
var _name_tag: Label3D
var _over: float = 0.0  # how much taller than usual the hat makes you
var _prompt: String = ""
var _tug_at: int = 0  # P24-07: whose paper [E] would tug at
var _five_from: int = 0  # P28-05: whose raised hand [E] would slap
var _emote: Emote = Emote.new()  # P28-03: the clip laid over the body
var _own_hands: Node3D = null  # a headless copy of us that only our own camera sees, and only during an emote
var _emote_icon: Sprite3D
var _focus: Node = null
var _highlight: Highlight = null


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
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void: refresh_ghost())
	var d := _director()
	if d:
		d.roles_changed.connect(refresh_ghost)
	refresh_ghost.call_deferred()
	if is_local():
		_highlight = Highlight.new()
		add_child(_highlight)
		_build_camera()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _director() -> Director:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("Director") as Director if scene else null


func _distractions() -> Distractions:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("Distractions") as Distractions if scene else null


## P5-09: late joiners are see-through office ghosts that walk through people, until the lobby.
func refresh_ghost() -> void:
	if not is_inside_tree():
		return  # the office is closing around us
	var d := _director()
	var now_ghost := d != null and d.is_ghost(peer_id)
	if now_ghost == ghost:
		return
	ghost = now_ghost
	collision_layer = 0 if ghost else 1
	if _visual:
		_set_transparency(_visual, 0.65 if ghost else 0.0)
	if _name_tag:
		refresh_profile()


func _set_transparency(n: Node, t: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).transparency = t
	for c: Node in n.get_children():
		_set_transparency(c, t)


func is_local() -> bool:
	return is_multiplayer_authority()


func is_holding() -> bool:
	for n: Node in get_tree().get_nodes_in_group("props"):
		if (n as Prop).in_hand_of(peer_id):
			return true
	return false


func refresh_profile() -> void:
	if not Net.players.has(peer_id):
		return
	var info: Dictionary = Net.players[peer_id]
	_name_tag.text = str(info["name"]) + (" (ghost)" if ghost else "")
	_name_tag.modulate = Palette.player_color(info["color"])
	_name_tag.visible = not is_local()
	apply_cosmetics(info["cosmetics"])


func apply_cosmetics(c: Dictionary) -> void:
	if _visual:
		CharacterLook.apply(_visual, c)
		_over = maxf(0.0, CharacterLook.height(_visual) - 1.80)  # P31: a traffic cone lifts your name tag
		_name_tag.position.y = 2.0 + _over
		if _icon:
			_icon.position.y = 2.24 + _over


## P17-04: a small sign over the head: "talk", "unheard" (a teammate can't hear them) or "" for none.
func show_icon(icon: String) -> void:
	if _icon == null:
		if icon == "":
			return
		_icon = Sprite3D.new()
		_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_icon.pixel_size = 0.004
		_icon.position = Vector3(0, 2.24 + _over, 0)
		add_child(_icon)
	_icon.visible = icon != "" and not is_local()
	if _icon.visible:
		_icon.texture = Icons.texture(icon)


## P17-05/06: what this player just called out or typed, over their head for a few seconds.
func say(text: String) -> void:
	if _bubble and is_instance_valid(_bubble):
		_bubble.queue_free()
	if is_local():
		return
	_bubble = Label3D.new()
	_bubble.text = text
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 40
	_bubble.pixel_size = 0.004
	_bubble.modulate = UiKit.INK
	_bubble.outline_modulate = UiKit.PAPER
	_bubble.outline_size = 26  # thick paper outline: reads as a bubble at any size
	_bubble.width = 420
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bubble.position = Vector3(0, 2.4 + _over, 0)
	add_child(_bubble)
	get_tree().create_timer(clampf(2.5 + text.length() * 0.06, 3.0, 7.0)).timeout.connect(_bubble.queue_free)


# --- input (local player only) ---------------------------------------------

func _input(event: InputEvent) -> void:
	## Mouse look runs in _input, before the GUI, so no HUD control under the (captured) cursor can eat it.
	if not is_local() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion and not look_locked:
		var mm := event as InputEventMouseMotion
		var sens := MOUSE_SENS * Settings.num("mouse_sens")
		_yaw -= mm.relative.x * sens
		_pitch = clampf(_pitch - mm.relative.y * sens * (-1.0 if Settings.on("invert_y") else 1.0), -1.45, 1.45)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	# Clicking back into the window re-captures the mouse (e.g. after alt-tab) unless a menu is open.
	if event is InputEventMouseButton and event.is_pressed() and input_enabled \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if not input_enabled:
		return
	if event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("throw") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		stop_emote()
		ask_release(aim_direction(), true)
	elif event.is_action_pressed("drop"):
		stop_emote()
		# Q puts the item down where you're looking (desk, floor, island); in mid-air it just drops.
		var hit := _raycast(INTERACT_RANGE + 0.4)
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.6:
			ask_place(hit["position"], hit["normal"])
		else:
			ask_release(aim_direction(), false)
	elif event.is_action_pressed("special"):
		if seat != null:
			seat.request_spin.rpc_id(1)
		elif ghost:
			var target := _ghost_target()
			if target:
				_distractions().request_ghost_action.rpc_id(1, "rattle", target.get_path())
	elif event.is_action_pressed("swap_role") and ghost:
		_distractions().request_ghost_action.rpc_id(1, "flicker", NodePath())
	elif event.is_action_pressed("ping"):
		var hit := _raycast(30.0)
		if not hit.is_empty():
			request_ping.rpc_id(1, hit["position"])


func aim_direction() -> Vector3:
	if _camera:
		return -_camera.global_transform.basis.z
	return -global_transform.basis.z


func _try_interact() -> void:
	if _five_from != 0:
		Emotes.of(self).request_five.rpc_id(1, _five_from)
		return
	stop_emote()
	if _tug().mine(peer_id) or _tug_at != 0:  # P24-07: mash
		_tug().request_pull.rpc_id(1, _tug_at)
	elif seat != null:
		request_interact.rpc_id(1, seat.get_path())
	elif perch != null and is_instance_valid(perch) and (_focus == null or _focus == perch.get_parent()):
		request_interact.rpc_id(1, perch.get_parent().get_path())  # P13-04: climb down the ladder
	elif _focus != null:
		ask_interact(_focus)


## P16-09: ask the host, and show the likely answer on our own screen at once instead of a round trip later.
func ask_interact(target: Node) -> void:
	var p := target as Prop
	if p and not ghost and seat == null and not is_holding():
		p.guess_grab()
	request_interact.rpc_id(1, target.get_path())


func ask_release(direction: Vector3, throw: bool) -> void:
	var p := _in_hand()
	if p:
		p.guess_release(direction + Vector3.UP * (0.15 if throw else 0.0), THROW_STRENGTH if throw else DROP_STRENGTH)
	request_release.rpc_id(1, direction, throw)


func ask_place(point: Vector3, normal: Vector3) -> void:
	var p := _in_hand()
	if p:
		p.guess_place(point, normal, rotation.y)
	request_place.rpc_id(1, point, normal)


func _in_hand() -> Prop:
	for n: Node in get_tree().get_nodes_in_group("props"):
		if (n as Prop).in_hand_of(peer_id):
			return n as Prop
	return null


func _tug() -> Tug:
	return get_tree().current_scene.get_node("Tug") as Tug


func _ghost_target() -> Node:
	var hit := _raycast(6.0)
	if hit.is_empty():
		return null
	var n: Node = hit["collider"]
	while n != null and not n.has_method("host_interact"):
		n = n.get_parent()
	return n


func looked_at_player() -> Player:
	var hit := _raycast(8.0)
	if not hit.is_empty() and hit["collider"] is Player:
		return hit["collider"] as Player
	return null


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
	elif perch != null and is_instance_valid(perch) and (found == null or found == perch.get_parent()):
		text = "[E] Climb down"
	_tug_at = 0
	if not ghost and _tug().mine(peer_id):
		text = _tug().prompt(peer_id)
		found = null
	elif found == null and seat == null and perch == null and not hit.is_empty() and hit["collider"] is Player:
		var other := hit["collider"] as Player
		if _tug().allowed(peer_id, other.peer_id):
			_tug_at = other.peer_id
			text = "[E] Grab the other end of their paper"
		elif Session.state == Session.State.LOBBY and hit["position"].distance_to(global_position) < Emotes.FIVE_RANGE + 0.6:
			text = "[B] High five %s" % Net.display_name(other.peer_id)
	_five_from = _hand_up_for_me(hit.get("collider") as Player, text.contains("[E]"))
	if _five_from != 0:
		text = "[E] High five %s!" % Net.display_name(_five_from)
		found = null
	_focus = found
	if _highlight:  # P29-06: light up only what [E] would act on right now
		_highlight.set_focus(found if text.contains("[E]") and seat == null and perch == null else null)
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


## P28-05: somebody nearby is holding a hand up for us. It only takes [E] over if we look at them or [E] has nothing to do.
func _hand_up_for_me(looked_at: Player, busy: bool) -> int:
	var em := Emotes.of(self)
	if em == null or ghost or _tug().mine(peer_id):
		return 0
	for from: int in em.fives:
		if em.fives[from] == peer_id and em.near(from, peer_id) and (not busy or (looked_at != null and looked_at.peer_id == from)):
			return from
	return 0


# --- host-validated requests -------------------------------------------------

## The last place we heard they were. What we draw runs a little behind it, and rules about reach shouldn't.
func newest_position() -> Vector3:
	return global_position if is_local() or _seen.is_empty() else _seen.newest()[NetSmooth.POS] as Vector3


func _sender_ok() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() in [peer_id, 0]


@rpc("any_peer", "call_local", "reliable")
func request_interact(target_path: NodePath) -> void:
	if not _sender_ok():
		return
	var target := get_node_or_null(target_path)
	if target == null or not target.has_method("host_interact"):
		return
	if (target as Node3D).global_position.distance_to(newest_position()) > INTERACT_RANGE + 1.0:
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
func request_place(point: Vector3, normal: Vector3) -> void:
	if not _sender_ok() or point.distance_to(newest_position() + Vector3.UP * EYE_HEIGHT) > INTERACT_RANGE + 1.2:
		return
	for n: Node in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p.holder_id == peer_id:
			p.host_place(point, normal, rotation.y)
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
	grid_spot = Vector3.INF
	if seat_path.is_empty():
		var old := seat
		seat = null
		sitting = false
		velocity = Vector3.ZERO
		var exit := old.get_node_or_null("ExitPoint") as Node3D if is_instance_valid(old) else null
		if exit:
			global_position = exit.global_position  # P18: couches and the photocopier say where to stand
		elif old is RaceChair:
			# P18-04: it can be parked against a wall. Step off to the first side that's free.
			for way: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
				var step := global_transform.basis * way * 0.7
				if not test_move(global_transform.translated(Vector3.UP * 0.05), step):
					global_position += step
					break
		else:
			global_position += global_transform.basis.z * -0.7
	else:
		seat = get_node_or_null(seat_path) as Seat
		sitting = seat != null


## P13-04: the Archive's cabinets closed on us. Frozen for a moment, then popped out at the aisle mouth.
func get_stuck(seconds: float, exit_at: Vector3) -> void:
	perch = null
	_stuck_until_ms = Time.get_ticks_msec() + int(seconds * 1000)
	_stuck_exit = exit_at


## P19-05: stepped in the coffee. Slides on in the same direction, arms out, until friction remembers its job.
func slip(direction: Vector3) -> void:
	if seat != null or perch != null or _slip_until_ms != 0:
		return
	_slip_until_ms = Time.get_ticks_msec() + SLIP_MS
	_slip_dir = Vector3(direction.x, 0, direction.z).normalized()


func is_slipping() -> bool:
	return _slip_until_ms != 0


## P19-05: everyone's torch comes on in a power cut. Runs on every peer, so you see where your teammates point theirs.
func set_torch(on: bool) -> void:
	if not on:
		if _torch:
			_torch.queue_free()
			_torch = null
		return
	if _torch or ghost:
		return
	_torch = SpotLight3D.new()
	_torch.name = "Torch"
	_torch.light_color = Color(1.0, 0.95, 0.8)
	_torch.light_energy = 5.0
	_torch.spot_range = 11.0
	_torch.spot_angle = 27.0
	_torch.spot_attenuation = 0.7
	_torch.position = Vector3(0.22, -0.18, -0.25)
	_head.add_child(_torch)


func is_stuck() -> bool:
	return _stuck_until_ms != 0


# --- movement and animation --------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_local():
		var sat := seat
		_local_move(delta)
		if is_emoting() and (anim_speed > 0.4 or sat != _emote.seat or is_slipping() or is_stuck()):
			stop_emote()
		_update_focus()
		net_state = NetSmooth.pack(position, Vector3(0, rotation.y, 0), [roundi(look_pitch * 10000.0)])
	_animate(delta)


func _process(_delta: float) -> void:
	if is_local():
		return
	var s := _seen.sample()
	if not s.is_empty():
		position = s[NetSmooth.POS]
		rotation = (s[NetSmooth.ROT] as Quaternion).get_euler()
		look_pitch = s[NetSmooth.EXTRA]


func _local_move(delta: float) -> void:
	look_pitch = _pitch
	if _camera:
		var t := Time.get_ticks_msec() * 0.001
		_camera.rotation = Vector3(sin(t * 1.9) + 0.5 * sin(t * 3.1), sin(t * 1.3) + 0.5 * sin(t * 2.7), 0) * aim_sway
	if seat is RaceChair:
		_drive(seat as RaceChair, delta)
		return
	if seat != null:
		velocity = Vector3.ZERO
		global_position = seat.seat_point.global_position
		rotation.y = _yaw
		anim_speed = 0.0
		return
	if perch != null and is_instance_valid(perch):
		velocity = Vector3.ZERO
		global_position = perch.global_position
		rotation.y = _yaw
		anim_speed = 0.0
		return
	if _stuck_until_ms != 0:
		velocity = Vector3.ZERO
		rotation.y = _yaw
		anim_speed = 0.0
		if Time.get_ticks_msec() < _stuck_until_ms:
			if _camera:
				_camera.h_offset = sin(Time.get_ticks_msec() * 0.05) * 0.015  # squished wobble
			return
		_stuck_until_ms = 0
		if _camera:
			_camera.h_offset = 0.0
		global_position = _stuck_exit
		return
	rotation.y = _yaw
	if _slip_until_ms != 0:
		var left := (_slip_until_ms - Time.get_ticks_msec()) / float(SLIP_MS)
		if left <= 0.0:
			_slip_until_ms = 0
		if _camera:
			_camera.rotation.z = sin(clampf(left, 0.0, 1.0) * PI) * 0.35
		velocity = Vector3(_slip_dir.x, 0, _slip_dir.z) * SLIP_SPEED * clampf(left, 0.0, 1.0) + Vector3(0, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, 0)
		move_and_slide()
		anim_speed = 0.0
		return
	var input := Vector2.ZERO
	if input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if forced_input != Vector2.ZERO:
		input = forced_input
	var dir := (Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y)).normalized()
	var speed := (RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED) * speed_mult
	var target := dir * speed
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	anim_speed = Vector2(velocity.x, velocity.z).length()


## P18-04: pushing yourself around on a racing chair. Slow to start, slower to stop, bounces off everything.
func _drive(chair: RaceChair, delta: float) -> void:
	rotation.y = _yaw
	anim_speed = 0.0
	var input := Vector2.ZERO
	if input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if forced_input != Vector2.ZERO:
		input = forced_input
	var flat := Vector3(velocity.x, 0, velocity.z) * exp(-RaceChair.DRAG * delta)
	if chair.locked():
		flat = Vector3.ZERO
		if grid_spot != Vector3.INF:
			# Whoever had this spot may still seem to be here for a moment (we see them late): don't let that shove us off it.
			global_position = grid_spot
			velocity = Vector3.ZERO
			return
	else:
		flat += (Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y)).normalized() * RaceChair.PUSH * speed_mult * delta
	velocity = Vector3(flat.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, flat.z)
	var before := velocity
	move_and_slide()
	for i: int in get_slide_collision_count():
		var toy := get_slide_collision(i).get_collider() as Prop
		if toy:  # a paper ball on the track doesn't stop a chair: roll over it
			add_collision_exception_with(toy)
			velocity = before
			get_tree().create_timer(1.0).timeout.connect(_solid_again.bind(toy.get_instance_id()))
			continue
		var n := get_slide_collision(i).get_normal()
		if absf(n.y) < 0.5 and before.dot(n) < -0.5:
			velocity = before.bounce(n) * RaceChair.BOUNCE
			Sfx.play_at(self, "thunk", -8.0)
			break


func _solid_again(toy_id: int) -> void:
	var toy := instance_from_id(toy_id) as Prop
	if toy:
		remove_collision_exception_with(toy)


func _animate(delta: float) -> void:
	## P6-05: Blender clips (Idle/Walk/Run/Sit) from CHAR_Base.glb, advanced by hand so the carry arms and the
	## head look can be layered on top. If the glb has no clips, the procedural fallback below runs instead.
	if _skeleton == null:
		return
	var holding := is_holding()
	if _anim and _anim.has_animation("Walk"):
		var clip := "Idle"
		var rate := 1.0
		if sitting:
			clip = "Sit"
		elif anim_speed > WALK_SPEED * 1.15:
			clip = "Run"
			rate = anim_speed / RUN_SPEED
		elif anim_speed > 0.25:
			clip = "Walk"
			rate = anim_speed / WALK_SPEED
		if _anim.current_animation != clip:
			_anim.play(clip, 0.2)
		_anim.speed_scale = clampf(rate, 0.5, 1.6)
		_anim.advance(delta)
		if holding:
			for bone: String in CARRY_POSE:
				_set_bone(bone, CARRY_POSE[bone])
		_visual.position.y = -0.45 if sitting else 0.0
		_lay_emote(delta, holding)
	else:
		_animate_fallback(delta, holding)
	# Head follows the (replicated) look direction.
	_head.rotation.x = look_pitch
	_head.position.y = lerpf(_head.position.y, SIT_EYE_HEIGHT if sitting else EYE_HEIGHT, 0.2)
	if _bones.has("head"):
		var hi: int = _bones["head"]
		_skeleton.set_bone_pose_rotation(hi, _rest["head"] * _emote.head * Quaternion(Vector3.RIGHT, clampf(-look_pitch, -0.6, 0.6)))
	if _own_hands and _own_hands.visible:
		_copy_pose()


# --- emotes (P28-03) -------------------------------------------------------------------------------------

const UPPER: Array[String] = ["chest", "upper_arm.L", "forearm.L", "hand.L", "upper_arm.R", "forearm.R", "hand.R"]
const HELD_ARM: Array[String] = ["upper_arm.R", "forearm.R", "hand.R"]  # keeps the paper where it is
const EMOTE_BLEND_S: float = 0.16
const OWN_HANDS_AT: Vector3 = Vector3(0, -0.12, -0.45)  # held out in front, or a wave happens beside your ears


class Emote:
	var clip: String = ""
	var t: float = 0.0
	var seconds: float = 0.0
	var loops: bool = false
	var weight: float = 0.0
	var sounds: Array = []
	var head: Quaternion = Quaternion.IDENTITY
	var seat: Seat = null
	var ending: bool = false


func is_emoting() -> bool:
	return _emote.clip != "" and not _emote.ending


## Ours only: something else needs doing. Shows at once here; the host tells the rest.
func stop_emote() -> void:
	if is_local() and is_emoting():
		end_emote()
		Emotes.of(self).request_stop.rpc_id(1)


func end_emote() -> void:
	_emote.ending = true
	_emote.sounds = []
	if _emote_icon:
		_emote_icon.visible = false


func play_emote(clip: String, seconds: float, icon: String, sounds: Array, loops: bool = false) -> void:
	if _anim == null or not _anim.has_animation(clip):
		return
	var from := _emote.weight
	_emote = Emote.new()
	_emote.clip = clip
	_emote.weight = from * 0.5
	_emote.seconds = seconds
	_emote.loops = loops
	_emote.sounds = sounds.duplicate()
	_emote.seat = seat
	_show_emote_icon(icon)
	if is_local():
		_show_own_hands()


func _show_emote_icon(icon: String) -> void:
	if is_local():
		return
	if _emote_icon == null:
		_emote_icon = Sprite3D.new()
		_emote_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_emote_icon.pixel_size = 0.0034
		add_child(_emote_icon)
	_emote_icon.texture = Icons.emote(icon)
	_emote_icon.position = Vector3(0, 2.36 + _over, 0)
	_emote_icon.visible = true
	_emote_icon.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_emote_icon, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lays the clip over the pose the body already has: all of it when we stand still, chest, head and arms when seated.
## A hand that holds something stays put, and the other one does its part.
func _lay_emote(delta: float, holding: bool) -> void:
	var e := _emote
	e.head = Quaternion.IDENTITY
	if e.clip == "":
		return
	e.t += delta
	for s: Array in e.sounds.filter(func(x: Array) -> bool: return float(x[0]) <= e.t):
		e.sounds.erase(s)
		Sfx.play_at(self, s[1], s[2], 14.0, s[3])
	if e.t >= e.seconds - EMOTE_BLEND_S:
		e.ending = true
	e.weight = move_toward(e.weight, 0.0 if e.ending else 1.0, delta / EMOTE_BLEND_S)
	if e.ending and e.weight <= 0.0:
		_emote = Emote.new()
		if _emote_icon:
			_emote_icon.visible = false
		if _own_hands:
			_own_hands.visible = false
		return
	var a := _anim.get_animation(e.clip)
	var at := fmod(e.t, a.length) if e.loops else minf(e.t, a.length)
	var stand := not sitting and anim_speed < 0.4
	var moved := {}  # bone -> turn away from rest
	for i: int in a.get_track_count():
		var bone := String(a.track_get_path(i).get_concatenated_subnames())
		if not _bones.has(bone):
			continue
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			moved[bone] = (_rest[bone] as Quaternion).inverse() * a.rotation_track_interpolate(i, at)
		elif a.track_get_type(i) == Animation.TYPE_POSITION_3D and stand and bone in ["root", "hips"]:
			var b: int = _bones[bone]
			_skeleton.set_bone_pose_position(b, _skeleton.get_bone_pose_position(b).lerp(a.position_track_interpolate(i, at), e.weight))
	if holding:
		_free_hand_only(moved)
	for bone: String in moved:
		if bone == "head":
			e.head = Quaternion.IDENTITY.slerp(moved[bone], e.weight)
		elif stand or bone in UPPER:
			var b: int = _bones[bone]
			_skeleton.set_bone_pose_rotation(b, _skeleton.get_bone_pose_rotation(b).slerp((_rest[bone] as Quaternion) * (moved[bone] as Quaternion), e.weight))


## The right hand is full. In a two-armed emote the left arm keeps its own part; otherwise it borrows the right arm's.
func _free_hand_only(moved: Dictionary) -> void:
	var idle := (moved.get("upper_arm.L", Quaternion.IDENTITY) as Quaternion).get_angle() < 0.9
	for bone: String in HELD_ARM:
		if moved.has(bone):
			var q: Quaternion = moved[bone]
			if idle:
				moved[bone.replace(".R", ".L")] = Quaternion(q.x, -q.y, -q.z, q.w)
			moved.erase(bone)


## You see your own hands do it: a copy without a head, in your clothes, that only your own camera gets to see.
func _show_own_hands() -> void:
	if _own_hands == null:
		_own_hands = CharacterLook.instantiate()
		_own_hands.name = "OwnHands"
		_own_hands.rotation.y = PI
		add_child(_own_hands)
	var look: Dictionary = Net.players.get(peer_id, {}).get("cosmetics", {})
	CharacterLook.apply(_own_hands, look.merged({"hat": 2, "face": 2, "neck": 2, "style": 6}, true))
	for m: Node in _own_hands.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own_hands.visible = true
	_copy_pose()


func _copy_pose() -> void:
	var sk := _own_hands.find_child("Skeleton3D", true, false) as Skeleton3D
	_own_hands.position = _visual.position + OWN_HANDS_AT
	for i: int in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i))
		sk.set_bone_pose_position(i, _skeleton.get_bone_pose_position(i))
	sk.set_bone_pose_scale(_bones["head"], Vector3.ONE * 0.001)


func _animate_fallback(delta: float, holding: bool) -> void:
	## Procedural placeholder (pre-P6-05): walk swing, sit, carry pose.
	var moving := clampf(anim_speed / RUN_SPEED, 0.0, 1.0)
	_walk_phase += delta * (4.0 + anim_speed * 2.2)
	var swing := sin(_walk_phase) * 0.75 * moving
	_pose("thigh.L", -swing if not sitting else -1.5)
	_pose("thigh.R", swing if not sitting else -1.5)
	_pose("shin.L", maxf(0.0, swing) * 0.8 if not sitting else 1.5)
	_pose("shin.R", maxf(0.0, -swing) * 0.8 if not sitting else 1.5)
	_pose("upper_arm.L", (CARRY_POSE["upper_arm.L"] if holding else swing * 0.8))
	_pose("upper_arm.R", (CARRY_POSE["upper_arm.R"] if holding else -swing * 0.8))
	_pose("forearm.L", CARRY_POSE["forearm.L"] if holding else 0.0)
	_pose("forearm.R", CARRY_POSE["forearm.R"] if holding else 0.0)
	_visual.position.y = (absf(sin(_walk_phase)) * 0.04 * moving) - (0.45 if sitting else 0.0)


func _set_bone(bone: String, angle: float) -> void:
	if _bones.has(bone):
		_skeleton.set_bone_pose_rotation(_bones[bone], (_rest[bone] as Quaternion) * Quaternion(Vector3.RIGHT, angle))


func _pose(bone: String, angle: float) -> void:
	if not _bones.has(bone):
		return
	var idx: int = _bones[bone]
	var current := _skeleton.get_bone_pose_rotation(idx)
	var target: Quaternion = _rest[bone] * Quaternion(Vector3.RIGHT, angle)
	_skeleton.set_bone_pose_rotation(idx, current.slerp(target, 0.25))


# --- construction ------------------------------------------------------------

func _build_visual() -> void:
	_visual = CharacterLook.instantiate()
	_visual.name = "Visual"
	_visual.rotation.y = PI  # model faces +Z, gameplay forward is -Z
	add_child(_visual)
	_skeleton = _visual.find_child("Skeleton3D", true, false) as Skeleton3D
	_anim = CharacterLook.animator(_visual)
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
