class_name P17Test
extends Node
## Phase 17 checks inside the normal autotest: chat, quick calls, flags, per-player volume, ducking, the settings file.

var _said: Dictionary = {}  # peer -> [lines everyone saw]
var _client: Dictionary = {}  # peer -> its own report


func _office() -> Node:
	return get_tree().current_scene


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func host_run() -> Dictionary:
	var out := {}
	var comms := _office().get_node("Comms") as Comms
	comms.line_added.connect(func(p: int, _w: String, _c: int, t: String) -> void: (_said.get_or_add(p, []) as Array).append(t))
	_go.rpc()
	comms.request_say("Hello from the host")
	var clients: Array = Net.players.keys().filter(func(p: int) -> bool: return p != 1)
	var end := Time.get_ticks_msec() + 15000
	while _client.size() < clients.size() and Time.get_ticks_msec() < end:
		await _wait(0.1)
	for id: int in clients:
		var said: Array = _said.get(id, [])
		out["p17_chat_cleaned_%d" % id] = "two lines" in said and not said.any(func(t: String) -> bool: return t.contains("\n") or t.length() > Comms.MAX_CHARS or t == "")
		out["p17_quick_call_%d" % id] = Comms.QUICK[1] in said
		out["p17_chat_rate_limited_%d" % id] = said.size() == Comms.BURST
		var r: Dictionary = _client.get(id, {"no_report": false})
		for k: String in r:
			out["p17_%s_%d" % [k, id]] = r[k]
	out["p17_flag_set"] = clients.all(func(p: int) -> bool: return comms.flags.get(1, []).has(p))
	comms.host_flag(clients[0], 1, false)
	out["p17_flag_cleared"] = not (comms.flags.get(1, []) as Array).has(clients[0])
	comms._flag_until.clear()
	comms._send_flags()
	out["p17_tags_hide_ids"] = Net.players.keys().all(func(p: int) -> bool:
		var t := str(Net.players[p]["tag"])
		return t.length() == 16 and not t.contains(Net.pid_of(p)) and not JSON.stringify(Net.players[p]).contains(Net.pid_of(p)))
	out.merge(_settings_checks())
	return out


func _settings_checks() -> Dictionary:
	var out := {}
	out["p17_settings_defaults"] = Settings.DEFAULTS.keys().all(func(k: String) -> bool: return Settings.value(k) == Settings.DEFAULTS[k])
	Settings.put("music", 0.5)
	Settings.put("render_scale", 99.0)
	Settings.put("vsync", "yes please")
	Settings.put("quality", NAN)
	out["p17_settings_clamped"] = Settings.num("render_scale") == 1.0 and Settings.on("vsync") and Settings.pick("quality") == 2
	Settings.set_person("abc", 0.25, true)
	Settings.save_file()
	Settings.put("music", 0.9)
	Settings.set_person("abc", 1.0, false)
	Settings.load_file()
	out["p17_settings_survive_restart"] = is_equal_approx(Settings.num("music"), 0.5) and is_equal_approx(Settings.person_volume("abc"), 0.25) and Settings.person_muted("abc")
	var f := FileAccess.open(Settings.path, FileAccess.WRITE)
	f.store_string('{"values": {"master": "loud", "fps_cap": 77, "junk": 1}, "people": {"x": 5, "y": {"v": 900.0}}}')
	f.close()
	Settings.load_file()
	out["p17_broken_file_is_harmless"] = Settings.num("master") == 1.0 and Settings.pick("fps_cap") == 2 and Settings.person_volume("y") == Settings.MAX_PLAYER_VOLUME
	Settings.put("fps_cap", 0)
	Settings.set_background(true)
	out["p17_background_under_30_fps"] = Settings.target_fps() < 30
	Settings.put("background_throttle", false)
	out["p17_background_rest_can_be_off"] = Settings.target_fps() == 30
	Settings.set_background(false)
	var music := AudioServer.get_bus_index(&"Music")
	Settings.put("music", 0.0)
	Audio.apply_mix()
	out["p17_zero_is_silent"] = AudioServer.is_bus_mute(music)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.load_file()
	Audio.apply_mix()
	return out


@rpc("authority", "reliable")
func _go() -> void:
	var r := {}
	var comms := _office().get_node("Comms") as Comms
	var voice := _office().get_node("Voice") as VoiceChat
	var ui := _office().get_node("CommsUI") as CommsUI
	comms.request_say.rpc_id(1, "  two\nlines ")
	comms.request_say.rpc_id(1, "\u202e\u200b \n")  # nothing visible: not sent
	comms.request_quick.rpc_id(1, 1, Vector3.ZERO)
	comms.request_quick.rpc_id(1, 7, Vector3.ZERO)  # no such option
	for i: int in 6:
		comms.request_say.rpc_id(1, "x".repeat(300))
	comms.request_flag.rpc_id(1, 1, true)
	await _wait(0.8)
	r["saw_host_line"] = ui._log.any(func(l: Dictionary) -> bool: return l["text"] == "Hello from the host")
	r["told_to_slow_down"] = ui._log.any(func(l: Dictionary) -> bool: return l["who"] == "")
	r["saw_flag"] = (comms.flags.get(1, []) as Array).has(multiplayer.get_unique_id())
	# One loud friend: turn the host down, then mute them. Nobody else changes.
	var tag := str(Net.players[1]["tag"])
	Settings.set_person(tag, 0.5, false)
	var quiet := voice.volume_db_for(1)
	Settings.set_person(tag, 0.5, true)
	r["volume_per_player"] = is_equal_approx(quiet, linear_to_db(0.5)) and voice.volume_db_for(1) == VoiceChat.SILENT_DB and voice.volume_db_for(multiplayer.get_unique_id()) == 0.0
	# Music ducks for a voice you can hear, not for one you muted.
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	var host := Player.find(get_tree(), 1)
	voice._last_heard = {1: Time.get_ticks_msec() + 5000}
	var muted_ducks := voice._someone_audible()
	Settings.set_person(tag, 1.0, false)
	r["music_ducks_under_voice"] = not muted_ducks and me != null and host != null and voice._someone_audible() == (me.global_position.distance_to(host.global_position) < VoiceChat.MAX_RANGE)
	voice._last_heard = {}
	# Chat can be opened and closed without leaving the player stuck.
	var had := me.input_enabled
	key(KEY_ENTER)
	await _wait(0.1)
	var locked := not me.input_enabled and ui.is_open()
	key(KEY_ESCAPE)
	await _wait(0.1)
	locked = locked and not ui.is_open() and not bool(_office().get_node("HUD").call("is_paused"))
	r["chat_gives_controls_back"] = locked and had and me.input_enabled
	_report.rpc_id(1, r)


static func key(code: Key, down: bool = true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


@rpc("any_peer", "reliable")
func _report(r: Dictionary) -> void:
	if multiplayer.is_server():
		_client[multiplayer.get_remote_sender_id()] = r


func ghost_run() -> Dictionary:
	var comms := _office().get_node("Comms") as Comms
	var ui := _office().get_node("CommsUI") as CommsUI
	comms.request_say.rpc_id(1, "the butler did it")
	comms.request_quick.rpc_id(1, 0, Vector3.ZERO)
	comms.request_flag.rpc_id(1, 1, true)
	await _wait(1.0)
	return {"ghost_told_nobody_hears": ui._log.any(func(l: Dictionary) -> bool: return str(l["text"]).begins_with("Ghosts can listen")),
		"ghost_raised_no_flag": comms.flags.is_empty(),
		"ghost_line_seen_by_nobody": not ui._log.any(func(l: Dictionary) -> bool: return l["text"] == "the butler did it")}
