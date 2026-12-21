class_name VoiceMic
extends Node
## P17-02: the microphone. Wraps TwoVoIP's mic helper (which expects buttons) and follows Settings: device, talk mode,
## the level where the voice opens, noise suppression, mute. VoiceChat owns one in the office; the settings screen makes
## its own when it is opened from the main menu.
## Mic test: while `testing`, the voice opens by itself, packets go only to a local speaker, and nobody else hears them.

signal packet(data: PackedByteArray)

enum Mode { OPEN_MIC, PUSH_TO_TALK, TOGGLE }
const MODE_NAMES: Array[String] = ["Open mic", "Push-to-talk", "Toggle"]
const MIC_SCENE: String = "res://addons/twovoip/voiphelper/two_voip_mic.tscn"
const SPEAKER_SCENE: String = "res://addons/twovoip/voiphelper/two_voip_speaker.tscn"
const DENOISE_LEVELS: Array[int] = [0, 2, 4]  # TwoVoipWebRTCConditioner: off, moderate, very high
const DENOISE_NAMES: Array[String] = ["Off", "Normal", "Strong"]
const FLOOR_DB: float = -60.0  # bottom of the level meter

var testing: bool = false
var talk_key: bool = false  # push-to-talk held, or toggled on

var _mic: Node
var _ptt: Button
var _vox: Button
var _mic_on: Button
var _loop: Node  # local speaker for "hear yourself"


static func supported() -> bool:
	return ClassDB.class_exists("TwoVoipOpusEncoder") and TwoVoip.native_version_is_compatible()


func _ready() -> void:
	add_to_group("voice_mic")
	_mic = (load(MIC_SCENE) as PackedScene).instantiate()
	add_child(_mic)
	_mic_on = _toggle(false)
	_ptt = _toggle(false)
	_vox = _toggle(false)
	_set_input_device()
	_mic.call("init_voip_mic", false, _mic_on, null, _ptt, _vox, null, _toggle(true), _toggle(true), null)
	# 48 kHz mono, 20 ms frames, 16 kbps, voice-optimized, WebRTC conditioner (denoise + AGC).
	_mic.call("set_opus_values", 48000, 20, 1, 16000, 5, true, -1, 1)
	_mic.connect("transmit_audio_packet", _on_packet)
	Settings.changed.connect(_on_setting)
	apply()


func _exit_tree() -> void:
	AudioServer.set_input_device_active(false)


func _toggle(pressed_now: bool) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = pressed_now
	b.visible = false
	add_child(b)
	return b


func _on_setting(key: String) -> void:
	if key == "input_device":
		_mic_on.button_pressed = false
		_set_input_device()
	if key in ["input_device", "voice_mode", "mic_muted", "vox_db", "denoise"]:
		if key == "voice_mode":
			talk_key = false
		apply()


static func _set_input_device() -> void:
	var want := str(Settings.value("input_device"))
	AudioServer.input_device = want if want in AudioServer.get_input_device_list() else "Default"  # unplugged since


func apply() -> void:
	var open := testing or Settings.pick("voice_mode") == Mode.OPEN_MIC
	_mic_on.button_pressed = testing or not Settings.on("mic_muted")
	if _vox.button_pressed != open:
		_vox.button_pressed = open
		_ptt.toggle_mode = true  # the helper turns this off without vox, and then nothing can press it from code
		_ptt.button_pressed = false
	if not open:
		_ptt.button_pressed = talk_key and not Settings.on("mic_muted")
	_mic.call("set_vox_threshhold", db_to_linear(Settings.num("vox_db")))
	_mic.call("_set_denoising_level", DENOISE_LEVELS[Settings.pick("denoise")])


func set_talk_key(down: bool) -> void:
	if talk_key != down:
		talk_key = down
		apply()


func working() -> bool:
	## False when the mic should be on but the system didn't give us one.
	return _mic_on.button_pressed


func level_db() -> float:
	return maxf(FLOOR_DB, linear_to_db(float(_mic.get("last_chunkmax")))) if _mic_on.button_pressed else FLOOR_DB


func sending() -> bool:
	return _ptt.button_pressed


func set_testing(on: bool) -> void:
	if testing == on:
		return
	# End the sentence on the side it started on, so nobody is left with half a stream.
	_ptt.button_pressed = false
	_mic.call("processtalkstreamends", false)
	testing = on
	if _loop:
		_loop.get_parent().queue_free()
		_loop = null
	if on:
		var out := AudioStreamPlayer.new()
		out.bus = &"Voice"
		add_child(out)
		_loop = (load(SPEAKER_SCENE) as PackedScene).instantiate()
		out.add_child(_loop)
	apply()


func _on_packet(data: PackedByteArray) -> void:
	if testing:
		if _loop:
			_loop.call("receive_audio_packet", data)
	else:
		packet.emit(data)
