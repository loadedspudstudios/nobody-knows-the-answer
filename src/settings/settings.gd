extends Node
## P17-01: every option in one place. Autoload "Settings". Values live in user://settings.json, apply the moment they
## change, and are checked on the way in, so a hand-edited or older file can't break anything.
## Read with value("key"), change with put("key", v), listen with changed(key).
## Audio, VoiceChat/VoiceMic and Player read their own keys; the video keys are applied here (P17-07).

signal changed(key: String)

const PATH: String = "user://settings.json"
const VERSION: int = 1
const DEFAULTS: Dictionary = {
	# audio mix (0 to 1)
	"master": 1.0, "music": 1.0, "sfx": 1.0, "voice": 1.0,
	# voice
	"input_device": "Default", "output_device": "Default", "voice_mode": 0, "mic_muted": false, "vox_db": -34.0, "denoise": 1,
	# video
	"fps_cap": 1, "vsync": true, "background_throttle": true, "quality": 2, "render_scale": 1.0, "fullscreen": false, "hat_lights": true,  # P31-06
	# controls
	"mouse_sens": 1.0, "invert_y": false,
	# what other players wrote themselves (P31-08): off swaps it for the game's own lines
	"custom_text": true,
}
const RANGES: Dictionary = {
	"master": [0.0, 1.0], "music": [0.0, 1.0], "sfx": [0.0, 1.0], "voice": [0.0, 1.0], "voice_mode": [0, 2],
	"vox_db": [-60.0, -10.0], "denoise": [0, 2], "fps_cap": [0, 2], "quality": [0, 2], "render_scale": [0.5, 1.0], "mouse_sens": [0.2, 3.0],
}
const FPS_CAPS: Array[int] = [30, 60, 0]  # Rule of Three; 0 = uncapped
const BACKGROUND_FPS: int = 20  # still enough for a host's network and voice relay (the voice buffer is 0.6 s)
const MAX_PLAYER_VOLUME: float = 2.0
const MAX_REMEMBERED: int = 100

var path: String = PATH
var in_background: bool = false
var _values: Dictionary = DEFAULTS.duplicate()
var _people: Dictionary = {}  # player tag -> {"v": 0 to 2, "m": bool}, newest last (P17-03)
var _save_at_ms: int = 0


func _exit_tree() -> void:
	Fonts.finish_warming()


func _ready() -> void:
	Fonts.set_default()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--autotest") or a.begins_with("--screenshot"):
			path = "user://settings_autotest.json"  # tests start from the defaults and leave the player's file alone
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	load_file()
	_apply_video()


func value(key: String) -> Variant:
	return _values[key]


func num(key: String) -> float:
	return float(_values[key])


func pick(key: String) -> int:
	return int(_values[key])


func on(key: String) -> bool:
	return bool(_values[key])


func put(key: String, v: Variant) -> void:
	var clean: Variant = _clean(key, v)
	if clean == _values[key]:
		return
	_values[key] = clean
	_save_soon()
	if key in ["fps_cap", "vsync", "background_throttle", "quality", "render_scale", "fullscreen"]:
		_apply_video()
	changed.emit(key)


static func _clean(key: String, v: Variant) -> Variant:
	var d: Variant = DEFAULTS[key]
	if d is bool:
		return v if v is bool else d
	if d is String:
		return str(v).left(200) if v is String else d
	if not (v is float or v is int) or not is_finite(float(v)):
		return d
	var r: Array = RANGES[key]
	return clampi(int(v), r[0], r[1]) if d is int else clampf(float(v), r[0], r[1])


# --- people (P17-03): volume and mute per player, remembered between sessions ------------------------

func person_volume(tag: String) -> float:
	return float(_people.get(tag, {}).get("v", 1.0))


func person_muted(tag: String) -> bool:
	return bool(_people.get(tag, {}).get("m", false))


func set_person(tag: String, volume: float, muted: bool) -> void:
	if tag == "":
		return
	_people.erase(tag)
	volume = clampf(volume, 0.0, MAX_PLAYER_VOLUME)
	if muted or not is_equal_approx(volume, 1.0):
		_people[tag] = {"v": volume, "m": muted}
	while _people.size() > MAX_REMEMBERED:
		_people.erase(_people.keys()[0])
	_save_soon()
	changed.emit("people")


# --- file --------------------------------------------------------------------------------------------

func load_file() -> void:
	_values = DEFAULTS.duplicate()
	_people = {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary:
		var saved: Variant = (data as Dictionary).get("values", {})
		if saved is Dictionary:
			for key: String in DEFAULTS:
				if (saved as Dictionary).has(key):
					_values[key] = _clean(key, saved[key])
		var people: Variant = (data as Dictionary).get("people", {})
		if people is Dictionary:
			for tag: Variant in people:
				var p: Variant = people[tag]
				if p is Dictionary and (p.get("v") is float) and is_finite(p["v"]):
					_people[str(tag)] = {"v": clampf(p["v"], 0.0, MAX_PLAYER_VOLUME), "m": p.get("m", false) == true}
	elif path == PATH and FileAccess.file_exists("user://profile.json"):
		# Before P17 the talk mode lived in the profile (2 was "Muted").
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://profile.json"))
		if old is Dictionary and (old as Dictionary).get("voice_mode") is float:
			var m := int(old["voice_mode"])
			_values["voice_mode"] = 1 if m == 1 else 0
			_values["mic_muted"] = m == 2


func save_file() -> void:
	_save_at_ms = 0
	PlayerIdentity.write_json(path, {"version": VERSION, "values": _values, "people": _people})


func _save_soon() -> void:
	_save_at_ms = Time.get_ticks_msec() + 400  # one write per slider drag, not one per pixel


func _process(_delta: float) -> void:
	if _save_at_ms > 0 and Time.get_ticks_msec() >= _save_at_ms:
		save_file()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_EXIT_TREE:
			if _save_at_ms > 0:
				save_file()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			set_background(true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			set_background(false)


# --- video (P17-07) ----------------------------------------------------------------------------------

func set_background(away: bool) -> void:
	in_background = away
	_apply_fps()


func target_fps() -> int:
	var cap := FPS_CAPS[pick("fps_cap")]
	return BACKGROUND_FPS if in_background and on("background_throttle") else cap


func _apply_fps() -> void:
	if DisplayServer.get_name() == "headless":
		return  # test runners keep their own pace
	Engine.max_fps = target_fps()
	OS.low_processor_usage_mode = in_background and on("background_throttle")


func _apply_video() -> void:
	_apply_fps()
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on("vsync") else DisplayServer.VSYNC_DISABLED)
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != on("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on("fullscreen") else DisplayServer.WINDOW_MODE_WINDOWED)
	Quality.apply(get_tree(), pick("quality"), num("render_scale"))
