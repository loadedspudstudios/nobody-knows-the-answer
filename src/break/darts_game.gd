class_name DartsGame
extends BreakGame
## P18-06: simple 301 for 1 to 4 players. Take the darts to join; 3 darts a turn; first to zero (or below) wins.
## The hands holding a dart shake a little (BreakProp.sway), so timing matters more than aim.
## The host works out every hit from where the thrower stood and looked; darts never go through the physics.

const START: int = 301
const PER_TURN: int = 3
const TURN_S: float = 30.0
const MAX_PLAYERS: int = 4
const SECTORS: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## Radii in metres: the same numbers as RADII in art/scripts/props/PROP_Dartboard.py.
const BULL: float = 0.028
const OUTER_BULL: float = 0.06
const TRIPLE_IN: float = 0.235
const TRIPLE_OUT: float = 0.28
const DOUBLE_IN: float = 0.375
const DOUBLE_OUT: float = 0.42
const BOARD_R: float = 0.5
const SPEED: float = 20.0

var dart: BreakProp
var table_label: Label3D
var players: Array[Dictionary] = []  # host: [{peer, left, darts}]
var turn: int = 0
var thrown_now: int = 0
var _turn_ms: int = 0
var _give_ms: int = 0
var _stuck: Array[Node3D] = []


func id() -> String:
	return "darts"


func verb_ing() -> String:
	return "darts"


func prompt(_key: String, player: Player) -> String:
	return "" if player.is_holding() else "[E] Take the darts (301)"


func setup_dart(d: BreakProp) -> void:
	dart = d
	d.sway = 0.02
	d.thrown.connect(_on_thrown)


func _find(peer: int) -> int:
	for i: int in players.size():
		if players[i]["peer"] == peer:
			return i
	return -1


func host_use(_key: String, player: Player) -> void:
	var i := _find(player.peer_id)
	if i == -1:
		if players.size() >= MAX_PLAYERS:
			return
		players.append({"peer": player.peer_id, "left": START, "darts": 0})
		i = players.size() - 1
		if players.size() == 1:
			_begin_turn(0)
		hub.host_note(player.peer_id, "301 down to zero, 3 darts a turn. Stand behind the line and left click to throw." if i == turn else "You're in. %s is throwing." % who(players[turn]["peer"]))
		_refresh()
	if i == turn:
		_give()
	else:
		hub.host_note(player.peer_id, "Hang on, it's %s's turn." % who(players[turn]["peer"]))


func _give() -> void:
	var p := Player.find(get_tree(), players[turn]["peer"]) if turn < players.size() else null
	if p and dart.parked and thrown_now < PER_TURN and room().contains_point(p.global_position):
		dart.host_give(p)


func _begin_turn(i: int) -> void:
	turn = i
	thrown_now = 0
	_turn_ms = Time.get_ticks_msec()
	_give_ms = _turn_ms + 1300
	dart.host_park()
	if players.size() > 1:
		hub.host_note(players[turn]["peer"], "Your turn at the dartboard.")
	_refresh()


func _on_thrown(d: BreakProp, peer: int) -> void:
	var at := d.from + Vector3.UP * Player.EYE_HEIGHT
	var dir := d.aim
	d.host_park()
	if not hub.is_open() or turn >= players.size() or players[turn]["peer"] != peer:
		return
	_give_ms = Time.get_ticks_msec() + 700
	var a := room().to_local(at)
	if a.x > BreakRoom.DART_LINE_X + 0.2:
		hub.host_note(peer, "Behind the line! Have that one back.")
		return
	var hit := board_hit(a, room().global_basis.inverse() * dir)
	var s := score_at(hit) if hit != Vector2.INF else {"pts": 0, "name": "The wall"}
	var me := players[turn]
	me["darts"] += 1
	me["left"] -= int(s["pts"])
	thrown_now += 1
	var end: Vector3 = room().to_global(Vector3(BreakRoom.DART_X, BreakRoom.DART_Y + hit.y, BreakRoom.DART_Z + hit.x)) if hit != Vector2.INF else at + dir * 1.5
	_c_dart.rpc(at + dir * 0.3, end, dir, hit != Vector2.INF, "%s%s" % [s["name"], " (%d)" % s["pts"] if int(s["pts"]) > 0 else ""])
	if int(me["left"]) <= 0:
		hub.host_float(room().to_global(Vector3(BreakRoom.DART_X - 0.4, 2.3, BreakRoom.DART_Z)), "%s WINS in %d darts!" % [who(peer), me["darts"]], "fanfare")
		hub.host_score(peer, id(), me["darts"])
		_reset()
	elif thrown_now >= PER_TURN:
		_give_ms = Time.get_ticks_msec() + 1000000
		get_tree().create_timer(1.5).timeout.connect(_next_turn.bind(peer))
	_refresh()


func _next_turn(from_peer: int) -> void:
	if turn >= players.size() or players[turn]["peer"] != from_peer:
		return  # they left, or the match ended meanwhile
	_c_clear.rpc()
	_begin_turn((turn + 1) % players.size())


## Where a dart thrown from `a` along `dir` (room frame) meets the board's wall, relative to the bull:
## x to the thrower's right, y up. Vector2.INF when it isn't heading for that wall at all.
static func board_hit(a: Vector3, dir: Vector3) -> Vector2:
	if dir.x < 0.2:
		return Vector2.INF
	var t := (BreakRoom.DART_X - a.x) / dir.x
	var drop := 0.5 * 9.8 * pow(t / SPEED, 2.0)
	var h := Vector2(a.z + dir.z * t - BreakRoom.DART_Z, a.y + dir.y * t - drop - BreakRoom.DART_Y)
	return h if h.y + BreakRoom.DART_Y > 0.0 and h.y + BreakRoom.DART_Y < SideRoom.H and absf(h.x) < 2.0 else Vector2.INF


static func score_at(h: Vector2) -> Dictionary:
	var r := h.length()
	if r <= BULL:
		return {"pts": 50, "name": "BULLSEYE"}
	if r <= OUTER_BULL:
		return {"pts": 25, "name": "Outer bull"}
	if r > DOUBLE_OUT:
		return {"pts": 0, "name": "The black bit" if r <= BOARD_R else "The wall"}
	var n := SECTORS[posmod(roundi(rad_to_deg(atan2(h.x, h.y)) / 18.0), 20)]
	if r > TRIPLE_IN and r <= TRIPLE_OUT:
		return {"pts": n * 3, "name": "Triple %d" % n}
	if r > DOUBLE_IN:
		return {"pts": n * 2, "name": "Double %d" % n}
	return {"pts": n, "name": "%d" % n}


func _process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or players.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - _turn_ms > int(TURN_S * 1000.0):
		var slow: int = players[turn]["peer"]
		var p := Player.find(get_tree(), slow)
		if thrown_now == 0 or p == null or not room().contains_point(p.global_position):
			host_drop(slow)  # wandered off
		else:
			_c_clear.rpc()
			_begin_turn((turn + 1) % players.size())
	elif dart.parked and now >= _give_ms:
		_give_ms = now + 500
		_give()


func host_drop(peer: int) -> void:
	var i := _find(peer)
	if i == -1:
		return
	var was_turn := i == turn
	players.remove_at(i)
	if players.is_empty():
		_reset()
	elif was_turn:
		_c_clear.rpc()
		_begin_turn(i % players.size())
	elif i < turn:
		turn -= 1
	_refresh()


func _reset() -> void:
	players = []
	turn = 0
	thrown_now = 0
	dart.host_park()
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if players.is_empty():
			_c_clear.rpc())


func host_stop() -> void:
	_reset()
	_refresh()


func host_sync(peer: int) -> void:
	_c_table.rpc_id(peer, _table_text())


func _refresh() -> void:
	_c_table.rpc(_table_text())


func _table_text() -> String:
	if players.is_empty():
		return "301\nTake the darts\nto start"
	var lines: PackedStringArray = ["301"]
	for i: int in players.size():
		lines.append("%s%s  %d" % ["▶ " if i == turn else "", who(players[i]["peer"]).left(10), maxi(0, players[i]["left"])])
	return "\n".join(lines)


@rpc("authority", "call_local", "reliable")
func _c_table(text: String) -> void:
	if table_label:
		table_label.text = text


@rpc("authority", "call_local", "reliable")
func _c_dart(a: Vector3, b: Vector3, dir: Vector3, stuck: bool, text: String) -> void:
	var d := Toon.model("PROP_Dart", 0.006)
	add_child(d)
	d.global_position = a
	d.global_basis = Basis.looking_at(dir, Vector3.UP, true)  # needle first (+Z)
	var tip := d.global_basis.z * 0.1 + Vector3.UP * 0.035
	var tw := d.create_tween()
	tw.tween_property(d, "global_position", b - tip, a.distance_to(b) / SPEED)
	tw.tween_callback(func() -> void: hub._c_float(b + Vector3.UP * 0.25 - dir * 0.3, text, "thunk"))
	if stuck:
		_stuck.append(d)
	else:
		tw.tween_property(d, "global_position:y", 0.02, 0.3)
		tw.tween_callback(d.queue_free).set_delay(1.0)


@rpc("authority", "call_local", "reliable")
func _c_clear() -> void:
	for d: Node3D in _stuck:
		if is_instance_valid(d):
			d.queue_free()
	_stuck.clear()
