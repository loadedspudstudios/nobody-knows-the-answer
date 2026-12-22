class_name NotebookUI
extends CanvasLayer
## P15-06: the pocket notebook (N during a case). Private lines live only on this player's machine; nothing is
## sent until they press "Post to board", which turns that line into a sticky with their name on it.
## The notebook empties when the case ends.

const MAX_LINES: int = 12

const DESIGN: Vector2 = Vector2(470, 640)
const ROW: float = 37.0  # one ruled line
const FIRST: float = 128.0  # where the first written line starts

var lines: Array[String] = []
var _panel: Pad
var _list: Control
var _edit: LineEdit


func _ready() -> void:
	layer = 3
	_panel = Pad.new()
	_panel.visible = false
	add_child(_panel)
	UiKit.fit(_panel, DESIGN, 0.8, Vector2(0.015, 0.96))
	PaperKit.line("Field notes", 34, _panel, Vector2(78, 60))
	PaperKit.line("only you can see this", 17, _panel, Vector2(292, 78), false, PaperKit.FAINT)
	_list = Control.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_list)
	_edit = PaperKit.pen_line(_panel, 22, "write something down...")
	_edit.max_length = InvestigationBoard.MAX_NOTE_CHARS
	_edit.size = Vector2(370, ROW)
	_edit.text_submitted.connect(add_line)
	PaperKit.line("Enter: next line    Post: stick it on the board    Esc: close", 15, _panel, Vector2(78, 610), false, PaperKit.FAINT.darkened(0.15))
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
	Sfx.play_ui(get_tree(), "paper", -14.0, 1.4)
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
	for i: int in lines.size():
		var y := FIRST + ROW * i
		var pt := 22
		while pt > 16 and Fonts.hand().get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > 284.0:
			pt -= 1
		var l := PaperKit.line(lines[i], pt, _list, Vector2(78, y))
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.size = Vector2(286, ROW - 3)
		var post := PaperKit.tab("Post", post_line.bind(i), _list, Palette.COLORS["mustard"], 17)
		post.position = Vector2(368, y + 6)
		post.size = Vector2(54, 27)
		var del := PaperKit.tab("✕", func() -> void:
			lines.remove_at(i)
			_refresh(), _list, Color(0.93, 0.90, 0.82), 15)
		for st: String in ["normal", "hover", "pressed"]:
			for b: Button in [post, del]:
				var sb := b.get_theme_stylebox(st) as StyleBoxFlat
				sb.content_margin_left = 6
				sb.content_margin_right = 6
		del.position = Vector2(426, y + 6)
		del.size = Vector2(26, 27)
	_edit.position = Vector2(74, FIRST + ROW * lines.size() - 1)


## A pocket notebook: spiral on top, a coral cover peeking out, ruled paper and a pencil.
class Pad:
	extends Control

	func _draw() -> void:
		var paper := Rect2(22, 28, 440, 606)
		draw_style_box(RetroScreen.box(Color(0.1, 0.07, 0.04, 0.3), Color.TRANSPARENT, 0, 12), Rect2(16, 30, 456, 614))
		draw_style_box(RetroScreen.box(Palette.COLORS["coral"], (Palette.COLORS["coral"] as Color).darkened(0.35), 3, 12), Rect2(10, 20, 458, 618))
		for i: int in 2:  # the pages underneath
			draw_rect(Rect2(paper.position + Vector2(4 - i * 2, 6 - i * 3), paper.size), PaperKit.PAPER.darkened(0.12 - i * 0.05))
		draw_rect(paper, PaperKit.PAPER)
		draw_rect(paper, PaperKit.PAPER_EDGE, false, 1.4)
		for i: int in 13:
			var y := FIRST + ROW * (i + 1)
			draw_line(Vector2(paper.position.x, y), Vector2(paper.end.x, y), Color(0.45, 0.63, 0.83, 0.5), 1.3)
		draw_line(Vector2(66, paper.position.y), Vector2(66, paper.end.y), Color(0.85, 0.35, 0.33, 0.55), 1.6)
		var metal := Color(0.52, 0.55, 0.60)
		for i: int in 15:  # the spiral
			var x := 46.0 + i * 28.0
			draw_circle(Vector2(x, 44), 5.0, Color(0.24, 0.19, 0.17))
			draw_arc(Vector2(x + 2, 28), 15.0, PI * 0.62, PI * 2.05, 16, metal.darkened(0.35), 5.0, true)
			draw_arc(Vector2(x + 2, 28), 15.0, PI * 0.62, PI * 2.05, 16, metal.lightened(0.35), 2.2, true)
