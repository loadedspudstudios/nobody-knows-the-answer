class_name VoiceChat
extends Node
## P2-14: proximity voice v1 using the TwoVoIP addon (Opus, MIT, addons/twovoip).
## Mic -> Opus packets -> host -> every other player. Each remote player has an AudioStreamPlayer3D
## on their head, so distance falloff (full volume within 4 m, silent past 18 m) does the proximity.
## Ghosts (late joiners, Phase 3) will hear everyone but are never relayed (design Q15).
## Three modes (Rule of Three), cycled with M: open mic (voice activated), push-to-talk (hold V), muted.

signal mode_changed(mode: int)
signal talking_changed(peer_id: int, talking: bool)

enum Mode { OPEN_MIC, PUSH_TO_TALK, MUTED }
const MODE_NAMES: Array[String] = ["Open mic", "Push-to-talk (hold V)", "Muted"]
const MIC_SCENE: String = "res://addons/twovoip/voiphelper/two_voip_mic.tscn"
const SPEAKER_SCENE: String = "res://addons/twovoip/voiphelper/two_voip_speaker.tscn"
const FULL_VOLUME_RANGE: float = 4.0
const MAX_RANGE: float = 18.0
const TALK_HOLD_MS: int = 300
const MAX_PACKET_BYTES: int = 1500

var mode: Mode = Mode.OPEN_MIC
var available: bool = false
## Counters for the autotest.
var packets_sent: int = 0
var packets_received: int = 0
var heard_from: Dictionary = {}  # peer id -> true, for tests

var _mic: Node
var _ptt: Button
var _vox: Button
var _mic_on: Button
var _last_heard: Dictionary = {}  # peer_id -> ticks_msec
var _ghosts: Dictionary = {}  # peer_id -> true: extra mutes on top of Director.is_ghost()
## P5-03: how much quieter voices get while you stand next to a ringing phone.
const PHONE_MUFFLE_DB: float = -14.0
var muffled: bool = false


func _ready() -> void:
	available = ClassDB.class_exists("TwoVoipOpusEncoder") and TwoVoip.native_version_is_compatible()
	if not available:
		push_warning("Voice disabled: TwoVoIP native library missing for this platform.")
		return
	var saved: Variant = Net.local_profile.get("voice_mode", Mode.OPEN_MIC)
	mode = clampi(int(saved), 0, 2) as Mode
	if DisplayServer.get_name() == "headless":
		return  # no audio input on the test runners; packet relay is still testable
	_start_mic()


func _start_mic() -> void:
	_mic = (load(MIC_SCENE) as PackedScene).instantiate()
	add_child(_mic)
	_mic_on = _toggle(mode != Mode.MUTED)
	_ptt = _toggle(false)
	_vox = _toggle(mode == Mode.OPEN_MIC)
	_mic.call("init_voip_mic", false, _mic_on, null, _ptt, _vox, null, _toggle(true), _toggle(true), null)
	# 48 kHz mono, 20 ms frames, 16 kbps, voice-optimized, WebRTC conditioner (denoise + AGC).
	_mic.call("set_opus_values", 48000, 20, 1, 16000, 5, true, -1, 1)
	_mic.call("set_vox_threshhold", 0.02)
	_mic.connect("transmit_audio_packet", _on_transmit)
	_mic.set_process(true)


func _toggle(on: bool) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	add_child(b)
	b.visible = false
	return b


func cycle_mode() -> void:
	set_mode(((mode + 1) % 3) as Mode)


func set_mode(m: Mode) -> void:
	mode = m
	Net.local_profile["voice_mode"] = m
	if _mic:
		_mic_on.button_pressed = m != Mode.MUTED
		_vox.button_pressed = m == Mode.OPEN_MIC
		_ptt.button_pressed = false
	var f := FileAccess.open("user://profile.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(Net.local_profile))
	mode_changed.emit(m)


func is_talking(peer_id: int) -> bool:
	return Time.get_ticks_msec() - int(_last_heard.get(peer_id, -100000)) < TALK_HOLD_MS


func _unhandled_input(event: InputEvent) -> void:
	if not available:
		return
	if event.is_action_pressed("voice_mode"):
		cycle_mode()
	elif mode == Mode.PUSH_TO_TALK and _ptt and event.is_action("push_to_talk") and not event.is_echo():
		_ptt.button_pressed = event.is_pressed()


func _process(_delta: float) -> void:
	_update_muffle()
	for id: int in _last_heard.keys():
		if Time.get_ticks_msec() - int(_last_heard[id]) > TALK_HOLD_MS:
			_last_heard.erase(id)
			talking_changed.emit(id, false)


func _update_muffle() -> void:
	var dist := get_parent().get_node_or_null("Distractions") as Distractions
	var me := Player.find(get_tree(), multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else null
	var now_muffled := dist != null and me != null and dist.voice_muffled_near_phone(me.global_position)
	if now_muffled == muffled:
		return
	muffled = now_muffled
	for n: Node in get_tree().get_nodes_in_group("players"):
		var v := n.get_node_or_null("Head/Voice") as AudioStreamPlayer3D
		if v:
			v.volume_db = PHONE_MUFFLE_DB if muffled else 0.0


# --- sending ---------------------------------------------------------------------

func _on_transmit(packet: PackedByteArray) -> void:
	send_packet(packet)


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
		voice.panning_strength = 0.8
		voice.volume_db = PHONE_MUFFLE_DB if muffled else 0.0
		head.add_child(voice)
		var speaker := (load(SPEAKER_SCENE) as PackedScene).instantiate()
		speaker.name = "Speaker"
		voice.add_child(speaker)
	return voice.get_node("Speaker")
