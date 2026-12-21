class_name HostPanel
extends PanelContainer
## P16-05: the host's side of the Esc menu. Who's here (kick, ban), who dropped (hand their role over once the hold
## runs out), the case-clock pause, and the front door (lock, size, password). Only the host ever sees it.

var _box: VBoxContainer
var _rows: VBoxContainer
var _clock: Button
var _lock: Button
var _sizes: Array[Button] = []
var _password: LineEdit
var _armed: String = ""  # "kick:123": the next press on the same button means it
var _shown: String = ""


func _director() -> Director:
	var o := get_tree().get_first_node_in_group("office")
	return o.get_node_or_null("Director") as Director if o else null


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PAPER
	sb.border_color = UiKit.INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)
	_box = UiKit.vbox(self, 10)
	_box.custom_minimum_size = Vector2(560, 0)
	UiKit.label("YOUR OFFICE", 24, UiKit.INK, _box)
	_rows = UiKit.vbox(_box, 6)
	_clock = _button("", func() -> void: _director().host_toggle_pause(), _box)
	_box.add_child(HSeparator.new())
	UiKit.label("FRONT DOOR", 18, UiKit.INK, _box)
	var door := UiKit.hbox(_box, 8)
	_lock = _button("", func() -> void:
		Net.locked = not Net.locked
		refresh(), door)
	UiKit.label("Players:", 16, UiKit.INK, door)
	for n: int in [2, 3, 4]:  # Rule of Three
		var b := _button(str(n), func() -> void:
			Net.max_players = n
			refresh(), door)
		b.custom_minimum_size.x = 44
		_sizes.append(b)
	var pw := UiKit.hbox(_box, 8)
	UiKit.label("Password:", 16, UiKit.INK, pw)
	_password = LineEdit.new()
	_password.placeholder_text = "none"
	_password.max_length = Net.MAX_PASSWORD_LEN
	_password.custom_minimum_size = Vector2(240, 36)
	_password.text = Net.password
	_password.text_changed.connect(func(t: String) -> void: Net.password = t.strip_edges())
	pw.add_child(_password)
	UiKit.label("Friends coming back mid-case never need the password.", 14, UiKit.INK, _box)
	Net.roster_changed.connect(refresh)
	visibility_changed.connect(func() -> void:
		_armed = ""
		refresh())
	refresh()


func _button(text: String, cb: Callable, parent: Control) -> Button:
	var b := UiKit.button(text, cb, parent)
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 16)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _signature() != _shown:
		refresh()  # the hold countdowns tick, and a pause can end by itself


func _signature() -> String:
	var d := _director()
	var parts: Array = [_armed, d.can_pause(), d.clock_paused, Session.state]
	for id: int in Net.away:
		parts.append(ceili(Net.away_left(id)))
	return str(parts)


func refresh() -> void:
	var d := _director()
	if d == null or not is_node_ready() or not Net.is_host():
		return
	_shown = _signature()
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var ids: Array = Net.players.keys()
	ids.sort()
	for id: int in ids:
		var row := _row(id, " (you)" if id == 1 else "")
		if id != 1:
			_armed_button("Kick", "kick:%d" % id, func() -> void: Net.host_kick(id, false), row)
			_armed_button("Ban", "ban:%d" % id, func() -> void: Net.host_kick(id, true), row)
	for id: int in Net.away:
		var left := Net.away_left(id)
		_row(id, "  lost connection, desk held %s" % ResumeStore.clock(ceilf(left)) if left > 0.0 else "  hasn't come back" if not Net.away[id]["gone"] else "  was sent home")
		if d.can_hand_over(id):
			var give := UiKit.hbox(_rows, 8)
			UiKit.label("    Hand their role to:", 16, UiKit.INK, give)
			for to: int in ids:
				if not (d.roles.get(to, []) as Array).is_empty():
					_button("Me" if to == 1 else Net.display_name(to), func() -> void: d.host_hand_over(id, to), give)
	_clock.visible = d.clock_paused or d.can_pause()
	_clock.text = "Start the case clock [P]" if d.clock_paused else "Pause the case clock, once per case [P]"
	_lock.text = "Unlock the office" if Net.locked else "Lock the office"
	for i: int in _sizes.size():
		_sizes[i].disabled = Net.max_players == i + 2


func _row(id: int, note: String) -> HBoxContainer:
	var row := UiKit.hbox(_rows, 8)
	var dot := ColorRect.new()
	dot.color = Palette.player_color(Net.color_index(id))
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var held: Array = _director().roles.get(id, [])
	var l := UiKit.label("%s%s%s" % [Net.display_name(id), note, "\n" + Roles.display(held) if not held.is_empty() else ""], 16, UiKit.INK, row)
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
