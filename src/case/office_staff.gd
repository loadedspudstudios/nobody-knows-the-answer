class_name OfficeStaff
extends Node
## P19-04: the brains of the four office characters. The host walks them around and picks their lines (Barks).
##   Mort, the Janitor       mops up spills nobody got to, brings dropped sheets back to the island, and may remark that
##                           one of the listener's own minigames hasn't been tried
##   Dolores, Receptionist   announces calls and parcels, takes a call for you, and keeps the visitor's sealed envelope
##   Desmond, IT Technician  fixes a crashed computer if you fetch him; much faster with coffee in you or in your hand
##   Pip, the Intern         advice for every occasion, none of it useful, never about the case
## What they know: a character only ever says a minigame's title to a player who already has it on their screen, and the
## envelope goes to the holder of the role it is addressed to. Office ghosts get nothing from any of them.

signal changed

const HOMES: Dictionary = {
	"janitor": {"person": "Mort", "title": "Janitor", "outfit": "COS_NPC_Janitor", "skin": 0, "hair": 0, "home": Vector3(-8.2, 0, -0.2), "yaw": -PI / 2,
		"prop": "PROP_MopCart", "prop_at": Vector3(0, 0, -0.72), "carrying": true},
	"receptionist": {"person": "Dolores", "title": "Receptionist", "outfit": "COS_NPC_Receptionist", "body": 1, "skin": 1, "hair": 2, "home": Vector3(4.1, 0, 6.15), "yaw": 0.0,
		"extras": ["COS_Acc_Headset"]},
	"it": {"person": "Desmond", "title": "IT Technician", "outfit": "COS_NPC_IT", "skin": 2, "hair": 0, "home": Vector3(8.4, 0, 1.2), "yaw": PI / 2,
		"extras": ["COS_Acc_Glasses"], "prop": "PROP_Toolbag", "prop_at": Vector3(0.45, 0, -0.1)},
	"intern": {"person": "Pip", "title": "The Intern Who Knows Nothing", "outfit": "COS_NPC_Intern", "skin": 0, "hair": 1, "home": Vector3(2.9, 0, -3.4), "yaw": PI,
		"prop": "PROP_CoffeeTray", "prop_at": Vector3(0, 0.98, -0.42), "carrying": true},
}
const FIX_S: float = 4.0
const COFFEE_BOOST: float = 2.2
const SHEET_AGE_S: float = 40.0  # paper left on the floor this long gets tidied
const PUDDLE_AGE_S: float = 25.0
const WANDER_GAP: Vector2 = Vector2(18.0, 40.0)
const SEND_MS: int = 50
const CELL: float = 0.25
const ENVELOPE_AT: Vector3 = Vector3(-0.18, 1.11, 0.22)  # on the front desk's ledge

## Off in the autotest: nobody wanders, and the visitor only comes when a test calls.
var auto: bool = true
var visitor_role: String = ""  # public: who the envelope on the front desk is for ("" = none waiting)
var npcs: Dictionary = {}  # id -> OfficeNpc

# --- host only ---
var _jobs: Dictionary = {}  # id -> {path: [Vector3], speed, then: Callable, wait_ms}
var _busy: Dictionary = {}  # id -> true while on an errand (no wandering)
var _wander_ms: Dictionary = {}
var _grid: AStarGrid2D
var _visitor: Dictionary = {}
var _visit_at_ms: int = 0
var _visited: bool = false
var _floor_since: Dictionary = {}  # sheet -> ms it was first seen on the floor
var _puddle_since: Dictionary = {}
var _carried: Sheet
var _sent_ms: int = 0
var _sent: Dictionary = {}
var _still: Dictionary = {}  # id -> the final pose of the last walk went out
var _envelope: Node3D
var sent_log: Array = []  # for tests: [peer, kind, what] for everything said or given to one player only


func _office() -> Node3D:
	return get_parent() as Node3D


func _director() -> Director:
	return _office().get_node("Director") as Director


func _dist() -> Distractions:
	return _office().get_node("Distractions") as Distractions


func _interruptions() -> Interruptions:
	return _office().get_node("Interruptions") as Interruptions


func _inv() -> Investigation:
	return _office().get_node("Investigation") as Investigation


func _scale() -> float:
	return _director().lab_scale()


func _ready() -> void:
	auto = not OS.get_cmdline_user_args().has("--autotest")
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			_end_case())
	Net.player_added.connect(func(peer: int) -> void:
		if multiplayer.is_server() and peer != 1:
			for id: String in npcs:
				var n: OfficeNpc = npcs[id]
				_c_stand.rpc_id(peer, id, NetSmooth.pack(n.target_pos, Vector3(0, n.target_yaw, 0))))


## Called by the office once its furniture stands (same order on every peer).
func build() -> void:
	for id: String in HOMES:
		var n := OfficeNpc.make(id, HOMES[id])
		_office().add_child(n)
		npcs[id] = n
		_wander_ms[id] = Time.get_ticks_msec() + int(randf_range(8.0, 30.0) * 1000)
	_envelope = Node3D.new()
	_envelope.name = "VisitorEnvelope"
	_envelope.position = ENVELOPE_AT
	_envelope.rotation = Vector3(0, 0.3, 0)
	_envelope.visible = false
	var paper := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.014, 0.16)
	paper.mesh = bm
	paper.material_override = Palette.mat("khaki")
	_envelope.add_child(paper)
	var seal := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.022
	cm.bottom_radius = 0.026
	cm.height = 0.01
	seal.mesh = cm
	seal.position.y = 0.011
	seal.material_override = Palette.mat("red")
	_envelope.add_child(seal)
	(_office().get_node("FrontDesk") as Node3D).add_child(_envelope)


# --- a case starts and ends -----------------------------------------------------------------------------

func host_begin(case_data: Dictionary, seconds: float) -> void:
	_visitor = case_data.get("visitor", {})
	_visited = false
	_floor_since = {}
	_puddle_since = {}
	sent_log = []
	_visit_at_ms = Time.get_ticks_msec() + int(float(_visitor.get("at", 0.4)) * seconds * 1000)


func _end_case() -> void:
	_visitor = {}
	visitor_role = ""
	_drop_carried()
	if _envelope:
		_envelope.visible = false
	for id: String in _busy.keys():
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_go_home(id)
	changed.emit()


# --- talking -----------------------------------------------------------------------------------------------

## Host: say a line from a set. to 0 = everyone hears it, otherwise only that player.
func host_say(id: String, set_name: String, fill: Dictionary = {}, to: int = 0) -> void:
	var line := Barks.pick(id, set_name, fill)
	if to == 0:
		_c_say.rpc(id, line[0], line[1])
	else:
		sent_log.append([to, set_name, line[0]])
		_c_say.rpc_id(to, id, line[0], line[1])


@rpc("authority", "call_local", "reliable")
func _c_say(id: String, text: String, clip: String) -> void:
	if npcs.has(id):
		(npcs[id] as OfficeNpc).say(text, clip)


func prompt(id: String, peer: int) -> String:
	if _director().is_ghost(peer):
		return "%s looks right through you" % HOMES[id]["person"]
	match id:
		"receptionist":
			if _dist().phone_ringing:
				return "[E] Ask Dolores to take the call"
			if visitor_role != "" and visitor_role in _director().roles.get(peer, []):
				return "[E] Collect the sealed envelope"
		"it":
			if not _interruptions().crashed.is_empty():
				return "[E] Fetch Desmond (IT)"
	return "[E] Talk to %s" % HOMES[id]["person"]


## Host: someone pressed E on a character. Returns what came of it (for tests).
func host_talk(id: String, player: Player) -> String:
	var peer := player.peer_id
	if _director().is_ghost(peer):
		return "ghost"
	_face(id, player.global_position)
	match id:
		"receptionist":
			return _talk_receptionist(peer)
		"it":
			return _talk_it(player)
		"janitor":
			if Session.state == Session.State.INVESTIGATION and randf() < 0.6 and host_dig_remark(peer):
				return "dig"
	host_say(id, "chat")
	return "chat"


## P19-04: the Janitor notices something you haven't tried. Only the title of a minigame already on that player's own
## screen, and only to them. Returns false when there is nothing to say.
func host_dig_remark(peer: int) -> bool:
	var left := _inv().untried_digs(peer)
	if left.is_empty() or _director().is_ghost(peer):
		return false
	host_say("janitor", "dig", {"dig": left[randi_range(0, left.size() - 1)]["title"]}, peer)
	return true


func _talk_receptionist(peer: int) -> String:
	if _dist().phone_ringing:
		_dist().host_take_call()
		host_say("receptionist", "took_call")
		return "call"
	if visitor_role != "":
		if not (visitor_role in _director().roles.get(peer, [])):
			host_say("receptionist", "visitor_wrong", {"role": Roles.NAMES[visitor_role]}, peer)
			return "wrong"
		var eid: String = _visitor["unlocks"]
		_c_visitor.rpc("")
		host_say("receptionist", "visitor_give", {}, peer)
		if _inv().host_hand_over_item(eid):
			sent_log.append([peer, "item", eid])
			Activity.note(self, peer, "room")
		return "envelope"
	host_say("receptionist", "chat")
	return "chat"


func _talk_it(player: Player) -> String:
	var down: Dictionary = _interruptions().crashed
	if _busy.has("it"):
		host_say("it", "busy")
		return "busy"
	if down.is_empty():
		host_say("it", "chat")
		return "chat"
	var role: String = down.keys()[0]
	for r: String in down:
		if r in _director().roles.get(player.peer_id, []):
			role = r  # your own computer first
	var quick := _dist().is_caffeinated(player.peer_id) or _holds_mug(player.peer_id)
	host_say("it", "coffee" if quick else "going")
	host_send_it(role, quick)
	return "fetched"


func _holds_mug(peer: int) -> bool:
	for n: Node in get_tree().get_nodes_in_group("props"):
		if (n as Prop).holder_id == peer and str(n.name).begins_with("Mug"):
			return true
	return false


func host_send_it(role: String, quick: bool) -> void:
	var boost := COFFEE_BOOST if quick else 1.0
	var c := _interruptions().desk_of(role)
	_busy["it"] = true
	var to := c.to_global(Vector3(0.75, 0, 0.95))
	_go("it", Vector3(to.x, 0, to.z), 1.9 * boost, func() -> void:
		_face("it", c.global_position)
		_wait("it", FIX_S / boost, func() -> void:
			if _interruptions().crashed.has(role):
				_interruptions().host_fix(role, 0)
				host_say("it", "fixed")
			_go_home("it")))


## The phone started ringing: Dolores says who it's for.
func host_route_call(target: int) -> void:
	await get_tree().create_timer(1.8 * _scale()).timeout
	if _dist().phone_ringing:
		host_say("receptionist", "call", {"name": Net.display_name(target)})


## Somebody's coffee is on the floor. It's always Pip.
func host_spilled(at: Vector3) -> void:
	host_say("intern", "spill")
	if not auto:
		return
	_busy["intern"] = true
	_go("intern", at + Vector3(0.9, 0, 0.5), 3.0, func() -> void:
		_face("intern", at)
		_wait("intern", 5.0, func() -> void: _go_home("intern")))


# --- the visitor -----------------------------------------------------------------------------------------------

## Host: a stranger leaves an envelope at the front desk. Everyone hears which role it's for, nothing else.
func host_visitor() -> bool:
	if _visited or _visitor.is_empty() or Session.state != Session.State.INVESTIGATION:
		return false
	_visited = true
	_c_visitor.rpc(_visitor["role"])
	host_say("receptionist", "visitor", {"role": Roles.NAMES[_visitor["role"]]})
	return true


@rpc("authority", "call_local", "reliable")
func _c_visitor(role: String) -> void:
	if role != "":
		Sfx.play_at(_office().get_node("FrontDesk") as Node3D, "bell", 0.0, 30.0)
		_director().toast.emit("✉ A visitor left a sealed envelope for the %s at the front desk." % Roles.NAMES[role])
	visitor_role = role
	_envelope.visible = role != ""
	changed.emit()


# --- walking (host) -------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if npcs.is_empty() or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	var in_case := Session.state == Session.State.INVESTIGATION
	if in_case and _director().clock_paused:
		_visit_at_ms += int(round(delta * 1000))
	elif in_case and auto and not _visited and now >= _visit_at_ms:
		host_visitor()
	for id: String in _jobs.keys():
		_step(id, delta, now)
	if auto:
		_chores(now, in_case)
	_send(now)


func _step(id: String, delta: float, now: int) -> void:
	var job: Dictionary = _jobs[id]
	var n: OfficeNpc = npcs[id]
	var path: Array = job["path"]
	if not path.is_empty():
		var to: Vector3 = path[0]
		var off := to - n.target_pos
		var step: float = float(job["speed"]) * delta
		if off.length() <= step:
			n.target_pos = to
			path.pop_front()
		else:
			n.target_pos += off.normalized() * step
			n.target_yaw = atan2(-off.x, -off.z)
		if _carried and id == "janitor":
			_hold_carried()
		return
	if now < int(job["wait_ms"]):
		return
	_jobs.erase(id)
	var then: Callable = job["then"]
	if then.is_valid():
		then.call()


func _go(id: String, to: Vector3, speed: float, then: Callable = Callable()) -> void:
	_jobs[id] = {"path": find_path((npcs[id] as OfficeNpc).target_pos, to), "speed": speed / maxf(0.2, _scale()), "then": then, "wait_ms": 0}


func _wait(id: String, seconds: float, then: Callable) -> void:
	_jobs[id] = {"path": [], "speed": 0.0, "then": then, "wait_ms": Time.get_ticks_msec() + int(seconds * _scale() * 1000)}


func _go_home(id: String) -> void:
	_busy[id] = true
	_go(id, HOMES[id]["home"], OfficeNpc.WALK_SPEED, func() -> void:
		(npcs[id] as OfficeNpc).target_yaw = HOMES[id]["yaw"]
		_busy.erase(id))


func _face(id: String, at: Vector3) -> void:
	var off := at - (npcs[id] as OfficeNpc).target_pos
	if not _jobs.has(id) and Vector2(off.x, off.z).length() > 0.1:
		(npcs[id] as OfficeNpc).target_yaw = atan2(-off.x, -off.z)


## The office floor as a grid, with everything that stands on it marked. Built once, when somebody first has to walk.
func _build_grid() -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(-38, -26, 77, 53)  # x -9.5..9.5, z -6.5..6.5 in 0.25 m cells
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var space := _office().get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	q.shape = ball
	q.collision_mask = 1
	for x: int in range(-38, 39):
		for z: int in range(-26, 27):
			q.transform = Transform3D(Basis.IDENTITY, Vector3(x * CELL, 0.45, z * CELL))
			for hit: Dictionary in space.intersect_shape(q, 8):
				if hit["collider"] is StaticBody3D:
					_grid.set_point_solid(Vector2i(x, z))
					break


func _cell(at: Vector3) -> Vector2i:
	## The nearest cell somebody can stand on.
	var c := Vector2i(clampi(roundi(at.x / CELL), -38, 38), clampi(roundi(at.z / CELL), -26, 26))
	if not _grid.is_point_solid(c):
		return c
	var best := c
	var near := INF
	for x: int in range(maxi(-38, c.x - 8), mini(38, c.x + 8) + 1):
		for z: int in range(maxi(-26, c.y - 8), mini(26, c.y + 8) + 1):
			var d := Vector2(x - c.x, z - c.y).length_squared()
			if d < near and not _grid.is_point_solid(Vector2i(x, z)):
				near = d
				best = Vector2i(x, z)
	return best


func find_path(from: Vector3, to: Vector3) -> Array:
	if _grid == null:
		_build_grid()
	var out: Array = []
	for p: Vector2 in _grid.get_point_path(_cell(from), _cell(to)):
		out.append(Vector3(p.x, 0, p.y))
	# Dolores stands in the narrow gap behind her desk and homes are hand-picked, so finish exactly there.
	if not out.is_empty() and (out.back() as Vector3).distance_to(to) < 0.6:
		for id: String in HOMES:
			if to == HOMES[id]["home"]:
				out.append(to)
	return out


func is_free(at: Vector3) -> bool:
	if _grid == null:
		_build_grid()
	return not _grid.is_point_solid(Vector2i(roundi(at.x / CELL), roundi(at.z / CELL)))


## What they get up to when nobody needs them.
func _chores(now: int, in_case: bool) -> void:
	if in_case and not _busy.has("janitor"):
		if _find_puddle(now) or _find_sheet(now):
			return
	for id: String in ["janitor", "it", "intern"]:
		if _busy.has(id) or _jobs.has(id) or now < int(_wander_ms[id]):
			continue
		_wander_ms[id] = now + int(randf_range(WANDER_GAP.x, WANDER_GAP.y) * 1000) + (20000 if id == "it" else 0)
		var here: Vector3 = (npcs[id] as OfficeNpc).target_pos
		var to: Vector3 = HOMES[id]["home"]
		if here.distance_to(to) < 1.0:
			to = Vector3(randf_range(-8.0, 8.0), 0, randf_range(-3.8, 5.0))
		_go(id, to, OfficeNpc.WALK_SPEED, func() -> void:
			if randf() < 0.45 and _someone_near((npcs[id] as OfficeNpc).target_pos):
				host_say(id, "chat"))


func _someone_near(at: Vector3) -> bool:
	for n: Node in get_tree().get_nodes_in_group("players"):
		if not (n as Player).ghost and (n as Player).global_position.distance_to(at) < 4.0:
			return true
	return false


func _find_puddle(now: int) -> bool:
	var puddles: Dictionary = _interruptions().puddles
	for pid: int in puddles:
		if not _puddle_since.has(pid):
			_puddle_since[pid] = now
		if now - int(_puddle_since[pid]) >= int(PUDDLE_AGE_S * _scale() * 1000):
			host_mop_up(pid)
			return true
	return false


func host_mop_up(pid: int) -> void:
	var at: Vector3 = (_interruptions().puddles[pid] as Node3D).position
	_busy["janitor"] = true
	host_say("janitor", "spill")
	_go("janitor", at + Vector3(0, 0, 1.0), 2.0, func() -> void:
		_face("janitor", at)
		_wait("janitor", 3.0, func() -> void:
			if _interruptions().puddles.has(pid):
				_interruptions().host_mop(pid, 0, 1.0)
				host_say("janitor", "mopped")
			_go_home("janitor")))


func _find_sheet(now: int) -> bool:
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		var s := n as Sheet
		var on_floor := s.holder_id == 0 and s.global_position.y < 0.12 and absf(s.global_position.x) < 9.5 and absf(s.global_position.z) < 6.6
		if not on_floor:
			_floor_since.erase(s)
		elif not _floor_since.has(s):
			_floor_since[s] = now
		elif now - int(_floor_since[s]) >= int(SHEET_AGE_S * _scale() * 1000):
			host_fetch_sheet(s)
			return true
	return false


## The Janitor picks a sheet up off the floor and puts it on the island. He doesn't read it out.
func host_fetch_sheet(s: Sheet) -> void:
	_busy["janitor"] = true
	_floor_since.erase(s)
	_go("janitor", s.global_position, 2.0, func() -> void:
		if not is_instance_valid(s) or s.holder_id != 0:
			_go_home("janitor")
			return
		_carried = s
		s.freeze = true
		host_say("janitor", "sheet")
		_go("janitor", Vector3(randf_range(-1.0, 1.0), 0, 1.3), 2.0, func() -> void:
			if _carried:
				s.freeze = false
				_carried = null
				s.host_place(Vector3(randf_range(-0.9, 0.6), 0.955, 0.42), Vector3.UP, randf_range(-0.4, 0.4))
			_go_home("janitor")))


func _hold_carried() -> void:
	if not is_instance_valid(_carried) or _carried.holder_id != 0:
		_carried = null  # a player took it off him
		return
	var n: OfficeNpc = npcs["janitor"]
	_carried.global_transform = Transform3D(Basis(Vector3.UP, n.rotation.y), n.position + Vector3(0, 1.15, 0) + Vector3.FORWARD.rotated(Vector3.UP, n.rotation.y) * 0.35)


func _drop_carried() -> void:
	if _carried and is_instance_valid(_carried) and _carried.holder_id == 0:
		_carried.freeze = false
	_carried = null


# --- keeping every peer in step ----------------------------------------------------------------------------------------

func _send(now: int) -> void:
	if now - _sent_ms < SEND_MS:
		return
	_sent_ms = now
	for id: String in npcs:
		var n: OfficeNpc = npcs[id]
		var at := Vector3(n.target_pos.x, n.target_yaw, n.target_pos.z)
		if _sent.get(id, Vector3.INF) != at:
			_sent[id] = at
			_still[id] = false
			_c_pose.rpc(id, NetSmooth.pack(n.target_pos, Vector3(0, n.target_yaw, 0)))
		elif not _still.get(id, true):
			_still[id] = true
			_c_stand.rpc(id, NetSmooth.pack(n.target_pos, Vector3(0, n.target_yaw, 0)))


## at: NetSmooth.pack (P16-09).
@rpc("authority", "call_remote", "unreliable_ordered")
func _c_pose(id: String, at: PackedInt32Array) -> void:
	_set_pose(id, at)


## Where a walk ended. A lost packet mustn't leave someone standing a step off, so this one is reliable.
@rpc("authority", "call_remote", "reliable")
func _c_stand(id: String, at: PackedInt32Array) -> void:
	_set_pose(id, at)


func _set_pose(id: String, at: PackedInt32Array) -> void:
	if npcs.has(id):
		(npcs[id] as OfficeNpc).hear(at)


func host_sync_to(peer: int) -> void:
	if visitor_role != "":
		_c_visitor.rpc_id(peer, visitor_role)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	return {"visited": _visited and visitor_role == "", "in_s": (_visit_at_ms - Time.get_ticks_msec()) / 1000.0}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	_visited = bool(s["visited"])  # still waiting on the desk when the case was saved: the visitor comes by again
	_visit_at_ms = Time.get_ticks_msec() + int(maxf(5.0, float(s["in_s"])) * 1000)
