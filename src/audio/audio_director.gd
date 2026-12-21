extends Node
## P6-08: music and mixer. Autoload "Audio". Builds the Music and SFX buses, crossfades the two music
## loops by session state (lobby muzak in the office, tension loop during briefing and investigation,
## quiet during the reveal and results stingers) and gives every Button a click.

const LOBBY: String = "res://assets/audio/music/lobby_loop.ogg"
const TENSION: String = "res://assets/audio/music/investigation_loop.ogg"
const FADE_S: float = 1.5
const MUSIC_DB: float = -12.0
const SILENT_DB: float = -60.0
const MUSIC_BUS_DB: float = -2.0
const MUFFLED_DB: float = -6.0
const DUCK_DB: float = -10.0  # P17-08: how far the music steps back while someone talks
const DUCK_IN_S: float = 0.15
const DUCK_OUT_S: float = 0.8

var ducked: bool = false  # set by VoiceChat
var _duck: float = 0.0  # 0 = full music, 1 = ducked
var _muffled: bool = false

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _current: String = ""
var _tween: Tween


func _ready() -> void:
	_ensure_bus(&"Music", MUSIC_BUS_DB)
	_ensure_bus(&"SFX", 0.0)
	_ensure_bus(&"Voice", 0.0)
	Settings.changed.connect(func(key: String) -> void:
		if key in ["master", "music", "sfx", "voice", "output_device"]:
			apply_mix())
	apply_mix()
	for i: int in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Music"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	Session.state_changed.connect(_on_state)
	get_tree().node_added.connect(_on_node_added)


func _ensure_bus(bus_name: StringName, db: float) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")
	AudioServer.set_bus_volume_db(idx, db)


## P9-05: music sounds like it's coming through the wall while the local player is in a side room.
func set_muffled(on: bool) -> void:
	var idx := AudioServer.get_bus_index(&"Music")
	if idx < 0:
		return
	if AudioServer.get_bus_effect_count(idx) == 0:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 700.0
		AudioServer.add_bus_effect(idx, lp)
	AudioServer.set_bus_effect_enabled(idx, 0, on)
	_muffled = on
	_apply_music()


# --- P17-08: the mix -------------------------------------------------------------------------------

func apply_mix() -> void:
	for spec: Array in [[&"Master", "master"], [&"SFX", "sfx"], [&"Voice", "voice"]]:
		_set_bus(AudioServer.get_bus_index(spec[0]), Settings.num(spec[1]), 0.0)
	_apply_music()
	var out := str(Settings.value("output_device"))
	var want := out if out in AudioServer.get_output_device_list() else "Default"
	if AudioServer.output_device != want:
		AudioServer.output_device = want


func _apply_music() -> void:
	_set_bus(AudioServer.get_bus_index(&"Music"), Settings.num("music"), MUSIC_BUS_DB + (MUFFLED_DB if _muffled else 0.0) + DUCK_DB * _duck)


func _set_bus(idx: int, slider: float, base_db: float) -> void:
	AudioServer.set_bus_mute(idx, slider <= 0.001)
	AudioServer.set_bus_volume_db(idx, base_db + linear_to_db(maxf(slider * slider, 0.0001)))  # squared: even steps to the ear


func _process(delta: float) -> void:
	var goal := 1.0 if ducked else 0.0
	if _duck != goal:
		_duck = move_toward(_duck, goal, delta / (DUCK_IN_S if ducked else DUCK_OUT_S))
		_apply_music()


## Called by the office when it loads (the main menu stays quiet).
func start_office() -> void:
	_on_state(Session.state, Session.state)


func stop_music() -> void:
	play_track("")


func track_for(s: Session.State) -> String:
	match s:
		Session.State.LOBBY, Session.State.VOTE:
			return LOBBY
		Session.State.BRIEFING, Session.State.INVESTIGATION:
			return TENSION
	return ""  # REVEAL and RESULTS: the stingers and fanfares carry it


func current_track() -> String:
	return _current


func _on_state(s: Session.State, old: Session.State) -> void:
	if get_tree().get_first_node_in_group("office") == null:
		return
	if s == Session.State.LOBBY and old == Session.State.RESULTS:
		await get_tree().create_timer(1.0).timeout  # let the fanfare or trombone finish first
	play_track(track_for(Session.state))


func play_track(path: String) -> void:
	if path == _current:
		return
	_current = path
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	var old := _players[_active]
	_tween.tween_property(old, "volume_db", SILENT_DB, FADE_S)
	if path == "" or not ResourceLoader.exists(path):
		return
	_active = 1 - _active
	var p := _players[_active]
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	p.stream = stream
	p.volume_db = SILENT_DB
	p.play()
	_tween.tween_property(p, "volume_db", MUSIC_DB, FADE_S)


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("silent"):
		(n as BaseButton).pressed.connect(func() -> void: Sfx.play_ui(get_tree(), "click", -8.0, randf_range(0.95, 1.05)))
