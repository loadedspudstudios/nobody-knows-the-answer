class_name PeoplePanel
extends PanelContainer
## P16-05: the host's side of the Esc menu. Who's here (kick, ban), who dropped (hand their role over once the hold
## runs out), the case-clock pause, and the front door (lock, size, password). Only the host sees those parts.
## P17-03/04: everybody gets the player list, with a volume, a mute and "can't hear them" for each teammate.

var _box: VBoxContainer
var _rows: VBoxContainer
var _clock: Button
var _lock: Button
var _sizes: Array[Button] = []
var _password: LineEdit
var _host_only: Array[Control] = []
var _armed: String = ""  # "kick:123": the next press on the same button means it
var _shown: String = ""


func _director() -> Director:
	var o := get_tree().get_first_node_in_group("office")
	return o.get_node_or_null("Director") as Director if o else null


func _comms() -> Comms:
	var o := get_tree().get_first_node_in_group("office")
	return o.get_node_or_null("Comms") as Comms if o else null


func _ready() -> void:
	add_theme_stylebox_override("panel", PaperKit.card_box())
	theme = PaperKit.theme()
	_box = UiKit.vbox(self, 10)
	_box.custom_minimum_size = Vector2(560, 0)
	UiKit.label("YOUR OFFICE", 34, UiKit.INK, _box)
	_rows = UiKit.vbox(_box, 6)
	_clock = _button("", func() -> void: _director().host_toggle_pause(), _box)
	_box.add_child(HSeparator.new())
	var title := UiKit.label("FRONT DOOR", 26, UiKit.INK, _box)
	var door := UiKit.hbox(_box, 8)
	_lock = _button("", func() -> void:
		Net.locked = not Net.locked
		refresh(), door)
	UiKit.label("Players:", 21, UiKit.INK, door)
	for n: int in [2, 3, 4]:  # Rule of Three
		var b := _button(str(n), func() -> void:
			Net.max_players = n
			refresh(), door)
		b.custom_minimum_size.x = 44
		_sizes.append(b)
	var pw := UiKit.hbox(_box, 8)
	UiKit.label("Password:", 21, UiKit.INK, pw)
	_password = LineEdit.new()
	_password.placeholder_text = "none"
	_password.max_length = Net.MAX_PASSWORD_LEN
	_password.custom_minimum_size = Vector2(240, 36)
	_password.text = Net.password
	_password.text_changed.connect(func(t: String) -> void: Net.password = t.strip_edges())
	pw.add_child(_password)
	var tip := UiKit.label("Friends coming back mid-case never need the password.", 18, UiKit.INK, _box)
	_host_only = [_clock, _box.get_child(3) as Control, title, door, pw, tip]
	Net.roster_changed.connect(refresh)
	visibility_changed.connect(func() -> void:
		_armed = ""
		refresh())
	refresh()


func _button(text: String, cb: Callable, parent: Control) -> Button:
	var b := UiKit.button(text, cb, parent)
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _signature() != _shown:
		refresh()  # the hold countdowns tick, and a pause can end by itself


func _signature() -> String:
	var d := _director()
	var comms := _comms()  # built after this panel, so its flags are watched here rather than through a signal
	var parts: Array = [_armed, comms.flags if comms else {}, d.can_pause(), d.clock_paused, Session.state]
	for id: int in Net.away:
		parts.append(ceili(Net.away_left(id)))
	return str(parts)


func refresh() -> void:
	var d := _director()
	if d == null or not is_node_ready() or not multiplayer.has_multiplayer_peer():
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_shown = ""  # rebuilding now would pull a slider out from under the cursor; _process tries again
		return
	_shown = _signature()
	var host := Net.is_host()
	for c: Control in _host_only:
		c.visible = host
	var me := multiplayer.get_unique_id()
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var ids: Array = Net.players.keys()
	ids.sort()
	for id: int in ids:
		var row := _row(id, " (you)" if id == me else "")
		if id != me:
			_voice_row(id)
		if host and id != 1 and str(Net.players[id]["intro"]["text"]) != "" and int(Net.players[id]["intro"]["line"]) == ComicIntro.OWN:
			_armed_button("Clear intro text", "hush:%d" % id, func() -> void: Net.host_hush(id), row)
		if host and id != 1:
			_armed_button("Kick", "kick:%d" % id, func() -> void: Net.host_kick(id, false), row)
			_armed_button("Ban", "ban:%d" % id, func() -> void: Net.host_kick(id, true), row)
	for id: int in Net.away:
		var left := Net.away_left(id)
		_row(id, "  lost connection, desk held %s" % ResumeStore.clock(ceilf(left)) if left > 0.0 else "  hasn't come back" if not Net.away[id]["gone"] else "  was sent home")
		if d.can_hand_over(id):
			var give := UiKit.hbox(_rows, 8)
			UiKit.label("    Hand their role to:", 21, UiKit.INK, give)
			for to: int in ids:
				if not (d.roles.get(to, []) as Array).is_empty():
					_button("Me" if to == 1 else Net.display_name(to), func() -> void: d.host_hand_over(id, to), give)
	if not host:
		return
	_clock.visible = d.clock_paused or d.can_pause()
	_clock.text = "Start the case clock [P]" if d.clock_paused else "Pause the case clock, once per case [P]"
	_lock.text = "Unlock the office" if Net.locked else "Lock the office"
	for i: int in _sizes.size():
		UiKit.choose(_sizes[i], Net.max_players == i + 2)


func _voice_row(id: int) -> void:
	var tag := str(Net.players[id].get("tag", ""))
	var row := UiKit.hbox(_rows, 8)
	var gap := Control.new()
	gap.custom_minimum_size.x = 14
	row.add_child(gap)
	var s := HSlider.new()
	s.max_value = Settings.MAX_PLAYER_VOLUME
	s.step = 0.05
	s.value = Settings.person_volume(tag)
	s.custom_minimum_size = Vector2(170, 26)
	s.focus_mode = Control.FOCUS_NONE
	row.add_child(s)
	var pct := UiKit.label("%d%%" % roundi(s.value * 100.0), 20, UiKit.INK, row)
	pct.custom_minimum_size.x = 48
	s.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % roundi(v * 100.0)
		Settings.set_person(tag, v, Settings.person_muted(tag)))
	_button("Unmute" if Settings.person_muted(tag) else "Mute", func() -> void:
		Settings.set_person(tag, Settings.person_volume(tag), not Settings.person_muted(tag))
		refresh(), row)
	var comms := _comms()
	var me := multiplayer.get_unique_id()
	if comms and comms.can_talk(id) and comms.can_talk(me):
		var up := me in (comms.flags.get(id, []) as Array)
		_button("I hear them now" if up else "I can't hear them", func() -> void: comms.request_flag.rpc_id(1, id, not up), row)


func _row(id: int, note: String) -> HBoxContainer:
	var row := UiKit.hbox(_rows, 8)
	var dot := ColorRect.new()
	dot.color = Palette.player_color(Net.color_index(id))
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var held: Array = _director().roles.get(id, [])
	var l := UiKit.label("%s%s%s" % [Net.display_name(id), note, "\n" + Roles.display(held) if not held.is_empty() else ""], 22, UiKit.INK, row)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func _armed_button(text: String, key: String, cb: Callable, parent: Control) -> void:
	## Two presses, so nobody is thrown out by a stray click.
	_button("Sure?" if _armed == key else text, func() -> void:
		if _armed == key:
			_armed = ""
			cb.call()
		else:
			_armed = key
		refresh(), parent)
