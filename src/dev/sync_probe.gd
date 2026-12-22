class_name SyncProbe
extends Node
## P16-09: what does everyone actually see? Driven by tools/net_smooth.py: a host, Bob and Carol, the clients behind a
## slow, leaky line. Bob walks, carries, throws, drags a card and drives a chair on a fixed timetable, while every process
## writes down where each thing is on its own screen, every frame, on the machine's shared clock. The script compares them.

const END_S: float = 24.5

var _me: String = ""
var _out: String = ""
var _t0: float = 0.0  # when the timetable starts (unix time)
var _rows: Array = []
var _marks: Dictionary = {}
var _card: String = ""
var _pointer: Vector2 = Vector2.ZERO
var _ready_peers: Dictionary = {}


func begin(args: Dictionary) -> void:
	_me = str(args.get("pid", "host"))
	_out = str(args["sync_probe"])
	process_priority = 1000  # after everything has moved
	_run.call_deferred()


func _office() -> Node:
	return get_tree().current_scene


func _staff() -> OfficeStaff:
	return _office().get_node("OfficeStaff") as OfficeStaff


func _now() -> float:
	return Time.get_unix_time_from_system() - _t0


func _at(s: float) -> void:
	while _now() < s:
		await get_tree().process_frame


func _player(n: String) -> Player:
	for id: int in Net.players:
		if str(Net.players[id]["name"]) == n:
			return Player.find(get_tree(), id)
	return null


func _mine() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _duck() -> Prop:
	return _office().get_node("Props/Duck") as Prop


func _games() -> BreakGames:
	return _office().get_node("BreakGames") as BreakGames


func _ball() -> BreakProp:
	return (_games().game("hoops") as HoopsGame).balls[0]


func _chair() -> RaceChair:
	return (_games().game("race") as RaceGame).chairs[0]


func _board() -> InvestigationBoard:
	return _office().get_node("InvestigationBoard") as InvestigationBoard


func _run() -> void:
	while _office() == null or _office().name != "Office" or _player("Bob") == null or _player("Carol") == null:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	if multiplayer.is_server():
		while _ready_peers.size() < 2:
			await get_tree().process_frame
		_begin_at.rpc(Time.get_unix_time_from_system() + 1.0)
	else:
		# On a bad line it can take seconds before a newcomer hears from the others at all. That's joining, not smoothness.
		while [_player("Bob"), _player("Carol"), _player("Host")].any(func(p: Player) -> bool: return p == null or (not p.is_local() and p._seen.is_empty())):
			await get_tree().process_frame
		_hello.rpc_id(1)
	while _t0 == 0.0:
		await get_tree().process_frame
	if _me == "host":
		_host_part()
	elif _me == "bob":
		_bob_part()
	await _at(END_S)
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"who": _me, "rows": _rows, "marks": _marks}))
	f.close()
	print("SYNCPROBE %s done, %d frames" % [_me, _rows.size()])
	await get_tree().create_timer(0.5 if _me != "host" else 1.5).timeout
	get_tree().quit()


@rpc("any_peer", "reliable")
func _hello() -> void:
	_ready_peers[multiplayer.get_remote_sender_id()] = true


@rpc("authority", "call_local", "reliable")
func _begin_at(t: float) -> void:
	_t0 = t


## Walk in a circle until `until`, starting at `from`.
func _circle(from: Vector3, until: float, turn: float = 2.6) -> void:
	var p := _mine()
	p.global_position = from
	p.forced_input = Vector2(0, -1)
	while _now() < until:
		p._yaw += turn * get_process_delta_time()
		await get_tree().process_frame
	p.forced_input = Vector2.ZERO


func _host_part() -> void:
	_board()._add_item(1, {"kind": "note", "text": "drag me", "title": "drag me"}, Vector2.ZERO)
	var staff := _staff()
	staff.auto = false
	staff._go("intern", Vector3(6.0, 0, 4.5), OfficeNpc.WALK_SPEED * staff._scale())  # --fast hurries them; undo that
	await _circle(Vector3(-3.0, 0.05, 5.0), 5.0)
	await _at(13.5)
	_ball().host_give(_player("Bob"))


func _bob_part() -> void:
	var p := _mine()
	var duck := _duck()
	await _circle(Vector3(3.5, 0.05, 5.0), 5.0)
	p.global_position = duck.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0)
	await _at(6.5)
	_marks["pickup"] = _now()
	p.ask_interact(duck)
	await _at(7.5)
	await _circle(Vector3(3.5, 0.05, 5.0), 10.0)
	p._yaw = PI / 2
	p.global_position = Vector3(3.5, 0.05, 5.0)
	await _at(10.7)
	_marks["throw"] = _now()
	p.ask_release(Vector3(-1, 0.1, 0).normalized(), true)
	await _at(13.0)
	var room := _games().room
	p.global_position = room.to_global(Vector3(0, 0.05, 0))
	p._yaw = 0.0
	await _at(14.8)
	_marks["ball"] = _now()
	p.ask_release(Vector3(0, 0.3, -1).normalized(), true)
	await _at(16.5)
	var board := _board()
	p.global_position = board.to_world(Vector2.ZERO, 1.5) * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	await _at(17.0)
	_card = board.items.keys()[0]
	while _now() < 20.0:
		var a := (_now() - 17.0) * 3.5
		_pointer = Vector2(cos(a), sin(a)) * 0.45
		board.drag_here(_card, _pointer)
		await get_tree().process_frame
	board.drop_here(_card, _pointer)
	await _at(20.4)  # reach the host before we do: it checks that we stand near the board
	var chair := _chair()
	p.global_position = chair.global_position + Vector3(0, 0.05, 0.9)
	await _at(20.8)
	p.ask_interact(chair)
	await _at(21.4)
	p.forced_input = Vector2(0, -1)
	while _now() < 24.0:
		p._yaw += 1.8 * get_process_delta_time()
		await get_tree().process_frame
	p.forced_input = Vector2.ZERO


func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(p.z, 0.0001)]


func _process(_delta: float) -> void:
	if _t0 == 0.0 or _now() < 0.0 or not is_instance_valid(_player("Bob")):
		return
	var b := _board()
	var iid: String = b.items.keys()[0] if not b.items.is_empty() else ""
	var card: Vector3 = (b._visuals[iid] as Node3D).position if iid != "" and b._visuals.has(iid) else Vector3.ZERO
	var bob := _player("Bob")
	_rows.append({"t": _now(), "bob": _v(bob.global_position), "host": _v(_player("Host").global_position), "hand": _v(bob.hold_point.global_position),
		"duck": _v(_duck().global_position), "ball": _v(_ball().global_position), "chair": _v(_chair().global_position),
		"npc": _v((_staff().npcs["intern"] as OfficeNpc).position), "card": _v(card), "pointer": [_pointer.x, _pointer.y, 0.0]})
