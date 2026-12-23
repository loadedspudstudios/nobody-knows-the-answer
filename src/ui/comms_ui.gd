class_name CommsUI
extends CanvasLayer
## P17-05/06: the fading chat log and its text box (Enter), and the quick-call wheel (hold C, flick the mouse, let go;
## or press 1, 2 or 3). The log sits above the station screens, and Enter works from them too, so someone without a
## microphone can keep talking while they work.
## P28-03: hold B for the same wheel with your three emotes on it. A quick tap at a teammate next to you is a high five.

const SHOW_S: float = 9.0
const FADE_S: float = 1.5
const KEEP: int = 40
const LINES_IDLE: int = 6
const LINES_OPEN: int = 10
const FLICK_PX: float = 40.0
const TAP_MS: int = 300  # shorter than this, and without a flick, B is a high five
const WHEEL_ANGLES: Array[float] = [-150.0, -90.0, -30.0]  # degrees: left, up, right

var _log: Array = []  # [{who, color, text, ms}]
var _panel: PanelContainer
var _box: VBoxContainer
var _edit: LineEdit
var _wheel: Control
var _options: Array[PanelContainer] = []
var _aim: Vector2 = Vector2.ZERO
var _wheel_key: String = "quick_call"  # the key that holds it open: "quick_call" or "emote"
var _wheel_ms: int = 0
var _took_input: bool = false  # this screen switched the player's controls off, so it switches them back on


func _comms() -> Comms:
	return get_parent().get_node("Comms") as Comms


func _me() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else null


func _ready() -> void:
	layer = 15
	_panel = UiKit.panel(Color(Look.INK, 0.72), Color(0, 0, 0, 0), 0)
	(_panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(10)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	UiKit.place(_panel, Vector2(0, 1), Vector2(16, -50), Vector2(420, 0))
	_box = UiKit.vbox(_panel, 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.minimum_size_changed.connect(func() -> void: _shrink.call_deferred())
	_edit = LineEdit.new()
	_edit.max_length = Comms.MAX_CHARS
	_edit.placeholder_text = "Say something to everyone (Enter to send, Esc to close)"
	_edit.custom_minimum_size = Vector2(400, 34)
	_edit.visible = false
	_edit.text_submitted.connect(func(t: String) -> void:
		if Comms.clean(t) != "":
			_comms().request_say.rpc_id(1, t)
		close_chat())
	_build_wheel()
	_comms().line_added.connect(func(_p: int, who: String, color: int, text: String) -> void: _add(who, color, text))
	_comms().refused.connect(func(why: String) -> void: _add("", 0, why))
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void:
		close_chat()
		_close_wheel(false))
	_refresh()


# --- chat ----------------------------------------------------------------------------------------------

func _add(who: String, color: int, text: String) -> void:
	_log.append({"who": who, "color": color, "text": text, "ms": Time.get_ticks_msec()})
	while _log.size() > KEEP:
		_log.pop_front()
	_refresh()


func _refresh() -> void:
	if _edit.get_parent():
		_edit.get_parent().remove_child(_edit)
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var now := Time.get_ticks_msec()
	var open := _edit.visible
	for ln: Dictionary in _log.slice(-(LINES_OPEN if open else LINES_IDLE)):
		if not open and now - int(ln["ms"]) > int((SHOW_S + FADE_S) * 1000):
			continue
		var l := UiKit.label(str(ln["text"]) if ln["who"] == "" else "%s: %s" % [ln["who"], ln["text"]], 16,
			Color(1, 1, 1, 0.75) if ln["who"] == "" else Palette.player_color(ln["color"]).lightened(0.35), _box)
		l.custom_minimum_size.x = 400
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_meta("ms", ln["ms"])
	_box.add_child(_edit)
	_panel.visible = open or _box.get_child_count() > 1
	_shrink.call_deferred()


func _shrink() -> void:
	## A container only grows by itself (and wrapped text asks for too much at first), so fit it from the bottom up.
	_panel.offset_top = _panel.offset_bottom - _panel.get_combined_minimum_size().y


func _process(_delta: float) -> void:
	if _edit.visible or not _panel.visible:
		return
	var now := Time.get_ticks_msec()
	var oldest := false
	for c: Node in _box.get_children():
		if c is Label:
			var age := (now - int(c.get_meta("ms"))) / 1000.0
			(c as Label).modulate.a = clampf(1.0 - (age - SHOW_S) / FADE_S, 0.0, 1.0)
			oldest = oldest or age > SHOW_S + FADE_S
	if oldest:
		_refresh()


func is_open() -> bool:
	return _edit.visible


func open_chat() -> void:
	if _edit.visible:
		return
	_close_wheel(false)
	_edit.visible = true
	_edit.text = ""
	_refresh()
	_edit.grab_focus.call_deferred()
	var p := _me()
	_took_input = p != null and p.input_enabled
	if _took_input:
		p.input_enabled = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_chat() -> void:
	if not _edit.visible:
		return
	_edit.release_focus()
	_edit.visible = false
	_refresh()
	var p := _me()
	if _took_input and p and not p.input_enabled:
		p.input_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_took_input = false


func _input(event: InputEvent) -> void:
	## Before the GUI: otherwise Enter would press whatever station button was clicked last.
	if _wheel.visible:
		_wheel_input(event)
		return
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	if _edit.visible:
		if event.is_action("pause_menu"):
			close_chat()
			get_viewport().set_input_as_handled()
		elif (event as InputEventKey).keycode == KEY_TAB:
			get_viewport().set_input_as_handled()
	elif event.is_action("chat") and not _busy():
		open_chat()
		get_viewport().set_input_as_handled()


func _busy() -> bool:
	## Someone else owns the keyboard: a text box, the Esc menu, or the evidence locker's keypad (Enter = OK).
	var f := get_viewport().gui_get_focus_owner()
	var pad := get_parent().get_node_or_null("CctvUI")
	return f is LineEdit or f is TextEdit or bool(get_parent().get_node("HUD").call("is_paused")) \
		or (pad != null and (pad.get("_pad") as Control).visible)


# --- quick-call wheel ------------------------------------------------------------------------------------

func _build_wheel() -> void:
	_wheel = Control.new()
	_wheel.set_anchors_preset(Control.PRESET_CENTER)
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.visible = false
	add_child(_wheel)
	for i: int in Comms.QUICK.size():
		var p := UiKit.panel()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(p.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(12)
		var row := UiKit.hbox(p, 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.name = "Pic"
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(52, 52)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var l := UiKit.label("", 28, UiKit.INK, row)
		l.name = "Words"
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		_wheel.add_child(p)
		var at := Vector2.from_angle(deg_to_rad(WHEEL_ANGLES[i])) * Vector2(230, 130)
		p.position = at - Vector2(110, 24)
		p.custom_minimum_size = Vector2(220, 48)
		_options.append(p)


func _fill_wheel() -> void:
	var mine: Array = AgentFile.of(multiplayer.get_unique_id())["emotes"]
	for i: int in _options.size():
		var emote := _wheel_key == "emote"
		var pic := _options[i].find_child("Pic", true, false) as TextureRect
		pic.visible = emote
		pic.texture = Icons.emote(Emotes.ICONS[mine[i]]) if emote else null
		(_options[i].find_child("Words", true, false) as Label).text = "%d  %s" % [i + 1, Emotes.LIST[mine[i]][0] if emote else Comms.QUICK[i]]
		_options[i].size = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	for key: String in ["quick_call", "emote"]:
		if not event.is_action_pressed(key) or event.is_echo():
			continue
		var p := _me()
		if p and p.input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if key == "emote" and p.ghost:
				_add("", 0, "Ghosts can't emote until the case is over. Rattle something.")
				return
			_wheel_key = key
			_wheel_ms = Time.get_ticks_msec()
			_fill_wheel()
			_wheel.visible = true
			_aim = Vector2.ZERO
			p.look_locked = true
			_light_wheel()
			get_viewport().set_input_as_handled()


func _wheel_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_aim = (_aim + (event as InputEventMouseMotion).relative).limit_length(120.0)
		_light_wheel()
	elif event.is_action_released(_wheel_key):
		_close_wheel(true)
	elif event.is_action_pressed("pause_menu"):
		_close_wheel(false)
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode in [KEY_1, KEY_2, KEY_3]:
		_aim = Vector2.from_angle(deg_to_rad(WHEEL_ANGLES[(event as InputEventKey).keycode - KEY_1])) * 100.0
		_close_wheel(true)
	elif event is InputEventKey and not (event.is_action(_wheel_key) or event.is_action("push_to_talk")):
		return  # walking keys still work
	else:
		return
	get_viewport().set_input_as_handled()


func _aimed_at() -> int:
	if _aim.length() < FLICK_PX:
		return -1
	var best := 0
	for i: int in WHEEL_ANGLES.size():
		if absf(angle_difference(_aim.angle(), deg_to_rad(WHEEL_ANGLES[i]))) < absf(angle_difference(_aim.angle(), deg_to_rad(WHEEL_ANGLES[best]))):
			best = i
	return best


func _light_wheel() -> void:
	var hot := _aimed_at()
	for i: int in _options.size():
		(_options[i].get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Look.GOLD if i == hot else UiKit.PAPER


func _close_wheel(send: bool) -> void:
	if not _wheel.visible:
		return
	_wheel.visible = false
	var p := _me()
	if p == null:
		return
	p.look_locked = false
	var which := _aimed_at()
	if _wheel_key == "emote":
		if send and which >= 0:
			Emotes.of(self).request_emote.rpc_id(1, which)
		elif send and Time.get_ticks_msec() - _wheel_ms < TAP_MS:
			var friend := p.looked_at_player()
			if friend and Emotes.of(self).near(p.peer_id, friend.peer_id):
				Emotes.of(self).request_five.rpc_id(1, friend.peer_id)
		return
	if send and which >= 0:
		var hit := p._raycast(30.0)
		_comms().request_quick.rpc_id(1, which, hit.get("position", p.global_position))
