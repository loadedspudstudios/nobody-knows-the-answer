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
var _hint: Label
var _status: Label
var _held_preview: PanelContainer
var _held_label: Label
var _line: Line2D
var _radial: PanelContainer
var _note_box: PanelContainer
var _note_edit: LineEdit
var _note_target: String = ""
var _note_point: Vector2 = Vector2.ZERO
var _ui: Control
var _history: VBoxContainer  # P15-07: who did what, at the board's edge


func _ready() -> void:
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint = UiKit.label("", 17, Color.WHITE, _ui)
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_hint, Vector2(0.5, 1.0), Vector2(-620, -118), Vector2(1240, 76))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status = UiKit.label("", 20, Color(1, 0.95, 0.6), _ui)
	_status.add_theme_constant_override("outline_size", 8)
	_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_status, Vector2(0.5, 0.0), Vector2(-500, 140), Vector2(1000, 36))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_held_preview = UiKit.panel(Color(0.98, 0.97, 0.93, 0.85))
	_held_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held_preview.custom_minimum_size = Vector2(140, 60)
	_ui.add_child(_held_preview)
	_held_label = UiKit.label("", 14, UiKit.INK, _held_preview)
	_held_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = Line2D.new()
	_line.width = 4.0
	_line.default_color = Color(0.9, 0.2, 0.2)
	_ui.add_child(_line)
	_radial = UiKit.panel(Color(0.12, 0.12, 0.14, 0.92))
	_ui.add_child(_radial)
	var rbox := UiKit.vbox(_radial, 6)
	UiKit.label("String type?", 16, Color.WHITE, rbox)
	for t: String in InvestigationBoard.STRING_TYPES:
		var b := UiKit.button("%s  %s" % [InvestigationBoard.STRING_GLYPH[t], InvestigationBoard.STRING_LABELS[t]], _pick_string.bind(t), rbox)
		b.custom_minimum_size = Vector2(170, 40)
		b.add_theme_color_override("font_color", InvestigationBoard.STRING_COLORS[t] if t != "linked" else Color.WHITE)
	_note_box = UiKit.panel(Color(1.0, 0.92, 0.45))
	_ui.add_child(_note_box)
	UiKit.place(_note_box, Vector2(0.5, 0.5), Vector2(-220, -60), Vector2(440, 120))
	var nbox := UiKit.vbox(_note_box, 8)
	UiKit.label("Sticky note (Enter to stick, Esc to cancel)", 16, UiKit.INK, nbox)
	_note_edit = LineEdit.new()
	_note_edit.max_length = InvestigationBoard.MAX_NOTE_CHARS
	_note_edit.custom_minimum_size = Vector2(400, 40)
	_note_edit.text_submitted.connect(_submit_note)
	nbox.add_child(_note_edit)
	var hp := UiKit.panel(Color(0.08, 0.07, 0.06, 0.72))
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(hp)
	UiKit.place(hp, Vector2(0.0, 0.5), Vector2(12, -150), Vector2(330, 10))
	_history = UiKit.vbox(hp, 3)
	_history.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history.custom_minimum_size = Vector2(320, 0)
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
	_hint.text = "Click: pin held sheet · Drag: move (drop into WHO / HOW / WHY) · Drag from a tack: run string · Right-click: unpin / cut / remove\nN: sticky note · R: read · 1 Verified · 2 Doubtful · 3 Disproven (again: unmark) · U: undo your last · Wheel: zoom · WASD: pan · E/Esc: back"
	if _is_lead():
		_hint.text += "\nTheory cards (Lead): 1 Open, 2 Supported, 3 Disproven"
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
			_radial.reset_size()
			_radial.position = screen + Vector2(12, -40)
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
	_note_edit.grab_focus.call_deferred()


func _submit_note(text: String) -> void:
	_note_box.visible = false
	if text.strip_edges() != "":
		board.request_note.rpc_id(1, _note_target, _note_point, text)


func _flash(text: String) -> void:
	_status.text = text
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func() -> void: _status.text = "")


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
	_status_hover()


func _status_hover() -> void:
	if _status.text.begins_with("Your hands") or _hover_point == null:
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
	var head := UiKit.label("Board history (U: undo your last)", 14, Color(0.85, 0.85, 0.8), _history)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	var recent: Array = board.history.slice(maxi(0, board.history.size() - 6))
	if recent.is_empty():
		UiKit.label("Nothing yet.", 13, Color(0.7, 0.7, 0.7), _history)
	for e: Dictionary in recent:
		var l := UiKit.label(str(e["t"]).left(48), 13, Palette.player_color(int(e["c"])), _history)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	var hp := _history.get_parent() as Control
	UiKit.place(hp, Vector2(0.0, 0.5), Vector2(12, -150), Vector2(340, 26 + 20 * _history.get_child_count()))
