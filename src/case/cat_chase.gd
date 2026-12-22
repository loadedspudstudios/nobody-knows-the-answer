class_name CatChase
extends Node
## P19-09: Deadline, the office cat, and Crumbs, the office mouse. Both live here: the cat sleeps on the filing cabinets,
## the mouse behind a hole under the board. When the distraction Director says so (it is a team event), the mouse makes a
## run for it and the cat goes after it, along the floor and straight across three of the desks. Paper and mugs in the
## cat's way go flying. It ends when the mouse is back in its hole, or when somebody grabs the cat.
##
## The host plans both routes once, as points with a time each, and every peer plays them back; nothing is sent while
## they run. Only the host pushes paper about: sheets are physics props, so everybody (except office ghosts, who get no
## sheets at all) sees them land. Nothing here knows what is written on any of them.

signal changed

const CAT: String = "Deadline"
const MOUSE: String = "Crumbs"
const SPEED: float = 3.4  # a running player is faster, just
const STROLL: float = 1.3
const HOP_S: float = 0.42
const HOP_H: float = 0.32
const BEHIND_S: float = 0.8  # how far the cat is behind the mouse
const PEEK_S: float = 1.4  # the mouse looks around first
const STARE_S: float = 2.5  # and the cat looks at the hole afterwards
const DESKS_PER_RUN: int = 3
const HOLE: Vector3 = Vector3(1.5, 0.0, -6.8)
const BED: Vector3 = Vector3(3.78, 1.3, -6.52)
const BED_YAW: float = -2.5  # half turned to the room
const PUSH_R: float = 0.45
const HANDY: Array[String] = ["Mug", "PaperBall", "Duck", "Stapler"]  # light things a cat can't leave on a desk
## Ways across the furniture, in each desk's own space: a floor point, points on top, a floor point. In front of the
## screen, over the keyboard. Runs go either way.
const DESK_WAY: Array[Vector3] = [Vector3(-1.25, 0, 0.12), Vector3(-0.52, 0.79, 0.18), Vector3(0.0, 0.81, 0.18), Vector3(0.48, 0.79, 0.17), Vector3(1.25, 0, 0.12)]
const ISLAND_WAY: Array[Vector3] = [Vector3(-0.95, 0, 1.25), Vector3(-0.85, 0.955, 0.42), Vector3(0.0, 0.955, 0.42), Vector3(0.9, 0.955, 0.3), Vector3(1.0, 0.955, -0.5), Vector3(1.0, 0, -1.25)]
const SURFACES: Dictionary = {"CentralIsland": "", "FieldDesk": Roles.FIELD, "ForensicBench": Roles.FORENSIC, "IntelDesk": Roles.INTEL, "OpenDesk": ""}

# --- every peer ---
var active: bool = false  # the chase itself; the cat's walk home afterwards doesn't count
var cat: Critter
var mouse: Critter
var _start_ms: int = 0
var _over_s: float = 0.0  # on the route's clock, when the chase is over
var _cat_way: Dictionary = {}  # {p: PackedVector3Array, t: PackedFloat32Array, hop: PackedByteArray}
var _mouse_way: Dictionary = {}
var _cat_i: int = 0
var _mouse_i: int = 0

# --- host only ---
var _pushed: Dictionary = {}  # prop -> true, once per chase
var last_route: Array = []  # for tests: the furniture of the latest run
var last_pushed: int = 0


func _office() -> Node3D:
	return get_parent() as Node3D


func _director() -> Director:
	return _office().get_node("Director") as Director


func _dist() -> Distractions:
	return _office().get_node("Distractions") as Distractions


func _staff() -> OfficeStaff:
	return _office().get_node("OfficeStaff") as OfficeStaff


func _trouble() -> Interruptions:
	return _office().get_node("Interruptions") as Interruptions


func _ready() -> void:
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			_reset())


## Called by the office once its furniture stands.
func build() -> void:
	cat = Critter.make("cat")
	_office().add_child(cat)
	mouse = Critter.make("mouse")
	_office().add_child(mouse)
	_build_hole()
	_reset()


func _build_hole() -> void:
	## A little arch in the skirting board (its face is at z = -6.87), with a frame. Each layer stands prouder than the last.
	var root := Node3D.new()
	root.name = "MouseHole"
	root.position = Vector3(HOLE.x, 0.0, -6.9)
	_office().add_child(root)
	for layer: Array in [["wood", 0.105, 0.036], ["black", 0.08, 0.042]]:
		var r: float = layer[1]
		var arch := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = layer[2]
		cm.radial_segments = 20
		arch.mesh = cm
		arch.rotation.x = PI / 2
		arch.position = Vector3(0, 0.075, float(layer[2]) / 2)
		arch.material_override = Palette.mat(layer[0])
		root.add_child(arch)
		var foot := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(r * 2, 0.07, float(layer[2]) - 0.001)
		foot.mesh = bm
		foot.position = Vector3(0, 0.039, float(layer[2]) / 2)
		foot.material_override = Palette.mat(layer[0])
		root.add_child(foot)
	var sign := Label3D.new()
	sign.text = "NO CATS"
	sign.font_size = 40
	sign.pixel_size = 0.0012
	sign.modulate = Palette.COLORS["red"]
	sign.outline_size = 0
	sign.position = Vector3(0, 0.225, 0.006)
	root.add_child(sign)


func _reset() -> void:
	var was := active
	active = false
	_cat_way = {}
	_mouse_way = {}
	_pushed = {}
	if cat:
		cat.rest(BED, BED_YAW)
		mouse.visible = false
	if was:
		changed.emit()


# --- planning (host) ------------------------------------------------------------------------------------------

func host_start() -> bool:
	if active or Session.state != Session.State.INVESTIGATION or _dist().stations_locked() or _dist().drill_until_ms > 0:
		return false
	var ways := _plan()
	_pushed = {}
	last_pushed = 0
	_dist().fired.append({"kind": "cat_chase", "target": 0})
	_c_run.rpc(ways[0], ways[1], ways[2], 0.0)
	_dist().host_bark("chase")
	return true


func _surfaces() -> Array:
	## The island (that's where the paper is) and two others, never a desk that has a parcel standing on it.
	var rest: Array = SURFACES.keys().filter(func(n: String) -> bool:
		return n != "CentralIsland" and (SURFACES[n] == "" or SURFACES[n] != _trouble().parcel_role))
	rest.shuffle()
	rest = rest.slice(0, DESKS_PER_RUN - 1)
	rest.insert(randi_range(0, rest.size()), "CentralIsland")
	return rest


func _across(surface: String, from: Vector3) -> Array:
	## The way over one piece of furniture in world space, starting at whichever end is nearer.
	var root := _office().get_node(NodePath(surface)) as Node3D
	var out: Array = []
	for p: Vector3 in (ISLAND_WAY if surface == "CentralIsland" else DESK_WAY):
		out.append(Vector3(root.global_position.x + p.x, p.y, root.global_position.z + p.z))
	if (out.back() as Vector3).distance_to(from) < (out[0] as Vector3).distance_to(from):
		out.reverse()
	return out


func _plan() -> Array:
	var door := HOLE + Vector3(0, 0, 0.55)
	var under_bed := Vector3(BED.x - 0.3, 0, -5.6)
	var m := _way(HOLE, PEEK_S)
	_add(m, door, SPEED)
	_walk(m, under_bed, SPEED)
	var spotted: int = (m["p"] as PackedVector3Array).size() - 1  # right under the cat's nose
	last_route = _surfaces()
	for s: String in last_route:
		var over := _across(s, _end(m))
		_walk(m, over[0], SPEED)
		for i: int in range(1, over.size()):
			if absf(over[i].y - over[i - 1].y) > 0.3:
				_hop(m, over[i])
			else:
				_add(m, over[i], SPEED)
	_walk(m, door, SPEED)
	var last_floor: int = (m["p"] as PackedVector3Array).size() - 1
	_add(m, HOLE + Vector3(0, 0, -0.25), SPEED)
	# The cat jumps down and then runs exactly where the mouse ran, a moment later.
	var mp: PackedVector3Array = m["p"]
	var mt: PackedFloat32Array = m["t"]
	var mh: PackedByteArray = m["hop"]
	var c := _way(BED, mt[spotted] + BEHIND_S - HOP_S)
	_hop(c, mp[spotted])
	for i: int in range(spotted + 1, last_floor + 1):
		_put(c, mp[i], mt[i] + BEHIND_S - _end_t(c), mh[i])
	var over_s: float = _end_t(c)
	_add(c, _end(c) + Vector3(0, 0, -0.01), 0.01 / STARE_S)
	_go_to_bed(c)
	return [c, m, over_s]


func _way(at: Vector3, wait_s: float) -> Dictionary:
	return {"p": PackedVector3Array([at, at]), "t": PackedFloat32Array([0.0, maxf(0.01, wait_s)]), "hop": PackedByteArray([0, 0])}


func _end(w: Dictionary) -> Vector3:
	var p: PackedVector3Array = w["p"]
	return p[p.size() - 1]


func _end_t(w: Dictionary) -> float:
	var t: PackedFloat32Array = w["t"]
	return t[t.size() - 1]


## Packed arrays are values, so each helper writes its longer copy back.
func _put(w: Dictionary, at: Vector3, seconds: float, hop: int) -> void:
	var p: PackedVector3Array = w["p"]
	var t: PackedFloat32Array = w["t"]
	var h: PackedByteArray = w["hop"]
	t.append(t[t.size() - 1] + maxf(0.01, seconds))
	p.append(at)
	h.append(hop)
	w["p"] = p
	w["t"] = t
	w["hop"] = h


func _add(w: Dictionary, at: Vector3, speed: float) -> void:
	_put(w, at, _end(w).distance_to(at) / speed, 0)


func _hop(w: Dictionary, at: Vector3) -> void:
	_put(w, at, HOP_S, 1)


## Along the floor, around the furniture. Points in the middle of a straight line are left out.
func _walk(w: Dictionary, to: Vector3, speed: float) -> void:
	var path := _staff().find_path(_end(w), to)
	path.append(to)
	for i: int in range(1, path.size()):
		var a: Vector3 = _end(w)
		var b: Vector3 = path[i]
		if a.distance_to(b) < 0.05:
			continue
		if i + 1 < path.size() and (b - a).normalized().dot(((path[i + 1] as Vector3) - b).normalized()) > 0.999:
			continue
		_add(w, b, speed)


func _go_to_bed(c: Dictionary) -> void:
	_walk(c, Vector3(BED.x - 0.3, 0, -5.6), STROLL)
	_hop(c, BED)


# --- running (every peer) ------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_run(cat_way: Dictionary, mouse_way: Dictionary, over_s: float, already_s: float) -> void:
	_cat_way = cat_way
	_mouse_way = mouse_way
	_cat_i = 0
	_mouse_i = 0
	_over_s = over_s
	_start_ms = Time.get_ticks_msec() - int(already_s * 1000)
	active = already_s < over_s
	if active:
		mouse.place(HOLE, PI)
		mouse.visible = true
		Sfx.play_at(mouse, "squeak", 2.0, 24.0)
	changed.emit()


func _process(delta: float) -> void:
	if _cat_way.is_empty():
		if cat:
			cat.rest(BED, BED_YAW)
		return
	var t := (Time.get_ticks_msec() - _start_ms) / 1000.0
	_mouse_i = _play(mouse, _mouse_way, t, _mouse_i, delta)
	if t >= _end_t(_mouse_way):
		mouse.visible = false
	var was := _cat_i
	var began: float = (_cat_way["t"] as PackedFloat32Array)[1]
	if t < began and _end(_cat_way) == BED and (_cat_way["p"] as PackedVector3Array)[0] == BED:
		cat.rest(BED, BED_YAW)
	else:
		_cat_i = _play(cat, _cat_way, t, _cat_i, delta)
		if was == 0 and _cat_i > 0 and active:
			Sfx.play_at(cat, "meow", 3.0, 30.0)
		for i: int in range(was + 1, _cat_i + 1):
			if (_cat_way["hop"] as PackedByteArray)[i] == 1:
				_landed((_cat_way["p"] as PackedVector3Array)[i])
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and active and _cat_i > 0:
		_push_things(delta)
	if active and t >= _over_s:
		active = false
		changed.emit()
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_c_toast.rpc("%s got away. Again. %s" % [MOUSE, "Check the floor for your papers." if last_pushed > 0 else "%s is pretending he meant to do that." % CAT])
	if t >= _end_t(_cat_way):
		_cat_way = {}
		_mouse_way = {}


## Moves one of them to where it is at t. Returns the index of the point it has reached.
func _play(who: Critter, w: Dictionary, t: float, i: int, delta: float) -> int:
	var p: PackedVector3Array = w["p"]
	var ts: PackedFloat32Array = w["t"]
	while i + 1 < ts.size() and t >= ts[i + 1]:
		i += 1
	if i + 1 >= p.size():
		who.move_to(p[p.size() - 1], delta, false)
		return p.size() - 1
	var u := clampf((t - ts[i]) / (ts[i + 1] - ts[i]), 0.0, 1.0)
	var at := p[i].lerp(p[i + 1], u)
	var hopping := (w["hop"] as PackedByteArray)[i + 1] == 1
	if hopping:
		at.y += 4.0 * HOP_H * u * (1.0 - u)
	who.move_to(at, delta, hopping)
	return i


## The cat came down on something. On a desk, that something was in order until now.
func _landed(at: Vector3) -> void:
	Sfx.play_at(cat, "thunk", -4.0)
	if at.y < 0.5 or not active:
		return
	Sfx.play_at(cat, "paper", 3.0, 24.0)
	if DisplayServer.get_name() == "headless":
		return
	# Loose office paper, only for show. It is blank and gone in two seconds, so nobody takes it for evidence.
	var puff := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.18)
	var m := StandardMaterial3D.new()
	m.albedo_color = Palette.COLORS["offwhite"]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	puff.mesh = q
	puff.amount = 9
	puff.lifetime = 1.6
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.direction = Vector3.UP
	puff.spread = 60.0
	puff.initial_velocity_min = 1.4
	puff.initial_velocity_max = 3.0
	puff.gravity = Vector3(0, -3.2, 0)
	puff.damping_min = 0.6
	puff.damping_max = 1.4
	puff.particle_flag_rotate_y = true
	puff.angle_min = -180.0
	puff.angle_max = 180.0
	puff.angular_velocity_min = -260.0
	puff.angular_velocity_max = 260.0
	puff.position = at + Vector3(0, 0.06, 0)
	_office().add_child(puff)
	puff.emitting = true
	get_tree().create_timer(2.0).timeout.connect(puff.queue_free)


func _push_things(delta: float) -> void:
	var at := cat.global_position
	var ahead := -cat.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	for n: Node in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p.holder_id != 0 or p.freeze or _pushed.has(p):
			continue
		var off := p.global_position - at
		if absf(off.y - 0.05) > 0.3 or Vector2(off.x, off.z).length() > PUSH_R:
			continue
		var paper := p is Sheet
		if not paper and not HANDY.any(func(h: String) -> bool: return str(p.name).begins_with(h)):
			continue
		_pushed[p] = true
		last_pushed += 1 if paper else 0
		var side := ahead.cross(Vector3.UP) * randf_range(-1.6, 1.6)
		p.sleeping = false
		p.linear_velocity = ahead * randf_range(1.0, 2.2) + side + Vector3.UP * (randf_range(1.6, 2.6) if paper else randf_range(0.6, 1.1))
		p.angular_velocity = Vector3(randf_range(-1.2, 1.2), randf_range(-7, 7), randf_range(-1.2, 1.2))  # flat spin, see Interruptions.host_scatter


@rpc("authority", "call_local", "reliable")
func _c_toast(text: String) -> void:
	_director().toast.emit(text)


# --- the cat and you -------------------------------------------------------------------------------------------------

func prompt(peer: int) -> String:
	if _director().is_ghost(peer):
		return "%s can see you. He is not impressed." % CAT
	if active:
		return "[E] Grab the cat!"
	return "[E] Pet %s, the office cat" % CAT


## Host: somebody pressed E on the cat.
func host_touch(player: Player) -> void:
	if _director().is_ghost(player.peer_id):
		return
	if not active:
		_c_purr.rpc()
		return
	if _cat_i == 0:
		return  # still in bed
	# Down from whatever he's on, a moment to think about it, then back to bed. The mouse takes the short way home.
	var c := _way(cat.position, 0.01)
	if cat.position.y > 0.1:
		_hop(c, _floor_near(cat.position))
	_add(c, _end(c) + Vector3(0, 0, 0.01), 0.01 / STARE_S)
	_go_to_bed(c)
	var m := _way(mouse.position, 0.01)
	if mouse.position.y > 0.1:
		_hop(m, _floor_near(mouse.position))
	_walk(m, HOLE + Vector3(0, 0, 0.55), SPEED)
	_add(m, HOLE + Vector3(0, 0, -0.25), SPEED)
	_c_caught.rpc(player.peer_id, c, m)
	_dist().host_bark("chase_caught", player.peer_id)
	Activity.note(self, player.peer_id, "room")


func _floor_near(at: Vector3) -> Vector3:
	var path := _staff().find_path(at * Vector3(1, 0, 1), HOLE + Vector3(0, 0, 0.55))
	return path[0] if not path.is_empty() else HOLE + Vector3(0, 0, 0.55)


@rpc("authority", "call_local", "reliable")
func _c_caught(who: int, cat_way: Dictionary, mouse_way: Dictionary) -> void:
	_c_run(cat_way, mouse_way, 0.0, 0.0)
	mouse.visible = true
	Sfx.play_at(cat, "meow", 0.0, 24.0, 0.8)
	_director().toast.emit("%s caught %s. %s sends its regards." % [Net.display_name(who), CAT, MOUSE])


@rpc("authority", "call_local", "reliable")
func _c_purr() -> void:
	Sfx.play_at(cat, "purr", 0.0, 10.0)


# --- P16: someone who walks in halfway ------------------------------------------------------------------------------------

func host_sync_to(peer: int) -> void:
	if not _cat_way.is_empty():
		_c_run.rpc_id(peer, _cat_way, _mouse_way, _over_s, (Time.get_ticks_msec() - _start_ms) / 1000.0)
