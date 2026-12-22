extends CanvasLayer
## P4-02..P4-08: the board close-up. The camera moves to the cork; the mouse becomes your hand.
## Everything here is a request to the host; the board redraws from the host's deltas.

const PAN_X: float = 3.6
const PAN_Y: float = 0.45
const ZOOM_MIN: float = 1.3
const ZOOM_MAX: float = 4.4
const CURSOR_HZ: float = 12.0
const MOVE_HZ: float = 15.0
const TACK_GRAB: float = 0.07

var board: InvestigationBoard = null
var _cam: Camera3D
var _pan: Vector2 = Vector2.ZERO
var _dist: float = 2.6
var _hover_point: Variant = null  # Vector2 on the board, or null
var _drag_item: String = ""
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_from_tack: String = ""
var _send_cursor_t: float = 0.0
var _send_move_t: float = 0.0
var _keys: KeyStrip
var _status: Label  # P29-09: a paper label that follows the mouse
var _status_tag: PanelContainer
var _flash_until: int = 0
var _held_preview: Control
var _held_label: Label
var _line: Line2D
var _radial: Control
var _note_box: Control
var _note_edit: LineEdit
var _note_ink: Label
var _note_target: String = ""
var _note_point: Vector2 = Vector2.ZERO
var _ui: Control
var _history: Control  # P15-07: who did what, on a notepad at the board's edge


func _ready() -> void:
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_history = Control.new()
	_history.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_history)
	UiKit.fit(_history, Vector2(310, 262), 0.36, Vector2(0.008, 0.34))
	_keys = KeyStrip.new()
	_ui.add_child(_keys)
	UiKit.fit(_keys, KeyStrip.DESIGN, 0.94, Vector2(0.5, 0.995))
	_line = Line2D.new()
	_line.width = 4.0
	_line.default_color = Color(0.9, 0.2, 0.2)
	_ui.add_child(_line)
	_held_preview = Control.new()
	_held_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_held_preview)
	PaperKit.make(PaperKit.Bit.SHEET, _held_preview, Vector2.ZERO, Vector2(150, 96), 3.0)
	_held_label = PaperKit.write("", 18, _held_preview)
	_held_label.position = Vector2(12, 8)
	_held_label.size = Vector2(128, 80)
	_held_label.custom_minimum_size.x = 128
	_held_label.add_theme_constant_override("line_spacing", -4)
	_status_tag = PanelContainer.new()
	_status_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_tag.add_theme_stylebox_override("panel", RetroScreen.box(PaperKit.PAPER, PaperKit.PAPER_EDGE, 1, 1, 10, 3))
	_ui.add_child(_status_tag)
	_status = PaperKit.write("", 18, _status_tag)
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The three kinds of string, as paper tags with a piece of the string on them.
	_radial = Control.new()
	_radial.size = Vector2(230, 182)
	_ui.add_child(_radial)
	PaperKit.make(PaperKit.Bit.SHEET, _radial, Vector2.ZERO, _radial.size, 0.0)
	PaperKit.line("Which string?", 22, _radial, Vector2(16, 6))
	for i: int in InvestigationBoard.STRING_TYPES.size():
		var t := InvestigationBoard.STRING_TYPES[i]
		var b := PaperKit.tab("%s  %s" % [InvestigationBoard.STRING_GLYPH[t], InvestigationBoard.STRING_LABELS[t]], _pick_string.bind(t), _radial, Color(0.93, 0.89, 0.79), 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.position = Vector2(14, 40 + i * 44)
		b.size = Vector2(202, 36)
		var yarn := Yarn.new()
		yarn.type = t
		yarn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		yarn.position = Vector2(142, 0)
		yarn.size = Vector2(52, 36)
		b.add_child(yarn)
	# A sticky note you write straight onto. The line edit is unseen: its words are shown wrapped on the note.
	_note_box = Control.new()
	_ui.add_child(_note_box)
	UiKit.fit(_note_box, Vector2(300, 290), 0.42)
	PaperKit.make(PaperKit.Bit.STICKY, _note_box, Vector2.ZERO, Vector2(300, 270), -2.0, InvestigationBoard.STICKY)
	_note_ink = PaperKit.write("", 31, _note_box)
	_note_ink.position = Vector2(24, 50)
	_note_ink.size = Vector2(252, 170)
	_note_ink.custom_minimum_size.x = 252
	_note_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PaperKit.line("Enter: stick it on    Esc: never mind", 17, _note_box, Vector2(24, 232), false, PaperKit.PENCIL.lightened(0.2))
	_note_edit = LineEdit.new()
	_note_edit.max_length = InvestigationBoard.MAX_NOTE_CHARS
	_note_edit.position = Vector2(20, 46)
	_note_edit.size = Vector2(260, 180)
	_note_edit.modulate.a = 0.0
	_note_edit.text_changed.connect(func(_t: String) -> void: _show_ink())
	_note_edit.text_submitted.connect(_submit_note)
	_note_box.add_child(_note_edit)
	_close_overlays()
	visible = false
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n == Session.State.REVEAL or n == Session.State.BRIEFING or n == Session.State.VOTE:
			close())


func is_open() -> bool:
	return visible


func open(b: InvestigationBoard) -> void:
	board = b
	if _cam == null or not is_instance_valid(_cam):
		_cam = Camera3D.new()
		_cam.name = "BoardCamera"
		_cam.fov = 60
		_cam.near = 0.05
		board.add_child(_cam)
	_cam.current = true
	visible = true
	_drag_item = ""
	_drag_from_tack = ""
	_close_overlays()
	_set_modal(true)
	_update_camera()
	_keys.lead = _is_lead()
	_keys.queue_redraw()
	if not board.changed.is_connected(_refresh_history):
		board.changed.connect(_refresh_history)
	_refresh_history()


func close() -> void:
	if not visible:
		return
	visible = false
	_close_overlays()
	_line.clear_points()
	if board and is_instance_valid(board):
		_send_cursor(false)
	var p := _me()
	if p:
		var cam := p.get_node_or_null("Head/Camera") as Camera3D
		if cam == null:
			cam = p.find_child("Camera", true, false) as Camera3D
		if cam:
			cam.current = true
	_set_modal(false)


func _me() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _set_modal(on: bool) -> void:
	Activity.report(self, "board", on)  # P14-01
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := _me()
	if p:
		p.input_enabled = not on


func _is_lead() -> bool:
	var d := get_tree().current_scene.get_node_or_null("Director") as Director
	return d != null and Roles.LEAD in d.my_roles()


func _held_sheet() -> Sheet:
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		var s := n as Sheet
		if s.holder_id == multiplayer.get_unique_id():
			return s
	return null


func _close_overlays() -> void:
	_radial.visible = false
	_note_box.visible = false


func _update_camera() -> void:
	if board == null or _cam == null:
		return
	_cam.global_transform = Transform3D(board.global_transform.basis, board.to_world(_pan, _dist))


func _board_point(screen: Vector2) -> Variant:
	if _cam == null:
		return null
	return board.ray_to_board(_cam.project_ray_origin(screen), _cam.project_ray_normal(screen))


func _screen(p: Vector2) -> Vector2:
	return _cam.unproject_position(board.to_world(p, 0.03))


# --- input -------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or board == null:
		return
	if _note_box.visible:
		if event.is_action_pressed("pause_menu"):
			_note_box.visible = false
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("interact"):
		if _radial.visible:
			_radial.visible = false
		else:
			close()
		get_viewport().set_input_as_handled()
		return
	if _radial.visible:
		if event is InputEventMouseButton and event.is_pressed():
			_radial.visible = false
			_drag_from_tack = ""
			_line.clear_points()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var bp: Variant = _board_point(mb.position)
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					_dist = maxf(ZOOM_MIN, _dist - 0.25)
					_update_camera()
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					_dist = minf(ZOOM_MAX, _dist + 0.25)
					_update_camera()
			MOUSE_BUTTON_LEFT:
				if bp == null:
					return
				if mb.pressed:
					_left_down(bp)
				else:
					_left_up(bp, mb.position)
			MOUSE_BUTTON_RIGHT:
				if mb.pressed and bp != null:
					_right_click(bp)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := (event as InputEventKey).keycode
		var bp: Variant = _hover_point
		match k:
			KEY_N:
				if bp != null:
					_open_note(bp)
			KEY_R:
				if bp != null:
					var iid := board.item_at(bp)
					var ui := get_tree().current_scene.get_node_or_null("LobbyUI")
					if iid != "" and ui:
						ui.call("toggle_reader_data", board.items[iid]["d"])
			KEY_1, KEY_2, KEY_3:
				if bp != null:
					var iid := board.item_at(bp)
					if iid != "":
						var kind := str(board.items[iid]["d"].get("kind", ""))
						if kind == "theory":
							board.request_stamp.rpc_id(1, iid, InvestigationBoard.STAMPS[k - KEY_1])
						elif kind != "note" and str(board.items[iid]["d"].get("eid", "")) != "":
							board.request_mark.rpc_id(1, iid, InvestigationBoard.MARKS[k - KEY_1])
			KEY_U, KEY_Z:
				if k == KEY_U or (event as InputEventKey).ctrl_pressed:
					board.request_undo.rpc_id(1)
			_:
				return
		get_viewport().set_input_as_handled()


func _left_down(bp: Vector2) -> void:
	var held := _held_sheet()
	if held:
		board.request_pin.rpc_id(1, str(held.name), bp)
		return
	var iid := board.item_at(bp)
	# Grabbing a tack runs string; grabbing paper moves it.
	for other: String in board.items:
		if board.tack_point(other).distance_to(bp) <= TACK_GRAB:
			_drag_from_tack = other
			return
	if iid != "":
		_drag_item = iid
		_drag_offset = (board.items[iid]["p"] as Vector2) - bp


func _left_up(bp: Vector2, screen: Vector2) -> void:
	if _drag_item != "":
		board.request_move.rpc_id(1, _drag_item, bp + _drag_offset, true)
		_drag_item = ""
		return
	if _drag_from_tack != "":
		var target := board.item_at(bp)
		if target != "" and target != _drag_from_tack:
			_radial.set_meta("a", _drag_from_tack)
			_radial.set_meta("b", target)
			_radial.visible = true
			var room := get_viewport().get_visible_rect().size
			_radial.position = (screen + Vector2(12, -40)).clamp(Vector2.ZERO, room - _radial.size - Vector2(8, 100))
			return
		_drag_from_tack = ""
		_line.clear_points()


func _pick_string(t: String) -> void:
	board.request_string.rpc_id(1, str(_radial.get_meta("a")), str(_radial.get_meta("b")), t)
	_radial.visible = false
	_drag_from_tack = ""
	_line.clear_points()


func _right_click(bp: Vector2) -> void:
	var nid := board.note_at(bp)
	if nid != "":
		board.request_remove_note.rpc_id(1, nid)
		return
	var iid := board.item_at(bp)
	if iid != "":
		if _held_sheet() and str(board.items[iid]["d"].get("kind", "")) != "note":
			_flash("Your hands are full. Put that down first (Q).")
			return
		board.request_unpin.rpc_id(1, iid)
		return
	var sid := board.string_at(bp)
	if sid != "":
		board.request_cut.rpc_id(1, sid)


func _open_note(bp: Vector2) -> void:
	_note_point = bp
	_note_target = board.item_at(bp)
	if _note_target == "":
		_note_target = board.string_at(bp)
	_note_edit.text = ""
	_note_edit.placeholder_text = "note on this item" if _note_target.begins_with("i") else ("note on this string" if _note_target != "" else "free note card")
	_note_box.visible = true
	_show_ink()
	_note_edit.grab_focus.call_deferred()


func _show_ink() -> void:
	var empty := _note_edit.text == ""
	_note_ink.text = _note_edit.placeholder_text + "..." if empty else _note_edit.text.insert(_note_edit.caret_column, "|")
	_note_ink.modulate.a = 0.45 if empty else 1.0


func _submit_note(text: String) -> void:
	_note_box.visible = false
	if text.strip_edges() != "":
		board.request_note.rpc_id(1, _note_target, _note_point, text)


func _flash(text: String) -> void:
	_status.text = text
	_flash_until = Time.get_ticks_msec() + 2000


func _send_cursor(on: bool) -> void:
	var p: Vector2 = _hover_point if _hover_point != null else Vector2(99, 99)
	if multiplayer.is_server():
		board.host_cursor(p, on)
	else:
		board.send_cursor.rpc_id(1, p, on)


# --- per frame ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible or board == null or not is_instance_valid(board):
		return
	var pan_in := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward")) if not _note_box.visible else Vector2.ZERO
	if pan_in != Vector2.ZERO:
		_pan = Vector2(clampf(_pan.x + pan_in.x * delta * 3.0, -PAN_X, PAN_X), clampf(_pan.y + pan_in.y * delta * 1.5, -PAN_Y, PAN_Y))
		_update_camera()
	var mouse := get_viewport().get_mouse_position()
	_hover_point = _board_point(mouse)
	_send_cursor_t += delta
	if _send_cursor_t >= 1.0 / CURSOR_HZ:
		_send_cursor_t = 0.0
		_send_cursor(_hover_point != null)
	if _drag_item != "" and _hover_point != null:
		_send_move_t += delta
		if _send_move_t >= 1.0 / MOVE_HZ:
			_send_move_t = 0.0
			board.request_move.rpc_id(1, _drag_item, (_hover_point as Vector2) + _drag_offset, false)
	if _drag_from_tack != "" and board.items.has(_drag_from_tack):
		_line.clear_points()
		_line.add_point(_screen(board.tack_point(_drag_from_tack)))
		_line.add_point(mouse)
	var held := _held_sheet()
	_held_preview.visible = held != null
	if held:
		_held_label.text = "Click to pin:\n%s" % str(held.data.get("title", "")).left(28)
		_held_preview.position = mouse + Vector2(16, 16)
	if _note_box.visible:
		_show_ink()  # the caret may have moved
	_status_hover()
	_status_tag.visible = _status.text != "" and not _radial.visible and not _note_box.visible
	if _status_tag.visible:
		_status_tag.reset_size()
		var room := get_viewport().get_visible_rect().size
		_status_tag.position = (mouse + Vector2(18, 122 if held else 20)).clamp(Vector2(6, 6), room - _status_tag.size - Vector2(6, 6))


func _status_hover() -> void:
	if Time.get_ticks_msec() < _flash_until:
		return
	if _hover_point == null:
		_status.text = ""
		return
	var iid := board.item_at(_hover_point)
	if iid != "":
		var it: Dictionary = board.items[iid]
		var t := str(it["d"].get("title", "")) if str(it["d"].get("kind", "")) != "note" else "Note: " + str(it["d"].get("text", ""))
		if str(it.get("st", "")) != "":
			t += "   [%s]" % str(it["st"]).to_upper()
		if str(it.get("nm", "")) != "":
			t += "   · submitted by %s" % it["nm"]
		if str(it.get("mk", "")) != "":
			t += "   · %s by %s" % [str(it["mk"]).to_upper(), it["mby"]]
		var slot := InvestigationBoard.slot_at(it["p"])
		if slot != "":
			t += "   · in %s" % slot.to_upper()
		_status.text = t
		return
	var sid := board.string_at(_hover_point)
	if sid != "":
		var s: Dictionary = board.strings[sid]
		_status.text = "String: %s%s%s" % [InvestigationBoard.STRING_LABELS[s["t"]], "   by %s" % s["nm"] if str(s.get("nm", "")) != "" else "", "   ?! these two don't fit" if s.get("flag", false) else ""]
		return
	_status.text = ""


func _refresh_history() -> void:
	if not visible or board == null or not is_instance_valid(board):
		return
	for c: Node in _history.get_children():
		_history.remove_child(c)
		c.queue_free()
	PaperKit.make(PaperKit.Bit.SHEET, _history, Vector2(5, 14), Vector2(296, 244), -1.4, PaperKit.PAPER.darkened(0.07))
	PaperKit.make(PaperKit.Bit.SHEET, _history, Vector2(5, 12), Vector2(296, 244), 0.5)
	PaperKit.tape(_history, Vector2(108, 0), 84, -3)
	PaperKit.line("Who did what", 25, _history, Vector2(20, 24))
	var recent: Array = board.history.slice(maxi(0, board.history.size() - 6))
	if recent.is_empty():
		PaperKit.line("Nothing yet.", 18, _history, Vector2(20, 62), false, PaperKit.FAINT)
	var y := 60.0
	for e: Dictionary in recent:
		var dot := PaperKit.make(PaperKit.Bit.STICKY, _history, Vector2(18, y + 6), Vector2(11, 11), 0.0, Palette.player_color(int(e["c"])))
		dot.text = ""
		var l := PaperKit.line(str(e["t"]), 17, _history, Vector2(37, y))
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size = Vector2(252, 24)
		y += 26.0
	PaperKit.line("U: undo your last", 17, _history, Vector2(20, 224), false, PaperKit.FAINT.darkened(0.15))
	for n: Node in _history.get_children():
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## A short length of one kind of string, drawn the way it looks on the board.
class Yarn:
	extends Control
	var type: String = "linked"

	func _draw() -> void:
		var c := InvestigationBoard.STRING_COLORS[type] as Color
		if type == "linked":
			c = c.darkened(0.45)  # white string on white paper
		var pts := PackedVector2Array()
		for i: int in 9:
			pts.append(Vector2(size.x * i / 8.0, size.y / 2 + ((5.0 if i % 2 else -5.0) if type == "contradicts" else 5.0 * sin(PI * i / 8.0))))
		if type == "linked":
			for i: int in 4:
				draw_line(pts[i * 2], pts[i * 2 + 1], c, 3.5, true)
		else:
			draw_polyline(pts, c, 3.5, true)


## The house rules of the board: a strip of paper along the bottom with every key drawn as a key.
class KeyStrip:
	extends Control
	const DESIGN: Vector2 = Vector2(1240, 82)
	const ROWS: Array = [
		[["Click", "pin what you hold"], ["Drag", "move it, or drop it in WHO / HOW / WHY"], ["Drag a tack", "run string"], ["Right-click", "unpin, cut, remove"]],
		[["1", "verified"], ["2", "doubtful"], ["3", "disproven"], ["N", "sticky note"], ["R", "read"], ["U", "undo"], ["Wheel", "zoom"], ["WASD", "move along"], ["E", "step back"]]]
	var lead: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(5, 7, size.x - 6, size.y - 6), Color(0.1, 0.07, 0.04, 0.3))
		draw_rect(Rect2(0, 0, size.x, size.y), PaperKit.PAPER)
		draw_rect(Rect2(0, 0, size.x, size.y), PaperKit.PAPER_EDGE, false, 1.5)
		var hand := Fonts.hand()
		for row: int in ROWS.size():
			var items: Array = (ROWS[row] as Array).duplicate()
			if lead and row == 1:
				items.append(["1 2 3", "on a theory: open, supported, disproven"])
			var pt := 19
			var total := 0.0
			while true:  # shrink the row until it fits, then spread it out
				total = 0.0
				for it: Array in items:
					total += hand.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x + hand.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x + 26.0
				if total < size.x - 30.0 - 14.0 * (items.size() - 1) or pt <= 12:
					break
				pt -= 1
			var gap := minf(46.0, (size.x - 30.0 - total) / maxf(1.0, items.size() - 1))
			var x := (size.x - total - gap * (items.size() - 1)) / 2
			var y := 24.0 + row * 36.0
			for it: Array in items:
				var w := hand.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
				draw_style_box(RetroScreen.box(Color(0.99, 0.98, 0.95), Color(0.45, 0.42, 0.40), 2, 5), Rect2(x, y - 15, w + 16, 27))
				draw_rect(Rect2(x + 3, y + 8, w + 10, 3), Color(0.45, 0.42, 0.40, 0.35))
				draw_string(hand, Vector2(x + 8, y + 5), it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, pt, PaperKit.PENCIL)
				x += w + 22
				draw_string(hand, Vector2(x, y + 5), it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt, PaperKit.PENCIL.lightened(0.12))
				x += hand.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x + 4 + gap
