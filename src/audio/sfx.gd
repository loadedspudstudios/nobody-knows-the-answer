class_name Sfx
## P6-08 sound effects. Each name loads res://assets/audio/sfx/<name>.wav (made by tools/make_audio.py,
## or a recorded replacement with the same name). If the file is missing, a tiny runtime synth stands in.

const RATE: int = 22050
const DIR: String = "res://assets/audio/sfx/%s.wav"
const BUS: StringName = &"SFX"
static var _cache: Dictionary = {}


static func get_sound(sound_name: String) -> AudioStream:
	if not _cache.has(sound_name):
		var path := DIR % sound_name
		_cache[sound_name] = load(path) as AudioStream if ResourceLoader.exists(path) else _build(sound_name)
	return _cache[sound_name]


## Non-positional sound (UI, stingers, results). Parented to the scene root so it survives UI rebuilds.
static func play_ui(tree: SceneTree, sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer:
	if tree == null or tree.root == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = get_sound(sound_name)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.bus = _bus()
	tree.root.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


static func _bus() -> StringName:
	return BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"


static func play_at(parent: Node3D, sound_name: String, volume_db: float = 0.0, max_distance: float = 18.0, pitch: float = 1.0) -> AudioStreamPlayer3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = get_sound(sound_name)
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.pitch_scale = pitch
	p.bus = _bus()
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


static func _build(sound_name: String) -> AudioStreamWAV:
	match sound_name:
		"ring":  # two bursts of a warbling desk-phone bell
			return _wav(func(t: float) -> float:
				var on := fmod(t, 1.0) < 0.4 or (fmod(t, 1.0) > 0.5 and fmod(t, 1.0) < 0.9)
				return (sin(TAU * 880.0 * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.3) * (0.5 + 0.5 * sign(sin(TAU * 20.0 * t))) if on else 0.0, 2.0)
		"alarm":  # wailing fire alarm
			return _wav(func(t: float) -> float: return sign(sin(TAU * (600.0 + 300.0 * sin(TAU * 1.5 * t)) * t)) * 0.35, 2.0)
		"thunk":  # tack / prop hit
			return _wav(func(t: float) -> float: return sin(TAU * 140.0 * t) * exp(-t * 30.0) * 0.9 + (randf() - 0.5) * exp(-t * 60.0) * 0.4, 0.18)
		"jam":  # grinding printer
			return _wav(func(t: float) -> float: return (randf() - 0.5) * 0.6 * (0.6 + 0.4 * sin(TAU * 9.0 * t)), 0.8)
		"ding":  # jam fixed, coffee ready
			return _wav(func(t: float) -> float: return sin(TAU * 1046.0 * t) * exp(-t * 5.0) * 0.6, 0.7)
		"brew":  # hiss
			return _wav(func(t: float) -> float: return (randf() - 0.5) * 0.35 * minf(1.0, t * 4.0) * minf(1.0, (5.0 - t) * 2.0), 5.0)
		"intercom":  # two-tone chime before the Supervisor speaks
			return _wav(func(t: float) -> float: return sin(TAU * (660.0 if t < 0.25 else 523.0) * t) * 0.5 * exp(-fmod(t, 0.25) * 4.0), 0.5)
		"rattle":  # spooky furniture shake
			return _wav(func(t: float) -> float: return (randf() - 0.5) * 0.5 * absf(sin(TAU * 12.0 * t)) + sin(TAU * 90.0 * t) * 0.2, 0.9)
		"whoosh":  # ghost possess
			return _wav(func(t: float) -> float: return (randf() - 0.5) * sin(PI * t / 0.6) * 0.5, 0.6)
	return _wav(func(_t: float) -> float: return 0.0, 0.05)


static func _wav(f: Callable, seconds: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in n:
		var v := clampf(float(f.call(float(i) / RATE)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
