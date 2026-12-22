class_name CctvUI
extends CanvasLayer
## Phase 12 screens (Intel only): the CCTV review console (3 feeds on one timeline, mark the frame, name the double)
## and the evidence locker keypad. Shows only what the host sent this client: footage, looks and candidate marks,
## never which mark or who is right, and never the locker code.
## P29-03: the review console runs on an old CRT (RetroScreen); the locker keypad stays a keypad.

const PLAY_SPEED: float = 2.0  # tape minutes per second

var _panel: RetroScreen
var _pad: Desk
var _view: Dictionary = {}
var _pad_view: Dictionary = {}
var _feeds: Array[CctvFeed] = []
var _timeline: Timeline
var _time_label: Label
var _who_row: HBoxContainer
var _status: Label
var _lock_label: Label
var _buttons: Array[Button] = []
var _lock_until: float = 0.0
var _pad_lock_until: float = 0.0
var _pad_entry: String = ""
var _pad_display: Label
var _pad_status: Label
var _pad_buttons: Array[Button] = []
var _playing: bool = false
var _marked: int = -1


func _cctv() -> Cctv:
	return get_parent().get_node("Cctv") as Cctv


func _ready() -> void:
	layer = 6
	_panel = RetroScreen.new()
	_panel.visible = false
	add_child(_panel)
	UiKit.fit(_panel, RetroScreen.DESIGN)
	_panel.set_app("TapeWorm Player", "D:\\TAPES\\LAST_NIGHT.VHS")
	_panel.show_tabs(false)
	_panel.add_chip("TapeWorm Player", _keep_chip).button_pressed = true
	_panel.closed.connect(close)
	_pad = Desk.make(self, Vector2(500, 700), Desk.Top.STEEL, 0.94)
	_pad.closed.connect(close)
	_cctv().view_changed.connect(_on_view)
	_cctv().keypad_changed.connect(_on_keypad)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func _keep_chip() -> void:
	(_panel.chips.get_child(0) as Button).button_pressed = true


func is_open() -> bool:
	return _panel.visible or _pad.visible


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	_pad.visible = false
	_playing = false
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "room", on)  # P14-01
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()
	elif _pad.visible and event is InputEventKey and (event as InputEventKey).pressed:
		var k := (event as InputEventKey).keycode
		if k >= KEY_0 and k <= KEY_9:
			_pad_press(str(k - KEY_0))
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			_pad_press(str(k - KEY_KP_0))
		elif k == KEY_ENTER or k == KEY_KP_ENTER:
			_pad_press("OK")
		elif k == KEY_BACKSPACE:
			_pad_press("CLR")


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _panel.visible:
		if _playing and _timeline:
			var t := _timeline.value + delta * PLAY_SPEED
			if t >= _timeline.max_value:
				t = _timeline.max_value
				_playing = false
			_timeline.set_value(t)
		var left := _lock_until - now
		if _lock_label:
			_lock_label.text = "Tape locked: %ds" % ceili(left) if left > 0.0 else ""
		for b: Button in _buttons:
			if is_instance_valid(b):
				b.disabled = left > 0.0
	if _pad.visible and _pad_status:
		var pl := _pad_lock_until - now
		for b: Button in _pad_buttons:
			if is_instance_valid(b):
				b.disabled = pl > 0.0 or bool(_pad_view.get("unlocked", false))
		if pl > 0.0:
			_pad_display.text = "LOCKED %d" % ceili(pl)
		elif _pad_display.text.begins_with("LOCKED"):
			_pad_display.text = _pad_text()


# --- review console ------------------------------------------------------------------

func _on_view(v: Dictionary) -> void:
	_view = v
	if v.is_empty():
		close()
		return
	_lock_until = Time.get_ticks_msec() / 1000.0 + float(v.get("lock_s", 0.0))
	if v.get("open", false) and not _panel.visible:
		_pad.visible = false
		_panel.visible = true
		_panel.power_on()
		_set_modal(true)
		_marked = -1
		_build()
	elif _panel.visible:
		_marked = -1
		_build()


func _build() -> void:
	_panel.clear_body()
	_buttons = []
	_feeds = []
	var v := _view
	var cc := _cctv()
	var root := UiKit.vbox(_panel.body, 9)
	UiKit.label("Somebody on this tape is in two places at once. Scrub to a ▲ mark, mark the frame, then say who.", 17, UiKit.INK, root)
	var row := UiKit.hbox(root, 10)
	var w0 := Cctv.minutes(v["window"][0])
	var w1 := Cctv.minutes(v["window"][1])
	if cc.local_time < w0 or cc.local_time > w1:
		cc.local_time = w0
	for f: Dictionary in v["feeds"]:
		var feed := CctvFeed.new()
		feed.big = true
		feed.custom_minimum_size = Vector2(364, 205)
		row.add_child(feed)
		feed.show_feed(f, v["cast"], cc.local_time)
		_feeds.append(feed)
	var tl_row := UiKit.hbox(root, 10)
	var play := RetroScreen.button("▶ Play", func() -> void: _playing = not _playing, tl_row, true)
	play.custom_minimum_size = Vector2(110, 40)
	_timeline = Timeline.new()
	_timeline.min_value = w0
	_timeline.max_value = w1
	for m: String in v["marks"]:
		_timeline.marks.append(float(Cctv.minutes(m)))
	_timeline.custom_minimum_size = Vector2(780, 54)
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl_row.add_child(_timeline)
	var clock := RetroScreen.terminal(tl_row)
	_time_label = RetroScreen.print_line(clock, "00:00", 30)
	_time_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_timeline.changed.connect(_on_time)
	_timeline.grabbed.connect(func() -> void: _playing = false)
	_timeline.set_value(cc.local_time)
	if v.get("done", false):
		var sv := RetroScreen.terminal(root)
		RetroScreen.print_line(sv, "MATCH FOUND", 30)
		RetroScreen.print_line(sv, str(v.get("last", "")), 23, Color(0.8, 1.0, 0.85))
		RetroScreen.print_line(sv, "Print the report to share it. Then try the evidence locker: someone else has the code.", 21, RetroScreen.PHOSPHOR.darkened(0.15))
		_lock_label = null
		return
	var act := UiKit.hbox(root, 12)
	var mark := RetroScreen.button("Mark this frame", _on_mark, act, true)
	mark.custom_minimum_size = Vector2(200, 44)
	_buttons.append(mark)
	_status = UiKit.label(str(v.get("last", "")), 17, Color(0.45, 0.25, 0.2) if str(v.get("last", "")) != "" else UiKit.INK, act)
	_who_row = UiKit.hbox(root, 12)
	_who_row.visible = false
	UiKit.label("Who's in two places?", 18, UiKit.INK, _who_row)
	for s: Dictionary in v["suspects"]:
		var b := RetroScreen.button("%s\n(%s)" % [s["name"], s["look"]], func() -> void:
			Sfx.play_ui(get_tree(), "click")
			_cctv().request_mark.rpc_id(1, _marked, str(s["id"])), _who_row)
		b.custom_minimum_size = Vector2(270, 56)
		b.add_theme_font_size_override("font_size", 15)
		_buttons.append(b)
	_lock_label = UiKit.label("", 18, Color(0.75, 0.2, 0.15), root)


func _on_time(t: float) -> void:
	_cctv().local_time = t
	for f: CctvFeed in _feeds:
		f.set_time(t)
	if _time_label:
		_time_label.text = Cctv.clock(t)


func _on_mark() -> void:
	## Snap to the nearest candidate mark; the host decides if it's the right one.
	var best := -1
	var bd := Cctv.MARK_SNAP_MIN
	for i: int in _timeline.marks.size():
		var d := absf(_timeline.marks[i] - _timeline.value)
		if d <= bd:
			bd = d
			best = i
	if best == -1:
		_status.text = "Nothing to mark here. Scrub to a ▲ tick first."
		_status.add_theme_color_override("font_color", UiKit.INK)
		_who_row.visible = false
		return
	Sfx.play_ui(get_tree(), "stamp")
	_marked = best
	_playing = false
	_timeline.set_value(_timeline.marks[best])
	_timeline.selected = best
	_timeline.queue_redraw()
	_status.text = "Frame %s marked at %s." % ["ABC"[best], Cctv.clock(_timeline.marks[best])]
	_status.add_theme_color_override("font_color", UiKit.INK)
	_who_row.visible = true


# --- locker keypad -------------------------------------------------------------------

func _on_keypad(v: Dictionary) -> void:
	_pad_view = v
	if v.is_empty():
		if _pad.visible:
			close()
		return
	_pad_lock_until = Time.get_ticks_msec() / 1000.0 + float(v.get("lock_s", 0.0))
	if v.get("open", false) and not _pad.visible:
		_panel.visible = false
		_pad.visible = true
		_set_modal(true)
	if _pad.visible:
		_pad_entry = ""
		_build_pad()
		if v.get("unlocked", false):
			Sfx.play_ui(get_tree(), "ding")
		elif str(v.get("last", "")).begins_with("BZZT"):
			Sfx.play_ui(get_tree(), "failed")


func _build_pad() -> void:
	_pad_buttons = []
	_pad.lay_out("EVIDENCE LOCKER")
	var open: bool = _pad_view.get("unlocked", false)
	var glass := Panel.new()
	glass.add_theme_stylebox_override("panel", RetroScreen.box(Color(0.04, 0.10, 0.07), BoardPiece.INK, 5, 8))
	glass.position = Vector2(54, 92)
	glass.size = Vector2(392, 118)
	_pad.add_child(glass)
	_pad_display = RetroScreen.print_line(glass, "OPEN" if open else "_ _ _", 92)
	_pad_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pad_display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var keys: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]
	for i: int in keys.size():
		var k := keys[i]
		var col: Color = {"CLR": Palette.COLORS["coral"], "OK": Palette.COLORS["plant"]}.get(k, BoardPiece.CARD)
		var b := PaperKit.tab(k, func() -> void: _pad_press(k), _pad, col, 42 if k.length() == 1 else 32)
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			var sb := b.get_theme_stylebox(st) as StyleBoxFlat
			sb.set_corner_radius_all(14)
			sb.border_color = BoardPiece.INK
			sb.set_border_width_all(4)
		b.position = Vector2(54 + (i % 3) * 134, 228 + (i / 3) * 90)
		b.size = Vector2(124, 80)
		_pad_buttons.append(b)
	var last := str(_pad_view.get("last", ""))
	PaperKit.make(PaperKit.Bit.STICKY, _pad, Vector2(54, 598), Vector2(392, 72), -1.0, Palette.COLORS["mustard"])
	_pad_status = PaperKit.paragraph(last if last != "" else "Somebody on the team has the code. Ask!", 28, _pad, Rect2(70, 606, 360, 60), false, 16)


func _pad_press(k: String) -> void:
	if not _pad.visible or _pad_view.get("unlocked", false) or Time.get_ticks_msec() / 1000.0 < _pad_lock_until:
		return
	Sfx.play_ui(get_tree(), "click")
	if k == "CLR":
		_pad_entry = ""
	elif k == "OK":
		if _pad_entry.length() == 3:
			_cctv().request_code.rpc_id(1, _pad_entry)
		_pad_entry = ""
	elif _pad_entry.length() < 3:
		_pad_entry += k
	_pad_display.text = _pad_text()


func _pad_text() -> String:
	var out: PackedStringArray = []
	for i: int in 3:
		out.append(_pad_entry[i] if i < _pad_entry.length() else "_")
	return " ".join(out)


## The shared timeline: drag anywhere to scrub; ▲ ticks are the 3 candidate frames (A, B, C).
class Timeline:
	extends Control
	signal changed(value: float)
	signal grabbed
	var min_value: float = 0.0
	var max_value: float = 60.0
	var value: float = 0.0
	var marks: Array[float] = []
	var selected: int = -1
	var _drag: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_value(v: float) -> void:
		value = clampf(v, min_value, max_value)
		changed.emit(value)
		queue_redraw()

	func _x(v: float) -> float:
		return 16.0 + (v - min_value) / maxf(1.0, max_value - min_value) * (size.x - 32.0)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_drag = (event as InputEventMouseButton).pressed
			if _drag:
				grabbed.emit()
				_seek((event as InputEventMouseButton).position.x)
		elif event is InputEventMouseMotion and _drag:
			_seek((event as InputEventMouseMotion).position.x)

	func _seek(px: float) -> void:
		selected = -1
		set_value(min_value + (px - 16.0) / maxf(1.0, size.x - 32.0) * (max_value - min_value))

	func _draw() -> void:
		var y := size.y * 0.42
		draw_rect(Rect2(Vector2(16, y - 4), Vector2(size.x - 32, 8)), Color(0.25, 0.28, 0.35))
		draw_rect(Rect2(Vector2(16, y - 4), Vector2(_x(value) - 16, 8)), Color(0.35, 0.55, 0.85))
		var font := ThemeDB.fallback_font
		for i: int in marks.size():
			var mx := _x(marks[i])
			var col := Color(0.95, 0.75, 0.2) if i == selected else Color(0.85, 0.3, 0.25)
			draw_colored_polygon(PackedVector2Array([Vector2(mx, y + 6), Vector2(mx - 8, y + 20), Vector2(mx + 8, y + 20)]), col)
			draw_string(font, Vector2(mx - 6, y + 38), "ABC"[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
		draw_string(font, Vector2(16, size.y - 2), Cctv.clock(min_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.3, 0.33, 0.4))
		draw_string(font, Vector2(size.x - 60, size.y - 2), Cctv.clock(max_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.3, 0.33, 0.4))
		draw_style_box(RetroScreen.box(Color(0.97, 0.96, 0.93), RetroScreen.BLUE, 2, 3), Rect2(_x(value) - 7, y - 14, 14, 28))
