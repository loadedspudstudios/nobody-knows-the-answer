class_name Emotes
extends Node
## P28-03/04/05: emotes and the high five. You ask, the host decides (no ghosts during a case, a short cooldown) and tells
## everyone; Player lays the clip over whatever the body is doing. Walking or using something ends it. Nothing here moves a
## player, touches what they hold or costs case time.

## [name, a few words for the card, clip, seconds, sounds as [seconds, name, dB, pitch]]. Only add to the end.
const LIST: Array[Array] = [
	["Wave", "Hello from over here", "Emote_Wave", 1.9, []],
	["Slow clap", "Sincerity sold separately", "Emote_Clap", 2.8, [[0.53, "clap", 0.0, 1.0], [1.32, "clap", 0.0, 0.96], [2.1, "clap", 1.0, 0.92]]],
	["Facepalm", "For the theory on the board", "Emote_Facepalm", 2.4, [[0.34, "facepalm", 0.0, 1.0]]],
	["Finger guns", "Works every time", "Emote_Guns", 1.9, [[0.48, "pew", -8.0, 1.0], [1.05, "pew", -8.0, 1.12]]],
	["Dramatic point", "It was YOU. Probably", "Emote_Point", 2.0, [[0.70, "tada", -7.0, 1.0]]],
	["Shrug", "Nobody knows the answer", "Emote_Shrug", 1.9, [[0.35, "huh", -4.0, 1.0]]],
	["Salute", "Yes, Supervisor", "Emote_Salute", 1.8, [[0.26, "heel", 0.0, 1.0]]],
	["Shocked gasp", "The butler?!", "Emote_Gasp", 2.0, [[0.05, "gasp", 0.0, 1.0]]],
	["Victory dance", "Billable by the hour", "Emote_Dance", 3.2, [[0.0, "groove", -8.0, 1.0]]],
]
const ICONS: Array[String] = ["wave", "clap", "facepalm", "guns", "point", "shrug", "salute", "gasp", "dance"]
const COOLDOWN_MS: int = 1500
const FIVE_S: float = 5.0  # how long a hand stays up
const FIVE_RANGE: float = 2.6
const FIVE_SLACK: float = 1.0  # the host sees everybody a moment late

signal five_changed

var fives: Dictionary = {}  # everyone: peer with a hand up -> the teammate it is for

# --- host only ---
var _ready_ms: Dictionary = {}  # peer -> when they may emote again
var _five_until: Dictionary = {}  # peer with a hand up -> ticks


static func of(from: Node) -> Emotes:
	var scene := from.get_tree().current_scene if from.is_inside_tree() else null
	return scene.get_node_or_null("Emotes") as Emotes if scene else null


func _ready() -> void:
	Net.player_removed.connect(func(id: int) -> void:
		_ready_ms.erase(id)
		if not Net.is_host():
			return
		for from: int in fives.keys():
			if from == id:
				_end_five(from)
			elif fives[from] == id:
				_c_left.rpc(from))
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n in [Session.State.REVEAL, Session.State.RESULTS] and Net.is_host():
			for from: int in fives.keys():
				_c_stop.rpc(from))


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


## Same rule as chat: ghosts may watch, but they can't tell the living anything during a case.
func can_emote(peer: int) -> bool:
	var comms := get_parent().get_node_or_null("Comms") as Comms
	return comms != null and comms.can_talk(peer) and not Session.state in [Session.State.REVEAL, Session.State.RESULTS]


# --- requests ------------------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_emote(slot: int) -> void:
	if multiplayer.is_server():
		host_emote(_sender(), slot)


@rpc("any_peer", "call_local", "reliable")
func request_stop() -> void:
	if multiplayer.is_server():
		var peer := _sender()
		if Net.players.has(peer):
			_c_stop.rpc(peer)


@rpc("any_peer", "call_local", "reliable")
func request_five(target: int) -> void:
	if multiplayer.is_server():
		host_five(_sender(), target)


# --- host ---------------------------------------------------------------------------------------------

func _may_start(peer: int) -> bool:
	return can_emote(peer) and Time.get_ticks_msec() >= int(_ready_ms.get(peer, 0))


func host_emote(peer: int, slot: int) -> bool:
	if slot < 0 or slot >= AgentFile.SLOTS or not _may_start(peer):
		return false
	_ready_ms[peer] = Time.get_ticks_msec() + COOLDOWN_MS
	_five_until.erase(peer)
	_c_emote.rpc(peer, int(AgentFile.of(peer)["emotes"][slot]))
	return true


func near(a: int, b: int) -> bool:
	var pa := Player.find(get_tree(), a)
	var pb := Player.find(get_tree(), b)
	return pa != null and pb != null and pa.newest_position().distance_to(pb.newest_position()) <= FIVE_RANGE + (FIVE_SLACK if multiplayer.is_server() else 0.0)


## A hand up for somebody. If theirs is already up for you, that's the high five.
func host_five(peer: int, target: int) -> bool:
	if peer == target or not can_emote(peer) or not can_emote(target) or not near(peer, target):
		return false
	if fives.get(target, 0) == peer:
		_five_until.erase(target)
		_five_until.erase(peer)
		_ready_ms[peer] = Time.get_ticks_msec() + COOLDOWN_MS
		_c_slap.rpc(target, peer)
		return true
	if not _may_start(peer):
		return false
	_ready_ms[peer] = Time.get_ticks_msec() + COOLDOWN_MS
	_five_until[peer] = Time.get_ticks_msec() + int(FIVE_S * 1000)
	_c_five.rpc(peer, target)
	return true


func _end_five(peer: int) -> void:
	_five_until.erase(peer)
	_c_stop.rpc(peer)


func _process(_delta: float) -> void:
	if _five_until.is_empty() or not Net.is_host():
		return
	for peer: int in _five_until.keys():
		if Time.get_ticks_msec() >= int(_five_until[peer]):
			_five_until.erase(peer)
			_c_left.rpc(peer)


# --- host -> everyone ------------------------------------------------------------------------------------

func _play(peer: int, clip: String, seconds: float, icon: String, sounds: Array, loops: bool = false) -> void:
	var p := Player.find(get_tree(), peer)
	if p:
		p.play_emote(clip, seconds, icon, sounds, loops)


func _lower(peer: int) -> void:
	if fives.erase(peer):
		five_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_emote(peer: int, which: int) -> void:
	_lower(peer)
	var e: Array = LIST[which]
	_play(peer, e[2], e[3], ICONS[which], e[4])


@rpc("authority", "call_local", "reliable")
func _c_stop(peer: int) -> void:
	_five_until.erase(peer)
	_lower(peer)
	var p := Player.find(get_tree(), peer)
	if p:
		p.end_emote()


@rpc("authority", "call_local", "reliable")
func _c_five(peer: int, target: int) -> void:
	fives[peer] = target
	_play(peer, "Emote_Five", FIVE_S + 1.0, "five", [[0.0, "whoosh", -10.0, 1.3]], true)
	five_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_slap(peer: int, target: int) -> void:
	_lower(peer)
	_lower(target)
	_play(peer, "Emote_Slap", 0.8, "slap", [[0.17, "highfive", 2.0, 1.0]])
	_play(target, "Emote_Slap", 0.8, "slap", [])


@rpc("authority", "call_local", "reliable")
func _c_left(peer: int) -> void:
	_lower(peer)
	_play(peer, "Emote_Hanging", 2.0, "hanging", [[0.3, "lonely", -5.0, 1.0]])
