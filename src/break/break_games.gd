class_name BreakGames
extends Node
## P18-01: the Break Room's activity framework. Lobby only: everything stops, and every toy goes back in its box,
## the moment a case starts. Nothing here reads or writes case data.
## Keeps the high scores (host's agency.json) and the one shared pick-1-of-3 panel (Rule of Three).

signal scores_changed
signal asked(question: Dictionary)
signal closed
signal note(text: String, big: bool)

const KEEP: int = 8  # rows saved per game
const SHOWN: int = 3
## Order = order on the whiteboard. low: a lower score is better. fmt: how a score is written.
const GAMES: Dictionary = {
	"hoops": {"title": "PAPER HOOPS", "fmt": "%d pts", "low": false},
	"planes": {"title": "LONGEST FLIGHT", "fmt": "%.1f m", "low": false},
	"race": {"title": "FASTEST LAP", "fmt": "%.2f s", "low": true},
	"darts": {"title": "DARTS (301)", "fmt": "%d darts", "low": true},
	"coffee": {"title": "COFFEE STREAK", "fmt": "%d orders", "low": false},
	"filing": {"title": "FILING", "fmt": "%d sheets", "low": false},
	"copier": {"title": "SELFIES", "fmt": "%d copies", "low": false},
}

var room: BreakRoom
var scores: Dictionary = {}  # game id -> [{tag, name, score}], best first (public)
var tonight: Dictionary = {}  # player tag -> {name, n: number of different activities tried this session} (public)
var _tried: Dictionary = {}  # host: player tag -> {game id: true}
var _asked: Dictionary = {}  # host: peer -> {game, n, until_ms}


func _ready() -> void:
	for g: BreakGame in [HoopsGame.new(), PlanesGame.new(), RaceGame.new(), DartsGame.new(), CoffeeGame.new(), FilingGame.new(), CopierGame.new(), SnackGame.new()]:
		g.name = g.id().capitalize()
		g.hub = self
		add_child(g)
	Session.state_changed.connect(_on_state)
	Net.player_added.connect(_on_added)
	Net.player_removed.connect(func(peer: int) -> void:
		if multiplayer.is_server():
			_asked.erase(peer)
			for g: BreakGame in all():
				g.host_drop(peer))
	(_office().get_node("Director") as Director).agency_changed.connect(_load_scores, CONNECT_ONE_SHOT)


func _office() -> Node:
	return get_parent()


func all() -> Array:
	return get_children().filter(func(n: Node) -> bool: return n is BreakGame)


func game(game_id: String) -> BreakGame:
	return get_node_or_null(game_id.capitalize()) as BreakGame


## May people play right now? A vote doesn't interrupt a game; the case does.
func is_open() -> bool:
	return Session.state == Session.State.LOBBY or Session.state == Session.State.VOTE


func closed_line(what: String) -> String:
	return "No %s during work hours!" % what


func _on_state(_n: Session.State, _o: Session.State) -> void:
	if is_open():
		return
	closed.emit()
	if multiplayer.is_server():
		_asked.clear()
		for g: BreakGame in all():
			g.host_stop()


func _on_added(peer: int) -> void:
	if not multiplayer.is_server() or peer == 1:
		return
	_c_scores.rpc_id(peer, scores, tonight)
	for g: BreakGame in all():
		g.host_sync(peer)


# --- high scores ----------------------------------------------------------------------------------

func _agency() -> Agency:
	return (_office().get_node("Director") as Director)._agency


func _load_scores() -> void:
	if multiplayer.is_server() and _agency():
		_c_scores.rpc(_agency().scores, tonight)


## Host: a finished attempt. Each player keeps their best (or, with `add`, a running total). True on a new record.
func host_score(peer: int, game_id: String, value: float, add: bool = false) -> bool:
	if not multiplayer.is_server() or not is_open() or not GAMES.has(game_id) or not Net.players.has(peer):
		return false
	var who := Net.display_name(peer)
	var tag := str(Net.players[peer]["tag"])  # two people can share a name, and people rename themselves
	(_tried.get_or_add(tag, {}) as Dictionary)[game_id] = true
	tonight[tag] = {"name": who, "n": (_tried[tag] as Dictionary).size()}
	var low: bool = GAMES[game_id]["low"]
	var rows: Array = (scores.get(game_id, []) as Array).duplicate(true)
	var had_record := not rows.is_empty()
	var old_best: float = rows[0]["score"] if had_record else 0.0
	var mine: Array = rows.filter(func(r: Dictionary) -> bool: return r["tag"] == tag)
	if mine.is_empty():
		rows.append({"tag": tag, "name": who, "score": value})
	else:
		mine[0]["name"] = who
		if add:
			mine[0]["score"] += value
		elif (value < mine[0]["score"]) if low else (value > mine[0]["score"]):
			mine[0]["score"] = value
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] < b["score"] if low else a["score"] > b["score"])
	var now := scores.duplicate()
	now[game_id] = rows.slice(0, KEEP)
	var a := _agency()
	if a and now[game_id] != scores.get(game_id, []):
		a.scores = now
		a.save()
	_c_scores.rpc(now, tonight)
	var record := not add and (not had_record or ((value < old_best) if low else (value > old_best)))
	if record:
		_c_record.rpc("NEW RECORD! %s: %s, %s" % [GAMES[game_id]["title"], who, GAMES[game_id]["fmt"] % value])
	return record


@rpc("authority", "call_local", "reliable")
func _c_scores(s: Dictionary, t: Dictionary) -> void:
	scores = s
	tonight = t
	scores_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_record(text: String) -> void:
	if room:
		Sfx.play_at(room.scoreboard, "ding", 0.0, 20.0)
	note.emit(text, false)


# --- talking to one player, or to the room -----------------------------------------------------------

func host_note(peer: int, text: String, big: bool = false) -> void:
	if Net.players.has(peer):
		_c_note.rpc_id(peer, text, big)


@rpc("authority", "call_local", "reliable")
func _c_note(text: String, big: bool) -> void:
	note.emit(text, big)


## Host: floating text and a sound somewhere in the room, for everyone.
func host_float(at: Vector3, text: String, sound: String = "") -> void:
	_c_float.rpc(at, text, sound)


@rpc("authority", "call_local", "reliable")
func _c_float(at: Vector3, text: String, sound: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 48
	l.pixel_size = 0.004
	l.outline_size = 12
	l.modulate = Color(1, 1, 0.9)
	add_child(l)
	l.global_position = at
	if sound != "":
		Sfx.play_at(l, sound, -2.0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", at.y + 0.5, 2.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 2.0).set_delay(0.8)
	tw.tween_callback(l.queue_free)


# --- the pick-1-of-3 panel ----------------------------------------------------------------------------

## Host: show one player a question with at most 3 options. The answer comes back through host_answer().
func host_ask(peer: int, g: BreakGame, title: String, text: String, options: Array, seconds: float = 0.0) -> void:
	assert(options.size() <= 3)
	_asked[peer] = {"game": g.id(), "n": options.size(), "until_ms": Time.get_ticks_msec() + int(seconds * 1000) + 600 if seconds > 0.0 else 0}
	_c_ask.rpc_id(peer, {"title": title, "text": text, "options": options, "seconds": seconds})


func host_close(peer: int) -> void:
	_asked.erase(peer)
	if Net.players.has(peer):
		_c_close.rpc_id(peer)


func is_asked(peer: int, g: BreakGame) -> bool:
	return str(_asked.get(peer, {}).get("game", "")) == g.id()


@rpc("authority", "call_local", "reliable")
func _c_ask(q: Dictionary) -> void:
	asked.emit(q)


@rpc("authority", "call_local", "reliable")
func _c_close() -> void:
	closed.emit()


@rpc("any_peer", "call_local", "reliable")
func request_answer(pick: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	host_answer(1 if id == 0 else id, pick)


func host_answer(peer: int, pick: int) -> void:
	var q: Dictionary = _asked.get(peer, {})
	if q.is_empty() or not is_open() or pick >= int(q["n"]) or pick < -1:
		return
	_asked.erase(peer)
	game(q["game"]).host_answer(peer, pick)


func _process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	for peer: int in _asked.keys():
		var until := int(_asked[peer]["until_ms"])
		if until > 0 and now > until:
			host_answer(peer, -1)
