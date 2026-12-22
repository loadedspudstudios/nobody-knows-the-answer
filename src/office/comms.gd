class_name Comms
extends Node
## P17-04/05/06: talking without a microphone. Quick calls (3 options), typed chat, and "I can't hear you" flags.
## Every line goes through the host, which cleans it, limits how fast people can send, and refuses office ghosts during
## a case (they must not leak anything to the living, same rule as voice). Ghosts can read, just as they can hear.

signal line_added(peer_id: int, who: String, color: int, text: String)
signal flags_changed
signal refused(why: String)

const QUICK: Array[String] = ["Need help here", "Found something!", "Check the board"]  # Rule of Three
const MAX_CHARS: int = 80
const BURST: int = 5  # lines per BURST_MS
const BURST_MS: int = 5000
const FLAG_MS: int = 60000  # a "can't hear you" clears itself

var flags: Dictionary = {}  # target peer -> [peers who can't hear them] (public)

# --- host only ---
var _sent: Dictionary = {}  # peer -> [ticks of their last lines]
var _flag_until: Dictionary = {}  # [from, target] -> ticks


func _ready() -> void:
	Net.player_removed.connect(func(id: int) -> void:
		_sent.erase(id)
		for key: Array in _flag_until.keys():
			if id in key:
				_flag_until.erase(key)
		_send_flags())
	Net.player_added.connect(func(id: int) -> void:
		if multiplayer.is_server() and id != 1:
			_c_flags.rpc_id(id, flags))


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func can_talk(peer: int) -> bool:
	var d := get_parent().get_node_or_null("Director") as Director
	return Net.players.has(peer) and d != null and not d.is_ghost(peer)


static func clean(text: String) -> String:
	var out := ""
	for ch: String in text.left(MAX_CHARS * 4):
		var c := ch.unicode_at(0)
		# No control characters, and none of the invisible ones that flip or hide text.
		if c < 32 or (c >= 0x7f and c < 0xa0) or (c >= 0x200b and c <= 0x200f) or (c >= 0x2028 and c <= 0x202e) or (c >= 0x2060 and c <= 0x206f) or c == 0xfeff:
			ch = " "
		out += ch
	return out.strip_edges().left(MAX_CHARS)


# --- requests ----------------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_say(text: String) -> void:
	if multiplayer.is_server():
		host_say(_sender(), text)


@rpc("any_peer", "call_local", "reliable")
func request_quick(which: int, point: Vector3) -> void:
	if not multiplayer.is_server() or which < 0 or which >= QUICK.size():
		return
	var peer := _sender()
	if host_say(peer, QUICK[which]) and which == 0 and point.is_finite() and point.length() < 60.0:
		get_parent().show_ping.rpc(point, Net.color_index(peer), "%s needs help" % Net.display_name(peer))


@rpc("any_peer", "call_local", "reliable")
func request_flag(target: int, on: bool) -> void:
	if multiplayer.is_server():
		host_flag(_sender(), target, on)


# --- host --------------------------------------------------------------------------------------------

func host_say(peer: int, text: String) -> bool:
	if not Net.players.has(peer):
		return false
	text = clean(text)
	if text == "":
		return false
	if not can_talk(peer):
		_c_refused.rpc_id(peer, "Ghosts can listen, but the living can't hear them until the case is over.")
		return false
	var d := get_parent().get_node_or_null("Director") as Director
	if d and d.has_lost_voice(peer) and not text in QUICK:  # P20-06: quick calls are pointing and waving
		_c_refused.rpc_id(peer, "You've lost your voice. Use quick calls, request slips and the board.")
		return false
	var now := Time.get_ticks_msec()
	var recent: Array = (_sent.get(peer, []) as Array).filter(func(t: int) -> bool: return now - t < BURST_MS)
	_sent[peer] = recent
	if recent.size() >= BURST:
		_c_refused.rpc_id(peer, "Slow down a little.")
		return false
	recent.append(now)
	_c_line.rpc(peer, Net.display_name(peer), Net.color_index(peer), text)
	return true


func host_flag(from: int, target: int, on: bool) -> void:
	if from == target or not Net.players.has(target) or not can_talk(from) or not can_talk(target):
		return
	if on:
		_flag_until[[from, target]] = Time.get_ticks_msec() + FLAG_MS
	else:
		_flag_until.erase([from, target])
	_send_flags()


func _send_flags() -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var out := {}
	for key: Array in _flag_until:
		(out.get_or_add(key[1], []) as Array).append(key[0])
	if out != flags:
		_c_flags.rpc(out)


func _process(_delta: float) -> void:
	if not _flag_until.is_empty():
		var now := Time.get_ticks_msec()
		for key: Array in _flag_until.keys():
			if now > int(_flag_until[key]):
				_flag_until.erase(key)
		_send_flags()
	var voice := get_parent().get_node_or_null("Voice") as VoiceChat
	var d := get_parent().get_node_or_null("Director") as Director
	for n: Node in get_tree().get_nodes_in_group("players"):
		var p := n as Player
		p.show_icon("unheard" if flags.has(p.peer_id) or (d and d.has_lost_voice(p.peer_id)) else ("talk" if voice and voice.is_talking(p.peer_id) else ""))


# --- host -> everyone ----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_line(peer: int, who: String, color: int, text: String) -> void:
	line_added.emit(peer, who, color, text)
	var p := Player.find(get_tree(), peer)
	if p:
		p.say(text)


@rpc("authority", "call_local", "reliable")
func _c_refused(why: String) -> void:
	refused.emit(why)


@rpc("authority", "call_local", "reliable")
func _c_flags(f: Dictionary) -> void:
	flags = f
	flags_changed.emit()
