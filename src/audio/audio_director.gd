extends Node
## P6-08: music and mixer. Autoload "Audio". Builds the Music and SFX buses, crossfades the two music
## loops by session state (lobby muzak in the office, tension loop during briefing and investigation,
## quiet during the reveal and results stingers) and gives every Button a click.

const LOBBY: String = "res://assets/audio/music/lobby_loop.ogg"
const TENSION: String = "res://assets/audio/music/investigation_loop.ogg"
const FADE_S: float = 1.5
const MUSIC_DB: float = -12.0
const SILENT_DB: float = -60.0

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _current: String = ""
var _tween: Tween


func _ready() -> void:
	_ensure_bus(&"Music", -2.0)
	_ensure_bus(&"SFX", 0.0)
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
	AudioServer.set_bus_volume_db(idx, -8.0 if on else -2.0)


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
