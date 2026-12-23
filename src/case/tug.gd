class_name Tug
extends Node
## P24-07: two players want the same sheet. Look at someone who is holding one and press [E] to grab the other end, then
## both mash [E]: whoever pulls further ends up with it. The paper is tougher than it looks and never tears.
## The host counts the pulls; everyone sees the sheet go back and forth (Sheet draws it).

signal changed

const WIN: int = 6  # pulls ahead
const SECONDS: float = 5.0  # nobody won: whoever had it keeps it
const REACH: float = 2.8
const REST_S: float = 3.0  # after a tug the same sheet is left alone for a moment

## Everyone: sheet name -> {"a": who had it, "b": who wants it, "n": pulls ahead for b (minus: for a)}.
var tugs: Dictionary = {}
var _until: Dictionary = {}  # host: sheet name -> ticks
var _rest: Dictionary = {}  # host: sheet name -> ticks


static func of(n: Node) -> Tug:
	return n.get_tree().current_scene.get_node_or_null("Tug") as Tug


func _ready() -> void:
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void:
		tugs = {}
		_until = {})


func mine(peer: int) -> bool:
	return _sheet_of(peer) != ""


func _sheet_of(peer: int) -> String:
	for sheet: String in tugs:
		if tugs[sheet]["a"] == peer or tugs[sheet]["b"] == peer:
			return sheet
	return ""


func _held(peer: int) -> Sheet:
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		if (n as Sheet).holder_id == peer and not n.is_queued_for_deletion():
			return n as Sheet
	return null


## May `peer` grab the end of what `from` is holding? (Any peer: it only decides whether the prompt shows.)
func allowed(peer: int, from: int) -> bool:
	if Session.state != Session.State.INVESTIGATION or peer == from or mine(peer) or mine(from):
		return false
	var a := Player.find(get_tree(), peer)
	var b := Player.find(get_tree(), from)
	return a != null and b != null and not a.ghost and not b.ghost and not a.is_holding() and _held(from) != null \
			and a.newest_position().distance_to(b.newest_position()) <= REACH


func prompt(peer: int) -> String:
	var t: Dictionary = tugs[_sheet_of(peer)]
	var ahead := int(t["n"]) * (1 if t["b"] == peer else -1)
	return "MASH [E]!  %s" % ("▮".repeat(clampi(WIN + ahead, 0, WIN * 2)) + "▯".repeat(clampi(WIN - ahead, 0, WIN * 2)))


@rpc("any_peer", "call_local", "reliable")
func request_pull(from: int) -> void:
	if multiplayer.is_server():
		var id := multiplayer.get_remote_sender_id()
		host_pull(1 if id == 0 else id, from)


func host_pull(peer: int, from: int) -> bool:
	var sheet := _sheet_of(peer)
	if sheet == "":
		var held := _held(from)
		if held == null or not allowed(peer, from) or Time.get_ticks_msec() < int(_rest.get(str(held.name), 0)) or _director().is_ghost(peer):
			return false
		sheet = str(held.name)
		tugs[sheet] = {"a": from, "b": peer, "n": 0}
		_until[sheet] = Time.get_ticks_msec() + int(SECONDS * 1000)
		_say(from, "%s has the other end of your paper! Mash [E]!" % Net.display_name(peer))
	else:
		var t: Dictionary = tugs[sheet]
		t["n"] = int(t["n"]) + (1 if t["b"] == peer else -1)
	if absi(int(tugs[sheet]["n"])) >= WIN:
		_finish(sheet)
	else:
		_send()
	return true


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _say(peer: int, words: String) -> void:
	if Net.players.has(peer):
		(get_parent().get_node("Investigation") as Investigation)._c_toast.rpc_id(peer, words)


func _process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or tugs.is_empty():
		return
	for sheet: String in tugs.keys():
		var t: Dictionary = tugs[sheet]
		var s := get_parent().get_node_or_null("Sheets/" + sheet) as Sheet
		var a := Player.find(get_tree(), t["a"])
		var b := Player.find(get_tree(), t["b"])
		if s == null or s.holder_id != t["a"] or a == null or b == null or a.newest_position().distance_to(b.newest_position()) > REACH + 1.0 \
				or b.is_holding():
			_drop(sheet)  # it was put down, pinned or carried off: nothing to pull at
		elif Time.get_ticks_msec() >= int(_until[sheet]):
			_finish(sheet)


func _finish(sheet: String) -> void:
	var t: Dictionary = tugs[sheet]
	var won: int = t["b"] if int(t["n"]) >= WIN else t["a"]
	var lost: int = t["a"] if won == t["b"] else t["b"]
	var s := get_parent().get_node_or_null("Sheets/" + sheet) as Sheet
	_drop(sheet)
	if s and won == t["b"]:
		s.holder_id = won
	_say(won, "It's yours. Not a scratch on it.")
	_say(lost, "%s got it. Ask nicely next time." % Net.display_name(won))


func _drop(sheet: String) -> void:
	tugs.erase(sheet)
	_until.erase(sheet)
	_rest[sheet] = Time.get_ticks_msec() + int(REST_S * 1000)
	_send()


func _send() -> void:
	var d := _director()
	for peer: int in [1] + Array(multiplayer.get_peers()):
		if not d.is_ghost(peer):  # ghosts don't see paper at all
			_c_tugs.rpc_id(peer, tugs)


@rpc("authority", "call_local", "reliable")
func _c_tugs(now: Dictionary) -> void:
	for sheet: String in now:
		var s := get_parent().get_node_or_null("Sheets/" + sheet) as Sheet
		if s:
			Sfx.play_at(s, "paper", -10.0, 8.0, randf_range(1.0, 1.3))
	tugs = now
	changed.emit()
