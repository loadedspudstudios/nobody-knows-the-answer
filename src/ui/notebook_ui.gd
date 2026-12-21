class_name NotebookUI
extends CanvasLayer
## P15-06: the pocket notebook (N during a case). Private lines live only on this player's machine; nothing is
## sent until they press "Post to board", which turns that line into a sticky with their name on it.
## The notebook empties when the case ends.

const MAX_LINES: int = 12

var lines: Array[String] = []
var _panel: PanelContainer
var _list: VBoxContainer
var _edit: LineEdit


func _ready() -> void:
	layer = 3
	_panel = UiKit.panel(Color(0.97, 0.95, 0.86, 0.97), UiKit.INK, 3)
	_panel.visible = false
	add_child(_panel)
	UiKit.place(_panel, Vector2(0, 1), Vector2(16, -300), Vector2(470, 10))
	var box := UiKit.vbox(_panel, 6)
	box.custom_minimum_size = Vector2(440, 0)
	UiKit.label("Pocket notebook (only you can see this)", 18, UiKit.INK, box)
	UiKit.label("Enter: add a line · Post: stick it on the board with your name · N or Esc: close", 13, Color(0.4, 0.4, 0.45), box)
	_list = UiKit.vbox(box, 4)
	_edit = LineEdit.new()
	_edit.max_length = InvestigationBoard.MAX_NOTE_CHARS
	_edit.placeholder_text = "e.g. Darla's glasses? ask Field"
	_edit.custom_minimum_size = Vector2(440, 36)
	_edit.text_submitted.connect(add_line)
	box.add_child(_edit)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close()
		if n == Session.State.LOBBY:
			lines.clear())


func is_open() -> bool:
	return _panel.visible


func _me() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _has_role() -> bool:
	var d := get_parent().get_node_or_null("Director") as Director
	return d != null and not d.my_roles().is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible:
		if event.is_action_pressed("pause_menu") or event.is_action_pressed("notebook"):
			close()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("notebook") and Session.state == Session.State.INVESTIGATION and _has_role():
		var p := _me()
		if p and p.input_enabled:  # not while another screen (station, board, interview...) is open
			open()
			get_viewport().set_input_as_handled()


func open() -> void:
	_panel.visible = true
	_refresh()
	_set_modal(true)
	_edit.grab_focus.call_deferred()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	_edit.release_focus()
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "notebook", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := _me()
	if p:
		p.input_enabled = not on


func add_line(text: String) -> void:
	text = text.strip_edges().left(InvestigationBoard.MAX_NOTE_CHARS)
	_edit.text = ""
	if text == "":
		return
	lines.append(text)
	while lines.size() > MAX_LINES:
		lines.pop_front()
	_refresh()


func post_line(i: int) -> void:
	if i < 0 or i >= lines.size():
		return
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	if board == null:
		return
	board.request_post_note.rpc_id(1, lines[i])
	lines.remove_at(i)
	_refresh()


func _refresh() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if lines.is_empty():
		UiKit.label("(empty)", 14, Color(0.5, 0.5, 0.5), _list)
	for i: int in lines.size():
		var row := UiKit.hbox(_list, 6)
		var l := UiKit.label("• " + lines[i], 15, UiKit.INK, row)
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var post := UiKit.button("Post to board", post_line.bind(i), row)
		post.custom_minimum_size = Vector2(120, 30)
		post.add_theme_font_size_override("font_size", 15)
		var del := UiKit.button("✕", func() -> void:
			lines.remove_at(i)
			_refresh(), row)
		del.custom_minimum_size = Vector2(34, 30)
		del.add_theme_font_size_override("font_size", 15)
	# Grow upward from the bottom-left corner as lines are added.
	var h := 120.0 + 36.0 * maxi(1, lines.size())
	UiKit.place(_panel, Vector2(0, 1), Vector2(16, -h - 110), Vector2(470, h))
