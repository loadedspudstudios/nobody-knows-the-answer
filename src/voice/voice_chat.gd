class_name VoiceChat
extends Node
## P2-14: proximity voice v1 using the TwoVoIP addon (Opus, MIT, addons/twovoip).
## Mic -> Opus packets -> host -> every other player. Each remote player has an AudioStreamPlayer3D
## on their head, so distance falloff (full volume within 4 m, silent past 18 m) does the proximity.
## Ghosts (late joiners, Phase 3) will hear everyone but are never relayed (design Q15).
## P17: the microphone lives in VoiceMic and follows Settings. Three talk modes (Rule of Three): open mic, hold V, or V
## switches it on and off. M mutes. Every teammate has their own volume and mute, remembered between sessions.

signal status_changed  # mute, talk mode, or the toggle key: what the HUD's voice line says
signal talking_changed(peer_id: int, talking: bool)

const FULL_VOLUME_RANGE: float = 4.0
const MAX_RANGE: float = 18.0
const TALK_HOLD_MS: int = 300
const MAX_PACKET_BYTES: int = 1500
const SILENT_DB: float = -80.0

var available: bool = false
var mic: VoiceMic  # null on test runners (no audio input) and where the addon is missing
## Counters for the autotest.
var packets_sent: int = 0
var packets_received: int = 0
var heard_from: Dictionary = {}  # peer id -> true, for tests

var _last_heard: Dictionary = {}  # peer_id -> ticks_msec
var _ghosts: Dictionary = {}  # peer_id -> true: extra mutes on top of Director.is_ghost()
## P5-03: how much quieter voices get while you stand next to a ringing phone.
const PHONE_MUFFLE_DB: float = -14.0
var muffled: bool = false


func _ready() -> void:
	available = VoiceMic.supported()
	Settings.changed.connect(_on_setting)
	Net.roster_changed.connect(_refresh_volumes)
	tree_exiting.connect(func() -> void: Audio.ducked = false)
	if not available:
		push_warning("Voice disabled: TwoVoIP native library missing for this platform.")
		return
	if DisplayServer.get_name() == "headless":
		return  # no audio input on the test runners; packet relay is still testable
	mic = VoiceMic.new()
	mic.packet.connect(send_packet)
	add_child(mic)


func _on_setting(key: String) -> void:
	if key == "people":
		_refresh_volumes()
	elif key in ["voice_mode", "mic_muted"]:
		status_changed.emit()


func status_text() -> String:
	var d := get_parent().get_node_or_null("Director") as Director
	if d and multiplayer.has_multiplayer_peer() and d.has_lost_voice(multiplayer.get_unique_id()):
		return "You've lost your voice"
	if Settings.on("mic_muted"):
		return "Mic muted  [M] unmute"
	match Settings.pick("voice_mode"):
		VoiceMic.Mode.PUSH_TO_TALK:
			return "Hold [V] to talk"
		VoiceMic.Mode.TOGGLE:
			return "Mic ON  [V] stop" if mic and mic.talk_key else "[V] Start talking"
	return "Open mic  [M] mute"


func is_talking(peer_id: int) -> bool:
	return Time.get_ticks_msec() - int(_last_heard.get(peer_id, -100000)) < TALK_HOLD_MS


func _unhandled_input(event: InputEvent) -> void:
	if not available or event.is_echo():
		return
	if event.is_action_pressed("voice_mute"):
		Settings.put("mic_muted", not Settings.on("mic_muted"))
	elif mic and event.is_action_pressed("push_to_talk"):
		if Settings.pick("voice_mode") == VoiceMic.Mode.TOGGLE:
			mic.set_talk_key(not mic.talk_key)
			status_changed.emit()
		else:
			mic.set_talk_key(true)


func _process(_delta: float) -> void:
	# Polled, so letting go of V while a text box or the settings screen has the keyboard still counts.
	if mic and mic.talk_key and Settings.pick("voice_mode") != VoiceMic.Mode.TOGGLE and not Input.is_action_pressed("push_to_talk"):
		mic.set_talk_key(false)
	_update_muffle()
	for id: int in _last_heard.keys():
		if Time.get_ticks_msec() - int(_last_heard[id]) > TALK_HOLD_MS:
			_last_heard.erase(id)
			talking_changed.emit(id, false)
	Audio.ducked = _someone_audible()


func _someone_audible() -> bool:
	## P17-08: the music steps back only for voices this player can actually hear.
	if _last_heard.is_empty() or not multiplayer.has_multiplayer_peer():
		return false
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	for id: int in _last_heard:
		var p := Player.find(get_tree(), id)
		if p and me and p != me and volume_db_for(id) > SILENT_DB and p.global_position.distance_to(me.global_position) < MAX_RANGE:
			return true
	return false


# --- P17-03: one volume per teammate -------------------------------------------------------------------

func volume_db_for(peer_id: int) -> float:
	var tag := str(Net.players.get(peer_id, {}).get("tag", ""))
	var v := Settings.person_volume(tag)
	if Settings.person_muted(tag) or v <= 0.001:
		return SILENT_DB
	return linear_to_db(v) + (PHONE_MUFFLE_DB if muffled else 0.0)


func _refresh_volumes() -> void:
	for n: Node in get_tree().get_nodes_in_group("players"):
		var v := n.get_node_or_null("Head/Voice") as AudioStreamPlayer3D
		if v:
			v.volume_db = volume_db_for((n as Player).peer_id)


func _update_muffle() -> void:
	var dist := get_parent().get_node_or_null("Distractions") as Distractions
	var me := Player.find(get_tree(), multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else null
	var now_muffled := dist != null and me != null and dist.voice_muffled_near_phone(me.global_position)
	if now_muffled == muffled:
		return
	muffled = now_muffled
	_refresh_volumes()


# --- sending ---------------------------------------------------------------------

## Public so the autotest can push packets without a microphone.
func send_packet(packet: PackedByteArray) -> void:
	if not multiplayer.has_multiplayer_peer() or packet.size() > MAX_PACKET_BYTES:
		return
	packets_sent += 1
	if TwoVoipPacket.is_control_packet(packet):
		pass
	else:
		var me := multiplayer.get_unique_id()
		if not _last_heard.has(me):
			talking_changed.emit(me, true)
		_last_heard[me] = Time.get_ticks_msec()
	if TwoVoipPacket.is_control_packet(packet):
		_up_reliable.rpc_id(1, packet)  # stream header/footer must arrive
	else:
		_up_audio.rpc_id(1, packet)


@rpc("any_peer", "call_local", "unreliable_ordered", 2)
func _up_audio(packet: PackedByteArray) -> void:
	_relay(packet, false)


@rpc("any_peer", "call_local", "reliable", 2)
func _up_reliable(packet: PackedByteArray) -> void:
	_relay(packet, true)


func _relay(packet: PackedByteArray, reliable: bool) -> void:
	if not multiplayer.is_server() or packet.size() > MAX_PACKET_BYTES:
		return
	var from := multiplayer.get_remote_sender_id()
	if from == 0:
		from = 1
	if _ghosts.has(from) or not Net.players.has(from):
		return
	var director := get_parent().get_node_or_null("Director") as Director
	if director and director.is_ghost(from):
		return  # P5-09: ghosts hear everyone, nobody hears ghosts
	if director and director.has_lost_voice(from):
		return  # P20-06
	for id: int in Net.players:
		if id == from:
			continue
		if id == 1:
			_receive(from, packet)
		elif reliable:
			_down_reliable.rpc_id(id, from, packet)
		else:
			_down_audio.rpc_id(id, from, packet)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _down_audio(from: int, packet: PackedByteArray) -> void:
	_receive(from, packet)


@rpc("authority", "call_remote", "reliable", 2)
func _down_reliable(from: int, packet: PackedByteArray) -> void:
	_receive(from, packet)


# --- receiving ---------------------------------------------------------------------

func _receive(from: int, packet: PackedByteArray) -> void:
	packets_received += 1
	heard_from[from] = true
	if not TwoVoipPacket.is_control_packet(packet):
		if not _last_heard.has(from):
			talking_changed.emit(from, true)
		_last_heard[from] = Time.get_ticks_msec()
	var speaker := _speaker_for(from)
	if speaker:
		speaker.call("receive_audio_packet", packet)


func _speaker_for(peer_id: int) -> Node:
	var p := Player.find(get_tree(), peer_id)
	if p == null or not available:
		return null
	var head := p.get_node_or_null("Head") as Node3D
	if head == null:
		return null
	var voice := head.get_node_or_null("Voice") as AudioStreamPlayer3D
	if voice == null:
		voice = AudioStreamPlayer3D.new()
		voice.name = "Voice"
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		voice.unit_size = FULL_VOLUME_RANGE
		voice.max_distance = MAX_RANGE
		voice.max_db = 6.0  # the default ceiling; a 200% teammate may use all of it
		voice.panning_strength = 0.8
		voice.volume_db = volume_db_for(peer_id)
		voice.bus = &"Voice"
		head.add_child(voice)
		var speaker := (load(VoiceMic.SPEAKER_SCENE) as PackedScene).instantiate()
		speaker.name = "Speaker"
		voice.add_child(speaker)
	return voice.get_node("Speaker")
